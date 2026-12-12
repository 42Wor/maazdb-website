---
title: Go SDK
description: Install and use github.com/42Wor/maazdb-go/v2 (v2.0.0) with goroutine multiplexing over TLS 1.3.
section: SDKs
order: 11
category: procedural
---

The official Go driver is published at module path `github.com/42Wor/maazdb-go/v2` (`v2.0.0`). It implements Protocol v2.1 over TLS 1.3 with `TCP_NODELAY`, goroutine-safe multiplexing, and automatic `FLAG_EARLY_DATA` (`0x02`) tagging on read-only queries (`driver_id`: `maazdb-go-client-v1`).

## Prerequisites

- Go `1.20` or newer.
- A running `maazdb-server` `v13.6.0` instance (default `127.0.0.1:8888`).

## Procedure: Install and connect

1. Add the v2 module to your Go project:

   ```sh
   go get github.com/42Wor/maazdb-go/v2
   ```

2. Import `github.com/42Wor/maazdb-go/v2/maazdb`, connect, run queries, and close with `defer db.Close()`:

   ```go
   package main

   import (
       "fmt"
       "log"

       "github.com/42Wor/maazdb-go/v2/maazdb"
   )

   func main() {
       db, err := maazdb.Connect("127.0.0.1", 8888, "admin", "admin")
       if err != nil {
           log.Fatalf("connect failed: %v", err)
       }
       defer db.Close()

       if _, err := db.Query("CREATE DATABASE go_app;"); err != nil {
           log.Fatal(err)
       }
       if _, err := db.Query("USE go_app;"); err != nil {
           log.Fatal(err)
       }
       if _, err := db.Query("CREATE TABLE users (id SERIAL PRIMARY KEY, name TEXT);"); err != nil {
           log.Fatal(err)
       }
       if _, err := db.Query("INSERT INTO users (name) VALUES ('Gopher');"); err != nil {
           log.Fatal(err)
       }

       // Automatically tagged with FLAG_EARLY_DATA (0x02)
       res, err := db.Query("SELECT * FROM users;")
       if err != nil {
           log.Fatal(err)
       }
       fmt.Println(res)
   }
   ```

3. Run the program:

   ```sh
   go run .
   ```

## Verify

`go run .` prints the JSON result string for `SELECT * FROM users;` and exits `0`. `db.Query` is safe to invoke concurrently across goroutines (`30`-second per-query timeout).

> **CAUTION** — `maazdb-go` `v2.0.0` sets `tls.Config{InsecureSkipVerify: true}` so it connects cleanly to self-signed server certificates. Tighten TLS verification before traversing untrusted public networks.