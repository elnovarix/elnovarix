$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
. "$root/tools/packages.ps1"
$testDir = Join-Path "$root/bin" ("package-"+[guid]::NewGuid())
Copy-Item "$PSScriptRoot/package" $testDir -Recurse
$file = "$testDir/elnovarix.json"
function Assert-Rejection([string]$Reason) {
    try { $null = Get-ElnPackage $file } catch {
        if ($_.Exception.Message.Contains($Reason)) { return }
        throw
    }
    throw "Failed to reject $Reason"
}
try {
    $first = Get-ElnPackage $file
    $expected = [IO.File]::ReadAllBytes("$PSScriptRoot/package-unit.txt")
    foreach ($ending in "`n","`r`n") {
        foreach ($name in 'elnovarix.json','elnovarix.lock','numbers.el','main.el') {
            $text = Read-ElnPackageText "$PSScriptRoot/package/$name"
            [IO.File]::WriteAllText("$testDir/$name",$text.Replace("`n",$ending),[Text.Encoding]::ASCII)
        }
        [byte[]]$unit = Get-ElnPackage $file
        if (![Linq.Enumerable]::SequenceEqual($expected,$unit)) {
            throw "Unexpected package bytes with $($ending.Length)-byte line endings"
        }
    }
    $null = Get-ElnPackage $file -Update
    if ((Get-ElnHash $first) -ne (Get-ElnHash (Get-ElnPackage $file))) { throw 'Unstable resolution' }
    $value = & "$root/elnovarix.ps1" run $file
    if ($LASTEXITCODE -or $value -cne '*') { throw 'Package execution failed' }
    Add-Content "$testDir/main.el" '# changed'
    Assert-Rejection 'integrity mismatch'
    Set-Content "$testDir/main.el" 'fn main(){ret six();}'
    Assert-Rejection 'not visible'
    $spec = Get-Content $file -Raw | ConvertFrom-Json
    $spec.modules.numbers.imports = @('main')
    $spec | ConvertTo-Json -Depth 8 | Set-Content $file
    Assert-Rejection 'cycle'
    $spec.modules.main.imports = @('../escape')
    $spec | ConvertTo-Json -Depth 8 | Set-Content $file
    Assert-Rejection 'Unknown module'
    Write-Host 'Package checks passed'
} finally {
    if ((Split-Path $testDir) -eq "$root/bin" -or (Split-Path $testDir) -eq (Join-Path $root bin)) {
        Remove-Item -LiteralPath $testDir -Recurse -Force
    }
}
