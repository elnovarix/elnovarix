#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
verifier=${1:-bin/linux/verify}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
printf 'E201\n' > "$tmp/expected"
printf '%s' ':m 0 ;' | timeout 5 "$verifier" > "$tmp/out" 2> "$tmp/err"
[[ ! -s $tmp/out && ! -s $tmp/err ]] || { echo 'IR verifier failed the valid control' >&2; exit 1; }
count=0
while IFS= read -r ir || [[ -n $ir ]]; do
  [[ $ir == ':m '* ]] || { echo "Malformed IR fixture: $ir" >&2; exit 1; }
  status=0
  printf '%s' "$ir" | timeout 5 "$verifier" > "$tmp/out" 2> "$tmp/err" || status=$?
  if [[ $status != 1 || -s $tmp/out ]] || ! cmp -s "$tmp/expected" "$tmp/err"; then
    echo "Expected exit 1, empty stdout and E201 for $ir" >&2
    exit 1
  fi
  ((count+=1))
done < tests/invalid-ir.txt
((count >= 11)) || { echo 'Incomplete invalid IR corpus' >&2; exit 1; }
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "$count"; exit 0; fi
echo "Rejected $count invalid IR cases"
