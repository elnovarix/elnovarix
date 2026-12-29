#!/usr/bin/env bash
# Record five independent end-to-end trials with the local toolchain.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
bin=bin/linux
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
printf '321\n' > "$tmp/expected"
# Require silent success before passing any output to the next tool.
run_silent() {
  local status=0
  timeout 10 "$1" < "$2" > "$3" 2> "$tmp/err" || status=$?
  if (( status )) || [[ -s $tmp/err ]]; then
    echo "Trial $trial failed at ${1##*/} (exit $status)" >&2
    cat "$tmp/err" >&2
    if (( status )); then return "$status"; fi
    return 1
  fi
}
baseline=''
for trial in {1..5}; do
  start=${EPOCHREALTIME/./}
  run_silent "$bin/front" examples/digits.el "$tmp/ir"
  run_silent "$bin/stage3" "$tmp/ir" "$tmp/program"
  compile_us=$(( ${EPOCHREALTIME/./} - start ))
  bytes=$(wc -c < "$tmp/program")
  [[ $bytes == 33280 ]] || { echo "Invalid image size $bytes" >&2; exit 1; }
  cmp -n 5120 "$bin/elnovarixc" "$tmp/program"
  digest=$(sha256sum < "$tmp/program")
  digest=${digest%% *}
  [[ -z $baseline || $digest == "$baseline" ]] || { echo 'Image changed across trials' >&2; exit 1; }
  baseline=$digest
  chmod +x "$tmp/program"
  start=${EPOCHREALTIME/./}
  run_silent "$tmp/program" /dev/null "$tmp/out"
  run_us=$(( ${EPOCHREALTIME/./} - start ))
  (( compile_us >= 0 && run_us >= 0 )) || { echo 'Clock moved backwards' >&2; exit 1; }
  cmp "$tmp/expected" "$tmp/out"
  printf 'trial=%d compileUs=%d runUs=%d bytes=%d imageHash=%s\n' \
    "$trial" "$compile_us" "$run_us" "$bytes" "$digest"
done
