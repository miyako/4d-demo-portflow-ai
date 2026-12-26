// Persistence helpers: every failed save aborts the surrounding transaction.
singleton Class constructor()

Function save($entity : 4D.Entity)
	var $status : Object:=$entity.save()
	If (Not($status.success))
		throw(1001; "Save refused: "+String($status.statusText))
	End if

// Runs $work inside a transaction and reports the outcome instead of raising.
Function atomic($work : 4D.Function) : Object
	var $result : Object
	ds.startTransaction()
	Try
		$result:=$work.call()
		ds.validateTransaction()
		If ($result=Null)
			$result:={}
		End if
		$result.success:=True
	Catch
		ds.cancelTransaction()
		If (Last errors[0].errCode<0)  // a programming error rather than a refused rule: keep the trace
			LOG EVENT(Into system standard outputs; "PortFlow: "+JSON Stringify(Last errors)+" "+JSON Stringify(Call chain)+"\n")
		End if
		$result:={success: False; message: Last errors[0].message}
	End try
	return $result

Function nextNumber($key : Text) : Integer
	var $counter : cs.CounterEntity:=ds.Counter.query("key = :1"; $key).first()
	If ($counter=Null)
		$counter:=ds.Counter.new()
		$counter.key:=$key
		$counter.value:=0
	Else
		$counter.reload()
	End if
	$counter.value:=$counter.value+1
	This.save($counter)
	return $counter.value
