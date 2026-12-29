# Exercise the driver in a disposable tree. Never damage a real seed or test suite.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$fixture = Join-Path $root "bin/verify-$([guid]::NewGuid())"
$null = New-Item -ItemType Directory -Force "$fixture/tools","$fixture/tests","$fixture/benchmarks"
try {
    Copy-Item "$root/elnovarix.ps1" $fixture
    Copy-Item "$root/tools/verify-all.ps1" "$fixture/tools"
    $driver = "$fixture/elnovarix.ps1"
    $null = New-Item -ItemType Directory "$fixture/bin"
    Set-Content "$fixture/bin/elnovarixc.exe" 'seed' -NoNewline
    foreach ($n in 1..3) { Set-Content "$fixture/bin/stage$n.exe" 'stage' -NoNewline }
    foreach ($path in 'build.ps1','tests/docs.ps1','tests/cli.ps1','tests/packages.ps1') {
        Set-Content "$fixture/$path" 'Write-Host "fixture output"'
    }

    $summaryScript = 'Write-Output ''{"seed":17,"frontend":3,"rejectedIR":2,"fuzzSeed":42,"generated":8}'''
    Set-Content "$fixture/tests/verify.ps1" $summaryScript
    $benchmarkScript = @'
param([switch]$SummaryJson)
if (!$SummaryJson) { exit 3 }
1..5 | ForEach-Object {
    [pscustomobject]@{trial=$_; compileMs=($_ + 0.25); runMs=0; bytes=33280; imageHash=('A' * 64)}
} | ConvertTo-Json -Compress
'@
    Set-Content "$fixture/benchmarks/measure.ps1" $benchmarkScript
    Set-Content "$fixture/tests/packages.ps1" 'Set-Content "$PSScriptRoot/unexpected" "ran"'
    foreach ($status in 'blocked','failed') {
        if ($status -eq 'failed') { Set-Content "$fixture/tests/package-integrity.ps1" 'exit 7' }
        $output = & pwsh -NoProfile -File $driver verify --all --json
        $code = $LASTEXITCODE
        $report = $output | ConvertFrom-Json
        if ($code -ne 1 -or $report.ok -or $report.checks.packageIntegrity.status -ne $status -or
            $report.checks.packages.status -ne 'blocked' -or
            $report.checks.packages.detail -ne 'Requires a verified package fixture' -or
            (Test-Path -LiteralPath "$fixture/tests/unexpected") -or
            $report.checks.bootstrap.status -ne 'passed' -or $report.checks.cli.status -ne 'passed' -or
            $report.checks.conformance.status -ne 'passed' -or $report.checks.benchmarks.status -ne 'passed') {
            throw "Package suite must stay blocked when integrity is $status"
        }
    }

    Set-Content "$fixture/tests/package-integrity.ps1" 'exit 0'
    Set-Content "$fixture/tests/packages.ps1" 'exit 0'
    $output = & $driver verify --all --json
    $code = $LASTEXITCODE
    $report = $output | ConvertFrom-Json
    if ($code -ne 0 -or !$report.ok -or
        $report.checks.editor.status -ne 'skipped' -or $report.checks.setupAction.status -ne 'skipped' -or
        $report.checks.editor.detail -notlike '*elnovarix/vscode-elnovarix' -or
        $report.checks.setupAction.detail -notlike '*elnovarix/setup-elnovarix') {
        throw 'External integrations must be identified and skipped on a healthy local run'
    }
    $samples = $report.checks.benchmarks.measurements
    if ($samples.trialCount -ne 5 -or $samples.unit -cne 'ms' -or
        (ConvertTo-Json -InputObject $samples.compile -Compress) -cne '[1.25,2.25,3.25,4.25,5.25]' -or
        ($samples.run -join ',') -cne '0,0,0,0,0' -or $samples.imageHash -cne ('a' * 64)) {
        throw 'Incorrect benchmark measurements'
    }
    $counts = $report.checks.conformance.counts
    if ($counts.seed -ne 17 -or $counts.frontend -ne 3 -or $counts.rejectedIR -ne 2) {
        throw 'Incorrect conformance counts'
    }
    if ($report.checks.conformance.fuzz.seed -ne 42 -or $report.checks.conformance.fuzz.generated -ne 8) {
        throw 'Incorrect arithmetic replay metadata'
    }
    $hashes = $report.checks.bootstrap.sha256
    $seed = (Get-FileHash "$fixture/bin/elnovarixc.exe").Hash.ToLowerInvariant()
    $stage = (Get-FileHash "$fixture/bin/stage1.exe").Hash.ToLowerInvariant()
    if ($hashes.seed -cne $seed -or $hashes.stage1 -cne $stage -or
        $hashes.stage2 -cne $stage -or $hashes.stage3 -cne $stage) {
        throw 'Incorrect bootstrap hashes'
    }
    $human = @(& $driver verify --all)
    if ($LASTEXITCODE -ne 0 -or $human -cnotcontains "[passed] bootstrap  SHA-256 seed=$seed stages1-3=$stage") {
        throw 'Text report must include the verified digests'
    }
    Set-Content "$fixture/bin/results.json" '[{"status":"pass"}]'
    foreach ($scriptText in 'exit 7',$summaryScript.Replace('42','0'),$summaryScript.Replace(':8}',':7}'),'Write-Output ''{"seed":7,"frontend":3,"rejectedIR":0}''') {
        Set-Content "$fixture/tests/verify.ps1" $scriptText
        $output = & $driver verify --all --json
        $code = $LASTEXITCODE
        $report = $output | ConvertFrom-Json
        if ($code -ne 1 -or $report.ok -or $report.checks.conformance.status -ne 'failed' -or
            $report.checks.conformance.PSObject.Properties['counts'] -or $report.checks.conformance.PSObject.Properties['fuzz']) {
            throw 'Invalid or failed conformance runs must withhold counts'
        }
    }
    Set-Content "$fixture/tests/verify.ps1" $summaryScript
    Rename-Item "$fixture/bin/stage2.exe" 'saved.exe'
    foreach ($case in 'missing','divergent') {
        if ($case -eq 'divergent') { Set-Content "$fixture/bin/stage2.exe" 'different' }
        $output = & $driver verify --all --json
        $code = $LASTEXITCODE
        $report = $output | ConvertFrom-Json
        if ($code -ne 1 -or $report.ok -or $report.checks.bootstrap.status -ne 'failed' -or
            $report.checks.bootstrap.PSObject.Properties['sha256'] -or $report.checks.conformance.status -ne 'blocked') {
            throw "Unexpected bootstrap report for $case stage"
        }
    }
    Copy-Item "$fixture/bin/saved.exe" "$fixture/bin/stage2.exe" -Force
    foreach ($invalid in $benchmarkScript.Replace('compileMs','compileUs'), $benchmarkScript.Replace('1..5','1..4')) {
        Set-Content "$fixture/benchmarks/measure.ps1" $invalid
        $output = & $driver verify --all --json
        $code = $LASTEXITCODE
        $report = $output | ConvertFrom-Json
        if ($code -ne 1 -or $report.ok -or $report.checks.benchmarks.status -ne 'failed' -or
            $report.checks.benchmarks.PSObject.Properties['measurements']) {
            throw 'Malformed benchmark data must fail without reporting measurements'
        }
    }
    Rename-Item "$fixture/benchmarks/measure.ps1" 'missing.ps1'
    $output = & pwsh -NoProfile -File $driver verify --all --json
    $code = $LASTEXITCODE
    $report = $output | ConvertFrom-Json
    if ($code -ne 1 -or $report.ok -or $report.checks.benchmarks.status -ne 'blocked' -or
        $report.checks.packages.status -ne 'passed' -or $report.checks.cli.status -ne 'passed') { throw 'Missing suite must fail verification' }

    Set-Content "$fixture/build.ps1" 'exit 9'
    Set-Content "$fixture/tests/verify.ps1" 'throw "should not run after failed build"'
    $output = & $driver verify --all --json
    $code = $LASTEXITCODE
    $report = $output | ConvertFrom-Json
    if ($code -ne 1 -or $report.ok -or $report.checks.bootstrap.status -ne 'failed' -or
        $report.checks.bootstrap.PSObject.Properties['sha256'] -or $report.checks.packageIntegrity.status -ne 'passed' -or $report.checks.conformance.status -ne 'blocked' -or $report.checks.docs.status -ne 'passed') {
        throw 'Bootstrap failures must block dependent suites'
    }
    # All fixture details fit on one line. Compare names and statuses independently of order.
    $human = @(& $driver verify --all)
    $expected = @{
        environment='passed'; docs='passed'; packageIntegrity='passed'; bootstrap='failed'
        conformance='blocked'; cli='blocked'; packages='blocked'; benchmarks='blocked'
        editor='skipped'; setupAction='skipped'
    }
    if ($LASTEXITCODE -ne $code -or $human.Count -ne $expected.Count -or
        @($report.checks.PSObject.Properties).Count -ne $expected.Count) {
        throw 'Verification formats disagree on exit code or check count'
    }
    foreach ($name in $expected.Keys) {
        $prefix = "[$($expected[$name])] $name  "
        if ($report.checks.$name.status -cne $expected[$name] -or
            @($human | Where-Object { $_.StartsWith($prefix) }).Count -ne 1) {
            throw "Unexpected status for $name after bootstrap failure"
        }
    }
    $runtime = [Runtime.InteropServices.RuntimeInformation]
    $hostDetail = "Observed $($runtime::OSDescription) (OS $($runtime::OSArchitecture), process $($runtime::ProcessArchitecture)). PowerShell $($PSVersionTable.PSVersion)"
    if ($report.target -cne 'windows-x64' -or $report.checks.environment.detail -cne $hostDetail -or
        $human -cnotcontains "[passed] environment  $hostDetail") {
        throw 'Verification must identify the target, OS and process architecture'
    }
    # Reproduce an unavailable child shell without changing the installed toolchain.
    $savedPath = $env:PATH
    try {
        $env:PATH = $fixture
        $output = & $driver verify --all --json
        $code = $LASTEXITCODE
    } finally {
        $env:PATH = $savedPath
    }
    $report = $output | ConvertFrom-Json
    if ($code -ne 1 -or $report.ok -or $report.target -cne 'windows-x64' -or
        $report.checks.environment.status -ne 'blocked' -or
        $report.checks.environment.detail -cne "$hostDetail. Missing pwsh on PATH" -or
        $report.checks.bootstrap.status -ne 'blocked' -or $report.checks.bootstrap.PSObject.Properties['sha256']) {
        throw 'Blocked reports must preserve host details and identify missing pwsh'
    }
    & pwsh -NoProfile -File $driver verify --unknown 2>$null
    if ($LASTEXITCODE -ne 2) { throw 'Invalid options must return 2' }
    Write-Host 'Windows verification failure paths passed'
} finally {
    if ((Resolve-Path -LiteralPath $fixture).Path -eq [IO.Path]::GetFullPath($fixture)) {
        Remove-Item -LiteralPath $fixture -Recurse -Force
    }
}
exit 0
