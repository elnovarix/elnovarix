#!/usr/bin/env bash
# Check lowering, formatter stability and execution on a single native target.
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
while IFS='|' read -r name code stdout source || [[ -n $name ]]; do
  [[ $name =~ ^[a-z]+$ && $code =~ ^(0|[1-9][0-9]?)$ && -n $source && -z ${seen[$name]+x} ]] || {
    echo "Invalid frontend fixture $name" >&2
    exit 1
  }
  seen[$name]=1
  if [[ $source == @example ]]; then
    examples[$name]=1
    cp "examples/$name.el" "$tmp/src"
  else
    source=${source//\\r/$'\r'}
    printf '%s' "${source//\\n/$'\n'}" > "$tmp/src"
  fi
  printf '%s' "${stdout//\\n/$'\n'}" > "$tmp/expected"
  invoke front "$tmp/src" "$tmp/ir"
  invoke verify "$tmp/ir" "$tmp/empty"
  [[ ! -s $tmp/empty ]]
  invoke format-checked "$tmp/src" "$tmp/once"
  invoke format-checked "$tmp/once" "$tmp/twice"
  cmp "$tmp/once" "$tmp/twice"
  invoke front "$tmp/once" "$tmp/after"
  cmp "$tmp/ir" "$tmp/after"
  for stage in elnovarixc stage1 stage2 stage3; do
    image="$tmp/$stage$suffix"
    invoke "$stage" "$tmp/ir" "$image"
    [[ $(wc -c < "$image") == 33280 ]]
    cmp -n 5120 "$bin/elnovarixc$suffix" "$image"
    if [[ $stage != elnovarixc ]]; then cmp "$tmp/elnovarixc$suffix" "$image"; fi
    chmod +x "$image"
    status=0
    timeout 5 "$image" </dev/null > "$tmp/out" 2> "$tmp/err" || status=$?
    if [[ $status != "$code" || -s $tmp/err ]] || ! cmp "$tmp/expected" "$tmp/out"; then
      echo "$stage returned $status for $name, expected $code and exact output" >&2
      exit 1
    fi
  done
done < tests/front-valid.txt
(( ${#seen[@]} >= 8 )) || { echo 'Incomplete successful frontend corpus' >&2; exit 1; }
for file in examples/*.el; do
  id=${file##*/}
  [[ -n ${examples[${id%.el}]+x} ]] || { echo "Missing oracle for $file" >&2; exit 1; }
done
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "${#seen[@]}"; exit 0; fi
echo "Passed ${#seen[@]} checked programs across stages 0-3"
