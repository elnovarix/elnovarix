#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ${1:-} != --skip-build ]]; then bash build.sh; fi
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# Optional binary paths allow running the same checks against a Windows build.
bin=${2:-bin/linux}
suffix=${3:-}
count_cases() {
  local count
  count=$(ELN_COUNT_ONLY=1 bash "$@") || return 1
  [[ $count =~ ^[1-9][0-9]{0,7}$ ]] || { echo "Invalid count from $1" >&2; return 1; }
  echo "$1 passed $count cases" >&2
  echo "$count"
}
ir=$(count_cases tests/ir.sh "$bin/verify$suffix")
corpus=$(count_cases tests/seed-corpus.sh "$bin" "$suffix")
seed_errors=$(count_cases tests/seed-errors.sh "$bin" "$suffix")
replay=$(ELN_COUNT_ONLY=replay bash tests/seed-valid.sh "$bin" "$suffix")
[[ $replay =~ ^([1-9][0-9]{0,7})\ ([1-9][0-9]{0,8})\ (8)$ ]] || { echo 'Invalid arithmetic summary' >&2; exit 1; }
read -r seed_valid fuzz_seed generated <<< "$replay"
echo "tests/seed-valid.sh passed $seed_valid cases including $generated generated with seed $fuzz_seed" >&2
bash tests/lexer.sh "$bin" "$suffix"
front_errors=$(count_cases tests/front-errors.sh "$bin/front$suffix")
front_valid=$(count_cases tests/front-valid.sh "$bin" "$suffix")
bash tests/readme.sh "$bin" "$suffix"
for stage in elnovarixc stage1 stage2 stage3; do
  cc="$bin/$stage$suffix"
  "$cc" < compiler/front.eln > "$tmp/frontend"
  cmp "$bin/front$suffix" "$tmp/frontend"
  echo "Passed $stage" >&2
done
status=0
"$bin/front$suffix" < tests/bad.el > "$tmp/out" 2> "$tmp/err" || status=$?
[[ $status == 1 && ! -s $tmp/out ]]
grep -q E101 "$tmp/err"
grep -q E103 "$tmp/err"

if [[ ${1:-} != --skip-build ]]; then
  bash tests/image-contract.sh
  bash tests/cli.sh
  bash tests/package-execution.sh
else
  echo "$((corpus + seed_errors + seed_valid)) $((front_errors + front_valid)) $ir $fuzz_seed $generated"
fi
