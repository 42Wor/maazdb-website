---
title: Wire protocol v2.1
description: Reference for the Protocol v2.1 8-byte big-endian frame, packet types, flags, and challenge-response handshake.
section: Architecture
order: 8
category: reference
---

All MaazDB clients (`maazdb-cli` and the four official `2.0.0` SDKs) communicate with `maazdb-server` over **Protocol v2.1** on top of TLS 1.3 (`rustls` / `tokio-rustls`) with `TCP_NODELAY` enabled. There are no REST wrappers and no HTTP gateway — every client speaks the binary protocol directly.

## Connection behavior and limits

- **Multiplexing:** Multiple queries can be in flight concurrently over a single TLS 1.3 socket, matched out-of-order by `req_id`.
- **Concurrency cap:** The server limits each connection to `16` concurrent executing queries via a per-connection semaphore.
- **Payload limit:** Maximum payload size is strictly `10 MB` (`10 * 1024 * 1024` bytes); oversized frames fail with an invalid-data error.
- **Timeouts:** TLS handshake times out after `5 seconds`; idle sockets close after `60 seconds` without incoming frames.

## Frame layout (8-byte header)

Every message on the wire consists of an 8-byte big-endian header followed by `payload_len` raw payload bytes:

```text
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|     ptype     |     flags     |            req_id             |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                          payload_len                          |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
|                     payload (0..10 MB) ...                    |
+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+-+
```

| Offset | Size | Name | Type | Endianness | Description |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `0` | `1 B` | `ptype` | `u8` | — | Packet opcode (see **Packet types** below). |
| `1` | `1 B` | `flags` | `u8` | — | Bitfield (see **Flags** below). |
| `2` | `2 B` | `req_id` | `u16` | `BE` | Request correlation ID (`0` during authentication handshake). |
| `4` | `4 B` | `payload_len` | `u32` | `BE` | Byte length of the following payload (`<= 10,485,760`). |

## Packet types (`ptype`)

| Code | Name | Direction | Payload format |
| :--- | :--- | :--- | :--- |
| `0x10` | `CHALLENGE_REQ` | `S -> C` | 32-byte random ephemeral nonce. |
| `0x11` | `CHALLENGE_RESP` | `C -> S` | NUL-delimited UTF-8: `username\0password\0driver_id\0hmac_sha256_hex`. |
| `0x12` | `AUTH_OK` | `S -> C` | Handshake accepted (`"OK"`). |
| `0x13` | `AUTH_ERR` | `S -> C` | Error string (auth rejection, unauthorized driver ID, bad signature, or blocked 0-RTT mutation). |
| `0x20` | `QUERY` | `C -> S` | UTF-8 SQL statement text. |
| `0x02` | `MSG` | `S -> C` | UTF-8 status or error message string (`ExecResult::Message`). |
| `0x03` | `DATA` | `S -> C` | UTF-8 query result: JSON `{"type":"table","headers":[...],"data":[[...]]}` for tabular output, or comma-separated lines for raw rows. |

## Flags (`flags`)

| Bitmask | Name | Status in `v13.6.0` | Behavior |
| :--- | :--- | :--- | :--- |
| `0x01` | `FLAG_COMPRESSED` | Reserved | Defined in header constants only. No Zstd or LZ4 wire compression is active in `v13.6.0`. |
| `0x02` | `FLAG_EARLY_DATA` | Active | 0-RTT read-only opt-in. Server enforces `is_mutating()` and rejects `INSERT`, `UPDATE`, `DELETE`, `DROP`, `CREATE`, and `ALTER` with `0x13 AUTH_ERR`. |
| `0x04` | `FLAG_LAST_CHUNK` | Reserved | Defined in header constants only; unused in `v13.6.0`. |

## Handshake sequence

1. Client opens TCP socket (`TCP_NODELAY = true`) and completes TLS 1.3 negotiation.
2. Server sends `0x10 CHALLENGE_REQ` (`flags = 0`, `req_id = 0`) with a 32-byte random nonce.
3. Client computes lowercase hex `HMAC-SHA256(key = password, message = nonce)` and sends `0x11 CHALLENGE_RESP` (`flags = 0`, `req_id = 0`) containing `username\0password\0driver_id\0hmac_sha256_hex`.
4. Server checks:
   - `driver_id` is in `ALLOWED_DRIVERS` (`maazdb-rust-driver-v1`, `maazdb-cli-client-v1`, `maazdb-python-sdk-v1`, `maazdb-nodejs-driver-v1`, `maazdb-go-client-v1`).
   - `client_hmac` equals the server-computed `HMAC-SHA256`.
   - `password` passes `Argon2id` verification against `SystemCatalog` (`users.json`).
5. Server replies with `0x12 AUTH_OK` (`"OK"`) or `0x13 AUTH_ERR` (`"Err: ..."`).

> **NOTE** — Any `0x11` frame with fewer or more than 4 NUL-separated fields, an unrecognized `driver_id`, an invalid HMAC, or a failed Argon2id check receives `0x13 AUTH_ERR` and terminates the session.