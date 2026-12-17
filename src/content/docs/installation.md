---
title: Installation
description: Install, check status, upgrade, or uninstall MaazDB v13.6.0 on Linux, macOS, or Windows with verified SHA-256 checksums.
section: Getting started
order: 1
---

MaazDB `v13.6.0` ships two core binaries per release archive: `maazdb-server` (the proprietary database engine) and `maazdb-cli` (the standalone interactive and batch client).

## Prerequisites

- **Supported platforms:** Linux (`amd64`), macOS (`arm64`), and Windows (`x64`).
- **Tools:** `curl` (or `wget`) and `tar` with `sha256sum`, `shasum`, or `openssl` on Unix; PowerShell 5.1+ on Windows 10/11/Server.
- **Network:** Outbound HTTPS access to `maazdb.vercel.app` (redirects to signed release downloads).
- **Port:** TCP port `8888` available on the host running `maazdb-server`.

Both installers (`install.sh` and `install.ps1`) automatically stop running MaazDB processes, download the platform checksum file, verify the SHA-256 hash before extracting, update `PATH`, and configure a background service where supported.

## Linux (`amd64`) & macOS (`arm64`)

### Option A: One-line installer (`install.sh`)

```sh
curl -sSfL https://maazdb.vercel.app/install.sh | sh
```

- **Root (`sudo`):** Installs binaries to `/usr/local/bin`, uses `/var/lib/maazdb` as the data directory, and configures `/etc/systemd/system/maazdb.service` on `systemd` Linux hosts.
- **Non-root user:** Installs binaries to `$HOME/.maazdb/bin`, uses `$HOME/.maazdb` as the data directory, configures `~/.config/systemd/user/maazdb.service` (`systemd` Linux) or `~/Library/LaunchAgents/com.maazdb.server.plist` (macOS), and adds `$HOME/.maazdb/bin` to `~/.zshrc`, `~/.bashrc`, `~/.config/fish/config.fish`, or `~/.profile`.

> Because `curl ... | sh` runs in a child shell, reload your profile once after a first non-root install:
> ```sh
> source ~/.bashrc   # or: source ~/.zshrc
> ```

### Installer flags (`install.sh`)

Pass flags using `sh -s -- <flag>`:

| Flag | Action |
|---|---|
| `--status` | Show installed binary paths, service state, and data directory |
| `--version 13.6.0` | Install or switch to a specific version |
| `--uninstall` | Stop service, remove binaries, service units, and `PATH` entry (keeps data) |
| `--uninstall --purge` | Same as `--uninstall`, plus delete data/config/certs (`~/.maazdb` / `/var/lib/maazdb`) |
| `--skip-verify` | Bypass SHA-256 verification (not recommended) |
| `--help` | Print installer usage and all flags |

Examples:

```sh
curl -sSfL https://maazdb.vercel.app/install.sh | sh -s -- --status
curl -sSfL https://maazdb.vercel.app/install.sh | sh -s -- --uninstall
curl -sSfL https://maazdb.vercel.app/install.sh | sh -s -- --uninstall --purge
```

### Option B: Manual archive

1. Download `maazdb-linux-amd64.tar.gz` or `maazdb-macos-arm64.tar.gz` and its checksum file from the [Install page](/install/).
2. Verify the SHA-256 digest (see **Verify artifacts and startup** below).
3. Extract and install the binaries:

   ```sh
   tar -xzf maazdb-linux-amd64.tar.gz
   sudo install -m 0755 maazdb-linux-amd64/maazdb-server /usr/local/bin/maazdb-server
   sudo install -m 0755 maazdb-linux-amd64/maazdb-cli /usr/local/bin/maazdb-cli
   ```

## Windows (`x64`)

### Option A: PowerShell installer (`install.ps1`)

```powershell
irm https://maazdb.vercel.app/install.ps1 | iex
```

This downloads `maazdb-windows-amd64.zip` and `checksums-windows.txt`, verifies the SHA-256 hash, installs `.exe` binaries to `%USERPROFILE%\.maazdb\bin`, updates User `PATH`, and registers/starts the `MaazDB` Windows Service when run as Administrator.

### Installer flags (`install.ps1`)

| Flag | Action |
|---|---|
| `-Status` | Show installed paths, running processes, `MaazDB` service state, and `PATH` |
| `-Version 13.6.0` | Install or switch to a specific version |
| `-UseInstaller` | Download and silently run `maazdb-windows-installer-x64.exe` instead of `.zip` |
| `-Uninstall` | Stop processes/service, remove binaries & `PATH` entry (keeps data) |
| `-Uninstall -Purge` | Same as `-Uninstall`, plus delete `%USERPROFILE%\.maazdb` data/config/certs |
| `-SkipVerify` | Bypass SHA-256 verification (not recommended) |
| `-Help` | Print installer usage and all flags |

Examples:

```powershell
& ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) -Status
& ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) -UseInstaller
& ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) -Uninstall
& ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) -Uninstall -Purge
```

### Option B: Manual installer executable or ZIP archive

1. Download `maazdb-windows-installer-x64.exe` or `maazdb-windows-amd64.zip`, plus `checksums-windows.txt`, from the [Install page](/install/).
2. Verify the SHA-256 hash before extracting or running the artifact.
3. Run `maazdb-windows-installer-x64.exe`, or extract `maazdb-windows-amd64.zip` and add the folder containing `maazdb-server.exe` and `maazdb-cli.exe` to `PATH`.

## Building the CLI separately from source

The standalone CLI (`42Wor/maazdb-cli`) is open source in its own repository and can be compiled directly with Rust (while `maazdb-server` is distributed as prebuilt binaries):

```sh
git clone https://github.com/42Wor/maazdb-cli.git
cd maazdb-cli
cargo build --release
```

## Verify artifacts and startup

1. Verify the downloaded archive against its platform checksum file:

   - **Linux:**

     ```sh
     sha256sum -c checksums-linux.txt
     ```

   - **macOS:**

     ```sh
     shasum -a 256 -c checksums-macos.txt
     ```

   - **Windows (PowerShell):**

     ```powershell
     Get-FileHash .\maazdb-windows-installer-x64.exe -Algorithm SHA256
     Get-Content .\checksums-windows.txt
     ```

2. Start `maazdb-server` if not already running via `systemd`, `launchctl`, or Windows Services:

   ```sh
   maazdb-server
   ```

   On first boot, `maazdb-server` writes a default `maazdb.toml` if none exists and generates a 10-year self-signed TLS 1.3 certificate (`certs/server.crt` and `certs/server.key`) with SANs for `localhost` and `127.0.0.1`.

3. Confirm CLI connectivity:

   ```sh
   maazdb-cli -h
   maazdb-cli
   ```

   Default connection parameters target `127.0.0.1:8888`.

> **WARNING** — When no `admin` record exists in `users.json` on first boot, MaazDB seeds `admin` with password `admin`. Change this password immediately after connecting:
> `ALTER USER admin IDENTIFIED BY '<strong_password>';`
