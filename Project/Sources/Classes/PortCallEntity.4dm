Class extends Entity

Function get title() : Text
	return This.vessel.name+"  ·  "+This.ref

Function liveReservation() : cs.ReservationEntity
	return This.reservations.query("status = :1"; "Confirmed").first()

Function get berthName() : Text
	// A departed call keeps its (closed) booking.
	var $r : cs.ReservationEntity:=This.reservations.query("status # :1"; "Released").first()
	return ($r=Null) ? "Unassigned" : $r.berth.name

Function get etaLabel() : Text
	return cs.Clock.me.label(This.etaMin)

Function get isOpen() : Boolean
	return (This.status#"Departed") && (This.status#"Cancelled")

Function nextStatuses() : Collection
	var $map : Object:={Expected: ["Scheduled"; "Cancelled"]; Scheduled: ["Arrived"; "Cancelled"]; Arrived: ["Berthed"]; Berthed: ["Working"]; Working: ["Completed"]; Completed: ["Departed"]; Departed: []; Cancelled: []}
	return $map[This.status]

// Everything that currently prevents a move to $to. An empty collection means the move is allowed.
Function blockers($to : Text) : Collection
	var $out : Collection:=[]
	If (This.nextStatuses().indexOf($to)<0)
		$out.push("A "+This.status+" call cannot become "+$to+".")
		return $out
	End if
	Case of
		: ($to="Scheduled") || ($to="Berthed")
			If (This.liveReservation()=Null)
				$out.push("No confirmed berth reservation.")
			End if
			If ($to="Berthed") && (This.customs.query("docType = :1 and status = :2"; "Arrival declaration"; "Released").length=0)
				$out.push("Arrival declaration not released by customs.")
			End if
		: ($to="Completed")
			var $open : Integer:=This.cargo.query("status # :1 and status # :2"; "Handled"; "Released").length
			If ($open>0)
				$out.push(String($open)+" cargo line(s) not yet handled.")
			End if
			If (This.services.query("status = :1"; "Ordered").length>0)
				$out.push("Service orders still open.")
			End if
		: ($to="Departed")
			If (This.customs.query("status # :1"; "Released").length>0)
				$out.push("Customs documents still pending or held.")
			End if
	End case
	return $out
