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
$inputText = [IO.File]::ReadAllText("$PSScriptRoot/lexer-input.txt")
foreach ($ending in 'lf','crlf') {
    $text = $inputText
    $oracle = 'lexer-expected.txt'
    if ($ending -eq 'crlf') {
        $text = $text.Replace("`n","`r`n")
        $oracle = 'lexer-crlf-expected.txt'
    }
    $result = Invoke-ElnBinary "$bin/lexer-test.exe" ([Text.Encoding]::ASCII.GetBytes($text))
    $expected = [IO.File]::ReadAllText("$PSScriptRoot/$oracle")
    if ($result.Code -or $result.Bytes.Length -or $result.Diagnostic -cne $expected) {
        throw "Unexpected $ending lexer stream (exit $($result.Code)) $($result.Diagnostic)"
    }
}

# Invalid input after a valid prefix must not leak partial tokens.
$seen = @{}
foreach ($row in Get-Content -LiteralPath "$PSScriptRoot/lexer-invalid.txt" -Encoding ascii) {
    if ($row -cnotmatch '^([a-z]+) ((?:[0-9A-F]{2})+)$' -or $seen.ContainsKey($Matches[1])) {
        throw "Invalid lexer fixture $row"
    }
    $name = $Matches[1]
    $seen[$name] = $true
    $result = Invoke-ElnBinary "$bin/lexer-test.exe" ([Convert]::FromHexString($Matches[2]))
    if ($result.Code -ne 1 -or $result.Bytes.Length -or $result.Diagnostic.Length) {
        throw "Lexer must reject $name with exit 1 and empty streams"
    }
}
if ($seen.Count -lt 5) { throw 'Incomplete lexer rejection corpus' }
