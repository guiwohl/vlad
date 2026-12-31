param([Parameter(Mandatory)][string] $Program)

if (-not $env:GITHUB_ACTIONS) { throw 'this makes a second account, so it runs only on a throwaway runner' }

. "$PSScriptRoot/trial.ps1" -Program $Program

$Stranger = 'vladstranger'
$Told = Join-Path $env:PUBLIC "vlad-stranger-$PID"

Add-Type -Name Frame -Namespace Trial -MemberDefinition '
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr window, int how);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr window);
'

$Knocking = {
    param([int] $port, [string] $words, [string] $told)
    $line = [Net.Sockets.TcpClient]::new('127.0.0.1', $port)
    $stream = $line.GetStream()
    $stream.ReadTimeout = 5000
    $heard = 'nothing'
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($words)
        $stream.Write($bytes, 0, $bytes.Length)
        $line.Client.Shutdown('Send')
        $count = $stream.Read([byte[]]::new(64), 0, 64)
        if ($count -gt 0) { $heard = "$count bytes" }
    } catch { }
    [IO.File]::WriteAllText($told, "$([Environment]::UserName) heard $heard")
}

function Get-Port([string] $door) { [int] ((Get-Content -Raw "$Doors\$door").Trim().Split(' ')[0]) }

function Get-Script([int] $port, [string] $told) {
    $path = $env:SystemDrive + '/Windows/win.ini'
    [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes("& { $Knocking } $port '$path' '$told'"))
}

function Assert-Minimized([bool] $wanted, [string] $moment) {
    Start-Sleep -Seconds 3
    $is = [Trial.Frame]::IsIconic($Frame)
    "$moment, the window is $(if ($is) { 'still small' } else { 'raised' })" | Out-Host
    if ($is -ne $wanted) { throw "$moment, the window did the wrong thing" }
}

try {
    New-Item -ItemType Directory $Told | Out-Null
    icacls $Told /grant '*S-1-5-32-545:(OI)(CI)M' | Out-Null
    $secret = ConvertTo-SecureString ([Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(24)) + 'aA1!') -AsPlainText -Force
    New-LocalUser -Name $Stranger -Password $secret | Out-Null
    $who = [pscredential]::new("$env:COMPUTERNAME\$Stranger", $secret)

    Invoke-Vlad core, start
    Invoke-Vlad
    $window = Get-Keeper window.sock
    foreach ($attempt in 1..100) {
        $Frame = (Get-Process -Id $window).MainWindowHandle
        if ($Frame -ne [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 200
    }
    Start-Sleep -Seconds 3
    [Trial.Frame]::ShowWindow($Frame, 6) | Out-Null
    Assert-Minimized $true 'before anybody rings'

    foreach ($door in 'window.sock', 'core.sock', 'holder-1.sock') {
        $asked = Start-Process -PassThru -Wait -Credential $who -WorkingDirectory "$env:SystemRoot\System32" powershell -ArgumentList '-NoProfile', '-EncodedCommand', (Get-Script (Get-Port $door) "$Told\$door.txt")
        $said = Get-Content -Raw "$Told\$door.txt"
        "at $door, $said"
        if ($asked.ExitCode -ne 0 -or $said -ne "$Stranger heard nothing") { throw "a stranger was heard at $door" }
        Assert-Minimized $true "after a stranger rang at $door"
    }
    Invoke-Vlad core, status

    Start-Process -Wait (Join-Path (Split-Path $Program) 'vlad-window.exe')
    Assert-Minimized $false 'after the own person rang'
    'STRANGERS STAY OUTSIDE'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
    Remove-LocalUser $Stranger -ErrorAction SilentlyContinue
    Remove-Item -Recurse -Force $Told -ErrorAction SilentlyContinue
}
