$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$files = @(Get-ChildItem -LiteralPath $root -File -Filter '*.md') + @(Get-ChildItem -LiteralPath "$root/docs" -Recurse -File -Filter '*.md')
foreach ($file in $files) {
    $text = [IO.File]::ReadAllText($file.FullName, [Text.UTF8Encoding]::new($false,$true))
    if ($text -match '[\u00C2\u00C3\uFFFD]' -or $text.Length -gt 100000) { throw "Check document encoding $file" }
    foreach ($link in [regex]::Matches($text,'\]\(([^)# ]+)')) {
        $path = $link.Groups[1].Value
        if ($path -match '^https://') { continue }
        if (!(Test-Path -LiteralPath (Join-Path $file.DirectoryName $path))) { throw "$file references missing $path" }
    }
}
$rows = @(Get-Content "$root/docs/status.md" | Where-Object { $_ -match '^\| [0-9]+ \|' })
if ($rows.Count -ne 79) { throw 'Incomplete engineering ledger' }
for ($i = 0; $i -lt $rows.Count; $i++) {
    if ($rows[$i].Split('|')[1].Trim() -cne [string]($i+1)) {
        throw "Expected work item $($i+1) in sequence"
    }
}
Write-Host "Checked $($files.Count) documents and $($rows.Count) work items"
