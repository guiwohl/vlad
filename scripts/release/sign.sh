#!/bin/sh
set -eu

bulletin=$1
rehearsal=${2:-}

key=$(mktemp)
trap 'rm -f "$key" "$key.raw"' EXIT
if [ "$rehearsal" = rehearse ]; then
    openssl genpkey -algorithm ed25519 -out "$key"
elif [ -z "${VLAD_RELEASE_KEY:-}" ]; then
    echo "sign: the secret VLAD_RELEASE_KEY is not set, so nothing can be signed. docs/releasing.md says how to make it." >&2
    exit 1
else
    printf '%s\n' "$VLAD_RELEASE_KEY" >"$key"
fi

public=$(openssl pkey -in "$key" -pubout -outform DER | tail -c 32 | base64)
if [ "$rehearsal" != rehearse ] && ! grep -qF "\"$public\"" packages/releases/keys.blood; then
    echo "sign: no copy of Vlad would believe this key: its public half, $public, is not in packages/releases/keys.blood." >&2
    exit 1
fi

openssl pkeyutl -sign -rawin -inkey "$key" -in "$bulletin" -out "$key.raw"
base64 -w 0 "$key.raw" >"$bulletin.sig"
echo "Signed with the key whose public half is $public"
