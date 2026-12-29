# Elnovarix engineering ledger · 0.1-dev

## Handoff

The self-compiling .eln subset converges. The checked .el frontend uses the same backend. The full language, source-preserving typed IR, general runtime, native package tooling and production release remain open. Next implement a source-preserving expression tree for task 21, compare grouping and precedence with the current shunting-yard path, then preserve source spans through the verifier. Keep all existing conformance cases green. Add negative tests for IR joins and invalid memory operands before optimization.

## Verification CLI handoff

The latest local Windows run of `./elnovarix.ps1 verify --all --json` passed eight groups including 111 cases and matching stage hashes. `./tests/verify-contract.ps1` covered a missing check, a failed bootstrap and invalid options. Git Bash exercised the Bash wrapper with isolated test scripts and a simulated Linux host name. The [merged verification run](https://github.com/elnovarix/elnovarix/actions/runs/52595856315) passed on Windows and Ubuntu x86-64. Local WSL virtualization remains unavailable.

Next exercise the task 20 lexer input limit with 8192 and 8193 bytes. Use padding to isolate input length from token count and check both drivers.

### Task 20 lexer rejection boundaries

PowerShell and Git Bash ran the production lexer probe with Windows x64 binaries. Both matched 36 tokens under LF and CRLF, including the maximum u32 decimal. Both rejected five binary fixtures covering decimal overflow, NUL and high bytes without partial tokens. The compiler and bootstrap are unchanged.

### Task 20 keyword boundaries and line endings

Both drivers now check 35 tokens each for LF and CRLF, including every keyword, main, digit suffixes, repeated names and tabs. PowerShell and Git Bash matched the two expected streams using Windows x64 binaries. The probe stays outside the fixture counts and requires no compiler or seed changes.

### Task 20 direct lexer test

A test entry point exposes 13 production tokens with their byte offsets, lines, columns and lengths before parsing. PowerShell and Git Bash matched the shared expected stream with Windows x64 binaries. Windows verification passed all eight local checks, including 111 cases and 11 IR rejections. The lexer probe runs separately from those counts. The production compiler and seed remain unchanged. No separate repository is needed. Native Linux remains pending.

### Replay metadata in verification

Successful conformance reports include the selected arithmetic seed and generated subset size. With seed 42, Windows x64 verification and Git Bash conformance using the same Windows binaries both reported 85 seed cases including eight generated, 26 frontend cases and 11 IR rejections. Both wrapper suites rejected invalid seed and subset data. The Bash wrapper used a simulated Linux host. Native Linux remains pending. These reporting changes belong in the existing CLI.

### Arithmetic replay fixture

Both generators compare all eight default rows with the same LF fixture before executing the selected seed. The fixture was calculated independently using modular powers for each draw and unbounded arithmetic with a final mask. Both drivers rejected a changed operand in a disposable copy even with seed 42 selected. PowerShell ran eight generated cases for seed 42 and Git Bash ran all 22 successful programs with Windows binaries. The full default Windows x64 check passed 111 cases and 11 IR rejections. Native Linux remains pending. The fixture belongs with the compiler tests.

### Task 72 arithmetic generation

The earlier randomized corpus was frozen. Both drivers now add eight generated programs per run using the same Park-Miller sequence. Windows x64 passed 85 seed cases, 26 frontend cases and 11 IR rejections. PowerShell and Git Bash exercised seeds 1729 and 999999999 with Windows binaries and rejected 001. The Bash successful-program suite passed 22 cases across stages 0 through 3 for each valid seed. No Linux binaries ran. The generator stays with the compiler conformance tests.

### Bash benchmark diagnostics

The Git Bash regression reproduced acceptance of frontend diagnostics before the fix. Synthetic frontend and stage 3 warnings now stop a trial before execution, preserve stderr and produce no measurement. A compiler failure retained exit 7. Stable output, changed images and incorrect program output also passed their contract tests. These Windows-hosted shell tests provide no native Linux timings. The harness stays with the compiler.

### Bash benchmark measurements

Git Bash on Windows passed the synthetic benchmark and wrapper contracts. Both output formats preserved five ordered compile and run samples in microseconds. The wrapper rejected incorrect units, incomplete or empty results, changing image digests and a failed process with plausible output. On the actual Git Bash host, verification returned 1 and omitted blocked benchmark measurements. No native Linux timings were collected. The report stays in the existing CLI.

### PowerShell benchmark measurements

Windows x64 passed eight local groups, 103 cases and 11 IR rejections. Five digits trials produced one 33,280-byte image digest matching the saved executable. The JSON arrays preserve numeric milliseconds even on a decimal-comma host. Wrapper tests rejected a missing trial and the wrong timing units. This reporting change stays with the CLI. No other platform or external integration was exercised.

### PowerShell README verification

The standalone PowerShell README test now verifies IR, checks exit codes and diagnostics throughout the pipeline and compares exact output bytes. A temporary harness rejected 12 simulated failures covering diagnostics, status codes, unexpected bytes and missing or unclosed examples. Windows x64 passed all eight local checks with 77 seed cases, 26 frontend cases and 11 IR rejections. Neither external integration ran. This compiler test requires no separate repository. Linux remains untested locally.

### README execution in Bash

The README and demo package tests share a checked-program runner that verifies IR and executable layout before execution and compares raw output. Git Bash ran the full conformance suite with Windows x64 binaries. The README example passed separately from the 77 seed, 26 frontend and 11 rejected IR cases. An isolated CRLF copy passed and missing, unclosed and wrong-output examples failed as expected. The demo package also passed. Native Linux remains untested. These checks belong with the compiler.

### Bash conformance counts

Git Bash ran `bash tests/linux.sh --skip-build bin .exe` against Windows x64 binaries. All four stages passed, with 77 seed cases, 26 frontend cases and 11 separate IR rejections. These totals match PowerShell. The isolated wrapper suite simulated Linux and checked text and JSON output, malformed summaries, zero counts and a failing process that printed plausible counts. No native Linux execution was available. This change stays with the compiler tests and CLI.

### PowerShell conformance counts

Windows x64 passed all eight local checks. The new JSON counts matched 77 seed and 26 frontend entries in the completed results and 11 separate IR rejections. Wrapper tests confirmed that a failing suite and a zero rejection count both fail verification without exposing counts, even with an older results file present. This is a local CLI change. No other platform was exercised.

### PowerShell bootstrap digests

PowerShell now emits the same four SHA-256 fields as Bash. Windows x64 passed eight local groups, 103 cases and 11 invalid IR rejections. The seed matched the checked-in digest and all reported stage hashes matched their executable files. The isolated Windows wrapper suite covered text and JSON, missing and divergent stage outputs, a failed build with stale files and a blocked environment. No Linux binaries ran in this change. Digest reporting belongs in the existing CLI.

### Bash bootstrap digests

Git Bash on Windows passed the wrapper suite with synthetic seed and stage files under a simulated Linux host label. It checked the text and JSON digests, rejected a divergent stage and withheld stale hashes after a failed build. A separate run on the actual Git Bash host returned 1 with blocked bootstrap and no digest object. Native Linux remains untested. This reporting change belongs with the CLI.

### External integrations in local reports

Both drivers now identify the editor and setup action repositories as skipped in text and JSON. Neither integration is contacted. Windows x64 passed all eight local checks with 103 cases and 11 invalid IR rejections. PowerShell and Git Bash wrapper tests covered successful verification and bootstrap failure with both integrations skipped. The Bash tests used a simulated Linux host. No new repository is needed.

### PowerShell host diagnostics

Both output formats now identify the OS, OS architecture, process architecture and PowerShell version separately from the Windows target. The wrapper regression also verified exit 1 and blocked bootstrap when pwsh was unavailable on the temporary test PATH. Windows x64 with an x64 PowerShell 7.7.0 process passed all eight groups, 103 cases and 11 invalid IR rejections. This CLI change needs no separate repository. No other platform was exercised in this run.

### Bash host diagnostics

The environment check now distinguishes a mismatched host from missing bootstrap tools. Text and JSON both identified Git Bash on Windows x64 and returned 1 with Linux bootstrap blocked. The isolated wrapper suite simulated Linux ARM64, macOS ARM64, FreeBSD amd64 and malformed host output. None of those simulations launched bootstrap or verified a native platform. The target stayed linux-x64. This belongs in the existing CLI.

### Verification report parity

Both wrapper suites now repeat a simulated bootstrap failure in text and JSON modes. They check exit 1 and every expected check name and status, including blocked dependents and the skipped Bash resolver. Windows x64 passed the eight-check PowerShell fixture. Git Bash passed the ten-check Bash fixture with a simulated Linux host name. These are CLI regression tests in the existing repository. They do not execute Linux binaries.

### Windows package prerequisites

The Windows wrapper now blocks the packages suite if integrity is missing or fails. The regression reproduced the missing-check bug before the fix. Both negative cases now return 1, leave the package execution marker absent and allow independent suites to pass. Windows x64 passed the wrapper tests and all eight verification groups, including 103 cases and 11 invalid IR rejections. This change stays in the CLI repository. No Linux run was performed for this Windows change.

### Package line endings

The Windows resolver and Bash demo assembler share an exact source fixture. Windows x64 package tests and the Git Bash wrapper suite checked LF and CRLF copies of the manifest, lock and both modules. The Bash execution test used Windows binaries. The wrapper simulated a Linux host for its status checks. Native Linux remains pending. The fixture stays with the compiler.

### Demo package execution

Bash verification now gates `packageExecution` on successful bootstrap and integrity. General resolution stays skipped on Linux. Git Bash ran `bash tests/package-execution.sh bin .exe` with native Windows x64 binaries and confirmed exact output. The wrapper tests simulated a Linux host and covered execution failure, invalid locks and blocked bootstrap. Native Linux remains untested. This fixture belongs in the compiler repository.

### Independent image check

Bash verification reports `imageContract` once, independently of native bootstrap. Git Bash on Windows passed documentation, package integrity and all six simulated layout cases in text and JSON modes. Both returned 1 as expected because native Linux execution was blocked. The isolated wrapper suite simulated Linux and confirmed that a missing seed digest blocks the check, a test failure sets overall failure and a failed bootstrap leaves the image check runnable. This change stays with the CLI.

### Linux driver image validation

The CLI now compares the image size and seed prefix before accepting compiler output. The standalone test command includes `bash tests/image-contract.sh`. On Windows, Git Bash verified the Linux seed digest, accepted two valid layouts and rejected truncated, oversized, bad-magic and last-prefix-byte mutations with status 2 and no build output. The fixture uses a shell stub for stage 3 and never executes ELF code. Native Linux remains pending. The contract belongs in this repository alongside the driver.

### Successful seed programs

Both drivers now share 14 programs including four examples and a binary output regression for bytes `00 FF 80`. The Windows x64 verification passed all eight groups and rejected 11 malformed IR cases. Git Bash ran `bash tests/seed-valid.sh bin .exe` against all four Windows stages and checked formatting, image identity, exit codes and exact output. This provides no native Linux execution evidence. These tests belong with the compiler.

### Seed rejection diagnostics

The Windows and Bash runners use tests/seed-errors.txt for 31 cases. The original 29 Windows rejection cases retain their indices. Cases 29 and 30 exercise CRLF positions and a missing terminator before LF. All four stages must return 1 and emit no image. Stage 0 reports the generic E001 message. Later stages must match the recorded coordinates exactly. Git Bash ran `bash tests/seed-errors.sh bin .exe` against Windows binaries and passed all 124 stage and input combinations. Windows JSON verification passed all eight groups and 102 cases, plus 11 invalid IR checks. Native ELF validation remains pending. These fixtures stay alongside the compiler.

### Checked program execution and formatting

Windows and Bash now read tests/front-valid.txt. Six inline programs and two example files require identical lowered code after formatting, idempotent text, matching native images from stages 0–3 on the same target, exact output and exit status. The new callorder case writes A then B and LF while computing a return value of 7. The Windows JSON run passed eight groups and 100 reported cases. Git Bash ran `bash tests/front-valid.sh bin .exe` against Windows executables and passed all eight programs. Native Linux execution remains unverified for this change. These tests belong in the compiler repository.

### Shared frontend diagnostics

The Windows and Bash runners consume tests/front-errors.txt. The Windows JSON run passed eight groups and 99 reported cases. Two existing checks for CRLF recovery and the eight-message cap are now individually counted and filterable as front-multi and front-noise. All eighteen rejection cases compare exact diagnostics. Git Bash ran `bash tests/front-errors.sh bin/front.exe` against the Windows frontend and matched every case. The updated Linux suite needs a native ELF run. No external repository or service is required for these fixtures.

### Shared seed regression inputs

The 16 rows in tests/seed-corpus.txt exactly match the former .NET Random(2048) sequence. Each row generates a masked multiplication and a binary rejection case. The latter wraps the decoded payload between ASCII `:m ` and byte FF. At this step the Windows report contained 97 cases. All eight groups passed in `./elnovarix.ps1 verify --all --json`. Git Bash ran `bash tests/seed-corpus.sh bin .exe` against all four Windows compilers. Both harnesses passed all 32 cases, including cross-stage image comparisons. The Bash harness is part of tests/linux.sh but still needs native ELF validation. The fixtures stay in the compiler repository.

### Offline package integrity

The separate `packageIntegrity` check validates the sample before bootstrapping. Windows uses the existing graph resolver. Linux checks only the fixed sample lock, leaving general package execution skipped. Git Bash on Windows checked the sample and ran the wrapper contract with simulated Linux host detection. It accepted CRLF normalization, rejected a changed module, a missing manifest digest and an unexpected path, and preserved the integrity result when bootstrap failed. The Windows wrapper contract and all eight native Windows verification groups passed locally, including 97 conformance cases and 11 IR rejections. No new repository is needed. Native Linux validation remains pending.

### Benchmark parity

The Windows native JSON verification passed all seven groups with 97 cases and 11 IR rejections. Five digits builds produced the same 33280-byte image. Both benchmark harnesses now reject hash changes across trials. Git Bash ran `bash tests/benchmark-contract.sh` with synthetic programs for a valid result, a changing image and incorrect output. The wrapper contract also covered missing, failed and blocked measurements using a simulated Linux host name. No native Linux measurements were collected. Run `bash tests/benchmark-contract.sh` and `./elnovarix verify --all` on Linux x86-64 with Bash 5 or newer. The harness belongs with the compiler and needs no separate repository.

### Documentation parity

Both verification drivers require UTF-8 Markdown, local link checks and all 79 ledger IDs in order. The Bash check uses iconv and can run without the native toolchain. Git Bash on Windows checked 19 documents. With a simulated Linux host name and isolated stub builds, the Bash contract suite rejected a missing link, invalid UTF-8 and a duplicate ledger ID. The Windows native JSON run passed seven groups including 97 conformance cases and eleven invalid IR cases. No Linux native execution or remote CI was performed for this change. Editor and setup integration remain separate checks and need no new repository.

### Shared IR regression corpus

Windows and Linux conformance now read the same eleven negative programs from `tests/invalid-ir.txt`. Both runners first require a silent success for a valid return, then require exit 1, empty stdout and exactly E201 followed by LF for every rejection. The Windows verification command passed all seven groups. Git Bash ran `bash tests/ir.sh bin/verify.exe` successfully against the Windows binary. This exercises the shell test logic only. Native ELF execution of the new suite is pending.

## Additional validation

- **P**. Run `./tests/packages.ps1` after `./build.ps1`. The optional [offline package driver](specification/packages.md) checks visibility, dependency order, content integrity, cycles and invalid module names. A clean package executes with exact output. Hosting is currently PowerShell only.

- **V**. The Windows driver runs compiler/verify.eln on lowered checked programs. Tests in tests/ir.ps1 reject eleven incorrect streams. The verifier reconstructs types but lacks source maps. See [compiler design](internals/compiler.md).
- **L**. The Linux x86-64 [CI run](https://github.com/elnovarix/elnovarix/actions/runs/52432264832) ran bash tests/linux.sh, reproduced stages 1–3 and exercised all four stages. See [Linux](internals/linux.md).
- **E**. The [editor integration](https://github.com/elnovarix/vscode-elnovarix) ran node --test test.js against the Windows compiler. Navigation uses a lexical index. Diagnostics come from the compiler.

## Local evidence

- **A**. `git status -sb`, `git remote -v`, `./verify.ps1` in the parent, `wsl.exe --list --verbose` and `wsl.exe -d Ubuntu -- bash -c "uname -sm"`. Baseline tests passed. WSL failed with HCS_E_HYPERV_NOT_INSTALLED. [Charter](charter.md), [target](decisions/0001-platform.md), [memory](decisions/0002-memory.md), [reference](specification/0.1.md) and [inventory](internals/bootstrap.md) reviewed.
- **B**. `./bootstrap/recover.ps1` and `./build.ps1`. See bootstrap/seed.hex, bootstrap/instructions.txt, bootstrap/author.py, compiler/seed.eln and build.ps1. The native seed reads stdin, emits a 33280-byte PE to stdout and rejects invalid input without emitting a partial program. The optional authoring aid was run with `python bootstrap/author.py`. It is not a recovery dependency. Initial defects in IAT initialization, call result pushes and frame offsets were corrected and covered by the execution tests.
- **C**. `./tests/verify.ps1` and `./tests/cli.ps1`. The clean copy included only bootstrap, compiler, examples, tools, tests, README.md, build.ps1 and elnovarix.ps1. 74 seed cases across stages 0–3 and 23 frontend cases passed. Tests also compare frontend builds across stages, verify recovery spans and the eight-error limit, reject two malformed PE envelopes and exercise the CLI. See tests/verify.ps1, tests/front.ps1, tests/cli.ps1, compiler/front.eln, tools/format.eln and tools/process.ps1. The test runner writes bin/results.json. The frontend is built identically by all four compilers. Negative checked-source cases execute once against that frontend. The seed formatter is tested for idempotence and identical compiled output. The checked formatter is tested against frontend cases for idempotence and identical lowering.
- **D**. `./benchmarks/measure.ps1` on Windows 10.0.26300 x64, Intel Core i5-12400F, PowerShell 7.7.0. Digits example with no optimizations, five sequential trials, including process startup and stream capture. Compilation in ms 53.63, 53.94, 53.52, 55.25, 54.19. Execution in ms 37.18, 34.35, 33.28, 38.21, 34.74. Image size 33280 bytes. Peak memory unmeasured. Use the stage and frontend digests below as revision identifiers. No comparative performance claim.
- **H**. Compared the supplied PNG against the kit by byte equality. Local profile and ecosystem diagram in .github, CI workflow configured for Windows. See GOVERNANCE.md, CONTRIBUTING.md, SECURITY.md and BRAND_GUIDE.md. MIT for original code. GitHub private vulnerability reporting enabled. See the Actions tab for hosted checks.

## SHA-256 from the clean recovery

| Image | Digest |
|---|---|
| Stage 0 | `0b81971020e4ff451341945fcbc1fbc83f7fd0e4ae01f69fe1c83a3508782ee7` |
| Each of stages 1–3 | `bcbbabe6d908fdb9bf71ee63f52e9679e204339226f6d94ba07308eb326f82f3` |
| Checked frontend | `1bf2775089bf0e014e5b2de13bc52433305711f500bba96f247d131be69330bc` |

## Backlog

Dependencies are the immediate prerequisites. Evidence codes refer to the commands, files and limitations above. Verified applies only to the 0.1 subset. Review identifies a documentary result. Partial records unfinished acceptance criteria. Open tasks have no passing evidence. Each acceptance entry identifies the next gate.

| ID | Deliverable | Needs | State | Acceptance | Evidence |
|---|---|---|---|---|---|
| 1 | Inspect the workspace, instructions, existing changes, and host capabilities. | 0 | Review | Inspect working tree, remote and host | A |
| 2 | Write the language charter and representative use cases. | 1 | Review | Review five workloads and success criteria | A |
| 3 | Record platform assumptions and the independent bootstrap threat model. | 1 | Review | Record WSL result and platform trust | A |
| 4 | Specify the seed subset and its grammar. | 3 | Review | Match grammar against positive and negative fixtures | A |
| 5 | Define repository boundaries and dependency inventory. | 1 | Review | Review dependency and ownership boundaries | A |
| 6 | Create the status ledger and decision record template. | 5 | Review | Review ledger and decision template | A |
| 7 | Define initial conformance fixtures and expected outputs. | 4 | Verified | Compare expected bytes and rejection codes | C |
| 8 | Specify the executable header and entry point for the first target. | 3 | Verified | Check PE header, IAT and native entry | B |
| 9 | Design and document the minimal machine-code seed. | 4,8 | Verified | Compile a literal and emit a valid image | B |
| 10 | Produce the auditable hex listing and instruction annotations. | 9 | Verified | Inspect annotated bytes and branch targets | B |
| 11 | Materialize the seed and verify its checksum. | 10 | Verified | Match seed digest on fresh decode | B |
| 12 | Implement source loading and minimal tokenization in the seed. | 11 | Verified | Read byte streams and reject invalid tokens | C |
| 13 | Implement parsing for literals, expressions, and functions. | 12 | Verified | Check function and literal fixtures | C |
| 14 | Emit integer operations and return values directly. | 13 | Verified | Check arithmetic, overflow and returns | C |
| 15 | Emit branches, loops, and function calls with fixups. | 14 | Verified | Run nested, locals and return cases | C |
| 16 | Implement minimal output and process termination. | 14 | Verified | Compare exact output and exit status | C |
| 17 | Compile and execute two complete programs. | 15,16 | Verified | Execute count and letter | C |
| 18 | Verify invalid input handling and reproducible seed recovery. | 17 | Verified | Recover cleanly and reject malformed input | C |
| 19 | Implement source spans and line mapping in Elnovarix. | 18 | Verified | Check CRLF byte positions and lengths | C |
| 20 | Implement the full lexer with token tests. | 19 | Partial | Extend direct token checks to all keywords, boundaries and invalid inputs | C |
| 21 | Implement syntax trees and precedence parsing. | 20 | Partial | Persist source-located expression trees | C |
| 22 | Implement statements, blocks, and declarations. | 21 | Verified | Compile checked statement and scope fixtures | C |
| 23 | Add parser recovery and negative fixtures. | 22 | Partial | Extend bounded recovery beyond put | C |
| 24 | Implement scope and name resolution. | 22 | Verified | Reject unknown, duplicate and expired names | C |
| 25 | Implement primitive type checking and conversions. | 24 | Partial | Specify and test explicit numeric conversions | C |
| 26 | Validate function signatures and return paths. | 24 | Verified | Reject forward calls, recursion and missing return | C |
| 27 | Implement local inference and explicit mutation. | 25 | Verified | Check immutable and typed assignment | C |
| 28 | Freeze the first normative grammar against tests. | 23,26,27 | Partial | Freeze after full negative and compatibility review | C |
| 29 | Define typed IR and its invariants. | 28 | Partial | Complete typed block and memory contracts | C |
| 30 | Implement lowering and IR validation. | 29 | Partial | Reject ill-typed IR, including unreachable blocks | V |
| 31 | Implement native instruction emission. | 14,30 | Verified | Connect verified typed IR to working emitter | V |
| 32 | Implement stack frames, calls, and relocations. | 15 | Verified | Check calls, branches and frame independence | C |
| 33 | Emit executable files without a foreign linker. | 8,15 | Verified | Load generated PE without host linking | B |
| 34 | Implement startup and platform interfaces. | 16 | Verified | Exercise standard handles, EOF and exit | B |
| 35 | Select and document the memory model. | 2 | Review | Review alias, cleanup and lifetime invariants | A |
| 36 | Implement allocation and lifetime management. | 35 | Partial | Add owned allocations and failure cleanup | C |
| 37 | Test overflow, failure, cleanup, and resource limits. | 36 | Partial | Add exhaustion and resource release tests | C |
| 38 | Compare backend behavior with reference fixtures. | 31 | Partial | Compare with an independent reference evaluator | C |
| 39 | Measure and validate initial optimization passes. | 38 | Partial | Measure optimized and baseline behavior | D |
| 40 | Implement records and field access. | 28,30 | Open | Check record layout and field types | - |
| 41 | Implement tagged alternatives and case analysis. | 40 | Open | Exhaustively check cases and payloads | - |
| 42 | Implement optional values and recoverable errors. | 41 | Open | Test missing values and propagated failures | - |
| 43 | Implement generic functions and types. | 40 | Open | Validate constraints and bounded instantiation | - |
| 44 | Implement modules and visibility. | 28 | Partial | Resolve private and exported names offline | P |
| 45 | Detect import cycles and define initialization order. | 44 | Verified | Reject cyclic imports and compare order | P |
| 46 | Implement strings and collections. | 36,43 | Open | Check encoding, indexing and lifetime | - |
| 47 | Implement files and paths with temporary-resource tests. | 42,46 | Open | Round-trip temporary files on failure and success | - |
| 48 | Implement numeric and time APIs. | 42 | Open | Check numeric bounds and monotonic clock | - |
| 49 | Add structured data and networking tests. | 47,48 | Open | Round-trip data and loopback requests | - |
| 50 | Design concurrency against the established memory model. | 35,36 | Open | Review races, ownership and cancellation | - |
| 51 | Implement cancellation and synchronization with tests. | 50 | Open | Exercise cancellation and synchronization | - |
| 52 | Implement the CLI driver and documented exit codes. | 17 | Partial | Port optional shell driver to Elnovarix | C |
| 53 | Implement formatting and idempotence tests. | 22 | Verified | Compare both formatters and input semantics | C |
| 54 | Implement test discovery and structured reporting. | 17 | Verified | Discover examples, filter cases and inspect JSON | C |
| 55 | Implement local package manifests and resolution. | 44 | Verified | Resolve local manifest graph | P |
| 56 | Implement lockfiles and integrity verification. | 55 | Verified | Detect tampered lock and offline mismatch | P |
| 57 | Document registry trust before remote publishing. | 56 | Review | Review signed metadata and revocation policy | P |
| 58 | Implement language server diagnostics. | 23 | Verified | Check editor diagnostic ranges | E |
| 59 | Add navigation and completion. | 58 | Partial | Test navigation, completion and rename | E |
| 60 | Implement debug metadata and document the supported workflow. | 31 | Partial | Map native offsets to source and test stepping | B |
| 61 | Port all compiler components to Elnovarix. | 18 | Partial | Remove residual seed template dependence | B |
| 62 | Build Stage 1 from the audited seed. | 18 | Verified | Compile compiler/seed.eln with Stage 0 | B |
| 63 | Build Stage 2 with Stage 1. | 62 | Verified | Build compiler with Stage 1 | B |
| 64 | Build Stage 3 with Stage 2. | 63 | Verified | Build compiler with Stage 2 | B |
| 65 | Compare deterministic artifacts and investigate differences. | 64 | Verified | Compare hashes of stages 1 through 3 | B |
| 66 | Run conformance tests across all stages. | 65 | Verified | Run valid and invalid suites through each stage | C |
| 67 | Verify the clean recovery path. | 66 | Verified | Rebuild from clean source and hex | C |
| 68 | Audit runtime and tool dependencies. | 67 | Partial | Independently inspect imports and audit optional tooling | B |
| 69 | Document remaining platform dependencies and trust assumptions. | 68 | Review | Review trust inventory and residual risks | A |
| 70 | Complete the reference and user tutorial. | 28 | Partial | Extend tutorial as grammar grows | A |
| 71 | Validate all documented examples. | 70 | Verified | Run README and all examples | C |
| 72 | Add regression and bounded fuzz testing. | 18 | Verified | Run bounded randomized and regression fixtures | C |
| 73 | Establish least-privilege CI and release workflows. | 67 | Partial | Run hosted validation and review release gates | H |
| 74 | Define compatibility and migration policies. | 28 | Review | Review migration and rollback process | H |
| 75 | Verify additional platforms before advertising support. | 67 | Verified | Require native port conformance on new hosts | L |
| 76 | Prepare the organization profile and identity assets. | 5 | Verified | Confirm profile links in organization repository | H |
| 77 | Review security boundaries and private reporting. | 5 | Partial | Verify private contact and conduct response drill | H |
| 78 | Produce a release candidate after acceptance checks. | 66,68,71,73,77 | Open | Sign reviewed candidate after licensing and gates | - |
| 79 | Promote a stable release only after documented gates pass. | 78 | Open | Require approval, rollback evidence and stable gates | - |
