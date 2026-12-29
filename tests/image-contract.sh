#!/usr/bin/env bash
# Exercise the Linux driver without executing an ELF image.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin/linux"
cp elnovarix "$tmp/"
cp bootstrap/linux-x64/seed.sha256 "$tmp/bin/linux/"
xxd -r -p bootstrap/linux-x64/seed.hex > "$tmp/bin/linux/elnovarixc"
(
  cd "$tmp/bin/linux"
  sha256sum -c seed.sha256
)
cd "$tmp"
printf ':m 0 ;\n' > sample.eln
printf '#!/usr/bin/env bash\ncat candidate\n' > bin/linux/stage3
chmod +x bin/linux/stage3
seed=bin/linux/elnovarixc
cp "$seed" candidate
bash elnovarix check sample.eln
# The payload may differ starting at byte offset 5120.
head -c 5120 "$seed" > candidate
head -c 28160 /dev/zero >> candidate
bash elnovarix check sample.eln

expect_rejection() {
  local status=0
  bash elnovarix build sample.eln output > stdout 2> stderr || status=$?
  if [[ $status != 2 || -e output || -s stdout ]] ||
     ! grep -Fxq 'Invalid compiler output size or seed prefix' stderr; then
    echo "Unexpected driver result for $1 (status $status)" >&2
    exit 1
  fi
}
head -c 33279 "$seed" > candidate
expect_rejection truncated
cp "$seed" candidate
printf '\0' >> candidate
expect_rejection oversized
cp "$seed" candidate
printf '\0' | dd of=candidate conv=notrunc status=none
expect_rejection magic
head -c 5119 "$seed" > candidate
last=$(od -An -tu1 -j5119 -N1 "$seed")
printf '%b' "\\$(printf '%03o' "$((last ^ 1))")" >> candidate
tail -c +5121 "$seed" >> candidate
expect_rejection prefix
echo 'Passed Linux driver image checks with simulated compiler output'
