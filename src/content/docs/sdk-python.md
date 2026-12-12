---
title: Python SDK
description: Install and use maazdb-py 2.0.0 over TLS 1.3 with context manager lifecycle support.
section: SDKs
order: 10
category: procedural
---

`maazdb-py` `2.0.0` is the official pure-Python driver for MaazDB `v13.6.0`. It implements Protocol v2.1 over TLS 1.3 (`ssl`) with `TCP_NODELAY` enabled and automatic `FLAG_EARLY_DATA` (`0x02`) tagging on read-only queries (`driver_id`: `maazdb-python-sdk-v1`).

## Prerequisites

- Python `3.7` or newer.
- A running `maazdb-server` `v13.6.0` instance (default `127.0.0.1:8888`).

## Procedure: Install and connect

1. Install the package from PyPI:

   ```sh
   pip install maazdb-py
   ```

2. Connect using a `with` context manager so the TLS socket closes cleanly even on error:

   ```python
   from maazdb import MaazDB, MaazDBError

   try:
       with MaazDB() as db:
           db.connect("127.0.0.1", 8888, "admin", "admin")

           db.query("CREATE DATABASE py_app;")
           db.query("USE py_app;")
           db.query("CREATE TABLE events (id SERIAL PRIMARY KEY, title TEXT);")
           db.query("INSERT INTO events (title) VALUES ('boot');")

           # Automatically tagged with FLAG_EARLY_DATA (0x02)
           result = db.query("SELECT * FROM events;")
           print(result)
   except MaazDBError as err:
       print(f"Database error: {err}")
   ```

   If you manage connections without `with`, call `db.close()` inside a `finally` block.

3. Run your script:

   ```sh
   python app.py
   ```

## Verify

The script exits with status `0` and prints the JSON response string returned by `SELECT * FROM events;`.

> **NOTE** — `maazdb-py` `2.0.0` executes queries synchronously per `MaazDB` instance (10-second socket timeout on connect/read) and catches `ConnectionError`, `AuthError`, and `ProtocolError` via `MaazDBError`.

> **CAUTION** — `maazdb-py` `2.0.0` sets `check_hostname = False` and `verify_mode = ssl.CERT_NONE` to connect out-of-the-box with self-signed server certificates. Configure explicit CA verification if deploying across untrusted networks.