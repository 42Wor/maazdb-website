---
title: Rust SDK
description: Install and use maazdb-rs 2.0.0 with Tokio async multiplexing over TLS 1.3.
section: SDKs
order: 9
category: procedural
---

`maazdb-rs` `2.0.0` is the official asynchronous Rust driver for MaazDB `v13.6.0`. It implements Protocol v2.1 over TLS 1.3 (`tokio-rustls`) with `TCP_NODELAY` enabled and multiplexes concurrent queries over a single connection (`driver_id`: `maazdb-rust-driver-v1`).

## Prerequisites

- Rust toolchain (`edition = "2024"` in `Cargo.toml`).
- `tokio` async runtime (`features = ["full"]`).
- A running `maazdb-server` `v13.6.0` instance (default `127.0.0.1:8888`).

## Procedure: Install and connect

1. Add `maazdb-rs` and `tokio` to your Rust crate:

   ```sh
   cargo add maazdb-rs
   cargo add tokio --features full
   ```

2. Connect, select a database, run multiplexed queries, and inspect results:

   ```rust
   use maazdb_rs::MaazDB;
   use std::error::Error;

   #[tokio::main]
   async fn main() -> Result<(), Box<dyn Error>> {
       // Connects over TLS 1.3 and completes the 32-byte HMAC-SHA256 handshake.
       let db = MaazDB::connect("127.0.0.1", 8888, "admin", "admin").await?;

       db.query("CREATE DATABASE demo_db;").await?;
       db.query("USE demo_db;").await?;
       db.query("CREATE TABLE products (id SERIAL PRIMARY KEY, name TEXT, price INT);").await?;

       // Clone the handle to dispatch concurrent queries over one TLS socket.
       let db_a = db.clone();
       let db_b = db.clone();

       let t1 = tokio::spawn(async move {
           db_a.query("INSERT INTO products (name, price) VALUES ('Keyboard', 120);").await
       });
       let t2 = tokio::spawn(async move {
           db_b.query("INSERT INTO products (name, price) VALUES ('Monitor', 450);").await
       });
       let (r1, r2) = tokio::try_join!(t1, t2)?;
       r1?;
       r2?;

       let rows = db.query("SELECT * FROM products ORDER BY id;").await?;
       println!("{rows}");

       db.close();
       Ok(())
   }
   ```

3. Run your binary:

   ```sh
   cargo run
   ```

## Verify

`cargo run` prints the JSON table payload for `SELECT * FROM products ORDER BY id;` without `MaazDBError` failures. Each `db.query(...)` call enforces a 30-second response timeout.

> **NOTE** — `maazdb-rs` `2.0.0` sends `FLAG_NONE` (`0x00`) on `query()` calls and provides `db.close()` as a compatibility no-op (the underlying connection closes when all `MaazDB` handles are dropped).

> **CAUTION** — `maazdb-rs` `2.0.0` disables server certificate validation (`NoCertificateVerification`) to support auto-generated self-signed server certificates out of the box. Do not rely on default verification across untrusted networks without pinning or CA verification.