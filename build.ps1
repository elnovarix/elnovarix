$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/tools/process.ps1"
& "$PSScriptRoot/bootstrap/recover.ps1"
$bin = "$PSScriptRoot/bin"
$compiler = "$bin/elnovarixc.exe"
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes($compiler)[0..5119])
$source = [IO.File]::ReadAllBytes("$PSScriptRoot/compiler/seed.eln")
foreach ($n in 1..3) {
    $result = Invoke-ElnBinary $compiler $source
    if ($result.Code -or $result.Diagnostic) { throw "Stage $n failed $($result.Diagnostic)" }
    Assert-ElnImage $result.Bytes
    $hash = Get-ElnHash $result.Bytes
    if ($n -gt 1 -and $hash -ne $previousHash) { throw "Stage $n differs" }
    $previousHash = $hash
    $compiler = "$bin/stage$n.exe"
    [IO.File]::WriteAllBytes($compiler,$result.Bytes)
    Write-Host "Stage $n $hash"
}
$format = Invoke-ElnBinary $compiler ([IO.File]::ReadAllBytes("$PSScriptRoot/tools/format.eln"))
if ($format.Code) { throw $format.Diagnostic }
Assert-ElnImage $format.Bytes
[IO.File]::WriteAllBytes("$bin/format.exe",$format.Bytes)
$front = Invoke-ElnBinary $compiler ([IO.File]::ReadAllBytes("$PSScriptRoot/compiler/front.eln"))
if ($front.Code) { throw $front.Diagnostic }
Assert-ElnImage $front.Bytes
[IO.File]::WriteAllBytes("$bin/front.exe",$front.Bytes)

$checked = Invoke-ElnBinary $compiler ([IO.File]::ReadAllBytes("$PSScriptRoot/tools/format-checked.eln"))
if ($checked.Code) { throw $checked.Diagnostic }
Assert-ElnImage $checked.Bytes
[IO.File]::WriteAllBytes("$bin/format-checked.exe",$checked.Bytes)

$verifier = Invoke-ElnBinary $compiler ([IO.File]::ReadAllBytes("$PSScriptRoot/compiler/verify.eln"))
if ($verifier.Code) { throw $verifier.Diagnostic }
Assert-ElnImage $verifier.Bytes
[IO.File]::WriteAllBytes("$bin/verify.exe",$verifier.Bytes)
