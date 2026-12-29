$good = [ordered]@{
    precedence = @('fn main(){ret (2+3)*4-8-2;}',10,'')
    words = @("fn main(){ # comment`r`n let longname=7; let longname2=9;ret longname2-longname;}",2,'')
    bool = @('fn main(){var ok=1<3;set ok=3<1;if ok {put 65;}ret 0;}',0,'')
    reuse = @('fn main(){if 1=1{let x=2;put x+48;}let x=3;ret x;}',3,'2')
    maximum = @('fn main(){ret 4294967295+1;}',0,'')
}
$oracles = @{answer="OK`n";digits="321`n"}
foreach ($file in Get-ChildItem "$root/examples" -Filter '*.el') {
    if (!$oracles.ContainsKey($file.BaseName)) { throw "Missing oracle for $file" }
    $good[$file.BaseName] = @([IO.File]::ReadAllText($file.FullName),0,$oracles[$file.BaseName])
}
$badSources = [ordered]@{
    immutable = @('fn main(){let x=1;set x=2;ret x;}','E102')
    scope = @('fn main(){if 0=1{let x=1;}ret x;}','E102')
    hidden = @('fn main(){if 0=1{put missing;}ret 0;}','E102')
    missing = @('fn main(){put 0;}','E101')
    duplicate = @('fn main(){var x=0;let x=1;ret x;}','E102')
    cycle = @('fn main(){ret main();}','E102')
    forward = @('fn main(){ret x();}fn x(){ret 0;}','E102')
    number = @('fn main(){ret 4294967296;}','E101')
    grouping = @('fn main(){ret (1+2;}','E101')
    empty = @('fn main(){ret ;}','E101')
    condition = @('fn main(){if 123{}ret 0;}','E103')
    sum = @('fn main(){ret (1<2)+3;}','E103')
    mutation = @('fn main(){var n=0;set n=1=1;ret 0;}','E103')
    returntype = @('fn main(){ret 1<2;}','E103')
    limit = @((' '*8193),'E101')
    invalid = @("fn main(){`n  #`n  ret 1;`n} #`n +",'E101')
}
$frontSource = [IO.File]::ReadAllBytes("$root/compiler/front.eln")
foreach ($stage in $stages) {
    $compiled = Invoke-ElnBinary "$bin/$stage.exe" $frontSource
    if ($compiled.Code -or (Get-ElnHash $compiled.Bytes) -ne (Get-ElnHash ([IO.File]::ReadAllBytes("$bin/front.exe")))) { throw "Frontend differs on $stage" }
}
foreach ($name in @($good.Keys)+@($badSources.Keys)) {
    if ($Filter -and !"front-$name".Contains($Filter)) { continue }
    $case = $good[$name]
    if (!$case) { $case = $badSources[$name] }
    $r = Invoke-ElnBinary "$bin/front.exe" ($encoding.GetBytes($case[0]))
    if ($badSources.Contains($name)) {
        if ($r.Code -ne 1 -or $r.Bytes.Length -or !$r.Diagnostic.StartsWith($case[1])) {
            throw "$name expected $($case[1]) received $($r.Code) $($r.Diagnostic)"
        }
    } else {
        if ($r.Code) { throw "$name $($r.Diagnostic)" }
        $verified = Invoke-ElnBinary "$bin/verify.exe" $r.Bytes
        if ($verified.Code) { throw "IR failure $name $($encoding.GetString($r.Bytes))" }
        $once = Invoke-ElnBinary "$bin/format-checked.exe" ($encoding.GetBytes($case[0]))
        $twice = Invoke-ElnBinary "$bin/format-checked.exe" $once.Bytes
        $after = Invoke-ElnBinary "$bin/front.exe" $once.Bytes
        if ($once.Code -or $twice.Code -or $after.Code -or
            (Get-ElnHash $once.Bytes) -ne (Get-ElnHash $twice.Bytes) -or
            (Get-ElnHash $after.Bytes) -ne (Get-ElnHash $r.Bytes)) { throw "Formatting changed $name" }
        foreach ($stage in $stages) {
            $native = Invoke-ElnBinary "$bin/$stage.exe" $r.Bytes
            Assert-ElnImage $native.Bytes
            $path = "$bin/test-$stage.exe"
            [IO.File]::WriteAllBytes($path,$native.Bytes)
            $run = Invoke-ElnBinary $path @()
            if ($run.Code -ne $case[1] -or $encoding.GetString($run.Bytes) -cne $case[2]) { throw "Unexpected result for $name" }
        }
    }
    $report += @{name="front-$name";status='pass';frontend='front.exe'}
}
$multi = "fn main(){`r`n  put ;`r`n  put ;`r`n  ret 0;}"
$r = Invoke-ElnBinary "$bin/front.exe" ($encoding.GetBytes($multi))
if ($r.Code -ne 1 -or $r.Bytes.Length -or $r.Diagnostic -cne "E101 2:3 @15+3`nE101 3:3 @24+3`n") {
    throw "Recovery or span failure $($r.Diagnostic)"
}
$noise = 'fn main(){'+('put ;'*20)+'ret 0;}'
$r = Invoke-ElnBinary "$bin/front.exe" ($encoding.GetBytes($noise))
if ($r.Code -ne 1 -or $r.Diagnostic.Trim().Split([char]10).Length -ne 8) { throw 'Diagnostic cap failure' }
$snippets = [regex]::Matches([IO.File]::ReadAllText("$root/README.md"),'(?s)```el\r?\n(.*?)```')
if (!$snippets.Count) { throw 'README example missing' }
foreach ($snippet in $snippets) {
    $ir = Invoke-ElnBinary "$bin/front.exe" ($encoding.GetBytes($snippet.Groups[1].Value))
    if ($ir.Code) { throw $ir.Diagnostic }
    $program = Invoke-ElnBinary "$bin/stage3.exe" $ir.Bytes
    Assert-ElnImage $program.Bytes
    [IO.File]::WriteAllBytes("$bin/readme.exe",$program.Bytes)
    $r = Invoke-ElnBinary "$bin/readme.exe" @()
    if ($r.Code -or $encoding.GetString($r.Bytes) -cne "OK`n") { throw 'README example failed' }
}
