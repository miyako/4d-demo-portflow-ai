// Printed documents: a model is built from records, then laid out with the Doc* print forms.
// Invoices print only what was stored at issue time, so a reprint is identical.
property pageBudget : Variant

singleton Class constructor()
	This.pageBudget:=740

Function _doc($title : Text; $number : Text; $subtitle : Text; $left : Text; $right : Text) : Object
	return {title: $title; number: $number; subtitle: $subtitle; left: $left; right: $right; port: cs.Prefs.me.data().portName; rows: []; footer: ""}

Function _row($doc : Object; $kind : Text; $cells : Collection)
	var $row : Object:={kind: $kind; c1: ""; c2: ""; c3: ""; c4: ""; c5: ""}
	var $i : Integer
	For ($i; 0; $cells.length-1)
		$row["c"+String($i+1)]:=String($cells[$i])
	End for
	$doc.rows.push($row)

Function invoice($invoice : cs.InvoiceEntity) : Object
	var $call : cs.PortCallEntity:=$invoice.portCall
	var $doc : Object:=This._doc(($invoice.status="Void") ? "INVOICE — VOID" : "INVOICE"; $invoice.number; "Port call "+$call.ref+" · "+$call.vessel.name+" ("+$call.vessel.imo+")"; "Billed to\n"+$invoice.billedTo; "Issued "+cs.Clock.me.iso($invoice.issuedMin)+"\nPayable within 14 days\nCurrency "+$invoice.currency+(($invoice.currency="EUR") ? "" : ("\n1 EUR = "+String($invoice.fxRate)+" ("+$invoice.fxDate+")")))
	This._row($doc; "th"; ["Charge"; "Quantity"; "Unit"; "Unit price"; "Amount"])
	var $line : cs.InvoiceLineEntity
	For each ($line; $invoice.lines.orderBy("position"))
		This._row($doc; "tr"; [$line.label; String($line.quantity; "###,##0.##"); $line.unit; String($line.unitPrice; "###,##0.00##;-###,##0.00##"); cs.Money.me.text($line.amount; "")])
	End for each
	This._row($doc; "total"; [""; ""; ""; "Net"; cs.Money.me.text($invoice.netAmount; "")])
	This._row($doc; "tr"; [""; ""; ""; "Tax"; cs.Money.me.text($invoice.taxAmount; "")])
	This._row($doc; "total"; [""; ""; ""; "Total "+$invoice.currency; cs.Money.me.text($invoice.totalAmount; "")])
	If ($invoice.replacesNumber#"")
		This._row($doc; "note"; ["Version "+String($invoice.version)+", replaces "+$invoice.replacesNumber+"."])
	End if
	If ($invoice.status="Void")
		This._row($doc; "note"; ["VOID: "+$invoice.voidReason])
	End if
	$doc.footer:="Amounts are those recorded when the invoice was issued."
	return $doc

Function dossier($call : cs.PortCallEntity) : Object
	var $v : cs.VesselEntity:=$call.vessel
	var $doc : Object:=This._doc("PORT-CALL DOSSIER"; $call.ref; $v.name+" · "+$v.vesselType+" · "+$v.imo+" · flag "+$v.flag; "Agent\n"+$call.agent.name+"\n"+$call.agent.email; "Status "+$call.status+"\nBerth "+$call.berthName+"\nLOA "+String($v.loa)+" m · draft "+String($v.draft)+" m\nFrom "+$call.originLocode)
	$doc.figure:=cs.Svg.me.lifecycle($call; 555; cs.Theme.me.tokens("Harbour"; "Theme"; False))
	This._row($doc; "fig"; [])
	var $d : Object:=cs.Demurrage.me.forCall($call; cs.Clock.me.now())
	This._row($doc; "h"; ["Times and laytime"])
	This._row($doc; "tr"; ["ETA "+cs.Clock.me.label($call.etaMin); "ETD "+cs.Clock.me.label($call.etdMin)])
	This._row($doc; "tr"; ["ATB "+cs.Clock.me.label($call.atbMin); "ATD "+cs.Clock.me.label($call.atdMin)])
	This._row($doc; "tr"; ["Laytime allowed "+String($d.allowedHours)+" h"; "used "+String($d.usedHours)+" h"; ""; "Demurrage"; cs.Money.me.text($d.amount; "EUR")])
	This._row($doc; "h"; ["Cargo manifest"])
	This._row($doc; "th"; ["B/L and goods"; "Direction"; "Quantity"; "Weight t"; "Status"])
	var $line : cs.CargoLineEntity
	For each ($line; $call.cargo.orderBy("blNumber"))
		This._row($doc; "tr"; [$line.blNumber+"  "+$line.description; $line.direction; String($line.quantity)+" "+$line.unit; String($line.weightT); $line.status])
	End for each
	This._row($doc; "h"; ["Customs"])
	var $c : cs.CustomsDocEntity
	For each ($c; $call.customs.orderBy("number"))
		This._row($doc; "tr"; [$c.number+"  "+$c.docType; ""; ""; ""; $c.status])
	End for each
	This._row($doc; "h"; ["Port services"])
	var $o : cs.ServiceOrderEntity
	For each ($o; $call.services)
		This._row($doc; "tr"; [$o.serviceType.name; String($o.quantity); $o.serviceType.unit; ""; $o.status])
	End for each
	This._row($doc; "h"; ["Operational history"])
	var $e : cs.PortEventEntity
	For each ($e; $call.events.orderBy("atMin asc, ID asc"))
		This._row($doc; "tr"; [cs.Clock.me.label($e.atMin)+"  "+$e.kind+" — "+Substring($e.detail; 1; 80)])
	End for each
	$doc.footer:="Generated "+cs.Clock.me.label(cs.Clock.me.now())+" from the operational record."
	return $doc

Function berthPlan($fromMin : Integer; $days : Integer) : Object
	var $toMin : Integer:=$fromMin+($days*1440)
	var $doc : Object:=This._doc("BERTH PLAN"; cs.Clock.me.iso($fromMin); String($days)+"-day operating plan"; "Harbour master's office"; "From "+cs.Clock.me.label($fromMin)+"\nTo "+cs.Clock.me.label($toMin))
	var $berth : cs.BerthEntity
	For each ($berth; ds.Berth.all().orderBy("sortOrder"))
		This._row($doc; "h"; [$berth.name+"  ("+String($berth.quayLength)+" m, depth "+String($berth.depth)+" m)"])
		This._row($doc; "th"; ["Vessel"; "From"; "To"; "Agent"; "Status"])
		var $r : cs.ReservationEntity
		For each ($r; ds.Reservation.query("berthID = :1 and status # :2 and startMin < :3 and endMin > :4"; $berth.ID; "Released"; $toMin; $fromMin).orderBy("startMin"))
			This._row($doc; "tr"; [$r.portCall.vessel.name; cs.Clock.me.label($r.startMin); cs.Clock.me.label($r.endMin); $r.portCall.agent.code; $r.portCall.status])
		End for each
	End for each
	$doc.footer:="Times are port local. Subject to weather and tide."
	return $doc

Function statement($agent : cs.AgentEntity; $asOfMin : Integer) : Object
	var $doc : Object:=This._doc("STATEMENT OF ACCOUNT"; $agent.code; "Open invoices"; $agent.name+"\n"+$agent.email; "As of "+cs.Clock.me.iso($asOfMin))
	This._row($doc; "th"; ["Invoice and vessel"; "Issued"; "Age (days)"; "Currency"; "Amount"])
	var $totals : Object:={}
	var $i : cs.InvoiceEntity
	For each ($i; ds.Invoice.query("status = :1 and portCall.agentID = :2"; "Issued"; $agent.ID).orderBy("issuedMin"))
		This._row($doc; "tr"; [$i.number+"  "+$i.portCall.vessel.name; cs.Clock.me.iso($i.issuedMin); String(($asOfMin-$i.issuedMin)\1440); $i.currency; cs.Money.me.text($i.totalAmount; "")])
		$totals[$i.currency]:=Num($totals[$i.currency])+$i.totalAmount
	End for each
	var $currency : Text
	For each ($currency; $totals)
		This._row($doc; "total"; [""; ""; ""; "Due "+$currency; cs.Money.me.text(cs.Money.me.round2($totals[$currency]); "")])
	End for each
	$doc.footer:="Currencies are not converted or combined."
	return $doc

Function rowHeight($row : Object) : Integer
	return ($row.kind="fig") ? 70 : (($row.kind="h") ? 26 : 17)

// Splits rows into pages; a section heading is never left at the foot of a page.
Function paginate($doc : Object) : Collection
	var $pages : Collection:=[[]]
	var $used : Integer:=130
	var $row : Object
	var $header : Object:=Null
	For each ($row; $doc.rows)
		Case of
			: ($row.kind="h")
				$header:=Null
			: ($row.kind="th")
				$header:=$row
		End case
		var $need : Integer:=This.rowHeight($row)+((($row.kind="h") || ($row.kind="th")) ? 34 : 0)
		If (($used+$need)>This.pageBudget)
			$pages.push([])
			$used:=130
			// A table that runs over repeats its column headings.
			If ($header#Null) && ($row.kind="tr")
				$pages[$pages.length-1].push($header)
				$used+=This.rowHeight($header)
			End if
		End if
		$pages[$pages.length-1].push($row)
		$used+=This.rowHeight($row)
	End for each
	return $pages

Function toPDF($doc : Object; $file : 4D.File) : Object
	Try
		If ($file.exists)
			$file.delete()
		End if
		SET PRINT OPTION(Paper option; "A4")
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		var $pages : Integer:=This._print($doc)
		If ($pages=0) || (Not($file.exists))
			return {success: False; message: "The PDF was not produced."}
		End if
		return {success: True; pages: $pages; path: $file.platformPath}
	Catch
		return {success: False; message: Last errors[0].message}
	End try

Function preview($doc : Object)
	SET PRINT PREVIEW(True)
	This._print($doc)
	SET PRINT PREVIEW(False)

Function _print($doc : Object) : Integer
	var $pages : Collection:=This.paginate($doc)
	OPEN PRINTING JOB
	If (OK=0)
		return 0
	End if
	var $n : Integer
	For ($n; 0; $pages.length-1)
		var $head : Object:=OB Copy($doc)
		$head.pageLabel:="Page "+String($n+1)+" of "+String($pages.length)
		Print form("DocHead"; $head)
		var $row : Object
		For each ($row; $pages[$n])
			Case of
				: ($row.kind="fig")
					Print form("DocFig"; {figure: $doc.figure})
				: ($row.kind="h")
					Print form("DocSection"; $row)
				Else
					Print form("DocRow"; $row)
			End case
		End for each
		Print form("DocFoot"; {footer: $doc.footer; port: $doc.port})
		If ($n<($pages.length-1))
			PAGE BREAK(>)
		End if
	End for
	CLOSE PRINTING JOB
	return $pages.length
