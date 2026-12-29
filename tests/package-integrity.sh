#!/usr/bin/env bash
# Check the known fixture in dependency order. Never take paths from the lock.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/package"
for file in elnovarix.json numbers.el main.el elnovarix.lock; do
  if [[ ! -f $file || -L $file || $(wc -c < "$file") -gt 8192 ]]; then
    echo "Missing or invalid package file: $file" >&2
    exit 1
  fi
  if [[ $(tr -d '\001-\177' < "$file" | wc -c) -ne 0 ]]; then
    echo "Expected non-NUL ASCII: $file" >&2
    exit 1
  fi
done
# Normalize CRLF pairs only. Preserve lone CR bytes and the final newline.
normalize() { sed -z 's/\r\n/\n/g' "$1"; }
expected=''
for file in elnovarix.json numbers.el main.el; do
  digest=$(normalize "$file" | sha256sum)
  digest=${digest%% *}
  expected+="${digest^^}  $file"$'\n'
done
if ! normalize elnovarix.lock | cmp -s - <(printf '%s' "$expected"); then
  echo 'Package fixture integrity mismatch' >&2
  exit 1
fi
assemble() {
  normalize numbers.el
  printf '\n'
  normalize main.el
}
if [[ ${1:-} == --emit-unit ]]; then
  assemble
else
  assemble | cmp - ../package-unit.txt
  echo 'Verified the manifest, source digests and assembled package bytes'
fi
