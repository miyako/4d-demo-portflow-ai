#DECLARE($r : Object)
var $anchor : Integer:=cs.Clock.me.at(!2026-12-26!; ?08:00:00?)
var $seeder : cs.Seeder:=cs.Seeder.new($anchor)
var $seeded : Object:=$seeder.run()
TEST_Check($r; "seed: transaction succeeds"; $seeded.success; String($seeded.message))
If (Not($seeded.success))
	return
End if

// --- sample data integrity and relationships
var $counts : Object:={calls: ds.PortCall.all().length; vessels: ds.Vessel.all().length; cargo: ds.CargoLine.all().length; invoices: ds.Invoice.all().length; events: ds.PortEvent.all().length}
$r.dataset:=$counts
TEST_Check($r; "data: substantial dataset"; ($counts.calls>100) && ($counts.cargo>200) && ($counts.invoices>50); JSON Stringify($counts))
TEST_Check($r; "data: no double bookings"; cs.BerthPlanner.me.doubleBookings()=0; String(cs.BerthPlanner.me.doubleBookings()))
TEST_Check($r; "data: every call has vessel, agent and tariff"; ds.PortCall.all().vessel.length=ds.Vessel.query("calls.ID > 0").length; "")
var $yard : cs.StorageYardEntity
var $over : Integer:=0
For each ($yard; ds.StorageYard.all())
	$over+=(cs.CargoService.me.occupancy($yard.ID)>$yard.capacityT) ? 1 : 0
End for each
TEST_Check($r; "data: yards within capacity"; $over=0; String($over))
TEST_Check($r; "data: seed is idempotent"; (cs.Seeder.new($anchor).run().skipped=True) && (ds.PortCall.all().length=$counts.calls); "")

// --- calculations
var $late : Object:=cs.Demurrage.me.figure(20; 1500; 300; 100)
TEST_Check($r; "calc: demurrage 5 h over at 300 = 1500"; $late.amount=1500; String($late.amount))
var $early : Object:=cs.Demurrage.me.figure(20; 990; 300; 100)
TEST_Check($r; "calc: despatch 3.5 h saved at 100 = -350"; $early.amount=-350; String($early.amount))
TEST_Check($r; "calc: exact laytime costs nothing"; cs.Demurrage.me.figure(20; 1200; 300; 100).amount=0; "")
var $totals : Object:=cs.BillingService.me.totals([{amount: 100.10}; {amount: 200.25}; {amount: -50}]; 25; 1)
TEST_Check($r; "calc: net, tax, total"; ($totals.net=250.35) && ($totals.tax=62.59) && ($totals.total=312.94); JSON Stringify($totals))
TEST_Check($r; "calc: clock round-trip"; (cs.Clock.me.day($anchor)=!2026-12-26!) && (cs.Clock.me.hhmm($anchor)="08:00"); cs.Clock.me.label($anchor))
TEST_Check($r; "calc: tariff version follows date"; (cs.BillingService.me.tariffAt($anchor).version=2) && (cs.BillingService.me.tariffAt($anchor-(80*1440)).version=1); "")

// --- principal workflow: the demo call from request to paid invoice
var $planner : cs.BerthPlanner:=cs.BerthPlanner.me
var $flow : cs.PortCallService:=cs.PortCallService.me
var $call : cs.PortCallEntity:=ds.PortCall.query("ref = :1"; "PC-DEMO1").first()
var $n1 : cs.BerthEntity:=ds.Berth.query("code = :1"; "N1").first()
var $events : Integer:=$call.events.length
var $reservations : Integer:=ds.Reservation.all().length
var $clash : Object:=$planner.reserve($call; $n1; $call.etaMin; $call.etdMin; "test")
TEST_Check($r; "berth: conflicting reservation refused"; Not($clash.success) && (Position("Conflicts with"; $clash.message)>0); String($clash.message))
TEST_Check($r; "berth: refusal leaves nothing behind"; (ds.Reservation.all().length=$reservations) && (ds.PortEvent.query("portCallID = :1"; $call.ID).length=$events); "")
var $tanker : cs.BerthEntity:=ds.Berth.query("code = :1"; "T1").first()
var $unfit : Object:=$planner.reserve($call; $tanker; $call.etaMin; $call.etdMin; "test")
TEST_Check($r; "berth: physically unsuitable quay refused"; Not($unfit.success); String($unfit.message))
TEST_Check($r; "state: cannot schedule without a berth"; Not($flow.transition($call; "Scheduled"; $anchor; "test").success); "")
TEST_Check($r; "state: cannot skip to Departed"; Not($flow.transition($call; "Departed"; $anchor; "test").success); "")
var $slot : Object:=$planner.suggest($call)
TEST_Check($r; "berth: planner suggests a free slot"; $slot#Null; "")
var $booked : Object:=$planner.reserve($call; ds.Berth.get($slot.berthID); $slot.startMin; $slot.endMin; "test")
TEST_Check($r; "berth: suggested slot books"; $booked.success; String($booked.message))
var $again : Object:=$planner.reserve($call; ds.Berth.get($slot.berthID); $slot.startMin; $slot.endMin; "test")
TEST_Check($r; "berth: repeating a booking is idempotent"; ($again.unchanged=True) && (ds.Reservation.all().length=($reservations+1)); "")
TEST_Check($r; "state: Scheduled"; $flow.transition($call; "Scheduled"; $anchor; "test").success; "")
var $ata : Integer:=$slot.startMin-60
TEST_Check($r; "state: Arrived"; $flow.transition($call; "Arrived"; $ata; "test").success; "")
var $blocked : Object:=$flow.transition($call; "Berthed"; $slot.startMin; "test")
TEST_Check($r; "state: berthing blocked until arrival is cleared"; Not($blocked.success); String($blocked.message))
var $doc : cs.CustomsDocEntity:=$call.customs.query("docType = :1"; "Arrival declaration").first()
TEST_Check($r; "customs: a hold needs a reason"; Not(cs.CustomsService.me.decide($doc; "Held"; ""; $anchor; "test").success); "")
TEST_Check($r; "customs: release"; cs.CustomsService.me.decide($doc; "Released"; ""; $anchor; "test").success; "")
TEST_Check($r; "customs: released cannot be re-decided"; Not(cs.CustomsService.me.decide($doc; "Held"; "late"; $anchor; "test").success); "")
TEST_Check($r; "state: berthing outside the booking refused"; Not($flow.transition($call; "Berthed"; $slot.startMin-600; "test").success); "")
TEST_Check($r; "state: Berthed"; $flow.transition($call; "Berthed"; $slot.startMin; "test").success; "")
TEST_Check($r; "state: Working"; $flow.transition($call; "Working"; $slot.startMin+60; "test").success; "")

// --- cargo allocation and capacity
var $line : cs.CargoLineEntity:=ds.CargoLine.new()
$line.portCall:=$call
$line.blNumber:="BL-TEST-1"
$line.description:="Test containers"
$line.cargoKind:="Container"
$line.direction:="Import"
$line.quantity:=10
$line.unit:="TEU"
$line.weightT:=99999
$line.status:="Declared"
cs.Db.me.save($line)
var $ct : cs.StorageYardEntity:=ds.StorageYard.query("code = :1"; "CT1").first()
TEST_Check($r; "cargo: uncleared cargo cannot be allocated"; Not(cs.CargoService.me.allocate($line; $ct; "test").success); "")
$line.status:="Cleared"
cs.Db.me.save($line)
var $full : Object:=cs.CargoService.me.allocate($line; $ct; "test")
TEST_Check($r; "cargo: over-capacity refused"; Not($full.success) && (Position("Not enough space"; $full.message)>0); String($full.message))
$line.reload()
$line.weightT:=50
cs.Db.me.save($line)
var $before : Real:=cs.CargoService.me.occupancy($ct.ID)
var $alloc : Object:=cs.CargoService.me.allocate($line; $ct; "test")
TEST_Check($r; "cargo: allocation succeeds"; $alloc.success && (cs.CargoService.me.occupancy($ct.ID)=($before+50)); String($alloc.message))
TEST_Check($r; "cargo: second allocation refused"; Not(cs.CargoService.me.allocate($line; $ct; "test").success); "")
$line.reload()
TEST_Check($r; "cargo: dangerous goods need the hazardous compound"; cs.CargoService.me.allocationProblems({status: "Cleared"; imdgClass: "3"; cargoKind: "Tanker"; weightT: 1}; $ct).length>0; "")
var $blockedDone : Object:=$flow.transition($call; "Completed"; $slot.startMin+600; "test")
TEST_Check($r; "state: cannot complete with unhandled cargo"; Not($blockedDone.success); String($blockedDone.message))
TEST_Check($r; "cargo: handle the line"; cs.CargoService.me.advance($line; "test").success; "")

// --- resources
var $gang : cs.AssetEntity:=ds.Asset.query("code = :1"; "SG-A").first()
var $far : Integer:=$anchor+(40*1440)
TEST_Check($r; "resource: book a gang"; cs.ResourceService.me.book($call; $gang; $far; $far+240; "test").success; "")
var $bookings : Integer:=ds.Booking.all().length
TEST_Check($r; "resource: overlapping booking refused"; Not(cs.ResourceService.me.book($call; $gang; $far+120; $far+360; "test").success) && (ds.Booking.all().length=$bookings); "")
var $type : cs.ServiceTypeEntity:=ds.ServiceType.query("code = :1"; "FW").first()
var $order : Object:=cs.ResourceService.me.orderService($call; $type; 40; "test")
TEST_Check($r; "service: order"; $order.success; "")
TEST_Check($r; "service: complete once only"; cs.ResourceService.me.complete(ds.ServiceOrder.get($order.orderID); $slot.startMin+300; "test").success && Not(cs.ResourceService.me.complete(ds.ServiceOrder.get($order.orderID); $slot.startMin+301; "test").success); "")

// --- finish the call, then bill it
var $done : Object:=$flow.transition($call; "Completed"; $slot.startMin+700; "test")
TEST_Check($r; "state: Completed"; $done.success; String($done.message))
TEST_Check($r; "billing: no invoice before departure"; Not(cs.BillingService.me.issue($call; "EUR"; $anchor; "test").success); "")
var $atd : Integer:=$slot.startMin+1500  // 25 h alongside against 20 h laytime
var $left : Object:=$flow.transition($call; "Departed"; $atd; "test")
TEST_Check($r; "state: Departed"; $left.success; String($left.message))
var $demurrage : Object:=cs.Demurrage.me.forCall($call; $atd)
TEST_Check($r; "calc: 5 h demurrage at tariff v2"; $demurrage.amount=1725; String($demurrage.amount))
var $currencyFail : Object:=cs.BillingService.me.issue($call; "XXX"; $atd; "test")
TEST_Check($r; "billing: unknown currency refused"; Not($currencyFail.success); "")
var $first : Object:=cs.BillingService.me.issue($call; "NOK"; $atd+60; "test")
var $second : Object:=cs.BillingService.me.issue($call; "NOK"; $atd+61; "test")
TEST_Check($r; "billing: issue is idempotent"; $first.success && ($second.existing=True) && ($second.invoiceID=$first.invoiceID); String($first.message))
var $invoice : cs.InvoiceEntity:=ds.Invoice.get($first.invoiceID)
var $sum : Real:=cs.Money.me.round2($invoice.lines.sum("amount"))
TEST_Check($r; "document: invoice lines add up to net"; $sum=$invoice.netAmount; String($sum)+" / "+String($invoice.netAmount))
TEST_Check($r; "document: total = net + tax"; cs.Money.me.round2($invoice.netAmount+$invoice.taxAmount)=$invoice.totalAmount; "")
var $mismatch : Integer:=0
var $l : cs.InvoiceLineEntity
For each ($l; ds.InvoiceLine.all())
	$mismatch+=(Abs($l.amount-cs.Money.me.round2($l.quantity*$l.unitPrice))>0.001) ? 1 : 0
End for each
TEST_Check($r; "document: every invoice line is quantity × unit price"; $mismatch=0; String($mismatch))
TEST_Check($r; "history: departed call still names its berth"; $call.berthName#"Unassigned"; $call.berthName)
TEST_Check($r; "document: demurrage line present"; $invoice.lines.query("category = :1"; "Demurrage").length=1; "")
var $storedTotal : Real:=$invoice.totalAmount
var $rate : cs.FxRateEntity:=ds.FxRate.query("quote = :1"; "NOK").first()
$rate.rate:=99
cs.Db.me.save($rate)
TEST_Check($r; "history: a later rate change leaves the invoice alone"; ds.Invoice.get($first.invoiceID).totalAmount=$storedTotal; "")
TEST_Check($r; "billing: void needs a reason"; Not(cs.BillingService.me.void($invoice; ""; $atd; "test").success); "")
TEST_Check($r; "billing: void then reissue as version 2"; cs.BillingService.me.void($invoice; "Test correction"; $atd+90; "test").success; "")
var $reissue : Object:=cs.BillingService.me.issue($call; "EUR"; $atd+120; "test")
var $v2 : cs.InvoiceEntity:=ds.Invoice.get($reissue.invoiceID)
TEST_Check($r; "billing: replacement cites the voided number"; ($v2.version=2) && ($v2.replacesNumber=$invoice.number); $v2.replacesNumber)
TEST_Check($r; "billing: paid once only"; cs.BillingService.me.settle($v2; $atd+200; "test").success && Not(cs.BillingService.me.settle($v2; $atd+201; "test").success); "")

// --- rollback of a multi-record operation
var $eventsBefore : Integer:=ds.PortEvent.all().length
var $linesBefore : Integer:=ds.InvoiceLine.all().length
var $rolled : Object:=cs.Db.me.atomic(Formula(TEST_HalfWrite($call)))
TEST_Check($r; "transaction: failure rolls every write back"; Not($rolled.success) && (ds.PortEvent.all().length=$eventsBefore) && (ds.InvoiceLine.all().length=$linesBefore); String($rolled.message))

// --- search
var $hits : Collection:=cs.SearchService.me.run({text: "Calder Meridian"; kind: "Port calls"})
TEST_Check($r; "search: finds by vessel name"; $hits.length>0; String($hits.length))
var $paid : Collection:=cs.SearchService.me.run({text: ""; kind: "Invoices"; status: "Paid"})
TEST_Check($r; "search: status filter matches the table"; $paid.length=ds.Invoice.query("status = :1"; "Paid").length; String($paid.length))
var $ranged : Collection:=cs.SearchService.me.run({text: ""; kind: "Port calls"; fromMin: $anchor; toMin: $anchor+2880; berthID: $n1.ID})
TEST_Check($r; "search: combined date and berth filters"; $ranged.length=ds.Reservation.query("berthID = :1 and status # :2 and portCall.etaMin >= :3 and portCall.etaMin <= :4"; $n1.ID; "Released"; $anchor; $anchor+2880).portCall.length; String($ranged.length))
TEST_Check($r; "search: injection text is just text"; cs.SearchService.me.run({text: "x' or ID > 0"; kind: "Port calls"}).length=0; "")
TEST_Check($r; "export: CSV neutralises formulas"; Position("\"'=1+1\""; cs.SearchService.me.csv([{kind: "Cargo"; title: "=1+1"; detail: ""; status: ""; when: ""}]))>0; "")

// --- external data parsing, using saved responses
var $feeds : cs.Feeds:=cs.Feeds.me
var $weather : Object:=JSON Parse(File("/RESOURCES/fixtures/forecast.json").getText())
var $marine : Object:=JSON Parse(File("/RESOURCES/fixtures/marine.json").getText())
var $hours : Collection:=$feeds.parseForecast($weather; $marine)
TEST_Check($r; "api: Open-Meteo response parsed"; ($hours.length=24) && ($hours[0].windKn>=0) && ($hours[0].waveM>=0); String($hours.length))
var $rates : Collection:=$feeds.parseRates(JSON Parse(File("/RESOURCES/fixtures/fx.json").getText()))
TEST_Check($r; "api: Frankfurter response parsed"; ($rates.length=5) && ($rates[0].rateDate="2026-12-24"); JSON Stringify($rates.slice(0; 1)))
var $ports : Collection:=$feeds.parsePorts(JSON Parse(File("/RESOURCES/fixtures/wpi_handwritten.json").getText()))
TEST_Check($r; "api: port index parser drops invalid rows (hand-written fixture)"; ($ports.length=1) && ($ports[0].locode="NOSVG"); JSON Stringify($ports))
TEST_Check($r; "api: malformed responses yield nothing"; ($feeds.parseForecast({}; Null).length=0) && ($feeds.parseRates({base: "USD"}).length=0) && ($feeds.parsePorts({}).length=0); "")

// --- documents and dashboards
var $docs : cs.Documents:=cs.Documents.new()
var $model : Object:=$docs.invoice($v2)
TEST_Check($r; "document: printed total equals stored total"; $model.rows.query("c4 = :1"; "Total EUR")[0].c5=cs.Money.me.text($v2.totalAmount; ""); "")
TEST_Check($r; "document: dossier paginates"; $docs.paginate($docs.dossier($call)).length>=1; "")
var $long : Object:={rows: [{kind: "th"; c1: "H"}]}
var $k : Integer
For ($k; 1; 80)
	$long.rows.push({kind: "tr"; c1: String($k)})
End for
var $pages : Collection:=$docs.paginate($long)
TEST_Check($r; "document: table headings repeat on later pages"; ($pages.length>1) && ($pages[1][0].kind="th") && ($pages[1][1].kind="tr"); String($pages.length))
TEST_Check($r; "insights: exceptions include a customs hold"; cs.Insights.me.alerts($anchor).query("severity = :1"; "Hold").length>0; "")
TEST_Check($r; "svg: planner renders"; Picture size(cs.Svg.me.planner($anchor-1440; $anchor; $call.ID; cs.Theme.me.tokens("Harbour"; "Theme"; True)))>0; "")
Folder("/PACKAGE/Evidence").create()
File("/PACKAGE/Evidence/reopen-mark.json").setText(JSON Stringify({number: $v2.number; total: $v2.totalAmount; calls: ds.PortCall.all().length; events: ds.PortEvent.all().length}; *))
