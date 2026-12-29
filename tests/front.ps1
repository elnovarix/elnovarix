& "$PSScriptRoot/lexer.ps1"
$good = [ordered]@{}
$examples = @{}
foreach ($row in Get-Content -LiteralPath "$PSScriptRoot/front-valid.txt" -Encoding ascii) {
    $id,$exitValue,$stdout,$source = $row.Split('|',4)
    if (!$source -or $id -cnotmatch '^[a-z]+$' -or $good.Contains($id) -or
        $exitValue -cnotmatch '^(0|[1-9][0-9]?)$') { throw "Invalid frontend fixture $row" }
    if ($source -ceq '@example') {
        $source = [IO.File]::ReadAllText("$root/examples/$id.el")
        $examples[$id] = $true
    } else {
        $source = $source.Replace('\r',"`r").Replace('\n',"`n")
    }
    $good[$id] = @($source,[int]$exitValue,$stdout.Replace('\n',"`n"))
}
if ($good.Count -lt 8) { throw 'Incomplete successful frontend corpus' }
foreach ($file in Get-ChildItem "$root/examples" -Filter '*.el') {
    if (!$examples.ContainsKey($file.BaseName)) { throw "Missing oracle for $file" }
}
$badSources = [ordered]@{}
foreach ($row in Get-Content -LiteralPath "$PSScriptRoot/front-errors.txt" -Encoding ascii) {
    $id,$expected,$source = $row.Split('|',3)
    if (!$source -or $id -cnotmatch '^[a-z]+$' -or $badSources.Contains($id) -or $good.Contains($id)) {
        throw "Invalid frontend fixture $row"
    }
    if ($source -ceq '@spaces8193') { $source = ' ' * 8193 }
    $source = $source.Replace('\r',"`r").Replace('\n',"`n")
    $badSources[$id] = @($source, ($expected.Replace(';',"`n")+"`n"))
}
if ($badSources.Count -lt 18) { throw 'Incomplete frontend diagnostic corpus' }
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
        if ($r.Code -ne 1 -or $r.Bytes.Length -or $r.Diagnostic -cne $case[1]) {
            throw "$name expected $($case[1]) received $($r.Code) $($r.Diagnostic)"
        }
    } else {
        if ($r.Code -or $r.Diagnostic) { throw "$name $($r.Diagnostic)" }
        $verified = Invoke-ElnBinary "$bin/verify.exe" $r.Bytes
        if ($verified.Code -or $verified.Diagnostic -or $verified.Bytes.Length) { throw "IR failure $name $($encoding.GetString($r.Bytes))" }
        $once = Invoke-ElnBinary "$bin/format-checked.exe" ($encoding.GetBytes($case[0]))
        $twice = Invoke-ElnBinary "$bin/format-checked.exe" $once.Bytes
        $after = Invoke-ElnBinary "$bin/front.exe" $once.Bytes
        if ($once.Code -or $twice.Code -or $after.Code -or $once.Diagnostic -or $twice.Diagnostic -or $after.Diagnostic -or
            (Get-ElnHash $once.Bytes) -ne (Get-ElnHash $twice.Bytes) -or
            (Get-ElnHash $after.Bytes) -ne (Get-ElnHash $r.Bytes)) { throw "Formatting changed $name" }
        $nativeHash = $null
        foreach ($stage in $stages) {
            $native = Invoke-ElnBinary "$bin/$stage.exe" $r.Bytes
            if ($native.Code -or $native.Diagnostic) { throw "$stage failed to compile $name" }
            Assert-ElnImage $native.Bytes
            $digest = Get-ElnHash $native.Bytes
            if ($nativeHash -and $digest -ne $nativeHash) { throw "Image mismatch for $name on $stage" }
            $nativeHash = $digest
            $path = "$bin/test-$stage.exe"
            [IO.File]::WriteAllBytes($path,$native.Bytes)
            $run = Invoke-ElnBinary $path @()
            if ($run.Diagnostic -or $run.Code -ne $case[1] -or $encoding.GetString($run.Bytes) -cne $case[2]) { throw "Unexpected result for $name" }
        }
    }
    $report += @{name="front-$name";status='pass';frontend='front.exe'}
}
& "$PSScriptRoot/readme.ps1"
