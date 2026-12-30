#!/bin/sh
set -eu

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
home=$work/home
shelf=$work/shelf/latest/download
bundle=$work/pack/Vlad.app
mkdir -p "$home" "$shelf" "$bundle/Contents/MacOS"

cat >"$bundle/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>vlad-window</string>
<key>CFBundleIdentifier</key><string>dev.vlad.standin</string>
</dict></plist>
PLIST
for name in vlad vlad-window; do
    printf 'int puts(const char *); int main(void) { puts("%s 0.0.1"); return 0; }\n' "$name" >"$work/$name.c"
    clang -o "$bundle/Contents/MacOS/$name" "$work/$name.c"
done
codesign --force --deep --sign - "$bundle"
tar -C "$work/pack" -czf "$shelf/vlad-macos-arm64.tar.gz" Vlad.app
(cd "$shelf" && shasum -a 256 vlad-macos-arm64.tar.gz >SHA256SUMS)

export HOME="$home" VLAD_RELEASES="file://$work/shelf"
sh scripts/install.sh
sh scripts/install.sh
[ "$("$home/.local/bin/vlad" --version)" = "vlad 0.0.1" ]
codesign --verify --deep --strict "$home/Applications/Vlad.app"
if xattr -lr "$home" | grep com.apple.quarantine; then
    echo "try-on-mac: the installer left a mark that makes macOS refuse Vlad." >&2
    exit 1
fi
sh scripts/install.sh --uninstall
[ ! -e "$home/Applications/Vlad.app" ]
[ ! -L "$home/.local/bin/vlad" ]
