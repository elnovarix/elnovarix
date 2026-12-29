# Contributing

## Pull requests and issue ownership

Work on a topic branch and open a pull request against `main`. Describe the change, list the commands you ran and resolve review conversations. The required GitHub Actions checks are `verify` on Windows and `linux` on Ubuntu. Update the branch if the base changes and wait for both checks before merging. The current single-maintainer workflow requires no second-person approval.

New issues without an assignee go to @kazah-png for initial triage. The workflow preserves existing assignments and does not run code from issue authors. Report sensitive problems through the [security policy](SECURITY.md).

## Local checks

Start with [the ledger](docs/status.md) and [the reference](docs/specification/0.1.md). Run `./elnovarix.ps1 verify --all` on Windows x64 or `./elnovarix verify --all` on Linux x86-64. Include a small failing example, expected bytes, the stage hash and regression coverage. Write public material in English. Use numbered proposals for changes to syntax, semantics, ownership, platform contracts or compatibility. Include motivation, design, alternatives, security, migration and tests. Update the reference in the same change.

Bootstrap reviews must include the hex diff, disassembly, checksum, recovery result and independent stage comparison. Avoid unrelated generated files. No publication or licensing decision is implied by a local change. Follow the [conduct](CODE_OF_CONDUCT.md) and [security](SECURITY.md) policies.
