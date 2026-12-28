set shell := ["sh", "-eu", "-c"]

export PATH := env("HOME") / ".blood/bin:" + env("PATH")
export BLOOD_CC := env("BLOOD_CC", env("HOME") / ".local/wgpu-native/bin/wgpu-cc")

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

pictures *request:
    {{blood}} run gui.pictures.main {{request}}

check: guard lint (test "--skip-tag" "processes") test-processes pictures

build:
    {{blood}} build cli.main -o build/vlad
    {{blood}} build window.main -o build/vlad-window

install: build
    install -Dm755 build/vlad "$HOME/.local/bin/vlad"
    install -Dm755 build/vlad-window "$HOME/.local/bin/vlad-window"

clean:
    rm -rf build .blood

[private]
tagged tag:
    if grep -rqF '@tag("{{tag}}")' packages; then {{blood}} test --tag {{tag}}; else echo "no {{tag}} tests yet"; fi
