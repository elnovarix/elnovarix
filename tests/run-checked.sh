#!/usr/bin/env bash
# Compile one checked unit and compare raw stdout with the expected file.
set -euo pipefail
bin=$1
suffix=$2
unit=$3
expected=$4
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
invoke() {
  local tool=$1 input=$2 output=$3
  if ! timeout 10 "$tool" < "$input" > "$output" 2> "$tmp/err" || [[ -s $tmp/err ]]; then
    echo "Checked program failed at $tool" >&2
    cat "$tmp/err" >&2
    exit 1
  fi
}
invoke "$bin/front$suffix" "$unit" "$tmp/ir"
invoke "$bin/verify$suffix" "$tmp/ir" "$tmp/empty"
[[ ! -s $tmp/empty ]]
image="$tmp/demo$suffix"
invoke "$bin/stage3$suffix" "$tmp/ir" "$image"
[[ $(wc -c < "$image") == 33280 ]]
cmp -n 5120 "$bin/elnovarixc$suffix" "$image"
chmod +x "$image"
invoke "$image" /dev/null "$tmp/out"
cmp "$expected" "$tmp/out"
