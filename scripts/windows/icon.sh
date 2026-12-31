#!/bin/sh
set -eu

drawn=$(mktemp -d)
trap 'rm -rf "$drawn"' EXIT
for side in 16 20 24 32 40 48 64 256; do rsvg-convert -w "$side" -h "$side" packaging/vlad.svg -o "$drawn/$side.png"; done
python3 -I - "$drawn" packages/windows_window/vlad.ico packages/cli/vlad.ico <<'PACK'
import pathlib, struct, sys
drawn = pathlib.Path(sys.argv[1])
sides = sorted(int(picture.stem) for picture in drawn.glob("*.png"))
pictures = [(side, (drawn / f"{side}.png").read_bytes()) for side in sides]
head, body, at = struct.pack("<HHH", 0, 1, len(pictures)), b"", 6 + 16 * len(pictures)
for side, picture in pictures:
    head += struct.pack("<BBBBHHII", side % 256, side % 256, 0, 0, 1, 32, len(picture), at + len(body))
    body += picture
for place in sys.argv[2:]:
    pathlib.Path(place).write_bytes(head + body)
PACK
