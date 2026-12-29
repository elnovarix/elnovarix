param([string]$Filter = '', [switch]$SkipBuild, [switch]$SummaryJson)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
if (!$SkipBuild) {
    if ($SummaryJson) { & "$root/build.ps1" 6>$null }
    else { & "$root/build.ps1" }
}
. "$root/tools/process.ps1"
$bin = "$root/bin"
$stages = @('elnovarixc','stage1','stage2','stage3')
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/elnovarixc.exe")[0..5119])
$encoding = [Text.Encoding]::ASCII
$cases = [ordered]@{}
$examples = @{}
foreach ($row in Get-Content -LiteralPath "$PSScriptRoot/seed-valid.txt" -Encoding ascii) {
    $id,$exitCode,$hex,$source = $row.Split('|',4)
    if ($id -cnotmatch '^[a-z]+$' -or $cases.Contains($id) -or !$source -or
        $exitCode -cnotmatch '^(0|[1-9][0-9]?)$' -or $hex -cnotmatch '^([A-F0-9]{2})*$') {
        throw "Invalid seed fixture $row"
    }
    if ($source -ceq '@example') {
        $examples[$id] = $true
        $source = [IO.File]::ReadAllText("$root/examples/$id.eln")
    }
    $cases[$id] = @($source,$hex,[int]$exitCode)
}
if ($cases.psbase.Count -lt 14) { throw 'Incomplete successful seed corpus' }
foreach ($file in Get-ChildItem "$root/examples" -Filter '*.eln') {
    if (!$examples.ContainsKey($file.BaseName)) { throw "Missing oracle for $file" }
}
$seedErrors = @{}
foreach ($row in Get-Content -LiteralPath "$PSScriptRoot/seed-errors.txt" -Encoding ascii) {
    $id,$location,$source = $row.Split('|',3)
    if ($id -cne [string]$seedErrors.Count -or !$source -or $location -cnotmatch '^[0-9]+:[0-9]+ @[0-9]+$') {
        throw "Malformed seed rejection fixture $row"
    }
    $source = switch -CaseSensitive ($source) {
        '@empty' { '' }
        '@budget' { ':m '+('0 _ '*4700)+'0 ;' }
        '@nesting' { ':m '+('('*4097)+'0 ;' }
        default { $source.Replace('\0',"`0").Replace('\r',"`r").Replace('\n',"`n") }
    }
    $seedErrors["invalid-$id"] = "E001 $location`n"
    $cases["invalid-$id"] = @($source,$null,-1)
}
if ($seedErrors.Count -lt 31) { throw 'Incomplete seed rejection corpus' }
$corpus = @(Get-Content -LiteralPath "$PSScriptRoot/seed-corpus.txt" -Encoding ascii)
if ($corpus.Count -ne 16) { throw 'Expected 16 seed corpus rows' }
$i = 0
foreach ($row in $corpus) {
    $i++
    if ($row -cnotmatch '^([1-9][0-9]?) ([1-9][0-9]?) ((?:[0-9A-F]{2}){1,99})$') {
        throw "Malformed seed corpus row $i"
    }
    $left = [int]$Matches[1]
    $right = [int]$Matches[2]
    $garbage = [Convert]::FromHexString($Matches[3])
    $cases["arithmetic-$i"] = @(":m $left $right * 255 & ;",'',(($left*$right) -band 255))
    $cases["bytes-$i"] = @([byte[]](@(58,109,32)+$garbage+@(255)),$null,-1)
}
# Match the bounded arithmetic generator in seed-valid.sh. Only the low six
# bits affect the result, so the oracle can reduce after each operation.
$fuzzSeed = $env:ELN_FUZZ_SEED
if ([string]::IsNullOrEmpty($fuzzSeed)) { $fuzzSeed = '1729' }
if ($fuzzSeed -cnotmatch '^[1-9][0-9]{0,8}\z') { throw 'ELN_FUZZ_SEED must be 1..999999999' }
function Get-ArithmeticRows([long]$Seed) {
    [long]$state = $Seed
    foreach ($index in 1..8) {
        $source = ':m 0'
        $value = 0
        foreach ($step in 1..6) {
            $state = ($state * 48271) % 2147483647
            $operand = $state % 65536
            $op = @('+','-','*','&')[($state -shr 16) -band 3]
            $source += " $operand $op"
            $value = switch ($op) {
                '+' { ($value + $operand) -band 63 }
                '-' { ($value - $operand) -band 63 }
                '*' { ($value * $operand) -band 63 }
                '&' { $value -band $operand }
            }
        }
        "fuzz-$Seed-$index|$value||$source 63 & ;"
    }
}
$generated = @(Get-ArithmeticRows 1729)
$replay = $encoding.GetBytes(($generated -join "`n")+"`n")
if (![Linq.Enumerable]::SequenceEqual($replay,[IO.File]::ReadAllBytes("$PSScriptRoot/seed-replay.txt"))) {
    throw 'Arithmetic replay mismatch'
}
if ($fuzzSeed -ne '1729') { $generated = @(Get-ArithmeticRows $fuzzSeed) }
foreach ($row in $generated) {
    $id,$exitCode,$hex,$source = $row.Split('|',4)
    $cases[$id] = @($source,$hex,[int]$exitCode)
}
$report = @()
foreach ($name in $cases.Keys) {
    if ($Filter -and !$name.Contains($Filter)) { continue }
    $src,$expected,$code = $cases[$name]
    if ($src -is [string]) { $src = $encoding.GetBytes($src) }
    $baseline = $null
    foreach ($stage in $stages) {
        $r = Invoke-ElnBinary "$bin/$stage.exe" $src
        if ($code -eq -1) {
            if ($r.Code -ne 1 -or $r.Bytes.Length -or $r.Diagnostic -notmatch '^E001 ') {
                throw "$stage accepted or crashed on $name ($($r.Code))"
            }
            if ($seedErrors.ContainsKey($name)) {
                $message = if ($stage -eq 'elnovarixc') { "E001 invalid seed source`n" } else { $seedErrors[$name] }
                if ($r.Diagnostic -cne $message) { throw "$stage $name expected $message received $($r.Diagnostic)" }
            }
            continue
        }
        if ($r.Code -or $r.Diagnostic) { throw "$stage $name $($r.Diagnostic)" }
        Assert-ElnImage $r.Bytes
        $digest = Get-ElnHash $r.Bytes
        if ($baseline -and $digest -ne $baseline) { throw "Differential failure $stage $name" }
        $baseline = $digest
        $path = "$bin/test-$stage.exe"
        [IO.File]::WriteAllBytes($path,$r.Bytes)
        $run = Invoke-ElnBinary $path ($encoding.GetBytes("A`0B`n"))
        if ($run.Code -ne $code -or $run.Diagnostic -or [Convert]::ToHexString($run.Bytes) -cne $expected) {
            throw "$stage $name returned $($run.Code), expected $code"
        }
    }
    if ($code -ge 0) {
        $once = Invoke-ElnBinary "$bin/format.exe" $src
        $twice = Invoke-ElnBinary "$bin/format.exe" $once.Bytes
        $again = Invoke-ElnBinary "$bin/stage3.exe" $once.Bytes
        if ($once.Code -or $twice.Code -or $again.Code -or $once.Diagnostic -or $twice.Diagnostic -or $again.Diagnostic -or
            (Get-ElnHash $once.Bytes) -ne (Get-ElnHash $twice.Bytes) -or
            (Get-ElnHash $again.Bytes) -ne $baseline) { throw "Formatting changed $name" }
    }
    $report += @{name=$name; stages=$stages; status='pass'}
}
$seedCount = $report.Count
. "$PSScriptRoot/front.ps1"
. "$PSScriptRoot/ir.ps1"
if (!$report.Count) { throw 'No tests selected' }
$bad = [IO.File]::ReadAllBytes("$bin/stage3.exe")
$bad[0] = 0
foreach ($image in @($bad,[byte[]]@(77,90))) {
    $failed = $false
    try { Assert-ElnImage $image } catch { $failed = $true }
    if (!$failed) { throw 'Invalid PE envelope accepted' }
}
ConvertTo-Json -InputObject $report -Depth 4 | Set-Content "$bin/results.json"
if ($SummaryJson) {
    [ordered]@{
        seed = $seedCount
        frontend = $report.Count - $seedCount
        rejectedIR = $rejectedIRCount
        fuzzSeed = [int]$fuzzSeed
        generated = @($report | Where-Object { $_.name -like 'fuzz-*' }).Count
    } | ConvertTo-Json -Compress
} else {
    Write-Host "$($report.Count) cases passed in the seed and frontend suites"
}
