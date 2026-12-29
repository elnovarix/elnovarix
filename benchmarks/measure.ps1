param([switch]$SummaryJson)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
$bin = "$root/bin"
$src = [IO.File]::ReadAllBytes("$root/examples/digits.el")
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/stage3.exe")[0..5119])
$trials = foreach ($i in 1..5) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $ir = Invoke-ElnBinary "$bin/front.exe" $src
    if ($ir.Code -or $ir.Diagnostic) { throw $ir.Diagnostic }
    $program = Invoke-ElnBinary "$bin/stage3.exe" $ir.Bytes
    $compile = $clock.Elapsed.TotalMilliseconds
    if ($program.Code -or $program.Diagnostic) { throw "Stage 3 failed with exit $($program.Code)" }
    Assert-ElnImage $program.Bytes
    $digest = Get-ElnHash $program.Bytes
    if ($i -eq 1) { $baseline = $digest }
    if ($digest -ne $baseline) { throw 'Image changed across trials' }
    [IO.File]::WriteAllBytes("$bin/digits-bench.exe",$program.Bytes)
    $clock.Restart()
    $run = Invoke-ElnBinary "$bin/digits-bench.exe" @()
    $elapsed = $clock.Elapsed.TotalMilliseconds
    if ($run.Code -or $run.Diagnostic -or [Text.Encoding]::ASCII.GetString($run.Bytes) -cne "321`n") { throw 'Incorrect output' }
    [pscustomobject]@{
        trial=$i; compileMs=[Math]::Round($compile,2); runMs=[Math]::Round($elapsed,2)
        bytes=$program.Bytes.Length; imageHash=$digest
    }
}
if ($SummaryJson) {
    ConvertTo-Json -InputObject $trials -Compress
} else {
    $trials
}
