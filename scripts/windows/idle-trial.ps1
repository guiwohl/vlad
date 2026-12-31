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
    $changes = [EchoMeter]::Changes(0, 0, 1024, 712, $Seconds)
    $after = Get-Cost $parts
    "$state, $Seconds seconds: window $($after.window - $before.window) ms, core $($after.core - $before.core) ms, holder $($after.holder - $before.holder) ms of processor" | Out-Host
    $places = $changes | Group-Object { $_ -replace '^after .* from ' } | Sort-Object Count -Descending | Select-Object -First 4
    "  the picture changed $($changes.Count) times; most often: $(($places | ForEach-Object { "$($_.Count) times $($_.Name)" }) -join '; ')" | Out-Host
    @{ Changes = $changes.Count; Cost = $after.window - $before.window }
}

try {
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad
    $null = Measure-Idle 'a fresh window, its cursor blinking'
    Save-Picture 'idle'
    Start-Sleep -Seconds 30
    $null = Measure-Idle 'after a minute, the cursor at rest'
    Invoke-Vlad config, set, sidebar.sections, 'usage,spaces,files'
    $quiet = Measure-Idle 'without the meters'
    Save-Picture 'quiet'
    if ($quiet.Changes -gt 0 -or $quiet.Cost -gt 300) { throw 'an idle window draws' }
    Assert-NoConsole
    'AN IDLE WINDOW DRAWS NOTHING'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
