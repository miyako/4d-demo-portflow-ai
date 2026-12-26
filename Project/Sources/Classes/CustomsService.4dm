// Pending → Released or Held; a Held document can later be Released. Releasing a cargo declaration clears its line.
singleton Class constructor()

Function decide($doc : cs.CustomsDocEntity; $decision : Text; $remark : Text; $atMin : Integer; $actor : Text) : Object
	$doc.reload()
	If (($decision#"Released") && ($decision#"Held")) || ($doc.status="Released") || ($doc.status=$decision)
		return {success: False; message: "A "+$doc.status+" document cannot become "+$decision+"."}
	End if
	If ($decision="Held") && ($remark="")
		return {success: False; message: "A hold needs a reason."}
	End if
	return cs.Db.me.atomic(Formula(cs.CustomsService.me._decide($doc; $decision; $remark; $atMin; $actor)))

Function _decide($doc : cs.CustomsDocEntity; $decision : Text; $remark : Text; $atMin : Integer; $actor : Text) : Object
	$doc.status:=$decision
	$doc.remark:=$remark
	$doc.decidedMin:=$atMin
	cs.Db.me.save($doc)
	If ($decision="Released") && ($doc.cargoLine#Null)
		var $line : cs.CargoLineEntity:=$doc.cargoLine
		If ($line.status="Declared")
			$line.status:="Cleared"
			cs.Db.me.save($line)
		End if
	End if
	cs.Audit.me.log($doc.portCall; "Customs"; $doc.number+" "+Lowercase($decision)+(($remark="") ? "" : (": "+$remark)); $atMin; $actor)
	return {}
