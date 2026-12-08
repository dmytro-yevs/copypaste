param(
    [Parameter(Mandatory = $true)]
    [string]$Root,
    [Parameter(Mandatory = $true)]
    [string]$Output
)

# Lists every PE file under Root, whatever its extension, with its embedded
# Authenticode signature. windows_signing_coverage.py decides what must be signed.
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Test-PortableExecutable([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        if ($stream.Length -lt 64) { return $false }
        $reader = [IO.BinaryReader]::new($stream)
        if ($reader.ReadUInt16() -ne 0x5A4D) { return $false }
        $stream.Position = 0x3C
        $offset = [int64]$reader.ReadUInt32()
        if ($offset -gt $stream.Length - 4) { return $false }
        $stream.Position = $offset
        return $reader.ReadUInt32() -eq 0x00004550
    } finally {
        $stream.Dispose()
    }
}

if (-not (Test-Path -LiteralPath $Root -PathType Container)) { throw "Inventory root is missing: $Root" }
$base = (Resolve-Path -LiteralPath $Root).Path
$files = [Collections.Generic.List[object]]::new()
foreach ($file in Get-ChildItem -LiteralPath $base -Recurse -File | Sort-Object FullName) {
    if (-not (Test-PortableExecutable $file.FullName)) { continue }
    $signature = Get-AuthenticodeSignature -LiteralPath $file.FullName
    $signer = $signature.SignerCertificate
    $embedded = $signature.SignatureType -eq [Management.Automation.SignatureType]::Authenticode
    $files.Add([ordered]@{
        path = [IO.Path]::GetRelativePath($base, $file.FullName).Replace('\', '/')
        signed = $embedded -and $null -ne $signer
        status = [string]$signature.Status
        thumbprint = if ($null -ne $signer) { $signer.Thumbprint } else { $null }
        subject = if ($null -ne $signer) { $signer.Subject } else { $null }
        timestamped = $null -ne $signature.TimeStamperCertificate
    })
}

# .NET resolves relative paths against the process directory, not the PowerShell location.
$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
[IO.File]::WriteAllText($destination, (ConvertTo-Json -Depth 4 -InputObject ([ordered]@{ files = $files.ToArray() })))
Write-Host "Listed $($files.Count) PE file(s) under $base"
