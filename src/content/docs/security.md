---
title: Security model
description: Transport security, challenge-response authentication, 0-RTT protections, ChaCha20 page encryption, and explicit cryptographic boundaries.
section: Architecture
order: 7
category: descriptive
---

MaazDB `v13.6.0` secures wire connections with TLS 1.3 and challenge-response authentication, and encrypts columnar data pages on disk with ChaCha20. This page documents both the implemented controls and their deliberate or current boundaries.

## Transport security (TLS 1.3)

- **Server listener:** `maazdb-server` accepts TCP connections with `TCP_NODELAY` enabled and wraps every socket in TLS 1.3 via `tokio-rustls` / `rustls` (5-second handshake timeout, 60-second idle connection timeout).
- **Auto-generated certificates:** On startup, if either `server.cert_file` or `server.key_file` does not exist, MaazDB generates a self-signed 10-year PEM certificate (`rcgen`) with Subject Alternative Names (SANs) for `localhost` and `127.0.0.1`.

> **CAUTION** — All four official `2.0.0` SDKs and `maazdb-cli` currently configure TLS with server certificate verification disabled (`NoCertificateVerification` / `CERT_NONE` / `InsecureSkipVerify: true` / `rejectUnauthorized: false`) so they connect out-of-the-box against auto-generated self-signed certificates. This protects against passive network sniffing, but does not prevent active man-in-the-middle attacks on untrusted networks unless certificate validation or pinning is added at the client layer.

## Authentication and handshake

1. The server sends `0x10 CHALLENGE_REQ` containing a 32-byte random challenge nonce.
2. The client replies with `0x11 CHALLENGE_RESP` carrying `username\0password\0driver_id\0hmac_sha256_hex` inside the TLS 1.3 tunnel.
3. The server checks `driver_id` against its `ALLOWED_DRIVERS` list (`maazdb-rust-driver-v1`, `maazdb-cli-client-v1`, `maazdb-python-sdk-v1`, `maazdb-nodejs-driver-v1`, `maazdb-go-client-v1`).
4. The server verifies the HMAC-SHA256 digest computed with the password over the 32-byte nonce, then verifies the password against the salted `Argon2id` hash (`Argon2::default()`) stored in `{data_dir}/users.json`.

> **WARNING** — When `users.json` has no `admin` user on initial startup, MaazDB creates `admin` with password `admin`. Change the default password immediately with `ALTER USER admin IDENTIFIED BY '<strong_password>';`, and note that the root `admin` user cannot be dropped.

## 0-RTT replay protection

- Clients may attach `FLAG_EARLY_DATA` (`0x02`) to read-only query frames (`SELECT`, `SHOW`, `DESCRIBE`, `DESC`).
- The server enforces `is_mutating()` on every `FLAG_EARLY_DATA` frame and immediately rejects `INSERT`, `UPDATE`, `DELETE`, `DROP`, `CREATE`, and `ALTER` with `PACKET_AUTH_ERR` (`0x13`).
- `RESTORE` is not matched by `is_mutating()`, so never attach `FLAG_EARLY_DATA` to `RESTORE` frames.

## Encryption at rest (`ChaCha20`)

- **Page layout:** Every `4096`-byte column page written by `ColumnStore::write_page` prefixes a fresh 12-byte random nonce (`NONCE_SIZE = 12`) at bytes `0..12` and encrypts bytes `12..4096` in place using `ChaCha20`.

> **WARNING** — Understand these explicit at-rest encryption boundaries before deploying MaazDB in regulated or multi-tenant environments:
> 1. **Not AEAD:** Page encryption uses raw `ChaCha20` (a stream cipher without a Poly1305 or other MAC tag). It provides confidentiality for `.bin` column pages, not integrity or tamper detection.
> 2. **Static master key / no KMS:** `ColumnStore` encrypts with a static, compiled-in 32-byte master key. There is no KMS integration, per-tenant key wrapping, key rotation, or `maazdb.toml` key setting in `v13.6.0`.
> 3. **Auxiliary files are unencrypted:** `wal.log`, `system.cat`, `catalog.bin`, `users.json` (which stores Argon2id hashes), `primary_meta.idx`, `index/*.idx`, `*.sparse`, and `db_info.json` are written without `ChaCha20`. Use OS-level full-disk encryption (such as LUKS, FileVault, or BitLocker) and strict filesystem permissions for full at-rest protection.