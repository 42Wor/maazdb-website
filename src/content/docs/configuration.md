---
title: Configuration
description: Reference for maazdb.toml server settings, precedence order, environment overrides, and client config.json.
section: Getting started
order: 2
category: reference
---

MaazDB keeps server settings (`maazdb.toml`) separate from CLI connection settings (`config.json`). Both files are auto-generated with defaults in OS-specific configuration directories if absent.

## Server configuration (`maazdb.toml`)

### Precedence order

At startup, `maazdb-server` resolves settings in the following order (each step overrides earlier values):

1. Compiled-in defaults.
2. OS-specific server configuration file (created with defaults on first boot if missing):
   - **Linux:** `~/.config/maazdb/server/maazdb.toml`
   - **macOS:** `~/Library/Application Support/maazdb/server/maazdb.toml`
   - **Windows:** `%APPDATA%\maazdb\server\maazdb.toml`
3. Optional `./maazdb.toml` in the server working directory.
4. Environment variables prefixed with `MAAZDB` using `__` between section and key (for example `MAAZDB__SERVER__PORT=9000` or `MAAZDB__STORAGE__DATA_DIR=/var/lib/maazdb`).

> **NOTE** — The `-c` flag belongs to `maazdb-cli` (it launches the client configuration wizard). `maazdb-server` loads `maazdb.toml` automatically via the paths and `MAAZDB__*` environment variables listed above.

### Default file

```toml
# MaazDB Configuration File

[server]
host = "0.0.0.0"
port = 8888
cert_file = "certs/server.crt"
key_file = "certs/server.key"

[storage]
data_dir = "data"

[logging]
enabled = false
log_dir = "logs"
max_log_size_mb = 50
level = "info"
```

### Key reference

#### `[server]`

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `host` | `string` | `"0.0.0.0"` | Bind address for the TLS 1.3 TCP listener. |
| `port` | `u16` | `8888` | TCP listen port for Protocol v2.1 connections. |
| `cert_file` | `string` | `"certs/server.crt"` | PEM certificate chain path. Auto-generated with a 10-year self-signed cert if both `cert_file` and `key_file` are missing. |
| `key_file` | `string` | `"certs/server.key"` | PEM private key path (`RSA`, `PKCS8`, or `EC` private keys supported). |

#### `[storage]`

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `data_dir` | `string` | `"data"` | Root directory for `system.cat`, `users.json`, database directories, WAL files, columnar `.bin` segments, indexes, and backup folders. |

#### `[logging]`

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `false` | Enables or disables file logging. |
| `log_dir` | `string` | `"logs"` | Directory where server log files are written when `enabled = true`. |
| `max_log_size_mb` | `u64` | `50` | Maximum log file size in megabytes before logging stops. |
| `level` | `string` | `"info"` | Tracing verbosity filter: `"trace"`, `"debug"`, `"info"`, `"warn"`, or `"error"`. |

> **NOTE** — On-disk ChaCha20 page encryption uses a compiled-in 32-byte key in `v13.6.0`; there is no encryption key or KMS option in `maazdb.toml`. See [Security model](/docs/security/).

## Client configuration (`config.json`)

The standalone client (`maazdb-cli`) stores its connection profile in `config.json`.

### File locations

- **Linux:** `~/.config/maazdb/client/config.json`
- **macOS:** `~/Library/Application Support/maazdb/client/config.json`
- **Windows:** `%APPDATA%\maazdb\client\config.json`

### Key reference

```json
{
  "host": "127.0.0.1",
  "port": 8888,
  "username": "admin",
  "password": "admin"
}
```

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `host` | `string` | `"127.0.0.1"` | Server hostname or IP address used by `maazdb-cli`. |
| `port` | `u16` | `8888` | Server Protocol v2.1 port. |
| `username` | `string` | `"admin"` | Database user sent during the Protocol v2.1 handshake. |
| `password` | `string` | `"admin"` | Password used for HMAC-SHA256 challenge signing and Argon2id verification. |

> **CAUTION** — `config.json` stores `password` in plaintext JSON on disk so non-interactive scripts and the REPL can reconnect. Restrict file permissions on shared hosts, and update it via `maazdb-cli -c`.