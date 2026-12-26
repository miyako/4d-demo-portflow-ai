// Lifecycle: Expected → Scheduled → Arrived → Berthed → Working → Completed → Departed (or Cancelled).
singleton Class constructor()

Function register($vessel : cs.VesselEntity; $etaMin : Integer; $stayHours : Real; $origin : Text; $actor : Text) : Object
	If ($vessel=Null) || ($stayHours<=0) || ($etaMin<=0)
		return {success: False; message: "A vessel, an arrival time and a positive stay are required."}
	End if
	If (ds.PortCall.query("vesselID = :1 and status # :2 and status # :3 and etaMin < :4 and etdMin > :5"; $vessel.ID; "Departed"; "Cancelled"; $etaMin+($stayHours*60); $etaMin).length>0)
		return {success: False; message: $vessel.name+" already has an overlapping open call."}
	End if
	return cs.Db.me.atomic(Formula(cs.PortCallService.me._register($vessel; $etaMin; $stayHours; $origin; $actor)))

Function _register($vessel : cs.VesselEntity; $etaMin : Integer; $stayHours : Real; $origin : Text; $actor : Text) : Object
	var $call : cs.PortCallEntity:=ds.PortCall.new()
	$call.ref:="PC-"+String(cs.Db.me.nextNumber("portcall"); "00000")
	$call.vessel:=$vessel
	$call.agent:=$vessel.agent
	$call.tariff:=cs.BillingService.me.tariffAt($etaMin)
	$call.status:="Expected"
	$call.originLocode:=$origin
	$call.etaMin:=$etaMin
	$call.etdMin:=$etaMin+($stayHours*60)
	$call.laytimeHours:=$stayHours
	cs.Db.me.save($call)
	var $doc : cs.CustomsDocEntity:=ds.CustomsDoc.new()
	$doc.portCall:=$call
	$doc.docType:="Arrival declaration"
	$doc.number:="AD-"+$call.ref
	$doc.status:="Pending"
	cs.Db.me.save($doc)
	cs.Audit.me.log($call; "Registered"; $vessel.name+" expected "+cs.Clock.me.label($etaMin); $etaMin-4320; $actor)
	return {callID: $call.ID}

Function transition($call : cs.PortCallEntity; $to : Text; $atMin : Integer; $actor : Text) : Object
	$call.reload()
	var $blockers : Collection:=$call.blockers($to)
	If ($blockers.length>0)
		return {success: False; message: $blockers.join("\n")}
	End if
	If (($to="Berthed") && ($atMin<$call.ataMin)) || (($to="Departed") && ($atMin<$call.atbMin))
		return {success: False; message: "The time given precedes the previous step of this call."}
	End if
	If ($to="Berthed")
		var $why : Text:=This.berthingProblem($call; $atMin)
		If ($why#"")
			return {success: False; message: $why}
		End if
	End if
	return cs.Db.me.atomic(Formula(cs.PortCallService.me._transition($call; $to; $atMin; $actor)))

// A vessel may come alongside only inside its booking (up to 2 h early) and onto a free quay.
Function berthingProblem($call : cs.PortCallEntity; $atMin : Integer) : Text
	var $r : cs.ReservationEntity:=$call.liveReservation()
	If ($atMin<($r.startMin-120)) || ($atMin>=$r.endMin)
		return $r.berth.name+" is booked from "+cs.Clock.me.label($r.startMin)+" to "+cs.Clock.me.label($r.endMin)+". Move the booking on the planner before berthing at "+cs.Clock.me.label($atMin)+"."
	End if
	var $other : cs.ReservationEntity
	For each ($other; ds.Reservation.query("berthID = :1 and status = :2 and portCallID # :3"; $r.berthID; "Confirmed"; $call.ID))
		If (["Berthed"; "Working"; "Completed"].indexOf($other.portCall.status)>=0) && (($other.endMin>$atMin) || ($atMin<=cs.Clock.me.now()))
			return $other.portCall.vessel.name+" is still alongside "+$r.berth.name+"."
		End if
	End for each
	return ""

Function _transition($call : cs.PortCallEntity; $to : Text; $atMin : Integer; $actor : Text) : Object
	var $from : Text:=$call.status
	$call.status:=$to
	Case of
		: ($to="Arrived")
			$call.ataMin:=$atMin
		: ($to="Berthed")
			$call.atbMin:=$atMin
		: ($to="Departed")
			$call.atdMin:=$atMin
	End case
	cs.Db.me.save($call)
	var $r : cs.ReservationEntity:=$call.liveReservation()
	If ($r#Null)
		If ($to="Cancelled")
			$r.status:="Released"
			cs.Db.me.save($r)
		End if
		If ($to="Departed")
			// The berth is occupied until the vessel actually leaves.
			$r.endMin:=$atMin
			$r.status:="Closed"
			cs.Db.me.save($r)
		End if
	End if
	cs.Audit.me.log($call; $to; $from+" → "+$to; $atMin; $actor)
	return {}
