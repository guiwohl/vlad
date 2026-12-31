param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/trial.ps1" -Program $Program
. "$PSScriptRoot/screen.ps1" -Pictures $Pictures
Add-Type -Path "$PSScriptRoot/echo-meter.cs"
function Measure-Echo([string] $where) {
    Assert-InFront
    $waits = [EchoMeter]::Measure(340, 90, 640, 200, 80)
    $told = @{ Median = $waits[40]; Worst = $waits[-1] }
    if ($told.Median -gt 4000) { throw "nothing typed $where was seen" }
    "from key to picture, $where{0} median {1:N1} ms, nine of ten under {2:N1} ms, worst {3:N1} ms" -f ',', $told.Median, $waits[71], $told.Worst | Out-Host
    $told
}

function Close-Window {
    $window = Get-Keeper window.sock
    Stop-Process -Id $window -Force
    Wait-Process -Id $window -ErrorAction SilentlyContinue
}

try {
    foreach ($instance in 'faraway', 'trial') {
        $env:VLAD_INSTANCE = $instance
        Invoke-Vlad core, start
        Invoke-Vlad space, add, $instance, $TrialHome
        Invoke-Vlad tab, open, $instance
        Invoke-Vlad config, set, terminal.cursor_blink, 'false'
    }
    $far = & "$PSScriptRoot/far-machine.ps1" -Folder (New-Item -ItemType Directory "$TrialHome\far").FullName -Door "$TrialHome\Local\vlad\faraway\core.sock" -Version (& $Program --version).Split(' ')[-1]

    $said = & $Program machine add faraway --trust $far.Another 2>&1 | Out-String
    "with another fingerprint: $LASTEXITCODE $said"
    if ($LASTEXITCODE -eq 0 -or (Test-Path "$TrialHome\far\known")) { throw 'a key was trusted that nobody approved' }
    Invoke-Vlad machine, connect, faraway, --trust, $far.Fingerprint
    if (-not (Test-Path "$TrialHome\far\known")) { throw 'the approved key was not kept' }
    Invoke-Vlad machine, list
    Invoke-Vlad --on, faraway, tab, list
    'ONLY THE APPROVED KEY WAS TRUSTED'

    Invoke-Vlad
    Start-Sleep -Seconds 6
    Click-At 200 15
    Save-Picture 'near'
    $near = Measure-Echo 'on this machine'
    Close-Window
    $env:VLAD_HOST = 'faraway'
    Invoke-Vlad
    Start-Sleep -Seconds 6
    Click-At 200 15
    Save-Picture 'far'
    $away = Measure-Echo 'through ssh'
    Save-Picture 'far-typed'
    $added = $away.Median - $near.Median
    "ssh adds {0:N1} ms to the median and {1:N1} ms to the worst" -f $added, ($away.Worst - $near.Worst)
    if ($added -gt 30) { throw 'typing through ssh is too slow' }
    Assert-NoConsole
    'REMOTE CORE PROVEN'
} catch {
    Save-Picture 'remote-failure'
    Show-Evidence
    throw
} finally {
    if ($far) { Stop-Process -Id $far.Process -Force -ErrorAction SilentlyContinue }
    Remove-Item "$env:ProgramData\ssh\ssh_config" -ErrorAction SilentlyContinue
    $env:VLAD_HOST = ''
    foreach ($Doors in "$TrialHome\Local\vlad\faraway", "$TrialHome\Local\vlad\trial") { Stop-Trial }
}
