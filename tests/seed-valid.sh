#!/usr/bin/env bash
# Check seed compilation, formatter stability and execution on a single native target.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
declare -A seen=() examples=()
invoke() {
  local tool=$1 input=$2 output=$3
  if ! timeout 10 "$bin/$tool$suffix" < "$input" > "$output" 2> "$tmp/err" || [[ -s $tmp/err ]]; then
    echo "$name failed in $tool" >&2
    cat "$tmp/err" >&2
    exit 1
  fi
}
printf 'A\0B\n' > "$tmp/input"
# Park-Miller sequence shared with verify.ps1. Validate before shell arithmetic.
seed=${ELN_FUZZ_SEED:-1729}
[[ $seed =~ ^[1-9][0-9]{0,8}$ ]] || { echo 'ELN_FUZZ_SEED must be 1..999999999' >&2; exit 1; }
generate_cases() {
  local seed=$1 state=$1 index source value step operand op
  local -a ops
  ops=('+' '-' '*' '&')
  for index in {1..8}; do
    source=':m 0'
    value=0
    for step in {1..6}; do
      state=$((state * 48271 % 2147483647))
      operand=$((state % 65536))
      op=${ops[(state >> 16) & 3]}
      source+=" $operand $op"
      case $op in
        +) value=$((value + operand)) ;;
        -) value=$((value - operand)) ;;
        '*') value=$((value * operand)) ;;
        '&') value=$((value & operand)) ;;
      esac
      value=$((value & 63))
    done
    printf 'fuzz-%s-%d|%d||%s 63 & ;\n' "$seed" "$index" "$value" "$source"
  done
}
generate_cases 1729 > "$tmp/generated"
cmp tests/seed-replay.txt "$tmp/generated" || { echo 'Arithmetic replay mismatch' >&2; exit 1; }
if [[ $seed != 1729 ]]; then generate_cases "$seed" > "$tmp/generated"; fi
run_cases() {
  while IFS='|' read -r name code hex source || [[ -n $name ]]; do
    [[ $name =~ $1 && $code =~ ^(0|[1-9][0-9]?)$ && $hex =~ ^([A-F0-9]{2})*$ &&
       -n $source && -z ${seen[$name]+x} ]] || {
      echo "Invalid seed fixture $name" >&2
      exit 1
    }
    seen[$name]=1
    if [[ $source == @example ]]; then
      examples[$name]=1
      cp "examples/$name.eln" "$tmp/src"
    else
      printf '%s' "$source" > "$tmp/src"
    fi
    printf '%s' "$hex" | xxd -r -p > "$tmp/expected"
    invoke format "$tmp/src" "$tmp/once"
    invoke format "$tmp/once" "$tmp/twice"
    cmp "$tmp/once" "$tmp/twice"
    invoke stage3 "$tmp/once" "$tmp/formatted"
    for stage in elnovarixc stage1 stage2 stage3; do
      image="$tmp/$stage$suffix"
      invoke "$stage" "$tmp/src" "$image"
      [[ $(wc -c < "$image") == 33280 ]]
      cmp -n 5120 "$bin/elnovarixc$suffix" "$image"
      cmp "$tmp/formatted" "$image"
      chmod +x "$image"
      status=0
      timeout 5 "$image" < "$tmp/input" > "$tmp/out" 2> "$tmp/err" || status=$?
      if [[ $status != "$code" || -s $tmp/err ]] || ! cmp "$tmp/expected" "$tmp/out"; then
        echo "$stage returned $status for $name, expected $code and exact output" >&2
        exit 1
      fi
    done
  done
}
run_cases '^[a-z]+$' < tests/seed-valid.txt
(( ${#seen[@]} >= 14 )) || { echo 'Incomplete successful seed corpus' >&2; exit 1; }
fixed=${#seen[@]}
run_cases '^fuzz-[0-9]+-[1-8]$' < "$tmp/generated"
generated=$(( ${#seen[@]} - fixed ))
(( generated == 8 )) || { echo 'Incomplete generated arithmetic suite' >&2; exit 1; }
for file in examples/*.eln; do
  id=${file##*/}
  [[ -n ${examples[${id%.eln}]+x} ]] || { echo "Missing oracle for $file" >&2; exit 1; }
done
if [[ ${ELN_COUNT_ONLY:-} == replay ]]; then echo "${#seen[@]} $seed $generated"; exit 0; fi
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "${#seen[@]}"; exit 0; fi
echo "Passed ${#seen[@]} seed programs across stages 0-3"
