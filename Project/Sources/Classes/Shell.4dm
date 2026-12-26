// Controller of the application shell. Business rules live in the service classes;
// this class only gathers input, calls them and presents the outcome.
property actor; alerts; arrivals; billMessage; calls; country; crumb; dFacts; dMessage; dSub; dTitle; ddAccent; ddAppearance; ddBerth; ddCallStatus; ddCurrency; ddDensity; ddHistory; ddInvStatus; ddKind; ddLanding; ddPick; ddSaved; ddStatus; ddTheme; demurrage; detail; detailItem; feedInfo; feedMessage; fromDate; invLines; invMeta; invTitle; invTotal; invoiceID; invoices; lat; lifePic; lon; page; pickIDs; plannerMessage; plannerPic; portName; ports; q; range; resultCount; results; selInfo; selTitle; selectedCallID; showUtil; showWeather; tab; tile1; tile2; tile3; tile4; title; toDate; tourStep; tourText; tourTitle; utilPic; utilRows; waiting; weatherPic; weatherSource; windowStart; capture; callItem; waitingItem; invoiceItem; alert; arrival; result; demItem; invLine; portItem; globalText : Variant

Class constructor()
	This.page:=1
	This.actor:=Current system user
	This.windowStart:=0
	This.selectedCallID:=0
	This.tab:=1
	This.tourStep:=-1

Function now() : Integer
	return cs.Clock.me.now()

Function prefs() : Object
	return cs.Prefs.me.data()

Function drop($values : Collection; $current : Variant) : Object
	var $i : Integer:=$values.indexOf($current)
	$i:=($i<0) ? 0 : $i
	return {values: $values; index: $i; currentValue: $values[$i]}

Function choice($drop : Object) : Text
	If ($drop=Null) || ($drop.index<0) || ($drop.index>=$drop.values.length)
		return ""
	End if
	return String($drop.values[$drop.index])

// --------------------------------------------------------------- events
Function onFormEvent($event : Object)
	var $name : Text:=String($event.objectName)
	Case of
		: ($event.code=On Load)
			This.start()
			If (This.capture#Null)
				SET TIMER(60)
			End if
		: ($event.code=On Timer)
			This.captureStep()
		: ($event.code=On Close Box) || ($event.code=On Unload)
			If ($event.code=On Close Box)
				CANCEL
			End if
		: ($event.code=On Clicked)
			This.clicked($name)
		: ($event.code=On Data Change)
			This.changed($name)
		: ($event.code=On Selection Change)
			This.selected($name)
		: ($event.code=On Double Clicked)
			This.opened($name)
	End case

Function start()
	var $p : Object:=This.prefs()
	This.portName:=$p.portName
	This.ddCallStatus:=This.drop(["Open calls"; "Expected"; "Scheduled"; "Arrived"; "Berthed"; "Working"; "Completed"; "Departed"; "Cancelled"; "All calls"]; "Open calls")
	This.ddKind:=This.drop(cs.SearchService.me.kinds(); "Everything")
	This.ddStatus:=This.drop(["Any status"; "Expected"; "Scheduled"; "Arrived"; "Berthed"; "Working"; "Completed"; "Departed"; "Cancelled"; "Declared"; "Cleared"; "Allocated"; "Handled"; "Released"; "Pending"; "Held"; "Issued"; "Paid"; "Void"]; "Any status")
	This.ddBerth:=This.drop(["Any berth"].combine(ds.Berth.all().orderBy("sortOrder").extract("name")); "Any berth")
	This.ddInvStatus:=This.drop(["All invoices"; "Issued"; "Paid"; "Void"]; "All invoices")
	This.q:=""
	This.fromDate:=!00-00-00!
	This.toDate:=!00-00-00!
	This.windowStart:=cs.Clock.me.at(Current date-1; ?00:00:00?)
	This.country:="Norway"
	This.loadSettings()
	This.tour(-1)
	This.go(Num($p.landingPage))

Function go($page : Integer)
	This.page:=(($page<1) || ($page>6)) ? 1 : $page
	FORM GOTO PAGE(This.page)
	var $titles : Collection:=["Today"; "Berth planner"; "Port calls"; "Search"; "Billing"; "Settings"]
	This.title:=$titles[(This.page-1)]
	This.crumb:="PortFlow ▸ "+This.title+"   ·   "+cs.Clock.me.label(This.now())
	This.refresh()
	This.applyTheme()

Function refresh()
	Case of
		: (This.page=1)
			This.loadToday()
		: (This.page=2)
			This.loadPlanner()
		: (This.page=3)
			This.loadCalls()
		: (This.page=4)
			This.loadSearchLists()
			This.search(False)
		: (This.page=5)
			This.loadBilling()
		: (This.page=6)
			This.loadSettings()
	End case

Function tokens() : Object
	var $p : Object:=This.prefs()
	return cs.Theme.me.tokens($p.theme; $p.accent; cs.Theme.me.isDark($p.appearance; FORM Get color scheme))

Function applyTheme()
	var $p : Object:=This.prefs()
	SET APPLICATION COLOR SCHEME(($p.appearance="System") ? "inherited" : Lowercase($p.appearance))
	var $t : Object:=This.tokens()
	ARRAY TEXT($names; 0)
	FORM GET OBJECTS($names)
	var $i : Integer
	For ($i; 1; Size of array($names))
		var $n : Text:=$names{$i}
		var $prefix : Text:=Substring($n; 1; Position("_"; $n))
		Case of
			: ($n="bg_page")
				OBJECT SET RGB COLORS(*; $n; $t.page; $t.page)
			: ($prefix="side_")
				OBJECT SET RGB COLORS(*; $n; $t.side; $t.side)
			: ($prefix="card_")
				OBJECT SET RGB COLORS(*; $n; $t.line; $t.card)
			: ($prefix="navbar_")
				OBJECT SET RGB COLORS(*; $n; $t.accent; $t.accent)
				OBJECT SET VISIBLE(*; $n; $n=("navbar_"+String(This.page)))
			: ($prefix="navt_")
				OBJECT SET RGB COLORS(*; $n; ($n=("navt_"+String(This.page))) ? $t.sideText : $t.sideMuted; "transparent")
				OBJECT SET FONT STYLE(*; $n; ($n=("navt_"+String(This.page))) ? Bold : Plain)
			: ($prefix="stx_")
				OBJECT SET RGB COLORS(*; $n; $t.sideText; "transparent")
			: ($prefix="smu_")
				OBJECT SET RGB COLORS(*; $n; $t.sideMuted; "transparent")
			: ($prefix="tx_")
				OBJECT SET RGB COLORS(*; $n; $t.ink; "transparent")
			: ($prefix="mu_")
				OBJECT SET RGB COLORS(*; $n; $t.muted; "transparent")
			: ($prefix="ac_")
				OBJECT SET RGB COLORS(*; $n; $t.accent; "transparent")
			: ($prefix="cb_")
				OBJECT SET RGB COLORS(*; $n; $t.ink; "transparent")
			: ($prefix="lb_") && (Position("_c"; $n)=0) && (Position("_h"; $n)=0)
				OBJECT SET RGB COLORS(*; $n; $t.ink; $t.card; $t.alt)
				LISTBOX SET ROWS HEIGHT(*; $n; ($p.density="Compact") ? 21 : 28; lk pixels)
		End case
	End for

// --------------------------------------------------------------- Today
Function loadToday()
	var $now : Integer:=This.now()
	var $p : Object:=This.prefs()
	var $tiles : Object:=cs.Insights.me.tiles($now)
	This.tile1:=String($tiles.alongside)
	This.tile2:=String($tiles.arrivals)
	This.tile3:=String($tiles.conflicts)
	This.tile4:=String($tiles.unpaidEUR; "###,###,##0")
	This.alerts:=cs.Insights.me.alerts($now)
	var $rows : Collection:=[]
	var $call : cs.PortCallEntity
	For each ($call; ds.PortCall.query("(status = :1 or status = :2) and etaMin >= :3"; "Scheduled"; "Expected"; $now).orderBy("etaMin").slice(0; 12))
		$rows.push({vessel: $call.vessel.name; eta: cs.Clock.me.label($call.etaMin); berth: $call.berthName; callID: $call.ID})
	End for each
	This.arrivals:=$rows
	var $t : Object:=This.tokens()
	This.utilRows:=cs.Insights.me.utilisation($now)
	This.utilPic:=cs.Svg.me.utilisation(This.utilRows; 490; $t)
	var $hours : Collection:=ds.Forecast.query("hourMin >= :1"; $now-60).orderBy("hourMin").slice(0; 48).toCollection("hourMin,windKn,gustKn")
	This.weatherPic:=cs.Svg.me.weather($hours; 484; 180; $t)
	var $any : cs.ForecastEntity:=ds.Forecast.all().first()
	This.weatherSource:=($any=Null) ? "" : ("Open-Meteo, retrieved "+Replace string(Substring($any.retrievedAt; 1; 16); "T"; " "))
	OBJECT SET VISIBLE(*; "pic_util"; $p.showUtilisation)
	OBJECT SET VISIBLE(*; "pic_wx"; $p.showWeather)

// --------------------------------------------------------------- Planner
Function loadPlanner()
	This.plannerPic:=cs.Svg.me.planner(This.windowStart; This.now(); This.selectedCallID; This.tokens())
	This.range:=cs.Clock.me.iso(This.windowStart)+"  →  "+cs.Clock.me.iso(This.windowStart+(3*1440))
	var $rows : Collection:=[]
	var $call : cs.PortCallEntity
	For each ($call; ds.PortCall.query("status = :1"; "Expected").orderBy("etaMin"))
		$rows.push({vessel: $call.vessel.name; eta: cs.Clock.me.label($call.etaMin); loa: $call.vessel.loa; callID: $call.ID})
	End for each
	This.waiting:=$rows
	var $sel : cs.PortCallEntity:=(This.selectedCallID>0) ? ds.PortCall.get(This.selectedCallID) : Null
	If ($sel=Null)
		This.selTitle:="Nothing selected"
		This.selInfo:="Click a booking (or a waiting vessel) to select it. Then click an empty place on a quay lane to move it there; the move is checked before it is saved."
	Else
		var $r : cs.ReservationEntity:=$sel.liveReservation()
		This.selTitle:=$sel.title+"  ·  "+$sel.status
		This.selInfo:=$sel.vessel.vesselType+", LOA "+String($sel.vessel.loa)+" m, beam "+String($sel.vessel.beam)+" m, draft "+String($sel.vessel.draft)+" m\n"+(($r=Null) ? ("Requested "+cs.Clock.me.label($sel.etaMin)+" – "+cs.Clock.me.label($sel.etdMin)+" (dashed outline: green is free, red is taken)") : ($r.berth.name+", "+cs.Clock.me.label($r.startMin)+" – "+cs.Clock.me.label($r.endMin)))
	End if

Function select($callID : Integer)
	This.selectedCallID:=$callID
	This.plannerMessage:=""
	var $call : cs.PortCallEntity:=ds.PortCall.get($callID)
	If ($call#Null)
		var $r : cs.ReservationEntity:=$call.liveReservation()
		var $start : Integer:=($r=Null) ? $call.etaMin : $r.startMin
		If ($start<This.windowStart) || ($start>=(This.windowStart+(3*1440)))
			This.windowStart:=(($start\1440)-1)*1440
		End if
	End if

// Books the selected call at a berth and time, keeping its planned length.
Function place($berthID : Integer; $startMin : Integer) : Object
	var $call : cs.PortCallEntity:=ds.PortCall.get(This.selectedCallID)
	If ($call=Null)
		return {success: False; message: "Select a booking or a waiting vessel first."}
	End if
	var $r : cs.ReservationEntity:=$call.liveReservation()
	var $length : Integer:=($r=Null) ? ($call.etdMin-$call.etaMin) : ($r.endMin-$r.startMin)
	var $result : Object:=cs.BerthPlanner.me.reserve($call; ds.Berth.get($berthID); $startMin; $startMin+$length; This.actor)
	If ($result.success) && ($call.status="Expected")
		cs.PortCallService.me.transition($call; "Scheduled"; This.now(); This.actor)
	End if
	This.plannerMessage:=$result.success ? "Booked. The previous booking, if any, is kept as released." : ("Not booked:\n"+$result.message)
	This.loadPlanner()
	return $result

Function nudge($delta : Integer)
	var $call : cs.PortCallEntity:=ds.PortCall.get(This.selectedCallID)
	var $r : cs.ReservationEntity:=($call=Null) ? Null : $call.liveReservation()
	If ($r=Null)
		This.plannerMessage:="Select a booked call to shift it."
	Else
		This.place($r.berthID; $r.startMin+$delta)
	End if

Function suggest()
	var $call : cs.PortCallEntity:=ds.PortCall.get(This.selectedCallID)
	If ($call=Null)
		This.plannerMessage:="Select a vessel first."
		return
	End if
	var $slot : Object:=cs.BerthPlanner.me.suggest($call)
	If ($slot=Null)
		This.plannerMessage:="No quay can take this vessel within 14 days."
		return
	End if
	CONFIRM("Book "+$call.vessel.name+" at "+$slot.berth+" from "+cs.Clock.me.label($slot.startMin)+"?"; "Book"; "Not now")
	If (OK=1)
		This.place($slot.berthID; $slot.startMin)
	Else
		This.plannerMessage:="Suggested: "+$slot.berth+", "+cs.Clock.me.label($slot.startMin)
	End if

Function plannerClick()
	var $id : Text:=SVG Find element ID by coordinates(*; "pic_planner"; MouseX; MouseY)
	Case of
		: ($id="r_@") || ($id="t_@") || ($id="u_@")
			var $r : cs.ReservationEntity:=ds.Reservation.get(Num(Substring($id; 3)))
			If ($r#Null)
				This.select($r.portCallID)
				This.loadPlanner()
			End if
		: ($id="b_@") && (This.selectedCallID>0)
			var $start : Integer:=cs.Svg.me.plannerMinutes(MouseX; This.windowStart)
			var $berth : cs.BerthEntity:=ds.Berth.get(Num(Substring($id; 3)))
			CONFIRM("Move the selected vessel to "+$berth.name+", starting "+cs.Clock.me.label($start)+"?"; "Move"; "Cancel")
			If (OK=1)
				This.place($berth.ID; $start)
			End if
	End case

// --------------------------------------------------------------- Port calls
Function loadCalls()
	var $filter : Text:=This.choice(This.ddCallStatus)
	var $calls : cs.PortCallSelection
	Case of
		: ($filter="All calls")
			$calls:=ds.PortCall.all()
		: ($filter="Open calls")
			$calls:=ds.PortCall.query("status # :1 and status # :2"; "Departed"; "Cancelled")
		Else
			$calls:=ds.PortCall.query("status = :1"; $filter)
	End case
	var $rows : Collection:=[]
	var $call : cs.PortCallEntity
	For each ($call; $calls.orderBy((($filter="Departed") || ($filter="All calls")) ? "etaMin desc" : "etaMin asc"))
		$rows.push({vessel: $call.vessel.name; status: $call.status; eta: cs.Clock.me.label($call.etaMin); callID: $call.ID})
	End for each
	This.calls:=$rows
	If ((This.selectedCallID=0) || (ds.PortCall.get(This.selectedCallID)=Null)) && ($rows.length>0)
		This.selectedCallID:=$rows[0].callID
	End if
	This.loadDossier()
	var $pos : Integer:=$rows.extract("callID").indexOf(This.selectedCallID)
	If ($pos>=0)
		LISTBOX SELECT ROW(*; "lb_calls"; $pos+1; lk replace selection)
		OBJECT SET SCROLL POSITION(*; "lb_calls"; $pos+1)
	End if

Function call() : cs.PortCallEntity
	return ds.PortCall.get(This.selectedCallID)

Function loadDossier()
	var $call : cs.PortCallEntity:=This.call()
	If ($call=Null)
		This.dTitle:="No port call in this view"
		This.dSub:=""
		This.dFacts:="Change the status filter or register a new call."
		This.detail:=[]
		return
	End if
	$call.reload()
	var $v : cs.VesselEntity:=$call.vessel
	var $d : Object:=cs.Demurrage.me.forCall($call; This.now())
	var $invoice : cs.InvoiceEntity:=cs.BillingService.me.live($call)
	This.dTitle:=$v.name+"  ·  "+$call.ref
	This.dSub:=$v.vesselType+" · "+$v.imo+" · "+$v.flag+" · LOA "+String($v.loa)+" m · draft "+String($v.draft)+" m · agent "+$call.agent.name
	This.dFacts:="Status: "+$call.status+"      Berth: "+$call.berthName+"\nETA "+cs.Clock.me.label($call.etaMin)+"      ETD "+cs.Clock.me.label($call.etdMin)+"\nArrived "+cs.Clock.me.label($call.ataMin)+"      All fast "+cs.Clock.me.label($call.atbMin)+"\nSailed "+cs.Clock.me.label($call.atdMin)+"\nLaytime "+String($d.usedHours)+" of "+String($d.allowedHours)+" h      Demurrage "+cs.Money.me.text($d.amount; "EUR")+"\nInvoice: "+(($invoice=Null) ? "not issued" : ($invoice.number+", "+$invoice.status))
	This.lifePic:=cs.Svg.me.lifecycle($call; 624; This.tokens())
	var $next : Collection:=$call.nextStatuses().filter(Formula($1.value#"Cancelled"))
	OBJECT SET TITLE(*; "btn_advance"; ($next.length=0) ? "Lifecycle complete" : ("Move to "+$next[0]))
	OBJECT SET ENABLED(*; "btn_advance"; $next.length>0)
	OBJECT SET ENABLED(*; "btn_cancelcall"; $call.nextStatuses().indexOf("Cancelled")>=0)
	OBJECT SET ENABLED(*; "btn_invoice"; ($call.status="Departed") && ($invoice=Null))
	This.loadTab()

Function loadTab()
	var $call : cs.PortCallEntity:=This.call()
	var $rows : Collection:=[]
	var $pick : Collection:=[]
	var $ids : Collection:=[]
	var $act1 : Text:=""
	var $act2 : Text:=""
	Case of
		: (This.tab=1)
			var $line : cs.CargoLineEntity
			For each ($line; $call.cargo.orderBy("blNumber"))
				$rows.push({a: $line.blNumber+"  "+$line.description; b: String($line.quantity)+" "+$line.unit+", "+String($line.weightT)+" t"; c: $line.direction+(($line.yard=Null) ? "" : (" · "+$line.yard.code)); d: $line.status; id: $line.ID})
			End for each
			$pick:=["Best storage area"].combine(ds.StorageYard.all().orderBy("code").extract("name"))
			$ids:=[0].combine(ds.StorageYard.all().orderBy("code").extract("ID"))
			$act1:="Allocate storage"
			$act2:="Handled / gate out"
		: (This.tab=2)
			var $doc : cs.CustomsDocEntity
			For each ($doc; $call.customs.orderBy("number"))
				$rows.push({a: $doc.number+"  "+$doc.docType; b: $doc.remark; c: cs.Clock.me.label($doc.decidedMin); d: $doc.status; id: $doc.ID})
			End for each
			$act1:="Release"
			$act2:="Hold…"
		: (This.tab=3)
			var $o : cs.ServiceOrderEntity
			For each ($o; $call.services)
				$rows.push({a: $o.serviceType.name; b: String($o.quantity)+" "+$o.serviceType.unit; c: cs.Money.me.text($o.unitPrice; "EUR"); d: $o.status; id: $o.ID})
			End for each
			$pick:=ds.ServiceType.all().orderBy("name").extract("name")
			$ids:=ds.ServiceType.all().orderBy("name").extract("ID")
			$act1:="Order selected…"
			$act2:="Mark done"
		: (This.tab=4)
			var $b : cs.BookingEntity
			For each ($b; $call.bookings.orderBy("startMin"))
				$rows.push({a: $b.asset.name; b: $b.asset.capability; c: cs.Clock.me.label($b.startMin)+" +"+String(($b.endMin-$b.startMin)\60)+" h"; d: $b.status; id: $b.ID})
			End for each
			$pick:=ds.Asset.all().orderBy("code").extract("name")
			$ids:=ds.Asset.all().orderBy("code").extract("ID")
			$act1:="Book for 4 h"
		: (This.tab=5)
			var $e : cs.PortEventEntity
			For each ($e; $call.events.orderBy("atMin desc, ID desc"))
				$rows.push({a: $e.detail; b: $e.kind; c: cs.Clock.me.label($e.atMin); d: $e.actor; id: $e.ID})
			End for each
	End case
	This.detail:=$rows
	This.detailItem:=Null
	This.pickIDs:=$ids
	This.ddPick:=($pick.length>0) ? This.drop($pick; $pick[0]) : {values: []; index: -1}
	OBJECT SET VISIBLE(*; "dd_pick"; $pick.length>0)
	OBJECT SET VISIBLE(*; "btn_act1"; $act1#"")
	OBJECT SET VISIBLE(*; "btn_act2"; $act2#"")
	OBJECT SET TITLE(*; "btn_act1"; $act1)
	OBJECT SET TITLE(*; "btn_act2"; $act2)

Function report($result : Object; $done : Text)
	This.loadCalls()
	This.dMessage:=$result.success ? $done : String($result.message)
	If (Not($result.success))
		BEEP
	End if

Function advance()
	var $call : cs.PortCallEntity:=This.call()
	var $next : Collection:=$call.nextStatuses().filter(Formula($1.value#"Cancelled"))
	If ($next.length=0)
		return
	End if
	// Scheduling is a consequence of booking a berth, so take the user there.
	If ($next[0]="Scheduled") && ($call.liveReservation()=Null)
		This.select($call.ID)
		This.go(2)
		This.plannerMessage:="Book a berth for this call: click a quay lane, or use Find a free slot."
		return
	End if
	This.report(cs.PortCallService.me.transition($call; $next[0]; This.now(); This.actor); "Now "+$next[0]+".")

Function act($which : Integer)
	var $call : cs.PortCallEntity:=This.call()
	var $item : Object:=This.detailItem
	var $picked : Integer:=(This.ddPick.index>=0) ? Num(This.pickIDs[This.ddPick.index]) : 0
	var $needsRow : Boolean:=Not((($which=1) && ((This.tab=3) || (This.tab=4))))
	If ($needsRow) && ($item=Null)
		This.dMessage:="Select a row first."
		return
	End if
	Case of
		: (This.tab=1) && ($which=1)
			var $line : cs.CargoLineEntity:=ds.CargoLine.get($item.id)
			If ($picked=0)
				This.report(cs.CargoService.me.allocateAnywhere($line; This.actor); "Allocated.")
			Else
				This.report(cs.CargoService.me.allocate($line; ds.StorageYard.get($picked); This.actor); "Allocated.")
			End if
		: (This.tab=1)
			This.report(cs.CargoService.me.advance(ds.CargoLine.get($item.id); This.actor); "Cargo line updated.")
		: (This.tab=2)
			var $remark : Text:=""
			If ($which=2)
				$remark:=Request("Reason for the hold:"; ""; "Hold"; "Cancel")
				If (OK=0)
					return
				End if
			End if
			This.report(cs.CustomsService.me.decide(ds.CustomsDoc.get($item.id); ($which=1) ? "Released" : "Held"; $remark; This.now(); This.actor); "Customs decision recorded.")
		: (This.tab=3) && ($which=1)
			var $qty : Text:=Request("Quantity:"; "1"; "Order"; "Cancel")
			If (OK=1)
				This.report(cs.ResourceService.me.orderService($call; ds.ServiceType.get($picked); Num($qty); This.actor); "Service ordered.")
			End if
		: (This.tab=3)
			This.report(cs.ResourceService.me.complete(ds.ServiceOrder.get($item.id); This.now(); This.actor); "Service completed.")
		: (This.tab=4)
			var $r : cs.ReservationEntity:=$call.liveReservation()
			var $start : Integer:=(($r#Null) && ($r.startMin>This.now())) ? $r.startMin : This.now()
			This.report(cs.ResourceService.me.book($call; ds.Asset.get($picked); $start; $start+240; This.actor); "Booked.")
	End case

Function newCall()
	var $vessels : cs.VesselSelection:=ds.Vessel.all().orderBy("name")
	var $data : Object:={ddVessel: This.drop($vessels.extract("name"); ""); day: Current date+2; hour: "08:00"; stay: 18; origin: "NOBGO"}
	var $window : Integer:=Open form window("NewCall"; Movable form dialog box)
	DIALOG("NewCall"; $data)
	CLOSE WINDOW($window)
	If (OK=1)
		var $vessel : cs.VesselEntity:=ds.Vessel.query("name = :1"; This.choice($data.ddVessel)).first()
		var $result : Object:=cs.PortCallService.me.register($vessel; cs.Clock.me.at($data.day; Time($data.hour+":00")); $data.stay; $data.origin; This.actor)
		If ($result.success)
			This.selectedCallID:=$result.callID
			This.loadCalls()
		End if
		This.report($result; "Call registered. Next: book a berth.")
	End if

// --------------------------------------------------------------- Search
Function loadSearchLists()
	var $p : Object:=This.prefs()
	This.ddSaved:=This.drop(["—"].combine($p.savedSearches.extract("name")); "—")
	This.ddHistory:=This.drop(["—"].combine($p.history); "—")

Function criteria() : Object
	var $berth : cs.BerthEntity:=ds.Berth.query("name = :1"; This.choice(This.ddBerth)).first()
	var $status : Text:=This.choice(This.ddStatus)
	return {text: This.q; kind: This.choice(This.ddKind); status: ($status="Any status") ? "" : $status; berthID: ($berth=Null) ? 0 : $berth.ID; fromMin: (This.fromDate=!00-00-00!) ? 0 : cs.Clock.me.at(This.fromDate; ?00:00:00?); toMin: (This.toDate=!00-00-00!) ? 0 : cs.Clock.me.at(This.toDate; ?23:59:00?)}

Function search($remember : Boolean)
	This.results:=cs.SearchService.me.run(This.criteria())
	This.resultCount:=String(This.results.length)+" record(s). Double-click to open."
	If ($remember) && (This.q#"")
		cs.Prefs.me.remember("history"; This.q; 8)
		This.loadSearchLists()
	End if

Function applySearch($c : Object)
	This.q:=String($c.text)
	This.ddKind:=This.drop(This.ddKind.values; $c.kind)
	This.ddStatus:=This.drop(This.ddStatus.values; ($c.status="") ? "Any status" : $c.status)
	var $berth : cs.BerthEntity:=(Num($c.berthID)>0) ? ds.Berth.get($c.berthID) : Null
	This.ddBerth:=This.drop(This.ddBerth.values; ($berth=Null) ? "Any berth" : $berth.name)
	This.fromDate:=(Num($c.fromMin)>0) ? cs.Clock.me.day($c.fromMin) : !00-00-00!
	This.toDate:=(Num($c.toMin)>0) ? cs.Clock.me.day($c.toMin) : !00-00-00!
	This.search(False)

Function saveSearch()
	var $name : Text:=Request("Name this search:"; This.q; "Save"; "Cancel")
	If (OK=1) && ($name#"")
		var $list : Collection:=This.prefs().savedSearches.filter(Formula($1.value.name#$2); $name)
		$list.push({name: $name; criteria: This.criteria()})
		cs.Prefs.me.set("savedSearches"; $list)
		This.loadSearchLists()
	End if

Function exportResults()
	var $name : Text:=Select document(""; ".csv"; "Export results"; File name entry)
	If (OK=1)
		File(DOCUMENT; fk platform path).setText(cs.SearchService.me.csv(This.results))
		This.resultCount:="Exported "+String(This.results.length)+" record(s)."
	End if

// --------------------------------------------------------------- Billing
Function loadBilling()
	var $status : Text:=This.choice(This.ddInvStatus)
	var $invoices : cs.InvoiceSelection:=($status="All invoices") ? ds.Invoice.all() : ds.Invoice.query("status = :1"; $status)
	var $rows : Collection:=[]
	var $i : cs.InvoiceEntity
	For each ($i; $invoices.orderBy("issuedMin desc"))
		$rows.push({number: $i.number; billedTo: $i.billedTo; vessel: $i.portCall.vessel.name; total: cs.Money.me.text($i.totalAmount; $i.currency); status: $i.status; id: $i.ID})
	End for each
	This.invoices:=$rows
	var $exposure : Collection:=[]
	var $call : cs.PortCallEntity
	For each ($call; ds.PortCall.query("atbMin > 0").orderBy("atbMin desc").slice(0; 60))
		var $d : Object:=cs.Demurrage.me.forCall($call; This.now())
		If ($d.amount#0)
			$exposure.push({vessel: $call.vessel.name+" · "+$call.ref; status: $call.status; allowed: $d.allowedHours; used: $d.usedHours; amount: cs.Money.me.text($d.amount; ""); callID: $call.ID})
		End if
	End for each
	This.demurrage:=$exposure
	If ((Num(This.invoiceID)=0) || (ds.Invoice.get(Num(This.invoiceID))=Null)) && ($rows.length>0)
		This.invoiceID:=$rows[0].id
	End if
	This.loadInvoice()

Function invoice() : cs.InvoiceEntity
	return ds.Invoice.get(Num(This.invoiceID))

Function loadInvoice()
	var $i : cs.InvoiceEntity:=This.invoice()
	If ($i=Null)
		This.invTitle:="No invoice"
		This.invMeta:=""
		This.invLines:=[]
		This.invTotal:=""
		return
	End if
	$i.reload()
	This.invTitle:=$i.number+"  ·  "+$i.status
	This.invMeta:=$i.billedTo+"\n"+$i.portCall.vessel.name+" · "+$i.portCall.ref+" · issued "+cs.Clock.me.label($i.issuedMin)+(($i.replacesNumber="") ? "" : ("\nVersion "+String($i.version)+", replaces "+$i.replacesNumber))+(($i.voidReason="") ? "" : ("\nVoid: "+$i.voidReason))
	var $rows : Collection:=[]
	var $line : cs.InvoiceLineEntity
	For each ($line; $i.lines.orderBy("position"))
		$rows.push({label: $line.label; amount: cs.Money.me.text($line.amount; "")})
	End for each
	This.invLines:=$rows
	This.invTotal:="Tax "+cs.Money.me.text($i.taxAmount; "")+"    Total "+cs.Money.me.text($i.totalAmount; $i.currency)
	OBJECT SET ENABLED(*; "btn_paid"; $i.status="Issued")
	OBJECT SET ENABLED(*; "btn_void"; $i.status="Issued")
	OBJECT SET ENABLED(*; "btn_reissue"; ($i.status="Void") && (cs.BillingService.me.live($i.portCall)=Null))

Function billing($result : Object; $done : Text)
	This.billMessage:=$result.success ? $done : String($result.message)
	This.loadBilling()

Function savePDF($doc : Object; $suggested : Text)
	var $name : Text:=Select document($suggested; ".pdf"; "Save PDF"; File name entry)
	If (OK=1)
		var $result : Object:=cs.Documents.new().toPDF($doc; File(DOCUMENT; fk platform path))
		If ($result.success)
			OPEN URL("file://"+Convert path system to POSIX($result.path; *))
		Else
			ALERT($result.message)
		End if
	End if

// --------------------------------------------------------------- Settings
Function loadSettings()
	var $p : Object:=This.prefs()
	This.ddAppearance:=This.drop(["System"; "Light"; "Dark"]; $p.appearance)
	This.ddTheme:=This.drop(cs.Theme.me.names(); $p.theme)
	This.ddAccent:=This.drop(cs.Theme.me.accents(); $p.accent)
	This.ddDensity:=This.drop(["Comfortable"; "Compact"]; $p.density)
	This.ddLanding:=This.drop(["Today"; "Berth planner"; "Port calls"; "Search"; "Billing"]; "")
	This.ddLanding.index:=Num($p.landingPage)-1
	This.ddCurrency:=This.drop(["EUR"; "NOK"; "GBP"; "USD"; "DKK"; "SEK"]; $p.currency)
	This.showWeather:=$p.showWeather
	This.showUtil:=$p.showUtilisation
	This.portName:=$p.portName
	This.lat:=$p.latitude
	This.lon:=$p.longitude
	var $f : cs.ForecastEntity:=ds.Forecast.all().first()
	var $r : cs.FxRateEntity:=ds.FxRate.query("quote = :1"; "NOK").first()
	This.feedInfo:="Forecast: "+(($f=Null) ? "none cached" : (String(ds.Forecast.all().length)+" hours from Open-Meteo, "+$f.retrievedAt))+"\nRates: "+(($r=Null) ? "none" : ($r.rateDate+" — "+$r.source))+"\nPorts: "+String(ds.WorldPort.all().length)+" cached from the NGA World Port Index"
	var $rows : Collection:=[]
	var $port : cs.WorldPortEntity
	For each ($port; ds.WorldPort.all())
		$rows.push({name: $port.name; locode: $port.locode; size: $port.harborSize; country: $port.country; nm: Round(This.distanceNm($p.latitude; $p.longitude; $port.lat; $port.lon); 0)})
	End for each
	This.ports:=$rows.orderBy("nm asc")

// Great-circle distance in nautical miles (haversine).
Function distanceNm($lat1 : Real; $lon1 : Real; $lat2 : Real; $lon2 : Real) : Real
	var $k : Real:=Pi/180
	var $a : Real:=(Sin((($lat2-$lat1)*$k)/2)^2)+((Cos($lat1*$k)*Cos($lat2*$k))*(Sin((($lon2-$lon1)*$k)/2)^2))
	// Arctan form of arcsine; Sin and Cos take radians.
	return 2*3440.065*Arctan(Square root($a)/Square root(1-$a))

Function savePreferences()
	var $pairs : Object:={appearance: This.choice(This.ddAppearance); theme: This.choice(This.ddTheme); accent: This.choice(This.ddAccent); density: This.choice(This.ddDensity); landingPage: This.ddLanding.index+1; currency: This.choice(This.ddCurrency); showWeather: This.showWeather; showUtilisation: This.showUtil; portName: This.portName; latitude: This.lat; longitude: This.lon}
	var $key : Text
	For each ($key; $pairs)
		cs.Prefs.me.set($key; $pairs[$key])
	End for each
	This.applyTheme()

Function feed($result : Object; $what : Text)
	This.loadSettings()
	This.feedMessage:=$result.success ? ($what+": "+String($result.count)+" record(s) stored. "+String($result.message)) : ($what+" unavailable, cached data kept. "+$result.message)

Function reset()
	CONFIRM("Delete every business record, including anything you entered, and reload the synthetic port?"; "Delete and reload"; "Keep my data")
	If (OK=1)
		var $result : Object:=cs.Seeder.new(cs.Clock.me.at(Current date; ?08:00:00?)).reset()
		If (Not($result.success))
			ALERT($result.message)
		End if
		This.selectedCallID:=0
		This.invoiceID:=0
		This.go(1)
	End if

// --------------------------------------------------------------- dispatch
Function clicked($name : Text)
	Case of
		: ($name="nav_@")
			This.go(Num(Substring($name; 5)))
		: ($name="btn_tour")
			This.tour(0)
		: ($name="btn_tournext")
			This.tour(This.tourStep+1)
		: ($name="btn_tourback")
			This.tour((This.tourStep>0) ? (This.tourStep-1) : 0)
		: ($name="btn_tourend")
			This.tour(-1)
		: ($name="btn_tourdo")
			This.tourAct()
		: ($name="btn_global")
			This.q:=This.globalText
			This.go(4)
			This.search(True)
		: ($name="pic_util")
			var $row : Integer:=MouseY\26
			If ($row>=0) && ($row<This.utilRows.length)
				This.go(4)
				This.applySearch({kind: "Port calls"; berthID: This.utilRows[$row].berthID; fromMin: This.now()-43200; toMin: This.now()})
			End if
		: ($name="btn_planpdf")
			This.savePDF(cs.Documents.new().berthPlan(cs.Clock.me.at(Current date; ?00:00:00?); 3); "BerthPlan.pdf")
		: ($name="btn_planview")
			cs.Documents.new().preview(cs.Documents.new().berthPlan(cs.Clock.me.at(Current date; ?00:00:00?); 3))
		: ($name="btn_prev") || ($name="btn_next")
			This.windowStart+=($name="btn_prev") ? -1440 : 1440
			This.loadPlanner()
		: ($name="btn_today")
			This.windowStart:=cs.Clock.me.at(Current date-1; ?00:00:00?)
			This.loadPlanner()
		: ($name="btn_earlier") || ($name="btn_later")
			This.nudge(($name="btn_earlier") ? -60 : 60)
		: ($name="btn_suggest")
			This.suggest()
		: ($name="pic_planner")
			This.plannerClick()
		: ($name="btn_newcall")
			This.newCall()
		: ($name="btn_advance")
			This.advance()
		: ($name="btn_cancelcall")
			CONFIRM("Cancel "+This.call().title+"? Its berth is released. The record and history remain."; "Cancel the call"; "Keep it")
			If (OK=1)
				This.report(cs.PortCallService.me.transition(This.call(); "Cancelled"; This.now(); This.actor); "Cancelled.")
			End if
		: ($name="btn_invoice")
			var $issued : Object:=cs.BillingService.me.issue(This.call(); This.prefs().currency; This.now(); This.actor)
			If ($issued.success)
				This.invoiceID:=$issued.invoiceID
				This.go(5)
			Else
				This.report($issued; "")
			End if
		: ($name="btn_dossier")
			This.savePDF(cs.Documents.new().dossier(This.call()); This.call().ref+".pdf")
		: ($name="btn_tab@")
			This.tab:=Num(Substring($name; 8))
			This.dMessage:=""
			This.loadTab()
		: ($name="btn_act1") || ($name="btn_act2")
			This.act(Num(Substring($name; 8)))
		: ($name="btn_run")
			This.search(True)
		: ($name="btn_clear")
			This.applySearch({text: ""; kind: "Everything"; status: ""})
		: ($name="btn_save")
			This.saveSearch()
		: ($name="btn_export")
			This.exportResults()
		: ($name="btn_preview")
			cs.Documents.new().preview(cs.Documents.new().invoice(This.invoice()))
		: ($name="btn_invpdf")
			This.savePDF(cs.Documents.new().invoice(This.invoice()); This.invoice().number+".pdf")
		: ($name="btn_statement")
			This.savePDF(cs.Documents.new().statement(This.invoice().portCall.agent; This.now()); "Statement.pdf")
		: ($name="btn_paid")
			This.billing(cs.BillingService.me.settle(This.invoice(); This.now(); This.actor); "Marked paid.")
		: ($name="btn_void")
			var $reason : Text:=Request("Reason for voiding (kept on record):"; ""; "Void"; "Cancel")
			If (OK=1)
				This.billing(cs.BillingService.me.void(This.invoice(); $reason; This.now(); This.actor); "Voided. Use Reissue for the replacement.")
			End if
		: ($name="btn_reissue")
			var $again : Object:=cs.BillingService.me.issue(This.invoice().portCall; This.invoice().currency; This.now(); This.actor)
			If ($again.success)
				This.invoiceID:=$again.invoiceID
			End if
			This.billing($again; "Replacement issued.")
		: ($name="btn_opencall")
			This.openCall(This.invoice().portCallID)
		: ($name="cb_@")
			This.savePreferences()
		: ($name="btn_wx")
			This.feed(cs.Feeds.me.refreshForecast(This.lat; This.lon); "Forecast")
		: ($name="btn_fx")
			This.feed(cs.Feeds.me.refreshRates(); "Exchange rates")
		: ($name="btn_ports")
			This.feed(cs.Feeds.me.refreshPorts(This.country); "World Port Index")
		: ($name="btn_reset")
			This.reset()
	End case

Function changed($name : Text)
	Case of
		: ($name="dd_callstatus")
			This.selectedCallID:=0
			This.loadCalls()
			This.applyTheme()
		: ($name="dd_invstatus")
			This.invoiceID:=0
			This.loadBilling()
		: ($name="dd_saved") && (This.ddSaved.index>0)
			This.applySearch(This.prefs().savedSearches[(This.ddSaved.index-1)].criteria)
		: ($name="dd_history") && (This.ddHistory.index>0)
			This.q:=This.choice(This.ddHistory)
			This.search(False)
		: ($name="dd_kind") || ($name="dd_status") || ($name="dd_berth") || ($name="in_q") || ($name="in_from") || ($name="in_to")
			This.search($name="in_q")
		: ($name="in_global")
			This.q:=This.globalText
			This.go(4)
			This.search(True)
		: ($name="dd_pref@") || ($name="in_portname") || ($name="in_lat") || ($name="in_lon")
			This.savePreferences()
	End case

Function selected($name : Text)
	Case of
		: ($name="lb_calls") && (This.callItem#Null)
			This.selectedCallID:=This.callItem.callID
			This.dMessage:=""
			This.loadDossier()
		: ($name="lb_waiting") && (This.waitingItem#Null)
			This.select(This.waitingItem.callID)
			This.loadPlanner()
		: ($name="lb_invoices") && (This.invoiceItem#Null)
			This.invoiceID:=This.invoiceItem.id
			This.billMessage:=""
			This.loadInvoice()
	End case

Function openCall($callID : Integer)
	If ($callID>0)
		This.selectedCallID:=$callID
		This.ddCallStatus:=This.drop(This.ddCallStatus.values; "All calls")
		This.go(3)
	End if

Function opened($name : Text)
	Case of
		: ($name="lb_alerts") && (This.alert#Null)
			This.openCall(This.alert.callID)
		: ($name="lb_arrivals") && (This.arrival#Null)
			This.openCall(This.arrival.callID)
		: ($name="lb_results") && (This.result#Null)
			This.openCall(This.result.callID)
		: ($name="lb_demurrage") && (This.demItem#Null)
			This.openCall(This.demItem.callID)
	End case

// --------------------------------------------------------------- Guided tour
Function steps() : Collection
	return JSON Parse(File("/RESOURCES/tour.json").getText())

Function tour($step : Integer)
	var $steps : Collection:=This.steps()
	This.tourStep:=(($step<0) || ($step>=$steps.length)) ? -1 : $step
	var $on : Boolean:=(This.tourStep>=0)
	var $name : Text
	For each ($name; ["stx_tourtitle"; "smu_tourtext"; "btn_tourdo"; "btn_tourback"; "btn_tournext"; "btn_tourend"])
		OBJECT SET VISIBLE(*; $name; $on)
	End for each
	If (Not($on))
		return
	End if
	This.tourTitle:=$steps[This.tourStep].title
	This.tourText:=$steps[This.tourStep].text
	OBJECT SET VISIBLE(*; "btn_tourdo"; [5; 7].indexOf(This.tourStep)<0)
	If (This.tourStep<=4)
		var $demo : cs.PortCallEntity:=ds.PortCall.query("ref = :1"; "PC-DEMO1").first()
		If ($demo#Null)
			This.selectedCallID:=$demo.ID
			If (This.tourStep<3)
				This.select($demo.ID)
			Else
				This.ddCallStatus:=This.drop(This.ddCallStatus.values; "All calls")
			End if
		End if
	End if
	This.go($steps[This.tourStep].page)

Function tourAct()
	var $demo : cs.PortCallEntity:=ds.PortCall.query("ref = :1"; "PC-DEMO1").first()
	If ($demo=Null)
		ALERT("The demo call is not in this data file. Reset the demonstration data in Settings.")
		return
	End if
	Case of
		: (This.tourStep=0)
			This.tour(1)
		: (This.tourStep=1)
			This.select($demo.ID)
			This.place(ds.Berth.query("code = :1"; "N1").first().ID; $demo.etaMin)
		: (This.tourStep=2)
			This.select($demo.ID)
			var $slot : Object:=cs.BerthPlanner.me.suggest($demo)
			If ($slot#Null)
				This.place($slot.berthID; $slot.startMin)
			End if
		: (This.tourStep=3)
			var $booked : cs.ReservationEntity:=$demo.liveReservation()
			If ($booked=Null)
				This.dMessage:="Go back one step and book a berth first."
				return
			End if
			// The tour records the arrival at the booked time.
			If ($demo.status="Scheduled")
				cs.PortCallService.me.transition($demo; "Arrived"; $booked.startMin-60; This.actor)
			End if
			This.report(cs.PortCallService.me.transition($demo; "Berthed"; $booked.startMin; This.actor); "Berthed.")
		: (This.tourStep=4)
			var $doc : cs.CustomsDocEntity:=$demo.customs.query("docType = :1"; "Arrival declaration").first()
			cs.CustomsService.me.decide($doc; "Released"; ""; This.now(); This.actor)
			This.report(cs.PortCallService.me.transition($demo; "Berthed"; $demo.liveReservation().startMin; This.actor); "Declaration released, vessel berthed.")
			This.tab:=5
			This.loadTab()
		: (This.tourStep=6)
			This.applySearch({text: ""; kind: "Customs"; status: "Held"})
	End case

// Evidence capture: each tick saves the current screen, then sets up the next one.
Function captureStep()
	SET TIMER(0)
	var $names : Collection:=["today"; "planner-collision"; "planner-booked"; "port-call"; "search"; "billing"; "settings"; "today-dark"; "planner-dark"]
	If (This.capture.step>=0)
		var $picture : Picture
		FORM SCREENSHOT($picture)
		WRITE PICTURE FILE(This.capture.folder.file($names[This.capture.step]+".png").platformPath; $picture; ".png")
	End if
	This.capture.step+=1
	var $demo : cs.PortCallEntity:=ds.PortCall.query("ref = :1"; "PC-DEMO1").first()
	Case of
		: (This.capture.step=0)
			This.go(1)
		: (This.capture.step=1)
			This.tour(1)
			This.tourAct()
		: (This.capture.step=2)
			This.tour(2)
			This.tourAct()
		: (This.capture.step=3)
			This.tour(3)
			This.tourAct()
			This.tour(4)
			This.tourAct()
		: (This.capture.step=4)
			This.tour(-1)
			This.applySearch({text: "Calder"; kind: "Everything"; status: ""})
			This.go(4)
		: (This.capture.step=5)
			This.go(5)
		: (This.capture.step=6)
			This.go(6)
		: (This.capture.step=7)
			cs.Prefs.me.set("appearance"; "Dark")
			This.go(1)
		: (This.capture.step=8)
			This.select($demo.ID)
			This.go(2)
		Else
			cs.Prefs.me.set("appearance"; "System")
			CANCEL
			return
	End case
	SET TIMER(90)
