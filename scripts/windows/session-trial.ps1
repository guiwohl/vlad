param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/trial.ps1" -Program $Program

$Tab = '2'

function Read-Session([string] $moment) {
    Invoke-Vlad tab, send, $Tab, ('"$kept $PID $PWD" > ''' + "$TrialHome\$moment.txt'") | Out-Host
    $told = Wait-Text "$TrialHome\$moment.txt"
    "$moment, the terminal says: $told" | Out-Host
    $told
}

try {
    Invoke-Vlad core, start
    Invoke-Vlad core, status
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad tab, send, $Tab, '$kept = 41 + 1'
    $before = Read-Session 'before'

    $core = Get-Keeper core.sock
    $holder = Get-Keeper holder-1.sock
    Stop-Process -Id $core -Force
    Wait-Process -Id $core -ErrorAction SilentlyContinue
    Invoke-Vlad core, start
    $next = Get-Keeper core.sock
    if ($next -eq $core) { throw 'the core did not restart' }
    if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder did not stay' }
    Invoke-Vlad tab, list
    if ((Read-Session 'after a restart') -ne $before) { throw 'the session did not survive the restart' }
    "SESSION SURVIVED A RESTART: core $core became $next, holder $holder stayed, the shell is still: $before"

    Move-Item $Program "$Program.older"
    Copy-Item "$Program.older" $Program
    (Get-Item $Program).LastWriteTime = Get-Date
    foreach ($attempt in 1..300) {
        $renewed = Get-Keeper core.sock
        if ($renewed -ne $next) { break }
        Start-Sleep -Milliseconds 100
    }
    if ($renewed -eq $next) { throw 'the core did not go on as the new program' }
    Invoke-Vlad tab, list
    if ((Read-Session 'after an update') -ne $before) { throw 'the session did not survive the update' }
    if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder did not stay during the update' }
    "SESSION SURVIVED AN UPDATE: core $next became $renewed, holder $holder stayed, the shell is still: $before"

    Invoke-Vlad doctor
    Invoke-Vlad core, stop
    foreach ($process in $renewed, $holder) {
        Wait-Process -Id $process -Timeout 20 -ErrorAction SilentlyContinue
        if (Get-Process -Id $process -ErrorAction SilentlyContinue) { throw "process $process stayed after the core was stopped" }
    }
    Assert-NoConsole
    'NOTHING STAYED BEHIND'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
