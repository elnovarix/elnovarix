# Independent recovery and trust

## Rebuild

Start in this folder on Windows x64. Inspect [seed.hex](../../bootstrap/seed.hex), [the digest](../../bootstrap/seed.sha256) and [the disassembly](../../bootstrap/instructions.txt) together. The hexadecimal file lists 32 bytes per line in file order. Each pair is a byte, most significant nibble first. Ignore whitespace. There are exactly 33280 bytes. A reviewer can enter these bytes in a hex editor or use `./bootstrap/recover.ps1`. The script hashes the decoded bytes before writing bin/elnovarixc.exe. A digest distributed beside a seed detects accidental corruption and cannot authenticate a malicious replacement.

After recovery, these are the independent product builds in a Windows command prompt. Run one command at a time and stop at any failure. The shell only connects file handles. No host language tool translates the source.

```bat
bin\elnovarixc.exe < compiler\seed.eln > bin\stage1.exe
bin\stage1.exe < compiler\seed.eln > bin\stage2.exe
bin\stage2.exe < compiler\seed.eln > bin\stage3.exe
fc /b bin\stage2.exe bin\stage3.exe
bin\stage3.exe < compiler\front.eln > bin\front.exe
bin\stage3.exe < tools\format.eln > bin\format.exe
```

`./build.ps1` automates recovery, compares all three stage hashes and builds both tools. Delete no source when recovering. Use a fresh directory, repeat the build and compare its hashes with the [record](../status.md). On a difference, stop distribution. Compare prefix, entry displacement, body and padding separately. Recheck the input bytes and loader behavior before investigating lowering. A fixed point only proves repeatability for this input and environment.

## Image contract

All offsets below are hexadecimal and little endian. The image is a PE32+ AMD64 console executable. DOS e_lfanew points to 40. The file header has two sections and a F0-byte optional header at 58. The base is 400000, file alignment 200, section alignment 1000, SizeOfImage 110000, stack reserve 400000. No CRT, DLL entry code supplied by the project, assembler, external linker, debug directory or base relocation table. ASLR is unavailable for this fixed-base image. DEP is enabled.

| File | In memory | Purpose |
|---|---|---|
| 0–1ff | 400000 | Headers and two section descriptors |
| 200–2ff | 401000 | Import descriptor, lookup array, Kernel32 names, address table at 4010d0 |
| 300–3ff | 401100 | Entry, process exit, byte I/O and import restoration |
| 400–13ff | 401200 | 128 template records indexed by ASCII |
| 1400–81ff | 402200 | Stage 0 translator or jump to main, functions and zero fill |
| No raw bytes | 410000–50ffff | Writable zero-filled data. Program cells begin at 420000 |

The RX section has virtual size F000 and raw size 8000. The loader populates the import address table. During reproduction the prefix reader substitutes the original import lookup bytes at file 230–257 for 2d0–2f7. A failure to restore those bytes would embed process addresses. The remaining padding is zero.

## Instruction audit

The listing uses file offsets, bytes, mnemonic and operands for every code region. For template instructions that need an immediate or displacement it displays a zero operand from unused padding. The first three bytes of each 32-byte record specify code length, words consumed and words produced. Zero length rejects a token. Only the declared code length is copied before operands are appended.

Startup reserves Windows shadow space. RBX points at cells. RSI, RDI, R12 and R13 designate input, output, error and import restoration. The host adapters save RBP, align RSP to 16, reserve shadow space and pass arguments in RCX, RDX, R8, R9 and the fifth stack slot. GetStdHandle selects -10, -11 or -12. ReadFile and WriteFile transfer one byte synchronously. ExitProcess receives the entry result. Standard handles remain owned by the process. Only these four Kernel32 functions are imported. A read failure is indistinguishable from EOF. A write failure ends execution and may leave a partial output file. Always check completion and size before execution.

In Stage 0, R13 becomes the output cursor starting at 430005. R14D counts operand words, R15D identifies the current function and RBP points to the next 16-byte control record at 440000. EAX holds lookahead. The digit loop bounds each multiply-add. The name table stores code addresses by ASCII index. Local operations append signed displacement 128 minus eight times the one-based slot number. The copy loop verifies stack effects and copies machine bytes. A loop record stores kind, height, guard address and exit hole. The closing delimiter checks kind and height. Calls and jumps use signed rel32 measured from the end of the displacement. A call appends push RAX. The entry jump points to m. Only end-of-input with a closed program begins serialization. The failure path writes E001 on stderr and exits 1.

Generated functions push the old frame pointer, push 26 zero words, and set RBP to RSP+80 decimal. Operators use low 32 bits of eight-byte stack slots. Return pops RAX, discards 208 bytes, restores RBP and returns. There is no global register allocator. The no-recursion rule bounds active frames to 26. Expression-stack depth is bounded by the code budget. Operating system faults are outside the language error mechanism.

## Dependency inventory

| Layer | Trusted components |
|---|---|
| Recovery | Reviewed hex, checksum, selected decoder, file system and operator |
| Product build | Recovered machine code, seed sources, CPU, Windows loader and standard streams |
| Runtime | Windows x64 user mode, Kernel32 and its OS dependencies. No VM or host language runtime |
| Optional development | PowerShell 7 and .NET for orchestration, hashing, diagnostics, tests and measurements |
| Optional audit | bootstrap/author.py uses Python 3.11 for byte placement and branch fixups and Capstone 5.0.9 for disassembly. No generated instructions come from Capstone. Neither participates in recovery |
| CI | GitHub Actions, windows-2025 image, checkout pinned by commit in the workflow, Git, PowerShell and .NET |
| Distribution | Local source and hex only. No signing service, public registry or automatic publisher |

The independent authoring aid contains the hand-selected encodings. Running it rewrites listing, hex and checksum. Compare its outputs in a separate review directory. Never accept a newly generated digest on trust. No third-party library is bundled. Review the processor, Windows, debugger, storage and CI runner separately. A compromised seed can propagate defects through all stages. The shared templates and runtime remain part of the trusted binary even after convergence.
