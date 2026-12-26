// User preferences live in a JSON file in the user's preferences folder, never in the business data.
property file; values : Variant

singleton Class constructor()
	This.file:=Folder(fk user preferences folder).folder("PortFlow").file("preferences.json")
	This.values:=Null

Function defaults() : Object
	return {appearance: "System"; theme: "Harbour"; accent: "Theme"; density: "Comfortable"; landingPage: 1; currency: "EUR"; portName: "Port of Skerryhaven"; latitude: 58.97; longitude: 5.73; showWeather: True; showUtilisation: True; savedSearches: []; history: []; recent: []}

Function use($file : 4D.File)
	This.file:=$file
	This.values:=Null

Function data() : Object
	If (This.values=Null)
		var $values : Object:=This.defaults()
		If (This.file.exists)
			Try
				var $stored : Object:=JSON Parse(This.file.getText())
				var $key : Text
				For each ($key; $stored)
					$values[$key]:=$stored[$key]
				End for each
			Catch
				// An unreadable file falls back to defaults and is rewritten on the next change.
				LOG EVENT(Into system standard outputs; "PortFlow: preferences file unreadable, using defaults.\n")
			End try
		End if
		This.values:=$values
	End if
	return This.values

Function set($key : Text; $value : Variant)
	This.data()[$key]:=$value
	This.file.setText(JSON Stringify(This.values; *))

// Most recent first, without duplicates, at most $limit entries.
Function remember($key : Text; $entry : Text; $limit : Integer)
	If ($entry="")
		return
	End if
	var $list : Collection:=[$entry].combine(This.data()[$key].filter(Formula($1.value#$2); $entry))
	This.set($key; $list.slice(0; $limit))
