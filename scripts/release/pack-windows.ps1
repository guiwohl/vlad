param([Parameter(Mandatory)][string] $Built, [Parameter(Mandatory)][string] $Archive)

$ErrorActionPreference = 'Stop'
$programs = 'vlad.exe', 'vlad-window.exe'
$system = "$env:SystemRoot\System32"

foreach ($program in $programs) {
    $needed = llvm-readobj --coff-imports "$Built/$program" | Select-String '^\s*Name: (.+\.(?:dll|drv))$' | ForEach-Object { $_.Matches[0].Groups[1].Value } | Sort-Object -Unique
    if (-not $needed) { throw "pack-windows: what $program needs could not be read" }
    "$program needs $($needed -join ', ')"
    $foreign = $needed | Where-Object { $_ -match '^(vcruntime|msvcp|concrt|vcomp)' -or ($_ -notlike 'api-ms-win-*' -and -not (Test-Path "$system\$_")) }
    if ($foreign) { throw "pack-windows: $program needs what no Windows is sure to have: $($foreign -join ', ')" }
}

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$Archive = [IO.Path]::GetFullPath($Archive, (Get-Location).Path)
Remove-Item -Force $Archive -ErrorAction SilentlyContinue
$packed = [IO.Compression.ZipFile]::Open($Archive, 'Create')
try {
    foreach ($put in @($programs | ForEach-Object { @{ From = "$Built/$_"; To = "bin/$_" } }) + @('LICENSE', 'NOTICE' | ForEach-Object { @{ From = $_; To = $_ } })) {
        $entry = $packed.CreateEntry($put.To, 'SmallestSize')
        $entry.LastWriteTime = [DateTimeOffset]::new(1980, 1, 1, 0, 0, 0, [TimeSpan]::Zero)
        $into = $entry.Open()
        $from = [IO.File]::OpenRead((Resolve-Path $put.From).Path)
        try { $from.CopyTo($into) } finally { $from.Dispose(); $into.Dispose() }
    }
} finally { $packed.Dispose() }
Get-Item $Archive | Format-Table Name, Length
