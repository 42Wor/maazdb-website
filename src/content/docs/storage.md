---
title: Storage engine
description: WAL durability, MemTable buffering, 4 KB columnar segments, BufferPoolManager, PrimaryIndex, and MVCC snapshot isolation.
section: Architecture
order: 6
category: descriptive
---

MaazDB uses an append-first write path (Write-Ahead Log + in-memory `MemTable`) paired with checkpointed columnar `.bin` segments on disk, chunked primary-key indexing, and lock-free MVCC snapshot reads.

## Write path and crash recovery

1. **Write-Ahead Log (`wal.log`):** Before a write commits, `WAL::log_insert` serializes `(table_name, Row)` with `bincode` and writes an 8-byte big-endian length prefix followed by the payload into `{data_dir}/{db}/wal.log`.
   - Writes use a 1 MB `BufWriter` and auto-flush to the OS once unflushed bytes exceed `1 MB`.
   - A background maintenance thread wakes every `500 ms` and calls `wal.fsync()`.
2. **In-memory `MemTable`:** Committed rows enter a per-table `BTreeMap<u64, Arc<Row>>` keyed by `row_id` and guarded by `parking_lot::RwLock`.
3. **Checkpoint to columnar disk:** Autonomous checkpoints run when more than `5 seconds` have elapsed since the previous checkpoint or when any `wal.log` exceeds `5 MB`. Checkpoints also run on `BACKUP` and server shutdown.
   - `MemTable::drain_table` extracts all row versions (including MVCC-deleted rows with `xmax > 0`) in `row_id` order so physical column positions never drift relative to indexed row IDs.
   - Only after `ColumnStore::flush_checkpoint_data` finishes writing to disk and updates `PrimaryIndex::disk_row_count` does the engine truncate `wal.log` (`set_len(0)` + seek to `0`).
4. **Startup replay:** When `load_database` opens a database, it reads any remaining `wal.log` records into `MemTable` and `PrimaryIndex` (checkpointing every `50,000` rows and once after replay).

## Columnar disk layout and buffer pool

Flushed tables store one `.bin` file per column under `{data_dir}/{db}/{table}/{column}.bin`, divided into aligned `4096`-byte (`PAGE_SIZE`) pages:

```text
+--------------------+---------------------------------------------+
| Bytes 0..12        | Bytes 12..4096                              |
| 12-byte nonce      | Encrypted column payload (4,084 bytes)      |
+--------------------+---------------------------------------------+
```

- **Buffer pool (`BufferPoolManager`):** `SQLEngine` initializes a pool of `15,000` page frames (~`60 MB` frame capacity) managed with an `LruCache`.
- **Eviction and idle purge:** Cache misses evict the least-recently-used unpinned frame (encrypting and flushing dirty pages first). Every `500 ms`, the background worker purges unpinned pages idle for more than `60 seconds`.

## Indexing architecture

### `PrimaryIndex` and `IndexStore`

- Each table with a primary key stores metadata (`next_row_id`, `disk_row_count`) in `primary_meta.idx`.
- Key-to-`row_id` entries live in sorted `BTreeMap<String, usize>` chunks (`chunk_<id>.idx`, up to `20,000` keys per chunk before splitting).
- An in-memory `root_map` (`root.idx`) maps minimum keys to chunk IDs, while `IndexStore` caches at most `16` active chunks (~`320,000` keys, ~`20 MB` RAM) via LRU.

### Variable-length sparse column index (`*.sparse`)

- Fixed-width numeric/boolean columns compute byte offsets directly (`row_idx * fixed_size`).
- Variable-length columns (`Text`, `UUID`) record `(row_idx, byte_offset)` checkpoints every `1,000` rows in memory (`var_len_index`) and on disk (`{column}.sparse`), letting point reads binary-search the nearest offset rather than scanning from row `0`.

## MVCC concurrency control

- Every `Row` carries `xmin: u64` (creating transaction ID) and `xmax: AtomicU64` (deleting transaction ID, `0` while live).
- `TransactionManager` issues strictly increasing `TxID` values starting at `1` (`0` reserved), tracks `active_txs`, and acquires per-row locks (`HashMap<u64, TxID>`) during mutations.
- Queries create a `TxSnapshot` (`current_tx_id` + cloned `active_ids`) once at statement start. `TxSnapshot::is_visible` is a pure lock-free check, so concurrent reads never block writers.

> **NOTE** — Deleting or updating rows sets `xmax` in place rather than compacting `.bin` column files, preserving physical `row_id` offsets for `PrimaryIndex`.