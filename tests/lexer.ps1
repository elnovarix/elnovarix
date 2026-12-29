# Replace only the entry point, keeping the production lexer and cursor.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
$bin = "$root/bin"
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/elnovarixc.exe")[0..5119])
$front = [IO.File]::ReadAllText("$root/compiler/front.eln")
$parts = [regex]::Split($front,'(?m)^:m\r?$')
if ($parts.Count -ne 2) { throw 'Expected one frontend entry point' }
$source = $parts[0] + [IO.File]::ReadAllText("$PSScriptRoot/lexer-main.eln")
$probe = Invoke-ElnBinary "$bin/stage3.exe" ([Text.Encoding]::ASCII.GetBytes($source))
if ($probe.Code -or $probe.Diagnostic) { throw "Lexer probe compilation failed $($probe.Diagnostic)" }
Assert-ElnImage $probe.Bytes
[IO.File]::WriteAllBytes("$bin/lexer-test.exe",$probe.Bytes)
$result = Invoke-ElnBinary "$bin/lexer-test.exe" ([IO.File]::ReadAllBytes("$PSScriptRoot/lexer-input.txt"))
$expected = [IO.File]::ReadAllText("$PSScriptRoot/lexer-expected.txt")
if ($result.Code -or $result.Bytes.Length -or $result.Diagnostic -cne $expected) {
    throw "Unexpected lexer stream (exit $($result.Code)) $($result.Diagnostic)"
}
