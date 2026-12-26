// External information. Every record keeps its source URL and retrieval time.
// Feeds enrich the database; no business rule depends on a service being reachable.
property timeout : Variant

singleton Class constructor()
	This.timeout:=20

Function fetch($url : Text) : Object
	var $request : 4D.HTTPRequest
	Try
		$request:=4D.HTTPRequest.new($url; {method: "GET"; dataType: "text"; timeout: This.timeout}).wait(This.timeout+5)
		If ($request.response=Null)
			return {success: False; message: "No response from "+$url}
		End if
		If ($request.response.status#200)
			return {success: False; message: "HTTP "+String($request.response.status)+" from "+Split string($url; "?")[0]}
		End if
		var $body : Variant:=JSON Parse(String($request.response.body))
		If (Value type($body)#Is object)
			return {success: False; message: "Unexpected response format."}
		End if
		return {success: True; body: $body}
	Catch
		return {success: False; message: "Request failed: "+Last errors[0].message}
	End try

Function stamp() : Text
	return String(Current date; ISO date; Current time)

// "2026-12-26T13:00" → whole minutes on the application clock. Returns -1 when malformed.
Function isoToMin($iso : Text) : Integer
	If (Not(Match regex("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}$"; $iso)))
		return -1
	End if
	var $day : Date:=Add to date(!00-00-00!; Num(Substring($iso; 1; 4)); Num(Substring($iso; 6; 2)); Num(Substring($iso; 9; 2)))
	return cs.Clock.me.at($day; Time(Substring($iso; 12; 5)+":00"))

Function parseForecast($weather : Object; $marine : Object) : Collection
	var $out : Collection:=[]
	If ($weather.hourly=Null) || (Value type($weather.hourly.time)#Is collection)
		return $out
	End if
	var $waves : Object:={}
	var $i : Integer
	If ($marine#Null) && ($marine.hourly#Null) && (Value type($marine.hourly.time)=Is collection)
		For ($i; 0; $marine.hourly.time.length-1)
			$waves[String($marine.hourly.time[$i])]:=$marine.hourly.wave_height[$i]
		End for
	End if
	For ($i; 0; $weather.hourly.time.length-1)
		var $key : Text:=String($weather.hourly.time[$i])
		var $min : Integer:=This.isoToMin($key)
		If ($min>=0) && ($weather.hourly.wind_speed_10m[$i]#Null)
			$out.push({hourMin: $min; windKn: Num($weather.hourly.wind_speed_10m[$i]); gustKn: Num($weather.hourly.wind_gusts_10m[$i]); tempC: Num($weather.hourly.temperature_2m[$i]); visibilityKm: Round(Num($weather.hourly.visibility[$i])/1000; 1); waveM: ($waves[$key]=Null) ? -1 : Num($waves[$key])})
		End if
	End for
	return $out

Function parseRates($body : Object) : Collection
	var $out : Collection:=[]
	If ($body.base#"EUR") || (Value type($body.rates)#Is object)
		return $out
	End if
	var $quote : Text
	For each ($quote; $body.rates)
		If (Num($body.rates[$quote])>0)
			// JSON Parse turns ISO date strings into dates; keep the calendar day as text.
			var $day : Text:=(Value type($body.date)=Is date) ? Substring(String($body.date; ISO date); 1; 10) : String($body.date)
			$out.push({quote: $quote; rate: Num($body.rates[$quote]); rateDate: $day})
		End if
	End for each
	return $out

Function parsePorts($body : Object) : Collection
	var $out : Collection:=[]
	If (Value type($body.ports)#Is collection)
		return $out
	End if
	var $p : Object
	For each ($p; $body.ports)
		If (String($p.portName)#"") && (Value type($p.ycoord)=Is real) && (Abs(Num($p.ycoord))<=90) && (Abs(Num($p.xcoord))<=180)
			$out.push({portNumber: Num($p.portNumber); name: String($p.portName); country: String($p.countryName); locode: Replace string(String($p.unloCode); " "; ""); lat: Num($p.ycoord); lon: Num($p.xcoord); harborSize: String($p.harborSize)})
		End if
	End for each
	return $out

Function refreshForecast($lat : Real; $lon : Real) : Object
	var $where : Text:="latitude="+Replace string(String($lat); ","; ".")+"&longitude="+Replace string(String($lon); ","; ".")+"&forecast_days=5&timezone=auto"
	var $url : Text:="https://api.open-meteo.com/v1/forecast?"+$where+"&hourly=temperature_2m,wind_speed_10m,wind_gusts_10m,visibility&wind_speed_unit=kn"
	var $weather : Object:=This.fetch($url)
	If (Not($weather.success))
		return $weather
	End if
	var $marine : Object:=This.fetch("https://marine-api.open-meteo.com/v1/marine?"+$where+"&hourly=wave_height")
	var $rows : Collection:=This.parseForecast($weather.body; $marine.success ? $marine.body : Null)
	If ($rows.length=0)
		return {success: False; message: "The forecast response held no usable hours."}
	End if
	var $result : Object:=This._store(ds.Forecast; $rows; $url)
	If ($result.success) && (Not($marine.success))
		$result.message:="Wind stored; wave data unavailable ("+$marine.message+")."
	End if
	return $result

Function refreshRates() : Object
	var $url : Text:="https://api.frankfurter.dev/v1/latest?base=EUR&symbols=USD,GBP,NOK,DKK,SEK"
	var $response : Object:=This.fetch($url)
	If (Not($response.success))
		return $response
	End if
	var $rows : Collection:=This.parseRates($response.body)
	If ($rows.length=0)
		return {success: False; message: "The rate response was not usable."}
	End if
	return This._store(ds.FxRate; $rows; $url)

Function refreshPorts($countryName : Text) : Object
	var $url : Text:="https://msi.nga.mil/api/publications/world-port-index?output=json&countryName="+Replace string($countryName; " "; "%20")
	var $response : Object:=This.fetch($url)
	If (Not($response.success))
		return $response
	End if
	var $rows : Collection:=This.parsePorts($response.body)
	If ($rows.length=0)
		return {success: False; message: "No ports found for "+$countryName+"."}
	End if
	return This._store(ds.WorldPort; $rows; $url)

// Replaces the cache for one dataset atomically, so a failure keeps the previous data.
Function _store($dataclass : 4D.DataClass; $rows : Collection; $url : Text) : Object
	return cs.Db.me.atomic(Formula(cs.Feeds.me._replace($dataclass; $rows; $url)))

Function _replace($dataclass : 4D.DataClass; $rows : Collection; $url : Text) : Object
	$dataclass.all().drop()
	var $row : Object
	var $when : Text:=This.stamp()
	For each ($row; $rows)
		var $entity : 4D.Entity:=$dataclass.new()
		$entity.fromObject($row)
		$entity.source:=Substring($url; 1; 200)
		$entity.retrievedAt:=$when
		cs.Db.me.save($entity)
	End for each
	return {count: $rows.length}
