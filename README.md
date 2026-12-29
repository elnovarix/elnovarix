<img src=".github/assets/elnovarix-org.png" width="92" alt="Elnovarix emblem">

# Elnovarix

An experimental language with a byte-auditable x86-64 bootstrap. The seed compiler compiles its own source. A second frontend adds lexical scope, checked mutation, conditions and infix expressions. The native backend emits Windows x64 PE and Linux x86-64 ELF executables.

```el
fn main() {
  let total = 6 * 7;
  if total = 42 {
    put 79;
    put 75;
    put 10;
  }
  ret 0;
}
```

This prints `OK` and a newline. Both conformance suites compile and run the README example separately from the reported fixture counts. After building, run `./tests/readme.ps1` in PowerShell, `bash tests/readme.sh` on Linux or `bash tests/readme.sh bin .exe` in Git Bash on Windows to check the example alone. Both scripts verify the IR before compilation and require zero exit codes, empty diagnostics and exact output bytes. From this directory use Windows x64 and PowerShell 7.4 or newer. Review the [trust assumptions](docs/internals/bootstrap.md) before running code. A host enforcing mandatory image relocation can reject this development target with error 623. Keep protection settings unchanged.

```powershell
./build.ps1
./elnovarix.ps1 run examples/answer.el
./elnovarix.ps1 check examples/digits.el
./elnovarix.ps1 build examples/digits.el bin/digits.exe
./bin/digits.exe
./elnovarix.ps1 verify --all
```

The build command creates a new file and refuses to replace an existing one. The example prints 321. Use `./elnovarix.ps1 version`, `./elnovarix.ps1 test nested`, `./elnovarix.ps1 format examples/count.eln` or `./elnovarix.ps1 check tests/bad.el -Json`. Formatting supports both .el and .eln and writes canonical text to stdout. JSON diagnostics are one object per stderr line. Success returns 0, rejected source 1, driver usage or I/O error 2. Run forwards the program's exit status. Test failures throw. The driver and test harness are optional PowerShell tools.

Read the [tutorial](docs/book/start.md), [language reference](docs/specification/0.1.md), [architecture](docs/internals/compiler.md), [project charter](docs/charter.md), [evidence and roadmap](docs/status.md) and [contribution guide](CONTRIBUTING.md). The optional Windows driver supports [offline local packages](docs/specification/packages.md). There is no general heap, networking or stable ABI. Only execute trusted source.

## Verify this checkout

Run `./elnovarix.ps1 verify --all` on Windows or `./elnovarix verify --all` on Linux. Each command rebuilds once before using the generated programs. Add `--json` to print one schema 1 object with `target`, `ok` and a `checks` map. Each entry has a status and detail. In Bash, `target` stays `linux-x64` while `checks.environment.detail` reports the OS and architecture from `uname -sm`. Unavailable or malformed labels appear as `unknown`. PowerShell keeps `windows-x64` as its target and reports the OS description, OS architecture, current process architecture and PowerShell version even when a prerequisite is missing. Host observations alone cannot distinguish native execution from emulation. Linux uses iconv for UTF-8 validation and forwards the underlying logs to stderr. Documentation checks run even when the native build is blocked. Windows includes them in the detail field.

| Check | Windows x64 | Linux x86-64 |
|---|---|---|
| Environment, seed recovery and stage comparison | Required | Required |
| Conformance, IR rejection, examples and CLI | Required | Required |
| Executable layout | Part of conformance | Independent `imageContract` |
| Documentation and roadmap | Required | Required |
| Digits benchmark | Required | Required |
| Package fixture integrity | Required | Required |
| Demo package execution | Included in packages | Required (`packageExecution`) |
| General package resolution | Required | Skipped |
| Editor (`editor`) | Skipped | Skipped |
| Installation action (`setupAction`) | Skipped | Skipped |

After a successful bootstrap on either driver, `checks.bootstrap.sha256` contains lowercase hexadecimal digests for `seed`, `stage1`, `stage2` and `stage3`. The text report shows the seed and the common stage digest. Missing outputs or unequal stage digests fail bootstrap and block dependent suites. Failed and blocked bootstraps omit the digest object even when earlier binaries remain on disk.

Both drivers report `checks.conformance.counts` after a successful suite. The `seed` and `frontend` fields count completed cases once per input across compiler stages. The separate `rejectedIR` field counts malformed IR inputs rejected as expected. Failed and blocked runs omit counts. Both drivers use the current test process output independently of any saved results. Bash rejects malformed or zero counts and emits the summary only after all conformance checks finish. To exercise the Bash suite against an existing Windows build, run `bash tests/linux.sh --skip-build bin .exe` in Git Bash. This runs Windows binaries and provides no evidence of Linux execution.

For the same check results, the text and JSON reports must agree on each check name, status and the overall exit code. Exit 0 means all required checks passed on this target. Exit 1 means a required check failed or was blocked. Missing scripts are blocked. A failed bootstrap blocks dependent checks even if old executables exist. Invalid arguments return 2. Skipped checks are outside the target's current suite. This report covers the local checkout only. The editor and installation action entries identify their separate repositories. Local verification neither contacts those repositories nor reports their CI results.

The Linux CLI checks that compiler output is 33,280 bytes and shares the first 5,120 bytes with the recovered seed before using the image. A mismatch returns status 2. Bash verification reports `imageContract` even when native bootstrap is blocked. Missing tools or seed files block the check. A digest mismatch or an unexpected driver result fails it. Run `bash tests/image-contract.sh` with Git Bash or GNU/Linux to test the driver with simulated compiler output. This checks the image layout only. It cannot verify the generated instructions or establish native Linux support.

[Successful seed programs](tests/seed-valid.txt) use `name|exit code|uppercase hex stdout|source`. An empty hex field means no output. Only the first three separators delimit fields because loops use `|`. The marker `@example` loads `examples/<name>.eln`. Each stage must execute with the expected status and exact output bytes, including NUL and non-ASCII bytes. Formatting twice must be stable and compiling the formatted source with stage 3 must reproduce every stage's image on the same target.

Both drivers also generate eight bounded arithmetic programs per run. Each uses six operations drawn from addition, subtraction, multiplication and bitwise AND. The host computes the expected low six bits after each step, while the generated program masks only its final result. All four stages must agree on image bytes and execution. Formatting must preserve the image.

Set `ELN_FUZZ_SEED` to a decimal integer from 1 to 999999999 without leading zeros to replay a run. The default is 1729. Before running any selected seed, both drivers compare all eight default rows byte for byte with [the replay fixture](tests/seed-replay.txt), including case names, expected exits, operands, operators and LF endings. A custom seed replaces the default execution set and keeps the same case count. After building, run `ELN_FUZZ_SEED=42 bash tests/seed-valid.sh` in Bash or set `$env:ELN_FUZZ_SEED = '42'` and run `./tests/verify.ps1 -SkipBuild -Filter fuzz-42-` in PowerShell. Generated case names include the seed and one-based index. Successful verification reports the selected seed in `checks.conformance.fuzz.seed` and the number of generated programs in `checks.conformance.fuzz.generated`. The latter is already included in `checks.conformance.counts.seed`. Failed and blocked suites omit the `fuzz` object.

Both drivers read [the seed regression corpus](tests/seed-corpus.txt). Each line supplies two decimal operands and a hexadecimal byte sequence. All four stages must produce identical images for the masked product on the same target, return the expected low byte and reject the malformed input with E001 and empty stdout. The corpus freezes 16 pairs from the original Windows generator so a failure can be replayed by row on either platform.

The [seed rejection cases](tests/seed-errors.txt) check all four stages for exit 1, empty stdout and exact E001 diagnostics. Each row gives the case index, expected line and byte column with absolute byte position, then source. Only the first two pipes are separators. Stage 0 uses a generic message. Stages 1–3 must agree on the location. The runners expand `\\0`, `\\r` and `\\n` and generate the empty input, code budget overflow and excessive nesting cases from named markers.

The [checked program corpus](tests/front-valid.txt) covers precedence, similar identifiers, mutation, scope reuse, overflow and left-to-right calls with visible side effects. Rows give the name, exit code, exact stdout and source, separated by pipes. An `@example` source reads the matching .el example. Both drivers verify that formatting twice produces the same text and preserves the lowered program. The four compiler stages must agree on image bytes within each target, exit status and output.

The two runners share [18 diagnostic cases](tests/front-errors.txt). Every row has a case name, expected messages separated by semicolons and a source program. Pipes separate the three fields. The runners expand literal `\r` and `\n` escapes in source and use `@spaces8193` for the oversized input. Each rejection must return 1, emit no program and match the exact error IDs, line and column, byte ranges, order and final LF.

The independent `packageIntegrity` check validates the example manifest and source hashes before bootstrap. On Linux it uses GNU sed and coreutils with the fixed dependency order of the [sample package](tests/package/elnovarix.json). Full package execution is still Windows-only.

The digits benchmark builds and runs the same example five times. Each image must be 33280 bytes with a stable SHA-256 digest across trials. The program must write exactly 321 followed by LF. The frontend, stage 3 and the generated program must each exit zero with empty stderr. Bash stops at the first diagnostic and identifies the trial and tool before forwarding stderr. In both JSON reports, `checks.benchmarks.measurements` includes `trialCount`, `unit` (`ms` for PowerShell and `us` for Bash), parallel `compile` and `run` arrays in trial order, `bytes` and the lowercase SHA-256 `imageHash`. Only five complete, ordered trials with the same image hash produce measurements. Failed and blocked checks omit measurements. Linux requires Bash 5 or newer and reports wall-clock microseconds using EPOCHREALTIME. Both include process startup. Linux also includes timeout wrappers and file redirection. Use these samples for local comparisons only. The repository does not enforce a timing threshold.

## Linux x86-64

Run `./elnovarix verify --all` to rebuild from the ELF seed and execute the cross-stage checks. Then try `./elnovarix run examples/answer.el`. The optional Bash driver also supports check, build, format, version and test. For a checked program use the following commands after a successful build.

```bash
set -e
bin/linux/front < examples/answer.el > bin/linux/answer.eln
bin/linux/verify < bin/linux/answer.eln
bin/linux/stage3 < bin/linux/answer.eln > bin/linux/answer
chmod +x bin/linux/answer
bin/linux/answer
```

Read the [ELF and syscall contract](docs/internals/linux.md). The PowerShell driver targets Windows.

## Ecosystem

[Examples](https://github.com/elnovarix/examples) · [Editor](https://github.com/elnovarix/vscode-elnovarix) · [Design proposals](https://github.com/elnovarix/rfcs) · [GitHub Actions](https://github.com/elnovarix/setup-elnovarix)

Original software is available under the [MIT license](LICENSE). The emblem and project identity are excluded from this grant.
