// Evidence run in the full 4D application: live API calls, sample PDFs and screenshots of the running forms.
// 4D --project=… --data=… --create-data --skip-onstartup --startup-method=DEV_Capture
var $name : Text:=Current process name
If ($name#"capture")
	var $id : Integer:=New process("DEV_Capture"; 0; "capture"; *)
	return
End if
ON ERR CALL("DEV_OnError")
SET MENU BAR(1)
var $shots : 4D.Folder:=Folder("/PACKAGE/docs/screenshots")
$shots.create()
var $pdfs : 4D.Folder:=Folder("/PACKAGE/docs/samples")
$pdfs.create()
Folder("/PACKAGE/Evidence").create()
cs.Prefs.me.use(Folder(fk logs folder).file("capture-preferences.json"))
var $now : Integer:=cs.Clock.me.at(Current date; ?08:00:00?)
cs.Seeder.new($now).run()

var $feeds : cs.Feeds:=cs.Feeds.me
var $api : Object:={ranAt: Timestamp; forecast: $feeds.refreshForecast(58.97; 5.73); rates: $feeds.refreshRates(); ports: $feeds.refreshPorts("Norway")}
File("/PACKAGE/Evidence/api-run.json").setText(JSON Stringify($api; *))

var $docs : cs.Documents:=cs.Documents.new()
var $invoice : cs.InvoiceEntity:=ds.Invoice.query("status # :1 and portCall.services.ID > 0"; "Void").orderBy("totalAmount desc").first()
var $call : cs.PortCallEntity:=$invoice.portCall
var $out : Object:={}
$out.invoice:=$docs.toPDF($docs.invoice($invoice); $pdfs.file("invoice.pdf"))
$out.dossier:=$docs.toPDF($docs.dossier($call); $pdfs.file("port-call-dossier.pdf"))
$out.berthPlan:=$docs.toPDF($docs.berthPlan($now-1440; 14); $pdfs.file("berth-plan.pdf"))
var $agent : cs.AgentEntity:=ds.Invoice.query("status = :1"; "Issued").first().portCall.agent
$out.statement:=$docs.toPDF($docs.statement($agent; $now); $pdfs.file("agent-statement.pdf"))
var $key : Text
For each ($key; $out)
	OB REMOVE($out[$key]; "path")  // evidence is published; keep local paths out of it
End for each
File("/PACKAGE/Evidence/pdf-run.json").setText(JSON Stringify($out; *))

var $shell : cs.Shell:=cs.Shell.new()
$shell.capture:={folder: $shots; step: -1}
var $window : Integer:=Open form window("Shell"; Plain form window; 40; 60)
DIALOG("Shell"; $shell)
CLOSE WINDOW($window)
QUIT 4D
