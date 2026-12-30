#!/bin/sh
set -eu

blood_version=0.0.26
wgpu_version=29.0.1.1
wgpu_sha256=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a

blood_root="$HOME/.blood"
toolchain="$blood_root/toolchains/v$blood_version"
wgpu_root="$HOME/.local/wgpu-native"

fail() {
    echo "install-toolchain: $*" >&2
    exit 1
}

fetch_verified() {
    curl -fsSL --retry 5 --retry-all-errors -o "$2" "$1" || fail "cannot download $1"
    [ "$($checksum "$2" | cut -d' ' -f1)" = "$3" ] || fail "SHA-256 mismatch for $1"
}

require_clang() {
    command -v clang >/dev/null || fail "$2"
    clang_major=$(clang -dumpversion | cut -d. -f1)
    [ "$clang_major" -ge "$1" ] || fail "clang $clang_major found, $1 or newer is needed"
}

case "$(uname -sm)" in
    "Linux x86_64")
        blood_platform=linux-x86_64
        blood_sha256=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
        checksum=sha256sum
        grep -qw avx2 /proc/cpuinfo || fail "Blood needs an x86-64-v3 processor and this one has no AVX2"
        require_clang 19 "install clang 19 or newer"
        ;;
    "Darwin arm64")
        blood_platform=macos-arm64
        blood_sha256=d057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028
        checksum="shasum -a 256"
        [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 15 ] || fail "macOS 15 or newer is needed"
        require_clang 17 "install the Xcode Command Line Tools with: xcode-select --install"
        ;;
    *) fail "only Linux x86_64 and macOS on Apple Silicon are supported" ;;
esac

downloads=$(mktemp -d)
trap 'rm -rf "$downloads"' EXIT

if [ ! -x "$toolchain/blood" ]; then
    archive="blood-$blood_version-$blood_platform.tar.gz"
    fetch_verified "https://github.com/anomalyco/blood/releases/download/v$blood_version/$archive" "$downloads/$archive" "$blood_sha256"
    mkdir -p "$downloads/blood" "$blood_root/toolchains"
    tar -xzf "$downloads/$archive" -C "$downloads/blood"
    mv "$downloads/blood" "$toolchain"
fi

mkdir -p "$blood_root/bin"
[ -e "$blood_root/default" ] || ln -s "toolchains/v$blood_version" "$blood_root/default"
[ -e "$blood_root/bin/blood" ] || ln -s ../default/blood "$blood_root/bin/blood"

if [ "$blood_platform" = macos-arm64 ]; then
    echo "Blood $blood_version in $toolchain; the window draws with Metal"
    exit 0
fi

if [ ! -f "$wgpu_root/lib/libwgpu_native.so" ]; then
    archive="wgpu-linux-x86_64-release.zip"
    fetch_verified "https://github.com/gfx-rs/wgpu-native/releases/download/v$wgpu_version/$archive" "$downloads/$archive" "$wgpu_sha256"
    mkdir -p "$wgpu_root"
    unzip -qo "$downloads/$archive" -d "$wgpu_root"
fi

mkdir -p "$wgpu_root/bin"
cat >"$wgpu_root/bin/wgpu-cc" <<'WRAPPER'
#!/bin/sh
prefix="$HOME/.local/wgpu-native"
[ "$1" != -v ] || exec clang "$@"
case "$(clang -dumpversion)" in 23.1.[0-6]) set -- -fno-vectorize "$@" ;; esac
exec clang -DUI_LINUX_HAS_WGPU=1 -I"$prefix/include" -L"$prefix/lib" -Wl,-rpath,"$prefix/lib" "$@"
WRAPPER
chmod +x "$wgpu_root/bin/wgpu-cc"

echo "Blood $blood_version in $toolchain, wgpu-native in $wgpu_root"
