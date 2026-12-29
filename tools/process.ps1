function Invoke-ElnBinary([string]$Path, [byte[]]$InputBytes, [int]$Timeout = 10000) {
    $proc = [Diagnostics.Process]::new()
    $proc.StartInfo.FileName = [IO.Path]::GetFullPath($Path)
    $proc.StartInfo.UseShellExecute = $false
    $proc.StartInfo.CreateNoWindow = $true
    $proc.StartInfo.RedirectStandardInput = $true
    $proc.StartInfo.RedirectStandardOutput = $true
    $proc.StartInfo.RedirectStandardError = $true
    $buffer = [IO.MemoryStream]::new()
    try {
        $null = $proc.Start()
        $outTask = $proc.StandardOutput.BaseStream.CopyToAsync($buffer)
        $errTask = $proc.StandardError.ReadToEndAsync()
        try {
            $proc.StandardInput.BaseStream.Write($InputBytes,0,$InputBytes.Length)
        } catch [IO.IOException] {
            if (!$proc.WaitForExit($Timeout)) { throw }
        } finally { $proc.StandardInput.Close() }
        if (!$proc.WaitForExit($Timeout)) { throw "Timeout running $Path" }
        $outTask.GetAwaiter().GetResult() | Out-Null
        return [pscustomobject]@{ Code=$proc.ExitCode; Bytes=$buffer.ToArray(); Diagnostic=$errTask.Result }
    } finally {
        if ($proc.Id -and !$proc.HasExited) { $proc.Kill() }
        $buffer.Dispose()
        $proc.Dispose()
    }
}
function Get-ElnHash([byte[]]$Bytes) {
    [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($Bytes))
}
function Assert-ElnImage([byte[]]$Bytes) {
    if ($Bytes.Length -ne 33280 -or $Bytes[5120] -ne 233 -or
        (Get-ElnHash $Bytes[0..5119]) -ne $script:PrefixHash -or
        [BitConverter]::ToUInt32($Bytes,5121) -ge 27904) {
        throw 'Invalid Elnovarix PE envelope'
    }
}
