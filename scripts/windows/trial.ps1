param([Parameter(Mandatory)][string] $Program)

$ErrorActionPreference = 'Stop'
$Program = (Resolve-Path $Program).Path
$TrialHome = Join-Path $env:USERPROFILE "vlad-trial-$PID"
New-Item -ItemType Directory $TrialHome, "$TrialHome\Local", "$TrialHome\Roaming", "$TrialHome\Desktop", "$TrialHome\Documents" | Out-Null
$env:USERPROFILE = $TrialHome
$env:LOCALAPPDATA = "$TrialHome\Local"
$env:APPDATA = "$TrialHome\Roaming"
$env:VLAD_INSTANCE = 'trial'
$Doors = "$TrialHome\Local\vlad\trial"
Add-Type -Path "$PSScriptRoot/console-watch.cs"
[ConsoleWatch]::Begin()

function Show-Consoles {
    $processes = @{}
    Get-CimInstance Win32_Process | ForEach-Object { $processes[[int]$_.ProcessId] = $_ }
    foreach ($console in $processes.Values | Where-Object { $_.Name -in 'cmd.exe', 'conhost.exe', 'OpenConsole.exe', 'WindowsTerminal.exe' }) {
        "--- a console process and those it comes from"
        for ($one = $console; $one; $one = $parent) {
            "  $($one.ProcessId) $($one.Name): $($one.CommandLine)"
            $parent = $processes[[int]$one.ParentProcessId]
            if ($parent -and $parent.CreationDate -gt $one.CreationDate) { $parent = $null }
        }
    }
}

function Assert-NoConsole {
    "Vlad and what it started ran: $([ConsoleWatch]::BegunByVlad() -join ', ')" | Out-Host
    $seen = [ConsoleWatch]::Seen()
    if ($seen) { throw "console windows appeared over Vlad:`n$($seen -join "`n")" }
    'NO CONSOLE WINDOW APPEARED' | Out-Host
}

function Show-Evidence {
    Get-ChildItem -Recurse -File $TrialHome | Where-Object { $_.FullName -notlike "$TrialHome\AppData\*" } | ForEach-Object {
        "--- $($_.FullName) ($($_.Length) bytes)"
        if ($_.DirectoryName -like '*\terminals') { "the terminal showed: $((Get-Content -Raw $_.FullName -ErrorAction SilentlyContinue) -replace "$([char]27)", '<ESC>')" }
        elseif ($_.Length -lt 20000 -and $_.Extension -in '.log', '.sock', '.txt', '.standing', '.json') { Get-Content $_.FullName -ErrorAction SilentlyContinue }
    }
    Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*vlad*.exe*' } | Format-List ProcessId, ParentProcessId, CommandLine
    [ConsoleWatch]::Seen()
    Show-Consoles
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

function Wait-Lines([string] $path, [string[]] $wanted) {
    foreach ($attempt in 1..300) {
        $found = @(Get-Content $path -ErrorAction SilentlyContinue)
        if (($found -join '|') -eq ($wanted -join '|')) { return }
        Start-Sleep -Milliseconds 100
    }
    throw "$path holds $($found -join '|') and not $($wanted -join '|')"
}

function Wait-Written([string] $path) {
    $null = Wait-Text $path
    $path
}

function Get-Keeper([string] $door) {
    foreach ($attempt in 1..100) {
        $words = Get-Content -Raw "$Doors\$door" -ErrorAction SilentlyContinue
        if ($words) { return [int]($words.Trim().Split(' ')[1]) }
        Start-Sleep -Milliseconds 100
    }
    throw "nobody keeps $door"
}

function Stop-Trial {
    foreach ($kind in 'window*.sock', 'core.sock', 'holder-*.sock') {
        foreach ($door in Get-ChildItem "$Doors\$kind" -ErrorAction SilentlyContinue) { Stop-Process -Id (Get-Keeper $door.Name) -Force -ErrorAction SilentlyContinue }
    }
}
