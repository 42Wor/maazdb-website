param(
    [string]$Version = "13.6.0"
)

$ErrorActionPreference = "Stop"
$Repo = "42Wor/maazdb"
$Target = "maazdb-windows-amd64.zip"
$DownloadUrl = "https://github.com/$Repo/releases/download/v$Version/$Target"
$InstallDir = "$env:USERPROFILE\.maazdb\bin"

Write-Host "=== MaazDB Windows Setup (v$Version) ===" -ForegroundColor Cyan
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

$TmpDir = Join-Path ([System.IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
New-Item -ItemType Directory -Force -Path $TmpDir | Out-Null
$ZipFile = Join-Path $TmpDir $Target

try {
    Write-Host "-> Downloading $Target (v$Version)..." -ForegroundColor Gray
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls13
    Invoke-WebRequest -Uri $DownloadUrl -OutFile $ZipFile -UseBasicParsing

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipFile, $TmpDir)

    $ExtractedFolder = Join-Path $TmpDir "maazdb-windows-amd64"
    $SourcePath = if (Test-Path $ExtractedFolder) { $ExtractedFolder } else { $TmpDir }
    if (-not (Get-ChildItem -Path $SourcePath -Filter "*.exe")) {
        throw "Downloaded archive contains no executables."
    }

    Write-Host "-> Stopping active MaazDB processes..." -ForegroundColor Gray
    if ($IsAdmin -and (Get-Service -Name "MaazDB" -ErrorAction SilentlyContinue)) {
        Stop-Service -Name "MaazDB" -Force -ErrorAction SilentlyContinue
    }
    Stop-Process -Name "maazdb-server" -Force -ErrorAction SilentlyContinue
    Stop-Process -Name "maazdb-cli" -Force -ErrorAction SilentlyContinue

    if (!(Test-Path $InstallDir)) {
        New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
    }
    Copy-Item -Path "$SourcePath\*.exe" -Destination $InstallDir -Force

    if ($IsAdmin) {
        $ServerExe = Join-Path $InstallDir "maazdb-server.exe"
        if (Test-Path $ServerExe) {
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
        Write-Host "-> Added $InstallDir to User PATH. Restart your terminal." -ForegroundColor Cyan
    }

    Write-Host "MaazDB v$Version installed. Run: maazdb-cli" -ForegroundColor Green
}
finally {
    Remove-Item -Recurse -Force $TmpDir -ErrorAction SilentlyContinue
}