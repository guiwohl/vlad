param([Parameter(Mandatory)][string] $Program, [Parameter(Mandatory)][string] $Pictures)

. "$PSScriptRoot/trial.ps1" -Program $Program

$Pictures = (New-Item -ItemType Directory -Force $Pictures).FullName
$Look = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

function Save-Picture([string] $name) {
    Start-Sleep -Milliseconds 1500
    $screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $picture = [System.Drawing.Bitmap]::new($screen.Width, $screen.Height)
    $canvas = [System.Drawing.Graphics]::FromImage($picture)
    $canvas.CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)
    $picture.Save("$Pictures\$name.png")
    $canvas.Dispose()
    $picture.Dispose()
    "picture $name, $($screen.Width) by $($screen.Height)"
}

function Send-Keys([string] $keys) {
    [System.Windows.Forms.SendKeys]::SendWait($keys)
    Start-Sleep -Milliseconds 300
}

try {
    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    Invoke-Vlad tab, open, web
    Set-ItemProperty $Look AppsUseLightTheme 0
    Invoke-Vlad
    $window = Get-Keeper window.sock
    "the window is process $window"
    Save-Picture 'dark'

    Send-Keys '"typed $PID" > typed.txt; Get-ChildItem~'
    "what was typed in the window arrived in the terminal: $(Wait-Text "$TrialHome\typed.txt")"
    Save-Picture 'typed'

    Start-Sleep -Seconds 5
    $parts = [ordered]@{ window = $window; core = Get-Keeper core.sock; holder = Get-Keeper holder-1.sock }
    $before = @{}
    foreach ($part in $parts.Keys) { $before[$part] = (Get-Process -Id $parts[$part]).TotalProcessorTime.TotalMilliseconds }
    $threads = @{}
    (Get-Process -Id $window).Threads | ForEach-Object { $threads[$_.Id] = $_.TotalProcessorTime.TotalMilliseconds }
    Start-Sleep -Seconds 10
    (Get-Process -Id $window).Threads | ForEach-Object { "thread $($_.Id) $($_.TotalProcessorTime.TotalMilliseconds - $threads[$_.Id]) user $($_.UserProcessorTime.TotalMilliseconds)" }
    foreach ($part in $parts.Keys) { "ten idle seconds cost the $part $((Get-Process -Id $parts[$part]).TotalProcessorTime.TotalMilliseconds - $before[$part]) ms of processor" }

    Set-ItemProperty $Look AppsUseLightTheme 1
    Save-Picture 'light'
    if (-not (Get-Process -Id $window -ErrorAction SilentlyContinue)) { throw 'the window ended' }
    'WINDOW PROVEN'
} catch {
    Save-Picture 'failure'
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
