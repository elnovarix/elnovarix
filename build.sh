#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
[[ $(uname -sm) == 'Linux x86_64' ]] || { echo 'Linux x86-64 required' >&2; exit 2; }
mkdir -p bin/linux
xxd -r -p bootstrap/linux-x64/seed.hex > bin/linux/elnovarixc
(cd bin/linux && sha256sum -c ../../bootstrap/linux-x64/seed.sha256)
chmod +x bin/linux/elnovarixc
compiler=bin/linux/elnovarixc
for i in 1 2 3; do
  "$compiler" < compiler/seed.eln > "bin/linux/stage$i"
  compiler="bin/linux/stage$i"
  chmod +x "$compiler"
done
cmp bin/linux/stage1 bin/linux/stage2
cmp bin/linux/stage2 bin/linux/stage3
sha256sum bin/linux/stage?
for item in compiler/front compiler/verify tools/format tools/format-checked; do
  "$compiler" < "$item.eln" > "bin/linux/${item##*/}"
  chmod +x "bin/linux/${item##*/}"
done
