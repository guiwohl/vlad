if (-not $env:GITHUB_ACTIONS) { throw 'this changes how cmd behaves, so it runs only on a throwaway runner' }

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path "$PSScriptRoot/../..").Path
$Place = Join-Path $env:USERPROFILE "vlad holder & (trial) $PID"
$Expands = "$Place\100%PATH%"
$Processor = 'HKCU:\Software\Microsoft\Command Processor'
New-Item -ItemType Directory $Place, $Expands | Out-Null
$sources = "$PSScriptRoot/holder-trial.c", "$Root/packages/holder/windows/program_lines.c", "$Root/packages/machine/windows/command_line.c", "$Root/packages/machine/windows/own_program.c", "$Root/packages/machine/windows/processes.c"
clang -std=c23 -O1 -DWIN32_LEAN_AND_MEAN -DUNICODE -D_UNICODE @sources -o "$Place\trial.exe" -lws2_32 -lshell32
if ($LASTEXITCODE -ne 0) { throw 'the trial was not built' }
[IO.File]::WriteAllText("$Place\args.cmd", "@`"%~dp0trial.exe`" say %*`r`n")
Copy-Item "$Place\args.cmd" $Expands
New-Item -Force $Processor | Out-Null
Set-ItemProperty $Processor DelayedExpansion 1
Push-Location $Place
try {
    & "$Place\trial.exe" $Place "$Expands\args.cmd"
    if ($LASTEXITCODE -ne 0) { throw 'the holder did not pass' }
    'THE HOLDER KEEPS WORDS AND KIN APART'
} finally {
    Pop-Location
    Remove-ItemProperty $Processor DelayedExpansion
}
