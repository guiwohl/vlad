function Get-FarProcess([string] $service) { [int](Get-CimInstance Win32_Service -Filter "Name = '$service'").ProcessId }

function Stop-Far([string] $service) {
    taskkill /T /F /PID (Get-FarProcess $service) | Out-Host
    $global:LASTEXITCODE = 0
    (Get-Service $service).WaitForStatus('Stopped', '00:00:20')
}

function Remove-Far([string] $service) {
    if ((Get-Service $service).Status -ne 'Stopped') { Stop-Far $service }
    Remove-Service $service
}
