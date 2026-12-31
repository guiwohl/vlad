param([Parameter(Mandatory)][string] $Program)

. "$PSScriptRoot/trial.ps1" -Program $Program
clang -O1 -D_CRT_SECURE_NO_WARNINGS "$PSScriptRoot/key-probe.c" -o "$TrialHome\probe.exe"
Invoke-Vlad core, start
Invoke-Vlad space, add, web, $TrialHome
Invoke-Vlad tab, open, web
Start-Sleep -Seconds 3
$n = 0
foreach ($how in '2C8', '2C8 slow', '88', 'C8 slow') {
    $n++
    Invoke-Vlad tab, send, '2', "& '$TrialHome\probe.exe' '$TrialHome\probe-$n.txt' $how"
    Start-Sleep -Seconds 2
    Invoke-Vlad tab, send, '2', 'aabbbcd dd', --no-enter
    Start-Sleep -Seconds 9
    "mode $how"
    Get-Content "$TrialHome\probe-$n.txt"
}
Stop-Trial
