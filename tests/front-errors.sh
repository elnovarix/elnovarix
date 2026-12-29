#!/usr/bin/env bash
# Compare exact frontend diagnostics, including byte positions and recovery order.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
front=${1:-bin/linux/front}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
declare -A seen=()
while IFS='|' read -r name expected source || [[ -n $name ]]; do
  [[ $name =~ ^[a-z]+$ && -n $source && -z ${seen[$name]+x} ]] || {
    echo "Invalid frontend fixture $name" >&2
    exit 1
  }
  seen[$name]=1
  if [[ $source == @spaces8193 ]]; then
    printf '%8193s' '' > "$tmp/src"
  else
    source=${source//\\r/$'\r'}
    printf '%s' "${source//\\n/$'\n'}" > "$tmp/src"
  fi
  printf '%s\n' "${expected//;/$'\n'}" > "$tmp/expected"
  status=0
  timeout 10 "$front" < "$tmp/src" > "$tmp/out" 2> "$tmp/err" || status=$?
  if [[ $status != 1 || -s $tmp/out ]] || ! cmp "$tmp/expected" "$tmp/err"; then
    echo "$name expected exit 1, empty stdout and exact diagnostics, received exit $status" >&2
    cat "$tmp/err" >&2
    exit 1
  fi
done < tests/front-errors.txt
(( ${#seen[@]} >= 18 )) || { echo 'Incomplete frontend diagnostic corpus' >&2; exit 1; }
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "${#seen[@]}"; exit 0; fi
echo "Matched ${#seen[@]} frontend diagnostic cases"
