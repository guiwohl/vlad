set shell := ["sh", "-eu", "-c"]

export PATH := env("HOME") / ".blood/bin:" + env("PATH")
export BLOOD_CC := env("BLOOD_CC", if os() == "macos" { "clang" } else { env("HOME") / ".local/wgpu-native/bin/wgpu-cc" })

export TMPDIR := if os() == "macos" { "/private/tmp" } else { env("TMPDIR", "/tmp") }

blood := "blood " + env("BLOOD_FLAGS", "")

default:
    @just --list

guard:
    {{blood}} run guard.main

lint:
    {{blood}} check
    {{blood}} lint

test *targets:
    {{blood}} test {{targets}}

test-processes: (tagged "processes")

test-motion: (tagged "motion")

test-pictures: (tagged "pictures")

pace: (tagged "pace" "--release")

pictures *request:
    {{blood}} run workbench.pictures.main -- {{request}}

check: guard lint (test "--skip-tag" "processes" "--skip-tag" "motion" "--skip-tag" "pace" "--skip-tag" "pictures") test-processes test-motion test-pictures pace pictures

build:
    {{blood}} build cli.main -o build/vlad
    {{blood}} build window.main -o build/vlad-window

[macos]
bundle: build
    packaging/mac/bundle.sh build build/Vlad.app

[linux]
install: build
    install -Dm755 build/vlad "$HOME/.local/bin/vlad"
    install -Dm755 build/vlad-window "$HOME/.local/bin/vlad-window"
    install -Dm644 packaging/vlad.desktop "$HOME/.local/share/applications/vlad.desktop"
    install -Dm644 packaging/vlad.svg "$HOME/.local/share/icons/hicolor/scalable/apps/vlad.svg"

[macos]
install: bundle
    mkdir -p "$HOME/Applications" "$HOME/.local/bin"
    rm -rf "$HOME/Applications/Vlad.app.new"
    cp -R build/Vlad.app "$HOME/Applications/Vlad.app.new"
    rm -rf "$HOME/Applications/Vlad.app"
    mv "$HOME/Applications/Vlad.app.new" "$HOME/Applications/Vlad.app"
    ln -sfn "$HOME/Applications/Vlad.app/Contents/MacOS/vlad" "$HOME/.local/bin/vlad"

[linux]
uninstall:
    rm -f "$HOME/.local/bin/vlad" "$HOME/.local/bin/vlad-window"
    rm -f "$HOME/.local/share/applications/vlad.desktop" "$HOME/.local/share/icons/hicolor/scalable/apps/vlad.svg"

[macos]
uninstall:
    rm -f "$HOME/.local/bin/vlad"
    rm -rf "$HOME/Applications/Vlad.app"

clean:
    rm -rf build .blood

[private]
tagged tag *flags:
    if grep -rqF '@tag("{{tag}}")' packages; then {{blood}} test --tag {{tag}} {{flags}}; else echo "no {{tag}} tests yet"; fi
