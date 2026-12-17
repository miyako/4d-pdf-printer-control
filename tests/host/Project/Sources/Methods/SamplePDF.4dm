#DECLARE ($destination : 4D.File)->$result : Object
var $printer : cs.PdfPrinter.Printer
var $target : Text
var $oldPrinter : Text
var $settings : Blob
var $saved; $selected; $printerRestored; $settingsRestored : Integer
var $originalResult : Object
$target:="macOS-universal"
If (Is Windows)
	$target:="Windows-x64"
End if
$printer:=cs.PdfPrinter.Printer.new($target)
$oldPrinter:=Get current printer
$saved:=Print settings to BLOB($settings)
If ($saved=1)
	SET CURRENT PRINTER(Generic PDF driver)
	$selected:=OK
	If ($selected=1)
		SET PRINT OPTION(Destination option; 3; $destination.platformPath)
		If (OK=1)
			$result:=$printer.printConfigured(Formula(ProbeAction); Null)
		Else
			$result:=New object("ok"; False; "error"; New object("code"; "destination_unavailable"; "message"; "Cannot configure the sample PDF destination"))
		End if
	Else
		$result:=New object("ok"; False; "error"; New object("code"; "destination_unavailable"; "message"; "Cannot select the 4D PDF driver to configure the destination"))
	End if
	SET CURRENT PRINTER($oldPrinter)
	$printerRestored:=OK
	If ($printerRestored=1)
		$settingsRestored:=BLOB to print settings($settings)
	End if
	If (($printerRestored#1) | ($settingsRestored#1))
		$originalResult:=$result
		$result:=New object("ok"; False; "error"; New object("code"; "restore_failed"; "message"; "The sample could not restore print settings"); "result"; $originalResult)
	End if
Else
	$result:=New object("ok"; False; "error"; New object("code"; "settings_unavailable"; "message"; "Cannot save the sample's current print settings"))
End if
