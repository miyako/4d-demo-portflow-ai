// Invoices copy their lines, rates and exchange rate at issue time: an issued document never changes
// when tariffs or rates do. Corrections void the invoice and issue a new version.
singleton Class constructor()

Function tariffAt($min : Integer) : cs.TariffEntity
	return ds.Tariff.query("validFromMin <= :1"; $min).orderBy("validFromMin desc").first()

Function live($call : cs.PortCallEntity) : cs.InvoiceEntity
	return ds.Invoice.query("portCallID = :1 and status # :2"; $call.ID; "Void").first()

// Charges in the base currency (EUR) computed from the call's records.
Function charges($call : cs.PortCallEntity) : Collection
	var $t : cs.TariffEntity:=$call.tariff
	var $lines : Collection:=[]
	This._line($lines; "Port dues"; "Port dues on gross tonnage"; $call.vessel.grossTonnage; "GT"; $t.duesPerGT)
	If ($call.atbMin>0) && ($call.atdMin>$call.atbMin)
		var $hours : Real:=Round(($call.atdMin-$call.atbMin)/60; 2)
		This._line($lines; "Berthage"; "Quay occupation "+String($call.vessel.loa)+" m × "+String($hours)+" h"; Round($call.vessel.loa*$hours; 2); "m·h"; $t.berthPerMetreHour)
	End if
	var $order : cs.ServiceOrderEntity
	For each ($order; $call.services.query("status = :1"; "Done").orderBy("doneMin asc"))
		This._line($lines; "Services"; $order.serviceType.name; $order.quantity; $order.serviceType.unit; $order.unitPrice)
	End for each
	var $d : Object:=cs.Demurrage.me.forCall($call; cs.Clock.me.now())
	If ($d.amount>0)
		This._line($lines; "Demurrage"; "Laytime exceeded by "+String($d.excessHours)+" h"; $d.excessHours; "h"; $t.demurragePerHour)
	End if
	If ($d.amount<0)
		This._line($lines; "Despatch"; "Despatch credit for "+String(Abs($d.excessHours))+" h saved"; Abs($d.excessHours); "h"; -$t.despatchPerHour)
	End if
	return $lines

Function _line($lines : Collection; $category : Text; $label : Text; $quantity : Real; $unit : Text; $price : Real)
	$lines.push({category: $category; label: $label; quantity: $quantity; unit: $unit; unitPrice: $price; amount: cs.Money.me.round2($quantity*$price)})

Function totals($lines : Collection; $taxRate : Real; $fx : Real) : Object
	var $net : Real:=0
	var $line : Object
	For each ($line; $lines)
		$net:=$net+cs.Money.me.round2($line.amount*$fx)
	End for each
	$net:=cs.Money.me.round2($net)
	var $tax : Real:=cs.Money.me.round2($net*$taxRate/100)
	return {net: $net; tax: $tax; total: cs.Money.me.round2($net+$tax)}

// Idempotent: a call that already has a live invoice returns it instead of billing twice.
Function issue($call : cs.PortCallEntity; $currency : Text; $atMin : Integer; $actor : Text) : Object
	$call.reload()
	var $existing : cs.InvoiceEntity:=This.live($call)
	If ($existing#Null)
		return {success: True; invoiceID: $existing.ID; existing: True}
	End if
	If ($call.status#"Departed")
		return {success: False; message: "An invoice is issued once the vessel has departed (call is "+$call.status+")."}
	End if
	var $fx : Real:=1
	var $fxDate : Text:=""
	If ($currency#"EUR")
		var $rate : cs.FxRateEntity:=ds.FxRate.query("quote = :1"; $currency).orderBy("rateDate desc").first()
		If ($rate=Null)
			return {success: False; message: "No cached exchange rate for "+$currency+". Refresh rates in Settings."}
		End if
		$fx:=$rate.rate
		$fxDate:=$rate.rateDate
	End if
	return cs.Db.me.atomic(Formula(cs.BillingService.me._issue($call; $currency; $fx; $fxDate; $atMin; $actor)))

Function _issue($call : cs.PortCallEntity; $currency : Text; $fx : Real; $fxDate : Text; $atMin : Integer; $actor : Text) : Object
	var $previous : cs.InvoiceEntity:=ds.Invoice.query("portCallID = :1"; $call.ID).orderBy("version desc").first()
	var $lines : Collection:=This.charges($call)
	// Convert first, so that quantity × printed unit price equals each printed amount.
	var $item : Object
	For each ($item; $lines)
		$item.unitPrice:=Round($item.unitPrice*$fx; 4)
		$item.amount:=cs.Money.me.round2($item.quantity*$item.unitPrice)
	End for each
	var $totals : Object:=This.totals($lines; $call.tariff.taxRate; 1)
	var $invoice : cs.InvoiceEntity:=ds.Invoice.new()
	$invoice.number:="INV-"+String(Year of(cs.Clock.me.day($atMin)))+"-"+String(cs.Db.me.nextNumber("invoice"); "0000")
	$invoice.portCall:=$call
	$invoice.issuedMin:=$atMin
	$invoice.status:="Issued"
	$invoice.currency:=$currency
	$invoice.fxRate:=$fx
	$invoice.fxDate:=$fxDate
	$invoice.netAmount:=$totals.net
	$invoice.taxAmount:=$totals.tax
	$invoice.totalAmount:=$totals.total
	$invoice.billedTo:=$call.agent.name
	$invoice.version:=($previous=Null) ? 1 : ($previous.version+1)
	$invoice.replacesNumber:=($previous=Null) ? "" : $previous.number
	cs.Db.me.save($invoice)
	var $i : Integer:=0
	var $source : Object
	For each ($source; $lines)
		$i:=$i+1
		var $line : cs.InvoiceLineEntity:=ds.InvoiceLine.new()
		$line.invoice:=$invoice
		$line.position:=$i
		$line.category:=$source.category
		$line.label:=$source.label
		$line.quantity:=$source.quantity
		$line.unit:=$source.unit
		$line.unitPrice:=$source.unitPrice
		$line.amount:=$source.amount
		cs.Db.me.save($line)
	End for each
	cs.Audit.me.log($call; "Invoice"; $invoice.number+" issued, "+cs.Money.me.text($totals.total; $currency); $atMin; $actor)
	return {invoiceID: $invoice.ID}

Function settle($invoice : cs.InvoiceEntity; $atMin : Integer; $actor : Text) : Object
	$invoice.reload()
	If ($invoice.status#"Issued")
		return {success: False; message: "Only an issued invoice can be marked paid (it is "+$invoice.status+")."}
	End if
	return cs.Db.me.atomic(Formula(cs.BillingService.me._status($invoice; "Paid"; ""; $atMin; $actor)))

Function void($invoice : cs.InvoiceEntity; $reason : Text; $atMin : Integer; $actor : Text) : Object
	$invoice.reload()
	If ($invoice.status#"Issued") || ($reason="")
		return {success: False; message: "Voiding needs an unpaid issued invoice and a reason."}
	End if
	return cs.Db.me.atomic(Formula(cs.BillingService.me._status($invoice; "Void"; $reason; $atMin; $actor)))

Function _status($invoice : cs.InvoiceEntity; $status : Text; $reason : Text; $atMin : Integer; $actor : Text) : Object
	$invoice.status:=$status
	$invoice.voidReason:=$reason
	cs.Db.me.save($invoice)
	cs.Audit.me.log($invoice.portCall; "Invoice"; $invoice.number+" "+Lowercase($status)+(($reason="") ? "" : (": "+$reason)); $atMin; $actor)
	return {}
