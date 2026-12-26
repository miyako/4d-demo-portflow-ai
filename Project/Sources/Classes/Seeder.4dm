// Deterministic synthetic data for a fictional port. The same anchor minute always produces the same records.
property anchor; state : Variant

Class constructor($anchorMin : Integer)
	This.anchor:=$anchorMin
	This.state:=20261

// Linear congruential generator, so the dataset does not depend on 4D's Random.
Function next($bound : Integer) : Integer
	This.state:=((This.state*75)+74)%65537
	return This.state%$bound

Function pick($list : Collection) : Variant
	return $list[This.next($list.length)]

Function isEmpty() : Boolean
	return ds.Berth.all().length=0

Function run() : Object
	If (Not(This.isEmpty()))
		return {success: True; skipped: True}
	End if
	var $me : cs.Seeder:=This
	return cs.Db.me.atomic(Formula($me._seed()))

// Demonstration reset. Only the explicit, confirmed command in Settings calls this.
Function reset() : Object
	var $me : cs.Seeder:=This
	var $result : Object:=cs.Db.me.atomic(Formula($me._wipe()))
	return $result.success ? This.run() : $result

Function _wipe() : Object
	var $name : Text
	For each ($name; ["PortEvent"; "InvoiceLine"; "Invoice"; "ServiceOrder"; "Booking"; "CustomsDoc"; "CargoLine"; "Reservation"; "PortCall"; "Vessel"; "Agent"; "Berth"; "Tariff"; "StorageYard"; "Asset"; "ServiceType"; "Counter"])
		var $all : 4D.EntitySelection:=ds[$name].all()
		If ($all.drop().length>0)
			throw(1010; "Records are locked in "+$name+"; reset cancelled.")
		End if
	End for each
	return {}

Function _make($dataclass : 4D.DataClass; $values : Object) : 4D.Entity
	var $e : 4D.Entity:=$dataclass.new()
	var $key : Text
	For each ($key; $values)
		$e[$key]:=$values[$key]
	End for each
	cs.Db.me.save($e)
	return $e

Function _seed() : Object
	This._reference()
	This._calls()
	This._scenarios()
	return {calls: ds.PortCall.all().length}

Function _reference()
	var $r : Collection
	For each ($r; [["NSA"; "Nordsund Shipping Agency"; "NO"]; ["BFM"; "Brattfjord Maritime"; "NO"]; ["CLS"; "Calder Line Services"; "GB"]; ["HVA"; "Havneagent Vest"; "DK"]; ["ORS"; "Orkney Roll Services"; "GB"]; ["KTA"; "Kittiwake Agencies"; "NL"]])
		This._make(ds.Agent; {code: $r[0]; name: $r[1]; country: $r[2]; email: "ops@"+Lowercase($r[0])+".example"})
	End for each
	var $agents : cs.AgentSelection:=ds.Agent.all().orderBy("code")
	// name, type, LOA, beam, draft, GT, flag
	var $i : Integer:=0
	For each ($r; [["Selkie"; "General"; 89; 13.6; 5.2; 2860; "NO"]; ["Tern of Brae"; "General"; 99; 15.2; 5.9; 3990; "GB"]; ["Kvitholmen"; "Reefer"; 108; 16.4; 6.4; 4950; "NO"]; ["Iskald"; "Reefer"; 122; 18.0; 7.1; 6720; "NL"]; ["Marigold Fisher"; "Tanker"; 101; 17.2; 6.6; 4180; "GB"]; ["Solvang"; "Tanker"; 118; 19.0; 7.6; 6920; "DK"]; ["Fulmar Bay"; "RoRo"; 135; 21.6; 5.8; 9870; "GB"]; ["Vestfjord Trader"; "RoRo"; 142; 22.4; 6.1; 11240; "NO"]; ["Havsula"; "Container"; 139; 21.8; 7.9; 9400; "DK"]; ["Calder Meridian"; "Container"; 158; 24.0; 8.6; 13850; "GB"]; ["Ansgar"; "Bulk"; 112; 17.8; 7.2; 5600; "DK"]; ["Grey Petrel"; "Bulk"; 144; 22.0; 8.8; 11900; "NL"]; ["Lyngholm"; "General"; 84; 12.8; 4.8; 2340; "DK"]; ["Sula Venture"; "Offshore"; 78; 17.0; 5.6; 3100; "NO"]; ["North Gannet"; "Offshore"; 92; 20.0; 6.3; 4600; "GB"]; ["Aurora Skerry"; "Passenger"; 182; 26.0; 6.2; 28600; "NL"]; ["Ramsøy"; "Bulk"; 96; 15.4; 6.0; 3650; "NO"]; ["Eider Sound"; "Container"; 121; 19.4; 7.0; 7100; "NL"]; ["Holm Carrier"; "General"; 105; 16.0; 6.3; 4400; "GB"]; ["Polar Kittiwake"; "Reefer"; 94; 15.0; 5.7; 3500; "NO"]])
		This._make(ds.Vessel; {name: $r[0]; vesselType: $r[1]; loa: $r[2]; beam: $r[3]; draft: $r[4]; grossTonnage: $r[5]; flag: $r[6]; imo: "IMO"+String(9700100+($i*37)); agentID: $agents[$i%$agents.length].ID})
		$i:=$i+1
	End for each
	$i:=0
	For each ($r; [["N1"; "North Quay 1"; 185; 9.5; 26; "Container,General,Bulk"]; ["N2"; "North Quay 2"; 135; 8.0; 23; "General,Reefer,Bulk,Offshore,Container"]; ["S1"; "South Linkspan"; 195; 7.5; 28; "RoRo,Passenger,General"]; ["F1"; "Fish & Cold Pier"; 130; 7.8; 20; "Reefer,General,Offshore"]; ["T1"; "Tanker Jetty"; 130; 8.4; 21; "Tanker"]; ["W1"; "West Wall"; 100; 6.8; 21; "General,Offshore,Bulk,Reefer"]])
		$i:=$i+1
		This._make(ds.Berth; {code: $r[0]; name: $r[1]; quayLength: $r[2]; depth: $r[3]; maxBeam: $r[4]; cargoKinds: $r[5]; sortOrder: $i; revision: 1})
	End for each
	This._make(ds.Tariff; {code: "STD"; version: 1; validFromMin: -999999; currency: "EUR"; duesPerGT: 0.19; berthPerMetreHour: 0.085; demurragePerHour: 310; despatchPerHour: 140; taxRate: 25})
	This._make(ds.Tariff; {code: "STD"; version: 2; validFromMin: This.anchor-(60*1440); currency: "EUR"; duesPerGT: 0.21; berthPerMetreHour: 0.095; demurragePerHour: 345; despatchPerHour: 150; taxRate: 25})
	For each ($r; [["TS1"; "Transit shed 1"; "General"; 2600]; ["CT1"; "Container terminal"; "Container"; 5200]; ["CS1"; "Cold store"; "Reefer"; 1900]; ["BK1"; "Bulk apron"; "Bulk"; 6500]; ["TF1"; "Tank farm"; "Tanker"; 7000]; ["VP1"; "Vehicle park"; "RoRo"; 3000]; ["HZ1"; "Hazardous compound"; "Hazardous"; 900]; ["OB1"; "Offshore base"; "Offshore"; 1500]])
		This._make(ds.StorageYard; {code: $r[0]; name: $r[1]; yardKind: $r[2]; capacityT: $r[3]})
	End for each
	For each ($r; [["CR1"; "Harbour crane 1"; "Equipment"; "Crane 40 t"; 1]; ["CR2"; "Harbour crane 2"; "Equipment"; "Crane 25 t"; 1]; ["RS1"; "Reach stacker"; "Equipment"; "Containers"; 1]; ["FL1"; "Forklift pool A"; "Equipment"; "Pallets"; 1]; ["FL2"; "Forklift pool B"; "Equipment"; "Pallets"; 1]; ["TG1"; "Tug Brage"; "Equipment"; "Towage"; 3]; ["SG-A"; "Stevedore gang A"; "Crew"; "Cargo"; 6]; ["SG-B"; "Stevedore gang B"; "Crew"; "Cargo"; 6]; ["SG-C"; "Stevedore gang C"; "Crew"; "Cargo"; 5]; ["MR-1"; "Mooring crew 1"; "Crew"; "Mooring"; 3]; ["MR-2"; "Mooring crew 2"; "Crew"; "Mooring"; 3]])
		This._make(ds.Asset; {code: $r[0]; name: $r[1]; assetKind: $r[2]; capability: $r[3]; headcount: $r[4]; active: True; revision: 1})
	End for each
	For each ($r; [["PIL"; "Pilotage"; "movement"; 460]; ["TOW"; "Towage"; "hour"; 620]; ["MOO"; "Mooring & unmooring"; "operation"; 285]; ["FW"; "Fresh water"; "m³"; 4.2]; ["WST"; "Waste reception"; "m³"; 38]; ["SP"; "Shore power"; "MWh"; 165]; ["CRN"; "Crane hire"; "hour"; 210]])
		This._make(ds.ServiceType; {code: $r[0]; name: $r[1]; unit: $r[2]; unitPrice: $r[3]})
	End for each
	For each ($r; [["USD"; 1.0695]; ["GBP"; 0.83718]; ["NOK"; 10.664]; ["DKK"; 7.4748]; ["SEK"; 11.238]])
		This._make(ds.FxRate; {quote: $r[0]; rate: $r[1]; rateDate: "2026-12-24"; source: "Bundled sample: api.frankfurter.dev response"; retrievedAt: "2026-12-26"})
	End for each

// Walks each berth's timeline from 90 days back to 8 days ahead, so bookings never overlap.
Function _calls()
	var $berths : cs.BerthSelection:=ds.Berth.all().orderBy("sortOrder")
	var $vessels : cs.VesselSelection:=ds.Vessel.all().orderBy("imo")
	var $busy : Object:={}  // vessel ID → collection of occupied intervals
	var $berth : cs.BerthEntity
	For each ($berth; $berths)
		var $fit : Collection:=[]
		var $v : cs.VesselEntity
		For each ($v; $vessels)
			If (cs.BerthPlanner.me.fitProblems($v; $berth).length=0)
				$fit.push($v)
			End if
		End for each
		var $t : Integer:=This.anchor-(90*1440)+(This.next(36)*60)
		While ($t<(This.anchor+(8*1440)))
			var $stay : Integer:=(10+This.next(30))*60
			var $vessel : cs.VesselEntity:=Null
			var $try : Integer
			For ($try; 1; 8)
				var $candidate : cs.VesselEntity:=This.pick($fit)
				var $taken : Collection:=$busy[String($candidate.ID)]
				If ($taken=Null) || ($taken.query("a < :1 and b > :2"; $t+$stay+720; $t-720).length=0)
					$vessel:=$candidate
					break
				End if
			End for
			If ($vessel#Null)
				If ($busy[String($vessel.ID)]=Null)
					$busy[String($vessel.ID)]:=[]
				End if
				$busy[String($vessel.ID)].push({a: $t; b: $t+$stay})
				This._call($vessel; $berth; $t; $t+$stay)
			End if
			$t:=$t+$stay+((4+This.next(20))*60)
		End while
	End for each

Function _call($vessel : cs.VesselEntity; $berth : cs.BerthEntity; $start : Integer; $end : Integer)
	var $now : Integer:=This.anchor
	var $status : Text
	Case of
		: ($end<=($now-120))
			$status:="Departed"
		: ($start<=($now-720))
			$status:="Working"
		: ($start<=$now)
			$status:=This.pick(["Working"; "Berthed"; "Completed"])
		: ($start<=($now+480))
			$status:="Arrived"
		: ($start<=($now+(5*1440)))
			$status:="Scheduled"
		Else
			$status:=This.pick(["Scheduled"; "Expected"])
	End case
	var $call : cs.PortCallEntity:=This._make(ds.PortCall; {ref: "PC-"+String(cs.Db.me.nextNumber("portcall"); "00000"); vesselID: $vessel.ID; agentID: $vessel.agentID; tariffID: cs.BillingService.me.tariffAt($start).ID; status: $status; originLocode: This.pick(["NOBGO"; "NOSVG"; "GBABD"; "DKEBJ"; "NLRTM"; "GBLER"; "SEGOT"; "DEHAM"]); etaMin: $start; etdMin: $end; laytimeHours: Round(($end-$start)/60; 0); notes: ""})
	If ($status#"Expected")
		This._make(ds.Reservation; {portCallID: $call.ID; berthID: $berth.ID; startMin: $start; endMin: $end; status: ($status="Departed") ? "Closed" : "Confirmed"})
	End if
	var $past : Boolean:=($status="Departed")
	var $alongside : Boolean:=(["Berthed"; "Working"; "Completed"; "Departed"].indexOf($status)>=0)
	If ($status="Arrived") || $alongside
		$call.ataMin:=$start-90+This.next(60)
	End if
	If ($alongside)
		$call.atbMin:=$start
		If ($call.atbMin>$now)
			$call.atbMin:=$now-60
		End if
	End if
	If ($past)
		// One call in six overruns its laytime; the others sail a little early or on time.
		$call.atdMin:=$end+((This.next(6)=0) ? ((3+This.next(9))*60) : -(This.next(3)*30))
	End if
	cs.Db.me.save($call)
	This._make(ds.CustomsDoc; {portCallID: $call.ID; docType: "Arrival declaration"; number: "AD-"+$call.ref; status: ($past || $alongside || ($status="Arrived")) ? "Released" : "Pending"; submittedMin: $start-2880; decidedMin: ($past || $alongside) ? ($start-1440) : 0})
	This._cargo($call; $vessel; $status)
	This._work($call; $status; $start; $end)
	cs.Audit.me.log($call; "Registered"; $vessel.name+" expected "+cs.Clock.me.label($start); $start-4320; "seed")
	If ($alongside)
		cs.Audit.me.log($call; "Berthed"; "All fast at "+$berth.name; $call.atbMin; "seed")
	End if
	If ($past)
		cs.Audit.me.log($call; "Departed"; "Sailed from "+$berth.name; $call.atdMin; "seed")
		If ($call.atdMin<($now-(2*1440)))
			var $currency : Text:=This.pick(["EUR"; "EUR"; "NOK"; "GBP"; "USD"])
			var $issued : Object:=cs.BillingService.me.issue($call; $currency; $call.atdMin+720; "seed")
			If (Not($issued.success))
				throw(1011; $issued.message)
			End if
			If ($call.atdMin<($now-(20*1440)))
				cs.BillingService.me.settle(ds.Invoice.get($issued.invoiceID); $call.atdMin+(12*1440); "seed")
			End if
		End if
	End if

Function _cargo($call : cs.PortCallEntity; $vessel : cs.VesselEntity; $status : Text)
	If ($vessel.vesselType="Passenger")
		return
	End if
	var $goods : Object:={General: ["Sawn timber"; "Palletised fertiliser"; "Steel coil"; "Net and rope"]; Reefer: ["Frozen mackerel"; "Chilled salmon"; "Frozen shellfish"]; Tanker: ["Marine gas oil"; "Fish oil"; "Molasses"]; RoRo: ["Accompanied trailers"; "New vehicles"; "Plant machinery"]; Container: ["20ft general containers"; "40ft reefer containers"; "Empty containers"]; Bulk: ["Road salt"; "Crushed aggregate"; "Feed grain"]; Offshore: ["Drill pipe"; "Subsea modules"; "Deck stores"]}
	var $count : Integer:=2+This.next(3)
	var $i : Integer
	For ($i; 1; $count)
		var $state : Text
		Case of
			: ($status="Departed")
				$state:="Released"
			: ($status="Completed")
				$state:="Handled"
			: ($status="Working")
				$state:=This.pick(["Handled"; "Allocated"; "Cleared"])
			: ($status="Berthed") || ($status="Arrived")
				$state:=This.pick(["Cleared"; "Cleared"; "Declared"])
			Else
				$state:="Declared"
		End case
		var $weight : Integer:=40+This.next(260)
		var $hazard : Text:=(($vessel.vesselType="Tanker") && ($i=1)) ? "3" : ""
		var $yard : cs.StorageYardEntity:=ds.StorageYard.query("yardKind = :1"; ($hazard#"") ? "Hazardous" : $vessel.vesselType).first()
		If ((($state="Allocated") || ($state="Handled")) && ((cs.CargoService.me.occupancy($yard.ID)+$weight)>($yard.capacityT*0.85)))
			$state:="Released"  // keep the seeded yards within capacity
		End if
		var $line : cs.CargoLineEntity:=This._make(ds.CargoLine; {portCallID: $call.ID; blNumber: "BL-"+Substring($call.ref; 4)+"-"+String($i); description: This.pick($goods[$vessel.vesselType]); cargoKind: $vessel.vesselType; direction: This.pick(["Import"; "Export"]); quantity: 4+This.next(80); unit: ($vessel.vesselType="Container") ? "TEU" : (($vessel.vesselType="RoRo") ? "units" : "pallets"); weightT: $weight; imdgClass: $hazard; status: $state})
		If (($state="Allocated") || ($state="Handled"))
			$line.yard:=$yard
			cs.Db.me.save($line)
		End if
		If ($hazard#"") || ($i=1)
			This._make(ds.CustomsDoc; {portCallID: $call.ID; cargoLineID: $line.ID; docType: ($hazard#"") ? "Dangerous goods note" : "Cargo declaration"; number: (($hazard#"") ? "DG-" : "CD-")+Substring($line.blNumber; 4); status: ($state="Declared") ? "Pending" : "Released"; submittedMin: $call.etaMin-2880; decidedMin: ($state="Declared") ? 0 : ($call.etaMin-720)})
		End if
	End for

Function _work($call : cs.PortCallEntity; $status : Text; $start : Integer; $end : Integer)
	If ($status="Expected")
		return
	End if
	var $done : Boolean:=(($status="Departed") || ($status="Completed"))
	var $code : Text
	For each ($code; ["PIL"; "MOO"; This.pick(["FW"; "WST"; "SP"; "CRN"; "TOW"])])
		var $type : cs.ServiceTypeEntity:=ds.ServiceType.query("code = :1"; $code).first()
		var $qty : Integer:=(($code="PIL") || ($code="MOO")) ? 2 : (($code="FW") ? (20+This.next(80)) : (2+This.next(8)))
		This._make(ds.ServiceOrder; {portCallID: $call.ID; serviceTypeID: $type.ID; quantity: $qty; unitPrice: $type.unitPrice; status: $done ? "Done" : "Ordered"; doneMin: $done ? $end : 0})
	End for each
	var $asset : cs.AssetEntity
	For each ($asset; ds.Asset.all().orderBy("code"))
		If (cs.ResourceService.me.problems($asset; $start; $start+240).length=0)
			This._make(ds.Booking; {portCallID: $call.ID; assetID: $asset.ID; startMin: $start; endMin: $start+240; status: "Booked"})
			break
		End if
	End for each

// Hand-placed situations used by the guided tour and the acceptance tests.
Function _scenarios()
	var $now : Integer:=This.anchor
	// 1. An unberthed arrival whose requested time collides with a confirmed booking.
	var $blocker : cs.ReservationEntity:=ds.Reservation.query("status = :1 and startMin > :2 and berth.code = :3"; "Confirmed"; $now+1440; "N1").orderBy("startMin").first()
	var $vessel : cs.VesselEntity:=ds.Vessel.query("name = :1"; "Calder Meridian").first()
	var $start : Integer:=($blocker=Null) ? ($now+2880) : ($blocker.startMin+120)
	var $call : cs.PortCallEntity:=This._make(ds.PortCall; {ref: "PC-DEMO1"; vesselID: $vessel.ID; agentID: $vessel.agentID; tariffID: cs.BillingService.me.tariffAt($start).ID; status: "Expected"; originLocode: "NLRTM"; etaMin: $start; etdMin: $start+1200; laytimeHours: 20; notes: "Guided demo: wants a berth that is already taken."})
	This._make(ds.CustomsDoc; {portCallID: $call.ID; docType: "Arrival declaration"; number: "AD-PC-DEMO1"; status: "Pending"; submittedMin: $now-600})
	cs.Audit.me.log($call; "Registered"; $vessel.name+" requests North Quay 1"; $now-600; "seed")
	// 2. A vessel held by customs.
	var $held : cs.CustomsDocEntity:=ds.CustomsDoc.query("status = :1 and portCall.status = :2"; "Pending"; "Scheduled").orderBy("portCall.etaMin").first()
	If ($held#Null)
		$held.status:="Held"
		$held.remark:="Crew list does not match the passport scan."
		$held.decidedMin:=$now-180
		cs.Db.me.save($held)
		cs.Audit.me.log($held.portCall; "Customs"; $held.number+" held: "+$held.remark; $now-180; "seed")
	End if
	// 3. One issued invoice voided and replaced, to show the correction trail.
	var $invoice : cs.InvoiceEntity:=ds.Invoice.query("status = :1"; "Issued").orderBy("issuedMin").first()
	If ($invoice#Null)
		cs.BillingService.me.void($invoice; "Billed to the wrong agent reference."; $now-300; "seed")
		cs.BillingService.me.issue($invoice.portCall; $invoice.currency; $now-240; "seed")
	End if
