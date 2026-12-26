// Port-local time is stored as whole minutes since 1 Jan 2024 so that intervals compare and subtract exactly.
property epoch : Date

singleton Class constructor()
	This.epoch:=!2024-01-01!

Function at($day : Date; $time : Time) : Integer
	return (($day-This.epoch)*1440)+($time\60)

Function now() : Integer
	return This.at(Current date; Current time)

Function day($min : Integer) : Date
	return This.epoch+($min\1440)

Function hhmm($min : Integer) : Text
	return String(($min%1440)\60; "00")+":"+String($min%60; "00")

Function label($min : Integer) : Text
	If ($min<=0)
		return "—"
	End if
	var $d : Date:=This.day($min)
	var $months : Collection:=["Jan"; "Feb"; "Mar"; "Apr"; "May"; "Jun"; "Jul"; "Aug"; "Sep"; "Oct"; "Nov"; "Dec"]
	return String(Day of($d))+" "+$months[(Month of($d)-1)]+" "+This.hhmm($min)

Function iso($min : Integer) : Text
	var $d : Date:=This.day($min)
	return String(Year of($d); "0000")+"-"+String(Month of($d); "00")+"-"+String(Day of($d); "00")
