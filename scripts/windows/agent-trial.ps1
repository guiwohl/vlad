param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/trial.ps1" -Program $Program

$Bash = 'C:\Program Files\Git\bin\bash.exe'
$StandIns = (New-Item -ItemType Directory "$TrialHome\stand ins").FullName
$Conversation = '{"session_id":"0199a1b2-0000-7000-8000-000000000001"}'

function Invoke-Cmd([string] $line) {
    $how = [Diagnostics.ProcessStartInfo]::new('cmd.exe', "/d /s /c `"$line`"")
    $how.RedirectStandardInput = $how.RedirectStandardOutput = $how.RedirectStandardError = $true
    $asked = [Diagnostics.Process]::Start($how)
    $asked.StandardInput.Write($Conversation)
    $asked.StandardInput.Close()
    $asked.StandardOutput.ReadToEnd() + $asked.StandardError.ReadToEnd()
    $asked.WaitForExit()
    $global:LASTEXITCODE = $asked.ExitCode
}

$Shells = [ordered]@{
    'Git Bash' = { param($line) $Conversation | & $Bash -c $line }
    'Windows PowerShell' = { param($line) $Conversation | powershell -NoProfile -Command $line }
    'PowerShell 7' = { param($line) $Conversation | pwsh -NoProfile -Command $line }
    'cmd' = { param($line) Invoke-Cmd $line }
}

function New-StandIn([string] $name) {
    New-Item -ItemType Directory -Force "$StandIns\kept" | Out-Null
    clang -O2 "$PSScriptRoot/stand-in.c" -o "$StandIns\kept\$name.exe"
    if ($LASTEXITCODE -ne 0) { throw "the stand-in of $name was not built" }
    Set-Content "$StandIns\$name.cmd" '@echo off', ('"%~dp0kept\' + $name + '.exe" "' + "$TrialHome\$name.txt" + '" %*')
}

function Get-Line([string] $settings, [string] $event) { (Get-Content -Raw $settings | ConvertFrom-Json).hooks.$event[0].hooks[0].command }

function Assert-Status([string] $wanted, [string] $moment) {
    foreach ($attempt in 1..50) {
        $listed = & $Program tab list | Out-String
        if ($listed -match $wanted) { return }
        Start-Sleep -Milliseconds 100
    }
    throw "$moment, the tab is not $wanted but: $listed"
}

function Test-Lines([string] $agent, [string] $settings) {
    foreach ($shell in $Shells.Keys) {
        foreach ($told in @('UserPromptSubmit', 'working'), @('PermissionRequest', 'waiting'), @('Stop', 'finished')) {
            $line = Get-Line $settings $told[0]
            $said = & $Shells[$shell] $line 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0 -or $said.Trim()) { throw "$shell does not read $line -> $LASTEXITCODE $said" }
            Assert-Status $told[1] "after $line in $shell"
        }
        "$agent speaks to Vlad through $shell"
    }
}

try {
    foreach ($name in 'claude', 'codex') { New-StandIn $name }
    New-Item -ItemType Directory "$TrialHome\.claude", "$TrialHome\.codex" | Out-Null
    $env:Path = "$StandIns;$env:Path"
    $original = '{"model":"x","statusLine":{"type":"command","command":"echo \"the line of ana\""}}'
    $settings = "$TrialHome\.claude\settings.json"

    Invoke-Vlad core, start
    Invoke-Vlad space, add, web, $TrialHome
    $odd = (New-Item -ItemType Directory "$TrialHome\Ana's own").FullName
    Copy-Item $Program "$odd\vlad.exe"
    $tab = 1
    foreach ($agent in 'claude', 'codex') {
        Invoke-Vlad tab, open, web, --agent, $agent
        $told = Wait-Text "$TrialHome\$agent.txt"
        "the stand-in of $agent was started by its name: $told"
        $env:VLAD_TERMINAL = $told.Split(' ')[0]
        $document = if ($agent -eq 'claude') { $settings } else { "$TrialHome\.codex\hooks.json" }
        foreach ($copy in $Program, "$odd\vlad.exe") {
            [IO.File]::WriteAllText($settings, $original)
            $said = & $copy agent hooks install $agent 2>&1 | Out-String
            if ($LASTEXITCODE -ne 0) { throw "the hooks were not installed: $said" }
            $said
            Test-Lines $agent $document
            if ($agent -eq 'claude') {
                $line = (Get-Content -Raw $settings | ConvertFrom-Json).statusLine.command
                foreach ($shell in 'Git Bash', 'Windows PowerShell', 'PowerShell 7') {
                    $shown = (& $Shells[$shell] $line 2>&1 | Out-String).Trim()
                    if ($shown -ne 'the line of ana') { throw "the status line $line in $shell shows: $shown" }
                    "the status line of the person still shows through $shell"
                }
            }
            & $copy agent hooks remove $agent | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'the hooks were not removed' }
            if ($agent -eq 'claude') {
                $left = Get-Content -Raw $settings | ConvertFrom-Json | ConvertTo-Json -Compress
                if ($left -ne ($original | ConvertFrom-Json | ConvertTo-Json -Compress)) { throw "the settings did not come back: $left" }
            }
            Remove-Item "$document*"
        }
        $env:VLAD_TERMINAL = ''
    }
    Invoke-Vlad tab, list
    Invoke-Vlad core, stop
    Assert-NoConsole
    'AGENTS PROVEN'
} catch {
    Show-Evidence
    throw
} finally {
    Stop-Trial
}
