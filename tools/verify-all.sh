#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
json=false
if [[ ${1:-} == --json ]]; then json=true; fi
ok=true
separator=''
record() {
  case "$2" in failed|blocked) ok=false;; esac
  if $json; then
    # Dynamic host labels are restricted to safe ASCII below.
    # Child output stays on stderr, including terminal control characters.
    printf '%s"%s":{"status":"%s","detail":"%s"' "$separator" "$1" "$2" "$3"
    if [[ $1 == bootstrap && $2 == passed ]]; then
      printf ',"sha256":{"seed":"%s","stage1":"%s","stage2":"%s","stage3":"%s"}' "$4" "$5" "$5" "$5"
    elif [[ $1 == conformance && $2 == passed ]]; then
      printf ',"counts":{"seed":%s,"frontend":%s,"rejectedIR":%s}' "$4" "$5" "$6"
      printf ',"fuzz":{"seed":%s,"generated":%s}' "$7" "$8"
    elif [[ $1 == benchmarks && $2 == passed ]]; then
      printf ',"measurements":{"trialCount":5,"unit":"us","compile":[%s],"run":[%s],"bytes":33280,"imageHash":"%s"}' "$4" "$5" "$6"
    fi
    printf '}'
    separator=,
  else
    printf '[%s] %s  %s' "$2" "$1" "$3"
    if [[ $1 == bootstrap && $2 == passed ]]; then printf '  SHA-256 seed=%s stages1-3=%s' "$4" "$5"; fi
    printf '\n'
  fi
}
# Read only the four named outputs after a successful build.
report_bootstrap() {
  local hashes line
  local -a digests=()
  hashes=$(sha256sum bin/linux/{elnovarixc,stage1,stage2,stage3}) || return 1
  while read -r line _; do
    [[ $line =~ ^[0-9a-f]{64}$ ]] || return 1
    digests+=("$line")
  done <<< "$hashes"
  [[ ${#digests[@]} == 4 && ${digests[1]} == "${digests[2]}" && ${digests[2]} == "${digests[3]}" ]] || return 1
  record bootstrap passed build.sh "${digests[0]}" "${digests[1]}"
}
# Accept exactly five ordered rows before emitting any measurements.
report_benchmarks() {
  local LC_ALL=C line digest='' trial=0
  local -a compile=() run=()
  local pattern='^trial=([1-5]) compileUs=(0|[1-9][0-9]{0,11}) runUs=(0|[1-9][0-9]{0,11}) bytes=33280 imageHash=([a-f0-9]{64})$'
  while IFS= read -r line; do
    ((trial+=1))
    [[ $line =~ $pattern ]] || return 1
    [[ ${BASH_REMATCH[1]} == "$trial" ]] || return 1
    compile+=("${BASH_REMATCH[2]}")
    run+=("${BASH_REMATCH[3]}")
    [[ -z $digest || $digest == "${BASH_REMATCH[4]}" ]] || return 1
    digest=${BASH_REMATCH[4]}
  done <<< "$1"
  (( trial == 5 )) || return 1
  local IFS=,
  record benchmarks passed "5 trials in us. Compile [${compile[*]}] Run [${run[*]}]" "${compile[*]}" "${run[*]}" "$digest"
}
run_check() {
  local name=$1 file=$2 code=0
  shift 2
  if [[ ! -f $file ]]; then
    record "$name" blocked "Missing $file"
    return 1
  fi
  local summary=''
  if [[ $name == conformance || $name == benchmarks ]]; then
    summary=$(bash "$file" "$@") || code=$?
  else
    bash "$file" "$@" >&2 || code=$?
  fi
  if (( code )); then
    record "$name" failed "Exit $code"
    return 1
  fi
  if [[ $name == conformance ]]; then
    if [[ ! $summary =~ ^([1-9][0-9]{0,8})\ ([1-9][0-9]{0,8})\ ([1-9][0-9]{0,8})\ ([1-9][0-9]{0,8})\ (8)$ ]]; then
      record conformance failed 'Invalid conformance counts'
      return 1
    fi
    local seed=${BASH_REMATCH[1]} front=${BASH_REMATCH[2]} ir=${BASH_REMATCH[3]}
    local fuzz_seed=${BASH_REMATCH[4]} generated=${BASH_REMATCH[5]}
    if (( generated > seed )); then
      record conformance failed 'Invalid arithmetic replay metadata'
      return 1
    fi
    record conformance passed "$seed seed and $front frontend cases passed. Rejected $ir invalid IR cases. Arithmetic seed $fuzz_seed generated $generated cases" "$seed" "$front" "$ir" "$fuzz_seed" "$generated"
  elif [[ $name == benchmarks ]]; then
    if ! report_benchmarks "$summary"; then
      record benchmarks failed 'Invalid benchmark measurements'
      return 1
    fi
  elif [[ $name == bootstrap ]]; then
    if ! report_bootstrap; then
      record bootstrap failed 'Missing or inconsistent bootstrap digests'
      return 1
    fi
  else
    record "$name" passed "$file"
  fi
}
if $json; then printf '{"schema":1,"target":"linux-x64","checks":{'; fi
host=$(uname -sm 2>/dev/null) || host=unknown
# Accept two bounded tokens only. Never interpolate arbitrary uname output into JSON.
valid_host() {
  local LC_ALL=C
  [[ $1 =~ ^[A-Za-z0-9._+-]{1,80}\ [A-Za-z0-9._+-]{1,40}$ ]]
}
valid_host "$host" || host=unknown
missing=()
for tool in bash xxd sha256sum cmp timeout grep mktemp; do
  command -v "$tool" >/dev/null || missing+=("$tool")
done
# Documentation is independent of the host ABI and of generated executables.
if command -v iconv >/dev/null; then
  run_check docs tests/docs.sh || :
else
  record docs blocked 'Missing iconv'
fi
# Check the source fixture even on hosts that cannot execute Linux images.
integrity=false
if command -v sha256sum >/dev/null && command -v sed >/dev/null &&
   command -v cmp >/dev/null && command -v tr >/dev/null && command -v wc >/dev/null; then
  if run_check packageIntegrity tests/package-integrity.sh; then integrity=true; fi
else
  record packageIntegrity blocked 'Requires GNU sed, sha256sum, cmp, tr and wc'
fi
# Only the shell driver runs here. The ELF seed is data for the fixture.
check_image_contract() {
  local tool file
  for tool in bash cat chmod cmp cp dd dirname env grep head mkdir mktemp od rm sha256sum tail wc xxd; do
    if ! command -v "$tool" >/dev/null; then
      record imageContract blocked "Missing $tool"
      return
    fi
  done
  for file in bootstrap/linux-x64/seed.hex bootstrap/linux-x64/seed.sha256; do
    if [[ ! -r $file ]]; then
      record imageContract blocked "Missing or unreadable $file"
      return
    fi
  done
  run_check imageContract tests/image-contract.sh || :
}
check_image_contract
built=false
reason=''
if [[ $host != 'Linux x86_64' ]]; then
  reason="Requires Linux x86_64"
elif (( ${#missing[@]} )); then
  reason="Missing ${missing[*]}"
fi
if [[ -z $reason ]]; then
  record environment passed "Observed $host"
  if run_check bootstrap build.sh; then built=true; fi
else
  record environment blocked "Observed $host. $reason"
  record bootstrap blocked 'Environment unavailable'
fi
if $built; then
  run_check conformance tests/linux.sh --skip-build || :
  run_check cli tests/cli.sh || :
  if [[ -v EPOCHREALTIME ]]; then
    run_check benchmarks benchmarks/measure.sh || :
  else
    record benchmarks blocked 'Bash 5 or newer required for timing'
  fi
else
  record conformance blocked 'Requires a successful bootstrap'
  record cli blocked 'Requires a successful bootstrap'
  record benchmarks blocked 'Requires a successful bootstrap'
fi
if ! $built; then
  record packageExecution blocked 'Requires a successful bootstrap'
elif ! $integrity; then
  record packageExecution blocked 'Requires a verified package fixture'
else
  run_check packageExecution tests/package-execution.sh || :
fi
record packages skipped 'General resolver is Windows only'
record editor skipped 'External integration in elnovarix/vscode-elnovarix'
record setupAction skipped 'External integration in elnovarix/setup-elnovarix'
if $json; then printf '},"ok":%s}\n' "$ok"; fi
$ok
