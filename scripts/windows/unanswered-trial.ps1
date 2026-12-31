param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/shelf.ps1" -Program $Program

$Failing = [ordered]@{ '0.4.0' = 'ends at once'; '0.5.0' = 'hangs before it listens'; '0.6.0' = 'listens and never answers'; '0.9.0' = 'hangs while a client keeps asking for a core' }
$asking = $null

function Get-Cores { @(Get-CimInstance Win32_Process | Where-Object { $_.Name -like '*vlad*.exe' -and $_.CommandLine -match '"?core"? "?run"?' }) }

function Assert-OneCore {
    foreach ($attempt in 1..40) {
        $cores = Get-Cores
        if ($cores.Count -eq 1) { return }
        Start-Sleep -Milliseconds 250
    }
    throw "there are $($cores.Count) cores: $($cores.CommandLine)"
}

function Start-Asking {
    $line = "while (`$true) { & '$Program' core start *>> '$TrialHome\asked.log'; Start-Sleep -Milliseconds 200 }"
    Start-Process -PassThru -WindowStyle Hidden pwsh -ArgumentList '-NoProfile', '-Command', "`"$line`""
}

function Stop-Asking {
    if ($asking) { Stop-Process -Id $asking.Id -Force -ErrorAction SilentlyContinue }
    $script:asking = $null
}

try {
    Open-Shelf
    Publish-Version 0.1.0 own
    if (-not (Invoke-Installer '')) { throw 'the installer failed' }
    $Program = "$Programs\vlad.exe"
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad tab, send, $Tab, '$kept = 41 + 1'
    $before = Read-Session 'before'
    $holder = Get-Keeper holder-1.sock

    foreach ($version in $Failing.Keys) {
        Publish-Version $version own
        $clock = [Diagnostics.Stopwatch]::StartNew()
        if ($version -eq '0.9.0') { $asking = Start-Asking }
        $said = & $Program update 2>&1 | Out-String
        "a version that $($Failing[$version]): $LASTEXITCODE $($said.Trim())"
        $isBack = $false
        while (-not $isBack -and $clock.Elapsed.TotalSeconds -lt 60) {
            Start-Sleep -Milliseconds 250
            $told = & $Program core status 2>&1 | Out-String
            $isBack = $LASTEXITCODE -eq 0 -and (& $Program --version) -eq '0.1.0'
        }
        "after $([int] $clock.Elapsed.TotalSeconds) s: $($told.Trim())"
        Get-Content "$TrialHome\Local\vlad\core.log" -Tail 3 -ErrorAction SilentlyContinue
        if (-not $isBack) { throw "the former version did not answer after one that $($Failing[$version])" }
        Assert-Version 0.1.0 "after a version that $($Failing[$version])"
        if ((Read-Session "after $version") -ne $before) { throw 'the session did not survive' }
        if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder did not stay' }
        if ($asking -and -not (Test-Path "$TrialHome\asked.log")) { throw 'nobody asked for a core' }
        Stop-Asking
        Assert-OneCore
        "ENDED AND BACK: $($Failing[$version])"
    }

    Publish-Version 0.7.0 own
    Invoke-Vlad update
    Assert-Version 0.7.0 'after a version that is well'
    if ((Read-Session 'after 0.7.0') -ne $before) { throw 'the session did not survive a good version' }
    Invoke-Vlad core, status
    'A VERSION THAT DOES NOT ANSWER ALWAYS GIVES WAY'

    Publish-Version 0.8.0 own
    $said = & $Program update 2>&1 | Out-String
    "a version that starts slowly: $LASTEXITCODE $($said.Trim())"
    Start-Sleep -Seconds 30
    Assert-Version 0.8.0 'half a minute after a slow start'
    Invoke-Vlad core, status
    if ((Read-Session 'after 0.8.0') -ne $before) { throw 'the session did not survive a slow version' }
    Assert-OneCore
    Assert-NoConsole
    'A SLOW VERSION IS WAITED FOR'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Asking
    Stop-Trial
    Close-Shelf
}
