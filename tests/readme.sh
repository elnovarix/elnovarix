#!/usr/bin/env bash
# Verify every top-level el fence without adding documentation to fixture totals.
set -euo pipefail
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
printf 'OK\n' > "$tmp/expected"
count=0
state=outside
while IFS= read -r line || [[ -n $line ]]; do
  line=${line%$'\r'}
  if [[ $state == outside ]]; then
    if [[ $line == '```el' ]]; then
      state=example
      : > "$tmp/unit"
    elif [[ $line == '```'* ]]; then
      state=other
    fi
  elif [[ $line == '```' ]]; then
    if [[ $state == example ]]; then
      bash tests/run-checked.sh "$bin" "$suffix" "$tmp/unit" "$tmp/expected"
      ((count+=1))
    fi
    state=outside
  elif [[ $state == example ]]; then
    printf '%s\n' "$line" >> "$tmp/unit"
  fi
done < README.md
[[ $state != example ]] || { echo 'Unclosed README example' >&2; exit 1; }
(( count > 0 )) || { echo 'README example missing' >&2; exit 1; }
echo "Verified $count README examples" >&2
