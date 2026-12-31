param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/shelf.ps1" -Program $Program

$Used = "$Programs\vlad.exe"
$Window = "$Programs\vlad-window.exe"

function Get-VersionAt([string] $path) { if (Test-Path $path) { (& $path --version) } else { 'nothing' } }

function Assert-Both([string] $wanted, [string] $moment) {
    $found = @(Get-VersionAt $Used; ([IO.File]::ReadAllText($Window) -split 'version of this trial: ')[-1].Trim())
    "$moment, there are $($found -join ' and ')" | Out-Host
    if ($found[0] -ne $wanted -or $found[1] -ne $wanted) { throw "$moment, not both programs are $wanted" }
}

function Assert-Gone([string] $moment) {
    if ((Test-Path $Programs) -or (Test-Path $Entry) -or (Test-Path "$TrialHome\Local\vlad\installed")) { throw "$moment, something stayed: $(Get-ChildItem -Force $Programs -ErrorAction SilentlyContinue)" }
    "$moment, nothing stayed" | Out-Host
}

function Stop-InstallerHalfway([int] $programsMoved) {
    $line = "& ([scriptblock]::Create((Invoke-RestMethod http://127.0.0.1:$Port/install.ps1)))"
    $modules = $env:PSModulePath
    Remove-Item Env:PSModulePath
    try { $installer = Start-Process -PassThru -WindowStyle Hidden powershell -ArgumentList '-NoProfile', '-Command', $line } finally { $env:PSModulePath = $modules }
    while (-not $installer.HasExited) {
        $moved = @(Get-ChildItem -Force $Programs -Filter '.vlad*.still-used-*' -ErrorAction SilentlyContinue).Count
        if ($moved -ge $programsMoved) { break }
    }
    $wasThere = -not $installer.HasExited
    Stop-Process -Id $installer.Id -Force -ErrorAction SilentlyContinue
    $installer.WaitForExit()
    "stopped with $moved moved, while it was $(if ($wasThere) { 'at work' } else { 'gone' }): $((Get-ChildItem -Force $Programs).Name -join ', ')" | Out-Host
    $wasThere
}

try {
    Open-Shelf
    Publish-Version 0.1.0 own
    if (-not (Invoke-Installer '')) { throw 'the installer failed' }
    Assert-Both 0.1.0 'at first'

    Publish-Version 0.2.0 own
    $holding = [IO.File]::Open($Used, 'Open', 'Read', 'Read')
    try { $isDone = Invoke-Installer '' } finally { $holding.Dispose() }
    if ($isDone) { throw 'the installer moved a program nobody let it move' }
    Assert-Both 0.1.0 'after the second move failed'
    if (@(Get-ChildItem -Force $Programs -Filter '.vlad*').Count -ne 0) { throw "it left $((Get-ChildItem -Force $Programs).Name)" }
    if (-not (Invoke-Installer '')) { throw 'the installer did not recover' }
    Assert-Both 0.2.0 'after trying again'
    'A FAILED MOVE CHANGES NOTHING'

    $record = "$TrialHome\Local\vlad\installed"
    foreach ($version in '0.3.0', '0.3.1') {
        Publish-Version $version own
        $kept = [IO.File]::Open($record, 'Open', 'Read', 'Read')
        try { $isDone = Invoke-Installer '' } finally { $kept.Dispose() }
        if ($isDone) { throw 'the installer wrote a receipt nobody let it write' }
        Assert-Both 0.2.0 'after the receipt could not be written'
    }
    if (-not (Invoke-Installer '')) { throw 'the installer did not recover' }
    Assert-Both 0.3.1 'after trying again'
    'A FAILED RECEIPT CHANGES NOTHING'

    $stopped = 0
    foreach ($attempt in 1..6) {
        $version = "0.3.$($attempt + 1)"
        Publish-Version $version own
        if (Stop-InstallerHalfway (1 + $attempt % 2)) { $stopped++ }
        if (-not (Invoke-Installer '')) { throw 'the installer did not go on where another stopped' }
        Assert-Both $version 'after going on'
    }
    if ($stopped -eq 0) { throw 'no installer was stopped at work' }
    "$stopped OF 6 INSTALLERS STOPPED AT WORK, AND THE NEXT ONE WENT ON"

    Publish-Version 0.3.9 own
    $null = Stop-InstallerHalfway 1
    if (-not (Invoke-Installer '-Uninstall')) { throw 'Vlad was not taken away after an installer was stopped' }
    Assert-Gone 'after taking away what was half installed'

    New-Item -ItemType Directory "$Programs\vlad.exe" | Out-Null
    if (Invoke-Installer '-Replace') { throw 'the installer replaced a folder' }
    if (Test-Path $Window) { throw 'a first installation that failed left a program' }
    Remove-Item -Recurse -Force $Programs
    if (-not (Invoke-Installer '')) { throw 'the installer did not recover from a failed first time' }
    if (-not (Invoke-Installer '-Uninstall')) { throw 'Vlad was not taken away' }
    Assert-Gone 'at the end'
    'A BROKEN INSTALLATION ALWAYS RECOVERS'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
    Close-Shelf
}
