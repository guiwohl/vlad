#!/bin/sh
set -eu

native=$HOME/.local/wgpu-native
static=$HOME/.local/wgpu-native-static

mkdir -p "$static/bin" "$static/lib"
cp -R "$native/include" "$static/"
cp "$native/lib/libwgpu_native.a" "$static/lib/"
cat >"$static/bin/wgpu-cc" <<'WRAPPER'
#!/bin/sh
prefix="$HOME/.local/wgpu-native-static"
[ "$1" != -v ] || exec clang "$@"
case "$(clang -dumpversion)" in 23.1.[0-6]) set -- -fno-vectorize "$@" ;; esac
exec clang -DUI_LINUX_HAS_WGPU=1 -I"$prefix/include" -L"$prefix/lib" "$@"
WRAPPER
chmod +x "$static/bin/wgpu-cc"
echo "$static/bin/wgpu-cc"
