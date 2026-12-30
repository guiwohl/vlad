#!/bin/sh
set -eu

bundle=$1
place=$2

if [ ! -e "$place" ] && [ -e "$place.old" ]; then mv "$place.old" "$place"; fi
rm -rf "$place.new" "$place.old"
cp -R "$bundle" "$place.new"
if [ -e "$place" ]; then mv "$place" "$place.old"; fi
if ! mv "$place.new" "$place"; then
    if [ -e "$place.old" ]; then mv "$place.old" "$place"; fi
    exit 1
fi
rm -rf "$place.old"
