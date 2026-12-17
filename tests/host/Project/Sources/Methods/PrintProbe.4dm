//%attributes = {"invisible":true}
var $parameter : Text
var $ignored : Integer
var $file : 4D.File
var $result : Object
var $printer : cs.PdfPrinter.Printer
var PROBE_Started : Boolean
$ignored:=Get database parameter(User param value; $parameter)
$file:=File($parameter; fk posix path)
PROBE_Started:=False
$printer:=cs.PdfPrinter.Printer.new("macOS-universal")
$result:=$printer.print($file; Formula(ProbeAction); Null)
$file.parent.file("report.json").setText(JSON Stringify(New object("result"; $result; "actionStarted"; PROBE_Started; "fileExists"; $file.exists; "compiled"; $printer._cli.compiled)))
QUIT 4D
