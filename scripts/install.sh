#!/bin/sh
set -eu

releases=${VLAD_RELEASES:-https://github.com/guiwohl/vlad/releases}
programs=$HOME/.local/bin
data=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}/vlad
applications=$HOME/Applications
app=$applications/Vlad.app
inside=$app/Contents/MacOS
receipt=$state/installed
files=$state/installed-files
entry=$data/applications/vlad.desktop
icon=$data/icons/hicolor/scalable/apps/vlad.svg

fail() {
    rest_bar
    echo "vlad: $*" >&2
    exit 1
}

usage() {
    cat <<'WORDS'
Installs Vlad for you alone, without root.

  sh install.sh               install the newest version, or bring this one up to it
  sh install.sh --replace     the same, also over a copy that something else put there
  sh install.sh --uninstall   take away what this installer put there
WORDS
}

sum_of() {
    if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1
}

become_curl() {
    case $1 in
        https://*) exec curl -fsSL --proto '=https' --retry 3 -A vlad -D "$2.headers" -o "$2" "$1" ;;
        *) exec curl -fsSL --retry 3 -A vlad -D "$2.headers" -o "$2" "$1" ;;
    esac
}

fetch() { (become_curl "$1" "$2") || fail_to_fetch "$1"; }

fail_to_fetch() { fail "$1 could not be fetched. Nothing was changed."; }

choose_look() {
    look=quiet
    drawn=no
    columns=80
    red='' soft='' strong='' plain='' full='#' empty='-'
    [ -t 1 ] && [ "${TERM:-dumb}" != dumb ] || return 0
    look=words
    case ${LC_ALL:-${LC_CTYPE:-${LANG:-}}} in
        *[Uu][Tt][Ff]8* | *[Uu][Tt][Ff]-8*) look=drawn full='■' empty='·' ;;
    esac
    room=$(stty size 2>/dev/null </dev/tty) || room=
    columns=${room##* }
    [ "${columns:-0}" -gt 0 ] || columns=80
    [ -z "${NO_COLOR:-}" ] || return 0
    escape=$(printf '\033')
    soft="${escape}[2m" strong="${escape}[1m" plain="${escape}[0m"
    case ${COLORTERM:-}:$TERM in
        truecolor:* | 24bit:*) red="${escape}[38;2;229;56;59m" ;;
        *256color*) red="${escape}[38;5;167m" ;;
        *) red="${escape}[31m" ;;
    esac
}

greet() {
    [ "$look" != quiet ] || return 0
    echo
    if [ "$look" = drawn ] && [ "$columns" -ge 32 ]; then
        cat <<FACE
$red     ▄██████▄$plain
$red   ▄██████████▄$plain
$red  ██████████████$plain    ${strong}Vlad$plain
$red  ██▀▀█▀▀▀▀█▀▀██$plain    ${soft}Installer$plain
$red  ██  ▀    ▀  ██$plain
$red   ▀█▄      ▄█▀$plain
$red     ▀██████▀$plain

FACE
    fi
    printf '  Installing %sVlad%s%s\n\n' "$strong" "${coming:+ $coming}" "$plain"
}

in_megabytes() { printf '%s.%s' "$(($1 / 1000000))" "$(($1 / 100000 % 10))"; }

draw_bar() {
    [ "$2" -gt 0 ] && [ "$1" -le "$2" ] || return 0
    drawn=yes
    length=$((columns - 32))
    [ "$length" -le 32 ] || length=32
    reached=$(($1 * length / $2))
    before='' after=''
    at=0
    while [ "$at" -lt "$length" ]; do
        if [ "$at" -lt "$reached" ]; then before=$before$full; else after=$after$empty; fi
        at=$((at + 1))
    done
    printf '\r  %s%s%s%s%s %3d%%  %s%s / %s MB%s\033[K' "$red" "$before" "$plain$soft" "$after" "$plain" "$(($1 * 100 / $2))" \
        "$soft" "$(in_megabytes "$1")" "$(in_megabytes "$2")" "$plain"
}

rest_bar() {
    [ "${drawn:-no}" = yes ] || return 0
    drawn=no
    printf '\n\n\033[?25h'
}

leave() {
    if [ -n "$fetching" ]; then
        kill "$fetching" 2>/dev/null || true
        wait "$fetching" 2>/dev/null || true
    fi
    rest_bar
    rm -rf "$downloads"
}

size_of() { if [ -f "$1" ]; then wc -c <"$1" | tr -d ' '; else echo 0; fi; }

promised_size() {
    promised=$(tr -d '\r' 2>/dev/null <"$1" | sed -n 's/^[Cc]ontent-[Ll]ength: *\([0-9][0-9]*\)$/\1/p' | tail -n 1)
    echo "${promised:-0}"
}

fetch_in_sight() {
    [ "$look" != quiet ] || { fetch "$1" "$2" && return 0; }
    printf '\033[?25l'
    drawn=yes
    become_curl "$1" "$2" 2>"$downloads/reason" &
    fetching=$!
    while kill -0 "$fetching" 2>/dev/null; do
        draw_bar "$(size_of "$2")" "$(promised_size "$2.headers")"
        sleep 0.1 2>/dev/null || sleep 1
    done
    ended=0
    wait "$fetching" || ended=$?
    fetching=
    if [ "$ended" -ne 0 ]; then
        rest_bar
        cat "$downloads/reason" >&2
        fail_to_fetch "$1"
    fi
    draw_bar "$(size_of "$2")" "$(size_of "$2")"
    rest_bar
}

coming_version() { tr -d '\r' 2>/dev/null <"$1" | sed -n 's|^[Ll]ocation: .*/download/v\([0-9][0-9.]*\)/.*|\1|p' | head -n 1; }

find_target() {
    case $(uname -s) in
        Linux | Darwin) ;;
        MINGW* | MSYS* | CYGWIN*) fail "this installer is for Linux and macOS. On Windows, open PowerShell and run: irm https://raw.githubusercontent.com/guiwohl/vlad/main/scripts/install.ps1 | iex" ;;
        *) fail "$(uname -s) is not supported. Vlad runs on Linux and macOS." ;;
    esac
    case $(uname -sm) in
        "Linux x86_64") if holds_server || ! can_open_the_window; then target=linux-x86_64-server; else target=linux-x86_64; fi ;;
        "Linux aarch64") target=linux-arm64-server ;;
        "Darwin arm64") target=macos-arm64 ;;
        Darwin*) fail "this Mac is not supported. Vlad needs one with Apple silicon." ;;
        *) fail "a $(uname -m) processor is not supported on Linux yet. Vlad needs x86_64 or ARM64." ;;
    esac
}

can_open_the_window() {
    grep -qw avx2 /proc/cpuinfo || return 1
    library=$(getconf GNU_LIBC_VERSION 2>/dev/null) || return 1
    library=${library#glibc }
    major=${library%%.*}
    minor=${library#*.}
    [ "$major" -gt 2 ] || { [ "$major" -eq 2 ] && [ "${minor%%.*}" -ge 39 ]; }
}

holds_server() {
    grep -q "^program .* $programs/vlad\$" "$receipt" 2>/dev/null && ! grep -q "^program .*/vlad-window\$" "$receipt"
}

listed() {
    [ -f "$files" ] || return 0
    while IFS= read -r line; do
        [ -n "$line" ] && printf '%s\n' "$line"
    done <"$files"
}

is_ours() {
    [ -f "$1" ] && [ -f "$receipt" ] && grep -qxF "program $(sum_of "$1") $1" "$receipt"
}

app_is_ours() {
    is_ours "$inside/vlad" && is_ours "$inside/vlad-window"
}

refuse_foreign() {
    [ "$replace" = yes ] && return 0
    if [ "$target" = macos-arm64 ] && { [ -e "$app" ] || [ -L "$app" ]; }; then
        app_is_ours || fail "$app was not put there by this installer, so it stays. To replace it, run the installer with --replace."
    fi
    for program in "$programs/vlad" "$programs/vlad-window"; do
        if [ -e "$program" ] || [ -L "$program" ]; then
            is_ours "$program" || is_our_link "$program" ||
                fail "$program was not put there by this installer, so it stays. To replace it, run the installer with --replace."
        fi
    done
}

is_our_link() {
    [ -L "$1" ] && [ "$(readlink "$1")" = "$inside/${1##*/}" ]
}

put() {
    mkdir -p "$(dirname "$3")"
    cp "$2" "$3.new"
    chmod "$1" "$3.new"
    mv -f "$3.new" "$3"
}

tell_version() {
    "$1" --version 2>"$downloads/reason" ||
        fail "the new version does not start on this system, so nothing was changed. The system says: $(head -n 1 "$downloads/reason")"
}

forget_update_under_way() {
    rm -f "$state/updates/change" "$programs/.vlad.former" "$programs/.vlad-window.former" "$programs/.vlad.new" "$programs/.vlad-window.new"
    rm -rf "$applications/.Vlad.app.other"
}

write_receipt() {
    printf 'installed by vlad 1\nversion %s\n' "$version" >"$receipt.new"
    for program in "$@"; do printf 'program %s %s\n' "$(sum_of "$program")" "$program" >>"$receipt.new"; done
    mv -f "$receipt.new" "$receipt"
}

install_linux() {
    said=$(tell_version "$unpacked/bin/vlad")
    version=${said##* }
    if ! "$unpacked/bin/vlad-window" --version >/dev/null 2>"$downloads/reason"; then
        echo "vlad: the window does not start here yet: $(head -n 1 "$downloads/reason")" >&2
        echo "vlad: in a terminal everything works: vlad tui" >&2
    fi
    mkdir -p "$state"
    chmod 700 "$state"
    forget_update_under_way
    put 755 "$unpacked/bin/vlad-window" "$programs/vlad-window"
    put 755 "$unpacked/bin/vlad" "$programs/vlad"
    sed "s|^Exec=.*|Exec=\"$programs/vlad\" %f|" "$unpacked/share/applications/vlad.desktop" >"$downloads/vlad.desktop"
    put 644 "$downloads/vlad.desktop" "$entry"
    put 644 "$unpacked/share/icons/hicolor/scalable/apps/vlad.svg" "$icon"
    write_receipt "$programs/vlad-window" "$programs/vlad"
    printf '%s\n' "$entry" "$icon" >"$files"
}

install_server() {
    said=$(tell_version "$unpacked/bin/vlad")
    version=${said##* }
    mkdir -p "$state"
    chmod 700 "$state"
    forget_update_under_way
    rm -f "$programs/vlad-window" "$entry" "$icon" "$files"
    put 755 "$unpacked/bin/vlad" "$programs/vlad"
    write_receipt "$programs/vlad"
}

install_macos() {
    arrived=$unpacked/Vlad.app
    [ -d "$arrived" ] || fail "the archive does not hold Vlad.app. Nothing was changed."
    codesign --verify --deep --strict "$arrived" 2>"$downloads/reason" ||
        fail "macOS does not accept what arrived. Nothing was changed. The system says: $(head -n 1 "$downloads/reason")"
    said=$(tell_version "$arrived/Contents/MacOS/vlad")
    version=${said##* }
    tell_version "$arrived/Contents/MacOS/vlad-window" >/dev/null
    mkdir -p "$applications" "$programs" "$state"
    chmod 700 "$state"
    forget_update_under_way
    rm -rf "$applications/.Vlad.app.new" "$applications/.Vlad.app.former"
    cp -R "$arrived" "$applications/.Vlad.app.new"
    if [ -e "$app" ] || [ -L "$app" ]; then mv "$app" "$applications/.Vlad.app.former"; fi
    if ! mv "$applications/.Vlad.app.new" "$app"; then
        [ ! -e "$applications/.Vlad.app.former" ] || mv "$applications/.Vlad.app.former" "$app"
        fail "$app could not be put in place. The one before stays."
    fi
    rm -rf "$applications/.Vlad.app.former"
    for name in vlad vlad-window; do
        rm -f "$programs/$name"
        ln -s "$inside/$name" "$programs/$name"
    done
    write_receipt "$inside/vlad-window" "$inside/vlad"
    printf '%s\n' "$programs/vlad" "$programs/vlad-window" >"$files"
}

install() {
    command -v curl >/dev/null || fail "curl is needed to fetch Vlad, and it is not here."
    find_target
    refuse_foreign
    choose_look
    fetching=
    downloads=$(mktemp -d)
    trap leave EXIT
    trap 'exit 130' INT TERM HUP
    archive=vlad-$target.tar.gz
    fetch "$releases/latest/download/SHA256SUMS" "$downloads/SHA256SUMS"
    coming=$(coming_version "$downloads/SHA256SUMS.headers")
    greet
    fetch_in_sight "$releases/latest/download/$archive" "$downloads/$archive"
    wanted=$(sed -n "s/^\([0-9a-f]\{64\}\)  $archive\$/\1/p" "$downloads/SHA256SUMS")
    [ -n "$wanted" ] || fail "the newest version has nothing for this system. Nothing was changed."
    [ "$(sum_of "$downloads/$archive")" = "$wanted" ] || fail "what arrived is damaged. Nothing was changed. Try again."
    unpacked=$downloads/unpacked
    mkdir "$unpacked"
    tar -xzf "$downloads/$archive" -C "$unpacked"
    case $target in
        *-server)
            install_server
            if [ "$look" = quiet ]; then
                echo "Vlad $version is installed without its window, which does not run on this system. Open it with: $(called_by_name)vlad tui"
            else
                tell_installed
                printf '  Its window does not run on this system.\n\n'
                tell_command "vlad tui" "opens it in the terminal"
                echo
            fi
            return 0
            ;;
        linux-*) install_linux ;;
        macos-*) install_macos ;;
    esac
    if [ "$look" != quiet ]; then
        tell_installed
        tell_command "vlad" "opens the window"
        tell_command "vlad tui" "opens it in the terminal"
        echo
        return 0
    fi
    case :$PATH: in
        *:"$programs":*) echo "Vlad $version is installed. Open it with: vlad" ;;
        *) echo "Vlad $version is installed. Open it from your applications, or with: $programs/vlad" ;;
    esac
}

tell_installed() { printf '  %sVlad %s is installed.%s\n\n' "$strong" "$version" "$plain"; }

tell_command() {
    called=$(called_by_name)$1
    if [ "$((${#called} + 14 - ${#1} + ${#2}))" -ge "$columns" ]; then
        printf '  %s%s%s\n' "$red" "$called" "$plain"
        return 0
    fi
    printf '  %s%s%s%*s%s%s%s\n' "$red" "$called" "$plain" "$((12 - ${#1}))" "" "$soft" "$2" "$plain"
}

called_by_name() {
    case :$PATH: in *:"$programs":*) ;; *) printf '%s/' "$programs" ;; esac
}

remove_app() {
    grep -qF " $inside/vlad" "$receipt" 2>/dev/null && [ -e "$app" ] || return 0
    if app_is_ours; then rm -rf "$app"; else echo "vlad: $app is no longer the one this installer put there, so it stays." >&2; fi
}

remove_program() {
    if [ -L "$1" ] || [ ! -e "$1" ]; then return 0; fi
    if is_ours "$1"; then rm -f "$1"; else echo "vlad: $1 is no longer the one this installer put there, so it stays." >&2; fi
}

uninstall() {
    [ -f "$receipt" ] || [ -f "$files" ] || fail "nothing here was put there by this installer."
    remove_program "$programs/vlad"
    remove_program "$programs/vlad-window"
    remove_app
    forget_update_under_way
    listed | while IFS= read -r path; do
        case $path in
            "$entry" | "$icon") rm -f "$path" ;;
            "$programs/vlad" | "$programs/vlad-window") if is_our_link "$path"; then rm -f "$path"; fi ;;
        esac
    done
    rm -rf "$state/updates"
    rm -f "$receipt" "$files"
    echo "Vlad is taken away. Your settings and sessions stay in ${XDG_CONFIG_HOME:-$HOME/.config}/vlad and $state."
}

main() {
    [ -n "${HOME:-}" ] || fail "HOME is not set."
    replace=no
    case ${1:-} in
        "") install ;;
        --replace)
            replace=yes
            install
            ;;
        --uninstall) uninstall ;;
        --help | -h) usage ;;
        *)
            usage >&2
            exit 2
            ;;
    esac
}

main "$@"
