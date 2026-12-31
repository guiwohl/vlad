param([Parameter(Mandatory)][string] $Program)

$ErrorActionPreference = 'Stop'
$Program = (Resolve-Path $Program).Path
$home_folder = Join-Path $env:USERPROFILE "vlad-trial-$PID"
New-Item -ItemType Directory $home_folder, "$home_folder\Local", "$home_folder\Roaming" | Out-Null
$env:USERPROFILE = $home_folder
$env:LOCALAPPDATA = "$home_folder\Local"
$env:APPDATA = "$home_folder\Roaming"
$env:VLAD_INSTANCE = 'trial'
$run = "$home_folder\Local\vlad\trial"

$Tab = '2'

function Show-Evidence {
    $core = Start-Process $Program -ArgumentList core, run -PassThru -NoNewWindow -RedirectStandardError "$home_folder\run.log" -RedirectStandardOutput "$home_folder\said.log"
    if ($core.WaitForExit(5000)) { "a core in the foreground ended with $($core.ExitCode)" } else { Stop-Process -Id $core.Id -Force }
    Get-ChildItem -Recurse -File $home_folder | ForEach-Object {
        "--- $($_.FullName) ($($_.Length) bytes)"
        if ($_.Length -lt 20000 -and $_.Extension -in '.log', '.sock', '.txt', '.standing', '.json') { Get-Content $_.FullName -ErrorAction SilentlyContinue }
    }
    Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like "*$Program*" -or $_.Name -eq 'powershell.exe' } | Format-List ProcessId, ParentProcessId, CommandLine
}

function Invoke-Vlad([string[]] $words) {
    $said = & $Program @words 2>&1 | Out-String
    "vlad $($words -join ' ') -> $LASTEXITCODE $($said.Trim())"
    if ($LASTEXITCODE -ne 0) { throw "vlad $($words -join ' ') ended with $LASTEXITCODE" }
}

function Wait-Text([string] $path) {
    foreach ($attempt in 1..300) {
        $text = Get-Content -Raw $path -ErrorAction SilentlyContinue
        if ($text -and $text.EndsWith("`n")) { return $text.Trim() }
        Start-Sleep -Milliseconds 100
    }
    throw "$path was not written"
}

function Get-Keeper([string] $door) { [int]((Get-Content -Raw "$run\$door").Trim().Split(' ')[1]) }

try {
    Invoke-Vlad core, start
    Invoke-Vlad core, status
    Invoke-Vlad space, add, web, $home_folder
    Invoke-Vlad tab, open, web
    Invoke-Vlad tab, list
    Invoke-Vlad tab, send, $Tab, ('$kept = 41 + 1; "$kept $PID $PWD" > ''' + "$home_folder\before.txt'")
    $before = Wait-Text "$home_folder\before.txt"
    "before the core restarts, the terminal says: $before"

    $core = Get-Keeper core.sock
    $holder = Get-Keeper holder-1.sock
    Stop-Process -Id $core -Force
    Wait-Process -Id $core -ErrorAction SilentlyContinue
    Invoke-Vlad core, start
    $next = Get-Keeper core.sock
    if ($next -eq $core) { throw 'the core did not restart' }
    if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder did not stay' }

    Invoke-Vlad tab, list
    Invoke-Vlad tab, send, $Tab, ('"$kept $PID $PWD" > ''' + "$home_folder\after.txt'")
    $after = Wait-Text "$home_folder\after.txt"
    "after the core restarted, the terminal says:  $after"
    if ($after -ne $before) { throw 'the session did not survive' }
    "SESSION SURVIVED: core $core became $next, holder $holder stayed, terminal said '$after' twice"

    Invoke-Vlad doctor
    Invoke-Vlad core, stop
} catch {
    Show-Evidence
    throw
} finally {
    foreach ($door in 'core.sock', 'holder-1.sock') {
        if (Test-Path "$run\$door") { Stop-Process -Id (Get-Keeper $door) -Force -ErrorAction SilentlyContinue }
    }
}
