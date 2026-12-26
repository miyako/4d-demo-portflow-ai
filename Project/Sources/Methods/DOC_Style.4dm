// Per-row typography of the shared document row form.
#DECLARE($form : Text)
If ($form="DocRow")
	var $head : Boolean:=(Form.kind="th")
	var $total : Boolean:=(Form.kind="total")
	OBJECT SET VISIBLE(*; "shade"; $head)
	OBJECT SET VISIBLE(*; "rule"; $total)
	OBJECT SET FONT STYLE(*; "c@"; ($head || $total) ? Bold : Plain)
	// A note or a two-cell history line may use the full width.
	If (Form.kind="note") || ((Form.c2="") && (Form.c3="") && (Form.c4="") && (Form.c5=""))
		OBJECT SET COORDINATES(*; "c1"; 0; 2; 555; 15)
	Else
		OBJECT SET COORDINATES(*; "c1"; 0; 2; 232; 15)
	End if
End if
