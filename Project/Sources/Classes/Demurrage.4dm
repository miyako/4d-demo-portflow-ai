// Laytime runs from all-fast alongside (ATB) to departure. Time over the allowance earns demurrage;
// time saved earns despatch (a credit). Both are pro rata to the minute.
singleton Class constructor()

Function figure($allowedHours : Real; $usedMinutes : Integer; $demurrageRate : Real; $despatchRate : Real) : Object
	var $used : Real:=$usedMinutes/60
	var $excess : Real:=$used-$allowedHours
	var $amount : Real:=0
	If ($excess>0)
		$amount:=cs.Money.me.round2($excess*$demurrageRate)
	Else
		$amount:=cs.Money.me.round2($excess*$despatchRate)
	End if
	return {allowedHours: $allowedHours; usedHours: Round($used; 2); excessHours: Round($excess; 2); amount: $amount}

Function forCall($call : cs.PortCallEntity; $atMin : Integer) : Object
	If ($call.atbMin<=0)
		return {allowedHours: $call.laytimeHours; usedHours: 0; excessHours: 0; amount: 0}
	End if
	var $end : Integer:=($call.atdMin>0) ? $call.atdMin : $atMin
	var $used : Integer:=($end>$call.atbMin) ? ($end-$call.atbMin) : 0
	var $result : Object:=This.figure($call.laytimeHours; $used; $call.tariff.demurragePerHour; $call.tariff.despatchPerHour)
	If ($call.atdMin<=0) && ($result.amount<0)
		$result.amount:=0  // despatch is only earned once the vessel has sailed
	End if
	return $result
