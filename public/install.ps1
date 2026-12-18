param(
    [string]$Version = "13.6.0",
    [string]$BaseUrl = "https://maazdb.vercel.app",
    [switch]$UseInstaller,
    [switch]$SkipVerify,
    [switch]$Uninstall,
    [switch]$Purge,
    [switch]$Status,
    [switch]$Help
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

$Version = $Version.TrimStart("v")
$BaseUrl = $BaseUrl.TrimEnd("/")

if (-not $Help -and -not $Status -and -not $Uninstall) {
    $envAction = if ($env:MAAZDB_ACTION) { $env:MAAZDB_ACTION.ToLowerInvariant() } else { "" }
    switch ($envAction) {
        "help" { $Help = $true }
        "status" { $Status = $true }
        "uninstall" { $Uninstall = $true }
    }
}

$UserBinDir = Join-Path $env:USERPROFILE ".maazdb\bin"
$DataDir = Join-Path $env:USERPROFILE ".maazdb"
$InstallerAppDir = Join-Path $env:LOCALAPPDATA "Programs\MaazDB"

function Show-Help {
    Write-Host @"
MaazDB Windows Installer (x64)

Usage:
  irm https://maazdb.vercel.app/install.ps1 | iex
  & ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) [OPTIONS]

Options:
  -Version <ver>    Install a specific release version (default: 13.6.0)
  -UseInstaller     Download and silently run the .exe setup wizard
  -Status           Show installed paths, processes, service state, and PATH
  -Uninstall        Stop services/processes and remove binaries & PATH (keeps data)
  -Purge            With -Uninstall, also delete $DataDir data/config/certs
  -SkipVerify       Skip SHA-256 verification (not recommended)
  -Help             Show this help message
"@
}

function Stop-MaazDbProcesses {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin -and (Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue)) {
        Stop-Service -Name "MaazDB" -Force -ErrorAction SilentlyContinue
    }
    Stop-Process -Name "maazdb-server" -Force -ErrorAction SilentlyContinue
    Stop-Process -Name "maazdb-cli" -Force -ErrorAction SilentlyContinue
}

function Show-Status {
    Write-Host "=== MaazDB Windows Status ===" -ForegroundColor Cyan
    $found = $false
    foreach ($dir in @($UserBinDir, $InstallerAppDir)) {
        foreach ($exe in @("maazdb-server.exe", "maazdb-cli.exe")) {
            $p = Join-Path $dir $exe
            if (Test-Path -LiteralPath $p) {
                $found = $true
                $ver = $null
                try { $ver = (& $p --version 2>$null | Select-Object -First 1) } catch {}
                $label = if ($ver) { "$p ($ver)" } else { $p }
                Write-Host "Binary:  $label" -ForegroundColor Green
            }
        }
    }
    if (-not $found) {
        Write-Host "Binary:  not installed" -ForegroundColor Yellow
    }

    $procs = @(Get-Process -Name "maazdb-server", "maazdb-cli" -ErrorAction SilentlyContinue)
    if ($procs.Count -gt 0) {
        Write-Host ("Process: running ({0})" -f (($procs | Select-Object -ExpandProperty ProcessName -Unique) -join ", ")) -ForegroundColor Green
    } else {
        Write-Host "Process: not running"
    }

    $svc = Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue
    if ($svc) {
        Write-Host "Service: MaazDB ($($svc.Status))" -ForegroundColor Cyan
    } else {
        Write-Host "Service: not registered"
    }

    $userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    $parts = if ($userPath) { $userPath.Split(';', [StringSplitOptions]::RemoveEmptyEntries) } else { @() }
    $inPath = ($parts -contains $UserBinDir) -or ($parts -contains $InstallerAppDir)
    Write-Host "User PATH configured: $inPath"
    if (Test-Path -LiteralPath $DataDir) {
        Write-Host "Data dir: $DataDir"
    }
}

function Invoke-Uninstall {
    Write-Host "=== MaazDB Windows Uninstaller ===" -ForegroundColor Cyan
    Stop-MaazDbProcesses

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin -and (Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue)) {
        & sc.exe delete MaazDB | Out-Null
    }

    $unins = Join-Path $InstallerAppDir "unins000.exe"
    if (Test-Path -LiteralPath $unins) {
        Start-Process -FilePath $unins -ArgumentList @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART") -Wait | Out-Null
    }
    if (Test-Path -LiteralPath $InstallerAppDir) {
        Remove-Item -LiteralPath $InstallerAppDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (Test-Path -LiteralPath $UserBinDir) {
        Remove-Item -LiteralPath $UserBinDir -Recurse -Force -ErrorAction SilentlyContinue
    }

    $userPath = [Environment]::GetEnvironmentVariable("PATH", "User")
    $parts = if ($userPath) { $userPath.Split(';', [StringSplitOptions]::RemoveEmptyEntries) } else { @() }
    $cleaned = @($parts | Where-Object { $_ -ne $UserBinDir -and $_ -ne $InstallerAppDir })
    [Environment]::SetEnvironmentVariable("PATH", ($cleaned -join ';'), "User")

    $envParts = @($env:Path -split ';' | Where-Object { $_ -and $_ -ne $UserBinDir -and $_ -ne $InstallerAppDir })
    $env:Path = ($envParts -join ';')

    if ($Purge -and (Test-Path -LiteralPath $DataDir)) {
        Remove-Item -LiteralPath $DataDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "MaazDB uninstalled and data directory ($DataDir) purged." -ForegroundColor Green
    } else {
        Write-Host "MaazDB binaries and services removed." -ForegroundColor Green
        if (Test-Path -LiteralPath $DataDir) {
            Write-Host "Preserved data/config at $DataDir (pass -Purge to delete)." -ForegroundColor Yellow
        }
    }
}

if ($Help) { Show-Help; return }
if ($Status) { Show-Status; return }
if ($Uninstall) { Invoke-Uninstall; return }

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
$InstallDir = $UserBinDir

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

    Write-Host "-> Stopping active MaazDB processes..." -ForegroundColor Gray
    Stop-MaazDbProcesses

    if ($UseInstaller) {
        Write-Host "-> Running silent installer..." -ForegroundColor Gray
        $proc = Start-Process -FilePath $ArtifactPath -ArgumentList @("/VERYSILENT", "/SUPPRESSMSGBOXES", "/NORESTART", "/SP-") -Wait -PassThru
        if ($proc.ExitCode -ne 0) {
            throw "Installer exited with code $($proc.ExitCode)."
        }
        $InstallDir = $InstallerAppDir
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

        $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        if ($isAdmin) {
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