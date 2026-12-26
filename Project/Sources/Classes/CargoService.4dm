// Manifest lines: Declared → Cleared (customs) → Allocated (yard space) → Handled → Released (gate-out).
singleton Class constructor()

Function occupancy($yardID : Integer) : Real
	var $lines : cs.CargoLineSelection:=ds.CargoLine.query("yardID = :1 and (status = :2 or status = :3)"; $yardID; "Allocated"; "Handled")
	return ($lines.length=0) ? 0 : $lines.sum("weightT")

Function allocationProblems($line : cs.CargoLineEntity; $yard : cs.StorageYardEntity) : Collection
	If ($line=Null) || ($yard=Null)
		return ["Choose a cargo line and a storage area."]
	End if
	var $out : Collection:=[]
	If ($line.status#"Cleared")
		$out.push("Only customs-cleared cargo can be allocated (line is "+$line.status+").")
	End if
	If ($line.imdgClass#"") && ($yard.yardKind#"Hazardous")
		$out.push("Dangerous goods (IMDG "+$line.imdgClass+") must go to the hazardous compound.")
	End if
	If ($line.imdgClass="") && ($yard.yardKind#$line.cargoKind)
		$out.push($yard.name+" stores "+$yard.yardKind+" cargo, not "+$line.cargoKind+".")
	End if
	var $free : Real:=$yard.capacityT-This.occupancy($yard.ID)
	If ($line.weightT>$free)
		$out.push("Not enough space: "+String(Round($free; 0))+" t free, "+String($line.weightT)+" t needed.")
	End if
	return $out

Function allocate($line : cs.CargoLineEntity; $yard : cs.StorageYardEntity; $actor : Text) : Object
	If ($line=Null) || ($yard=Null)
		return {success: False; message: "Choose a cargo line and a storage area."}
	End if
	$line.reload()
	return cs.Db.me.atomic(Formula(cs.CargoService.me._allocate($line; $yard.ID; $actor)))

Function _allocate($line : cs.CargoLineEntity; $yardID : Integer; $actor : Text) : Object
	var $yard : cs.StorageYardEntity:=ds.StorageYard.get($yardID)
	If (Not($yard.lock(dk reload if stamp changed).success))
		throw(1004; $yard.name+" is being allocated by another user.")
	End if
	var $problems : Collection:=This.allocationProblems($line; $yard)
	If ($problems.length>0)
		$yard.unlock()
		throw(1005; $problems.join("\n"))
	End if
	$line.yard:=$yard
	$line.status:="Allocated"
	cs.Db.me.save($line)
	$yard.unlock()
	cs.Audit.me.log($line.portCall; "Cargo"; $line.blNumber+" allocated to "+$yard.name; 0; $actor)
	return {}

Function allocateAnywhere($line : cs.CargoLineEntity; $actor : Text) : Object
	var $yard : cs.StorageYardEntity
	For each ($yard; ds.StorageYard.all().orderBy("code asc"))
		If (This.allocationProblems($line; $yard).length=0)
			return This.allocate($line; $yard; $actor)
		End if
	End for each
	var $why : Collection:=This.allocationProblems($line; ds.StorageYard.query("yardKind = :1"; ($line.imdgClass#"") ? "Hazardous" : $line.cargoKind).first())
	return {success: False; message: $why.join("\n")}

Function advance($line : cs.CargoLineEntity; $actor : Text) : Object
	$line.reload()
	var $next : Object:={Allocated: "Handled"; Handled: "Released"}
	If ($next[$line.status]=Null)
		return {success: False; message: "A "+$line.status+" line cannot be advanced here."}
	End if
	return cs.Db.me.atomic(Formula(cs.CargoService.me._advance($line; String($next[$line.status]); $actor)))

Function _advance($line : cs.CargoLineEntity; $to : Text; $actor : Text) : Object
	$line.status:=$to
	cs.Db.me.save($line)
	cs.Audit.me.log($line.portCall; "Cargo"; $line.blNumber+" "+Lowercase($to); 0; $actor)
	return {}
