#!/bin/sh
set -eu

programs=$1
bundle=$2
packaging=$(cd "$(dirname "$0")/.." && pwd)
version=$("$programs/vlad" --version | tr -dc '0-9.')
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

rm -rf "$bundle"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources" "$work/vlad.iconset"
install -m755 "$programs/vlad" "$programs/vlad-window" "$bundle/Contents/MacOS/"
install -m644 "$packaging/../LICENSE" "$packaging/../NOTICE" "$bundle/Contents/Resources/"
sed "s/VERSION/$version/" "$packaging/mac/Info.plist" > "$bundle/Contents/Info.plist"

clang -fobjc-arc -framework AppKit "$packaging/mac/icon.m" -o "$work/icon"
"$work/icon" "$packaging/vlad.svg" "$work/vlad.iconset"
iconutil -c icns "$work/vlad.iconset" -o "$bundle/Contents/Resources/vlad.icns"

codesign --force --sign - "$bundle/Contents/MacOS/vlad"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
