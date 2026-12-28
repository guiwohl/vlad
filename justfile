set shell := ["sh", "-eu", "-c"]

export PATH := env("HOME") / ".blood/bin:" + env("PATH")
export BLOOD_CC := env("BLOOD_CC", env("HOME") / ".local/wgpu-native/bin/wgpu-cc")

default:
    @just --list

test *targets:
    blood test {{targets}}

lint:
    blood check
    blood lint

check: lint
    blood test
