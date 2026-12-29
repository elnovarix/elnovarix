#!/usr/bin/env bash
# Keep binary fixture input in files. Bash variables cannot preserve NUL.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
printf 'E001 invalid seed source\n' > "$tmp/generic"
count=0
location_pattern='^[0-9]+:[0-9]+ @[0-9]+$'
while IFS='|' read -r id location source || [[ -n $id ]]; do
  [[ $id == "$count" && $location =~ $location_pattern && -n $source ]] || {
    echo "Malformed seed rejection fixture $count" >&2
    exit 1
  }
  case "$source" in
    @empty) : ;;
    @budget) printf ':m '; printf '0 _ %.0s' {1..4700}; printf '0 ;' ;;
    @nesting) printf ':m '; printf '(%.0s' {1..4097}; printf '0 ;' ;;
    *) printf '%b' "$source" ;;
  esac > "$tmp/source"
  printf 'E001 %s\n' "$location" > "$tmp/located"
  for stage in elnovarixc stage1 stage2 stage3; do
    expected="$tmp/located"
    if [[ $stage == elnovarixc ]]; then expected="$tmp/generic"; fi
    status=0
    timeout 10 "$bin/$stage$suffix" < "$tmp/source" > "$tmp/out" 2> "$tmp/err" || status=$?
    if [[ $status != 1 || -s $tmp/out ]] || ! cmp "$expected" "$tmp/err"; then
      echo "$stage invalid-$id expected a clean rejection, got exit $status" >&2
      cat "$tmp/err" >&2
      exit 1
    fi
  done
  ((count+=1))
done < tests/seed-errors.txt
((count >= 31)) || { echo 'Incomplete seed rejection corpus' >&2; exit 1; }
if [[ ${ELN_COUNT_ONLY:-} == 1 ]]; then echo "$count"; exit 0; fi
echo "Matched $count seed rejections across stages 0-3"
