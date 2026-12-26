singleton Class constructor()

Function round2($value : Real) : Real
	return Round($value; 2)

Function text($value : Real; $currency : Text) : Text
	var $s : Text:=String(Abs($value); "###,###,##0.00")
	If ($value<0)
		$s:="-"+$s
	End if
	return ($currency="") ? $s : ($currency+" "+$s)
