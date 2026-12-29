$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
$bin = "$root/bin"
$src = [IO.File]::ReadAllBytes("$root/examples/digits.el")
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/stage3.exe")[0..5119])
foreach ($i in 1..5) {
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $ir = Invoke-ElnBinary "$bin/front.exe" $src
    if ($ir.Code) { throw $ir.Diagnostic }
    $program = Invoke-ElnBinary "$bin/stage3.exe" $ir.Bytes
    $compile = $clock.Elapsed.TotalMilliseconds
    Assert-ElnImage $program.Bytes
    [IO.File]::WriteAllBytes("$bin/digits-bench.exe",$program.Bytes)
    $clock.Restart()
    $run = Invoke-ElnBinary "$bin/digits-bench.exe" @()
    $elapsed = $clock.Elapsed.TotalMilliseconds
    if ($run.Code -or [Text.Encoding]::ASCII.GetString($run.Bytes) -cne "321`n") { throw 'Incorrect output' }
    [pscustomobject]@{
        trial=$i; compileMs=[Math]::Round($compile,2); runMs=[Math]::Round($elapsed,2)
        bytes=$program.Bytes.Length; imageHash=(Get-ElnHash $program.Bytes)
    }
}
