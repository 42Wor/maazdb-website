---
title: Node.js SDK
description: Install and use maazdb-js 2.0.0 with Promise multiplexing over TLS 1.3.
section: SDKs
order: 12
category: procedural
---

`maazdb-js` `2.0.0` is the official Node.js driver for MaazDB `v13.6.0`. It implements Protocol v2.1 over Node's `tls` module with `socket.setNoDelay(true)`, `Promise`-based multiplexing over a single socket, and automatic `FLAG_EARLY_DATA` (`0x02`) tagging on read-only queries (`driver_id`: `maazdb-nodejs-driver-v1`).

## Prerequisites

- Node.js `14.0` or newer (LTS `22` recommended).
- A running `maazdb-server` `v13.6.0` instance (default `127.0.0.1:8888`).

## Procedure: Install and connect

1. Install the package from npm:

   ```sh
   npm install maazdb-js
   ```

2. Connect, run sequential and concurrent queries via `Promise.all`, and call `db.close()` in `finally`:

   ```javascript
   const MaazDB = require('maazdb-js');

   async function main() {
     const db = new MaazDB();

     try {
       await db.connect('127.0.0.1', 8888, 'admin', 'admin');

       await db.query('CREATE DATABASE node_app;');
       await db.query('USE node_app;');
       await db.query('CREATE TABLE users (id SERIAL PRIMARY KEY, username TEXT);');

       await Promise.all([
         db.query("INSERT INTO users (username) VALUES ('alice');"),
         db.query("INSERT INTO users (username) VALUES ('bob');"),
       ]);

       // Automatically tagged with FLAG_EARLY_DATA (0x02)
       const result = await db.query('SELECT * FROM users ORDER BY id;');
       console.log(result);
     } finally {
       db.close();
     }
   }

   main().catch((err) => {
     console.error(err);
     process.exitCode = 1;
   });
   ```

3. Run the script:

   ```sh
   node app.js
   ```

## Verify

`node app.js` prints the JSON result payload containing both inserted rows and exits cleanly.

> **CAUTION** — `maazdb-js` `2.0.0` connects with `rejectUnauthorized: false` to accept self-signed certificates generated on first server boot. Add explicit CA validation when deploying over untrusted networks.