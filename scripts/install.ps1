param([switch] $Uninstall, [switch] $Replace)

function Install-Vlad([bool] $isLeaving, [bool] $isReplacing) {
    Set-StrictMode -Version 2
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'

    $releases = if ($env:VLAD_RELEASES) { $env:VLAD_RELEASES } else { 'https://github.com/guiwohl/vlad/releases' }
    $programs = "$env:LOCALAPPDATA\Programs\Vlad"
    $state = "$env:LOCALAPPDATA\vlad"
    $receipt = "$state\installed"
    $files = "$state\installed-files"
    $entry = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Vlad.lnk"
    $names = 'vlad-window.exe', 'vlad.exe'
    $papers = 'LICENSE', 'NOTICE'
    $onPath = "path $programs"

    function Get-Sum([string] $path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLowerInvariant() }

    function Get-Lines([string] $path) { if (Test-Path -LiteralPath $path) { [IO.File]::ReadAllLines($path) } else { @() } }

    function Set-Lines([string] $path, [string[]] $lines) {
        [IO.File]::WriteAllText("$path.new", ($lines -join "`n") + "`n")
        Move-Item -Force -LiteralPath "$path.new" $path
    }

    function Get-Told([string] $path) { "program $(Get-Sum $path) $($path.Replace('\', '/'))" }

    function Test-Ours([string] $path) { (Test-Path -LiteralPath $path -PathType Leaf) -and @(Get-Lines $receipt) -ccontains (Get-Told $path) }

    function Test-Used([string] $path) {
        try { [IO.File]::Open($path, 'Open', 'ReadWrite', 'None').Dispose(); $false }
        catch [IO.IOException], [UnauthorizedAccessException] { $true }
    }

    function Get-Neighbours { if (Test-Path -LiteralPath $programs) { Get-ChildItem -Force -File -LiteralPath $programs | Where-Object { $_.Name -match '^\.vlad(-window)?\.(new|former|still-used-\d+)\.exe$' } } }

    function Clear-Neighbours {
        Remove-Item -Force -LiteralPath "$state\updates\change" -ErrorAction SilentlyContinue
        Get-Neighbours | Remove-Item -Force -ErrorAction SilentlyContinue
    }

    function Get-Download([string] $address, [string] $path) {
        try { Invoke-WebRequest -UseBasicParsing -UserAgent vlad -Uri $address -OutFile $path }
        catch { throw "$address could not be fetched. Nothing was changed. $($_.Exception.Message)" }
    }

    function Get-Version([string] $program) {
        $said = "$program.said"
        $asked = Start-Process -PassThru -Wait -WindowStyle Hidden -FilePath $program -ArgumentList '--version' -RedirectStandardOutput $said
        if ($asked.ExitCode -ne 0) { throw "the new version does not start on this system, so nothing was changed. $(Split-Path -Leaf $program) ended with $($asked.ExitCode)." }
        ([IO.File]::ReadAllText($said).Trim() -split ' ')[-1]
    }

    function Set-Program([string] $from, [string] $name) {
        $place = "$programs\$name"
        $hidden = "$programs\.$($name.Replace('.exe', ''))"
        Copy-Item -LiteralPath $from "$hidden.new.exe"
        if (Test-Path -LiteralPath $place) {
            $number = 1
            while (Test-Path -LiteralPath "$hidden.still-used-$number.exe") { $number++ }
            Move-Item -LiteralPath $place "$hidden.still-used-$number.exe"
        }
        Move-Item -LiteralPath "$hidden.new.exe" $place
    }

    function Get-UserPath {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
        try { [string] $key.GetValue('Path', '', 'DoNotExpandEnvironmentNames') } finally { $key.Close() }
    }

    function Set-UserPath([string] $path) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
        try { $key.SetValue('Path', $path, 'ExpandString') } finally { $key.Close() }
        [Environment]::SetEnvironmentVariable('VLAD_TELLS_OF_A_NEW_PATH', $null, 'User')
    }

    function Add-ToUserPath {
        $path = Get-UserPath
        if (@($path -split ';') -contains $programs) { return @(Get-Lines $files) -ccontains $onPath }
        Set-UserPath $(if ($path) { "$($path.TrimEnd(';'));$programs" } else { $programs })
        $true
    }

    function Remove-FromUserPath { Set-UserPath (@((Get-UserPath) -split ';' | Where-Object { $_ -ne $programs }) -join ';') }

    function Set-StartMenu {
        New-Item -ItemType Directory -Force (Split-Path $entry) | Out-Null
        $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($entry)
        $shortcut.TargetPath = "$programs\vlad-window.exe"
        $shortcut.WorkingDirectory = $env:USERPROFILE
        $shortcut.Description = 'Keep coding agents alive and visible'
        $shortcut.Save()
    }

    function Remove-Vlad {
        if (-not (Test-Path -LiteralPath $receipt) -and -not (Test-Path -LiteralPath $files)) { throw 'nothing here was put there by this installer.' }
        $mine = @($names | ForEach-Object { "$programs\$_" } | Where-Object { Test-Ours $_ })
        $used = @(@($mine) + @(Get-Neighbours | ForEach-Object { $_.FullName }) | Where-Object { $_ -and (Test-Used $_) })
        if ($used.Count -gt 0) { throw 'Vlad is still running. Close its window, run "vlad core stop" and take it away again. Nothing was changed.' }
        foreach ($name in $names) {
            $place = "$programs\$name"
            if ($mine -contains $place) { Remove-Item -Force -LiteralPath $place }
            elseif (Test-Path -LiteralPath $place) { Write-Warning "$place is no longer the one this installer put there, so it stays." }
        }
        Clear-Neighbours
        foreach ($line in Get-Lines $files) {
            if ($line -ceq $onPath) { Remove-FromUserPath }
            elseif (@($entry) + @($papers | ForEach-Object { "$programs\$_" }) -contains $line) { Remove-Item -Force -LiteralPath $line -ErrorAction SilentlyContinue }
        }
        if ((Test-Path -LiteralPath $programs) -and -not (Get-ChildItem -Force -LiteralPath $programs)) { Remove-Item -LiteralPath $programs }
        Remove-Item -Recurse -Force -LiteralPath "$state\updates" -ErrorAction SilentlyContinue
        Remove-Item -Force -LiteralPath $receipt, $files -ErrorAction SilentlyContinue
        "Vlad is taken away. Your settings and sessions stay in $env:APPDATA\vlad and $state."
    }

    function Add-Vlad([string] $downloads) {
        if (-not [Environment]::Is64BitOperatingSystem -or $env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { throw 'this processor is not supported on Windows yet. Vlad needs x86-64.' }
        if ([Environment]::OSVersion.Version.Build -lt 17763) { throw 'this Windows is too old. Vlad needs Windows 10, version 1809, or newer.' }
        if (-not $isReplacing) {
            foreach ($name in $names) {
                $place = "$programs\$name"
                if ((Test-Path -LiteralPath $place) -and -not (Test-Ours $place)) { throw "$place was not put there by this installer, so it stays. To replace it, run the installer with -Replace." }
            }
        }
        $archive = 'vlad-windows-x86_64.zip'
        Get-Download "$releases/latest/download/SHA256SUMS" "$downloads\SHA256SUMS"
        $wanted = @(Get-Lines "$downloads\SHA256SUMS" | Where-Object { $_ -cmatch "^[0-9a-f]{64} [ *]$([regex]::Escape($archive))$" })
        if ($wanted.Count -ne 1) { throw 'the newest version has nothing for Windows. Nothing was changed.' }
        Get-Download "$releases/latest/download/$archive" "$downloads\$archive"
        if ((Get-Sum "$downloads\$archive") -cne $wanted[0].Substring(0, 64)) { throw 'what arrived is damaged. Nothing was changed. Try again.' }
        Expand-Archive -LiteralPath "$downloads\$archive" -DestinationPath "$downloads\unpacked"
        $arrived = "$downloads\unpacked\bin"
        $version = Get-Version "$arrived\vlad.exe"
        $null = Get-Version "$arrived\vlad-window.exe"

        New-Item -ItemType Directory -Force $programs, $state | Out-Null
        Clear-Neighbours
        foreach ($name in $names) { Set-Program "$arrived\$name" $name }
        foreach ($paper in $papers) { Copy-Item -Force -LiteralPath "$downloads\unpacked\$paper" "$programs\$paper" }
        Set-StartMenu
        $put = @($entry) + @($papers | ForEach-Object { "$programs\$_" })
        if (Add-ToUserPath) { $put += $onPath }
        Set-Lines $receipt (@('installed by vlad 1', "version $version") + @($names | ForEach-Object { Get-Told "$programs\$_" }))
        Set-Lines $files $put
        Clear-Neighbours
        if (@($env:Path -split ';') -notcontains $programs) { $env:Path = "$env:Path;$programs" }
        "Vlad $version is installed. Open it from the Start menu, or with: vlad"
    }

    if ($isLeaving) { return Remove-Vlad }
    $downloads = Join-Path ([IO.Path]::GetTempPath()) "vlad-$([Guid]::NewGuid())"
    New-Item -ItemType Directory $downloads | Out-Null
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Add-Vlad $downloads
    } finally { Remove-Item -Recurse -Force -LiteralPath $downloads -ErrorAction SilentlyContinue }
}

Install-Vlad $Uninstall.IsPresent $Replace.IsPresent
