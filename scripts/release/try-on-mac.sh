#!/bin/sh
set -eu

shelf=$1
version=$2

HOME=$(mktemp -d /private/tmp/vlad.XXXXXX)
export HOME VLAD_RELEASES="file://$shelf"
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_DATA_HOME XDG_RUNTIME_DIR VLAD_INSTANCE
app=$HOME/Applications/Vlad.app
vlad=$HOME/.local/bin/vlad
leave() {
    cat "$HOME/.local/state/vlad/core.log" 2>/dev/null || true
    "$vlad" core stop --stop-working-agents 2>/dev/null || true
    rm -rf "$HOME"
}
trap leave EXIT
mkdir -p "$HOME/Library/Application Support"

refuses() {
    if sh scripts/install.sh; then
        echo "try-on-mac: the installer replaced a Vlad.app it did not put there." >&2
        exit 1
    fi
}

sh scripts/install.sh
sh scripts/install.sh
[ "$("$vlad" --version)" = "$version" ]
said=$("$HOME/.local/bin/vlad-window" --version)
[ "${said##* }" = "$version" ]
[ "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")" = "$version" ]
codesign --verify --deep --strict "$app"
grep -q "^program .* $app/Contents/MacOS/vlad$" "$HOME/.local/state/vlad/installed"
if xattr -lr "$HOME" | grep com.apple.quarantine; then
    echo "try-on-mac: the installer left a mark that makes macOS refuse Vlad." >&2
    exit 1
fi

"$HOME/.local/bin/vlad-window" --rehearse
"$vlad" space add web /private/tmp
"$vlad" tab open web
"$vlad" tab list
said=$("$vlad" update 2>&1) || true
printf '%s\n' "$said"
printf '%s\n' "$said" | grep -q "the core and the terminals run the program on disk"
"$vlad" core stop --stop-working-agents

echo changed >>"$app/Contents/MacOS/vlad"
refuses
sh scripts/install.sh --uninstall
[ -e "$app" ]
refuses
sh scripts/install.sh --replace
codesign --verify --deep --strict "$app"
sh scripts/install.sh --uninstall
[ ! -e "$app" ]
[ ! -L "$vlad" ]
[ ! -L "$HOME/.local/bin/vlad-window" ]
[ ! -e "$HOME/.local/state/vlad/installed" ]
