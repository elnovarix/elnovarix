# Compiler map

[front.eln](../../compiler/front.eln) reads the .el language and lowers it to the .eln grammar. The latter is also the input language of [seed.eln](../../compiler/seed.eln). No foreign source language or VM intervenes.

| Phase | Implementation and invariant |
|---|---|
| Input and lexing | l buffers bytes in cells 1000–9192. It interns identifiers by exact length and byte comparison. Tokens start at 10000 and carry kind, source cell, line, byte column and length |
| Cursor | t peeks, n consumes and e expects. Cell 1 never advances beyond the sentinel in cell 7 |
| Expressions | x uses a shunting-yard operator stack at 26000 and type stack at 40000. o reduces a binary node. A successful expression leaves one type |
| Binding | m maps identifiers to slots at 35000, type and mutability at 36000, earlier functions at 37000. Block exit unwinds local names through 38000 and 39000 |
| Lowering | Values carry logical u32 or bool while reducing. Generated seed bytes begin at 48000. No output is released after a diagnostic. The textual stream erases the Boolean distinction |
| Diagnostics | z reports the saved statement span. d prints unsigned decimal values. Cell 13 tracks recovered errors |
| Native emission | seed.eln uses r for position-aware input, w for little-endian patching, d for decimal diagnostics and m for token classification, stack verification and byte selection |

After building, run `./tests/lexer.ps1` or `bash tests/lexer.sh` to inspect the checked lexer independently of parsing. Both conformance suites substitute [a test entry point](../../tests/lexer-main.eln) in memory or a temporary file. The probe calls the production lexer and cursor, then uses the decimal diagnostic writer to print one row per token on stderr. Stdout must stay empty. The [expected rows](../../tests/lexer-expected.txt) list kind, zero-based byte offset, one-based line and byte column, and byte length. The [input](../../tests/lexer-input.txt) checks adjacent operators, a comment and distinct identifiers with a common prefix. The repeated `x1` must keep identifier 301 while `x` gets 302. The same input covers each keyword and `main` alongside identifiers formed by appending a digit. Each tab advances the column by one byte. Both drivers also build a CRLF copy and compare it with [the CRLF rows](../../tests/lexer-crlf-expected.txt). Each preceding CR adds one to the absolute offset without changing the token column or line.

The valid stream ends at the largest unsigned 32-bit literal, `4294967295`. Each [rejection fixture](../../tests/lexer-invalid.txt) gives a name and a hex-encoded input. After the valid prefix `x=`, the probe rejects both decimal overflow paths and the bytes `00`, `80` and `FF`. It must exit 1 with empty stdout and stderr. This checks that the probe exposes no partial token table. The full frontend reports diagnostics separately.

Seed emission uses cells 97–122 for functions, 1000–29159 for bytes and 30000–46383 for block records. p is the output cursor, d the live stack height and b the next block record. A relative target is the destination index minus the first index after its four-byte operand. Structured control eliminates arbitrary branch targets. Tests compare emitted bytes across stages and validate the PE envelope. This does not verify arbitrary executable bodies.

[verify.eln](../../compiler/verify.eln) reconstructs types from the restricted lowered stream before native emission. Cells 97–122 record defined functions, 200–225 hold declaring block depths, 300–325 hold local types, 1000–4000 hold operand types and 5000–5500 record structured control. A store infers an unbound slot or preserves an existing type. Exiting a block drops its slots. A comparison yields bool, arithmetic accepts words, and branch tests require bool. Each statement boundary must balance the stack. E201 rejects unsafe seed memory operations, mismatched types and invalid control flow, including unreachable bodies. Direct seed input is intentionally a separate low-level interface.

A persistent syntax tree and source-preserving typed IR remain open. The next IR must store source ranges and explicit u32 or bool results, assign each block a typed entry stack, require exact predecessor agreement, reject invalid slot and memory references, and require one u32 result on every function exit. Optimize only after a reference evaluator and differential tests exist.
