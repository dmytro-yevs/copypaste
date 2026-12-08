param(
    [ValidateSet("Prepare", "PrepareExternal", "Validate", "Identity", "Sign", "Verify", "Cleanup", "SelfTest")]
    [string]$Operation = "Sign",
    [string]$File,
    [string]$OutputPfxPath,
    [switch]$PersistEnvironment,
    [switch]$SmokeSign
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'windows-authenticode.ps1')

function Require-Environment([string]$Name) {
    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) { throw "$Name is required" }
    return $value
}

function Resolve-SignToolTimestampUrl([string]$Raw) {
    if ([string]::IsNullOrWhiteSpace($Raw)) { throw "WINDOWS_TIMESTAMP_URL is required" }
    $trimmed = $Raw.Trim()
    try {
        $uri = [Uri]::new($trimmed)
    } catch {
        throw "WINDOWS_TIMESTAMP_URL is not a valid URI"
    }
    if (-not $uri.IsAbsoluteUri -or $uri.Scheme -notin @("http", "https") -or
        [string]::IsNullOrWhiteSpace($uri.Host)) {
        throw "WINDOWS_TIMESTAMP_URL must be an http(s) URL with a host"
    }

    # SignTool 10.0.26100 rejects https before contacting an RFC 3161 TSA.
    return [regex]::Replace($trimmed, "^https?://", "http://", "IgnoreCase")
}

function Test-CodeSigningUsage(
    [Security.Cryptography.X509Certificates.X509Certificate2]$Certificate
) {
    $eku = $Certificate.Extensions |
        Where-Object { $_.Oid.Value -eq "2.5.29.37" } |
        Select-Object -First 1
    if ($null -eq $eku) { return $true }
    return @($eku.EnhancedKeyUsages | ForEach-Object { $_.Value }) -contains "1.3.6.1.5.5.7.3.3"
}

function Read-SigningCertificate([string]$PfxPath, [string]$Password) {
    if (-not (Test-Path -LiteralPath $PfxPath -PathType Leaf)) {
        throw "WINDOWS_CERTIFICATE_PFX_PATH does not point at a PFX file"
    }

    $collection = [Security.Cryptography.X509Certificates.X509Certificate2Collection]::new()
    try {
        $flags = [Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet
        $collection.Import($PfxPath, $Password, $flags)
        $privateKeys = @($collection | Where-Object { $_.HasPrivateKey })
        if ($privateKeys.Count -ne 1) {
            throw "Windows signing PFX must contain exactly one certificate with a private key"
        }
        $certificate = $privateKeys[0]
        if (-not (Test-CodeSigningUsage $certificate)) {
            throw "Windows signing certificate does not permit code signing"
        }
        $now = [DateTime]::UtcNow
        if ($now -lt $certificate.NotBefore.ToUniversalTime() -or
            $now -gt $certificate.NotAfter.ToUniversalTime()) {
            throw "Windows signing certificate is not currently valid"
        }
        foreach ($item in $collection) {
            if (-not [object]::ReferenceEquals($item, $certificate)) { $item.Dispose() }
        }
        return $certificate
    } catch {
        foreach ($item in $collection) { $item.Dispose() }
        throw
    }
}

function Get-PreparedSigningState {
    $expectedThumbprint = [Environment]::GetEnvironmentVariable("WINDOWS_SIGNING_EXPECTED_THUMBPRINT")
    if (-not [string]::IsNullOrWhiteSpace($expectedThumbprint)) {
        if (-not [string]::IsNullOrWhiteSpace($env:WINDOWS_CERTIFICATE_PFX_PATH)) {
            throw "Windows signing cannot use both a PFX and an external signer"
        }
        return [pscustomobject]@{
            Pfx = $null
            Certificate = $null
            ExpectedThumbprint = Normalize-CertificateThumbprint $expectedThumbprint
        }
    }
    $pfx = Require-Environment "WINDOWS_CERTIFICATE_PFX_PATH"
    $password = Require-Environment "WINDOWS_SIGNING_CERTIFICATE_PASSWORD"
    $timestampUrl = Require-Environment "WINDOWS_SIGNING_TIMESTAMP_URL"
    if ($timestampUrl -cnotmatch "^http://") {
        throw "WINDOWS_SIGNING_TIMESTAMP_URL was not prepared for SignTool"
    }
    $certificate = Read-SigningCertificate $pfx $password
    return [pscustomobject]@{
        Pfx = $pfx
        Password = $password
        TimestampUrl = $timestampUrl
        Certificate = $certificate
    }
}

function Find-SignTool {
    if (-not [string]::IsNullOrWhiteSpace($env:TAURI_WINDOWS_SIGNTOOL_PATH)) {
        if (-not (Test-Path -LiteralPath $env:TAURI_WINDOWS_SIGNTOOL_PATH -PathType Leaf)) {
            throw "TAURI_WINDOWS_SIGNTOOL_PATH does not point at signtool.exe"
        }
        return $env:TAURI_WINDOWS_SIGNTOOL_PATH
    }
    $command = Get-Command signtool.exe -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    $kits = Join-Path ${env:ProgramFiles(x86)} "Windows Kits\10\bin"
    $tool = Get-ChildItem $kits -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
        Where-Object { $_.Directory.Name -eq "x64" } |
        Sort-Object FullName -Descending |
        Select-Object -First 1
    if (-not $tool) { throw "signtool.exe not found under Windows Kits" }
    return $tool.FullName
}

function Get-SignToolArguments([object]$State, [string]$Target) {
    return @(
        "sign", "/fd", "sha256", "/f", $State.Pfx, "/p", $State.Password,
        "/tr", $State.TimestampUrl, "/td", "sha256", $Target
    )
}

function Invoke-BoundedProcess(
    [string]$Executable,
    [string[]]$Arguments,
    [int]$TimeoutMilliseconds,
    [string]$Phase,
    [string]$Target
) {
    if ($TimeoutMilliseconds -le 0) { throw "Process timeout must be positive" }
    $start = New-InheritedProcessStartInfo $Executable $Arguments

    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    try {
        try {
            if (-not $process.Start()) { throw "process did not start" }
        } catch {
            throw (Format-ProcessDiagnostic $Phase $Executable $Target "start failed")
        }
        $stdoutTask = $process.StandardOutput.ReadToEndAsync()
        $stderrTask = $process.StandardError.ReadToEndAsync()
        if (-not $process.WaitForExit($TimeoutMilliseconds)) {
            $killFailed = $false
            try { $process.Kill($true) } catch { $killFailed = $true }
            $terminated = $process.WaitForExit(5000)
            if (-not $terminated) {
                throw (Format-ProcessDiagnostic $Phase $Executable $Target `
                    "timed out after $TimeoutMilliseconds ms; termination unconfirmed")
            }
            if ($killFailed) {
                throw (Format-ProcessDiagnostic $Phase $Executable $Target `
                    "timed out after $TimeoutMilliseconds ms; process-tree kill failed")
            }
            throw (Format-ProcessDiagnostic $Phase $Executable $Target `
                "timed out after $TimeoutMilliseconds ms")
        }
        return [pscustomobject]@{
            ExitCode = $process.ExitCode
            Stdout = $stdoutTask.GetAwaiter().GetResult()
            Stderr = $stderrTask.GetAwaiter().GetResult()
        }
    } finally {
        $process.Dispose()
    }
}

function New-InheritedProcessStartInfo([string]$Executable, [string[]]$Arguments) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $Executable
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($argument in $Arguments) { [void]$start.ArgumentList.Add($argument) }
    return $start
}

function Format-ProcessDiagnostic(
    [string]$Phase,
    [string]$Executable,
    [string]$Target,
    [string]$Status,
    [object]$Result = $null
) {
    $executableName = [IO.Path]::GetFileName($Executable)
    $targetName = [IO.Path]::GetFileName($Target)
    $message = "$Phase failed (executable=$executableName, target=$targetName, status=$Status)"
    if ($null -eq $Result) { return $message }
    foreach ($stream in @("Stdout", "Stderr")) {
        $property = $Result.PSObject.Properties[$stream]
        if ($null -eq $property) { continue }
        $text = [string]$property.Value
        if ([string]::IsNullOrWhiteSpace($text)) { continue }
        $text = $text.Replace($Executable, $executableName).Replace($Target, $targetName).Trim()
        if ($text.Length -gt 4000) { $text = $text.Substring(0, 4000) + "…" }
        $message += "`n$($stream.ToLowerInvariant()): $text"
    }
    return $message
}

function New-SelfTestCms(
    [Security.Cryptography.X509Certificates.X509Certificate2]$Certificate,
    [string]$SignerDigestOid,
    [string]$ImprintDigestOid,
    [switch]$Timestamp,
    [switch]$InvalidTimestamp,
    [string]$TimestampSignerDigestOid = "2.16.840.1.101.3.4.2.1"
) {
    $indirectWriter = [Formats.Asn1.AsnWriter]::new([Formats.Asn1.AsnEncodingRules]::DER)
    [void]$indirectWriter.PushSequence()
    [void]$indirectWriter.PushSequence()
    [void]$indirectWriter.WriteObjectIdentifier("1.3.6.1.4.1.311.2.1.15")
    [void]$indirectWriter.PopSequence()
    [void]$indirectWriter.PushSequence()
    [void]$indirectWriter.PushSequence()
    [void]$indirectWriter.WriteObjectIdentifier("2.16.840.1.101.3.4.2.1")
    [void]$indirectWriter.WriteNull()
    [void]$indirectWriter.PopSequence()
    [void]$indirectWriter.WriteOctetString([byte[]]::new(32))
    [void]$indirectWriter.PopSequence()
    [void]$indirectWriter.PopSequence()
    $content = [Security.Cryptography.Pkcs.ContentInfo]::new(
        [Security.Cryptography.Oid]::new("1.3.6.1.4.1.311.2.1.4"), $indirectWriter.Encode())
    $cms = [Security.Cryptography.Pkcs.SignedCms]::new($content, $false)
    $cmsSigner = [Security.Cryptography.Pkcs.CmsSigner]::new($Certificate)
    $cmsSigner.DigestAlgorithm = [Security.Cryptography.Oid]::new($SignerDigestOid)
    [void]$cms.ComputeSignature($cmsSigner)
    if (-not $Timestamp) { return $cms }

    $tstWriter = [Formats.Asn1.AsnWriter]::new([Formats.Asn1.AsnEncodingRules]::DER)
    [void]$tstWriter.PushSequence()
    [void]$tstWriter.WriteInteger(1)
    [void]$tstWriter.WriteObjectIdentifier("1.2.3.4")
    [void]$tstWriter.PushSequence()
    [void]$tstWriter.PushSequence()
    [void]$tstWriter.WriteObjectIdentifier($ImprintDigestOid)
    [void]$tstWriter.WriteNull()
    [void]$tstWriter.PopSequence()
    [void]$tstWriter.WriteOctetString([byte[]]::new(32))
    [void]$tstWriter.PopSequence()
    [void]$tstWriter.WriteInteger(1)
    [void]$tstWriter.WriteGeneralizedTime([DateTimeOffset]::UtcNow)
    [void]$tstWriter.PopSequence()
    $tstBytes = $tstWriter.Encode()
    $tstContentOid = if ($InvalidTimestamp) {
        "1.2.840.113549.1.7.1"
    } else {
        "1.2.840.113549.1.9.16.1.4"
    }
    $tstContent = [Security.Cryptography.Pkcs.ContentInfo]::new(
        [Security.Cryptography.Oid]::new($tstContentOid), $tstBytes)
    $timestampCms = [Security.Cryptography.Pkcs.SignedCms]::new($tstContent, $false)
    $timestampSigner = [Security.Cryptography.Pkcs.CmsSigner]::new($Certificate)
    $timestampSigner.DigestAlgorithm = [Security.Cryptography.Oid]::new($TimestampSignerDigestOid)
    [void]$timestampCms.ComputeSignature($timestampSigner)
    $attributeOid = [Security.Cryptography.Oid]::new("1.3.6.1.4.1.311.3.3.1")
    $attribute = [Security.Cryptography.AsnEncodedData]::new(
        $attributeOid, $timestampCms.Encode())
    [void]$cms.SignerInfos[0].AddUnsignedAttribute($attribute)
    return $cms
}

function Invoke-WindowsSign(
    [string]$Target,
    [scriptblock]$ProcessRunner = { param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
        Invoke-BoundedProcess $Exe $RunnerArguments $Timeout $Phase $RunnerTarget
    },
    [scriptblock]$SigningStateReader = { Get-PreparedSigningState },
    [scriptblock]$SignToolFinder = { Find-SignTool },
    [scriptblock]$SignatureReader = {
        param($Path, $Tool, $Runner, $RequireTrustedChain)
        Get-EmbeddedAuthenticodeSignature $Path $Tool $Runner `
            -RequireTrustedChain $RequireTrustedChain
    }
) {
    if ($env:OS -ne "Windows_NT") { throw "Authenticode signing must run on Windows" }
    if ([string]::IsNullOrWhiteSpace($Target) -or
        -not (Test-Path -LiteralPath $Target -PathType Leaf)) {
        throw "File to sign is missing"
    }

    $state = $null
    try {
        $state = & $SigningStateReader
        if ($null -eq $state.Certificate) {
            throw "Externally signed releases cannot be signed locally"
        }
        $signtool = & $SignToolFinder
        $arguments = Get-SignToolArguments $state $Target
        $result = & $ProcessRunner $signtool $arguments 120000 "SignTool signing" $Target
        if ($result.ExitCode -ne 0) {
            throw (Format-ProcessDiagnostic "SignTool signing" $signtool $Target `
                "exit $($result.ExitCode)" $result)
        }

        Assert-WindowsSignaturePolicy $Target $state $signtool $ProcessRunner $SignatureReader
    } finally {
        if ($state -and $state.Certificate) { $state.Certificate.Dispose() }
    }
}

function Invoke-WindowsVerify(
    [string]$Target,
    [scriptblock]$ProcessRunner = { param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
        Invoke-BoundedProcess $Exe $RunnerArguments $Timeout $Phase $RunnerTarget
    },
    [scriptblock]$SigningStateReader = { Get-PreparedSigningState },
    [scriptblock]$SignToolFinder = { Find-SignTool },
    [scriptblock]$SignatureReader = {
        param($Path, $Tool, $Runner, $RequireTrustedChain)
        Get-EmbeddedAuthenticodeSignature $Path $Tool $Runner `
            -RequireTrustedChain $RequireTrustedChain
    }
) {
    if ($env:OS -ne "Windows_NT") { throw "Authenticode verification must run on Windows" }
    if ([string]::IsNullOrWhiteSpace($Target) -or
        -not (Test-Path -LiteralPath $Target -PathType Leaf)) {
        throw "File to verify is missing"
    }

    $state = $null
    try {
        $state = & $SigningStateReader
        $signtool = & $SignToolFinder
        Assert-WindowsSignaturePolicy $Target $state $signtool $ProcessRunner $SignatureReader
    } finally {
        if ($state -and $state.Certificate) { $state.Certificate.Dispose() }
    }
}

function Write-GitHubEnvironment([string]$Name, [string]$Value) {
    if ([string]::IsNullOrWhiteSpace($env:GITHUB_ENV)) {
        throw "GITHUB_ENV is required with -PersistEnvironment"
    }
    Add-Content -LiteralPath $env:GITHUB_ENV -Value "$Name=$Value" -Encoding utf8
}

function Prepare-WindowsSigning {
    $base64 = Require-Environment "WINDOWS_SIGNING_CERTIFICATE_BASE64"
    $password = Require-Environment "WINDOWS_SIGNING_CERTIFICATE_PASSWORD"
    $timestampUrl = Resolve-SignToolTimestampUrl (Require-Environment "WINDOWS_TIMESTAMP_URL")
    if ($PersistEnvironment -and [string]::IsNullOrWhiteSpace($env:GITHUB_ENV)) {
        throw "GITHUB_ENV is required with -PersistEnvironment"
    }
    if ([string]::IsNullOrWhiteSpace($OutputPfxPath)) {
        $temp = Require-Environment "RUNNER_TEMP"
        $script:OutputPfxPath = Join-Path $temp "copypaste-release.pfx"
    }
    $fullPfxPath = [IO.Path]::GetFullPath($OutputPfxPath)
    $bytes = $null
    try {
        $bytes = [Convert]::FromBase64String($base64)
        [IO.File]::WriteAllBytes($fullPfxPath, $bytes)
        $certificate = Read-SigningCertificate $fullPfxPath $password
        $certificate.Dispose()
    } catch {
        Remove-Item -LiteralPath $fullPfxPath -Force -ErrorAction SilentlyContinue
        throw
    } finally {
        if ($null -ne $bytes) { [Array]::Clear($bytes, 0, $bytes.Length) }
    }

    $env:WINDOWS_CERTIFICATE_PFX_PATH = $fullPfxPath
    $env:WINDOWS_SIGNING_TIMESTAMP_URL = $timestampUrl
    if ($PersistEnvironment) {
        Write-GitHubEnvironment "WINDOWS_CERTIFICATE_PFX_PATH" $fullPfxPath
        Write-GitHubEnvironment "WINDOWS_SIGNING_TIMESTAMP_URL" $timestampUrl
    }

    if ($SmokeSign) {
        if ($env:OS -ne "Windows_NT") { throw "-SmokeSign requires Windows" }
        $smoke = Join-Path (Split-Path -Parent $fullPfxPath) "copypaste-sign-smoke.exe"
        try {
            Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $smoke -Force
            Invoke-WindowsSign $smoke
        } finally {
            Remove-Item -LiteralPath $smoke -Force -ErrorAction SilentlyContinue
        }
    }
}

function Prepare-ExternalSigning {
    $thumbprint = Normalize-CertificateThumbprint (Require-Environment "WINDOWS_SIGNING_EXPECTED_THUMBPRINT")
    if (-not [string]::IsNullOrWhiteSpace($env:WINDOWS_CERTIFICATE_PFX_PATH)) {
        throw "Windows signing cannot use both a PFX and an external signer"
    }
    $env:WINDOWS_SIGNING_EXPECTED_THUMBPRINT = $thumbprint
    if ($PersistEnvironment) {
        Write-GitHubEnvironment "WINDOWS_SIGNING_EXPECTED_THUMBPRINT" $thumbprint
    }
}

function Invoke-ExternalSignerSelfTest {
    Write-Host "PHASE: external signer verification"
    $old = @{}
    foreach ($name in @("WINDOWS_SIGNING_EXPECTED_THUMBPRINT", "WINDOWS_CERTIFICATE_PFX_PATH", "OS")) {
        $old[$name] = [Environment]::GetEnvironmentVariable($name)
    }
    $target = Join-Path ([IO.Path]::GetTempPath()) "external-signer-$PID.exe"
    try {
        [IO.File]::WriteAllBytes($target, [byte[]]@(0))
        $env:WINDOWS_CERTIFICATE_PFX_PATH = $null
        $env:WINDOWS_SIGNING_EXPECTED_THUMBPRINT = " ab:" + ("cd" * 19) + " "
        Prepare-ExternalSigning
        $expected = "AB" + ("CD" * 19)
        $state = Get-PreparedSigningState
        if ($env:WINDOWS_SIGNING_EXPECTED_THUMBPRINT -cne $expected -or
            $state.ExpectedThumbprint -cne $expected -or $null -ne $state.Certificate) {
            throw "external signer preparation self-test failed"
        }
        foreach ($case in @(
                @{ Thumbprint = "not-a-thumbprint"; Pfx = $null
                   Error = "Certificate thumbprint is not a SHA-1 hexadecimal value" },
                @{ Thumbprint = $expected; Pfx = "release.pfx"
                   Error = "Windows signing cannot use both a PFX and an external signer" }
            )) {
            $env:WINDOWS_SIGNING_EXPECTED_THUMBPRINT = $case.Thumbprint
            $env:WINDOWS_CERTIFICATE_PFX_PATH = $case.Pfx
            $rejected = $false
            try { Prepare-ExternalSigning } catch {
                if ($_.Exception.Message -cne $case.Error) { throw }
                $rejected = $true
            }
            if (-not $rejected) { throw "external signer rejection self-test failed" }
        }
        $env:WINDOWS_CERTIFICATE_PFX_PATH = $null
        $env:OS = "Windows_NT"

        $stateReader = { [pscustomobject]@{ Pfx = $null; Certificate = $null; ExpectedThumbprint = $expected } }.GetNewClosure()
        $chainChecks = [Collections.Generic.List[bool]]::new()
        $signatureFor = {
            param([string]$Thumbprint, [object]$TimeStamper)
            $signature = [pscustomobject]@{
                Status = "Valid"
                SignatureType = "Authenticode"
                SignerCertificate = [pscustomobject]@{ Thumbprint = $Thumbprint }
                TimeStamperCertificate = $TimeStamper
            }
            $checks = $chainChecks
            {
                param($Path, $Tool, $Runner, $RequireTrustedChain)
                $checks.Add($RequireTrustedChain)
                $signature
            }.GetNewClosure()
        }.GetNewClosure()
        $runner = { throw "external verification must not start processes" }

        Invoke-WindowsVerify $target $runner $stateReader { "fake-signtool.exe" } `
            (& $signatureFor $expected "timestamp")
        if ($chainChecks.Count -ne 1 -or -not $chainChecks[0]) {
            throw "external signer trusted-chain self-test failed"
        }
        foreach ($case in @(
                @{ Thumbprint = "EF" * 20; TimeStamper = "timestamp"
                   Error = "Authenticode signer does not match the expected external signer" },
                @{ Thumbprint = $expected; TimeStamper = $null
                   Error = "Authenticode signature is missing its RFC 3161 timestamp" }
            )) {
            $rejected = $false
            try {
                Invoke-WindowsVerify $target $runner $stateReader { "fake-signtool.exe" } `
                    (& $signatureFor $case.Thumbprint $case.TimeStamper)
            } catch {
                if ($_.Exception.Message -cne $case.Error) { throw }
                $rejected = $true
            }
            if (-not $rejected) { throw "external signer rejection self-test failed" }
        }
        $rejected = $false
        try {
            Invoke-WindowsSign $target $runner $stateReader { "fake-signtool.exe" } `
                (& $signatureFor $expected "timestamp")
        } catch {
            if ($_.Exception.Message -cne "Externally signed releases cannot be signed locally") { throw }
            $rejected = $true
        }
        if (-not $rejected) { throw "external signer local-signing self-test failed" }
    } finally {
        Remove-Item -LiteralPath $target -Force -ErrorAction SilentlyContinue
        foreach ($name in $old.Keys) {
            [Environment]::SetEnvironmentVariable($name, $old[$name])
        }
    }
}

function Invoke-SelfTest {
    Add-Type -AssemblyName System.Security.Cryptography.Pkcs
    Add-Type -AssemblyName System.Formats.Asn1
    Write-Host "PHASE: Windows signing contracts"
    $cases = @(
        @{ In = "https://timestamp.digicert.com"; Out = "http://timestamp.digicert.com" },
        @{ In = " HTTP://tsa.example.test/rfc3161 "; Out = "http://tsa.example.test/rfc3161" },
        @{ In = "https://tsa.example.test:8443/path?q=1"; Out = "http://tsa.example.test:8443/path?q=1" }
    )
    foreach ($case in $cases) {
        $actual = Resolve-SignToolTimestampUrl $case.In
        if ($actual -ne $case.Out) { throw "timestamp normalization self-test failed" }
    }

    $argumentState = [pscustomobject]@{
        Pfx = "prepared.pfx"
        Password = "prepared-password"
        TimestampUrl = "http://tsa.example.test/rfc3161"
    }
    $target = "target with spaces.exe"
    $arguments = @(Get-SignToolArguments $argumentState $target)
    $expectedArguments = @(
        "sign", "/fd", "sha256", "/f", "prepared.pfx", "/p", "prepared-password",
        "/tr", "http://tsa.example.test/rfc3161", "/td", "sha256", $target
    )
    if ([string]::Join("`n", $arguments) -cne [string]::Join("`n", $expectedArguments)) {
        throw "SignTool argument contract self-test failed"
    }

    Invoke-ExternalSignerSelfTest

    Write-Host "PHASE: bounded external processes"
    $pwsh = (Get-Process -Id $PID).Path
    $routing = New-InheritedProcessStartInfo $pwsh @("-NoProfile", "-Command", "exit 0")
    if (-not $routing.RedirectStandardOutput -or -not $routing.RedirectStandardError -or
        $routing.UseShellExecute -or -not $routing.CreateNoWindow) {
        throw "bounded process output routing self-test failed"
    }
    $failed = Invoke-BoundedProcess $pwsh @("-NoProfile", "-Command", "exit 23") `
        10000 "bounded runner self-test" "failure-probe"
    if ($failed.ExitCode -ne 23) { throw "bounded process failure self-test failed" }
    $timedOut = $false
    try {
        Invoke-BoundedProcess $pwsh @("-NoProfile", "-Command", `
            "Start-Sleep 30") `
            250 "bounded runner self-test" "timeout-probe"
    } catch {
        $message = $_.Exception.Message
        if ($message -cnotmatch "^bounded runner self-test failed " -or
            $message -cnotmatch "executable=.*pwsh.*target=timeout-probe" -or
            $message -cnotmatch "status=timed out after 250 ms\)$") { throw }
        $timedOut = $true
    }
    if (-not $timedOut) { throw "bounded process timeout self-test failed" }

    Write-Host "PHASE: certificate preparation and signer validation"
    $old = @{}
    foreach ($name in @(
            "WINDOWS_SIGNING_CERTIFICATE_BASE64",
            "WINDOWS_SIGNING_CERTIFICATE_PASSWORD",
            "WINDOWS_TIMESTAMP_URL",
            "WINDOWS_CERTIFICATE_PFX_PATH",
            "WINDOWS_SIGNING_TIMESTAMP_URL",
            "GITHUB_ENV",
            "OS"
        )) {
        $old[$name] = [Environment]::GetEnvironmentVariable($name)
    }
    $testPfx = Join-Path ([IO.Path]::GetTempPath()) "copypaste-signing-self-test-$PID.pfx"
    $testEnvironment = "$testPfx.env"
    $catalogTarget = "$testPfx.catalog.exe"
    $sha1Target = "$testPfx.sha1.exe"
    $oversizedSignatureTarget = "$testPfx.oversized.dll"
    $rsa = [Security.Cryptography.RSA]::Create(2048)
    $certificate = $null
    $verifyIssuerRsa = $null
    $verifyLeafRsa = $null
    $verifyIssuer = $null
    $verifyLeaf = $null
    try {
        $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
            "CN=CopyPaste signing self-test",
            $rsa,
            [Security.Cryptography.HashAlgorithmName]::SHA256,
            [Security.Cryptography.RSASignaturePadding]::Pkcs1
        )
        $usages = [Security.Cryptography.OidCollection]::new()
        [void]$usages.Add([Security.Cryptography.Oid]::new("1.3.6.1.5.5.7.3.3"))
        $request.CertificateExtensions.Add(
            [Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]::new($usages, $true)
        )
        $certificate = $request.CreateSelfSigned(
            [DateTimeOffset]::UtcNow.AddMinutes(-1),
            [DateTimeOffset]::UtcNow.AddMinutes(5)
        )
        if ([Convert]::ToHexString($certificate.SubjectName.RawData) -cne
            [Convert]::ToHexString($certificate.IssuerName.RawData)) {
            throw "self-signed trust classification self-test failed"
        }
        Write-Host "PHASE: offline embedded-signature policy"
        $acceptVerification = {
            param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
            [pscustomobject]@{ ExitCode = 0 }
        }
        $rejectVerification = {
            param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
            [pscustomobject]@{ ExitCode = 17 }
        }
        $verifyRejected = $false
        try {
            Get-EmbeddedAuthenticodeSignature "fixture.exe" "signtool.exe" `
                $rejectVerification { throw "CMS reader must not run after verify failure" }
        } catch {
            if ($_.Exception.Message -cnotmatch "status=exit 17") { throw }
            $verifyRejected = $true
        }
        if (-not $verifyRejected) { throw "SignTool verify failure self-test failed" }

        $oversizedSignatureBytes = [IO.File]::ReadAllBytes(
            [System.Management.Automation.PSObject].Assembly.Location)
        $peHeaderOffset = [BitConverter]::ToInt32($oversizedSignatureBytes, 0x3c)
        $optionalHeaderOffset = $peHeaderOffset + 24
        $optionalHeaderMagic = [BitConverter]::ToUInt16($oversizedSignatureBytes, $optionalHeaderOffset)
        $dataDirectoryOffset = $optionalHeaderOffset + $(if ($optionalHeaderMagic -eq 0x20b) { 112 } else { 96 })
        $certificateDirectoryOffset = $dataDirectoryOffset + (4 * 8)
        $certificateDirectoryRva = [uint32]64
        $certificateDirectorySize = [uint32](16MB + 1)
        [BitConverter]::GetBytes($certificateDirectoryRva).CopyTo(
            $oversizedSignatureBytes, $certificateDirectoryOffset)
        [BitConverter]::GetBytes($certificateDirectorySize).CopyTo(
            $oversizedSignatureBytes, $certificateDirectoryOffset + 4)
        [IO.File]::WriteAllBytes($oversizedSignatureTarget, $oversizedSignatureBytes)
        $minimumFixtureLength = [int64]$certificateDirectoryRva + [int64]$certificateDirectorySize
        $fixtureStream = [IO.File]::Open(
            $oversizedSignatureTarget,
            [IO.FileMode]::Open,
            [IO.FileAccess]::ReadWrite
        )
        try {
            if ($fixtureStream.Length -lt $minimumFixtureLength) {
                $fixtureStream.SetLength($minimumFixtureLength)
            }
        } finally {
            $fixtureStream.Dispose()
        }
        $fixtureLength = ([IO.FileInfo]::new($oversizedSignatureTarget)).Length
        if ($certificateDirectorySize -le 16MB -or $fixtureLength -lt $minimumFixtureLength) {
            throw "embedded signature size-limit fixture is invalid"
        }
        Write-Host "embedded signature cap fixture bytes=$fixtureLength cap=$(16MB)"
        $oversizedSignatureRejected = $false
        try {
            Read-EmbeddedSignatureCms $oversizedSignatureTarget
        } catch {
            if ($_.Exception.Message -cne "Embedded Authenticode signature has an invalid size") { throw }
            $oversizedSignatureRejected = $true
        }
        if (-not $oversizedSignatureRejected) {
            throw "embedded signature size limit self-test failed"
        }

        $policyCases = @(
            @{
                Name = "missing timestamp"
                Cms = (New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "2.16.840.1.101.3.4.2.1")
                Error = $null
            },
            @{
                Name = "invalid timestamp"
                Cms = (New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "2.16.840.1.101.3.4.2.1" -Timestamp -InvalidTimestamp)
                Error = "Authenticode RFC 3161 timestamp is invalid"
            },
            @{
                Name = "SHA-1 signer digest"
                Cms = (New-SelfTestCms $certificate "1.3.14.3.2.26" `
                    "2.16.840.1.101.3.4.2.1" -Timestamp)
                Error = "Authenticode signature does not use SHA-256"
            },
            @{
                Name = "SHA-1 timestamp signer digest"
                Cms = (New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "2.16.840.1.101.3.4.2.1" -Timestamp -TimestampSignerDigestOid "1.3.14.3.2.26")
                Error = "Authenticode RFC 3161 timestamp signature does not use SHA-256"
            },
            @{
                Name = "SHA-1 timestamp imprint"
                Cms = (New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "1.3.14.3.2.26" -Timestamp)
                Error = "Authenticode RFC 3161 message imprint does not use SHA-256"
            },
            @{
                Name = "SHA-256 timestamp imprint"
                Cms = (New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "2.16.840.1.101.3.4.2.1" -Timestamp)
                Error = $null
            }
        )
        foreach ($case in $policyCases) {
            if ($null -eq $case.Cms -or
                $case.Cms.GetType() -ne [Security.Cryptography.Pkcs.SignedCms]) {
                throw "$($case.Name) fixture did not produce exactly one SignedCms"
            }
        }
        foreach ($case in $policyCases) {
            $cmsReader = { $case.Cms }.GetNewClosure()
            $errorMessage = $null
            try {
                $validated = Get-EmbeddedAuthenticodeSignature "fixture.exe" "signtool.exe" `
                    $acceptVerification $cmsReader
            } catch {
                $errorMessage = $_.Exception.Message
            }
            if ($case.Name -eq "missing timestamp") {
                if ($errorMessage -or $null -ne $validated.TimeStamperCertificate) {
                    throw "missing timestamp fixture self-test failed: $errorMessage"
                }
            } elseif ($errorMessage -cne $case.Error) {
                throw "$($case.Name) fixture self-test failed: $errorMessage"
            } elseif ($null -eq $case.Error -and $null -eq $validated.TimeStamperCertificate) {
                throw "$($case.Name) fixture self-test failed"
            }
        }
        $password = "self-test-password"
        [IO.File]::WriteAllBytes($testPfx, $certificate.Export(
                [Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $password))
        if ($env:OS -eq "Windows_NT") {
            $signtool = Find-SignTool
            Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $catalogTarget
            $catalogBefore = Get-AuthenticodeSignature -LiteralPath $catalogTarget
            if ($catalogBefore.SignatureType -ne "Catalog") {
                throw "catalog precedence self-test source is not catalog signed"
            }
            $signResult = Invoke-BoundedProcess $signtool @(
                "sign", "/fd", "sha256", "/f", $testPfx, "/p", $password, $catalogTarget
            ) 120000 "embedded signature self-test" $catalogTarget
            if ($signResult.ExitCode -ne 0) { throw "embedded signature self-test signing failed" }
            $catalogAfter = Get-AuthenticodeSignature -LiteralPath $catalogTarget
            if ($catalogAfter.SignatureType -ne "Catalog") {
                throw "catalog precedence self-test did not reproduce catalog selection"
            }
            $verificationCalls = [Collections.Generic.List[object]]::new()
            $acceptVerification = {
                param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
                $verificationCalls.Add([pscustomobject]@{
                    Executable = $Exe; Arguments = @($RunnerArguments); Timeout = $Timeout
                    Phase = $Phase; Target = $RunnerTarget
                })
                [pscustomobject]@{ ExitCode = 0 }
            }.GetNewClosure()
            $rejectSmokeVerification = {
                throw "self-signed smoke verification called SignTool verify"
            }
            $embedded = Get-EmbeddedAuthenticodeSignature $catalogTarget $signtool `
                $rejectSmokeVerification -RequireTrustedChain $false
            Assert-AuthenticodeSigner $embedded $certificate
            if ($null -ne $embedded.TimeStamperCertificate) {
                throw "untimestamped embedded signature self-test exposed a timestamp"
            }
            [void](Get-EmbeddedAuthenticodeSignature $catalogTarget $signtool $acceptVerification)
            if ($verificationCalls.Count -ne 1 -or
                [string]::Join(" ", $verificationCalls[0].Arguments) -cne
                    "verify /pa /all /tw $catalogTarget" -or
                $verificationCalls[0].Timeout -ne 120000) {
                throw "embedded verification mode self-test failed"
            }

            Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $sha1Target
            $sha1Result = Invoke-BoundedProcess $signtool @(
                "sign", "/fd", "sha1", "/f", $testPfx, "/p", $password, $sha1Target
            ) 120000 "SHA-1 rejection self-test" $sha1Target
            if ($sha1Result.ExitCode -ne 0) { throw "SHA-1 rejection self-test signing failed" }
            $sha1Rejected = $false
            try {
                Get-EmbeddedAuthenticodeSignature $sha1Target $signtool $acceptVerification
            } catch {
                if ($_.Exception.Message -cne "Authenticode file digest does not use SHA-256") { throw }
                $sha1Rejected = $true
            }
            if (-not $sha1Rejected) { throw "SHA-1 embedded signature self-test failed" }
        }
        $otherCertificate = $request.CreateSelfSigned(
            [DateTimeOffset]::UtcNow.AddMinutes(-1),
            [DateTimeOffset]::UtcNow.AddMinutes(4)
        )
        try {
            $normalized = Normalize-CertificateThumbprint (
                "  " + ($certificate.Thumbprint -replace "(.{2})", '$1:') + "  "
            )
            if ($normalized -cne $certificate.Thumbprint.ToUpperInvariant()) {
                throw "certificate thumbprint normalization self-test failed"
            }

            $invalidStatuses = @(
                "UnknownError",
                "NotSigned",
                "HashMismatch",
                "NotTrusted",
                "NotSupportedFileFormat",
                "Incompatible"
            )
            foreach ($status in $invalidStatuses) {
                $invalidSignature = [pscustomobject]@{
                    Status = $status
                    SignatureType = "Authenticode"
                    SignerCertificate = $certificate
                }
                $rejected = $false
                try {
                    Assert-AuthenticodeSigner $invalidSignature $certificate
                } catch {
                    if ($_.Exception.Message -cne "Authenticode signature status is not valid") {
                        throw
                    }
                    $rejected = $true
                }
                if (-not $rejected) { throw "$status signature status self-test failed" }
            }

            $identityCases = @(
                @{
                    Name = "missing signer"
                    Error = "Authenticode signer does not match the prepared PFX"
                    Signature = [pscustomobject]@{
                        Status = "Valid"
                        SignatureType = "Authenticode"
                        SignerCertificate = $null
                    }
                },
                @{
                    Name = "non-Authenticode signature"
                    Error = "Signed file did not expose an embedded Authenticode signature"
                    Signature = [pscustomobject]@{
                        Status = "Valid"
                        SignatureType = "Catalog"
                        SignerCertificate = $certificate
                    }
                },
                @{
                    Name = "malformed signer thumbprint"
                    Error = "Certificate thumbprint is not a SHA-1 hexadecimal value"
                    Signature = [pscustomobject]@{
                        Status = "Valid"
                        SignatureType = "Authenticode"
                        SignerCertificate = [pscustomobject]@{ Thumbprint = "not-a-thumbprint" }
                    }
                },
                @{
                    Name = "mismatched signer thumbprint"
                    Error = "Authenticode signer does not match the prepared PFX"
                    Signature = [pscustomobject]@{
                        Status = "Valid"
                        SignatureType = "Authenticode"
                        SignerCertificate = $otherCertificate
                    }
                }
            )
            foreach ($case in $identityCases) {
                $rejected = $false
                try {
                    Assert-AuthenticodeSigner $case.Signature $certificate
                } catch {
                    if ($_.Exception.Message -cne $case.Error) { throw }
                    $rejected = $true
                }
                if (-not $rejected) { throw "$($case.Name) self-test failed" }
            }

            $validSignature = [pscustomobject]@{
                Status = "Valid"
                SignatureType = "Authenticode"
                SignerCertificate = $certificate
            }
            Assert-AuthenticodeSigner $validSignature $certificate

            $routingTarget = Join-Path ([IO.Path]::GetTempPath()) "signing-routing-$PID.exe"
            [IO.File]::WriteAllBytes($routingTarget, [byte[]]@(0))
            $runnerCalls = [Collections.Generic.List[object]]::new()
            $routingCertificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
                $certificate.Export([Security.Cryptography.X509Certificates.X509ContentType]::Cert)
            )
            $routingState = [pscustomobject]@{
                Pfx = "routing-test.pfx"
                Password = "routing-password"
                TimestampUrl = "http://tsa.invalid.test"
                Certificate = $routingCertificate
            }
            $fakeRunner = {
                param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
                $runnerCalls.Add([pscustomobject]@{
                    Executable = $Exe; Arguments = @($RunnerArguments); Timeout = $Timeout
                    Phase = $Phase; Target = $RunnerTarget
                })
                [pscustomobject]@{ ExitCode = 0 }
            }.GetNewClosure()
            $fakeSignature = [pscustomobject]@{
                Status = "Valid"
                SignatureType = "Authenticode"
                SignerCertificate = $routingCertificate
                TimeStamperCertificate = $certificate
            }
            try {
                $env:OS = "Windows_NT"
                $fakeStateReader = { $routingState }.GetNewClosure()
                $trustedChainChecks = [Collections.Generic.List[bool]]::new()
                $fakeSignatureReader = {
                    param($Path, $Tool, $Runner, $RequireTrustedChain)
                    $trustedChainChecks.Add($RequireTrustedChain)
                    $fakeSignature
                }.GetNewClosure()
                Invoke-WindowsSign $routingTarget $fakeRunner $fakeStateReader `
                    { "fake-signtool.exe" } $fakeSignatureReader
                if ($runnerCalls.Count -ne 1 -or
                    $trustedChainChecks.Count -ne 1 -or $trustedChainChecks[0] -or
                    $runnerCalls[0].Executable -cne "fake-signtool.exe" -or
                    $runnerCalls[0].Timeout -ne 120000 -or
                    $runnerCalls[0].Phase -cne "SignTool signing" -or
                    $runnerCalls[0].Target -cne $routingTarget -or
                    $runnerCalls[0].Arguments[-1] -cne $routingTarget) {
                    throw "Invoke-WindowsSign bounded-runner routing self-test failed"
                }

                $verifyHash = (Get-FileHash -LiteralPath $routingTarget -Algorithm SHA256).Hash
                $verifyPfxPath = [Environment]::GetEnvironmentVariable(
                    "WINDOWS_CERTIFICATE_PFX_PATH")
                $verifyTimestampUrl = [Environment]::GetEnvironmentVariable(
                    "WINDOWS_SIGNING_TIMESTAMP_URL")
                $verifyCalls = [Collections.Generic.List[object]]::new()
                $verifyIssuerRsa = [Security.Cryptography.RSA]::Create(2048)
                $verifyIssuerRequest = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    "CN=CopyPaste verification self-test issuer",
                    $verifyIssuerRsa,
                    [Security.Cryptography.HashAlgorithmName]::SHA256,
                    [Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $verifyIssuerRequest.CertificateExtensions.Add(
                    [Security.Cryptography.X509Certificates.X509BasicConstraintsExtension]::new(
                        $true, $false, 0, $true)
                )
                $verifyIssuer = $verifyIssuerRequest.CreateSelfSigned(
                    [DateTimeOffset]::UtcNow.AddMinutes(-1), [DateTimeOffset]::UtcNow.AddMinutes(5))
                $verifyLeafRsa = [Security.Cryptography.RSA]::Create(2048)
                $verifyLeafRequest = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
                    "CN=CopyPaste verification self-test leaf",
                    $verifyLeafRsa,
                    [Security.Cryptography.HashAlgorithmName]::SHA256,
                    [Security.Cryptography.RSASignaturePadding]::Pkcs1
                )
                $verifyLeaf = $verifyLeafRequest.Create(
                    $verifyIssuer,
                    [DateTimeOffset]::UtcNow.AddMinutes(-1),
                    [DateTimeOffset]::UtcNow.AddMinutes(4),
                    [byte[]](1..16)
                )
                Write-Host "PHASE: nonmutating verification routing"
                $verifyCases = @(
                    @{ Name = "valid"; Error = $null },
                    @{ Name = "unsigned"; Error = "Authenticode signature status is not valid" },
                    @{ Name = "wrong signer"; Error = "Authenticode signer does not match the prepared PFX" },
                    @{ Name = "missing timestamp"; Error = "Authenticode signature is missing its RFC 3161 timestamp" },
                    @{ Name = "malformed signature"; Error = "Embedded Authenticode signature contains malformed ASN.1" }
                )
                foreach ($case in $verifyCases) {
                    $verifyCertificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
                        $verifyLeaf.Export([Security.Cryptography.X509Certificates.X509ContentType]::Cert))
                    try {
                        $verifyState = [pscustomobject]@{
                            Pfx = "verify-test.pfx"
                            Password = "verify-password"
                            TimestampUrl = "http://tsa.invalid.test"
                            Certificate = $verifyCertificate
                        }
                        $verifyStateReader = { $verifyState }.GetNewClosure()
                        $verifySignatureReader = {
                            param($Path, $Tool, $Runner, $RequireTrustedChain)
                            [void](& $Runner $Tool @("verify", "/pa", "/all", "/tw", $Path) `
                                120000 "SignTool embedded verification" $Path)
                            if (-not $RequireTrustedChain) {
                                throw "CA-backed verification unexpectedly skipped trusted-chain policy"
                            }
                            if ($case.Name -eq "malformed signature") {
                                throw "Embedded Authenticode signature contains malformed ASN.1"
                            }
                            $signature = [pscustomobject]@{
                                Status = "Valid"; SignatureType = "Authenticode"
                                SignerCertificate = $verifyCertificate
                                TimeStamperCertificate = $certificate
                            }
                            if ($case.Name -eq "unsigned") { $signature.Status = "NotSigned" }
                            if ($case.Name -eq "wrong signer") {
                                $signature.SignerCertificate = $otherCertificate
                            }
                            if ($case.Name -eq "missing timestamp") {
                                $signature.TimeStamperCertificate = $null
                            }
                            return $signature
                        }.GetNewClosure()
                        $verifyRunner = {
                            param($Exe, $RunnerArguments, $Timeout, $Phase, $RunnerTarget)
                            $verifyCalls.Add([pscustomobject]@{
                                Executable = $Exe; Arguments = @($RunnerArguments); Timeout = $Timeout
                                Phase = $Phase; Target = $RunnerTarget
                            })
                            [pscustomobject]@{ ExitCode = 0 }
                        }.GetNewClosure()
                        $errorMessage = $null
                        try {
                            Invoke-WindowsVerify $routingTarget $verifyRunner $verifyStateReader `
                                { "fake-signtool.exe" } $verifySignatureReader
                        } catch {
                            $errorMessage = $_.Exception.Message
                        }
                        if ($errorMessage -cne $case.Error) {
                            throw "Invoke-WindowsVerify $($case.Name) self-test failed: $errorMessage"
                        }
                        if ((Get-FileHash -LiteralPath $routingTarget -Algorithm SHA256).Hash -cne $verifyHash) {
                            throw "Invoke-WindowsVerify $($case.Name) changed its target"
                        }
                        $disposed = $false
                        try {
                            [void]$verifyCertificate.Export(
                                [Security.Cryptography.X509Certificates.X509ContentType]::Cert)
                        } catch {
                            $disposed = $true
                        }
                        if (-not $disposed) {
                            throw "Invoke-WindowsVerify $($case.Name) did not dispose its certificate"
                        }
                    } finally {
                        $verifyCertificate.Dispose()
                    }
                }
                if ($verifyCalls.Count -ne $verifyCases.Count -or
                    @($verifyCalls | Where-Object {
                            $_.Arguments.Count -ne 5 -or $_.Arguments[0] -cne "verify" -or
                            [string]::Join(" ", $_.Arguments) -cne
                                "verify /pa /all /tw $routingTarget" -or
                            $_.Executable -cne "fake-signtool.exe" -or $_.Timeout -ne 120000 -or
                            $_.Phase -cne "SignTool embedded verification" -or
                            $_.Target -cne $routingTarget
                        }).Count -ne 0) {
                    throw "Invoke-WindowsVerify runner self-test failed"
                }
                if ([Environment]::GetEnvironmentVariable("WINDOWS_CERTIFICATE_PFX_PATH") -cne $verifyPfxPath -or
                    [Environment]::GetEnvironmentVariable("WINDOWS_SIGNING_TIMESTAMP_URL") -cne $verifyTimestampUrl) {
                    throw "Invoke-WindowsVerify changed prepared signing state"
                }

                $untimestampedCms = New-SelfTestCms $certificate "2.16.840.1.101.3.4.2.1" `
                    "2.16.840.1.101.3.4.2.1"
                $untimestampedState = [pscustomobject]@{
                    Pfx = "untimestamped-test.pfx"
                    Password = "untimestamped-password"
                    TimestampUrl = "http://tsa.invalid.test"
                    Certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
                        $certificate.Export(
                            [Security.Cryptography.X509Certificates.X509ContentType]::Cert))
                }
                if ($null -eq $untimestampedCms -or
                    $untimestampedCms.GetType() -ne [Security.Cryptography.Pkcs.SignedCms]) {
                    throw "untimestamped signing fixture did not produce exactly one SignedCms"
                }
                $untimestampedStateReader = { $untimestampedState }.GetNewClosure()
                $untimestampedCmsReader = { $untimestampedCms }.GetNewClosure()
                $embeddedSignatureReader = ${function:Get-EmbeddedAuthenticodeSignature}
                $untimestampedSignatureReader = {
                    param($Path, $Tool, $Runner, $RequireTrustedChain)
                    & $embeddedSignatureReader $Path $Tool $Runner $untimestampedCmsReader `
                        $RequireTrustedChain
                }.GetNewClosure()
                $missingTimestampRejected = $false
                try {
                    Invoke-WindowsSign $routingTarget $fakeRunner $untimestampedStateReader `
                        { "fake-signtool.exe" } $untimestampedSignatureReader
                } catch {
                    if ($_.Exception.Message -cne
                        "Authenticode signature is missing its RFC 3161 timestamp") { throw }
                    $missingTimestampRejected = $true
                }
                if (-not $missingTimestampRejected) {
                    throw "Invoke-WindowsSign missing timestamp self-test failed"
                }
                if ($runnerCalls.Count -ne 2 -or
                    $runnerCalls[1].Phase -cne "SignTool signing" -or
                    $runnerCalls[1].Timeout -ne 120000 -or
                    $trustedChainChecks.Count -ne 1 -or $trustedChainChecks[0]) {
                    throw "Invoke-WindowsSign missing timestamp routing self-test failed: " +
                        ([string]::Join(" | ", @($runnerCalls | ForEach-Object {
                            "$($_.Phase):$([string]::Join(' ', $_.Arguments))"
                        })))
                }
            } finally {
                Remove-Item -LiteralPath $routingTarget -Force -ErrorAction SilentlyContinue
            }
        } finally {
            $otherCertificate.Dispose()
        }
        $env:WINDOWS_SIGNING_CERTIFICATE_BASE64 = [Convert]::ToBase64String(
            $certificate.Export([Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $password)
        )
        $env:WINDOWS_SIGNING_CERTIFICATE_PASSWORD = $password
        $env:WINDOWS_TIMESTAMP_URL = "https://timestamp.digicert.com"
        $env:GITHUB_ENV = $testEnvironment
        $script:OutputPfxPath = $testPfx
        $script:PersistEnvironment = $true
        Prepare-WindowsSigning
        $state = Get-PreparedSigningState
        $state.Certificate.Dispose()
        if ($state.TimestampUrl -ne "http://timestamp.digicert.com") {
            throw "prepared timestamp self-test failed"
        }
        $persisted = @(Get-Content -LiteralPath $testEnvironment)
        if ($persisted -notcontains "WINDOWS_CERTIFICATE_PFX_PATH=$testPfx" -or
            $persisted -notcontains "WINDOWS_SIGNING_TIMESTAMP_URL=http://timestamp.digicert.com") {
            throw "GitHub environment persistence self-test failed"
        }
    } finally {
        Remove-Item -LiteralPath $testPfx -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $testEnvironment -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $catalogTarget -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $sha1Target -Force -ErrorAction SilentlyContinue
        Remove-Item -LiteralPath $oversizedSignatureTarget -Force -ErrorAction SilentlyContinue
        if ($verifyLeaf) { $verifyLeaf.Dispose() }
        if ($verifyIssuer) { $verifyIssuer.Dispose() }
        if ($verifyLeafRsa) { $verifyLeafRsa.Dispose() }
        if ($verifyIssuerRsa) { $verifyIssuerRsa.Dispose() }
        if ($certificate) { $certificate.Dispose() }
        $rsa.Dispose()
        foreach ($name in $old.Keys) {
            [Environment]::SetEnvironmentVariable($name, $old[$name])
        }
    }
    Write-Host "PASS: Windows signing preparation and timestamp contract"
}

switch ($Operation) {
    "Prepare" { Prepare-WindowsSigning }
    "PrepareExternal" { Prepare-ExternalSigning }
    "Validate" {
        $state = Get-PreparedSigningState
        if ($state.Certificate) { $state.Certificate.Dispose() }
    }
    "Identity" {
        # The signer every release binary must carry, for the signing coverage check.
        $state = Get-PreparedSigningState
        try {
            $identity = if ($state.Certificate) {
                [ordered]@{
                    thumbprint = Normalize-CertificateThumbprint $state.Certificate.Thumbprint
                    untrustedRoot = Test-SelfSignedCertificate $state.Certificate
                }
            } else {
                [ordered]@{ thumbprint = $state.ExpectedThumbprint; untrustedRoot = $false }
            }
            ConvertTo-Json -Compress -InputObject $identity
        } finally {
            if ($state.Certificate) { $state.Certificate.Dispose() }
        }
    }
    "Sign" { Invoke-WindowsSign $File }
    "Verify" { Invoke-WindowsVerify $File }
    "Cleanup" {
        $pfx = [Environment]::GetEnvironmentVariable("WINDOWS_CERTIFICATE_PFX_PATH")
        if (-not [string]::IsNullOrWhiteSpace($pfx)) {
            Remove-Item -LiteralPath $pfx -Force -ErrorAction SilentlyContinue
        }
        $env:WINDOWS_CERTIFICATE_PFX_PATH = $null
        $env:WINDOWS_SIGNING_TIMESTAMP_URL = $null
        $env:WINDOWS_SIGNING_EXPECTED_THUMBPRINT = $null
    }
    "SelfTest" { Invoke-SelfTest }
}
