$fixtures = @(Get-Content -LiteralPath "$PSScriptRoot/invalid-ir.txt" -Encoding ascii)
if ($fixtures.Count -lt 11) { throw 'Incomplete invalid IR corpus' }
$control = Invoke-ElnBinary "$bin/verify.exe" ($encoding.GetBytes(':m 0 ;'))
if ($control.Code -ne 0 -or $control.Bytes.Length -or $control.Diagnostic) {
    throw 'IR verifier failed the valid control'
}
foreach ($ir in $fixtures) {
    if (!$ir.StartsWith(':m ')) { throw "Malformed IR fixture: $ir" }
    $r = Invoke-ElnBinary "$bin/verify.exe" ($encoding.GetBytes($ir))
    if ($r.Code -ne 1 -or $r.Bytes.Length -or $r.Diagnostic -cne "E201`n") {
        throw "Expected exit 1, empty stdout and E201 for $ir"
    }
}
$rejectedIRCount = $fixtures.Count
if (!$SummaryJson) { Write-Host "Rejected $($fixtures.Count) invalid IR cases" }
