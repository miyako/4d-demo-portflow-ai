// Every screen colour comes from here. Printed documents have their own fixed palette.
singleton Class constructor()

Function names() : Collection
	return ["Harbour"; "Basalt"; "Beacon"]

Function accents() : Collection
	return ["Theme"; "Teal"; "Coral"; "Amber"; "Violet"]

Function isDark($appearance : Text; $system : Text) : Boolean
	return ($appearance="Dark") || (($appearance="System") && ($system="dark"))

Function tokens($theme : Text; $accent : Text; $dark : Boolean) : Object
	var $base : Object:={Harbour: {side: "#0E2A3B"; accent: "#0F8B8D"}; Basalt: {side: "#22252B"; accent: "#4A6FA5"}; Beacon: {side: "#3A1F1C"; accent: "#C8553D"}}
	var $pick : Object:=($base[$theme]=Null) ? $base.Harbour : $base[$theme]
	var $accents : Object:={Teal: "#0F8B8D"; Coral: "#C8553D"; Amber: "#B7791F"; Violet: "#6B5CA5"}
	var $t : Object:={side: $pick.side; sideText: "#F2F5F7"; sideMuted: "#8FA3B0"; accent: ($accents[$accent]=Null) ? $pick.accent : $accents[$accent]; dark: $dark}
	If ($dark)
		$t.page:="#14191E"
		$t.card:="#1D242B"
		$t.alt:="#222A32"
		$t.ink:="#E8EDF0"
		$t.muted:="#93A1AC"
		$t.line:="#303A44"
	Else
		$t.page:="#EEF1F3"
		$t.card:="#FFFFFF"
		$t.alt:="#F6F8F9"
		$t.ink:="#17252E"
		$t.muted:="#5F717D"
		$t.line:="#D5DDE2"
	End if
	$t.good:="#2F9E6D"
	$t.warn:="#D08A1F"
	$t.bad:="#C8453D"
	return $t
