#!/usr/bin/env python3
"""Generate Project/Sources/catalog.4DCatalog from a compact schema description."""
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
# field spec: name:type  types: i=longint b=bool r=real d=date aN=alpha(N) t=text ; ">Table/rel/inverse" = foreign key
SCHEMA = """
Agent code:a12 name:a80 email:a80 country:a2
Vessel imo:a10 name:a60 vesselType:a24 flag:a2 loa:r beam:r draft:r grossTonnage:i agentID>Agent/agent/vessels
Berth code:a8 name:a60 quayLength:r depth:r maxBeam:r cargoKinds:a120 sortOrder:i revision:i
Tariff code:a20 version:i validFromMin:i currency:a3 duesPerGT:r berthPerMetreHour:r demurragePerHour:r despatchPerHour:r taxRate:r
PortCall ref:a20 vesselID>Vessel/vessel/calls agentID>Agent/agent/calls tariffID>Tariff/tariff/calls status:a16 originLocode:a8 etaMin:i etdMin:i ataMin:i atbMin:i atdMin:i laytimeHours:r notes:t
Reservation portCallID>PortCall/portCall/reservations berthID>Berth/berth/reservations startMin:i endMin:i status:a12
StorageYard code:a8 name:a60 yardKind:a20 capacityT:r
CargoLine portCallID>PortCall/portCall/cargo yardID>StorageYard/yard/cargo blNumber:a24 description:a120 cargoKind:a20 direction:a8 quantity:r unit:a12 weightT:r imdgClass:a8 status:a12
CustomsDoc portCallID>PortCall/portCall/customs cargoLineID>CargoLine/cargoLine/customs docType:a24 number:a24 status:a12 submittedMin:i decidedMin:i remark:a200
Asset code:a12 name:a60 assetKind:a12 capability:a24 headcount:i active:b revision:i
Booking portCallID>PortCall/portCall/bookings assetID>Asset/asset/bookings startMin:i endMin:i status:a12
ServiceType code:a12 name:a60 unit:a12 unitPrice:r
ServiceOrder portCallID>PortCall/portCall/services serviceTypeID>ServiceType/serviceType/orders quantity:r unitPrice:r status:a12 doneMin:i
Invoice number:a20 portCallID>PortCall/portCall/invoices issuedMin:i status:a12 currency:a3 fxRate:r fxDate:a10 netAmount:r taxAmount:r totalAmount:r billedTo:a80 version:i replacesNumber:a20 voidReason:a200
InvoiceLine invoiceID>Invoice/invoice/lines position:i category:a16 label:a160 quantity:r unit:a12 unitPrice:r amount:r
PortEvent portCallID>PortCall/portCall/events atMin:i kind:a24 actor:a40 detail:t
Counter key:a32 value:i
WorldPort portNumber:i name:a80 country:a60 locode:a8 lat:r lon:r harborSize:a16 source:a200 retrievedAt:a32
Forecast hourMin:i windKn:r gustKn:r waveM:r visibilityKm:r tempC:r source:a200 retrievedAt:a32
FxRate quote:a3 rate:r rateDate:a10 source:a200 retrievedAt:a32
"""
UNIQUE = {("Agent","code"),("Vessel","imo"),("Berth","code"),("PortCall","ref"),("CargoLine","blNumber"),("Invoice","number"),("Counter","key"),("Asset","code"),("StorageYard","code"),("ServiceType","code")}
TYPES = {"i":4,"b":1,"r":6,"d":8,"t":14}
tables=[]
for tid,line in enumerate(SCHEMA.strip().splitlines(),1):
    name,*specs=line.split()
    fields=[("ID","i",None)]
    for s in specs:
        if ">" in s:
            f,target=s.split(">"); fields.append((f,"i",target.split("/")))
        else:
            f,t=s.split(":"); fields.append((f,t,None))
    tables.append((tid,name,fields))
tu=lambda t:f"A{t:03d}"+"0"*28
fu=lambda t,f:f"F{t:03d}{f:04d}"+"0"*24
x=['<?xml version="1.0" encoding="UTF-8"?>','<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >',
   '<base name="PortFlow" uuid="B'+"0"*31+'" collation_locale="en-gb">','  <schema name="DEFAULT_SCHEMA"/>']
for tid,name,fields in tables:
    x.append(f'  <table name="{name}" uuid="{tu(tid)}" id="{tid}">')
    for fid,(f,t,fk) in enumerate(fields,1):
        a=f'    <field name="{f}" uuid="{fu(tid,fid)}" type="{10 if t[0]=="a" else TYPES[t]}"'
        if t[0]=="a": a+=f' limiting_length="{t[1:]}"'
        if f=="ID": a+=' unique="true" autosequence="true" not_null="true"'
        else:
            if (name,f) in UNIQUE: a+=' unique="true"'
            a+=' never_null="true"'
        x.append(a+f' id="{fid}"/>')
    x.append(f'    <primary_key field_name="ID" field_uuid="{fu(tid,1)}"/>\n  </table>')
ids={n:t for t,n,_ in tables}
ref=lambda t,f,fn,tn:f'<field_ref uuid="{fu(t,f)}" name="{fn}"><table_ref uuid="{tu(t)}" name="{tn}"/></field_ref>'
rel=0
for tid,name,fields in tables:
    for fid,(f,t,fk) in enumerate(fields,1):
        if fk:
            rel+=1; target,n1,n2=fk
            x.append(f'  <relation name_Nto1="{n1}" name_1toN="{n2}" uuid="D{rel:03d}'+"0"*28+'" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">')
            x.append(f'    <related_field kind="source">{ref(tid,fid,f,name)}</related_field>')
            x.append(f'    <related_field kind="destination">{ref(ids[target],1,"ID",target)}</related_field>\n  </relation>')
for tid,name,fields in tables:
    for fid,(f,t,fk) in enumerate(fields,1):
        if f=="ID" or fk or (name,f) in UNIQUE or f in("status","startMin","etaMin","atMin","hourMin"):
            uq="true" if (f=="ID" or (name,f) in UNIQUE) else "false"
            x.append(f'  <index kind="regular" unique_keys="{uq}" uuid="C{tid:03d}{fid:04d}'+"0"*24+f'" type="{3 if fk else 7}">{ref(tid,fid,f,name)}</index>')
x+=['  <base_extra>','    <journal_file journal_file_enabled="false"/>','  </base_extra>','</base>']
(ROOT/"Project/Sources/catalog.4DCatalog").write_text("\n".join(x)+"\n")
print(len(tables),"tables",rel,"relations")
