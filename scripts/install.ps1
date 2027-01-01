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
    $underWay = "$state\installing"
    $change = "$state\updates\change"
    $entry = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Vlad.lnk"
    $names = 'vlad-window.exe', 'vlad.exe'
    $papers = 'LICENSE', 'NOTICE'
    $onPath = "path $programs"
    $surroundings = @($entry) + @($papers | ForEach-Object { "$programs\$_" })

    function Get-Sum([string] $path) { (Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash.ToLowerInvariant() }

    function Get-Lines([string] $path) { if (Test-Path -LiteralPath $path) { [IO.File]::ReadAllLines($path) } else { @() } }

    function Set-Lines([string] $path, [string[]] $lines) {
        [IO.File]::WriteAllText("$path.new", ($lines -join "`n") + "`n")
        Move-Item -Force -LiteralPath "$path.new" $path
    }

    function Get-ToldAs([string] $sum, [string] $path) { "program $sum $($path.Replace('\', '/'))" }

    function Get-Told([string] $path) { Get-ToldAs (Get-Sum $path) $path }

    function Get-PutHere {
        Get-Lines $receipt
        Get-Lines $underWay
        foreach ($line in Get-Lines $change) {
            if ($line -cmatch '^program ([0-9a-f]{64}) ([0-9a-f]{64}) (.+)$') { Get-ToldAs $Matches[1] $Matches[3]; Get-ToldAs $Matches[2] $Matches[3] }
        }
    }

    function Test-Ours([string] $path) { (Test-Path -LiteralPath $path -PathType Leaf) -and @(Get-PutHere) -ccontains (Get-Told $path) }

    function Test-Used([string] $path) {
        try { [IO.File]::Open($path, 'Open', 'ReadWrite', 'None').Dispose(); $false }
        catch [IO.IOException], [UnauthorizedAccessException] { $true }
    }

    function Get-Neighbours { if (Test-Path -LiteralPath $programs) { Get-ChildItem -Force -File -LiteralPath $programs | Where-Object { $_.Name -match '^\.vlad(-window)?\.(new|former|still-used-\d+)\.exe$' } } }

    function Clear-Neighbours { Get-Neighbours | Remove-Item -Force -ErrorAction SilentlyContinue }

    function New-Caller {
        Add-Type -AssemblyName System.Net.Http
        $handler = [Net.Http.HttpClientHandler]::new()
        $handler.AllowAutoRedirect = $false
        $handler.SslProtocols = [Security.Authentication.SslProtocols]::Tls12
        $caller = [Net.Http.HttpClient]::new($handler)
        $caller.DefaultRequestHeaders.UserAgent.ParseAdd('vlad')
        $caller
    }

    function Wait-Task([Threading.Tasks.Task] $task, [scriptblock] $meanwhile = {}) {
        while ([Threading.Tasks.Task]::WaitAny([Threading.Tasks.Task[]] @($task), 100) -lt 0) { & $meanwhile }
        $task.GetAwaiter().GetResult()
    }

    function Get-Answer($caller, [Uri] $address) {
        $version = ''
        foreach ($hop in 1..10) {
            $answer = Wait-Task ($caller.GetAsync($address, [Net.Http.HttpCompletionOption]::ResponseHeadersRead))
            $further = $answer.Headers.Location
            if ([int] $answer.StatusCode -notin 301, 302, 303, 307, 308 -or -not $further) { return @{ Response = $answer; Version = $version } }
            $answer.Dispose()
            $next = [Uri]::new($address, $further)
            if ($address.Scheme -eq 'https' -and $next.Scheme -ne 'https') { throw 'It leads to an address without encryption.' }
            if ($next.AbsolutePath -match '/download/v([0-9][0-9.]*)/') { $version = $Matches[1] }
            $address = $next
        }
        throw 'It leads from one address to the next without end.'
    }

    function Get-Download([string] $address, [string] $path, [scriptblock] $watch = {}) {
        $caller = $answer = $file = $copying = $null
        $givingUp = [Threading.CancellationTokenSource]::new()
        try {
            $caller = New-Caller
            $found = Get-Answer $caller $address
            $answer = $found.Response
            $null = $answer.EnsureSuccessStatusCode()
            $size = $answer.Content.Headers.ContentLength
            $arriving = Wait-Task ($answer.Content.ReadAsStreamAsync())
            $file = [IO.File]::Create($path)
            $copying = $arriving.CopyToAsync($file, 1MB, $givingUp.Token)
            $null = Wait-Task $copying { & $watch $file.Position $size }
            if ($null -ne $size -and $file.Position -ne $size) { throw 'The connection ended too early.' }
            & $watch $file.Position $size
            $found.Version
        } catch { throw "$address could not be fetched. Nothing was changed. $($_.Exception.GetBaseException().Message)" }
        finally {
            $givingUp.Cancel()
            if ($copying) { $null = [Threading.Tasks.Task]::WaitAny([Threading.Tasks.Task[]] @($copying), 5000) }
            foreach ($held in $file, $answer, $caller, $givingUp) { if ($held) { $held.Dispose() } }
        }
    }

    function Test-Shown([string] $signs) {
        $encoding = [Console]::OutputEncoding
        $encoding.GetString($encoding.GetBytes($signs)) -ceq $signs
    }

    function Get-Look {
        $look = @{ IsQuiet = $true; IsDrawn = $false; Columns = 80; Red = ''; Soft = ''; Strong = ''; Plain = ''; Full = '#'; Empty = '-' }
        if ($Host.Name -cne 'ConsoleHost' -or [Console]::IsOutputRedirected) { return $look }
        $look.IsQuiet = $false
        $look.Columns = [Console]::WindowWidth
        $square = [string] [char] 0x25A0
        $dot = [string] [char] 0x00B7
        if (Test-Shown "$square$dot$([char] 0x2588)$([char] 0x2584)$([char] 0x2580)") {
            $look.IsDrawn = $true
            $look.Full = $square
            $look.Empty = $dot
        }
        if ($env:NO_COLOR -or -not $Host.UI.SupportsVirtualTerminal) { return $look }
        $escape = [char] 27
        $look.Red = "$escape[38;2;229;56;59m"
        $look.Soft = "$escape[2m"
        $look.Strong = "$escape[1m"
        $look.Plain = "$escape[0m"
        $look
    }

    function Write-Row([string] $text = '') { [Console]::Out.Write("$text`r`n") }

    function Write-Greeting([string] $version) {
        Write-Row
        if ($look.IsDrawn -and $look.Columns -ge 32) {
            $beside = @{ 2 = "    $($look.Strong)Vlad$($look.Plain)"; 3 = "    $($look.Soft)Installer$($look.Plain)" }
            $face = '     u######u', '   u##########u', '  ##############', '  ##nn#nnnn#nn##', '  ##  n    n  ##', '   n#u      u#n', '     n######n'
            foreach ($at in 0..($face.Count - 1)) {
                $drawn = $face[$at].Replace('#', [char] 0x2588).Replace('u', [char] 0x2584).Replace('n', [char] 0x2580)
                Write-Row "$($look.Red)$drawn$($look.Plain)$($beside[$at])"
            }
            Write-Row
        }
        Write-Row "  Installing $($look.Strong)Vlad$(if ($version) { " $version" })$($look.Plain)"
        Write-Row
    }

    function Get-Megabytes([long] $bytes) { ([Math]::Floor($bytes / 100000) / 10).ToString('0.0', [Globalization.CultureInfo]::InvariantCulture) }

    function Write-Bar([long] $arrived, $size) {
        if (-not $size) { return }
        $length = [int] [Math]::Min(32, [Math]::Max(0, $look.Columns - 32))
        $reached = [int] [Math]::Floor($length * $arrived / $size)
        $share = '{0,3}%' -f [Math]::Floor(100 * $arrived / $size)
        $weight = "  $(Get-Megabytes $arrived) / $(Get-Megabytes $size) MB"
        if (3 + $length + $share.Length + $weight.Length -ge $look.Columns) { $weight = '' }
        [Console]::Out.Write("`r  $($look.Red)$($look.Full * $reached)$($look.Plain)$($look.Soft)$($look.Empty * ($length - $reached))$($look.Plain) $share$($look.Soft)$weight$($look.Plain)")
    }

    function Get-DownloadInSight([string] $address, [string] $path) {
        if ($look.IsQuiet) {
            $null = Get-Download $address $path
            return
        }
        try {
            [Console]::CursorVisible = $false
            $null = Get-Download $address $path { param($arrived, $size) Write-Bar $arrived $size }
        } finally {
            [Console]::CursorVisible = $true
            Write-Row
            Write-Row
        }
    }

    function Write-Command([string] $command, [string] $purpose) {
        if (14 + $purpose.Length -ge $look.Columns) { $purpose = '' }
        Write-Row "  $($look.Red)$($command.PadRight(12))$($look.Plain)$($look.Soft)$purpose$($look.Plain)"
    }

    function Expand-Quietly([string] $archive, [string] $into) {
        $before = $global:ProgressPreference
        $global:ProgressPreference = 'SilentlyContinue'
        try { Expand-Archive -LiteralPath $archive -DestinationPath $into } finally { $global:ProgressPreference = $before }
    }

    function Write-Installed([string] $version) {
        if ($look.IsQuiet) { return "Vlad $version is installed. Open it from the Start menu, or with: vlad" }
        Write-Row "  $($look.Strong)Vlad $version is installed.$($look.Plain)"
        Write-Row
        Write-Command 'vlad' 'opens the window'
        Write-Command 'vlad tui' 'opens it in the terminal'
        Write-Row
    }

    function Get-Version([string] $program) {
        $said = "$program.said"
        $asked = Start-Process -PassThru -Wait -WindowStyle Hidden -FilePath $program -ArgumentList '--version' -RedirectStandardOutput $said
        if ($asked.ExitCode -ne 0) { throw "the new version does not start on this system, so nothing was changed. $(Split-Path -Leaf $program) ended with $($asked.ExitCode)." }
        ([IO.File]::ReadAllText($said).Trim() -split ' ')[-1]
    }

    function New-PrivateFolder([string] $path) {
        if (Test-Path -LiteralPath $path) { return }
        New-Item -ItemType Directory $path | Out-Null
        $person = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
        $rights = [Security.AccessControl.DirectorySecurity]::new()
        $rights.SetSecurityDescriptorSddlForm("D:P(A;OICI;FA;;;SY)(A;OICI;FA;;;BA)(A;OICI;FA;;;$person)", 'Access')
        Set-Acl -LiteralPath $path $rights
    }

    function Get-Hidden([string] $name, [string] $mark) { "$programs\.$($name.Replace('.exe', '')).$mark.exe" }

    function Get-FreePlace([string] $name) {
        $number = 1
        while (Test-Path -LiteralPath (Get-Hidden $name "still-used-$number")) { $number++ }
        Get-Hidden $name "still-used-$number"
    }

    function Move-IntoPlace([string] $from, [string] $place, [string] $aside) {
        if (-not (Test-Path -LiteralPath $place)) { return Move-Item -LiteralPath $from $place }
        try { [IO.File]::Replace($from, $place, $aside) }
        catch {
            if (-not (Test-Path -LiteralPath $place) -and (Test-Path -LiteralPath $aside)) { Move-Item -LiteralPath $aside $place }
            throw
        }
    }

    function Restore-Program([string] $name, [string] $former) {
        $place = "$programs\$name"
        $aside = Get-FreePlace $name
        if (Test-Path -LiteralPath $place) { Move-Item -LiteralPath $place $aside }
        if ($former) { Move-Item -LiteralPath $former $place }
        Remove-Item -Force -LiteralPath $aside -ErrorAction SilentlyContinue
    }

    function Set-Programs([string] $arrived, [scriptblock] $finish) {
        $moved = [ordered]@{}
        $isDone = $false
        try {
            foreach ($name in $names) { Copy-Item -LiteralPath "$arrived\$name" (Get-Hidden $name 'new') }
            foreach ($name in $names) {
                $aside = Get-FreePlace $name
                $hasFormer = Test-Path -LiteralPath "$programs\$name"
                Move-IntoPlace (Get-Hidden $name 'new') "$programs\$name" $aside
                $moved[$name] = if ($hasFormer) { $aside } else { '' }
            }
            & $finish
            $isDone = $true
        } finally {
            if (-not $isDone) {
                foreach ($name in $moved.Keys) {
                    try { Restore-Program $name $moved[$name] }
                    catch { Write-Warning "$name could not be put back: $($_.Exception.Message) $(if ($moved[$name]) { "The one before is kept as $($moved[$name])" }). Run the installer again." }
                }
                foreach ($name in $names) { Remove-Item -Force -LiteralPath (Get-Hidden $name 'new') -ErrorAction SilentlyContinue }
            }
        }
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

    function Test-OnUserPath { @((Get-UserPath) -split ';') -contains $programs }

    function Test-AddsToUserPath { -not (Test-OnUserPath) -or @(Get-Lines $files) -ccontains $onPath }

    function Add-ToUserPath {
        $path = Get-UserPath
        if (-not (Test-OnUserPath)) { Set-UserPath $(if ($path) { "$($path.TrimEnd(';'));$programs" } else { $programs }) }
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

    function Get-KeptIn([string] $folder, [string] $path) { "$folder\$(Split-Path -Leaf $path)" }

    function Save-Surroundings([string] $into) {
        New-Item -ItemType Directory $into | Out-Null
        foreach ($path in @($surroundings) + $files) { if (Test-Path -LiteralPath $path -PathType Leaf) { Copy-Item -LiteralPath $path (Get-KeptIn $into $path) } }
    }

    function Restore-Surrounding([string] $path, [string] $former) {
        $isThere = Test-Path -LiteralPath $path -PathType Leaf
        if (-not (Test-Path -LiteralPath $former)) { if ($isThere) { Remove-Item -Force -LiteralPath $path } }
        elseif (-not $isThere -or (Get-Sum $path) -cne (Get-Sum $former)) { Copy-Item -Force -LiteralPath $former $path }
    }

    function Restore-Surroundings([string] $from) {
        foreach ($path in @($surroundings) + $files) {
            try { Restore-Surrounding $path (Get-KeptIn $from $path) } catch { Write-Warning "$path could not be put back: $($_.Exception.Message)" }
        }
    }

    function Remove-EmptyFolder { if ((Test-Path -LiteralPath $programs) -and -not (Get-ChildItem -Force -LiteralPath $programs)) { Remove-Item -LiteralPath $programs } }

    function Remove-Surroundings {
        foreach ($line in Get-Lines $files) {
            if ($line -ceq $onPath) { Remove-FromUserPath }
            elseif ($surroundings -contains $line) { Remove-Item -Force -LiteralPath $line -ErrorAction SilentlyContinue }
        }
        Remove-EmptyFolder
    }

    function Remove-Vlad {
        if (@($receipt, $files, $underWay | Where-Object { Test-Path -LiteralPath $_ }).Count -eq 0) { throw 'nothing here was put there by this installer.' }
        $mine = @($names | ForEach-Object { "$programs\$_" } | Where-Object { Test-Ours $_ })
        $used = @(@($mine) + @(Get-Neighbours | ForEach-Object { $_.FullName }) | Where-Object { $_ -and (Test-Used $_) })
        if ($used.Count -gt 0) { throw 'Vlad is still running. Close its window, run "vlad core stop" and take it away again. Nothing was changed.' }
        foreach ($name in $names) {
            $place = "$programs\$name"
            if ($mine -contains $place) { Remove-Item -Force -LiteralPath $place }
            elseif (Test-Path -LiteralPath $place) { Write-Warning "$place is no longer the one this installer put there, so it stays." }
        }
        Clear-Neighbours
        Remove-Surroundings
        Remove-Item -Recurse -Force -LiteralPath "$state\updates" -ErrorAction SilentlyContinue
        Remove-Item -Force -LiteralPath $receipt, $files, $underWay -ErrorAction SilentlyContinue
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
        $announced = Get-Download "$releases/latest/download/SHA256SUMS" "$downloads\SHA256SUMS"
        $wanted = @(Get-Lines "$downloads\SHA256SUMS" | Where-Object { $_ -cmatch "^[0-9a-f]{64} [ *]$([regex]::Escape($archive))$" })
        if ($wanted.Count -ne 1) { throw 'the newest version has nothing for Windows. Nothing was changed.' }
        $look = Get-Look
        if (-not $look.IsQuiet) { Write-Greeting $announced }
        Get-DownloadInSight "$releases/latest/download/$archive" "$downloads\$archive"
        if ((Get-Sum "$downloads\$archive") -cne $wanted[0].Substring(0, 64)) { throw 'what arrived is damaged. Nothing was changed. Try again.' }
        Expand-Quietly "$downloads\$archive" "$downloads\unpacked"
        $arrived = "$downloads\unpacked\bin"
        $version = Get-Version "$arrived\vlad.exe"
        $null = Get-Version "$arrived\vlad-window.exe"

        New-PrivateFolder $state
        $hadFolder = Test-Path -LiteralPath $programs
        New-Item -ItemType Directory -Force $programs | Out-Null
        Save-Surroundings "$downloads\before"
        $wasOnPath = Test-OnUserPath
        $isAddedToPath = Test-AddsToUserPath
        $coming = @($names | ForEach-Object { Get-ToldAs (Get-Sum "$arrived\$_") "$programs\$_" })
        $present = @($names | Where-Object { Test-Ours "$programs\$_" } | ForEach-Object { Get-Told "$programs\$_" })
        Set-Lines $underWay ($coming + $present)
        Set-Lines $files (@($surroundings) + @($onPath | Where-Object { $isAddedToPath }))
        Remove-Item -Force -LiteralPath $change -ErrorAction SilentlyContinue
        $isDone = $false
        try {
            Set-Programs $arrived {
                foreach ($paper in $papers) { Copy-Item -Force -LiteralPath "$downloads\unpacked\$paper" "$programs\$paper" }
                Set-StartMenu
                if ($isAddedToPath) { Add-ToUserPath }
                Set-Lines $receipt (@('installed by vlad 1', "version $version") + $coming)
            }
            $isDone = $true
        } finally {
            if (-not $isDone) {
                Restore-Surroundings "$downloads\before"
                if (-not $wasOnPath -and (Test-OnUserPath)) { Remove-FromUserPath }
                if (-not $hadFolder) { Remove-EmptyFolder }
            }
        }
        Remove-Item -Force -LiteralPath $underWay
        Clear-Neighbours
        if (@($env:Path -split ';') -notcontains $programs) { $env:Path = "$env:Path;$programs" }
        Write-Installed $version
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
