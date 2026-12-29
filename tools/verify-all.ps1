param([switch]$Json)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$checks = [ordered]@{}
function Add-Result($Name, $Status, $Detail) {
    $checks[$Name] = [ordered]@{status=$Status; detail=$Detail}
}
function Get-BootstrapDigests {
    $digests = [ordered]@{}
    foreach ($key in 'seed','stage1','stage2','stage3') {
        $file = if ($key -eq 'seed') { 'elnovarixc' } else { $key }
        $hash = Get-FileHash -LiteralPath "$root/bin/$file.exe" -Algorithm SHA256 -ErrorAction Stop
        $digests[$key] = $hash.Hash.ToLowerInvariant()
    }
    if ($digests.stage1 -ne $digests.stage2 -or $digests.stage2 -ne $digests.stage3) {
        throw 'Bootstrap stage digests differ'
    }
    return $digests
}
function Get-BenchmarkSummary([string]$OutputText) {
    $rows = ConvertFrom-Json -InputObject $OutputText -NoEnumerate
    if ($rows -isnot [array] -or $rows.Count -ne 5) { throw 'Expected five benchmark trials' }
    $digest = $rows[0].imageHash
    if ($digest -isnot [string] -or $digest -notmatch '^[a-f0-9]{64}$') { throw 'Invalid benchmark digest' }
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $row = $rows[$i]
        if ($row.trial -isnot [long] -or $row.trial -ne ($i + 1) -or
            $row.bytes -isnot [long] -or $row.bytes -ne 33280 -or $row.imageHash -cne $digest) {
            throw 'Invalid benchmark order, image size or digest'
        }
        foreach ($field in 'compileMs','runMs') {
            $value = $row.$field
            if (($value -isnot [double] -and $value -isnot [long]) -or
                ![double]::IsFinite($value) -or $value -lt 0) { throw "Invalid benchmark timing for $field" }
        }
    }
    return [ordered]@{
        trialCount=$rows.Count; unit='ms'; compile=$rows.compileMs; run=$rows.runMs
        bytes=$rows[0].bytes; imageHash=$digest.ToLowerInvariant()
    }
}
function Invoke-Check($Name, $Script, [string[]]$Options = @()) {
    $file = Join-Path $root $Script
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
        Add-Result $Name blocked "Missing $Script"
        return
    }
    # Isolate exit codes, including intentional negative tests in the CLI suite.
    $PSNativeCommandUseErrorActionPreference = $false
    try {
        $log = & pwsh -NoLogo -NoProfile -File $file @Options 2>&1
        $code = $LASTEXITCODE
        $detail = ($log | Out-String -Width 180).Trim()
        if ($code -ne 0) {
            Add-Result $Name failed "Exit $code. $detail"
            return
        }
        if ($Name -eq 'bootstrap') {
            $digests = Get-BootstrapDigests
            Add-Result $Name passed $detail
            $checks[$Name].sha256 = $digests
        } elseif ($Name -eq 'benchmarks') {
            $samples = Get-BenchmarkSummary $detail
            Add-Result $Name passed "$($samples.trialCount) trials in ms. Compile [$($samples.compile -join ' | ')] Run [$($samples.run -join ' | ')]"
            $checks[$Name].measurements = $samples
        } elseif ($Name -eq 'conformance') {
            # Only accept evidence from this child process, never an old results.json.
            $summary = ConvertFrom-Json -InputObject $detail
            $counts = [ordered]@{}
            foreach ($key in 'seed','frontend','rejectedIR') {
                $value = $summary.$key
                if ($value -isnot [long] -or $value -lt 1) { throw "Invalid conformance count for $key" }
                $counts[$key] = $value
            }
            if ($summary.fuzzSeed -isnot [long] -or $summary.fuzzSeed -lt 1 -or $summary.fuzzSeed -gt 999999999 -or
                $summary.generated -isnot [long] -or $summary.generated -ne 8 -or $summary.generated -gt $counts.seed) {
                throw 'Invalid arithmetic replay metadata'
            }
            Add-Result $Name passed "$($counts.seed) seed and $($counts.frontend) frontend cases passed. Rejected $($counts.rejectedIR) invalid IR cases. Arithmetic seed $($summary.fuzzSeed) generated $($summary.generated) cases"
            $checks[$Name].counts = $counts
            $checks[$Name].fuzz = [ordered]@{seed=$summary.fuzzSeed; generated=$summary.generated}
        } else {
            Add-Result $Name passed $detail
        }
    } catch { Add-Result $Name failed $_.Exception.Message }
}
$runtime = [Runtime.InteropServices.RuntimeInformation]
$observed = "Observed $($runtime::OSDescription) (OS $($runtime::OSArchitecture), process $($runtime::ProcessArchitecture)). PowerShell $($PSVersionTable.PSVersion)"
if (!$IsWindows -or $runtime::OSArchitecture -ne 'X64') {
    Add-Result environment blocked "$observed. Requires Windows x64"
} elseif ($PSVersionTable.PSVersion -lt [version]'7.4') {
    Add-Result environment blocked "$observed. Requires PowerShell 7.4+"
} elseif (!(Get-Command pwsh -CommandType Application -ErrorAction SilentlyContinue)) {
    Add-Result environment blocked "$observed. Missing pwsh on PATH"
} else {
    Add-Result environment passed $observed
}
if ($checks.environment.status -eq 'passed') {
    Invoke-Check docs tests/docs.ps1
    Invoke-Check packageIntegrity tests/package-integrity.ps1
    Invoke-Check bootstrap build.ps1
} else {
    foreach ($name in 'docs','packageIntegrity','bootstrap') { Add-Result $name blocked 'Environment unavailable' }
}
foreach ($suite in 'conformance','cli','packages','benchmarks') {
    if ($checks.bootstrap.status -ne 'passed') {
        Add-Result $suite blocked 'Requires a successful bootstrap'
        continue
    }
    if ($suite -eq 'packages' -and $checks.packageIntegrity.status -ne 'passed') {
        Add-Result $suite blocked 'Requires a verified package fixture'
        continue
    }
    switch ($suite) {
        conformance { Invoke-Check $suite tests/verify.ps1 @('-SkipBuild','-SummaryJson') }
        cli { Invoke-Check $suite tests/cli.ps1 }
        packages { Invoke-Check $suite tests/packages.ps1 }
        benchmarks { Invoke-Check $suite benchmarks/measure.ps1 @('-SummaryJson') }
    }
}
Add-Result editor skipped 'External integration in elnovarix/vscode-elnovarix'
Add-Result setupAction skipped 'External integration in elnovarix/setup-elnovarix'
$ok = @($checks.Values | Where-Object { $_.status -notin 'passed','skipped' }).Count -eq 0
if ($Json) {
    [ordered]@{schema=1; target='windows-x64'; ok=$ok; checks=$checks} | ConvertTo-Json -Depth 5 -Compress
} else {
    foreach ($entry in $checks.GetEnumerator()) {
        if ($entry.Value.sha256) {
            $hashes = $entry.Value.sha256
            "[passed] bootstrap  SHA-256 seed=$($hashes.seed) stages1-3=$($hashes.stage1)"
        } else {
            "[$($entry.Value.status)] $($entry.Key)  $($entry.Value.detail)"
        }
    }
}
if (!$ok) { exit 1 }
exit 0
