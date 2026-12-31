#!/bin/sh
set -eu

folder=$HOME/.local/musl-arm64

mkdir -p "$folder/lists/partial" "$folder/root"
codename=$(sed -n 's/^VERSION_CODENAME=//p' /etc/os-release)
echo "deb [arch=arm64 signed-by=/usr/share/keyrings/ubuntu-archive-keyring.gpg] http://ports.ubuntu.com/ubuntu-ports $codename universe" >"$folder/ports.list"
ask() {
    apt-get -qq -o APT::Architecture=arm64 -o APT::Architectures=arm64 -o Dir::State::Lists="$folder/lists" \
        -o Dir::Etc::SourceList="$folder/ports.list" -o Dir::Etc::SourceParts=- "$@" >&2
}
cd "$folder"
ask update
ask download musl-dev
dpkg-deb -x musl-dev_*_arm64.deb root
echo "$folder/root"
