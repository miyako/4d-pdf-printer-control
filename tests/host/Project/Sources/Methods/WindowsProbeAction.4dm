//%attributes = {"invisible":true}
var WINDOWS_ActionStarted : Boolean
var WINDOWS_ActionFinished : Boolean
var $height : Integer
OPEN PRINTING JOB
If (OK=1)
	WINDOWS_ActionStarted:=True
	$height:=Print form("PrintFixture"; Form detail)
	CLOSE PRINTING JOB
	If (OK=1)
		WINDOWS_ActionFinished:=True
	End if
End if
