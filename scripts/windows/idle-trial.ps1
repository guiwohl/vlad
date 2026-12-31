param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/trial.ps1" -Program $Program
. "$PSScriptRoot/screen.ps1" -Pictures $Pictures
Add-Type -Path "$PSScriptRoot/echo-meter.cs"

$Seconds = 30

function Get-Cost([hashtable] $parts) {
    $cost = @{}
    foreach ($part in $parts.Keys) { $cost[$part] = (Get-Process -Id $parts[$part]).TotalProcessorTime.TotalMilliseconds }
    $cost
}

function Measure-Idle([string] $state) {
    Start-Sleep -Seconds 8
    $parts = @{ window = Get-Keeper window.sock; core = Get-Keeper core.sock; holder = Get-Keeper holder-1.sock }
    $before = Get-Cost $parts
    $changes = [EchoMeter]::Changes(0, 0, 1024, 768, $Seconds)
    $after = Get-Cost $parts
    "$state, $Seconds seconds: window $($after.window - $before.window) ms, core $($after.core - $before.core) ms, holder $($after.holder - $before.holder) ms of processor"
    foreach ($change in $changes) { "  $change" }
}

try {
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad
    Measure-Idle 'a fresh window with its cursor blinking'
    Save-Picture 'idle'
    Invoke-Vlad config, set, terminal.cursor_blink, 'false'
    Measure-Idle 'the cursor at rest'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
