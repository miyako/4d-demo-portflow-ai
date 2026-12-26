// Append-only operational trail. Nothing in the application edits or drops PortEvent records.
singleton Class constructor()

Function log($call : cs.PortCallEntity; $kind : Text; $detail : Text; $atMin : Integer; $actor : Text)
	var $event : cs.PortEventEntity:=ds.PortEvent.new()
	$event.portCall:=$call
	$event.kind:=$kind
	$event.detail:=$detail
	$event.atMin:=($atMin>0) ? $atMin : cs.Clock.me.now()
	$event.actor:=($actor="") ? Current system user : $actor
	cs.Db.me.save($event)
