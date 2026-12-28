#!/bin/sh
set -eu
package=$(cd "$(dirname "$0")/.." && pwd)
nvim --headless -u NONE -i NONE -l "$package/conformance/record.lua" "$package" >/dev/null 2>&1
cd "$package/../.."
blood test packages/vim
