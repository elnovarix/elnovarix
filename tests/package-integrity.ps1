$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
. "$root/tools/process.ps1"
. "$root/tools/packages.ps1"
$null = Get-ElnPackage "$PSScriptRoot/package/elnovarix.json"
Write-Host 'Verified the package graph and lock without executing the compiler'
