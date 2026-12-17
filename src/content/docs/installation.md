---
title: Installation
description: Install MaazDB v13.6.0 on Linux, macOS, or Windows and verify release checksums.
section: Getting started
order: 1
---

MaazDB `v13.6.0` ships two core binaries per release archive: `maazdb-server` (the proprietary database engine) and `maazdb-cli` (the interactive and batch client).

## Prerequisites

- **Supported platforms:** Linux (`amd64`), macOS (`arm64`), and Windows (`x64`).
- **Tools:** `curl` (or `wget`) and `tar` with `sha256sum`, `shasum`, or `openssl` on Unix; PowerShell 5.1+ on Windows.
- **Network:** Outbound HTTPS access to `maazdb.vercel.app` (which redirects to signed release downloads).
- **Port:** TCP port `8888` available on the host running `maazdb-server`.

Both one-line installers (`install.sh` and `install.ps1`) automatically stop running MaazDB processes, download the platform checksum file, verify the SHA-256 hash before extracting, update `PATH`, and configure a background service where supported.

## Linux (`amd64`)

### Option A: One-line installer

1. Run the Unix install script:

   ```sh
   curl -sSfL https://maazdb.vercel.app/install.sh | sh
   ```

   - Running as `root` installs binaries to `/usr/local/bin`, uses `/var/lib/maazdb` as the data directory, and configures `/etc/systemd/system/maazdb.service` when `systemd` is active.
   - Running as a regular user installs binaries to `$HOME/.maazdb/bin`, uses `$HOME/.maazdb` as the data directory, configures `~/.config/systemd/user/maazdb.service` when `systemd` is active, and adds `$HOME/.maazdb/bin` to `~/.zshrc`, `~/.bashrc`, `~/.config/fish/config.fish`, or `~/.profile`.

2. If installed as a non-root user, reload your shell profile:

   ```sh
   source ~/.bashrc
   ```

### Option B: Manual archive

1. Download `maazdb-linux-amd64.tar.gz` and `checksums-linux.txt` from the [Install page](/install/).
2. Verify the SHA-256 digest (see **Verify artifacts and startup** below).
3. Extract and install the binaries:

   ```sh
   tar -xzf maazdb-linux-amd64.tar.gz
   sudo install -m 0755 maazdb-linux-amd64/maazdb-server /usr/local/bin/maazdb-server
   sudo install -m 0755 maazdb-linux-amd64/maazdb-cli /usr/local/bin/maazdb-cli
   ```

## macOS (`arm64`)

### Option A: One-line installer

1. Run the Unix install script:

   ```sh
   curl -sSfL https://maazdb.vercel.app/install.sh | sh
   ```

   Non-root installs place binaries in `$HOME/.maazdb/bin`, configure `~/Library/LaunchAgents/com.maazdb.server.plist` (`WorkingDirectory` set to `$HOME/.maazdb`), and update `~/.zshrc`.

2. Reload your shell profile (`~/.zshrc` by default on macOS) if installed without `sudo`:

   ```sh
   source ~/.zshrc
   ```

### Option B: Manual archive

1. Download `maazdb-macos-arm64.tar.gz` and `checksums-macos.txt` from the [Install page](/install/).
2. Verify the SHA-256 digest (see **Verify artifacts and startup** below).
3. Extract and place `maazdb-server` and `maazdb-cli` on your `PATH`:

   ```sh
   tar -xzf maazdb-macos-arm64.tar.gz
   install -m 0755 maazdb-macos-arm64/maazdb-server /usr/local/bin/maazdb-server
   install -m 0755 maazdb-macos-arm64/maazdb-cli /usr/local/bin/maazdb-cli
   ```

## Windows (`x64`)

### Option A: PowerShell installer

1. Open PowerShell and run:

   ```powershell
   irm https://maazdb.vercel.app/install.ps1 | iex
   ```

   This downloads `maazdb-windows-amd64.zip` and `checksums-windows.txt`, verifies the SHA-256 hash, installs `.exe` binaries to `%USERPROFILE%\.maazdb\bin`, updates User `PATH`, and registers/starts the `MaazDB` Windows Service when run as Administrator.

   To run the `.exe` setup wizard silently instead, pass `-UseInstaller`:

   ```powershell
   & ([scriptblock]::Create((irm https://maazdb.vercel.app/install.ps1))) -UseInstaller
   ```

2. Open a new terminal if `maazdb-cli` is not yet refreshed in another window.

### Option B: Installer executable or ZIP archive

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

   Confirm the computed SHA-256 hex digest matches the checksum file entry.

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
