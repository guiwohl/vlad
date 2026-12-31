#!/bin/sh
set -eu

shelf=$1
installer=$2

if command -v apt-get >/dev/null; then
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -yqq --no-install-recommends ca-certificates curl bsdutils >/dev/null
    useradd -m ana
elif command -v apk >/dev/null; then
    apk add -q curl util-linux-misc
    adduser -D ana
fi

cat >/tmp/visit.sh <<'VISIT'
set -eux
shelf=$1
installer=$2
export VLAD_RELEASES="file://$shelf" XDG_RUNTIME_DIR="$HOME/run" VLAD_INSTANCE=trial SHELL=/bin/sh
mkdir -m 700 "$XDG_RUNTIME_DIR"
cd
sh "$installer"
export PATH="$HOME/.local/bin:$PATH"
vlad --version
test ! -e "$HOME/.local/bin/vlad-window"
test "$(grep -c '^program ' "$HOME/.local/state/vlad/installed")" = 1
trap 'vlad core stop --stop-working-agents || true; cat "$HOME/.local/state/vlad/trial/core.log" || true' EXIT
vlad core start
vlad core status
vlad space add web /tmp
vlad tab open web
vlad tab list
vlad tab send "$(vlad tab list | cut -f 1)" 'echo "answer $((6 * 7)) from $(uname -m)" >"$HOME/answer"'
for _ in 1 2 3 4 5 6 7 8 9 10; do if [ -s "$HOME/answer" ]; then break; fi; sleep 1; done
grep "answer 42 from $(uname -m)" "$HOME/answer"
TERM=xterm-256color timeout 5 script -qc "stty rows 30 cols 100; vlad tui" "$HOME/screen" >/dev/null </dev/null || true
grep -q web "$HOME/screen"
sh "$installer"
vlad core stop --stop-working-agents
trap - EXIT
sh "$installer" --uninstall
test ! -e "$HOME/.local/bin/vlad"
test ! -e "$HOME/.local/state/vlad/installed"
VISIT
su ana -c "sh /tmp/visit.sh '$shelf' '$installer'"
