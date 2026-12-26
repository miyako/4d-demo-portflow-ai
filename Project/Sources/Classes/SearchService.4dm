// Global search over persisted records. All values are passed as query placeholders.
singleton Class constructor()

Function kinds() : Collection
	return ["Everything"; "Port calls"; "Cargo"; "Customs"; "Invoices"]

// criteria: {text; kind; status; berthID; fromMin; toMin}
Function run($c : Object) : Collection
	var $out : Collection:=[]
	var $text : Text:="@"+String($c.text)+"@"
	var $from : Integer:=Num($c.fromMin)
	var $to : Integer:=(Num($c.toMin)>0) ? Num($c.toMin) : 2000000000
	var $status : Text:=String($c.status)
	var $berth : Integer:=Num($c.berthID)
	var $kind : Text:=(String($c.kind)="") ? "Everything" : String($c.kind)
	var $calls : cs.PortCallSelection:=ds.PortCall.query("etaMin >= :1 and etaMin <= :2"; $from; $to)
	If ($berth>0)
		$calls:=$calls.and(ds.Reservation.query("berthID = :1 and status # :2"; $berth; "Released").portCall)
	End if
	If ($kind="Everything") || ($kind="Port calls")
		var $hit : cs.PortCallSelection:=$calls.and(ds.PortCall.query("ref = :1 or vessel.name = :1 or vessel.imo = :1 or agent.name = :1 or originLocode = :1"; $text))
		If ($status#"")
			$hit:=$hit.query("status = :1"; $status)
		End if
		var $call : cs.PortCallEntity
		For each ($call; $hit)
			$out.push({kind: "Port call"; title: $call.vessel.name+" · "+$call.ref; detail: $call.agent.name+" · "+$call.berthName; status: $call.status; when: cs.Clock.me.label($call.etaMin); sort: $call.etaMin; callID: $call.ID})
		End for each
	End if
	If ($kind="Everything") || ($kind="Cargo")
		var $lines : cs.CargoLineSelection:=$calls.cargo.query("blNumber = :1 or description = :1 or portCall.vessel.name = :1"; $text)
		If ($status#"")
			$lines:=$lines.query("status = :1"; $status)
		End if
		var $line : cs.CargoLineEntity
		For each ($line; $lines)
			$out.push({kind: "Cargo"; title: $line.blNumber+" · "+$line.description; detail: $line.portCall.vessel.name+" · "+String($line.weightT)+" t "+Lowercase($line.direction); status: $line.status; when: cs.Clock.me.label($line.portCall.etaMin); sort: $line.portCall.etaMin; callID: $line.portCallID})
		End for each
	End if
	If ($kind="Everything") || ($kind="Customs")
		var $docs : cs.CustomsDocSelection:=$calls.customs.query("number = :1 or docType = :1 or portCall.vessel.name = :1"; $text)
		If ($status#"")
			$docs:=$docs.query("status = :1"; $status)
		End if
		var $doc : cs.CustomsDocEntity
		For each ($doc; $docs)
			$out.push({kind: "Customs"; title: $doc.number+" · "+$doc.docType; detail: $doc.portCall.vessel.name+(($doc.remark="") ? "" : (" · "+$doc.remark)); status: $doc.status; when: cs.Clock.me.label($doc.portCall.etaMin); sort: $doc.portCall.etaMin; callID: $doc.portCallID})
		End for each
	End if
	If ($kind="Everything") || ($kind="Invoices")
		var $invoices : cs.InvoiceSelection:=$calls.invoices.query("number = :1 or billedTo = :1 or portCall.vessel.name = :1"; $text)
		If ($status#"")
			$invoices:=$invoices.query("status = :1"; $status)
		End if
		var $invoice : cs.InvoiceEntity
		For each ($invoice; $invoices)
			$out.push({kind: "Invoice"; title: $invoice.number+" · "+cs.Money.me.text($invoice.totalAmount; $invoice.currency); detail: $invoice.billedTo+" · "+$invoice.portCall.vessel.name; status: $invoice.status; when: cs.Clock.me.label($invoice.issuedMin); sort: $invoice.issuedMin; callID: $invoice.portCallID})
		End for each
	End if
	return $out.orderBy("sort desc")

Function csv($rows : Collection) : Text
	var $lines : Collection:=["Kind,Title,Detail,Status,When"]
	var $row : Object
	For each ($row; $rows)
		var $cells : Collection:=[]
		var $value : Text
		For each ($value; [$row.kind; $row.title; $row.detail; $row.status; $row.when])
			// Guard against spreadsheet formula injection from free text.
			If (Position(Substring($value; 1; 1); "=+-@")>0) && ($value#"")
				$value:="'"+$value
			End if
			$cells.push("\""+Replace string($value; "\""; "\"\"")+"\"")
		End for each
		$lines.push($cells.join(","))
	End for each
	return $lines.join("\r\n")+"\r\n"
