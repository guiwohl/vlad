$root = "$env:LOCALAPPDATA\blood\cache\v1\pkgs"
Get-ChildItem -Recurse $root -Include *_win.c, wayland_stubs.c | Where-Object { $_.Name -notlike 'smoke*' } | ForEach-Object {
    $source = $_
    $package = $source.Directory.Parent.FullName
    $at = ''
    $found = @{}
    clang -E --target=x86_64-pc-windows-msvc -std=c23 -DWIN32_LEAN_AND_MEAN -DNOMINMAX -DUNICODE -D_UNICODE -DCOBJMACROS "-I$package" "-I$package\win" "-I$package\mac" $source.FullName 2>$null | ForEach-Object {
        if ($_ -match '^# \d+ "([^"]+)"') { $at = $Matches[1] }
        elseif ($_ -match '\b(__asm__|__asm|_asm|asm)\b' -and -not $found[$at]) { $found[$at] = $_.Trim() }
    }
    "== $($source.Directory.Name)/$($source.Name)"
    $found.GetEnumerator() | ForEach-Object { "$($_.Key): $($_.Value)" }
}
