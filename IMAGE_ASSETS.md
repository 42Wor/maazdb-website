# MaazDB Website — Image Asset Replacement Guide

The five files listed below currently exist in `public/images/` as generated placeholders produced by `scripts/make_placeholders.py`. Replace each file **1-for-1 at the exact same filename, path, and pixel dimensions**.

> **NOTE** — Do **not** replace the rescued brand assets (`maazdb-logo*.png`, `maazdb-ican.png`, `maazdb-icon-*.png`, `maazdb.ico`, `hf-logo.svg`, or `public/favicon.ico`). Only the five diagram/artwork files below are placeholders.

## Global visual constraints

- **Aesthetic:** Industrial technical editorial — flat, crisp, high-contrast schematic drafting.
- **Palette:**
  - Background (`--bg`): `#101110`
  - Surface (`--surface`): `#191C19`
  - Raised surface (`--surface-raised`): `#222622`
  - Border (`--border` / `--border-strong`): `#343A34` / `#4A524A`
  - Primary accent (`--dragon-red`): `#C64232`
  - Secondary accent (`--amber`): `#C49A56`
  - Primary text (`--text-primary`): `#E8E9E3`
  - Secondary / muted text (`--text-secondary` / `--text-muted`): `#A4A99F` / `#777F76`
- **Typography:** Clean geometric sans (`Geist`) for headings; `IBM Plex Mono` for byte offsets, opcodes, field names, and sizes.
- **Strictly avoid:** Purple or blue gradients, soft drop shadows, neon glow, 3D glossy isometric renders, emojis, fake benchmark numbers, or any `REST` / `HTTP` labels.

---

## 1. `public/images/maazdb-dragon.png`

- **Pixel dimensions:** `1024 x 1024`
- **Background:** `transparent` (RGBA PNG)
- **Composition brief:** Centered geometric emblem / industrial dragon mark with clean silhouette symmetry and generous breathing room (`~12%` padding inside all edges) so downscaled `32px`, `180px`, and `192px` favicon exports stay razor sharp.
- **Must-show elements:** Sharp angular dragon mark rendered in `#C64232` (`--dragon-red`) with `#E8E9E3` or `#101110` negative-space line cuts; crisp vector-like edges suitable for small favicon sizes.
- **Style constraints:** Flat 2-tone or 3-tone solid fills only; no gradients, no outer glow, no fine hairline strokes below `6px` at `1024px`.

---

## 2. `public/images/maazdb-og.png`

- **Pixel dimensions:** `1200 x 630`
- **Background:** `#101110` (opaque RGB PNG with `1px`–`2px` `#343A34` outer frame margin)
- **Composition brief:** Two-column social card (`60%` left editorial typography, `40%` right schematic motif or `maazdb-dragon.png` emblem framed in a `#191C19` technical panel).
- **Must-show elements:**
  - Eyebrow label in `IBM Plex Mono` (`#C49A56`): `v13.6.0 · PROTOCOL 2.1`
  - Wordmark / title in `#E8E9E3`: `MaazDB`
  - Concise subtitle in `#A4A99F`: `Rust relational database · Columnar storage · MVCC · TLS 1.3 · ChaCha20`
  - Subtle `1px` `#343A34` grid rules and `#C64232` accent rule.
- **Style constraints:** Zero gradients, zero glow, legible at small social-preview thumbnail sizes (`~300px` wide).

---

## 3. `public/images/storage-engine.png`

- **Pixel dimensions:** `1800 x 1100`
- **Background:** `#101110`
- **Composition brief:** Left-to-right horizontal architecture diagram inside a crisp `#191C19` grid showing the MaazDB write path, background checkpoint pipeline, and lock-free MVCC read path (matches the homepage hero diagram).
- **Must-show elements:**
  - `WAL` (`wal.log`, 1 MB auto-flush / 500 ms fsync) receiving writes first.
  - `MemTable` (`BTreeMap<u64, Arc<Row>>`) feeding background checkpoint (`> 5s` or `> 5 MB`).
  - `Columnar Disk` (`*.bin` 4096-byte pages via `BufferPoolManager`).
  - `PrimaryKeyIndex` (`root.idx` -> `chunk_*.idx`, 20k keys/chunk) and `*.sparse` variable-length index.
  - `MVCC` annotation showing `xmin` / `xmax` (`TxSnapshot` lock-free visibility).
- **Style constraints:** Monospace box titles (`IBM Plex Mono`), orthogonal `1.5px`–`2px` `#4A524A` routing lines with `#C64232` arrows on the write path and `#C49A56` arrows on the read/index path.

---

## 4. `public/images/encryption-flow.png`

- **Pixel dimensions:** `1600 x 1000`
- **Background:** `#101110`
- **Composition brief:** Technical byte-layout and cipher diagram showing how a single `4096`-byte column page is encrypted in place before hitting `.bin` storage, paired with an explicit non-AEAD / no-KMS boundary callout box.
- **Must-show elements:**
  - `4096`-byte page bar split cleanly at byte `12`:
    - Bytes `0..12`: `12-byte random nonce` (`NONCE_SIZE = 12`, highlighted in `#C49A56`).
    - Bytes `12..4096`: `ChaCha20 ciphertext (4,084 B)` (highlighted in `#C64232` / `#222622`).
  - Arrow showing in-place XOR keystream (`ChaCha20`) from `BufferPoolManager` dirty page flush to `<col>.bin`.
  - Monospace boundary tag: `Stream cipher at rest · No Poly1305 AEAD tag · No KMS`.
- **Style constraints:** Exact byte-offset ticks (`0`, `12`, `4096`) in `IBM Plex Mono`; no padlock clip-art, no glowing shields, no envelope-key diagrams.

---

## 5. `public/images/protocol-v2-frame.png`

- **Pixel dimensions:** `1800 x 900`
- **Background:** `transparent` (RGBA PNG so it renders cleanly on `#101110` and `#191C19` sections)
- **Composition brief:** Wide horizontal wire-frame bit/byte ruler diagram above a compact 3-step handshake strip (`S -> C`, `C -> S`, `S -> C`).
- **Must-show elements:**
  - 8-byte big-endian header segmented proportionally with byte offsets:
    - `@0` (`1 B`): `ptype (u8)` — listing `0x10`, `0x11`, `0x12`, `0x13`, `0x20`, `0x02`, `0x03`
    - `@1` (`1 B`): `flags (u8)` — showing `0x02 FLAG_EARLY_DATA` (active, `#C64232`) and `0x01` / `0x04` (reserved, `#777F76`)
    - `@2..4` (`2 B`): `req_id (u16 BE)`
    - `@4..8` (`4 B`): `payload_len (u32 BE, max 10 MB)`
  - Following variable block: `payload (0..10 MB)` over `TLS 1.3 (rustls) · TCP_NODELAY`.
  - Compact 3-step handshake row: `0x10 CHALLENGE_REQ (32B nonce)` → `0x11 CHALLENGE_RESP (HMAC-SHA256)` → `0x12 AUTH_OK / 0x13 AUTH_ERR`.
- **Style constraints:** Strict monospace labels (`IBM Plex Mono`), crisp `#343A34` / `#4A524A` borders, `#191C19` cell fills, `#C64232` and `#C49A56` accents only.