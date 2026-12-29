#!/usr/bin/env bash
# Use the frontend's decimal diagnostic writer to inspect the token table.
set -euo pipefail
cd "$(dirname "$0")/.."
bin=${1:-bin/linux}
suffix=${2:-}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
[[ $(grep -cx ':m' compiler/front.eln) == 1 ]]
sed '/^:m$/,$d' compiler/front.eln > "$tmp/source"
cat tests/lexer-main.eln >> "$tmp/source"
image="$tmp/lexer$suffix"
timeout 10 "$bin/stage3$suffix" < "$tmp/source" > "$image" 2> "$tmp/err"
[[ ! -s $tmp/err && $(wc -c < "$image") == 33280 ]]
cmp -n 5120 "$bin/elnovarixc$suffix" "$image"
chmod +x "$image"
check_tokens() {
  timeout 10 "$image" < "$1" > "$tmp/out" 2> "$tmp/tokens"
  [[ ! -s $tmp/out ]]
  cmp "$2" "$tmp/tokens"
}
check_tokens tests/lexer-input.txt tests/lexer-expected.txt
sed 's/$/\r/' tests/lexer-input.txt > "$tmp/crlf"
check_tokens "$tmp/crlf" tests/lexer-crlf-expected.txt
