#!/usr/bin/env bash
# Synthetic compiler tests only. Never report these timings as native measurements.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/benchmarks" "$tmp/bin/linux" "$tmp/examples"
cp benchmarks/measure.sh "$tmp/benchmarks/"
cd "$tmp"
printf 'sample\n' > examples/digits.el
cat > bin/linux/front <<'SCRIPT'
#!/usr/bin/env bash
if [[ $mode == front ]]; then echo 'front diagnostic' >&2; fi
cat
SCRIPT
cat > bin/linux/stage3 <<'SCRIPT'
#!/usr/bin/env bash
set -eu
if [[ $mode == stage3 ]]; then echo 'stage3 diagnostic' >&2; fi
if [[ $mode == failed ]]; then echo 'compiler stopped' >&2; exit 7; fi
cat bin/linux/elnovarixc
if [[ $mode == unstable && -e marker ]]; then
  printf 'x'
else
  printf ' '
fi
touch marker
SCRIPT
# Pad a harmless shell script to the image length expected by the harness.
printf '#!/usr/bin/env bash\ntouch executed\nprintf "321\\\\n"\n#' > bin/linux/elnovarixc
printf '%*s' "$((33279 - $(wc -c < bin/linux/elnovarixc)))" '' >> bin/linux/elnovarixc
chmod +x bin/linux/front bin/linux/stage3
for producer in front stage3; do
  status=0
  mode=$producer bash benchmarks/measure.sh > report 2> error || status=$?
  [[ $status == 1 && ! -s report && ! -e executed ]] || {
    echo "Expected immediate rejection of $producer diagnostics" >&2
    exit 1
  }
  grep -Fxq "$producer diagnostic" error
  if [[ $producer == front && -e marker ]]; then exit 1; fi
done
status=0
mode=failed bash benchmarks/measure.sh > report 2> error || status=$?
[[ $status == 7 && ! -s report ]]
grep -Fxq 'compiler stopped' error
mode=stable bash benchmarks/measure.sh > report
[[ $(grep -Ec '^trial=[1-5] compileUs=[0-9]+ runUs=[0-9]+ bytes=33280 imageHash=[a-f0-9]{64}$' report) == 5 ]]
rm marker
if mode=unstable bash benchmarks/measure.sh > report 2> error; then exit 1; fi
grep -q 'Image changed across trials' error
sed -i 's/321/123/' bin/linux/elnovarixc
if mode=stable bash benchmarks/measure.sh > report 2> error; then exit 1; fi
[[ $(grep -c '^trial=' report || true) == 0 ]]
echo 'Benchmark contract passed'
