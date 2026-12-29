#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash build.sh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
for stage in elnovarixc stage1 stage2 stage3; do
  cc="bin/linux/$stage"
  "$cc" < compiler/front.eln > "$tmp/frontend"
  cmp bin/linux/front "$tmp/frontend"
  for file in examples/*.el examples/*.eln; do
    case "$file" in
      *.el) bin/linux/front < "$file" > "$tmp/ir"; bin/linux/verify < "$tmp/ir";;
      *.eln) cp "$file" "$tmp/ir";;
    esac
    "$cc" < "$tmp/ir" > "$tmp/program"
    chmod +x "$tmp/program"
    case "$file" in
      */letter.eln) printf 'A\n';;
      */count.eln) printf 'OK\n321\n';;
      */echo.eln) printf 'A\0B\n';;
      */squares.eln) printf '55\n';;
      */answer.el) printf 'OK\n';;
      */digits.el) printf '321\n';;
      *) exit 1;;
    esac > "$tmp/expected"
    printf 'A\0B\n' | timeout 5 "$tmp/program" > "$tmp/result"
    cmp "$tmp/expected" "$tmp/result"
  done
  for bad in ':m + ;' ':m 4294967296 ;' ':m 1 [ 1 ] 0 ;' ':m @m ;' ':m ) 0 ;' ':m 0'; do
    status=0
    "$cc" <<< "$bad" > "$tmp/out" 2> "$tmp/err" || status=$?
    [[ $status == 1 && ! -s $tmp/out ]]
    grep -q '^E001' "$tmp/err"
  done
  echo "Passed $stage"
done
status=0
bin/linux/front < tests/bad.el > "$tmp/out" 2> "$tmp/err" || status=$?
[[ $status == 1 && ! -s $tmp/out ]]
grep -q E101 "$tmp/err"
grep -q E103 "$tmp/err"

./elnovarix check examples/answer.el
./elnovarix build examples/answer.el "$tmp/answer"
[[ $("$tmp/answer") == OK ]]
[[ $(./elnovarix run examples/digits.el) == 321 ]]
./elnovarix format examples/digits.el > "$tmp/formatted.el"
./elnovarix format "$tmp/formatted.el" > "$tmp/repeated.el"
cmp "$tmp/formatted.el" "$tmp/repeated.el"
status=0
./elnovarix build examples/answer.el "$tmp/answer" || status=$?
[[ $status == 2 ]]
