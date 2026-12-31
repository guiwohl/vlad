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
$ShelfKeeper = $null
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

function Open-Shelf {
    $script:ShelfKeeper = Start-Process -PassThru -WindowStyle Hidden python -ArgumentList "$PSScriptRoot/shelf.py", $Port, "$TrialHome\shelf"
    Copy-Item "$Root/scripts/install.ps1" "$TrialHome\shelf\install.ps1"
    $env:VLAD_RELEASES = "http://127.0.0.1:$Port"
    $env:VLAD_TRIAL_SHELF = "http://127.0.0.1:$Port"
    $env:VLAD_TRIAL_KEY = New-Key 'own'
}

function Close-Shelf { if ($ShelfKeeper) { Stop-Process -Id $ShelfKeeper.Id -Force -ErrorAction SilentlyContinue } }
