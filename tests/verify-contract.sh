#!/usr/bin/env bash
# Check the wrapper independently of native code generation.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/tools" "$tmp/tests" "$tmp/benchmarks"
cp elnovarix "$tmp/"
cp tools/verify-all.sh "$tmp/tools/"
cp tests/docs.sh tests/package-unit.txt tests/package-integrity.sh "$tmp/tests/"
cp -R tests/package "$tmp/tests/"
original_package="$PWD/tests/package"
cd "$tmp"
mkdir docs
for id in {1..79}; do printf '| %s | Test |\n' "$id"; done > docs/status.md
printf '[Valid](docs/status.md) [External](https://example.org)\n' > README.md
cat > build.sh <<'BUILD'
set -eu
mkdir -p bin/linux
printf seed > bin/linux/elnovarixc
for i in 1 2 3; do printf stage > "bin/linux/stage$i"; done
BUILD
printf 'echo 17 3 2 42 8\n' > tests/linux.sh
mkdir -p bootstrap/linux-x64
touch bootstrap/linux-x64/seed.hex
printf 'exit 8\n' > tests/image-contract.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 ]]
grep -q '"cli":{"status":"blocked","detail":"Missing tests/cli.sh"' report
grep -q '"ok":false' report
grep -q '"docs":{"status":"passed"' report
grep -q '"benchmarks":{"status":"blocked","detail":"Missing benchmarks/measure.sh"' report
cat > valid-benchmark <<'SCRIPT'
for i in {1..5}; do
  printf 'trial=%d compileUs=%d runUs=%d bytes=33280 imageHash=%064d\n' "$i" "$i" "$((i-1))" 1
done
SCRIPT
cp valid-benchmark benchmarks/measure.sh
grep -q '"imageContract":{"status":"blocked","detail":"Missing or unreadable bootstrap/linux-x64/seed.sha256"' report
touch bootstrap/linux-x64/seed.sha256
printf 'exit 0\n' > tests/cli.sh
printf 'exit 0\n' > tests/package-execution.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 ]]
grep -q '"imageContract":{"status":"failed","detail":"Exit 8"' report
grep -q '"bootstrap":{"status":"passed"' report
grep -q '"ok":false' report
printf 'exit 0\n' > tests/image-contract.sh
bash elnovarix verify --all --json > report
seed=$(printf seed | sha256sum)
stage=$(printf stage | sha256sum)
seed=${seed%% *}
stage=${stage%% *}
grep -Fq "\"sha256\":{\"seed\":\"$seed\",\"stage1\":\"$stage\",\"stage2\":\"$stage\",\"stage3\":\"$stage\"}" report
bash elnovarix verify --all > human
grep -Fq "SHA-256 seed=$seed stages1-3=$stage" human
grep -q '"ok":true' report
grep -Fq '"editor":{"status":"skipped","detail":"External integration in elnovarix/vscode-elnovarix"}' report
grep -Fq '"setupAction":{"status":"skipped","detail":"External integration in elnovarix/setup-elnovarix"}' report
grep -Fq '"measurements":{"trialCount":5,"unit":"us","compile":[1,2,3,4,5],"run":[0,1,2,3,4],"bytes":33280,"imageHash":"' report
grep -Fq '[passed] benchmarks  5 trials in us. Compile [1,2,3,4,5] Run [0,1,2,3,4]' human
grep -q '"packageIntegrity":{"status":"passed"' report
grep -q '"packages":{"status":"skipped"' report
grep -q '"packageExecution":{"status":"passed"' report
grep -Fq '"counts":{"seed":17,"frontend":3,"rejectedIR":2}' report
grep -Fq '"fuzz":{"seed":42,"generated":8}' report
grep -Fq '[passed] conformance  17 seed and 3 frontend cases passed. Rejected 2 invalid IR cases. Arithmetic seed 42 generated 8 cases' human
for script in 'echo 17 3 2 0 8' 'echo 17 3 2 42 7' 'echo 17 3 0 42 8' 'echo malformed' 'echo 17 3 2 42 8; exit 7'; do
  printf '%s\n' "$script" > tests/linux.sh
  status=0
  bash elnovarix verify --all --json > report || status=$?
  [[ $status == 1 ]]
  grep -Fq '"conformance":{"status":"failed"' report
  if grep -Eq '"(counts|fuzz)"' report; then exit 1; fi
done
printf 'echo 17 3 2 42 8\n' > tests/linux.sh
printf 'touch unexpected\nexit 5\n' > tests/package-execution.sh
expect_integrity_failure() {
  local code=0
  bash elnovarix verify --all --json > report 2> errors || code=$?
  [[ $code == 1 ]]
  grep -q '"packageIntegrity":{"status":"failed"' report
  grep -q '"packageExecution":{"status":"blocked"' report
  [[ ! -e unexpected ]]
  grep -q '"ok":false' report
}
cp tests/package/elnovarix.lock original.lock
printf '# local edit\n' >> tests/package/numbers.el
expect_integrity_failure
cp "$original_package/numbers.el" tests/package/numbers.el
sed '1d' original.lock > tests/package/elnovarix.lock
expect_integrity_failure
sed 's/main.el/..\/escape.el/' original.lock > tests/package/elnovarix.lock
expect_integrity_failure
cp original.lock tests/package/elnovarix.lock
for ending in lf crlf; do
  for file in tests/package/*; do
    sed -zi 's/\r\n/\n/g' "$file"
    if [[ $ending == crlf ]]; then sed -zi 's/\n/\r\n/g' "$file"; fi
  done
  bash tests/package-integrity.sh --emit-unit | cmp - tests/package-unit.txt
done
bash tests/package-integrity.sh
printf 'exit 5\n' > tests/package-execution.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 ]]
grep -q '"packageExecution":{"status":"failed","detail":"Exit 5"' report
grep -q '"ok":false' report
printf 'exit 0\n' > tests/package-execution.sh
for edit in 's/compileUs/compileMs/' 's/1..5/1..4/' 's/ 1$/ "$i"/' 'd'; do
  sed "$edit" valid-benchmark > benchmarks/measure.sh
  status=0
  bash elnovarix verify --all --json > report || status=$?
  [[ $status == 1 ]]
  grep -Fq '"benchmarks":{"status":"failed","detail":"Invalid benchmark measurements"' report
  if grep -Fq '"measurements":' report; then exit 1; fi
done
cp valid-benchmark benchmarks/measure.sh
printf 'exit 7\n' >> benchmarks/measure.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 ]]
grep -q '"benchmarks":{"status":"failed","detail":"Exit 7"' report
if grep -Fq '"measurements":' report; then exit 1; fi
grep -q '"ok":false' report
cp valid-benchmark benchmarks/measure.sh
expect_docs_failure() {
  local code=0
  bash elnovarix verify --all --json > report 2> errors || code=$?
  [[ $code == 1 ]]
  grep -q '"docs":{"status":"failed"' report
  grep -q '"bootstrap":{"status":"passed"' report
  grep -q '"ok":false' report
}
printf '[Valid](docs/status.md) [Broken](missing.md)\n' > README.md
expect_docs_failure
printf '\xff' > README.md
expect_docs_failure
printf 'Valid\n' > README.md
cp docs/status.md ledger
sed 's/^| 79 |/| 78 |/' ledger > docs/status.md
expect_docs_failure
cp ledger docs/status.md
printf 'touch unexpected\n' > tests/linux.sh
printf 'printf divergent > bin/linux/stage2\n' >> build.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 && ! -e unexpected ]]
grep -Fq '"bootstrap":{"status":"failed","detail":"Missing or inconsistent bootstrap digests"' report
if grep -q '"sha256"' report; then exit 1; fi
# Leave converged files on disk and verify a failed build cannot reuse them.
cp bin/linux/stage1 bin/linux/stage2
printf 'exit 9\n' > build.sh
status=0
bash elnovarix verify --all --json > report || status=$?
[[ $status == 1 && ! -e unexpected ]]
grep -q '"bootstrap":{"status":"failed","detail":"Exit 9"' report
if grep -q '"sha256"' report; then exit 1; fi
grep -q '"packageIntegrity":{"status":"passed"' report
grep -q '"imageContract":{"status":"passed"' report
grep -q '"packageExecution":{"status":"blocked"' report
grep -q '"conformance":{"status":"blocked"' report
grep -q '"benchmarks":{"status":"blocked"' report
# Compare every check on the same failed bootstrap, including the skipped resolver.
human_status=0
bash elnovarix verify --all > human || human_status=$?
[[ $human_status == "$status" && ! -e unexpected ]]
grep -q '"ok":false' report
checks=(docs packageIntegrity imageContract environment bootstrap conformance cli benchmarks packageExecution packages editor setupAction)
[[ $(wc -l < human) == "${#checks[@]}" ]]
[[ $(grep -o '"status":' report | wc -l) == "${#checks[@]}" ]]
for name in "${checks[@]}"; do
  case $name in
    docs|packageIntegrity|imageContract|environment) expected=passed ;;
    bootstrap) expected=failed ;;
    packages|editor|setupAction) expected=skipped ;;
    *) expected=blocked ;;
  esac
  grep -Fq "\"$name\":{\"status\":\"$expected\"," report
  grep -Eq "^\\[$expected\\] $name  " human
done
# Simulate host labels only inside the disposable driver fixture.
(
  uname() { printf '%s\n' "$fixture_host"; }
  export -f uname
  export fixture_host
  printf 'touch unexpected\n' > build.sh
  for fixture_host in 'Linux aarch64' 'Darwin arm64' 'FreeBSD amd64' 'Bad"host x86_64'; do
    observed=$fixture_host
    [[ $fixture_host != *'"'* ]] || observed=unknown
    status=0
    bash elnovarix verify --all --json > report || status=$?
    [[ $status == 1 && ! -e unexpected ]]
    grep -Fq '"target":"linux-x64"' report
    grep -Fq "\"environment\":{\"status\":\"blocked\",\"detail\":\"Observed $observed. Requires Linux x86_64\"}" report
    grep -Fq '"bootstrap":{"status":"blocked"' report
    grep -Fq '"ok":false' report
  done
)
status=0
bash elnovarix verify --unknown || status=$?
[[ $status == 2 ]]
echo 'Linux verification failure paths passed'
