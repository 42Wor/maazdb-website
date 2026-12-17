param(
    [string]$Version = "13.6.0",
    [string]$BaseUrl = "https://maazdb.vercel.app",
    [switch]$UseInstaller,
    [switch]$SkipVerify
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Version = $Version.TrimStart("v")
$BaseUrl = $BaseUrl.TrimEnd("/")

if (-not [Environment]::Is64BitOperatingSystem) {
    throw "MaazDB requires 64-bit Windows (x64)."
}

$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
if ($arch -ne "AMD64") {
    Write-Warning "Detected architecture '$arch'. Prebuilt Windows binaries target x64 (AMD64)."
}

$AssetName = if ($UseInstaller) { "maazdb-windows-installer-x64.exe" } else { "maazdb-windows-amd64.zip" }
$ChecksumFile = "checksums-windows.txt"
$DownloadUrl = "$BaseUrl/api/download/?tag=v$Version&asset=$AssetName"
$ChecksumUrl = "$BaseUrl/api/download/?tag=v$Version&asset=$ChecksumFile"
$InstallDir = Join-Path $env:USERPROFILE ".maazdb\bin"

Write-Host "=== MaazDB Windows Setup (v$Version) ===" -ForegroundColor Cyan

$secProto = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
if ([Enum]::GetNames([Net.SecurityProtocolType]) -contains "Tls13") {
    $secProto = $secProto -bor [Net.SecurityProtocolType]::Tls13
}
[Net.ServicePointManager]::SecurityProtocol = $secProto

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ("maazdb-" + [Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
$ArtifactPath = Join-Path $TmpDir $AssetName
$ChecksumPath = Join-Path $TmpDir $ChecksumFile

try {
    Write-Host "-> Downloading $AssetName (v$Version)..." -ForegroundColor Gray
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $ArtifactPath -UseBasicParsing

    if (-not $SkipVerify) {
        Write-Host "-> Downloading $ChecksumFile..." -ForegroundColor Gray
        Invoke-WebRequest -Uri $ChecksumUrl -OutFile $ChecksumPath -UseBasicParsing

        $expectedHash = $null
        foreach ($line in @(Get-Content -LiteralPath $ChecksumPath)) {
            if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?\.?/?(.+?)\s*$') {
                if ($Matches[2].Trim() -eq $AssetName) {
                    $expectedHash = $Matches[1].ToLowerInvariant()
                    break
                }
            }
        }
        if (-not $expectedHash) {
            throw "SHA-256 entry for '$AssetName' not found in $ChecksumFile."
        }
        $actualHash = (Get-FileHash -LiteralPath $ArtifactPath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 verification failed. Expected $expectedHash, got $actualHash."
        }
        Write-Host "-> SHA-256 verified." -ForegroundColor Green
    }

    $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    Write-Host "-> Stopping active MaazDB processes..." -ForegroundColor Gray
    if ($IsAdmin -and (Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue)) {
        Stop-Service -Name "MaazDB" -Force -ErrorAction SilentlyContinue
    }
    Stop-Process -Name "maazdb-server" -Force -ErrorAction SilentlyContinue
    Stop-Process -Name "maazdb-cli" -Force -ErrorAction SilentlyContinue

    if ($UseInstaller) {
        Write-Host "-> Running silent installer..." -ForegroundColor Gray
        $proc = Start-Process -FilePath $ArtifactPath -ArgumentList @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-") -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "Installer exited with code $($proc.ExitCode)."
        }
        $InstallDir = Join-Path $env:LOCALAPPDATA "Programs\MaazDB"
    }
    else {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::ExtractToDirectory($ArtifactPath, $TmpDir)

        $ExtractedFolder = Join-Path $TmpDir "maazdb-windows-amd64"
        $SourcePath = if (Test-Path -LiteralPath $ExtractedFolder) { $ExtractedFolder } else { $TmpDir }
        if (-not @(Get-ChildItem -LiteralPath $SourcePath -Filter "*.exe")) {
            throw "Downloaded archive contains no executables."
        }

        if (-not (Test-Path -LiteralPath $InstallDir)) {
            New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
        }
        Copy-Item -Path (Join-Path $SourcePath "*.exe") -Destination $InstallDir -Force

        if ($IsAdmin) {
            $ServerExe = Join-Path $InstallDir "maazdb-server.exe"
            if (Test-Path -LiteralPath $ServerExe) {
                if ($null -eq (Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue)) {
                    New-Service -Name "MaazDB" -BinaryPathName "`"$ServerExe`"" -DisplayName "MaazDB Database Engine" -StartupType Automatic | Out-Null
                }
                Start-Service -Name "MaazDB" -ErrorAction SilentlyContinue
            }
        }

        $UserPath = [Environment]::GetEnvironmentVariable("PATH", "User")
        $parts = if ($UserPath) { $UserPath.Split(';', [StringSplitOptions]::RemoveEmptyEntries) } else { @() }
        if ($parts -notcontains $InstallDir) {
            $NewPath = (@($parts) + $InstallDir) -join ';'
            [Environment]::SetEnvironmentVariable("PATH", $NewPath, "User")
            Write-Host "-> Added $InstallDir to User PATH." -ForegroundColor Cyan
        }
    }

    if ((Test-Path -LiteralPath $InstallDir) -and (($env:Path -split ';') -notcontains $InstallDir)) {
        $env:Path = "$InstallDir;$env:Path"
    }

    Write-Host "MaazDB v$Version installed to $InstallDir. Run: maazdb-cli" -ForegroundColor Green
}
finally {
    Remove-Item -LiteralPath $TmpDir -Recurse -Force -ErrorAction SilentlyContinue
}