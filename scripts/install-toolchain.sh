#!/bin/sh
set -eu

blood_version=0.0.26
blood_sha256=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
wgpu_version=29.0.1.1
wgpu_sha256=95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a
oldest_clang=19

blood_root="$HOME/.blood"
toolchain="$blood_root/toolchains/v$blood_version"
wgpu_root="$HOME/.local/wgpu-native"

fail() {
    echo "install-toolchain: $*" >&2
    exit 1
}

fetch_verified() {
    curl -fsSL --retry 5 --retry-all-errors -o "$2" "$1" || fail "cannot download $1"
    printf '%s  %s\n' "$3" "$2" | sha256sum -c - >/dev/null || fail "SHA-256 mismatch for $1"
}

[ "$(uname -sm)" = "Linux x86_64" ] || fail "only Linux x86_64 is supported"
grep -qw avx2 /proc/cpuinfo || fail "Blood needs an x86-64-v3 processor and this one has no AVX2"
command -v clang >/dev/null || fail "install clang $oldest_clang or newer"
clang_major=$(clang -dumpversion | cut -d. -f1)
[ "$clang_major" -ge "$oldest_clang" ] || fail "clang $clang_major found, $oldest_clang or newer is needed"

downloads=$(mktemp -d)
trap 'rm -rf "$downloads"' EXIT

if [ ! -x "$toolchain/blood" ]; then
    archive="blood-$blood_version-linux-x86_64.tar.gz"
    fetch_verified "https://github.com/anomalyco/blood/releases/download/v$blood_version/$archive" "$downloads/$archive" "$blood_sha256"
    mkdir -p "$downloads/blood" "$blood_root/toolchains"
    tar -xzf "$downloads/$archive" -C "$downloads/blood"
    mv "$downloads/blood" "$toolchain"
fi

mkdir -p "$blood_root/bin"
[ -e "$blood_root/default" ] || ln -s "toolchains/v$blood_version" "$blood_root/default"
[ -e "$blood_root/bin/blood" ] || ln -s ../default/blood "$blood_root/bin/blood"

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
