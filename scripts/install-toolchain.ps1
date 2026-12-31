$ErrorActionPreference = 'Stop'

$bloodVersion = '0.0.26'
$bloodSha256 = '99ce754484151e748bb0a02d67c5e2889c25ba56f1b1a805a28bc4d96d3f3cbb'
$toolchain = Join-Path $HOME ".blood/toolchains/v$bloodVersion"

if (-not (Test-Path (Join-Path $toolchain 'bin/blood.exe'))) {
    $archive = "blood-$bloodVersion-windows-x86_64.zip"
    $downloaded = Join-Path ([IO.Path]::GetTempPath()) $archive
    Invoke-WebRequest -MaximumRetryCount 5 -RetryIntervalSec 3 -OutFile $downloaded "https://github.com/anomalyco/blood/releases/download/v$bloodVersion/$archive"
    $found = (Get-FileHash -Algorithm SHA256 $downloaded).Hash.ToLowerInvariant()
    if ($found -ne $bloodSha256) { throw "SHA-256 mismatch for ${archive}: $found" }
    Expand-Archive -Force $downloaded $toolchain
    Remove-Item $downloaded
}

$blood = Get-ChildItem -Recurse -Filter blood.exe $toolchain | Select-Object -First 1
if (-not $blood) { throw "no blood.exe in $toolchain" }
if ($env:GITHUB_PATH) { $blood.DirectoryName | Out-File -Append -Encoding utf8 $env:GITHUB_PATH }
Write-Output "Blood $bloodVersion in $($blood.DirectoryName)"
