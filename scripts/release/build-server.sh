#!/bin/sh
set -eu

processor=$1
program=$2

case $processor in
    x86_64) machine=x86_64 ;;
    arm64)
        machine=aarch64
        BLOOD_MUSL_SYSROOT=$(scripts/release/musl-for-arm64.sh)
        export BLOOD_MUSL_SYSROOT
        ;;
    *)
        echo "build-server: nothing is published for a $processor processor." >&2
        exit 2
        ;;
esac

BLOOD_CPU=generic BLOOD_CC=${BLOOD_CC:-clang} blood --frozen build cli.main --target "$machine-unknown-linux-musl" -o "$program"
