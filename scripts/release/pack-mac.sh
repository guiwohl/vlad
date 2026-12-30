#!/bin/sh
set -eu

bundle=$1
archive=$2

codesign --verify --deep --strict "$bundle"
for program in vlad vlad-window; do
    foreign=$(otool -L "$bundle/Contents/MacOS/$program" | sed -n 's/^[[:space:]]*\(.*\) (compat.*/\1/p' | grep -Ev '^(/usr/lib/|/System/Library/)' || true)
    if [ -n "$foreign" ]; then
        echo "pack-mac: $program needs what no Mac is sure to have: $foreign" >&2
        exit 1
    fi
done
COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs --format ustar --uid 0 --gid 0 -C "$(dirname "$bundle")" -czf "$archive" "$(basename "$bundle")"
