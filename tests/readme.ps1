# Keep documentation checks separate from the fixture totals.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
$bin = "$root/bin"
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/elnovarixc.exe")[0..5119])
$expected = [Text.Encoding]::ASCII.GetBytes("OK`n")
$state = 'outside'
$count = 0
$source = [Text.StringBuilder]::new()
foreach ($line in [IO.File]::ReadAllLines("$root/README.md")) {
    if ($state -eq 'outside') {
        if ($line -ceq '```el') {
            $state = 'example'
            $null = $source.Clear()
        } elseif ($line.StartsWith('```')) { $state = 'other' }
        continue
    }
    if ($line -cne '```') {
        if ($state -eq 'example') { $null = $source.Append($line).Append("`n") }
        continue
    }
    $example = $state -eq 'example'
    $state = 'outside'
    if (!$example) { continue }

    $count++
    $ir = Invoke-ElnBinary "$bin/front.exe" ([Text.Encoding]::UTF8.GetBytes($source.ToString()))
    if ($ir.Code -or $ir.Diagnostic) { throw "README example $count frontend failed ($($ir.Code)) $($ir.Diagnostic)" }
    $verified = Invoke-ElnBinary "$bin/verify.exe" $ir.Bytes
    if ($verified.Code -or $verified.Diagnostic -or $verified.Bytes.Length) {
        throw "README example $count IR verification failed ($($verified.Code)) $($verified.Diagnostic)"
    }
    $program = Invoke-ElnBinary "$bin/stage3.exe" $ir.Bytes
    if ($program.Code -or $program.Diagnostic) { throw "README example $count compilation failed ($($program.Code)) $($program.Diagnostic)" }
    Assert-ElnImage $program.Bytes
    [IO.File]::WriteAllBytes("$bin/readme.exe",$program.Bytes)
    $run = Invoke-ElnBinary "$bin/readme.exe" @()
    if ($run.Code -or $run.Diagnostic -or ![Linq.Enumerable]::SequenceEqual($expected,$run.Bytes)) {
        throw "README example $count execution failed ($($run.Code)) $($run.Diagnostic)"
    }
}
if ($state -eq 'example') { throw 'Unclosed README example' }
if (!$count) { throw 'README example missing' }
