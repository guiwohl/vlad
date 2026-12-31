param([Parameter(Mandatory)][string] $Shelf, [Parameter(Mandatory)][string] $Version)

$ErrorActionPreference = 'Stop'
if (-not $env:GITHUB_ACTIONS) { throw 'this changes the PATH of the person, so it runs only on a throwaway runner' }

$root = (Resolve-Path "$PSScriptRoot/../..").Path
$trial = (New-Item -ItemType Directory "$env:USERPROFILE\vlad-release-$PID").FullName
New-Item -ItemType Directory "$trial\Local", "$trial\Roaming" | Out-Null
$env:LOCALAPPDATA = "$trial\Local"
$env:APPDATA = "$trial\Roaming"
$port = 22824
$env:VLAD_RELEASES = "http://127.0.0.1:$port"
$vlad = "$trial\Local\Programs\Vlad\vlad.exe"
$keeper = Start-Process -PassThru -WindowStyle Hidden python -ArgumentList "$root/scripts/windows/shelf.py", $port, (Resolve-Path $Shelf).Path

function Invoke-Vlad {
    & $vlad @args
    if ($LASTEXITCODE -ne 0) { throw "vlad $args ended with $LASTEXITCODE" }
}

try {
    Start-Sleep -Seconds 2
    & "$root/scripts/install.ps1"
    foreach ($program in $vlad, "$trial\Local\Programs\Vlad\vlad-window.exe") {
        $told = (Get-Item $program).VersionInfo
        if (-not "$($told.FileVersion)".StartsWith($Version) -or $told.ProductName -ne 'Vlad') { throw "$program says it is $($told.ProductName) $($told.FileVersion) and not $Version" }
    }
    if ((Invoke-Vlad --version) -ne "vlad $Version") { throw 'the program and the release do not agree on the version' }
    Invoke-Vlad space add web $trial
    Invoke-Vlad tab open web
    Invoke-Vlad tab send 2 "'answered' > '$trial\answer.txt'"
    foreach ($attempt in 1..100) { if (Test-Path "$trial\answer.txt") { break }; Start-Sleep -Milliseconds 200 }
    if ((Get-Content "$trial\answer.txt") -ne 'answered') { throw 'the terminal did not answer' }
    Invoke-Vlad core stop --stop-working-agents
    Start-Sleep -Seconds 3
    & "$root/scripts/install.ps1" -Uninstall
    if (Test-Path "$trial\Local\Programs\Vlad") { throw 'something of Vlad stayed' }
    'THE RELEASE INSTALLS, ANSWERS AND LEAVES'
} finally {
    Get-Process vlad -ErrorAction SilentlyContinue | Where-Object { $_.Path -eq $vlad } | Stop-Process -Force
    Stop-Process -Id $keeper.Id -Force -ErrorAction SilentlyContinue
}
