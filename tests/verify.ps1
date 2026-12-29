param([string]$Filter = '')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
& "$root/build.ps1"
. "$root/tools/process.ps1"
$bin = "$root/bin"
$stages = @('elnovarixc','stage1','stage2','stage3')
$script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/elnovarixc.exe")[0..5119])
$encoding = [Text.Encoding]::ASCII
$cases = [ordered]@{}
$answers = @{count="OK`n321`n";letter="A`n";squares="55`n";echo="A`0B`n"}
foreach ($file in Get-ChildItem "$root/examples" -Filter '*.eln') {
    if (!$answers.ContainsKey($file.BaseName)) { throw "Missing oracle for $file" }
    $cases[$file.BaseName] = @([IO.File]::ReadAllText($file.FullName),$answers[$file.BaseName],0)
}
$cases['locals'] = @(':a 2 A 9 Z a z + ; :m 7 A @a a + ;','',18)
$cases['overflow'] = @(':m 4294967295 1 + ;','',0)
$cases['shift'] = @(':m 16777216 / / / ;','',1)
$cases['memory'] = @(':m 65535 65 ! 131071 ? . 0 ? ;','A',0)
$cases['nested'] = @(':m 2 A ( a | 2 B ( b | a b = [ 88 . ] b 1 - B ) a 1 - A ) 0 ;','XX',0)
$cases['skip'] = @(':m 0 [ 88 . ] ( 0 | 89 . ) 0 ;','',0)
$cases['return'] = @(':a 9 ; :b @a 2 * ; :m @b @a + ;','',27)
$cases['limits'] = @(':m 4294967295 0 > 65535 255 & + 255 - ;','',1)
$cases['tight'] = @(':m65.0;','A',0)
$invalid = @('','0',':x 0 ;',':m ;',':m 1 2 ;',':m 0 ; :m 0 ;',':m 4294967296 ;',':m 99999999999 ;',':m @x ;',':m @m ;',':m @z ; :z 0 ;',':m 1 [ 1 ] 0 ;',':m 0 [ 0 ;',':m ( 1 ) 0 ;',':m ] 0 ;',':m ) 0 ;',':m 1 | 0 ;',':m + ;',':m Z 0 ;',':m 1',':m 0 # ;',':m @',':M 0 ;',':m 0 ; :',':m 1 [ 1 ) 0 ;',':m ( 1 | 1 | ) 0 ;',":m`0 0 ;",(':m '+('0 _ '*4700)+'0 ;'),(':m '+('('*4097)+'0 ;'))
for ($i=0;$i -lt $invalid.Count;$i++) { $cases["invalid-$i"] = @($invalid[$i],$null,-1) }
$rng = [Random]::new(2048)
foreach ($i in 1..16) {
    $left = $rng.Next(1,100)
    $right = $rng.Next(1,100)
    $cases["arithmetic-$i"] = @(":m $left $right * 255 & ;",'',(($left*$right) -band 255))
    $garbage = [byte[]]::new($rng.Next(1,100))
    $rng.NextBytes($garbage)
    $cases["bytes-$i"] = @([byte[]](@(58,109,32)+$garbage+@(255)),$null,-1)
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
        if ($run.Code -ne $code -or $run.Diagnostic -or $encoding.GetString($run.Bytes) -cne $expected) {
            throw "$stage $name returned $($run.Code), expected $code"
        }
    }
    if ($code -ge 0) {
        $once = Invoke-ElnBinary "$bin/format.exe" $src
        $twice = Invoke-ElnBinary "$bin/format.exe" $once.Bytes
        $again = Invoke-ElnBinary "$bin/stage3.exe" $once.Bytes
        if ($once.Code -or $twice.Code -or (Get-ElnHash $once.Bytes) -ne (Get-ElnHash $twice.Bytes) -or
            (Get-ElnHash $again.Bytes) -ne $baseline) { throw "Formatting changed $name" }
    }
    $report += @{name=$name; stages=$stages; status='pass'}
}
. "$PSScriptRoot/front.ps1"
if (!$report.Count) { throw 'No tests selected' }
$bad = [IO.File]::ReadAllBytes("$bin/stage3.exe")
$bad[0] = 0
foreach ($image in @($bad,[byte[]]@(77,90))) {
    $failed = $false
    try { Assert-ElnImage $image } catch { $failed = $true }
    if (!$failed) { throw 'Invalid PE envelope accepted' }
}
ConvertTo-Json -InputObject $report -Depth 4 | Set-Content "$bin/results.json"
Write-Host "$($report.Count) cases passed across stages 0-3"
