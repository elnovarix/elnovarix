# Local packages · schema 1

The optional Windows PowerShell driver assembles checked source modules offline. All code generation and type checking use the Elnovarix toolchain. This experimental format is separate from the single-file compiler grammar. See [the working package](../../tests/package/elnovarix.json).

```powershell
./elnovarix.ps1 check tests/package/elnovarix.json
./elnovarix.ps1 run tests/package/elnovarix.json
```

The example prints an asterisk and newline. The manifest declares a lowercase package name, schema 1 and a modules object. Each key is a lowercase ASCII name followed by zero or more lowercase letters and digits. Each name identifies a sibling .el file. Module main must define the entry function. Each module declares arrays of imports and exported functions. Calls can target local functions and direct exports of explicitly imported modules. Exports are listed in the manifest. No re-export, shadowing across modules or aliases. Function names must be globally unique. A module must contain at least one function. Use ordinary keyword spacing.

The resolver walks imports in declaration order from main, emits each dependency once before its users and rejects cycles and unreachable modules. There is no module initialization code. Normal declaration order applies within each file. A single combined unit cannot exceed 8192 bytes and 26 functions. Diagnostics refer to the combined unit with one extra LF between files.

Run `./elnovarix.ps1 lock path/to/elnovarix.json` after reviewing intentional edits. The lock lists SHA-256 digests of the manifest and dependency-ordered ASCII files with CRLF normalized to LF. Check in both files. Check, run and build compare the lock before compiling. Locking records the graph and content without validating types. An attacker who can rewrite the lock can change the sources. Review changes in version control.

The resolver rejects file links, path components in module names and inputs above the size limit. Only build trusted packages. The PowerShell resolver uses lexical checks for visibility. Package-aware editor analysis and a native resolver remain future work.

No registry is configured. A registry proposal must specify publisher identity, scoped authorization, signature verification, version immutability, revocation, transparency, rollback protection and recovery. No fallback from a missing local dependency to network downloads is allowed.
