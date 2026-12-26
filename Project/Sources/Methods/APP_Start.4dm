// Opens the application shell in its own process; safe to run again.
var $name : Text:=Current process name
If ($name#"PortFlow")
	var $id : Integer:=New process("APP_Start"; 0; "PortFlow"; *)
	BRING TO FRONT($id)
	return
End if
SET MENU BAR(1)
// Loads the synthetic port only into an empty data file; existing records are never touched.
var $result : Object:=cs.Seeder.new(cs.Clock.me.at(Current date; ?08:00:00?)).run()
If (Not($result.success))
	ALERT("The demonstration data could not be created:\n"+$result.message)
	return
End if
var $window : Integer:=Open form window("Shell"; Plain form window; Horizontally centered; Vertically centered)
DIALOG("Shell"; cs.Shell.new())
CLOSE WINDOW($window)
