#!/usr/bin/env bash
# Execute only the known demo graph, using the same snapshot for hashing and assembly.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/package"
cp tests/package-integrity.sh "$tmp/"
cp -P tests/package/{elnovarix.json,elnovarix.lock,numbers.el,main.el} "$tmp/package/"
bash "$tmp/package-integrity.sh" --emit-unit > "$tmp/unit"
cmp tests/package-unit.txt "$tmp/unit"
[[ $(wc -c < "$tmp/unit") -le 8192 ]] || { echo 'Package unit too large' >&2; exit 1; }

printf '*\n' > "$tmp/expected"
bash tests/run-checked.sh "$bin" "$suffix" "$tmp/unit" "$tmp/expected"
echo 'Verified demo package output in dependency order'
