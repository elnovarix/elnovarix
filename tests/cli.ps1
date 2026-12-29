$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$driver = "$root/elnovarix.ps1"
$dest = "$root/bin/cli-$([guid]::NewGuid()).exe"
$err = "$dest.log"
try {
    & $driver check "$root/examples/answer.el"
    if ($LASTEXITCODE) { throw 'Check failed' }
    & $driver build "$root/examples/answer.el" $dest
    if ($LASTEXITCODE -or (& $dest) -cne 'OK') { throw 'Build failed' }
    if ((& $driver run "$root/examples/digits.el") -cne '321' -or $LASTEXITCODE) { throw 'Run failed' }
    & pwsh -NoProfile -File $driver check "$root/tests/bad.el" -Json 2> $err
    if ($LASTEXITCODE -ne 1) { throw 'Unexpected exit code' }
    $messages = @(Get-Content $err | ConvertFrom-Json)
    if ($messages.Count -ne 2 -or $messages[0].line -ne 2 -or $messages[1].id -ne 'E103') { throw 'JSON diagnostic failure' }
} finally {
    foreach ($path in @($dest,$err)) { if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path } }
}

# The final negative test intentionally returned 1.
exit 0
