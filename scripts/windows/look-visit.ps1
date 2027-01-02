param([Parameter(Mandatory)][string] $Installer, [Parameter(Mandatory)][string] $Told, [string] $Signs = 'every')

if ($Signs -eq 'ascii') { [Console]::OutputEncoding = [Text.Encoding]::ASCII }
$trouble = ''
try { Invoke-RestMethod $Installer | Invoke-Expression }
catch { $trouble = "$_" }
finally {
    $window = $Host.UI.RawUI
    $top = $window.WindowPosition.Y
    $cells = $window.GetBufferContents([Management.Automation.Host.Rectangle]::new(0, $top, $window.WindowSize.Width - 1, $top + $window.WindowSize.Height - 1))
    $rows = [Collections.Generic.List[string]]::new()
    $rows.Add("cursor $([Console]::CursorVisible)")
    $rows.Add("trouble $($trouble -replace '\s+', ' ')")
    for ($row = 0; $row -lt $cells.GetLength(0); $row++) {
        $text = [Text.StringBuilder]::new()
        for ($column = 0; $column -lt $cells.GetLength(1); $column++) {
            $cell = $cells[$row, $column]
            $null = $text.Append($cell.Character)
        }
        $rows.Add($text.ToString().TrimEnd())
    }
    [IO.File]::WriteAllLines($Told, $rows)
}
