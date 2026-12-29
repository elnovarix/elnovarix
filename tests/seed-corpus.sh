#!/usr/bin/env bash
# Run identical seed inputs on all four compilers of one native target.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
pattern='^([1-9][0-9]?) ([1-9][0-9]?) (([0-9A-F]{2}){1,99})$'
row=0
while IFS= read -r line || [[ -n $line ]]; do
  ((row+=1))
  if (( row > 16 )) || [[ ! $line =~ $pattern ]]; then
    echo "Malformed seed corpus row $row" >&2
    exit 1
  fi
  left=${BASH_REMATCH[1]}
  right=${BASH_REMATCH[2]}
  payload=${BASH_REMATCH[3]}
  printf ':m %d %d * 255 & ;' "$left" "$right" > "$tmp/source"
  printf '3A6D20%sFF' "$payload" | xxd -r -p > "$tmp/bad"
  expected=$(( (left * right) & 255 ))
  for stage in elnovarixc stage1 stage2 stage3; do
    cc="$bin/$stage$suffix"
    image="$tmp/$stage$suffix"
    timeout 10 "$cc" < "$tmp/source" > "$image" 2> "$tmp/err"
    [[ ! -s $tmp/err && $(wc -c < "$image") == 33280 ]]
    if [[ $stage != elnovarixc ]]; then
      cmp "$tmp/elnovarixc$suffix" "$image"
    fi
    chmod +x "$image"
    status=0
    timeout 5 "$image" </dev/null > "$tmp/out" 2> "$tmp/err" || status=$?
    if [[ $status != "$expected" || -s $tmp/out || -s $tmp/err ]]; then
      echo "$stage arithmetic-$row returned $status, expected $expected with empty streams" >&2
      exit 1
    fi
    status=0
    timeout 10 "$cc" < "$tmp/bad" > "$tmp/out" 2> "$tmp/err" || status=$?
    if [[ $status != 1 || -s $tmp/out ]] || ! grep -q '^E001 ' "$tmp/err"; then
      echo "$stage bytes-$row did not reject malformed input cleanly" >&2
      exit 1
    fi
  done
done < tests/seed-corpus.txt
[[ $row == 16 ]] || { echo 'Expected 16 seed corpus rows' >&2; exit 1; }
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "$((row * 2))"; exit 0; fi
echo 'Passed 16 arithmetic and 16 malformed-byte cases across stages 0-3'
