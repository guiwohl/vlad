param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/shelf.ps1" -Program $Program
. "$PSScriptRoot/screen.ps1" -Pictures $Pictures
Add-Type -Path "$PSScriptRoot/pseudo-console.cs"

$Installer = "http://127.0.0.1:$Port/install.ps1"
$Temporary = "$TrialHome\temporary"
$Face = '  ##nn#nnnn#nn##'.Replace('#', [char] 0x2588).Replace('n', [char] 0x2580)
$Square = [string] [char] 0x25A0
$Red = '38;2;229;56;59m'
$DistantKeeper = $null

function Open-DistantShelf {
    $script:DistantKeeper = Start-Process -PassThru -WindowStyle Hidden python -ArgumentList "$Root/scripts/release/distant-shelf.py", $Shelf, '9.8.7', "$TrialHome\port"
    foreach ($attempt in 1..100) { if (Test-Path "$TrialHome\port") { break }; Start-Sleep -Milliseconds 100 }
    $script:Distant = "http://127.0.0.1:$([IO.File]::ReadAllText("$TrialHome\port"))"
}

function Set-Surroundings([hashtable] $wanted) {
    foreach ($name in $wanted.Keys) { if ($null -eq $wanted[$name]) { Remove-Item "Env:$name" -ErrorAction SilentlyContinue } else { Set-Item "Env:$name" $wanted[$name] } }
}

function Use-Surroundings([hashtable] $wanted, [scriptblock] $work) {
    $before = @{}
    foreach ($name in $wanted.Keys) { $before[$name] = [Environment]::GetEnvironmentVariable($name) }
    Set-Surroundings $wanted
    try { & $work } finally { Set-Surroundings $before }
}

function Open-Console([string] $line, [int] $columns, [hashtable] $surroundings) {
    New-Item -ItemType Directory -Force $Temporary | Out-Null
    Use-Surroundings (@{ PSModulePath = $null; TMP = $Temporary; TEMP = $Temporary } + $surroundings) { [PseudoConsole]::new($line, $columns, 40) }
}

function Get-Plain([string] $said) { $said -replace '\x1b(\[[0-9;?]*[A-Za-z]|\][^\a]*\a)', ' ' }

function Wait-Bar([PseudoConsole] $console) {
    foreach ($attempt in 1..600) {
        if ($console.Said -match '[1-9][0-9]%') { return }
        Start-Sleep -Milliseconds 50
    }
    throw "no bar appeared: $(Get-Plain $console.Said)"
}

function Visit([string] $shell, [string] $name, [int] $columns = 100, [string] $road = 'releases', [string] $signs = 'every', [hashtable] $surroundings = @{}, [switch] $IsInterrupted) {
    $told = "$TrialHome\$name-$shell.screen"
    $line = "$shell -NoProfile -ExecutionPolicy Bypass -File `"$PSScriptRoot\look-visit.ps1`" -Installer $Installer -Told `"$told`" -Signs $signs"
    $console = Open-Console $line $columns (@{ VLAD_RELEASES = "$Distant/$road" } + $surroundings)
    try {
        if ($IsInterrupted) { Wait-Bar $console; $console.Type([string] [char] 3) }
        $hasEnded = $console.EndsWithin(120000)
    } finally { $console.Dispose() }
    $rows = [IO.File]::ReadAllLines($told)
    "--- $name in $shell", $rows | Out-Host
    if (-not $hasEnded) { throw "$name in $shell did not end" }
    if ($rows[0] -ne 'cursor True') { throw "$name in $shell did not give the cursor back" }
    if (@(Get-ChildItem $Temporary -Filter 'vlad-*').Count -ne 0) { throw "$name in $shell left its temporary folder" }
    @{ Name = "$name in $shell"; Trouble = $rows[1]; Screen = $rows[2..($rows.Count - 1)] -join "`n"; Said = $console.Said }
}

function Assert-Shows($seen, [string[]] $wanted) { foreach ($text in $wanted) { if (-not $seen.Screen.Contains($text)) { throw "$($seen.Name) does not show: $text" } } }

function Assert-Lacks($seen, [string[]] $unwanted) { foreach ($text in $unwanted) { if ($seen.Screen.Contains($text) -or $seen.Said.Contains($text)) { throw "$($seen.Name) shows: $text" } } }

function Assert-NotInstalled($seen) { if ((Test-Path $Programs) -or (Test-Path "$TrialHome\Local\vlad\installed")) { throw "$($seen.Name) installed something" } }

function Assert-RedFace([string] $name) {
    $picture = [System.Drawing.Bitmap]::new("$Pictures\$name.png")
    $own = $other = 0
    for ($y = 0; $y -lt $picture.Height; $y += 4) {
        for ($x = 0; $x -lt $picture.Width; $x += 4) {
            $dot = $picture.GetPixel($x, $y)
            if ($dot.R -eq 0xE5 -and $dot.G -eq 0x38 -and $dot.B -eq 0x3B) { $own++ }
            elseif ($dot.R -eq 0xE7 -and $dot.G -eq 0x48 -and $dot.B -eq 0x56) { $other++ }
        }
    }
    $picture.Dispose()
    "picture $name holds $own points in the red of Vlad and $other in the red of the console"
    if ($own -lt 300 -or $other -gt 100) { throw "something drew over the face in $name" }
}

function Save-InstallerPictures {
    $words = 'powershell', '-NoProfile', '-NoExit', '-Command', "`"irm $Installer | iex`""
    $window = Use-Surroundings @{ PSModulePath = $null; VLAD_RELEASES = "$Distant/slow" } { Start-Process -PassThru conhost.exe -ArgumentList $words }
    try {
        Start-Sleep -Seconds 8
        Save-Picture 'installer-at-work'
        Assert-RedFace 'installer-at-work'
        foreach ($attempt in 1..240) { if (Test-Path "$TrialHome\Local\vlad\installed") { break }; Start-Sleep -Milliseconds 500 }
        Save-Picture 'installer-done'
        Assert-RedFace 'installer-done'
    } finally { Get-CimInstance Win32_Process -Filter "ParentProcessId = $($window.Id)" | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }; Stop-Process -Id $window.Id -Force -ErrorAction SilentlyContinue }
}

try {
    Open-Shelf
    Publish-Version 9.8.7 own
    Open-DistantShelf

    foreach ($shell in 'powershell', 'pwsh') {
        $seen = Visit $shell 'interrupted' -road 'slow' -IsInterrupted
        Assert-Shows $seen 'Installing Vlad 9.8.7', '%'
        Assert-Lacks $seen '100%', 'is installed'
        Assert-NotInstalled $seen

        $seen = Visit $shell 'broken' -road 'broken'
        if ($seen.Trouble -notmatch 'could not be fetched\. Nothing was changed\.') { throw "a broken download says: $($seen.Trouble)" }
        Assert-NotInstalled $seen
    }
    'WHAT IS STOPPED OR BROKEN LEAVES NOTHING BEHIND'

    Save-InstallerPictures

    foreach ($shell in 'powershell', 'pwsh') {
        $seen = Visit $shell 'wide'
        Assert-Shows $seen $Face, 'Installing Vlad 9.8.7', ($Square * 32), '100%', ' MB', 'Vlad 9.8.7 is installed.', 'opens the window', 'opens it in the terminal'
        if (-not $seen.Said.Contains($Red)) { throw 'the face is not red' }
        $steps = @([regex]::Matches($seen.Said, '\d+%') | ForEach-Object { $_.Value } | Select-Object -Unique).Count
        if ($steps -lt 4) { throw "the bar moved only $steps times" }

        $seen = Visit $shell 'colourless' -surroundings @{ NO_COLOR = '1' }
        Assert-Shows $seen $Face, '100%'
        Assert-Lacks $seen $Red

        $seen = Visit $shell 'ascii' -signs 'ascii'
        Assert-Shows $seen ('#' * 32), '100%'
        Assert-Lacks $seen ([string] [char] 0x2588), $Square

        $seen = Visit $shell 'narrow' 32
        Assert-Shows $seen '100%', 'Vlad 9.8.7 is installed.', 'vlad tui'
        Assert-Lacks $seen 'opens it in'
        if (@($seen.Screen -split "`n" | Where-Object { $_.Contains('%') }).Count -ne 1) { throw 'the bar does not stay on its line' }
    }

    $console = Open-Console "powershell -NoProfile -ExecutionPolicy Bypass -File `"$Root\scripts\install.ps1`"" 100 @{ VLAD_RELEASES = "$Distant/releases" }
    try { $hasEnded = $console.EndsWithin(120000) } finally { $console.Dispose() }
    if (-not $hasEnded -or -not $console.Said.Contains($Face.Trim())) { throw "run as a file it shows: $(Get-Plain $console.Said)" }
    'IT LOOKS THE SAME IN BOTH SHELLS, FROM A LINE AND FROM A FILE'

    $heavy = [IO.File]::Create("$TrialHome\shelf\heavy")
    $heavy.SetLength(200MB)
    $heavy.Dispose()
    foreach ($shell in 'powershell', 'pwsh') {
        & $shell -NoProfile -ExecutionPolicy Bypass -File "$PSScriptRoot/download-trial.ps1" -Installer "$Root\scripts\install.ps1" -Heavy "http://127.0.0.1:$Port/heavy" -Folder $TrialHome
        if ($LASTEXITCODE -ne 0) { throw "the download of $shell failed" }
    }
    'THE INSTALLER LOOKS AS IT SHOULD'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
    Close-Shelf
    if ($DistantKeeper) { Stop-Process -Id $DistantKeeper.Id -Force -ErrorAction SilentlyContinue }
}
