param([string]$Command,[string]$Source,[string]$Output,[switch]$Json)
$ErrorActionPreference = 'Stop'
$bin = "$PSScriptRoot/bin"
if ($Command -eq 'verify') {
    # pwsh -File binds --json as a switch and leaves --all in $args.
    if (!$Source -and !$Output -and $args.Count -eq 1 -and $args[0] -ceq '--all') {
        $Source = '--all'
        $args = @()
    }
    if ($Source -cne '--all' -or ($Output -and $Output -cne '--json') -or $args.Count) {
        [Console]::Error.WriteLine('Use elnovarix verify --all [--json]')
        exit 2
    }
    & "$PSScriptRoot/tools/verify-all.ps1" -Json:($Json -or $Output -ceq '--json')
    exit $LASTEXITCODE
}
if ($Command -eq 'version') { 'Elnovarix seed 0.1-dev win-x64'; exit 0 }
if ($Command -eq 'test') { & "$PSScriptRoot/tests/verify.ps1" -Filter $Source; exit 0 }
if ($Command -notin 'build','check','run','format','lock' -or !$Source -or !(Test-Path -LiteralPath $Source -PathType Leaf)) {
    [Console]::Error.WriteLine('Use elnovarix check|run|format FILE, build FILE OUT.exe, lock elnovarix.json, test [FILTER], verify --all [--json], or version')
    exit 2
}
. "$PSScriptRoot/tools/process.ps1"
try {
    $package = [IO.Path]::GetFileName($Source) -ceq 'elnovarix.json'
    if ($Command -eq 'lock' -and !$package) { throw 'Expected elnovarix.json' }
    if ($package) {
        if ($Command -eq 'format') { throw 'Format each module separately' }
        . "$PSScriptRoot/tools/packages.ps1"
        $src = Get-ElnPackage $Source -Update:($Command -eq 'lock')
        if ($Command -eq 'lock') { exit 0 }
    } else {
        $src = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $Source).Path)
    }
    $isFront = $package -or [IO.Path]::GetExtension($Source) -eq '.el'
    $original = $src
    if ($isFront) {
        $result = Invoke-ElnBinary "$bin/front.exe" $src
        if (!$result.Code) {
            $src = $result.Bytes
            $verification = Invoke-ElnBinary "$bin/verify.exe" $src
            if ($verification.Code) { throw 'E201 Invalid typed stack or control flow in frontend output' }
        }
    }
    if (!$isFront -or !$result.Code) { $result = Invoke-ElnBinary "$bin/stage3.exe" $src }
    if ($result.Code -eq 1) {
        $msg = $result.Diagnostic.Trim()
        foreach ($line in $msg.Split([char]10)) {
            $entry = $line.Trim()
            if ($Json -and $entry -match '^(E[0-9]{3}) (\d+):(\d+) @(\d+)(?:\+(\d+))?$') {
                $entry = @{
                    id=$Matches[1]; severity='error'; line=[long]$Matches[2]; column=[long]$Matches[3]
                    byte=[long]$Matches[4]; length=[long]$Matches[5]
                    message=@{
                        E001='Check tokens and stack balance'
                        E101='Check syntax and source limits'
                        E102='Check binding, mutation and declaration order'
                        E103='Check operand and result types'
                    }[$Matches[1]]
                } | ConvertTo-Json -Compress
            }
            [Console]::Error.WriteLine($entry)
        }
        exit 1
    }
    if ($result.Code) { throw "Compiler failure $($result.Code)" }
    $script:PrefixHash = Get-ElnHash ([IO.File]::ReadAllBytes("$bin/stage3.exe")[0..5119])
    Assert-ElnImage $result.Bytes
    if ($Command -eq 'build') {
        if (!$Output -or [IO.Path]::GetExtension($Output) -ne '.exe') { throw 'Specify a new .exe path' }
        $dest = [IO.File]::Open($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output),'CreateNew')
        try { $dest.Write($result.Bytes) } finally { $dest.Dispose() }
    }
    if ($Command -eq 'run') {
        $tmp = "$bin/$([guid]::NewGuid()).exe"
        [IO.File]::WriteAllBytes($tmp,$result.Bytes)
        try { & $tmp; $code = $LASTEXITCODE } finally { Remove-Item -LiteralPath $tmp }
        exit $code
    }
    if ($Command -eq 'format') {
        $formatter = if ($isFront) { 'format-checked' } else { 'format' }
        $r = Invoke-ElnBinary "$bin/$formatter.exe" $original
        if ($r.Code) { throw 'Formatter failed' }
        [Console]::OpenStandardOutput().Write($r.Bytes)
    }
} catch { [Console]::Error.WriteLine($_.Exception.Message); exit 2 }
exit 0
