# Checks one case from its log. Usage: check.ps1 -Output <folder> -Case bug|control-utc|workaround
param([Parameter(Mandatory)][string]$Output, [Parameter(Mandatory)][ValidateSet('bug', 'control-utc', 'workaround')][string]$Case)

$ErrorActionPreference = 'Stop'
$lines = @(Get-Content "$Output/$Case.log")
$unhandled = @($lines -like 'UNHANDLED *')
$failures = @()

function Assert-Log($condition, $failure) {
    if (-not $condition) { $script:failures += $failure }
}

Assert-Log ($lines -like 'START *') 'The app logged no START line.'
Assert-Log ($lines -like 'ADD DatePicker MinimumDate=0001-01-01 *') 'The button did not add a DatePicker.'

if ($Case -eq 'control-utc') {
    Assert-Log ($lines -like 'START * offset=00:00:00') 'The time zone was not UTC.'
}
else {
    Assert-Log ($lines -like 'START * timeZone=W. Europe Standard Time offset=01:00:00') 'The time zone was not W. Europe Standard Time.'
}

if ($Case -eq 'bug') {
    Assert-Log (-not ($lines -like 'SHOWN *')) 'The DatePicker was shown: the bug did not happen.'
    Assert-Log (-not ($lines -contains 'TIMEOUT')) 'The app hung instead of ending.'
    Assert-Log (-not ($lines -contains 'DONE') -and -not ($lines -contains 'EXIT 0x00000000')) 'The app did not crash.'
    Assert-Log ($unhandled.Count -gt 0) 'No unhandled exception was logged.'

    # The same exception from anywhere else, or any other unhandled exception, is not this bug
    Assert-Log ($lines -like 'THROWN System.ArgumentOutOfRangeException *Microsoft.Maui.Platform.DatePickerExtensions.UpdateMinimumDate(*') 'No ArgumentOutOfRangeException was thrown in DatePickerExtensions.UpdateMinimumDate.'
    foreach ($line in $unhandled) {
        Assert-Log ($line.StartsWith('UNHANDLED System.ArgumentOutOfRangeException:') -and $line.Contains("(Parameter 'offset')")) "Unexpected exception: $line"
    }
}
else {
    Assert-Log ($lines -like 'SHOWN *') 'The DatePicker was not shown.'
    Assert-Log ($unhandled.Count -eq 0) 'An exception was not handled.'
    Assert-Log ($lines -contains 'DONE') 'The app did not finish.'
    Assert-Log ($lines -contains 'EXIT 0x00000000') 'The app did not exit cleanly.'
}

$result = if ($failures) { "FAIL $Case`: $($failures -join ' ')" } else { "PASS $Case" }
$result | Tee-Object -Append "$Output/results.txt" | Write-Host
if ($failures) { exit 1 }
