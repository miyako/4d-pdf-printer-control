//%attributes = {"invisible":true}
var $parameter : Text
var $ignored : Integer
var $file : 4D.File
var $target : Text
var $result : Object
var $report : Object
var $success : Boolean
var $printer : cs.PdfPrinter.Printer
var WINDOWS_ActionStarted : Boolean
var WINDOWS_ActionFinished : Boolean
var WINDOWS_InitialResult : Object
var WINDOWS_Registration : Object
var WINDOWS_StatusFile : 4D.File
var HOST_StatusFile : 4D.File
var HOST_Phase : Text
var HOST_PreviousHandler : Text
$ignored:=Get database parameter(User param value; $parameter)
$file:=File($parameter; fk platform path)
WINDOWS_StatusFile:=$file.parent.file("report.json")
WINDOWS_StatusFile.setText("{\"success\":false,\"phase\":\"starting\"}")
HOST_StatusFile:=WINDOWS_StatusFile
HOST_Phase:="Windows print probe"
HOST_PreviousHandler:=Method called on error(ek local)
ON ERR CALL("Host_error"; ek local)
$target:="Windows-x64"
WINDOWS_ActionStarted:=False
WINDOWS_ActionFinished:=False
$printer:=cs.PdfPrinter.Printer.new($target)
WINDOWS_InitialResult:=$printer.print($file; Formula(WindowsProbeAction); Null)
$result:=WINDOWS_InitialResult
$success:=False
WINDOWS_Registration:=Null
If (Value type(WINDOWS_InitialResult.registration)=Is object)
	WINDOWS_Registration:=WINDOWS_InitialResult.registration
End if
If (Value type(WINDOWS_InitialResult.error)=Is object)
	If (Value type(WINDOWS_InitialResult.error.code)=Is text)
		If (WINDOWS_InitialResult.error.code="pending")
			If (Value type(WINDOWS_Registration)=Is object)
				$result:=$printer.wait(WINDOWS_Registration.id; 20; Null)
			End if
		End if
	End if
End if
If ($result.ok)
	If (WINDOWS_ActionStarted & WINDOWS_ActionFinished & $file.exists)
		$success:=True
	End if
End if
$report:=New object("success"; $success; "finished"; True; "compiled"; $printer._cli.compiled; "actionStarted"; WINDOWS_ActionStarted; "actionFinished"; WINDOWS_ActionFinished; "initialResult"; WINDOWS_InitialResult; "registration"; WINDOWS_Registration; "result"; $result; "fileExists"; $file.exists)
WINDOWS_StatusFile.setText(JSON Stringify($report))
ON ERR CALL(HOST_PreviousHandler; ek local)
QUIT 4D
