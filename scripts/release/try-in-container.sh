#!/bin/sh
set -eu

shelf=$1
installer=$2

if command -v apt-get >/dev/null; then
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -yqq --no-install-recommends ca-certificates curl \
        libwayland-client0 libxkbcommon0 libxcb1 libxcb-randr0 libfreetype6 libharfbuzz0b libfontconfig1 \
        fonts-dejavu-core libvulkan1 mesa-vulkan-drivers >/dev/null
elif command -v dnf >/dev/null; then
    dnf install -yq util-linux libwayland-client libxkbcommon libxcb freetype harfbuzz fontconfig dejavu-sans-mono-fonts \
        dejavu-sans-fonts vulkan-loader mesa-vulkan-drivers >/dev/null
else
    pacman -Syu --noconfirm --needed --quiet wayland libxkbcommon libxcb freetype2 harfbuzz fontconfig ttf-dejavu \
        vulkan-icd-loader vulkan-swrast >/dev/null
fi

useradd -m ana
cat >/tmp/visit.sh <<'VISIT'
set -eux
shelf=$1
installer=$2
export VLAD_RELEASES="file://$shelf" XDG_RUNTIME_DIR="$HOME/run"
mkdir -m 700 "$XDG_RUNTIME_DIR"
cd
sh "$installer"
export PATH="$HOME/.local/bin:$PATH"
vlad --version
vlad-window --version
vlad-window --rehearse
trap 'vlad core stop --stop-working-agents || true; cat "$HOME/.local/state/vlad/core.log" || true' EXIT
vlad space add web /tmp
vlad tab open web
vlad tab list
said=$(vlad update 2>&1) || true
printf '%s\n' "$said"
printf '%s\n' "$said" | grep -q "the core and the terminals run the program on disk"
grep -q '^Exec="'"$HOME"'/.local/bin/vlad" %f$' "$HOME/.local/share/applications/vlad.desktop"
sh "$installer"
vlad core stop --stop-working-agents
trap - EXIT
sh "$installer" --uninstall
test ! -e "$HOME/.local/bin/vlad"
test ! -e "$HOME/.local/bin/vlad-window"
test ! -e "$HOME/.local/share/applications/vlad.desktop"
test ! -e "$HOME/.local/state/vlad/installed"
VISIT
su ana -c "sh /tmp/visit.sh '$shelf' '$installer'"
