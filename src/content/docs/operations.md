---
title: Backup and restore
description: BACKUP, SHOW BACKUPS, and RESTORE procedures for MaazDB v13.6.0.
section: Using MaazDB
order: 5
category: procedural
---

MaazDB provides three built-in SQL statements for snapshot-level backup and recovery: `BACKUP`, `SHOW BACKUPS`, and `RESTORE`.

## Prerequisites

- A running `maazdb-server` instance reachable via `maazdb-cli` or an official SDK.
- An active database selected in your session (`USE <database>;`) for `BACKUP` and `RESTORE`.
- Sufficient disk space inside `storage.data_dir` (default `data/`) to store a full copy of the database directory.

> **WARNING** — `RESTORE '<backup_folder>'` deletes the entire active database directory (`{data_dir}/{current_db}`) via recursive removal before copying the backup directory into place. All writes committed after the snapshot was taken are permanently lost, and running `RESTORE` while connected to the wrong `USE <db>;` session overwrites that database.

> **CAUTION** — `BACKUP '<folder_name>'` removes any existing directory at `{data_dir}/{folder_name}` before copying files. Choose unique folder names (or omit the name to let MaazDB generate a timestamped folder) so prior backups are not overwritten.

## Procedure: Create a backup (`BACKUP`)

1. Select the database you want to snapshot:

   ```sql
   USE app;
   ```

2. Run `BACKUP` with an explicit folder name or omit the argument for an automatic timestamped name (`<db>_backup_YYYYMMDD_HHMMSS`):

   ```sql
   BACKUP 'app_snapshot_20261212';
   ```

   Or use the automatic naming form:

   ```sql
   BACKUP;
   ```

   Internally, MaazDB forces a MemTable-to-columnar checkpoint (`force_checkpoint`), copies `{data_dir}/{db}` to `{data_dir}/{backup_folder}`, and writes `db_info.json` with `db_type = "Backup"`.

3. Confirm the server returns `Backup Successful.` along with the target folder name.

## Procedure: List available backups (`SHOW BACKUPS`)

1. Run `SHOW BACKUPS;` from any authenticated session:

   ```sql
   SHOW BACKUPS;
   ```

2. Inspect the returned table (`Created At`, `Database`, `Filename`, `Size`, `Description`), sorted newest first.

   > **NOTE** — `SHOW BACKUPS` discovers snapshots by scanning subdirectories directly under `storage.data_dir` for `db_info.json` files marked `db_type = "Backup"`. Backups moved outside `storage.data_dir` will not appear in `SHOW BACKUPS`.

## Procedure: Restore a snapshot (`RESTORE`)

1. Verify the exact backup folder name using `SHOW BACKUPS;`.
2. Ensure no concurrent clients are actively writing to the target database, and select the destination database carefully:

   ```sql
   USE app;
   ```

3. Run `RESTORE` with the exact backup folder name from `SHOW BACKUPS;`:

   ```sql
   RESTORE 'app_snapshot_20261212';
   ```

   During `RESTORE`, the server flushes and closes the active WAL, flushes and clears the `BufferPoolManager`, replaces `{data_dir}/{db}` with `{data_dir}/{backup_folder}`, resets in-memory MemTable and primary index caches, reloads `catalog.bin`, replays any WAL entries from the snapshot, and checkpoints the restored state.

## Verify

1. Confirm the server returns `Restore complete. Database '<db>' reverted to snapshot '<backup>'.`.
2. Verify schema and data integrity against the restored database:

   ```sql
   SHOW TABLES;
   SELECT COUNT(*) FROM <critical_table>;
   ```