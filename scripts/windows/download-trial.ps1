param([Parameter(Mandatory)][string] $Installer, [Parameter(Mandatory)][string] $Heavy, [Parameter(Mandatory)][string] $Folder)

Set-StrictMode -Version 2
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$tree = [Management.Automation.Language.Parser]::ParseFile($Installer, [ref] $null, [ref] $null)
$used = 'New-Caller', 'Wait-Task', 'Get-Answer', 'Get-Download'
foreach ($one in $tree.FindAll({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $used -contains $node.Name }, $true)) { . ([scriptblock]::Create($one.Extent.Text)) }

$former = $own = [double]::MaxValue
foreach ($round in 1..3) {
    $former = [Math]::Min($former, (Measure-Command { Invoke-WebRequest -UseBasicParsing -UserAgent vlad -Uri $Heavy -OutFile "$Folder\former" }).TotalSeconds)
    $own = [Math]::Min($own, (Measure-Command { Get-Download $Heavy "$Folder\own" }).TotalSeconds)
}
$size = (Get-Item "$Folder\own").Length
"PowerShell $($PSVersionTable.PSVersion) fetches $($size / 1MB) MB in $([Math]::Round($own, 2)) s, and Invoke-WebRequest in $([Math]::Round($former, 2)) s"
if ($size -ne (Get-Item "$Folder\former").Length) { throw 'not everything arrived' }
if ($own -gt 1.5 * $former + 0.5) { throw 'the download is slower than the one of Invoke-WebRequest' }

$version = Get-Download 'https://github.com/guiwohl/vlad/releases/latest/download/SHA256SUMS' "$Folder\sums"
if ($version -notmatch '^\d+\.\d+\.\d+$' -or [IO.File]::ReadAllText("$Folder\sums") -notmatch '(?m)^[0-9a-f]{64} ') { throw "GitHub did not give the sums of a version but of '$version'" }
"GitHub gives the sums of version $version"
