// Second launch on the same data file: what TEST_Run committed must still be there.
var $report : Object:={results: []; failed: 0}
var $mark : Object:=JSON Parse(File("/PACKAGE/Evidence/reopen-mark.json").getText())
var $call : cs.PortCallEntity:=ds.PortCall.query("ref = :1"; "PC-DEMO1").first()
TEST_Check($report; "reopen: demo call persisted as Departed"; $call.status="Departed"; $call.status)
var $invoice : cs.InvoiceEntity:=ds.Invoice.query("number = :1"; $mark.number).first()
TEST_Check($report; "reopen: invoice total unchanged"; ($invoice#Null) && ($invoice.totalAmount=$mark.total); JSON Stringify($mark))
TEST_Check($report; "reopen: record counts unchanged"; (ds.PortCall.all().length=$mark.calls) && (ds.PortEvent.all().length=$mark.events); String(ds.PortCall.all().length))
TEST_Check($report; "reopen: seeding again changes nothing"; cs.Seeder.new(0).run().skipped=True; "")
$report.total:=$report.results.length
$report.passed:=$report.total-$report.failed
File("/PACKAGE/Evidence/reopen-results.json").setText(JSON Stringify($report; *))
LOG EVENT(Into system standard outputs; "PortFlow reopen: "+String($report.passed)+"/"+String($report.total)+" passed\n")
QUIT 4D(($report.failed=0) ? 0 : 1)
