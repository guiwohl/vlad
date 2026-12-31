param([Parameter(Mandatory)][string] $Folder, [Parameter(Mandatory)][string] $Door, [Parameter(Mandatory)][string] $Version,
    [string] $Alias = 'faraway', [int] $Port = 22822)

if (-not $env:GITHUB_ACTIONS) { throw 'this changes the configuration of ssh for the whole machine, so it runs only on a throwaway runner' }

$Ssh = "$env:SystemRoot\System32\OpenSSH"
$Git = 'C:\Program Files\Git'
if (-not (Test-Path "$Ssh\sshd.exe")) { throw "there is no sshd in $Ssh" }
$tools = New-Item -ItemType Directory "$Folder\tools"
$plain = { param([string] $path) $path.Replace('\', '/') }

clang -O2 "$PSScriptRoot/far-bridge.c" -lws2_32 -o "$tools\far-bridge.exe"
if ($LASTEXITCODE -ne 0) { throw 'the stand-in for the bridge was not built' }
foreach ($key in 'host', 'person', 'other') { & "$Ssh\ssh-keygen.exe" -q -t ed25519 -N '' -C trial -f "$Folder\$key" }
Copy-Item "$Folder\person.pub" "$Folder\authorized"
icacls "$Folder\host" /inheritance:r /grant '*S-1-5-18:F' '*S-1-5-32-544:F' /remove $env:USERNAME | Out-Host
icacls "$Folder\host" /setowner '*S-1-5-32-544' | Out-Host

$scripts = @{
    vlad = "#!/bin/sh`ncase `$1 in bridge) exec '$(& $plain $tools)/far-bridge.exe' '$(& $plain $Door)' ;; *) echo 'vlad $Version' ;; esac`n"
    uname = "#!/bin/sh`ncase `$1 in -m) echo x86_64 ;; *) echo Linux ;; esac`n"
    'enter.sh' = "PATH=`$(cygpath -u '$(& $plain $tools)'):/usr/bin`nHOME=/home/ana`nexport PATH HOME`nexec sh -c `"`$SSH_ORIGINAL_COMMAND`"`n"
}
foreach ($name in $scripts.Keys) { [IO.File]::WriteAllText("$tools\$name", $scripts[$name]) }

[IO.File]::WriteAllText("$Folder\sshd_config", @"
Port $Port
ListenAddress 127.0.0.1
HostKey $(& $plain "$Folder\host")
AuthorizedKeysFile $(& $plain "$Folder\authorized")
PidFile none
StrictModes no
PasswordAuthentication no
LogLevel VERBOSE
ForceCommand "$(& $plain "$Git\bin\sh.exe")" "$(& $plain "$tools\enter.sh")"
"@)
New-Item -ItemType Directory -Force "$env:ProgramData\ssh" | Out-Null
[IO.File]::AppendAllText("$env:ProgramData\ssh\ssh_config", @"
Host $Alias
    HostName 127.0.0.1
    Port $Port
    User $env:USERNAME
    IdentityFile $(& $plain "$Folder\person")
    IdentitiesOnly yes
    UserKnownHostsFile $(& $plain "$Folder\known")

"@)

$service = "trial-$Alias"
$null = New-Service $service -StartupType Manual -BinaryPathName "`"$Ssh\sshd.exe`" -D -E `"$Folder\sshd.log`" -f `"$Folder\sshd_config`""
Start-Service $service
Start-Sleep -Seconds 2
if ((Get-Service $service).Status -ne 'Running') { throw "sshd ended: $(Get-Content -Raw "$Folder\sshd.log")" }
@{ Service = $service; Fingerprint = (& "$Ssh\ssh-keygen.exe" -lf "$Folder\host.pub").Split(' ')[1]; Another = (& "$Ssh\ssh-keygen.exe" -lf "$Folder\other.pub").Split(' ')[1] }
