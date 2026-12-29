<img src=".github/assets/elnovarix-org.png" width="92" alt="Elnovarix emblem">

# Elnovarix

An experimental language with a byte-auditable x86-64 bootstrap. The seed compiler compiles its own source. A second frontend adds lexical scope, checked mutation, conditions and infix expressions. Both emit through the same native Windows backend.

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

This prints `OK` and a newline. From this directory use Windows x64 and PowerShell 7.4 or newer. Review the [trust assumptions](docs/internals/bootstrap.md) before running code. A host enforcing mandatory image relocation can reject this development target with error 623. Keep protection settings unchanged.

```powershell
./build.ps1
./elnovarix.ps1 run examples/answer.el
./elnovarix.ps1 check examples/digits.el
./elnovarix.ps1 build examples/digits.el bin/digits.exe
./bin/digits.exe
./tests/verify.ps1
./tests/cli.ps1
```

The build command creates a new file and refuses to replace an existing one. The example prints 321. Use `./elnovarix.ps1 version`, `./elnovarix.ps1 test nested`, `./elnovarix.ps1 format examples/count.eln` or `./elnovarix.ps1 check tests/bad.el -Json`. Formatting supports both .el and .eln and writes canonical text to stdout. JSON diagnostics are one object per stderr line. Success returns 0, rejected source 1, driver usage or I/O error 2. Run forwards the program's exit status. Test failures throw. The driver and test harness are optional PowerShell tools.

Read the [tutorial](docs/book/start.md), [language reference](docs/specification/0.1.md), [architecture](docs/internals/compiler.md), [project charter](docs/charter.md), [evidence and roadmap](docs/status.md) and [contribution guide](CONTRIBUTING.md). The language has no package system, general heap, networking or stable ABI. Only execute trusted source.

## Ecosystem

[Examples](https://github.com/elnovarix/examples) · [Editor](https://github.com/elnovarix/vscode-elnovarix) · [Design proposals](https://github.com/elnovarix/rfcs) · [GitHub Actions](https://github.com/elnovarix/setup-elnovarix)

Original software is available under the [MIT license](LICENSE). The emblem and project identity are excluded from this grant.
