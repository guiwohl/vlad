param([Parameter(Mandatory)][string] $Program)

if (-not $env:GITHUB_ACTIONS) { throw 'this changes the PATH of the person, so it runs only on a throwaway runner' }

. "$PSScriptRoot/trial.ps1" -Program $Program

Remove-Item Env:VLAD_INSTANCE
$Doors = "$TrialHome\Local\vlad\default"
$Bash = 'C:\Program Files\Git\bin\bash.exe'
$Openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$Root = (Resolve-Path "$PSScriptRoot/../..").Path
$Port = 22823
$Shelf = (New-Item -ItemType Directory "$TrialHome\shelf\latest\download").FullName
$Programs = "$TrialHome\Local\Programs\Vlad"
$Entry = "$TrialHome\Roaming\Microsoft\Windows\Start Menu\Programs\Vlad.lnk"
$Base = $Program
$Tab = '2'

function Get-UserPath { [string] (Get-Item HKCU:\Environment).GetValue('Path', '', 'DoNotExpandEnvironmentNames') }

function New-Key([string] $name) {
    & $Openssl genpkey -algorithm ed25519 -out "$TrialHome\$name.pem"
    & $Openssl pkey -in "$TrialHome\$name.pem" -pubout -outform DER -out "$TrialHome\$name.der"
    [Convert]::ToBase64String([IO.File]::ReadAllBytes("$TrialHome\$name.der")[-32..-1])
}

function Publish-Version([string] $version, [string] $key) {
    $made = New-Item -ItemType Directory "$TrialHome\made\$version\release"
    foreach ($name in 'vlad.exe', 'vlad-window.exe') {
        Copy-Item $Base "$($made.Parent)\$name"
        [IO.File]::AppendAllText("$($made.Parent)\$name", "`nversion of this trial: $version`n")
    }
    & "$Root/scripts/release/pack-windows.ps1" -Built $made.Parent.FullName -Archive "$made\vlad-windows-x86_64.zip" | Out-Host
    [IO.File]::WriteAllText("$($made.Parent)\CHANGELOG.md", "# Changelog`n`n## $version - 2026-01-02`n`n- Something new in $version.`n")
    Push-Location $made.Parent
    & $Bash "$Root/scripts/release/bulletin.sh".Replace('\', '/') $version release
    if ($LASTEXITCODE -ne 0) { throw 'the list of versions was not made' }
    & $Openssl pkeyutl -sign -rawin -inkey "$TrialHome\$key.pem" -in release/latest.json -out release/raw
    [IO.File]::WriteAllText("$made\latest.json.sig", [Convert]::ToBase64String([IO.File]::ReadAllBytes("$made\raw")))
    Remove-Item release/raw
    Pop-Location
    Remove-Item "$Shelf\*"
    Copy-Item "$made\*" $Shelf
    $kept = New-Item -ItemType Directory "$TrialHome\shelf\download\v$version"
    Copy-Item "$made\vlad-windows-x86_64.zip" $kept
}

function Invoke-Installer([string] $words, [string] $shell = 'powershell') {
    $line = "`$ErrorActionPreference = 'Stop'; & ([scriptblock]::Create((Invoke-RestMethod http://127.0.0.1:$Port/install.ps1))) $words"
    $said = & $shell -NoProfile -Command $line 2>&1 | Out-String
    "installer $words with $shell -> $LASTEXITCODE $($said.Trim())" | Out-Host
    $script:Said = $said
    $LASTEXITCODE -eq 0
}

function Read-Session([string] $moment) {
    Invoke-Vlad tab, send, $Tab, ('"$kept $PID" > ''' + "$TrialHome\$moment.txt'") | Out-Null
    Wait-Text "$TrialHome\$moment.txt"
}

function Assert-Version([string] $wanted, [string] $moment) {
    $said = & $Program --version
    if ($said -ne $wanted) { throw "$moment, vlad says $said and not $wanted" }
    "$moment, vlad is $wanted"
}

try {
    $shelfKeeper = Start-Process -PassThru -WindowStyle Hidden python -ArgumentList "$PSScriptRoot/shelf.py", $Port, "$TrialHome\shelf"
    Copy-Item "$Root/scripts/install.ps1" "$TrialHome\shelf\install.ps1"
    $env:VLAD_RELEASES = "http://127.0.0.1:$Port"
    $env:VLAD_TRIAL_SHELF = "http://127.0.0.1:$Port"
    $env:VLAD_TRIAL_KEY = New-Key 'own'
    $null = New-Key 'stranger'
    $pathBefore = Get-UserPath
    Publish-Version 0.1.0 own

    $sums = [IO.File]::ReadAllText("$Shelf\SHA256SUMS")
    [IO.File]::WriteAllText("$Shelf\SHA256SUMS", ($sums -replace '^.{8}', '00000000'))
    if ((Invoke-Installer '') -or $Said -notmatch 'damaged' -or (Test-Path $Programs)) { throw 'a damaged archive was installed' }
    [IO.File]::WriteAllText("$Shelf\SHA256SUMS", $sums)

    foreach ($shell in 'powershell', 'pwsh') { if (-not (Invoke-Installer '' $shell)) { throw 'the installer failed' } }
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
    'A VERSION THAT DOES NOT ANSWER GIVES WAY'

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
    'INSTALL PROVEN'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
    if ($shelfKeeper) { Stop-Process -Id $shelfKeeper.Id -Force -ErrorAction SilentlyContinue }
}
