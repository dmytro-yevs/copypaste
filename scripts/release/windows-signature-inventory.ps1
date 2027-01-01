param(
    [Parameter(Mandatory = $true)]
    [string]$Root,
    [Parameter(Mandatory = $true)]
    [string]$Output
)

# Lists every PE file under Root, whatever its extension, with its embedded
# Authenticode signature and the DLLs it imports that Windows does not provide.
# windows_signing_coverage.py decides what must be signed and shipped.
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

# CI runners have the Visual C++ runtime in System32, so presence there is not enough.
function Test-WindowsLibrary([string]$Name) {
    if ($Name -match '^(api|ext)-ms-') { return $true }
    $library = Join-Path ([Environment]::SystemDirectory) $Name
    return (Test-Path -LiteralPath $library -PathType Leaf) -and
        (Get-Item -LiteralPath $library).VersionInfo.ProductName -match 'Windows'
}

function Get-NonWindowsImport([string]$Path) {
    $image = [Reflection.PortableExecutable.PEReader]::new([IO.File]::OpenRead($Path))
    try {
        $descriptor = $image.PEHeaders.PEHeader.ImportTableDirectory.RelativeVirtualAddress
        while ($descriptor -ne 0) {
            # IMAGE_IMPORT_DESCRIPTOR: 20 bytes, name address at offset 12, zero in the last one.
            $address = $image.GetSectionData($descriptor + 12).GetReader().ReadInt32()
            if ($address -eq 0) { break }
            $text = $image.GetSectionData($address).GetReader()
            $name = $text.ReadUTF8($text.IndexOf(0))
            if (-not (Test-WindowsLibrary $name)) { $name }
            $descriptor += 20
        }
    } finally {
        $image.Dispose()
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
        imports = @(Get-NonWindowsImport $file.FullName)
    })
}

# .NET resolves relative paths against the process directory, not the PowerShell location.
$destination = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
[IO.File]::WriteAllText($destination, (ConvertTo-Json -Depth 4 -InputObject ([ordered]@{ files = $files.ToArray() })))
Write-Host "Listed $($files.Count) PE file(s) under $base"
