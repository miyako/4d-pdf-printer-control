#DECLARE ($destination : 4D.File)->$result : Object
var $printer : cs.PdfPrinter.Printer
var $target : Text
$target:="macOS-universal"
If (Is Windows)
	$target:="Windows-x64"
End if
$printer:=cs.PdfPrinter.Printer.new($target)
$result:=$printer.print($destination; Formula(ProbeAction); Null)
