#!/bin/sh
set -eu

version=$1
folder=$2

heading=$(grep -E "^## $(printf %s "$version" | sed 's/\./\\./g') - [0-9]{4}-[0-9]{2}-[0-9]{2}$" CHANGELOG.md) || {
    echo "bulletin: CHANGELOG.md has no section \"## $version - year-month-day\"." >&2
    exit 1
}
news=$(awk -v heading="$heading" '$0 == heading { inside = 1; next } /^## / { inside = 0 } inside && /^- / { print substr($0, 3) }' CHANGELOG.md)
[ -n "$news" ] || {
    echo "bulletin: the section of $version in CHANGELOG.md says nothing new." >&2
    exit 1
}

packages='[]'
for archive in "$folder"/vlad-*.tar.gz "$folder"/vlad-*.zip; do
    [ -f "$archive" ] || continue
    file=${archive##*/}
    target=${file#vlad-}
    target=${target%.tar.gz}
    target=${target%.zip}
    packages=$(printf %s "$packages" | jq --arg target "$target" --arg file "$file" --argjson bytes "$(wc -c <"$archive")" \
        --arg sha256 "$(sha256sum "$archive" | cut -d ' ' -f 1)" '. + [{target: $target, file: $file, bytes: $bytes, sha256: $sha256}]')
done

jq -n --arg version "$version" --arg date "${heading##* - }" --arg news "$news" --argjson packages "$packages" \
    '{version: $version, date: $date, news: ($news | split("\n")), packages: $packages}' >"$folder/latest.json"
cd "$folder"
set --
for archive in vlad-*.tar.gz vlad-*.zip; do if [ -f "$archive" ]; then set -- "$@" "$archive"; fi; done
sha256sum "$@" >SHA256SUMS
