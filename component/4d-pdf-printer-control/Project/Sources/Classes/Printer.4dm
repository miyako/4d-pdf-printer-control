property _cli : cs._CLI

Class constructor($target : Text)
	This._cli:=cs._CLI.new("pdf-printer-control"; $target)

Function version()->$result : Object
	$result:=This._decode(This._cli.execute(New collection("--version")); "version")

Function validateId($id : Text)->$result : Object
	$result:=This._decode(This._cli.execute(New collection("validate-id"; $id)); "id")

Function validateDestination($destination : 4D.File)->$result : Object
	If ($destination=Null)
		return New object("ok"; False; "error"; New object("code"; "invalid_argument"; "message"; "A destination File is required"))
	End if
	$result:=This._decode(This._cli.execute(New collection("validate-destination"; $destination)); "destination")

Function register($destination : 4D.File)->$result : Object
	var $registration : Object
	$result:=This.validateDestination($destination)
	If (Not($result.ok))
		return $result
	End if
	If (Is Windows)
		$registration:=This._registration(This._cli.execute(New collection("register"; $destination)))
		If ($registration.ok)
			$result:=$registration
		Else
			$result:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Registration was not confirmed; an unknown registration may exist. Do not retry blindly"); "result"; $registration)
		End if
	End if

Function submitted($id : Text)->$result : Object
	$result:=This._client("submitted"; $id)

Function status($id : Text)->$result : Object
	$result:=This._client("status"; $id)

Function cancel($id : Text)->$result : Object
	$result:=This._client("cancel"; $id)

Function wait($id : Text; $attempts : Integer; $callback : 4D.Function)->$result : Object
	var $index : Integer
	var $pending : Boolean
	If (($attempts<1) | ($attempts>20))
		$result:=New object("ok"; False; "error"; New object("code"; "invalid_argument"; "message"; "Attempts must be between 1 and 20"))
	Else
		$pending:=True
		$index:=0
		While ($pending & ($index<$attempts))
			$index+=1
			$result:=This.status($id)
			$pending:=False
			If (Not($result.ok))
				If (Value type($result.error)=Is object)
					If ($result.error.code="pending")
						$pending:=True
					End if
				End if
			End if
			If ($pending & ($index<$attempts))
				DELAY PROCESS(Current process; 60)
			End if
		End while
	End if
	$result:=This._notify($callback; $result)

Function print($destination : 4D.File; $action : 4D.Function; $callback : 4D.Function)->$result : Object
	$result:=This._print($destination; $action; Null)
	$result:=This._notify($callback; $result)

Function printConfigured($action : 4D.Function; $callback : 4D.Function)->$result : Object
	$result:=This._configuredDestination()
	If ($result.ok)
		$result:=This._print($result.destination; $action; Null)
	End if
	$result:=This._notify($callback; $result)

Function registerConfigured()->$result : Object
	var $destination : 4D.File
	$result:=This._configuredDestination()
	If (Not($result.ok))
		return $result
	End if
	$destination:=$result.destination
	If ($destination.exists)
		return New object("ok"; False; "error"; New object("code"; "destination_exists"; "message"; "Destination already exists"))
	End if
	$result:=This.register($destination)
	If ($result.ok)
		$result.destination:=$destination
		$result.registeredPath:=$destination.platformPath
		$result.consumed:=False
	End if

Function printRegistered($preparation : Object; $action : 4D.Function; $callback : 4D.Function)->$result : Object
	var $valid : Boolean
	var $registration : Object
	var $previous : Text
	var $serialized : Text
	var $errors : Collection
	var CLI_LastErrors : Collection
	If ($action=Null)
		$result:=New object("ok"; False; "error"; New object("code"; "invalid_argument"; "message"; "A print Formula is required"))
		return This._notify($callback; $result)
	End if
	$valid:=False
	If ($preparation#Null)
		If (Value type($preparation.ok)=Is Boolean)
			If ($preparation.ok)
				If (Value type($preparation.consumed)=Is Boolean)
					If (Not($preparation.consumed))
						If (Value type($preparation.destination)=Is object)
							If (OB Instance of($preparation.destination; 4D.File))
								If (Value type($preparation.registeredPath)=Is text)
									If (Length($preparation.registeredPath)=Length($preparation.destination.platformPath))
										If (Position($preparation.registeredPath; $preparation.destination.platformPath; *)=1)
											If (Value type($preparation.value)=Is object)
												$valid:=True
											End if
										End if
									End if
								End if
							End if
						End if
					End if
				End if
			End if
		End if
	End if
	If ($valid & Is Windows)
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		$serialized:=JSON Stringify($preparation.value)
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
		If ($errors=Null)
			$registration:=This._registration(New object("ok"; True; "stdout"; $serialized))
			$valid:=$registration.ok
		Else
			$valid:=False
		End if
	End if
	If ($valid)
		$preparation.consumed:=True
		$result:=This._print($preparation.destination; $action; $preparation)
		If (Is Windows)
			$result.registration:=$preparation.value
		End if
	Else
		$result:=New object("ok"; False; "error"; New object("code"; "invalid_argument"; "message"; "An unused configured registration is required"))
	End if
	$result:=This._notify($callback; $result)

Function _configuredDestination()->$result : Object
	var $mode; $optionOK : Integer
	var $path; $previous : Text
	var $errors : Collection
	var CLI_LastErrors : Collection
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	GET PRINT OPTION(Destination option; $mode; $path)
	$optionOK:=OK
	ON ERR CALL($previous; ek local)
	$errors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($errors#Null) | ($optionOK#1))
		return New object("ok"; False; "error"; New object("code"; "destination_unavailable"; "message"; "Cannot read the configured print destination"; "details"; $errors))
	End if
	$result:=This._destinationFromOption($mode; $path)

Function _destinationFromOption($mode : Integer; $path : Text)->$result : Object
	var $destination : 4D.File
	var $previous : Text
	var $errors : Collection
	var $validMode : Boolean
	var CLI_LastErrors : Collection
	$validMode:=($mode=3)
	If (Is Windows & ($mode=2))
		$validMode:=True
	End if
	If (Not($validMode) | ($path="") | (Position(Char(0); $path; *)>0))
		return New object("ok"; False; "error"; New object("code"; "invalid_destination"; "message"; "A configured PDF destination with an absolute path is required"))
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	$destination:=File($path; fk platform path)
	ON ERR CALL($previous; ek local)
	$errors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($errors#Null) | ($destination=Null))
		return New object("ok"; False; "error"; New object("code"; "invalid_destination"; "message"; "The configured destination is not an absolute platform file path"; "details"; $errors))
	End if
	If ((Length($destination.platformPath)#Length($path)) | (Position($path; $destination.platformPath; *)#1))
		return New object("ok"; False; "error"; New object("code"; "invalid_destination"; "message"; "The configured destination did not round-trip as a platform path"))
	End if
	$result:=This.validateDestination($destination)
	If ($result.ok)
		$result.destination:=$destination
	End if

Function _notify($callback : 4D.Function; $result : Object)->$notified : Object
	var $previous : Text
	var $errors : Collection
	var $ignored : Variant
	var CLI_LastErrors : Collection
	If ($callback#Null)
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		$ignored:=$callback.call(Null; $result)
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
		If ($errors#Null)
			return New object("ok"; False; "error"; New object("code"; "callback_failed"; "message"; "The result callback failed"; "details"; $errors); "result"; $result)
		End if
	End if
	$notified:=$result

Function _print($destination : 4D.File; $action : 4D.Function; $preparation : Object)->$result : Object
	var $settings : Blob
	var $saved; $restored; $optionOK : Integer
	var $oldPrinter; $previous; $id; $selector : Text
	var $registration; $submission; $cancellation; $originalResult : Object
	var $errors; $restoreErrors : Collection
	var $ignored : Variant
	var $selected; $submissionAttempted; $restoreFailed : Boolean
	var CLI_LastErrors : Collection
	If (($destination=Null) | ($action=Null))
		return New object("ok"; False; "error"; New object("code"; "invalid_argument"; "message"; "Destination File and print Formula are required"))
	End if
	If ($destination.exists)
		return New object("ok"; False; "error"; New object("code"; "destination_exists"; "message"; "Destination already exists"))
	End if
	$result:=This.validateDestination($destination)
	If (Not($result.ok))
		return $result
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	$oldPrinter:=Get current printer
	$saved:=Print settings to BLOB($settings)
	ON ERR CALL($previous; ek local)
	$errors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($errors#Null) | ($saved#1))
		return New object("ok"; False; "error"; New object("code"; "settings_unavailable"; "message"; "Cannot save current print settings"; "details"; $errors))
	End if
	If ($preparation=Null)
		$registration:=This.register($destination)
	Else
		$registration:=$preparation
	End if
	If (Not($registration.ok))
		return $registration
	End if
	$id:=""
	$selector:=""
	If (Is Windows)
		$id:=$registration.value.id
		$selector:=$registration.value.selector
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	If (Is Windows)
		SET CURRENT PRINTER("Generic Print to PDF (Silent)")
	Else
		SET CURRENT PRINTER(Generic PDF driver)
	End if
	$optionOK:=OK
	ON ERR CALL($previous; ek local)
	$errors:=CLI_LastErrors
	CLI_LastErrors:=Null
	$selected:=(($errors=Null) & ($optionOK=1))
	If ($selected)
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		If (Is Windows)
			SET PRINT OPTION(Destination option; 1)
		Else
			SET PRINT OPTION(Destination option; 3; $destination.platformPath)
		End if
		$optionOK:=OK
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
		$selected:=(($errors=Null) & ($optionOK=1))
	End if
	If ($selected & Is Windows)
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		SET PRINT OPTION(Spooler document name option; $selector)
		$optionOK:=OK
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
		$selected:=(($errors=Null) & ($optionOK=1))
	End if
	$submissionAttempted:=False
	If ($selected & Is Windows)
		$submissionAttempted:=True
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		$submission:=This.submitted($id)
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
		If ($errors#Null)
			$submission:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Submission raised an error"; "details"; $errors))
		End if
		If ($submission=Null)
			$submission:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Submission returned no result"))
		End if
		$selected:=$submission.ok
	End if
	If ($selected)
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		$ignored:=$action.call(Null)
		ON ERR CALL($previous; ek local)
		$errors:=CLI_LastErrors
		CLI_LastErrors:=Null
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	SET CURRENT PRINTER($oldPrinter)
	$optionOK:=OK
	ON ERR CALL($previous; ek local)
	$restoreErrors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($restoreErrors=Null) & ($optionOK=1))
		$previous:=Method called on error(ek local)
		CLI_LastErrors:=Null
		ON ERR CALL("_CaptureError"; ek local)
		$restored:=BLOB to print settings($settings)
		ON ERR CALL($previous; ek local)
		$restoreErrors:=CLI_LastErrors
		CLI_LastErrors:=Null
	End if
	If (Is Windows)
		If (Not($submissionAttempted))
			$cancellation:=This.cancel($id)
		End if
	End if
	$restoreFailed:=(($restoreErrors#Null) | ($optionOK#1) | ($restored#1))
	Case of
		: (Not($selected) & $submissionAttempted)
			$result:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Submission could not be confirmed; do not retry blindly"; "details"; $submission))
		: (Not($selected))
			$result:=New object("ok"; False; "error"; New object("code"; "setup_failed"; "message"; "Printer setup failed"; "details"; $errors))
		: ($errors#Null)
			$result:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Printing raised an error; output may already exist"; "details"; $errors))
		: (Is Windows & Not($restoreFailed))
			$result:=This.status($id)
		Else
			$result:=New object("ok"; False; "error"; New object("code"; "indeterminate"; "message"; "Print action returned; inspect the destination for output"))
	End case
	If (Is Windows)
		$result.registration:=$registration.value
		If (Not($submissionAttempted))
			$result.cancellation:=$cancellation
		End if
	End if
	If ($restoreFailed)
		$originalResult:=$result
		$result:=New object("ok"; False; "error"; New object("code"; "restore_failed"; "message"; "Print settings could not be restored; output may already exist"; "details"; $restoreErrors); "result"; $originalResult)
		If (Is Windows)
			$result.registration:=$registration.value
			If (Not($submissionAttempted))
				$result.cancellation:=$cancellation
			End if
		End if
	End if

Function _client($command : Text; $id : Text)->$result : Object
	$result:=This._clientResult(This._cli.execute(New collection($command; $id)); $command; $id)

Function _clientResult($result : Object; $command : Text; $id : Text)->$decoded : Object
	var $payload : Variant
	var $previous : Text
	var $parseErrors : Collection
	var CLI_LastErrors : Collection
	If (Not($result.ok))
		If (Value type($result.error)#Is object)
			return $result
		End if
		If ($result.error.code#"cli_error")
			return $result
		End if
	End if
	If ((Value type($result.exitCode)#Is real) & (Value type($result.exitCode)#Is longint))
		$result.ok:=False
		$result.error:=New object("code"; "indeterminate"; "message"; "The printer command did not return an exit status")
		return $result
	End if
	If (Value type($result.stdout)#Is text)
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Printer response must be JSON text")
		return $result
	End if
	If ($result.stdout="")
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Printer response must not be empty")
		return $result
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	$payload:=JSON Parse($result.stdout)
	ON ERR CALL($previous; ek local)
	$parseErrors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($parseErrors#Null) | (Value type($payload)#Is object))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Printer response must be a JSON object"; "details"; $parseErrors)
		return $result
	End if
	If ((Value type($payload.version)#Is real) & (Value type($payload.version)#Is longint))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer response version")
		return $result
	End if
	If ((Value type($payload.schema)#Is text) | (Value type($payload.id)#Is text) | (Value type($payload.mode)#Is text) | (Value type($payload.kind)#Is text))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer response fields")
		return $result
	End if
	If (($payload.schema#"4d-pdf-printer.desktop") | ($payload.version#1) | ($payload.mode#"Silent") | Not(Match regex("^[0-9a-f]{32}$"; $payload.id)))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer response identity")
		return $result
	End if
	Case of
		: (($command="submitted") & ($payload.kind="submitted") & ($payload.id=$id) & ($result.exitCode=0))
			$result.value:=$payload
		: (($command="cancel") & ($payload.kind="cancel-requested") & ($payload.id=$id) & ($result.exitCode=0))
			$result.value:=$payload
		: (($command="status") & ($payload.kind="pending") & ($payload.id=$id) & ($result.exitCode=3))
			$result.value:=$payload
			$result.error:=New object("code"; "pending"; "message"; "The print job has not completed")
		: (($command="status") & ($payload.kind="caller-timeout") & ($payload.id=$id) & ($result.exitCode=2))
			If (Value type($payload.outcome)#Is text)
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Missing timeout outcome")
				return $result
			End if
			If ($payload.outcome#"indeterminate")
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid timeout outcome")
				return $result
			End if
			$result.value:=$payload
			$result.error:=New object("code"; "indeterminate"; "message"; "The job timed out; output may already exist")
		: (($command="status") & ($payload.kind="completion") & (($result.exitCode=0) | ($result.exitCode=1)))
			If (Value type($payload.outcome)#Is text)
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Missing completion outcome")
				return $result
			End if
			If (Value type($payload.stage)#Is text)
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Missing completion stage")
				return $result
			End if
			If ((Value type($payload.hresult)#Is real) & (Value type($payload.hresult)#Is longint))
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid completion HRESULT")
				return $result
			End if
			If (($payload.hresult<0) | ($payload.hresult>4294967295) | ($payload.hresult#Int($payload.hresult)))
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid completion HRESULT")
				return $result
			End if
			If (($result.exitCode=0) & ($payload.outcome#"succeeded"))
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid completion outcome")
				return $result
			End if
			If (($result.exitCode=1) & ($payload.outcome#"failed") & ($payload.outcome#"canceled-or-expired") & ($payload.outcome#"indeterminate") & ($payload.outcome#"saved-or-unknown-acknowledgement") & ($payload.outcome#"completion-failed"))
				$result.ok:=False
				$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid completion outcome")
				return $result
			End if
			$result.value:=$payload
			If ($result.exitCode=1)
				Case of
					: (($payload.outcome="indeterminate") | ($payload.outcome="saved-or-unknown-acknowledgement"))
						$result.error:=New object("code"; "indeterminate"; "message"; "Printing outcome is uncertain; output may already exist")
					: ($payload.outcome="canceled-or-expired")
						$result.error:=New object("code"; "canceled"; "message"; "The print job was canceled or expired; output may already exist")
					Else
						$result.error:=New object("code"; "print_failed"; "message"; "Printing failed; output may already exist")
				End case
			End if
		Else
			$result.ok:=False
			$result.error:=New object("code"; "invalid_protocol"; "message"; "Unexpected printer response")
	End case
	$decoded:=$result

Function _registration($result : Object)->$decoded : Object
	var $payload : Variant
	var $previous : Text
	var $parseErrors : Collection
	var CLI_LastErrors : Collection
	If (Not($result.ok))
		return $result
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	$payload:=JSON Parse($result.stdout)
	ON ERR CALL($previous; ek local)
	$parseErrors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($parseErrors#Null) | (Value type($payload)#Is object))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Printer registration response must be a JSON object"; "details"; $parseErrors)
		return $result
	End if
	If ((Value type($payload.version)#Is real) & (Value type($payload.version)#Is longint))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer registration version")
		return $result
	End if
	If ((Value type($payload.schema)#Is text) | (Value type($payload.id)#Is text) | (Value type($payload.mode)#Is text) | (Value type($payload.kind)#Is text) | (Value type($payload.selector)#Is text))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer registration fields")
		return $result
	End if
	If (($payload.schema#"4d-pdf-printer.desktop") | ($payload.version#1) | ($payload.mode#"Silent") | ($payload.kind#"registration"))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer registration identity")
		return $result
	End if
	If (Not(Match regex("^[0-9a-f]{32}$"; $payload.id)) | (Length($payload.selector)#38) | (Position("4dpdf:"+$payload.id; $payload.selector; *)#1))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Invalid printer registration selector")
		return $result
	End if
	$result.value:=$payload
	$decoded:=$result

Function _decode($result : Object; $field : Text)->$decoded : Object
	var $payload : Variant
	var $previous : Text
	var $parseErrors : Collection
	var CLI_LastErrors : Collection
	If (Not($result.ok))
		return $result
	End if
	$previous:=Method called on error(ek local)
	CLI_LastErrors:=Null
	ON ERR CALL("_CaptureError"; ek local)
	$payload:=JSON Parse($result.stdout)
	ON ERR CALL($previous; ek local)
	$parseErrors:=CLI_LastErrors
	CLI_LastErrors:=Null
	If (($parseErrors#Null) | (Value type($payload)#Is object))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "CLI response must be a JSON object"; "details"; $parseErrors)
		return $result
	End if
	If ((Value type($payload.protocol)#Is real) & (Value type($payload.protocol)#Is longint))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Unsupported CLI protocol version")
		return $result
	End if
	If (($payload.protocol#1) | (Value type($payload[$field])#Is text))
		$result.ok:=False
		$result.error:=New object("code"; "invalid_protocol"; "message"; "Unsupported CLI protocol version")
		return $result
	End if
	$result.value:=$payload
	$decoded:=$result
