// Equipment and crews cannot be booked twice for overlapping periods.
singleton Class constructor()

Function problems($asset : cs.AssetEntity; $startMin : Integer; $endMin : Integer) : Collection
	If ($asset=Null)
		return ["Choose equipment or a crew."]
	End if
	var $out : Collection:=[]
	If (Not($asset.active))
		$out.push($asset.name+" is out of service.")
	End if
	If ($endMin<=$startMin)
		$out.push("The booking must end after it starts.")
	End if
	var $other : cs.BookingEntity
	For each ($other; ds.Booking.query("assetID = :1 and status = :2 and startMin < :3 and endMin > :4"; $asset.ID; "Booked"; $endMin; $startMin))
		$out.push($asset.name+" is already booked for "+$other.portCall.vessel.name+" from "+cs.Clock.me.label($other.startMin)+".")
	End for each
	return $out

Function book($call : cs.PortCallEntity; $asset : cs.AssetEntity; $startMin : Integer; $endMin : Integer; $actor : Text) : Object
	If ($call=Null) || ($asset=Null)
		return {success: False; message: "Choose a port call and a resource."}
	End if
	return cs.Db.me.atomic(Formula(cs.ResourceService.me._book($call; $asset.ID; $startMin; $endMin; $actor)))

Function _book($call : cs.PortCallEntity; $assetID : Integer; $startMin : Integer; $endMin : Integer; $actor : Text) : Object
	var $asset : cs.AssetEntity:=ds.Asset.get($assetID)
	If (Not($asset.lock(dk reload if stamp changed).success))
		throw(1006; $asset.name+" is being booked by another user.")
	End if
	var $problems : Collection:=This.problems($asset; $startMin; $endMin)
	If ($problems.length>0)
		$asset.unlock()
		throw(1007; $problems.join("\n"))
	End if
	var $b : cs.BookingEntity:=ds.Booking.new()
	$b.portCall:=$call
	$b.asset:=$asset
	$b.startMin:=$startMin
	$b.endMin:=$endMin
	$b.status:="Booked"
	cs.Db.me.save($b)
	$asset.revision:=$asset.revision+1
	cs.Db.me.save($asset)
	$asset.unlock()
	cs.Audit.me.log($call; "Resource"; $asset.name+" booked "+cs.Clock.me.label($startMin)+" – "+cs.Clock.me.label($endMin); 0; $actor)
	return {bookingID: $b.ID}

Function orderService($call : cs.PortCallEntity; $type : cs.ServiceTypeEntity; $quantity : Real; $actor : Text) : Object
	If ($call=Null) || ($type=Null) || ($quantity<=0) || (Not($call.isOpen))
		return {success: False; message: "Services need an open call, a service and a positive quantity."}
	End if
	return cs.Db.me.atomic(Formula(cs.ResourceService.me._order($call; $type; $quantity; $actor)))

Function _order($call : cs.PortCallEntity; $type : cs.ServiceTypeEntity; $quantity : Real; $actor : Text) : Object
	var $order : cs.ServiceOrderEntity:=ds.ServiceOrder.new()
	$order.portCall:=$call
	$order.serviceType:=$type
	$order.quantity:=$quantity
	$order.unitPrice:=$type.unitPrice  // price agreed at order time
	$order.status:="Ordered"
	cs.Db.me.save($order)
	cs.Audit.me.log($call; "Service"; $type.name+" × "+String($quantity)+" ordered"; 0; $actor)
	return {orderID: $order.ID}

Function complete($order : cs.ServiceOrderEntity; $atMin : Integer; $actor : Text) : Object
	$order.reload()
	If ($order.status#"Ordered")
		return {success: False; message: "This service is already "+Lowercase($order.status)+"."}
	End if
	return cs.Db.me.atomic(Formula(cs.ResourceService.me._complete($order; $atMin; $actor)))

Function _complete($order : cs.ServiceOrderEntity; $atMin : Integer; $actor : Text) : Object
	$order.status:="Done"
	$order.doneMin:=$atMin
	cs.Db.me.save($order)
	cs.Audit.me.log($order.portCall; "Service"; $order.serviceType.name+" completed"; $atMin; $actor)
	return {}
