//%attributes = {"invisible":true}
var $ignored : Integer
var $parameter; $name; $target : Text
var $folderPath : Text
var $request; $result; $report : Object
var $prepared : Object
var $tool : cs.PdfPrinter.Printer
var $requestFile; $statusFile : 4D.File
var $configuredFile : 4D.File
var $renamedExecutable : 4D.File
var $cases : Collection
var $invalid : Variant
var HOST_StatusFile : 4D.File
var HOST_Phase : Text
var HOST_PreviousHandler : Text
var HOST_CallbackResult : Object
$ignored:=Get database parameter(User param value; $parameter)
If (Is Windows)
	$requestFile:=File($parameter; fk platform path)
Else
	$requestFile:=File($parameter; fk posix path)
End if
$request:=JSON Parse($requestFile.getText())
If (Is Windows)
	$statusFile:=File($request.status; fk platform path)
Else
	$statusFile:=File($request.status; fk posix path)
End if
$statusFile.setText("{\"success\":false,\"phase\":\"starting\"}")
HOST_StatusFile:=$statusFile
HOST_Phase:="constructor"
HOST_PreviousHandler:=Method called on error(ek local)
ON ERR CALL("Host_error"; ek local)
$target:="macOS-universal"
If (Is Windows)
	$target:="Windows-x64"
End if
$tool:=cs.PdfPrinter.Printer.new($target)
$cases:=New collection("0123456789abcdef0123456789abcdef"; "00000000000000000000000000000000"; "ffffffffffffffffffffffffffffffff"; "1234567890abcdef1234567890abcdef"; "abcdefabcdefabcdefabcdefabcdefab"; "11111111111111111111111111111111")
$report:=New object("success"; True; "finished"; False; "cases"; New collection)
$report.compiled:=$tool._cli.compiled
HOST_Phase:="renamed executable"
If (Is Windows)
	$renamedExecutable:=File($request.executable; fk platform path)
Else
	$renamedExecutable:=File($request.executable; fk posix path)
End if
$report.renamedExecutable:=cs.PdfPrinter._Process.new().execute($renamedExecutable; New collection("--version"))
If (Not($report.renamedExecutable.ok))
	$report.success:=False
End if
HOST_Phase:="feature cases"
If ($request.expectCompiled#$report.compiled)
	$report.success:=False
End if
For each ($name; $cases)
	$result:=$tool.validateId($name)
	$report.cases.push($result)
	If (Not($result.ok))
		$report.success:=False
	Else
		If ($result.value.id#$name)
			$report.success:=False
		End if
	End if
End for each
$result:=$tool.validateId("")
$report.invalid:=$result
If ($result.ok | ($result.exitCode#2))
	$report.success:=False
End if
$result:=$tool.version()
$report.version:=$result
If (Not($result.ok))
	$report.success:=False
Else
	If ($result.value.version#"0.1.0")
		$report.success:=False
	End if
End if
HOST_Phase:="destination and callback"
$result:=$tool.validateDestination($requestFile.parent.file("fixture.pdf"))
$report.destination:=$result
If (Not($result.ok))
	$report.success:=False
End if
$configuredFile:=$requestFile.parent.file("fixture.pdf")
$result:=$tool._destinationFromOption(3; $configuredFile.platformPath)
$report.configuredDestination:=New object("ok"; $result.ok)
If (Not($result.ok))
	$report.success:=False
End if
$result:=$tool._destinationFromOption(2; $configuredFile.platformPath)
$report.platformDestinationMode:=New object("matches"; ($result.ok=Is Windows))
If (Not($report.platformDestinationMode.matches))
	$report.success:=False
End if
$report.invalidDestinationMode:=$tool._destinationFromOption(1; $configuredFile.platformPath)
$report.emptyDestination:=$tool._destinationFromOption(3; "")
$report.invalidPreparation:=$tool.printRegistered(Null; Formula(ProbeAction); Null)
$prepared:=New object("ok"; True; "consumed"; True; "destination"; $configuredFile; "registeredPath"; $configuredFile.platformPath; "value"; New object())
$report.consumedPreparation:=$tool.printRegistered($prepared; Formula(ProbeAction); Null)
$prepared.consumed:=False
$prepared.registeredPath:=$configuredFile.platformPath+"other"
$report.changedPreparation:=$tool.printRegistered($prepared; Formula(ProbeAction); Null)
If ($report.invalidDestinationMode.ok | $report.emptyDestination.ok | $report.invalidPreparation.ok | $report.consumedPreparation.ok | $report.changedPreparation.ok)
	$report.success:=False
End if
HOST_CallbackResult:=Null
$result:=$tool.print(Null; Null; Formula(Host_callback))
$report.printInvalid:=$result
$report.callback:=HOST_CallbackResult
If (($result.ok) | (HOST_CallbackResult=Null))
	$report.success:=False
Else
	If (HOST_CallbackResult.error.code#"invalid_argument")
		$report.success:=False
	End if
End if
$result:=$tool._registration(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"registration\",\"selector\":\"4dpdf:0123456789abcdef0123456789abcdef\"}"; "stderr"; ""; "exitCode"; 0))
$report.registration:=$result
If (Not($result.ok))
	$report.success:=False
End if
$result:=$tool._registration(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"registration\",\"selector\":\"bad\"}"; "stderr"; ""; "exitCode"; 0))
$report.invalidRegistration:=$result
If ($result.ok)
	$report.success:=False
End if
$name:="0123456789abcdef0123456789abcdef"
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"pending\"}"; "stderr"; ""; "exitCode"; 3; "error"; New object("code"; "cli_error")); "status"; $name)
$report.pending:=$result
If ($result.ok | ($result.error.code#"pending"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"caller-timeout\",\"outcome\":\"indeterminate\"}"; "stderr"; ""; "exitCode"; 2; "error"; New object("code"; "cli_error")); "status"; $name)
$report.timeout:=$result
If ($result.ok | ($result.error.code#"indeterminate"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"succeeded\",\"stage\":\"complete\",\"hresult\":0}"; "stderr"; ""; "exitCode"; 0); "status"; $name)
$report.completion:=$result
If (Not($result.ok))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"0123456789abcdef0123456789abcdef\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"failed\",\"stage\":\"print\",\"hresult\":2147500037}"; "stderr"; ""; "exitCode"; 0); "status"; $name)
$report.invalidCompletion:=$result
If ($result.ok)
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"succeeded\",\"stage\":\"complete\",\"hresult\":0}"; "stderr"; ""; "exitCode"; 0); "status"; $name)
$report.jobCompletion:=$result
If (Not($result.ok))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"indeterminate\",\"stage\":\"commit\",\"hresult\":2147500037}"; "stderr"; ""; "exitCode"; 1; "error"; New object("code"; "cli_error")); "status"; $name)
$report.uncertainCompletion:=$result
If ($result.ok | ($result.error.code#"indeterminate"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"saved-or-unknown-acknowledgement\",\"stage\":\"CompleteJob\",\"hresult\":2147500037}"; "stderr"; ""; "exitCode"; 1; "error"; New object("code"; "cli_error")); "status"; $name)
$report.uncertainAcknowledgement:=$result
If ($result.ok | ($result.error.code#"indeterminate"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"canceled-or-expired\",\"stage\":\"print\",\"hresult\":2147500037}"; "stderr"; ""; "exitCode"; 1; "error"; New object("code"; "cli_error")); "status"; $name)
$report.canceledCompletion:=$result
If ($result.ok | ($result.error.code#"canceled"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; False; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"unknown\",\"stage\":\"print\",\"hresult\":2147500037}"; "stderr"; ""; "exitCode"; 1; "error"; New object("code"; "cli_error")); "status"; $name)
$report.unknownCompletion:=$result
If ($result.ok | ($result.error.code#"invalid_protocol"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; True; "stdout"; "{\"schema\":\"4d-pdf-printer.desktop\",\"version\":1,\"id\":\"ffffffffffffffffffffffffffffffff\",\"mode\":\"Silent\",\"kind\":\"completion\",\"outcome\":\"succeeded\"}"; "stderr"; ""; "exitCode"; 0); "status"; $name)
$report.incompleteCompletion:=$result
If ($result.ok | ($result.error.code#"invalid_protocol"))
	$report.success:=False
End if
$result:=$tool._clientResult(New object("ok"; True; "stdout"; ""; "stderr"; ""; "exitCode"; 0); "status"; $name)
$report.emptyResponse:=$result
If ($result.ok | ($result.error.code#"invalid_protocol"))
	$report.success:=False
End if
HOST_Phase:="missing executable"
$result:=cs.PdfPrinter._CLI.new("missing-cli"; $target).execute(New collection("--version"))
$report.missing:=$result
If ($result.error.code#"missing_executable")
	$report.success:=False
End if
$result:=cs.PdfPrinter.Printer.new("unsupported-arm-target").version()
$report.unsupported:=$result
If ($result.error.code#"unsupported_architecture")
	$report.success:=False
End if
HOST_Phase:="launch failure"
$result:=cs.PdfPrinter._Process.new().execute($requestFile; New collection)
$report.launch:=$result
If ($result.error.code#"launch_failed")
	$report.success:=False
End if
HOST_Phase:="malformed protocol"
$result:=$tool._decode(New object("ok"; True; "stdout"; "not json"; "stderr"; ""; "exitCode"; 0); "id")
$report.protocol:=$result
If ($result.error.code#"invalid_protocol")
	$report.success:=False
End if
$report.protocolTypes:=New collection
For each ($name; New collection("{\"protocol\":true,\"id\":\"invalid\"}"; "{\"protocol\":false,\"id\":\"invalid\"}"))
	$result:=$tool._decode(New object("ok"; True; "stdout"; $name; "stderr"; ""; "exitCode"; 0); "id")
	$report.protocolTypes.push($result)
	If ($result.ok | ($result.error.code#"invalid_protocol"))
		$report.success:=False
	End if
End for each
$result:=$tool._decode(New object("ok"; True; "stdout"; "{\"protocol\":null,\"id\":\"invalid\"}"; "stderr"; ""; "exitCode"; 0); "id")
$report.protocolNull:=$result
If ($result.ok | ($result.error.code#"invalid_protocol"))
	$report.success:=False
End if
$report.protocolScalars:=New collection
For each ($name; New collection("true"; "false"; "null"; "1"; "[]"))
	$result:=$tool._decode(New object("ok"; True; "stdout"; $name; "stderr"; ""; "exitCode"; 0); "id")
	$report.protocolScalars.push($result)
	If ($result.ok | ($result.error.code#"invalid_protocol"))
		$report.success:=False
	End if
End for each
HOST_Phase:="File argument"
$result:=cs.PdfPrinter._CLI.new("pdf-printer-control"; $target).execute(New collection("inspect-argument"; $requestFile))
$report.fileArgument:=$result
If (Not($result.ok))
	$report.success:=False
Else
	If (JSON Parse($result.stdout).argument#$parameter)
		$report.success:=False
	End if
End if
$report.rejectedArguments:=New collection
HOST_Phase:="scalar arguments"
For each ($invalid; New collection(123; 1.25; True; False; Null; Current date; Current time; New collection; New object))
	$result:=cs.PdfPrinter._Process.new().execute($requestFile; New collection($invalid))
	$report.rejectedArguments.push(New object("type"; Value type($invalid); "result"; $result))
	If ($result.ok | ($result.error.code#"invalid_argument"))
		$report.success:=False
	End if
End for each
$report.rejectedNul:=New collection
HOST_Phase:="NUL arguments"
For each ($name; New collection(Char(0)+"prefix"; "middle"+Char(0)+"suffix"; "trailing"+Char(0)))
	$result:=cs.PdfPrinter._Process.new().execute($requestFile; New collection($name))
	$report.rejectedNul.push($result)
	If ($result.ok | ($result.error.code#"invalid_argument"))
		$report.success:=False
	End if
End for each
$report.missingFile:=cs.PdfPrinter._Process.new().execute(Null; New collection)
$report.missingArguments:=cs.PdfPrinter._Process.new().execute($requestFile; Null)
If ($report.missingFile.ok | ($report.missingFile.error.code#"invalid_argument"))
	$report.success:=False
End if
If ($report.missingArguments.ok | ($report.missingArguments.error.code#"invalid_argument"))
	$report.success:=False
End if
HOST_Phase:="Folder argument"
$result:=cs.PdfPrinter._CLI.new("pdf-printer-control"; $target).execute(New collection("inspect-argument"; $requestFile.parent))
$report.folderArgument:=$result
$folderPath:=$requestFile.parent.path
If (Is Windows)
	$folderPath:=$requestFile.parent.platformPath
End if
If (Not($result.ok))
	$report.success:=False
Else
	If (JSON Parse($result.stdout).argument#$folderPath)
		$report.success:=False
	End if
End if
$report.finished:=True
ON ERR CALL(HOST_PreviousHandler; ek local)
$statusFile.setText(JSON Stringify($report))
HOST_StatusFile:=Null
HOST_Phase:=""
HOST_PreviousHandler:=""
QUIT 4D
