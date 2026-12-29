$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$null = New-Item -ItemType Directory -Force "$root/bin"
$bytes = [Convert]::FromHexString(((Get-Content "$PSScriptRoot/seed.hex" -Raw) -replace '\s',''))
$hash = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes))
if ($hash -ne (Get-Content "$PSScriptRoot/seed.sha256").Split(' ')[0]) { throw 'Seed checksum mismatch' }
[IO.File]::WriteAllBytes("$root/bin/elnovarixc.exe", $bytes)
Write-Host "Stage 0 $hash"
