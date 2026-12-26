// SVG pictures for the planner, charts and diagrams, drawn from stored records.
singleton Class constructor()

Function esc($text : Text) : Text
	return Replace string(Replace string(Replace string(Replace string($text; "&"; "&amp;"); "<"; "&lt;"); ">"; "&gt;"); "\""; "&quot;")

Function n($value : Real) : Text
	return Replace string(String(Round($value; 1)); ","; ".")

Function picture($width : Integer; $height : Integer; $body : Text) : Picture
	var $svg : Text:="<svg xmlns=\"http://www.w3.org/2000/svg\" width=\""+String($width)+"\" height=\""+String($height)+"\" viewBox=\"0 0 "+String($width)+" "+String($height)+"\" font-family=\"Helvetica\">"+$body+"</svg>"
	var $picture : Picture
	var $root : Text:=DOM Parse XML variable($svg)
	If (OK=1)
		SVG EXPORT TO PICTURE($root; $picture; Copy XML data source)
		DOM CLOSE XML($root)
	End if
	return $picture

Function rect($x : Real; $y : Real; $w : Real; $h : Real; $fill : Text; $extra : Text) : Text
	return "<rect x=\""+This.n($x)+"\" y=\""+This.n($y)+"\" width=\""+This.n($w)+"\" height=\""+This.n($h)+"\" fill=\""+$fill+"\" "+$extra+"/>"

Function text($x : Real; $y : Real; $value : Text; $size : Integer; $fill : Text; $extra : Text) : Text
	return "<text x=\""+This.n($x)+"\" y=\""+This.n($y)+"\" font-size=\""+String($size)+"\" fill=\""+$fill+"\" "+$extra+">"+This.esc($value)+"</text>"

Function line($x1 : Real; $y1 : Real; $x2 : Real; $y2 : Real; $stroke : Text; $extra : Text) : Text
	return "<line x1=\""+This.n($x1)+"\" y1=\""+This.n($y1)+"\" x2=\""+This.n($x2)+"\" y2=\""+This.n($y2)+"\" stroke=\""+$stroke+"\" "+$extra+"/>"

Function statusColour($status : Text) : Text
	var $c : Object:={Expected: "#8E9AA4"; Scheduled: "#4A78B5"; Arrived: "#7B61A8"; Berthed: "#0F8B8D"; Working: "#2F9E6D"; Completed: "#B7791F"; Departed: "#6F7F8A"; Cancelled: "#A05050"}
	return String($c[$status])

// Geometry shared with the click handler.
Function plannerGeometry() : Object
	return {width: 1050; left: 140; top: 34; lane: 66; days: 4}

Function plannerMinutes($x : Real; $fromMin : Integer) : Integer
	var $g : Object:=This.plannerGeometry()
	var $raw : Real:=$fromMin+((($x-$g.left)/($g.width-$g.left))*($g.days*1440))
	return Round($raw/30; 0)*30

Function planner($fromMin : Integer; $nowMin : Integer; $selectedCallID : Integer; $t : Object) : Picture
	var $g : Object:=This.plannerGeometry()
	var $toMin : Integer:=$fromMin+($g.days*1440)
	var $scale : Real:=($g.width-$g.left)/($g.days*1440)
	var $berths : cs.BerthSelection:=ds.Berth.all().orderBy("sortOrder")
	var $height : Integer:=$g.top+($berths.length*$g.lane)+4
	var $s : Text:=This.rect(0; 0; $g.width; $height; $t.card; "")
	var $lane : Integer:=0
	var $berth : cs.BerthEntity
	For each ($berth; $berths)
		var $y : Real:=$g.top+($lane*$g.lane)
		$s+=This.rect($g.left; $y; $g.width-$g.left; $g.lane-2; (($lane%2)=0) ? $t.alt : $t.card; "id=\"b_"+String($berth.ID)+"\"")
		$s+=This.text(10; $y+26; $berth.name; 13; $t.ink; "font-weight=\"bold\"")
		$s+=This.text(10; $y+44; String($berth.quayLength)+" m · depth "+String($berth.depth)+" m"; 10; $t.muted; "")
		$lane+=1
	End for each
	var $d : Integer
	For ($d; 0; $g.days-1)
		var $x : Real:=$g.left+($d*1440*$scale)
		$s+=This.line($x; 8; $x; $height; $t.line; "stroke-width=\"1.5\"")
		$s+=This.text($x+6; 18; Substring(cs.Clock.me.label($fromMin+($d*1440)); 1; 6); 12; $t.ink; "font-weight=\"bold\"")
		var $h : Integer
		For ($h; 6; 18; 6)
			$s+=This.line($x+($h*60*$scale); $g.top; $x+($h*60*$scale); $height; $t.line; "stroke-dasharray=\"2 4\"")
			$s+=This.text($x+($h*60*$scale)-6; 30; String($h; "00"); 9; $t.muted; "")
		End for
	End for
	$lane:=0
	For each ($berth; $berths)
		$y:=$g.top+($lane*$g.lane)
		var $r : cs.ReservationEntity
		For each ($r; ds.Reservation.query("berthID = :1 and status # :2 and startMin < :3 and endMin > :4"; $berth.ID; "Released"; $toMin; $fromMin).orderBy("startMin"))
			var $x1 : Real:=$g.left+((($r.startMin>$fromMin) ? ($r.startMin-$fromMin) : 0)*$scale)
			var $x2 : Real:=$g.left+(((($r.endMin<$toMin) ? $r.endMin : $toMin)-$fromMin)*$scale)
			var $call : cs.PortCallEntity:=$r.portCall
			var $sel : Boolean:=($call.ID=$selectedCallID)
			var $id : Text:="id=\"r_"+String($r.ID)+"\""
			$s+=This.rect($x1+1; $y+8; $x2-$x1-2; $g.lane-18; This.statusColour($call.status); $id+" rx=\"6\""+($sel ? (" stroke=\""+$t.ink+"\" stroke-width=\"3\"") : ""))
			var $chars : Integer:=($x2-$x1-10)/6.6
			If ($chars>3)
				$s+=This.text($x1+7; $y+27; Substring($call.vessel.name; 1; $chars); 11; "#FFFFFF"; "id=\"t_"+String($r.ID)+"\" font-weight=\"bold\"")
				$s+=This.text($x1+7; $y+42; Substring($call.status+" "+cs.Clock.me.hhmm($r.startMin); 1; $chars); 9; "#FFFFFF"; "id=\"u_"+String($r.ID)+"\"")
			End if
		End for each
		// The requested window of a selected, unberthed call, shown dashed on every lane it physically fits.
		If ($selectedCallID>0)
			var $wanted : cs.PortCallEntity:=ds.PortCall.get($selectedCallID)
			If ($wanted#Null) && ($wanted.liveReservation()=Null) && ($wanted.isOpen) && (cs.BerthPlanner.me.fitProblems($wanted.vessel; $berth).length=0)
				var $free : Boolean:=(cs.BerthPlanner.me.clashes($berth.ID; $wanted.etaMin; $wanted.etdMin; $wanted.ID).length=0)
				var $w1 : Real:=$g.left+(($wanted.etaMin-$fromMin)*$scale)
				var $w2 : Real:=$g.left+(($wanted.etdMin-$fromMin)*$scale)
				If ($w2>$g.left) && ($w1<$g.width)
					$w1:=($w1<$g.left) ? $g.left : $w1
					$s+=This.rect($w1; $y+3; $w2-$w1; $g.lane-8; "none"; "stroke=\""+($free ? $t.good : $t.bad)+"\" stroke-width=\"2\" stroke-dasharray=\"6 4\" rx=\"6\"")
				End if
			End if
		End if
		$lane+=1
	End for each
	If ($nowMin>=$fromMin) && ($nowMin<$toMin)
		var $xn : Real:=$g.left+(($nowMin-$fromMin)*$scale)
		$s+=This.line($xn; $g.top-4; $xn; $height; $t.bad; "stroke-width=\"2\"")
	End if
	return This.picture($g.width; $height; $s)

// Horizontal bars: quay occupancy over the last 30 days.
Function utilisation($rows : Collection; $width : Integer; $t : Object) : Picture
	var $s : Text:=""
	var $i : Integer
	For ($i; 0; $rows.length-1)
		var $y : Integer:=$i*26
		var $track : Integer:=$width-190
		$s+=This.text(0; $y+15; $rows[$i].name; 11; $t.ink; "")
		$s+=This.rect(130; $y+4; $track; 14; $t.alt; "rx=\"4\"")
		$s+=This.rect(130; $y+4; $track*$rows[$i].value; 14; $t.accent; "rx=\"4\"")
		$s+=This.text($width-52; $y+15; String(Round($rows[$i].value*100; 0))+" %"; 11; $t.muted; "")
	End for
	return This.picture($width; ($rows.length*26)+4; $s)

Function weather($hours : Collection; $width : Integer; $height : Integer; $t : Object) : Picture
	If ($hours.length=0)
		return This.picture($width; $height; This.text(0; 20; "No forecast cached."; 12; $t.muted; "")+This.text(0; 38; "Use Settings ▸ Refresh forecast."; 11; $t.muted; ""))
	End if
	var $max : Real:=40
	var $row : Object
	For each ($row; $hours)
		$max:=($row.gustKn>$max) ? $row.gustKn : $max
	End for each
	var $step : Real:=$width/$hours.length
	var $base : Real:=$height-18
	var $s : Text:=""
	var $i : Integer
	For ($i; 0; $hours.length-1)
		var $h : Real:=($hours[$i].windKn/$max)*($base-6)
		var $g : Real:=($hours[$i].gustKn/$max)*($base-6)
		$s+=This.rect($i*$step; $base-$g; $step-1; $g; $t.line; "")
		$s+=This.rect($i*$step; $base-$h; $step-1; $h; ($hours[$i].gustKn>=30) ? $t.warn : $t.accent; "")
		If (($i%12)=0)
			$s+=This.text($i*$step; $height-4; cs.Clock.me.label($hours[$i].hourMin); 9; $t.muted; "")
		End if
	End for
	var $limit : Real:=$base-((30/$max)*($base-6))
	$s+=This.line(0; $limit; $width; $limit; $t.bad; "stroke-dasharray=\"4 4\"")+This.text($width-90; $limit-3; "30 kn gust limit"; 9; $t.bad; "")
	return This.picture($width; $height; $s)

// Port-call lifecycle with recorded times.
Function lifecycle($call : cs.PortCallEntity; $width : Integer; $t : Object) : Picture
	var $steps : Collection:=["Expected"; "Scheduled"; "Arrived"; "Berthed"; "Working"; "Completed"; "Departed"]
	var $reached : Integer:=$steps.indexOf($call.status)
	var $gap : Real:=($width-50)/($steps.length-1)
	var $times : Object:={Arrived: $call.ataMin; Berthed: $call.atbMin; Departed: $call.atdMin}
	var $s : Text:=""
	var $i : Integer
	For ($i; 0; $steps.length-1)
		var $x : Real:=25+($i*$gap)
		var $on : Boolean:=($i<=$reached)
		If ($i>0)
			$s+=This.line($x-$gap; 14; $x; 14; $on ? $t.accent : $t.line; "stroke-width=\"3\"")
		End if
		$s+="<circle cx=\""+This.n($x)+"\" cy=\"14\" r=\""+(($i=$reached) ? "9" : "6")+"\" fill=\""+($on ? $t.accent : $t.card)+"\" stroke=\""+($on ? $t.accent : $t.line)+"\" stroke-width=\"2\"/>"
		$s+=This.text($x; 38; $steps[$i]; 10; ($i=$reached) ? $t.ink : $t.muted; "text-anchor=\"middle\"")
		If (Num($times[$steps[$i]])>0)
			$s+=This.text($x; 51; cs.Clock.me.label($times[$steps[$i]]); 9; $t.muted; "text-anchor=\"middle\"")
		End if
	End for
	If ($call.status="Cancelled")
		$s:=This.text(25; 24; "Cancelled — berth released"; 13; $t.bad; "font-weight=\"bold\"")
	End if
	return This.picture($width; 56; $s)
