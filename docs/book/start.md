# First programs

Start with [answer.el](../../examples/answer.el). The earlier function returns an unsigned word. The caller compares it to 42. Each put emits a byte. Change 42 to 41 and the branch becomes silent. Change the comparison to a bare number and the checker reports E103.

In [digits.el](../../examples/digits.el), count changes on every iteration. The local digit expires at the closing brace. Replacing var with let makes the set statement invalid. Move put outside the loop to see how lexical scope works. A loop continues while its Boolean condition holds.

For the smaller language, run [count.eln](../../examples/count.eln). Read expressions left to right. The sequence `6 7 *` leaves 42 on the stack. Capital Z consumes a value and lowercase z pushes it again. The final zero becomes the process exit code. [Echo](../../examples/echo.eln) reads until EOF. It accepts arbitrary bytes when streams are redirected. [Letter](../../examples/letter.eln) and [squares](../../examples/squares.eln) exercise output and accumulation.

To inspect lowering, use these commands from the project directory after building. File redirection preserves binary data.

```bat
bin\front.exe < examples\digits.el > bin\lowered.eln
bin\stage3.exe < bin\lowered.eln > bin\lowered.exe
bin\lowered.exe
```

Check each exit status before continuing. Inspect the lowered file for a loop and a comparison. To debug a crash, retain the input, stage hashes and executable. File offset 0x1400 maps to 0x402200. Follow the first near jump to main. Compare emitted bytes with the instruction listing. Source-level stepping and stack traces are unavailable.
