---
title: Installation
description: Install MaazDB v13.6.0 on Linux, macOS, or Windows and verify release checksums.
section: Getting started
order: 1
category: procedural
---

MaazDB `v13.6.0` ships two core binaries per release archive: `maazdb-server` (the database engine) and `maazdb-cli` (the standalone interactive and batch client).

## Prerequisites

- **Supported platforms:** Linux (`amd64`), macOS (`arm64`), and Windows (`x64`).
- **Tools:** `curl` and `tar` with `shasum` or `sha256sum` on Unix; PowerShell on Windows.
- **Network:** Outbound HTTPS access to `maazdb.vercel.app` and the release download mirrors listed on the [Install page](/install/).
- **Port:** TCP port `8888` available on the host running `maazdb-server`.

> **NOTE** — The one-line install scripts stop active `maazdb-server` and `maazdb-cli` processes, copy binaries into place, and configure a service unit where supported. They do not verify release checksums automatically; use the manual verification procedure below when validating downloaded archives.

## Linux (`amd64`)

### Option A: One-line installer

1. Run the Unix install script:

   ```sh
   curl -sSfL https://maazdb.vercel.app/install.sh | sh
   ```

   - Running as `root` installs binaries to `/usr/local/bin` and writes `/etc/systemd/system/maazdb.service` if `systemctl` is present.
   - Running as a regular user installs binaries to `$HOME/.maazdb/bin`, writes `~/.config/systemd/user/maazdb.service` if `systemctl` is present, and appends `$HOME/.maazdb/bin` to `~/.zshrc`, `~/.bashrc`, or `~/.profile`.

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

   This downloads `maazdb-windows-amd64.zip`, extracts `.exe` binaries to `%USERPROFILE%\.maazdb\bin`, adds that directory to User `PATH`, and registers/starts the `MaazDB` Windows Service when run as Administrator.

2. Open a new terminal so the updated `PATH` takes effect.

### Option B: Installer executable or ZIP archive

1. Download `maazdb-windows-installer-x64.exe` or `maazdb-windows-amd64.zip`, plus `checksums-windows.txt`, from the [Install page](/install/).
2. Verify the SHA-256 hash before extracting or running the artifact.
3. Run `maazdb-windows-installer-x64.exe`, or extract `maazdb-windows-amd64.zip` and add the folder containing `maazdb-server.exe` and `maazdb-cli.exe` to `PATH`.

## Building the CLI from source

The standalone CLI (`42Wor/maazdb-cli`) is open source and can be compiled directly with Rust (while `maazdb-server` is distributed as prebuilt binaries):

```sh
git clone https://github.com/42Wor/maazdb-cli.git
cd maazdb-cli
cargo build --release
```

## Verify artifacts and startup

1. Verify the downloaded archive against its platform checksum file:

   - **Linux / macOS:**

     ```sh
     shasum -a 256 maazdb-linux-amd64.tar.gz
     cat checksums-linux.txt
     ```

     (Replace filenames with `maazdb-macos-arm64.tar.gz` and `checksums-macos.txt` on macOS.)

   - **Windows (PowerShell):**

     ```powershell
     Get-FileHash .\maazdb-windows-amd64.zip -Algorithm SHA256
     Get-Content .\checksums-windows.txt
     ```

   Confirm the computed SHA-256 hex digest matches the checksum file entry exactly.

2. Start `maazdb-server` if not already running via `systemd` or Windows Services:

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