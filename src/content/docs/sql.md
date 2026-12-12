---
title: SQL reference
description: Supported data types, DDL, DML, query syntax, and constraints in MaazDB v13.6.0.
section: Using MaazDB
order: 4
category: reference
---

MaazDB `v13.6.0` implements a focused SQL dialect executed directly by `SQLEngine` over Protocol v2.1. Statements are optionally terminated with `;` (required in interactive `maazdb-cli` sessions).

## Data types

| Type | Aliases | Wire / storage representation | Notes |
| :--- | :--- | :--- | :--- |
| `Serial` | — | 4-byte signed big-endian integer (`i32`) | Auto-incrementing primary key; must be declared `PRIMARY KEY`. |
| `Int` | — | 4-byte signed big-endian integer (`i32`) | Standard 32-bit signed integer. |
| `Float` | — | 4-byte IEEE-754 bits (`u32` BE) | 32-bit floating-point number. |
| `Double` | — | 8-byte IEEE-754 bits (`u64` BE) | 64-bit floating-point number. |
| `Bool` | `Boolean` | 1-byte flag (`0` or `1`) | Accepts `TRUE` or `FALSE`. |
| `Text` | `String` | 4-byte BE length + UTF-8 bytes | Variable-length string; uses sparse indexing on disk. |
| `Timestamp` | — | 8-byte signed BE milliseconds since Unix epoch | Parsed from `'YYYY-MM-DD'`, `'YYYY-MM-DD HH:MM:SS'`, or fractional variants. |
| `UUID` | — | 4-byte BE length + 36-char UTF-8 string | Auto-detected from `'xxxxxxxx-xxxx-...'` 36-character string literals. |
| `Null` | — | 0 bytes (literal / runtime null value) | Valid as literal value (`NULL`) and `IS [NOT] NULL` predicate; not a `CREATE TABLE` column type keyword. |

## Data definition and administration (DDL)

### Databases

```sql
CREATE DATABASE app;
USE app;
DROP DATABASE app;
SHOW DATABASES;
```

- `CREATE DATABASE <name>` registers the database in `system.cat` and initializes its directory under `storage.data_dir`.
- `USE <name>` binds the current connection session to `<name>` (required before table, DML, `BACKUP`, or `RESTORE` statements).
- `DROP DATABASE <name>` closes the database WAL, removes its directory from disk, and clears session binding if active.
- `SHOW DATABASES` lists user databases (`system` is filtered out) with `Created At`, `Type`, `Version`, and `Description`.

### Tables and schemas

```sql
CREATE TABLE users (
    id         Serial PRIMARY KEY,
    email      Text,
    org_id     Int,
    created_at Timestamp,
    FOREIGN KEY (org_id) REFERENCES orgs(id)
);

SHOW TABLES;
DESCRIBE users;
DESC users;
DROP TABLE users;
```

- At most one `PRIMARY KEY` column is allowed per table.
- A `Serial` column must be declared `PRIMARY KEY`.
- Foreign keys can be declared inline (`col Int FOREIGN KEY REFERENCES other(id)`) or at the end of the column list (`FOREIGN KEY (col) REFERENCES other(id)`).
- `DESCRIBE <table>` (or `DESC <table>`) returns `Field`, `Type`, and `Key` (`PRI` for primary keys).

### User administration

```sql
CREATE USER alice PASSWORD 'strong_password';
CREATE USER bob WITH PASSWORD 'strong_password';
ALTER USER alice IDENTIFIED BY 'new_password';
DROP USER bob;
```

> **NOTE** — `username` in `CREATE USER`, `ALTER USER`, and `DROP USER` is parsed as an identifier (unquoted), whereas the password may be unquoted or single-quoted. Only `admin` can run `CREATE USER` or `DROP USER`, and the root `admin` account cannot be dropped. Non-admin users can run `ALTER USER` only for their own username.

### Backup and restore statements

- `BACKUP;` or `BACKUP '<folder_name>';`
- `SHOW BACKUPS;`
- `RESTORE '<folder_name>';`

See [Backup and restore](/docs/operations/) for full procedures and safety warnings.

## Data manipulation (DML)

### `INSERT`

Single-row, multi-row, and `INSERT INTO ... SELECT` forms are supported, with an optional column list:

```sql
INSERT INTO users (email, created_at) VALUES ('a@example.com', '2026-12-12 10:00:00');

INSERT INTO users (email) VALUES
    ('b@example.com'),
    ('c@example.com');

INSERT INTO archived_users (email)
SELECT email FROM users WHERE id > 100;
```

### `UPDATE`

```sql
UPDATE users SET email = 'updated@example.com' WHERE id = 1;
```

- Multiple assignments are comma-separated (`SET col1 = val1, col2 = val2`).
- Omitting `WHERE` updates all visible rows in the table.

### `DELETE`

```sql
DELETE FROM users WHERE id = 1;
DELETE users WHERE id = 2;
```

- Both `DELETE FROM <table>` and `DELETE <table>` are accepted.
- Omitting `WHERE` marks all visible rows deleted under MVCC (`xmax` set to the current transaction ID).

## Queries (`SELECT`)

```sql
SELECT id, email
FROM users
WHERE active = TRUE AND (org_id = 4 OR email IS NOT NULL)
ORDER BY id DESC
LIMIT 25
OFFSET 0;
```

### Supported query clauses

| Clause | Supported syntax | Notes |
| :--- | :--- | :--- |
| Projection | `*`, column list, literals, `n + m` | `*` cannot be combined with other columns in the same `SELECT`. |
| Aggregates | `COUNT(*)`, `COUNT(col)`, `SUM(col)`, `AVG(col)`, `MIN(col)`, `MAX(col)` | Evaluated over the MVCC transaction snapshot. |
| `FROM` | `FROM <table>` | Optional for expression queries such as `SELECT 1 + 1;` or `SELECT 'ok';`. |
| `WHERE` | `<col> <op> <value>`, `IS NULL`, `IS NOT NULL`, `AND`, `OR`, `( ... )` | Standard comparison operators (`=`, `!=`, `<`, `>`, `<=`, `>=`) and logical `AND` / `OR`. |
| `ORDER BY` | `ORDER BY <col> [ASC \| DESC]` | Defaults to `ASC` when direction is omitted. |
| `LIMIT` / `OFFSET` | `LIMIT <n>`, `OFFSET <n>` | Non-negative integer pagination limits. |

> **NOTE** — `JOIN`, `GROUP BY`, `HAVING`, `ALTER TABLE`, `CREATE INDEX`, and explicit multi-statement `BEGIN`/`COMMIT` SQL blocks are not part of the `v13.6.0` SQL AST. Each statement executes within its own MVCC transaction (`tx_id`) and snapshot.