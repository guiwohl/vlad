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

    Move-Item $Program "$Program.older-$PID"
    Copy-Item "$Program.older-$PID" $Program
    (Get-Item $Program).LastWriteTime = Get-Date
    $renewed = Wait-Renewed $core { Get-Keeper core.sock }
    $inner = Wait-Renewed $inner { Get-InnerCore }
    foreach ($attempt in 1..100) {
        if ((Get-Content -Raw "$Doors\holder-1.standing" -ErrorAction SilentlyContinue) -match 'older one goes on') { break }
        Start-Sleep -Milliseconds 100
    }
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
    Invoke-Vlad tab, open, web
    $next = Get-Keeper holder-1.sock
    if ($next -eq $holder) { throw 'the holder did not become another' }
    "THE OUTDATED HOLDER LEFT AFTER ITS LAST TERMINAL, AND PROCESS $next KEEPS THE NEXT ONE"
} catch {
    Show-Evidence
    throw
} finally {
    $env:VLAD_INSTANCE = 'trial'
    if ($inner) { Stop-Process -Id $inner -Force -ErrorAction SilentlyContinue }
    Stop-Trial
}
