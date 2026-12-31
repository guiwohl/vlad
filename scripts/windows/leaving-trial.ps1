param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/trial.ps1" -Program $Program

function Wait-Left([int] $process, [string] $who) {
    Wait-Process -Id $process -Timeout 25 -ErrorAction SilentlyContinue
    if (Get-Process -Id $process -ErrorAction SilentlyContinue) { throw "$who, process $process, did not leave" }
    "$who, process $process, left" | Out-Host
}

function Get-InnerCore { [int] ((Get-Content -Raw "$TrialHome\Local\vlad\inner\core.sock" -ErrorAction SilentlyContinue) -split '\s+')[1] }

function Wait-Renewed([int] $former, [scriptblock] $keeper) {
    foreach ($attempt in 1..300) {
        $now = & $keeper
        if ($now -and $now -ne $former) { return $now }
        Start-Sleep -Milliseconds 100
    }
    throw 'a core did not go on as the new program'
}

function Enter-Replacement([string] $mark) {
    Move-Item $Program "$Program.$mark-$PID"
    Copy-Item "$Program.$mark-$PID" $Program
    (Get-Item $Program).LastWriteTime = Get-Date
}

function Wait-Outdated {
    foreach ($attempt in 1..100) {
        if ((Get-Content -Raw "$Doors\holder-1.standing" -ErrorAction SilentlyContinue) -match 'older one goes on') { return }
        Start-Sleep -Milliseconds 100
    }
    throw "the holder never said that it is outdated"
}

function Wait-Shown([string] $record, [string] $words) {
    foreach ($attempt in 1..300) {
        if ((Get-Content -Raw $record -ErrorAction SilentlyContinue) -match $words) { return }
        Start-Sleep -Milliseconds 100
    }
    throw "$words was never shown: $((Get-Content -Raw $record) -replace "$([char]27)", '<ESC>')"
}

function Start-AgainInInterface([int] $outdated) {
    $env:VLAD_INSTANCE = 'viewer'
    Invoke-Vlad core, start
    Invoke-Vlad space, add, view, $TrialHome
    Invoke-Vlad tab, open, view
    Invoke-Vlad tab, send, 2, ('Remove-Item Env:VLAD_*; $env:VLAD_INSTANCE = ''trial''; & ''' + $Program + ''' tui')
    $record = "$TrialHome\Local\vlad\viewer\terminals\2"
    Wait-Shown $record 'again'
    Invoke-Vlad tab, send, 2, ' '
    $env:VLAD_INSTANCE = 'trial'
    foreach ($attempt in 1..60) {
        & $Program tab send $script:last '"back" > back.txt' 2>&1 | Out-Null
        if (Test-Path "$TrialHome\back.txt") { break }
        Start-Sleep -Milliseconds 500
    }
    $null = Wait-Text "$TrialHome\back.txt"
    if ((Get-Content -Raw $record) -match 'could not be started') { throw 'the person was told that it could not be started' }
    if ((Get-Keeper holder-1.sock) -eq $outdated) { throw 'the outdated holder went on' }
}

$inner = 0
try {
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad tab, send, 2, ('$env:VLAD_INSTANCE = ''inner''; & ''' + $Program + ''' core start; "$PID" > ''' + "$TrialHome\inner.txt'")
    $shell = Wait-Text "$TrialHome\inner.txt"
    $inner = Get-InnerCore
    $core = Get-Keeper core.sock
    $holder = Get-Keeper holder-1.sock

    if ((Get-Content -Raw "$Doors\holder-1.standing" -ErrorAction SilentlyContinue) -match 'older one goes on') { throw 'a holder of the program in place says it is outdated' }

    Enter-Replacement 'older'
    $renewed = Wait-Renewed $core { Get-Keeper core.sock }
    $inner = Wait-Renewed $inner { Get-InnerCore }
    Wait-Outdated
    Get-Content "$Doors\holder-1.standing"

    Stop-Process -Id $renewed -Force
    Wait-Process -Id $renewed -ErrorAction SilentlyContinue
    Invoke-Vlad core, start
    Invoke-Vlad tab, list
    if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder left while it had a terminal' }

    Invoke-Vlad tab, close, 2, --stop-work
    Wait-Left $shell 'the shell of the closed tab'
    if (-not (Get-Process -Id $inner -ErrorAction SilentlyContinue)) { throw 'a core started from the tab ended with it' }
    $env:VLAD_INSTANCE = 'inner'
    Invoke-Vlad core, status
    $env:VLAD_INSTANCE = 'trial'
    'A CORE STARTED FROM A TAB OUTLIVES IT'

    Wait-Left $holder 'the outdated holder'
    $opened = Invoke-Vlad tab, open, web
    $opened
    $last = [regex]::Match($opened, 'Opened tab (\d+)').Groups[1].Value
    $next = Get-Keeper holder-1.sock
    if ($next -eq $holder) { throw 'the holder did not become another' }
    "THE OUTDATED HOLDER LEFT AFTER ITS LAST TERMINAL, AND PROCESS $next KEEPS THE NEXT ONE"

    $core = Get-Keeper core.sock
    Enter-Replacement 'former'
    $null = Wait-Renewed $core { Get-Keeper core.sock }
    Wait-Outdated
    Invoke-Vlad tab, send, $last, 'exit 3'
    Start-AgainInInterface $next
    'ITS ONLY PROGRAM STARTED AGAIN THOUGH THE OUTDATED HOLDER LEFT'
} catch {
    Show-Evidence
    throw
} finally {
    $env:VLAD_INSTANCE = 'trial'
    if ($inner) { Stop-Process -Id $inner -Force -ErrorAction SilentlyContinue }
    foreach ($Doors in "$TrialHome\Local\vlad\viewer", $Doors) { Stop-Trial }
}
