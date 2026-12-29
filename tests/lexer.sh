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

# Use files for binary input so NUL bytes survive.
declare -A seen=()
while IFS= read -r row || [[ -n $row ]]; do
  [[ $row =~ ^([a-z]+)\ (([0-9A-F]{2})+)$ ]] || { echo "Invalid lexer fixture $row" >&2; exit 1; }
  name=${BASH_REMATCH[1]}
  [[ -z ${seen[$name]+x} ]] || { echo "Duplicate lexer fixture $name" >&2; exit 1; }
  seen[$name]=1
  printf '%s' "${BASH_REMATCH[2]}" | xxd -r -p > "$tmp/invalid"
  status=0
  timeout 10 "$image" < "$tmp/invalid" > "$tmp/out" 2> "$tmp/tokens" || status=$?
  if [[ $status != 1 || -s $tmp/out || -s $tmp/tokens ]]; then
    echo "Lexer must reject $name with exit 1 and empty streams" >&2
    exit 1
  fi
done < tests/lexer-invalid.txt
(( ${#seen[@]} >= 5 )) || { echo 'Incomplete lexer rejection corpus' >&2; exit 1; }
