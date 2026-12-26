// Writes two records and then fails, to prove that Db.atomic leaves neither behind.
#DECLARE($call : cs.PortCallEntity) : Object
cs.Audit.me.log($call; "Test"; "must be rolled back"; 1; "test")
var $line : cs.InvoiceLineEntity:=ds.InvoiceLine.new()
$line.invoiceID:=ds.Invoice.all().first().ID
$line.label:="must be rolled back"
cs.Db.me.save($line)
throw(1999; "Deliberate failure after two writes")
