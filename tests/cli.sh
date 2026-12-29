#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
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
