#!/bin/sh
set -eu

scripts=$(cd "$(dirname "$0")/.." && pwd)
installer=$scripts/install.sh
room=$(mktemp -d)
server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; rm -rf "$room"' EXIT
trap 'exit 130' INT TERM

fail() {
    echo "try-installer-look: $*" >&2
    exit 1
}

make_shelf() {
    shelf=$room/shelf
    made=$room/made
    mkdir -p "$shelf" "$made/bin" "$made/share/applications" "$made/share/icons/hicolor/scalable/apps"
    for name in vlad vlad-window; do
        printf '#!/bin/sh\necho "%s 9.8.7"\n' "$name" >"$made/bin/$name"
        chmod 755 "$made/bin/$name"
    done
    echo 'Exec=vlad %f' >"$made/share/applications/vlad.desktop"
    echo '<svg/>' >"$made/share/icons/hicolor/scalable/apps/vlad.svg"
    head -c 3000000 /dev/urandom >"$made/weight"
    for target in linux-x86_64 linux-x86_64-server linux-arm64-server; do
        tar -czf "$shelf/vlad-$target.tar.gz" -C "$made" .
    done
    (cd "$shelf" && sha256sum vlad-*.tar.gz >SHA256SUMS)
}

serve() {
    python3 -I "$scripts/release/distant-shelf.py" "$shelf" 9.8.7 "$room/port" &
    server=$!
    for _ in 1 2 3 4 5 6 7 8 9 10; do [ -f "$room/port" ] && break; sleep 0.3; done
    address=http://127.0.0.1:$(cat "$room/port")
}

visit() {
    name=$1
    columns=$2
    shift 2
    mkdir -p "$room/$name"
    env -i PATH="$PATH" HOME="$room/$name" TERM=xterm-256color LANG=C.UTF-8 VLAD_RELEASES="$address/releases" "$@" \
        script -qec "stty rows 30 cols $columns; cat '$installer' | sh" "$room/$name.screen" >/dev/null </dev/null
}

holds() { grep -qF -- "$2" "$room/$1.screen" || fail "$1 does not show: $2"; }

lacks() { if grep -qF -- "$2" "$room/$1.screen"; then fail "$1 shows: $2"; fi; }

escape=$(printf '\033')
make_shelf
serve

visit wide 100 COLORTERM=truecolor
holds wide '██▀▀█▀▀▀▀█▀▀██'
holds wide 'Installing '
holds wide 'opens it in the terminal'
holds wide '100%'
holds wide ' MB'
holds wide 'Vlad 9.8.7 is installed'
holds wide "${escape}[38;2;229;56;59m"
holds wide "${escape}[?25h"
[ "$(tr '\r' '\n' <"$room/wide.screen" | grep -c ' MB')" -ge 4 ] || fail "the bar does not move"
[ -x "$room/wide/.local/bin/vlad" ] || fail "nothing was installed"

visit colourless 100 NO_COLOR=1
holds colourless '100%'
lacks colourless "${escape}[38"
lacks colourless "${escape}[31"

visit ascii 100 LANG=C
holds ascii '100%'
lacks ascii '█'
lacks ascii '■'

visit narrow 32
holds narrow '100%'
lacks narrow 'opens it in'
python3 -I - "$room/narrow.screen" <<'WIDTH' || fail "a line is wider than the screen"
import re, sys
shown = re.sub(r"\x1b\[[?0-9;]*[A-Za-z]", "", open(sys.argv[1], encoding="utf-8", newline="").read())
moving = [line for line in re.split(r"[\r\n]+", shown) if "%" in line]
sys.exit(not moving or max(map(len, moving)) >= 32)
WIDTH

if visit broken 100 VLAD_RELEASES="$address/broken"; then fail "a broken download was taken"; fi
holds broken 'could not be fetched. Nothing was changed.'
holds broken "${escape}[?25h"
[ ! -e "$room/broken/.local/bin/vlad" ] || fail "a broken download was installed"

mkdir -p "$room/interrupted/temporary"
python3 -I - "$installer" "$room/interrupted" "$address/slow" "$room/interrupted.screen" <<'INTERRUPT' || fail "Ctrl+C in the middle of the bar leaves something behind"
import os, pathlib, pty, re, select, sys, time
installer, home, releases, screen = sys.argv[1:]
surroundings = {"PATH": os.environ["PATH"], "HOME": home, "TMPDIR": home + "/temporary", "TERM": "xterm-256color", "LANG": "C.UTF-8", "VLAD_RELEASES": releases}

def at_work(person):
    found = []
    for place in pathlib.Path("/proc").glob("[0-9]*"):
        if place.name == str(person): continue
        try:
            if f"HOME={home}".encode() in (place / "environ").read_bytes().split(b"\0"): found.append((place / "cmdline").read_bytes().replace(b"\0", b" ").decode())
        except OSError: pass
    return found

person, line = pty.fork()
if person == 0: os.execve("/bin/sh", ["sh", "-c", f"trap : INT; cat '{installer}' | sh; echo ended with $?; read rest"], surroundings)
seen, is_interrupted, ending, until = b"", False, None, time.monotonic() + 30
while time.monotonic() < until:
    if not select.select([line], [], [], 0.1)[0]: continue
    try: heard = os.read(line, 65536)
    except OSError: break
    if not heard: break
    seen += heard
    if not is_interrupted and re.search(rb" [1-9][0-9]%", seen):
        os.write(line, b"\x03")
        is_interrupted = True
    ending = re.search(rb"ended with (\d+)", seen)
    if ending: break
time.sleep(0.3)
ended = int(ending[1]) if ending else 0
pathlib.Path(screen).write_bytes(seen)
left = {"programs at work": at_work(person), "temporary files": os.listdir(home + "/temporary"), "installed": os.path.exists(home + "/.local")}
print("interrupted:", is_interrupted, "ended with", ended, left, file=sys.stderr)
os.close(line)
os.waitpid(person, 0)
sys.exit(not is_interrupted or ended == 0 or any(left.values()))
INTERRUPT
holds interrupted "${escape}[?25h"
lacks interrupted '100%'

mkdir "$room/quiet"
env -i PATH="$PATH" HOME="$room/quiet" TERM=xterm-256color LANG=C.UTF-8 VLAD_RELEASES="$address/releases" sh "$installer" >"$room/quiet.screen" 2>&1 </dev/null
holds quiet 'Vlad 9.8.7 is installed'
lacks quiet "$escape"
[ "$(grep -vc '^vlad: ' "$room/quiet.screen")" = 1 ] || fail "a run without a terminal says more than one line"

echo "The installer looks as it should."
