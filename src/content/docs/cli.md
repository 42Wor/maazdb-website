---
title: CLI reference
description: maazdb-cli flags, output formatters, interactive REPL commands, and batch SQL execution.
section: Using MaazDB
order: 3
category: mixed
---

`maazdb-cli` is the standalone terminal client for MaazDB `v13.6.0`. It embeds an async multiplexed Protocol v2.1 engine (`sdk-cli`) over TLS 1.3 and provides an interactive SQL shell, batch script execution, a configuration wizard, and a TUI server monitor.

## Command-line flags

`maazdb-cli` accepts single-dash, double-dash, or bare subcommand forms for options:

| Flag | Accepted forms | Value | Description |
| :--- | :--- | :--- | :--- |
| `-h` | `-h`, `--h`, `-help`, `--help`, `help` | — | Print help summary and exit. |
| `-c` | `-c`, `--c`, `-config`, `--config`, `config` | — | Launch the interactive configuration wizard (`config.json`) with masked password entry. |
| `-m` | `-m`, `--m`, `-monitor`, `--monitor`, `monitor` | — | Open the TUI performance monitor (CPU, RAM, `maazdb-server` telemetry, network I/O, disk usage). |
| `-s` | `-s`, `--s`, `-source`, `--source`, `source` | `<file.sql>` | Execute a local SQL script sequentially and exit. |
| `-f` | `-f`, `--f`, `-format`, `--format`, `format` | `table \| json \| csv \| tsv` | Set output formatter (`table` by default). Unrecognized values fall back to `table`. |
| `[FILE]` | Positional path | `<file.sql>` | Execute the specified existing `.sql` file directly without entering the REPL. |

> **NOTE** — When running from source via Cargo, place `--` before CLI options so Cargo forwards them: `cargo run -- -f json script.sql`.

## Procedure: Configure and verify connectivity

### Prerequisites

- `maazdb-server` is installed and reachable over TCP (default `127.0.0.1:8888`).
- `maazdb-cli` is on your `PATH`.

### Steps

1. Run the configuration wizard:

   ```sh
   maazdb-cli -c
   ```

2. Accept defaults with `Enter` or type new values for `Host`, `Port` (`1`–`65535`), `Username`, and `Password` (masked with `*`).
3. Start the interactive REPL:

   ```sh
   maazdb-cli
   ```

### Verify

The CLI prints `Connected via TLS 1.3` and displays the `maazdb>` prompt. If the connection fails, an offline recovery prompt lets you launch the configuration wizard (`1`), open the performance monitor (`2`), or exit (`3`).

## Procedure: Execute batch SQL scripts

Run a `.sql` script file non-interactively with `-s` or a positional path, optionally combined with `-f`:

```sh
maazdb-cli -f json seed.sql
maazdb-cli -s seed.sql
maazdb-cli -f csv -s report.sql
```

Statements are split on `;`, lines starting with `--` are stripped, and each statement runs sequentially using the credentials saved in `config.json`.

## Interactive REPL reference

Running `maazdb-cli` with no file argument opens the REPL. Queries accumulate across lines (`    -> `) until terminated with `;`. History persists in `.repl_history` alongside `config.json`.

### Local shell intercepts

| Command | Action |
| :--- | :--- |
| `help` | Display built-in REPL commands. |
| `clear` | Clear the terminal screen buffer. |
| `exit` / `quit` | Close the TLS connection and exit `maazdb-cli`. |

### Slash shorthands and script loading

| Command | Equivalent / behavior |
| :--- | :--- |
| `\l` | Runs `SHOW TABLES;` on the active database. |
| `\d <table>` | Runs `DESCRIBE <table>;`. |
| `\c <database>` | Runs `USE <database>;`. |
| `\format <type>` | Switches output format in-session (`table`, `json`, `csv`, or `tsv`). |
| `S '<file.sql>';` | Executes statements from a local `.sql` file sequentially. |
| `SOURCE '<file.sql>';` | Verbose alias for `S '<file.sql>';`. |

## Transport and resilience behavior

- **0-RTT read tagging:** The embedded CLI client automatically sets `FLAG_EARLY_DATA` (`0x02`) on statements starting with `SELECT`, `SHOW`, `DESCRIBE`, or `DESC`.
- **Single-retry reconnect:** If an idle or dropped socket returns `ConnectionClosed` during query dispatch, `maazdb-cli` reconnects once using `config.json` and retries the statement.
- **Query timeout:** Each dispatched statement enforces a 30-second response timeout.