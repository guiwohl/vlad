#!/bin/sh
set -eu

program=$1
archive=$2

if readelf -lW "$program" | grep -q INTERP || readelf -dW "$program" | grep -q NEEDED; then
    echo "pack-server: $program needs a library of the system, so it would not start on every server." >&2
    exit 1
fi

packed=$(mktemp -d)
trap 'rm -rf "$packed"' EXIT
install -Dm755 "$program" "$packed/bin/vlad"
install -Dm644 LICENSE "$packed/share/doc/vlad/LICENSE"
install -Dm644 NOTICE "$packed/share/doc/vlad/NOTICE"
install -Dm644 packaging/musl-licence.txt "$packed/share/doc/vlad/musl-licence.txt"
tar -C "$packed" --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 -cf - bin share | gzip -9n >"$archive"
