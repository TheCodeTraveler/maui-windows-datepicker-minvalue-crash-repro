# Runs each case in its own process. Usage: run.ps1 -Exe <Repro.exe> -Output <folder>
# Changes the runner's time zone and culture, and puts both back.
param([Parameter(Mandatory)][string]$Exe, [Parameter(Mandatory)][string]$Output)

$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Output | Out-Null
$Output = (Resolve-Path $Output).Path
$Exe = (Resolve-Path $Exe).Path

Add-Type -AssemblyName System.Drawing, System.Windows.Forms

function Save-Screen($name) {
    try {
        $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        $bitmap = [System.Drawing.Bitmap]::new($bounds.Width, $bounds.Height)
        $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
        $graphics.CopyFromScreen(0, 0, 0, 0, $bitmap.Size)
        $bitmap.Save("$Output/$name.png", [System.Drawing.Imaging.ImageFormat]::Png)
        $graphics.Dispose()
        $bitmap.Dispose()
    }
    catch { Write-Host "No picture $name`: $_" }
}

function Invoke-Case($name, $timeZone, $reproCase) {
    tzutil /s $timeZone
    $log = "$Output/$name.log"
    Set-Content $log $null
    $env:REPRO_CASE = $reproCase
    $env:REPRO_LOG = $log
    $process = Start-Process $Exe -PassThru
    # Without this, ExitCode is empty after the process ends
    $null = $process.Handle
    $read = 0
    $deadline = (Get-Date).AddSeconds(90)
    do {
        $exited = $process.HasExited
        $lines = @(Get-Content $log)
        for (; $read -lt $lines.Count; $read++) {
            if ($lines[$read] -match '^STEP (\S+)') { Save-Screen "$name-$($Matches[1])" }
        }
        Start-Sleep -Milliseconds 200
    } until ($exited -or (Get-Date) -gt $deadline)

    if (-not $process.HasExited) {
        Save-Screen "$name-timeout"
        Stop-Process -Id $process.Id -Force
        Add-Content $log 'TIMEOUT'
    }
    $process.WaitForExit()
    Add-Content $log ('EXIT 0x{0:X8}' -f $process.ExitCode)
    Write-Host "===== $name"
    Get-Content $log | Write-Host
}

$originalTimeZone = tzutil /g
$originalCulture = (Get-Culture).Name
$started = Get-Date
try {
    Set-Culture en-US
    Invoke-Case 'bug' 'W. Europe Standard Time' 'bug'
    Invoke-Case 'control-utc' 'UTC' 'bug'
    Invoke-Case 'workaround' 'W. Europe Standard Time' 'workaround'
}
finally {
    tzutil /s $originalTimeZone
    Set-Culture $originalCulture
    Write-Host "Time zone and culture are back to '$originalTimeZone' and '$originalCulture'."
}

Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Level = 1, 2; StartTime = $started } -ErrorAction SilentlyContinue |
    Where-Object { $_.Message -match 'Repro' } | Format-List TimeCreated, ProviderName, Id, Message | Out-String -Width 300 | Set-Content "$Output/eventlog.txt"
