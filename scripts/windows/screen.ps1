param([Parameter(Mandatory)][string] $Pictures)

$Pictures = (New-Item -ItemType Directory -Force $Pictures).FullName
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

Add-Type -Name Pointer -Namespace Trial -MemberDefinition '
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint what, uint x, uint y, uint data, UIntPtr extra);
'

function Click-At([int] $x, [int] $y) {
    [Trial.Pointer]::SetCursorPos($x, $y) | Out-Null
    Start-Sleep -Milliseconds 300
    [Trial.Pointer]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 80
    [Trial.Pointer]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 300
}

function Assert-InFront {
    $window = Get-Keeper $(if ($env:VLAD_HOST) { "window-$env:VLAD_HOST.sock" } else { 'window.sock' })
    foreach ($attempt in 1..50) {
        if ([ConsoleWatch]::InFront() -eq $window) { return }
        Start-Sleep -Milliseconds 100
    }
    throw "the window of Vlad, process $window, is not in front; in front is $([ConsoleWatch]::DescribeInFront())"
}

function Send-Keys([string] $keys) {
    Assert-InFront
    [System.Windows.Forms.SendKeys]::SendWait($keys)
    Start-Sleep -Milliseconds 300
}
