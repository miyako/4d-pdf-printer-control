//%attributes = {}
var $destination : 4D:C1709.File
var $result : Object
$destination:=Folder:C1567(fk documents folder:K87:21).file("4D PDF sample.pdf")
$result:=SamplePDF($destination)
OPEN URL:C673("file://"+$destination.path)