# Optional offline orchestration. The compiler checks the assembled unit.
function Read-ElnPackageText([string]$File) {
    $info = Get-Item -LiteralPath $File -Force -ErrorAction Stop
    if ($info.PSIsContainer -or ($info.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $info.Length -gt 8192) {
        throw "Expected a small regular file: $File"
    }
    $bytes = [IO.File]::ReadAllBytes($info.FullName)
    if ($bytes.Where({$_ -gt 127 -or $_ -eq 0},'First').Count) { throw 'Package sources require ASCII' }
    return [Text.Encoding]::ASCII.GetString($bytes).Replace("`r`n","`n")
}

function Get-ElnPackage([string]$Manifest,[switch]$Update) {
    $file = (Resolve-Path -LiteralPath $Manifest).Path
    $dir = Split-Path $file
    if ([IO.Path]::GetFileName($file) -cne 'elnovarix.json') { throw 'Expected elnovarix.json' }
    $raw = Read-ElnPackageText $file
    $spec = ConvertFrom-Json -InputObject $raw -AsHashtable -Depth 8
    if ($spec.schema -ne 1 -or $spec.name -cnotmatch '^[a-z][a-z0-9]*$' -or
        $spec.modules -isnot [System.Collections.IDictionary] -or $spec.modules.Count -gt 26 -or
        !$spec.modules.Contains('main')) { throw 'Invalid package manifest' }
    $seen = @{}
    $visiting = @{}
    $public = @{}
    $symbols = @{}
    $pieces = [Collections.Generic.List[string]]::new()
    $hashes = [Collections.Generic.List[string]]::new()
    $hashes.Add((Get-ElnHash ([Text.Encoding]::ASCII.GetBytes($raw)))+'  elnovarix.json')
    function Visit-ElnModule([string]$Name) {
        if ($Name -cnotmatch '^[a-z][a-z0-9]*$' -or !$spec.modules.Contains($Name)) { throw "Unknown module $Name" }
        if ($visiting[$Name]) { throw "Import cycle at $Name" }
        if ($seen[$Name]) { return }
        $visiting[$Name] = $true
        $item = $spec.modules[$Name]
        if ($item.imports -isnot [array] -or $item.exports -isnot [array]) { throw "Expected imports and exports arrays for $Name" }
        $allowed = @{}
        foreach ($dep in $item.imports) {
            if ($dep -isnot [string]) { throw 'Invalid import' }
            Visit-ElnModule $dep
            foreach ($fn in $public[$dep]) { $allowed[$fn] = $true }
        }
        $text = Read-ElnPackageText (Join-Path $dir "$Name.el")
        $code = $text -creplace '#[^\n]*',' '
        $localNames = @{}
        foreach ($m in [regex]::Matches($code,'\bfn\s+([a-z][a-z0-9]*)\s*\(')) {
            $fn = $m.Groups[1].Value
            if ($symbols[$fn] -or ($fn -eq 'main' -and $Name -ne 'main')) { throw "Duplicate or reserved function $fn" }
            $symbols[$fn] = $Name
            $localNames[$fn] = $true
        }
        if (!$localNames.Count) { throw "No functions in $Name" }
        foreach ($fn in $item.exports) {
            if ($fn -isnot [string] -or $fn -cnotmatch '^[a-z][a-z0-9]*$' -or !$localNames[$fn]) { throw "Unknown export $fn" }
        }
        foreach ($m in [regex]::Matches($code,'([a-z][a-z0-9]*)\s*\(')) {
            $fn = $m.Groups[1].Value
            if ($fn -in 'put','if','loop','ret') { continue }
            if (!$localNames[$fn] -and !$allowed[$fn]) { throw "Function $fn is not visible in $Name" }
        }
        $public[$Name] = $item.exports
        $hashes.Add((Get-ElnHash ([Text.Encoding]::ASCII.GetBytes($text)))+"  $Name.el")
        $pieces.Add($text)
        $seen[$Name] = $true
        $visiting[$Name] = $false
    }
    Visit-ElnModule main
    if ($seen.Count -ne $spec.modules.Count -or $symbols['main'] -ne 'main') { throw 'Unreachable module or missing main' }
    $unit = $pieces -join "`n"
    if ($unit.Length -gt 8192) { throw 'Package exceeds combined source limit' }
    $lock = Join-Path $dir 'elnovarix.lock'
    $expected = ($hashes -join "`n")+"`n"
    if ($Update) {
        $temp = Join-Path $dir ([guid]::NewGuid().ToString()+'.tmp')
        [IO.File]::WriteAllText($temp,$expected,[Text.Encoding]::ASCII)
        [IO.File]::Move($temp,$lock,$true)
    } elseif (!(Test-Path -LiteralPath $lock) -or (Read-ElnPackageText $lock) -cne $expected) {
        throw 'Package integrity mismatch. Inspect changes before running lock.'
    }
    return [Text.Encoding]::ASCII.GetBytes($unit)
}
