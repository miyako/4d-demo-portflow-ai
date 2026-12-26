// Questions the duty officer asks, answered from the records.
singleton Class constructor()

Function alerts($now : Integer) : Collection
	var $out : Collection:=[]
	var $doc : cs.CustomsDocEntity
	For each ($doc; ds.CustomsDoc.query("status = :1"; "Held"))
		$out.push({severity: "Hold"; title: $doc.portCall.vessel.name+" — customs hold"; detail: $doc.number+": "+$doc.remark; callID: $doc.portCallID; rank: 1})
	End for each
	var $call : cs.PortCallEntity
	For each ($call; ds.PortCall.query("status = :1 and etaMin < :2"; "Expected"; $now+4320).orderBy("etaMin"))
		$out.push({severity: "Berth"; title: $call.vessel.name+" — no berth"; detail: "Requested "+cs.Clock.me.label($call.etaMin); callID: $call.ID; rank: 2})
	End for each
	For each ($call; ds.PortCall.query("status = :1 or status = :2 or status = :3"; "Berthed"; "Working"; "Completed"))
		var $d : Object:=cs.Demurrage.me.forCall($call; $now)
		If ($d.amount>0)
			$out.push({severity: "Laytime"; title: $call.vessel.name+" — over laytime"; detail: String($d.excessHours)+" h, "+cs.Money.me.text($d.amount; "EUR")+" so far"; callID: $call.ID; rank: 3})
		End if
	End for each
	var $yard : cs.StorageYardEntity
	For each ($yard; ds.StorageYard.all())
		var $share : Real:=cs.CargoService.me.occupancy($yard.ID)/$yard.capacityT
		If ($share>=0.8)
			$out.push({severity: "Space"; title: $yard.name+" nearly full"; detail: String(Round($share*100; 0))+" % of "+String($yard.capacityT)+" t"; callID: 0; rank: 4})
		End if
	End for each
	var $gust : cs.ForecastSelection:=ds.Forecast.query("hourMin >= :1 and hourMin < :2 and gustKn >= :3"; $now; $now+2880; 30).orderBy("hourMin")
	If ($gust.length>0)
		$out.push({severity: "Weather"; title: "Gusts to "+String($gust.max("gustKn"))+" kn forecast"; detail: "From "+cs.Clock.me.label($gust.first().hourMin)+"; review towage and crane work."; callID: 0; rank: 5})
	End if
	var $invoice : cs.InvoiceEntity
	For each ($invoice; ds.Invoice.query("status = :1 and issuedMin < :2"; "Issued"; $now-(14*1440)).orderBy("issuedMin"))
		$out.push({severity: "Overdue"; title: $invoice.number+" unpaid"; detail: $invoice.billedTo+", "+cs.Money.me.text($invoice.totalAmount; $invoice.currency); callID: $invoice.portCallID; rank: 6})
	End for each
	return $out.orderBy("rank asc")

Function tiles($now : Integer) : Object
	var $unpaid : Real:=0
	var $invoice : cs.InvoiceEntity
	For each ($invoice; ds.Invoice.query("status = :1"; "Issued"))
		$unpaid+=$invoice.totalAmount/$invoice.fxRate
	End for each
	return {alongside: ds.PortCall.query("status = :1 or status = :2 or status = :3"; "Berthed"; "Working"; "Completed").length; arrivals: ds.PortCall.query("(status = :1 or status = :2) and etaMin >= :3 and etaMin < :4"; "Scheduled"; "Expected"; $now; $now+2880).length; conflicts: cs.BerthPlanner.me.doubleBookings(); unpaidEUR: cs.Money.me.round2($unpaid)}

Function utilisation($now : Integer) : Collection
	var $out : Collection:=[]
	var $berth : cs.BerthEntity
	For each ($berth; ds.Berth.all().orderBy("sortOrder"))
		$out.push({name: $berth.name; value: cs.BerthPlanner.me.utilisation($berth.ID; $now-43200; $now); berthID: $berth.ID})
	End for each
	return $out
