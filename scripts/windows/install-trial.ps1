param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/shelf.ps1" -Program $Program

try {
    Open-Shelf
    $null = New-Key 'stranger'
    $pathBefore = Get-UserPath
    Publish-Version 0.1.0 own

    $sums = [IO.File]::ReadAllText("$Shelf\SHA256SUMS")
    [IO.File]::WriteAllText("$Shelf\SHA256SUMS", ($sums -replace '^.{8}', '00000000'))
    if ((Invoke-Installer '') -or $Said -notmatch 'damaged' -or (Test-Path $Programs)) { throw 'a damaged archive was installed' }
    [IO.File]::WriteAllText("$Shelf\SHA256SUMS", $sums)

    foreach ($shell in 'powershell', 'pwsh') { if (-not (Invoke-Installer '' $shell)) { throw 'the installer failed' }; if ($Said.Trim() -cne 'Vlad 0.1.0 is installed. Open it from the Start menu, or with: vlad') { throw "without a console it does not say one line: $Said" } }
    $Program = "$Programs\vlad.exe"
    Assert-Version 0.1.0 'after the installer'
    if (@((Get-UserPath) -split ';' | Where-Object { $_ -eq $Programs }).Count -ne 1) { throw 'the programs are not once on the PATH' }
    $target = (New-Object -ComObject WScript.Shell).CreateShortcut($Entry).TargetPath
    if ($target -ne "$Programs\vlad-window.exe") { throw "the Start menu opens $target" }
    if (@(Get-ChildItem -Force $Programs).Count -ne 4) { throw "there is more than Vlad in $Programs" }
    Get-Content "$TrialHome\Local\vlad\installed", "$TrialHome\Local\vlad\installed-files"
    'INSTALLED WITH ONE LINE'

    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Invoke-Vlad tab, send, $Tab, '$kept = 41 + 1'
    $before = Read-Session 'before'
    $holder = Get-Keeper holder-1.sock

    Publish-Version 0.2.0 stranger
    $said = & $Program update 2>&1 | Out-String
    "with the signature of a stranger: $LASTEXITCODE $said"
    Assert-Version 0.1.0 'after a list signed by a stranger'
    Remove-Item -Recurse "$TrialHome\made\0.2.0", "$TrialHome\shelf\download\v0.2.0"

    foreach ($version in '0.2.0', '0.3.0') {
        Publish-Version $version own
        Invoke-Vlad update
        Assert-Version $version 'after an update'
        if ((Read-Session "with $version") -ne $before) { throw 'the session did not survive the update' }
        if ((Get-Keeper holder-1.sock) -ne $holder) { throw 'the holder did not stay' }
        Get-ChildItem -Force $Programs | Format-Table Name, Length
    }
    "UPDATED TWICE FROM INSIDE: holder $holder stayed and the shell is still $before"

    Publish-Version 0.4.0 own
    $said = & $Program update 2>&1 | Out-String
    "a version whose core does not start: $LASTEXITCODE $said"
    foreach ($attempt in 1..60) { if ((& $Program --version) -eq '0.3.0') { break }; Start-Sleep -Seconds 1 }
    Assert-Version 0.3.0 'after a version that does not answer'
    foreach ($attempt in 1..60) { $null = & $Program core status 2>&1; if ($LASTEXITCODE -eq 0) { break }; Start-Sleep -Milliseconds 500 }
    Invoke-Vlad core, status
    if ((Read-Session 'after a return') -ne $before) { throw 'the session did not survive the return' }
    'A VERSION THAT DOES NOT START GIVES WAY'

    if ((Invoke-Installer '-Uninstall') -or $Said -notmatch 'still running' -or -not (Test-Path $Program)) { throw 'Vlad was taken away while it ran' }
    Invoke-Vlad core, stop
    Wait-Process -Id $holder -Timeout 20 -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 1
    if (-not (Invoke-Installer '-Uninstall')) { throw 'Vlad was not taken away' }
    if ((Test-Path $Programs) -or (Test-Path $Entry) -or (Get-UserPath).TrimEnd(';') -ne $pathBefore.TrimEnd(';')) { throw "something stayed: $(Get-ChildItem -Force $Programs -ErrorAction SilentlyContinue) $(Get-UserPath)" }
    if (Test-Path "$TrialHome\Local\vlad\installed") { throw 'the receipt stayed' }
    'NOTHING OF IT STAYED'

    New-Item -ItemType Directory $Programs | Out-Null
    Set-Content "$Programs\vlad.exe" 'built by hand'
    if ((Invoke-Installer '') -or $Said -notmatch 'was not put there by this installer') { throw 'a program of somebody else was replaced' }
    if (-not (Invoke-Installer '-Replace')) { throw 'the installer did not replace when asked' }
    Assert-Version 0.4.0 'after replacing when asked'
    if (-not (Invoke-Installer '-Uninstall')) { throw 'Vlad was not taken away the second time' }
    Assert-NoConsole
    'INSTALL PROVEN'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
    Close-Shelf
}
