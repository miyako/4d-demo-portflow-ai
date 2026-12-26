// Berth feasibility and conflict-free reservation.
property keelClearance; lengthMargin; turnoverMin : Variant

singleton Class constructor()
	This.lengthMargin:=10  // metres of quay needed beyond the vessel length
	This.keelClearance:=0.5
	This.turnoverMin:=30  // unmooring/mooring gap between two vessels

Function fitProblems($vessel : cs.VesselEntity; $berth : cs.BerthEntity) : Collection
	var $out : Collection:=[]
	If (($vessel.loa+This.lengthMargin)>$berth.quayLength)
		$out.push($berth.name+": quay "+String($berth.quayLength)+" m is too short for LOA "+String($vessel.loa)+" m plus margin.")
	End if
	If (($vessel.draft+This.keelClearance)>$berth.depth)
		$out.push($berth.name+": depth "+String($berth.depth)+" m gives no keel clearance for draft "+String($vessel.draft)+" m.")
	End if
	If ($vessel.beam>$berth.maxBeam)
		$out.push($berth.name+": beam limit "+String($berth.maxBeam)+" m exceeded.")
	End if
	If (Position($vessel.vesselType; $berth.cargoKinds)=0)
		$out.push($berth.name+" is not equipped for "+$vessel.vesselType+" vessels.")
	End if
	return $out

// Bookings on the same quay that overlap [start, end) including the turnover gap.
Function clashes($berthID : Integer; $startMin : Integer; $endMin : Integer; $exceptCallID : Integer) : cs.ReservationSelection
	return ds.Reservation.query("berthID = :1 and status # :2 and startMin < :3 and endMin > :4 and portCallID # :5"; $berthID; "Released"; $endMin+This.turnoverMin; $startMin-This.turnoverMin; $exceptCallID)

Function problems($call : cs.PortCallEntity; $berth : cs.BerthEntity; $startMin : Integer; $endMin : Integer) : Collection
	If ($call=Null) || ($berth=Null)
		return ["Choose a port call and a berth."]
	End if
	var $out : Collection:=[]
	If ($endMin<=$startMin)
		$out.push("The reservation must end after it starts.")
	End if
	If (Not($call.isOpen))
		$out.push("The call is "+$call.status+"; its berth history is closed.")
	End if
	$out.combine(This.fitProblems($call.vessel; $berth))
	var $other : cs.ReservationEntity
	For each ($other; This.clashes($berth.ID; $startMin; $endMin; $call.ID))
		$out.push("Conflicts with "+$other.portCall.vessel.name+" ("+cs.Clock.me.label($other.startMin)+" – "+cs.Clock.me.label($other.endMin)+").")
	End for each
	return $out

// Books or moves a call. The berth record is locked while the conflict check and write happen,
// so two users cannot take the same slot. The replaced reservation is kept as "Released".
Function reserve($call : cs.PortCallEntity; $berth : cs.BerthEntity; $startMin : Integer; $endMin : Integer; $actor : Text) : Object
	If ($call=Null) || ($berth=Null)
		return {success: False; message: "Choose a port call and a berth."}
	End if
	$call.reload()
	var $current : cs.ReservationEntity:=$call.liveReservation()
	If ($current#Null) && ($current.berthID=$berth.ID) && ($current.startMin=$startMin) && ($current.endMin=$endMin)
		return {success: True; unchanged: True}
	End if
	return cs.Db.me.atomic(Formula(cs.BerthPlanner.me._reserve($call; $berth.ID; $startMin; $endMin; $actor)))

Function _reserve($call : cs.PortCallEntity; $berthID : Integer; $startMin : Integer; $endMin : Integer; $actor : Text) : Object
	var $berth : cs.BerthEntity:=ds.Berth.get($berthID)
	If (Not($berth.lock(dk reload if stamp changed).success))
		throw(1002; $berth.name+" is being planned by another user. Try again.")
	End if
	var $problems : Collection:=This.problems($call; $berth; $startMin; $endMin)
	If ($problems.length>0)
		$berth.unlock()
		throw(1003; $problems.join("\n"))
	End if
	var $old : cs.ReservationEntity:=$call.liveReservation()
	If ($old#Null)
		$old.status:="Released"
		cs.Db.me.save($old)
	End if
	var $r : cs.ReservationEntity:=ds.Reservation.new()
	$r.portCall:=$call
	$r.berth:=$berth
	$r.startMin:=$startMin
	$r.endMin:=$endMin
	$r.status:="Confirmed"
	cs.Db.me.save($r)
	$berth.revision:=$berth.revision+1
	cs.Db.me.save($berth)
	$berth.unlock()
	cs.Audit.me.log($call; "Berth"; (($old=Null) ? "Reserved " : "Moved to ")+$berth.name+", "+cs.Clock.me.label($startMin)+" – "+cs.Clock.me.label($endMin); 0; $actor)
	return {reservationID: $r.ID}

// Earliest feasible slot on any berth, searching in one-hour steps for up to 14 days.
Function suggest($call : cs.PortCallEntity) : Object
	var $length : Integer:=$call.etdMin-$call.etaMin
	var $step : Integer
	var $berth : cs.BerthEntity
	For ($step; 0; 336)
		For each ($berth; ds.Berth.all().orderBy("sortOrder asc"))
			var $start : Integer:=$call.etaMin+($step*60)
			If (This.problems($call; $berth; $start; $start+$length).length=0)
				return {berthID: $berth.ID; berth: $berth.name; startMin: $start; endMin: $start+$length}
			End if
		End for each
	End for
	return Null

// Pairs of confirmed bookings that overlap (should stay empty; surfaced on the dashboard).
Function doubleBookings() : Integer
	var $count : Integer:=0
	var $r : cs.ReservationEntity
	For each ($r; ds.Reservation.query("status = :1"; "Confirmed"))
		If (ds.Reservation.query("berthID = :1 and status = :2 and ID > :3 and startMin < :4 and endMin > :5"; $r.berthID; "Confirmed"; $r.ID; $r.endMin; $r.startMin).length>0)
			$count:=$count+1
		End if
	End for each
	return $count

// Share of the window [from, to) during which the berth is occupied.
Function utilisation($berthID : Integer; $from : Integer; $to : Integer) : Real
	var $used : Integer:=0
	var $r : cs.ReservationEntity
	For each ($r; ds.Reservation.query("berthID = :1 and status # :2 and startMin < :3 and endMin > :4"; $berthID; "Released"; $to; $from))
		var $a : Integer:=($r.startMin>$from) ? $r.startMin : $from
		var $b : Integer:=($r.endMin<$to) ? $r.endMin : $to
		$used:=$used+($b-$a)
	End for each
	return ($to>$from) ? ($used/($to-$from)) : 0
