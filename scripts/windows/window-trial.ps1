param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/trial.ps1" -Program $Program

. "$PSScriptRoot/screen.ps1" -Pictures $Pictures

$Look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'

try {
    foreach ($made in $Program, (Join-Path (Split-Path $Program) 'vlad-window.exe')) {
        $told = (Get-Item $made).VersionInfo
        $icon = [System.Drawing.Icon]::ExtractAssociatedIcon($made).ToBitmap()
        $red = 0
        foreach ($x in 0..($icon.Width - 1)) { foreach ($y in 0..($icon.Height - 1)) { $dot = $icon.GetPixel($x, $y); if ($dot.R -gt 180 -and $dot.G -lt 90) { $red++ } } }
        "$($told.FileDescription), version $($told.ProductVersion) of $($told.ProductName), an icon with $red red dots"
        if ($told.ProductName -ne 'Vlad' -or $red -lt 100) { throw "$made does not carry the name and icon of Vlad" }
    }
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Set-ItemProperty $Look AppsUseLightTheme 0
    Invoke-Vlad
    $window = Get-Keeper window.sock
    "the window is process $window"
    Save-Picture 'dark'

    Send-Keys '"typed $PID" > typed.txt; Get-ChildItem~'
    $shell = (Wait-Text "$TrialHome\typed.txt") -replace '\D'
    "what was typed in the window arrived in the terminal, process $shell"
    Save-Picture 'typed'

    Send-Keys '"a{ç}{ã}o" | Set-Content -Encoding utf8 accents.txt~'
    $accents = Get-Content -Raw -Encoding utf8 (Wait-Written "$TrialHome\accents.txt")
    if ($accents.Trim() -ne "a$([char]0xE7)$([char]0xE3)o") { throw "accents arrived as $accents" }
    Send-Keys 'ping -t 127.0.0.1~'
    Start-Sleep -Seconds 2
    Send-Keys '^c'
    Start-Sleep -Seconds 2
    Send-Keys '"once" >> times.txt~'
    $null = Wait-Text "$TrialHome\times.txt"
    Send-Keys '{UP}~'
    Start-Sleep -Seconds 1
    $times = @(Get-Content "$TrialHome\times.txt").Count
    if ($times -ne 2) { throw "the arrow up and Enter ran the line $times times" }
    Set-Clipboard '"pasted" > pasted.txt'
    Send-Keys '^+v'
    Send-Keys '~'
    "accents, Ctrl+C, arrow up and paste work: $(Wait-Text "$TrialHome\pasted.txt")"
    "the terminal wrote: $((Get-Content -Raw "$Doors\terminals\2") -replace "$([char]27)", '<ESC>')"
    Save-Picture 'keys'

    Start-Sleep -Seconds 5
    $parts = [ordered]@{ window = $window; core = Get-Keeper core.sock; holder = Get-Keeper holder-1.sock }
    $before = @{}
    foreach ($part in $parts.Keys) { $before[$part] = (Get-Process -Id $parts[$part]).TotalProcessorTime.TotalMilliseconds }
    Start-Sleep -Seconds 10
    foreach ($part in $parts.Keys) { "ten idle seconds cost the $part $((Get-Process -Id $parts[$part]).TotalProcessorTime.TotalMilliseconds - $before[$part]) ms of processor" }

    Set-ItemProperty $Look AppsUseLightTheme 1
    Save-Picture 'light'
    Send-Keys '^,'
    Save-Picture 'settings'
    Send-Keys '{ESC}'
    Send-Keys '^q'
    Click-At 148 228
    Start-Sleep -Seconds 2
    Save-Picture 'folder-dialog'
    New-Item -ItemType Directory "$TrialHome\garden" | Out-Null
    Set-Content "$TrialHome\garden\roses.md" "# Roses`n`n- [ ] water them`n"
    Send-Keys "$TrialHome\garden~"
    Start-Sleep -Seconds 1
    Click-At 463 473
    Start-Sleep -Seconds 2
    Save-Picture 'editor'
    if (-not (Select-String -Quiet 'garden' "$Doors\editor-folders.json")) { throw 'the chosen folder did not arrive' }

    $windowProgram = Join-Path (Split-Path $Program) 'vlad-window.exe'
    Move-Item $windowProgram "$windowProgram.older"
    Copy-Item "$windowProgram.older" $windowProgram
    (Get-Item $windowProgram).LastWriteTime = Get-Date
    Start-Sleep -Seconds 12
    Save-Picture 'update'
    if (-not (Get-Process -Id $window -ErrorAction SilentlyContinue)) { throw 'the window ended' }
    Click-At 954 560
    Start-Sleep -Seconds 6
    Save-Picture 'renewed'
    $renewed = Get-Keeper window.sock
    if ($renewed -eq $window -or (Get-Process -Id $window -ErrorAction SilentlyContinue)) { throw 'the window did not become new' }
    if (-not (Get-Process -Id $renewed -ErrorAction SilentlyContinue)) { throw 'the new window is not there' }
    if (-not (Get-Process -Id $shell -ErrorAction SilentlyContinue)) { throw 'the session ended with the window' }
    "the window became process $renewed and the terminal is still process $shell"
    'WINDOW PROVEN'
} catch {
    Save-Picture 'failure'
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
