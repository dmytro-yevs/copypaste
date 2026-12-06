param(
    [Parameter(Mandatory = $true)]
    [string]$Installer,
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+$')]
    [string]$Version
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest
if ($env:OS -ne "Windows_NT") { throw "Windows smoke requires Windows" }
$installerPath = (Resolve-Path -LiteralPath $Installer).Path
$installDirectory = Join-Path $env:LOCALAPPDATA "Programs\CopyPaste"
$app = Join-Path $installDirectory "CopyPaste.exe"
$cli = Join-Path $installDirectory "copypaste-cli.exe"
$uninstaller = Join-Path $installDirectory "Uninstall.exe"
$uninstallKey = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\CopyPaste"

try {
    $install = Start-Process -FilePath $installerPath -ArgumentList "/S" -Wait -PassThru
    if ($install.ExitCode -ne 0) { throw "installer exited with $($install.ExitCode)" }
    if (-not (Test-Path -LiteralPath $app -PathType Leaf)) { throw "installed application is missing" }
    if (-not (Test-Path -LiteralPath $cli -PathType Leaf)) { throw "installed CLI is missing" }
    if (-not (Test-Path -LiteralPath $uninstaller -PathType Leaf)) { throw "installed uninstaller is missing" }
    # The uninstaller ships as a signed file; one written at install time would carry no signature.
    $applicationSigner = (Get-AuthenticodeSignature -LiteralPath $app).SignerCertificate
    $uninstallerSigner = (Get-AuthenticodeSignature -LiteralPath $uninstaller).SignerCertificate
    if ($null -eq $applicationSigner -or $null -eq $uninstallerSigner -or
        $uninstallerSigner.Thumbprint -cne $applicationSigner.Thumbprint) {
        throw "installed uninstaller is not signed by the application signer"
    }
    $cliVersion = & $cli --version
    if ($LASTEXITCODE -ne 0 -or $cliVersion -cne "copypaste-cli $Version") {
        throw "installed CLI did not report the release version"
    }
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if (@("$userPath" -split ";") -notcontains $installDirectory) {
        throw "installer did not put the CLI directory on the user PATH"
    }
    $installedVersion = (Get-ItemProperty -LiteralPath $uninstallKey -ErrorAction Stop).DisplayVersion
    if ($installedVersion -cne $Version) {
        throw "installed application version $installedVersion does not match $Version"
    }

    $process = Start-Process -FilePath $app -PassThru
    $daemon = $null
    for ($attempt = 0; $attempt -lt 60 -and $null -eq $daemon; $attempt++) {
        Start-Sleep -Milliseconds 500
        if ($process.HasExited) { throw "installed application exited during startup: $($process.ExitCode)" }
        $daemon = Get-CimInstance Win32_Process -Filter "Name = 'copypaste-daemon.exe'" |
            Where-Object { $_.ParentProcessId -eq $process.Id } |
            Select-Object -First 1
    }
    if ($null -eq $daemon) { throw "installed application did not start its bundled daemon" }
    # The CLI finds the app's daemon on its own, as a terminal or an MCP client would.
    $reached = $false
    for ($attempt = 0; $attempt -lt 40 -and -not $reached; $attempt++) {
        & $cli status *> $null
        $reached = $LASTEXITCODE -eq 0
        if (-not $reached) { Start-Sleep -Milliseconds 250 }
    }
    if (-not $reached) { throw "installed CLI did not reach the app's daemon" }

    Stop-Process -Id $process.Id
    $process.WaitForExit(10000) | Out-Null
    for ($attempt = 0; $attempt -lt 40; $attempt++) {
        $alive = Get-Process -Id $daemon.ProcessId -ErrorAction SilentlyContinue
        if ($null -eq $alive) { break }
        Start-Sleep -Milliseconds 250
    }
    if (Get-Process -Id $daemon.ProcessId -ErrorAction SilentlyContinue) {
        throw "bundled daemon survived application exit"
    }
} finally {
    Get-Process CopyPaste -ErrorAction SilentlyContinue | Stop-Process -Force
    Get-Process copypaste-daemon -ErrorAction SilentlyContinue | Stop-Process -Force
    if (Test-Path -LiteralPath $uninstaller -PathType Leaf) {
        Start-Process -FilePath $uninstaller -ArgumentList "/S" -Wait | Out-Null
    }
}

$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if (@("$userPath" -split ";") -contains $installDirectory) {
    throw "uninstaller left the CLI directory on the user PATH"
}

Write-Host "verified Windows installer and app-owned daemon lifecycle"
