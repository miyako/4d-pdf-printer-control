//%attributes = {"invisible":true}
var PROBE_Started : Boolean
var $height : Integer
PROBE_Started:=True
OPEN PRINTING JOB
If (OK=1)
	$height:=Print form("PrintFixture"; Form detail)
	CLOSE PRINTING JOB
End if
