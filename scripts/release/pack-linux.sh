#!/bin/sh
set -eu

built=$1
archive=$2
allowed='^(libc|libm|libgcc_s|libwayland-client|libxkbcommon|libxcb|libxcb-randr|libharfbuzz|libfontconfig|libfreetype|ld-linux-x86-64)\.so\.[0-9]+$'

for program in vlad vlad-window; do
    foreign=$(readelf -d "$built/$program" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | grep -Ev "$allowed" || true)
    if [ -n "$foreign" ]; then
        echo "pack-linux: $program needs what no desktop is sure to have: $foreign" >&2
        exit 1
    fi
done

packed=$(mktemp -d)
trap 'rm -rf "$packed"' EXIT
install -Dm755 "$built/vlad" "$packed/bin/vlad"
install -Dm755 "$built/vlad-window" "$packed/bin/vlad-window"
install -Dm644 packaging/vlad.desktop "$packed/share/applications/vlad.desktop"
install -Dm644 packaging/vlad.svg "$packed/share/icons/hicolor/scalable/apps/vlad.svg"
install -Dm644 LICENSE "$packed/share/doc/vlad/LICENSE"
install -Dm644 NOTICE "$packed/share/doc/vlad/NOTICE"
tar -C "$packed" --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - bin share | gzip -9n >"$archive"
