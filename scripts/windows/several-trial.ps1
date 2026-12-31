param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/trial.ps1" -Program $Program
. "$PSScriptRoot/screen.ps1" -Pictures $Pictures
. "$PSScriptRoot/far-service.ps1"
Add-Type -Path "$PSScriptRoot/echo-meter.cs"

$Machines = [ordered]@{ trial = '1'; oak = '2'; elm = '3' }
$Letters = 30
$Ports = [ordered]@{ oak = 22823; elm = 22824 }
$far = @{}
$Pairs = 'seen aabbccddeeffgghhiijjkkllmmnnooppqqrrssttuuvvwwxxyyzz 1122334455'

function Send-Line([string] $machine, [string] $moment) {
    Click-At 200 15
    Send-Keys "^%$($Machines[$machine])"
    Start-Sleep -Seconds 1
    Send-Keys ('{ESC}"$env:VLAD_INSTANCE $PWD ' + $Pairs + '" > ' + "$moment.txt~")
}

function Assert-Typed([string] $machine, [string] $moment) {
    Send-Line $machine $moment
    Assert-Heard $machine $moment
}

function Assert-Heard([string] $machine, [string] $moment) {
    $told = Wait-Text "$TrialHome\$machine\$moment.txt"
    if ($told -ne "$machine $TrialHome\$machine $Pairs") { throw "what was typed for $machine arrived at $told" }
    "$moment, $machine heard what was typed for it" | Out-Host
}

function Wait-Return([string] $machine) {
    foreach ($attempt in 1..15) {
        Send-Line $machine "again-$attempt"
        foreach ($look in 1..10) {
            if (Test-Path "$TrialHome\$machine\again-$attempt.txt") { return Assert-Heard $machine "again-$attempt" }
            Start-Sleep -Milliseconds 300
        }
    }
    throw "$machine did not come back"
}

function Measure-Typing([string] $state) {
    Click-At 200 15
    $window = Get-Process -Id (Get-Keeper window.sock)
    $before = $window.TotalProcessorTime.TotalMilliseconds
    Assert-InFront
    $waits = [EchoMeter]::Measure(340, 90, 640, 200, $Letters)
    $window.Refresh()
    $cost = ($window.TotalProcessorTime.TotalMilliseconds - $before) / $Letters
    "$state{0} from key to picture{0} median {1:N1} ms, nine of ten under {2:N1} ms, worst {3:N1} ms, {4:N0} ms of processor for each key" -f ',', $waits[$Letters / 2], $waits[$Letters * 0.9], $waits[-1], $cost | Out-Host
    if ($waits[$Letters / 2] -gt 4000) { throw "nothing typed was seen with $state" }
    $cost
}

function Wait-Rest {
    $window = Get-Process -Id (Get-Keeper window.sock)
    foreach ($attempt in 1..15) {
        $before = $window.TotalProcessorTime
        Start-Sleep -Seconds 3
        $window.Refresh()
        if (($window.TotalProcessorTime - $before).TotalMilliseconds -lt 100) { return }
    }
    throw 'the window with several machines never came to rest'
}

function Wait-Standing([string] $machine, [string] $words) {
    foreach ($attempt in 1..60) {
        $list = & $Program machine list 2>&1 | Out-String
        if ($list -split "`n" | Where-Object { $_ -match "\b$machine\b" -and $_ -match $words }) { return }
        Start-Sleep -Seconds 1
    }
    throw "$machine never read $words`: $list"
}

function Start-Far([string] $machine) {
    & "$PSScriptRoot/far-machine.ps1" -Folder (New-Item -ItemType Directory "$TrialHome\far\$machine").FullName -Door "$TrialHome\Local\vlad\$machine\core.sock" -Version (& $Program --version).Split(' ')[-1] -Alias $machine -Port $Ports[$machine]
}

try {
    foreach ($machine in $Machines.Keys) {
        $env:VLAD_INSTANCE = $machine
        New-Item -ItemType Directory "$TrialHome\$machine" | Out-Null
        Invoke-Vlad core, start
        Invoke-Vlad space, add, "place-of-$machine", "$TrialHome\$machine"
        Invoke-Vlad tab, open, "place-of-$machine"
        Invoke-Vlad config, set, terminal.cursor_blink, 'false'
    }
    $env:VLAD_INSTANCE = 'trial'
    foreach ($machine in $Ports.Keys) {
        $far[$machine] = Start-Far $machine
        Invoke-Vlad machine, add, $machine, --trust, $far[$machine].Fingerprint
        Wait-Standing $machine 'Connected'
    }
    Invoke-Vlad machine, list

    Invoke-Vlad
    Start-Sleep -Seconds 8
    Click-At 200 15
    Save-Picture 'several'
    foreach ($machine in 'oak', 'elm', 'trial') {
        Assert-Typed $machine 'together'
        Save-Picture "several-$machine"
    }
    $costOfOneKey = Measure-Typing 'with three machines'
    Invoke-Vlad machine, pause, elm
    Invoke-Vlad machine, connect, elm
    Wait-Standing elm 'Connected'
    Invoke-Vlad config, set, sidebar.sections, 'usage,spaces,files'
    Wait-Rest
    $window = Get-Process -Id (Get-Keeper window.sock)
    $before = $window.TotalProcessorTime.TotalMilliseconds
    $changes = [EchoMeter]::Changes(0, 0, 1024, 712, 10)
    $window.Refresh()
    $cost = $window.TotalProcessorTime.TotalMilliseconds - $before
    "with three machines and no meters, 10 idle seconds cost the window $cost ms of processor"
    $changes
    if ($cost -gt 3 * $costOfOneKey) { throw 'an idle window with several machines works' }

    Stop-Far $far.oak.Service
    Start-Sleep -Seconds 3
    Save-Picture 'several-away'
    Assert-Typed trial 'alone'
    Assert-Typed elm 'alone'
    'A MACHINE THAT WENT AWAY LEFT THE OTHERS AT WORK'

    Remove-Item -Recurse "$TrialHome\far\oak\sshd.log" -ErrorAction SilentlyContinue
    Start-Service $far.oak.Service
    Wait-Return oak
    Save-Picture 'several-back'
    'IT CAME BACK BY ITSELF'

    Invoke-Vlad config, set, keys.prefix, 'Ctrl+O'
    $env:VLAD_INSTANCE = 'elm'
    Invoke-Vlad tab, open, place-of-elm
    Invoke-Vlad tab, send, '3', ('Remove-Item Env:VLAD_*; $env:VLAD_INSTANCE = ''trial''; & ''' + $Program + ''' tui; "left with $LASTEXITCODE" > left.txt')
    $record = "$TrialHome\Local\vlad\elm\terminals\3"
    Start-Sleep -Seconds 10
    if (Test-Path "$TrialHome\elm\left.txt") { throw "vlad tui ended: $(Get-Content -Raw $record)" }
    Invoke-Vlad tab, send, '3', ('"' + $Pairs + '" > interface.txt')
    $told = Wait-Text "$TrialHome\trial\interface.txt"
    if ($told -ne $Pairs) { throw "the terminal interface made of a line sent to it: $told" }
    Click-At 200 15
    Send-Keys '^%3'
    Start-Sleep -Seconds 1
    Click-At 115 275
    Save-Picture 'interface'
    Send-Keys ('"' + $Pairs + '" > through.txt~')
    $told = Wait-Text "$TrialHome\trial\through.txt"
    "typed in the window into the terminal interface: $told"
    if ($told -ne $Pairs) { throw 'letters were lost or doubled' }
    foreach ($step in 1..2) {
        Send-Keys '^o'
        Send-Keys '+{DOWN}'
        Start-Sleep -Seconds 2
        Send-Keys '"$env:VLAD_INSTANCE" > interface.txt~'
        Start-Sleep -Seconds 3
        if (Test-Path "$TrialHome\oak\interface.txt") { break }
    }
    Save-Picture 'interface-oak'
    "the terminal interface typed on $(Wait-Text "$TrialHome\oak\interface.txt")"
    Assert-NoConsole
    'SEVERAL MACHINES PROVEN'
} catch {
    Save-Picture 'several-failure'
    Show-Evidence
    throw
} finally {
    foreach ($one in $far.Values) { Remove-Far $one.Service }
    Remove-Item "$env:ProgramData\ssh\ssh_config" -ErrorAction SilentlyContinue
    foreach ($machine in $Machines.Keys) {
        $Doors = "$TrialHome\Local\vlad\$machine"
        Stop-Trial
    }
}
