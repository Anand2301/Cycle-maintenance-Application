# Phase 09.5 — SQL & API Performance Report

## 1. Read-Only `EXPLAIN (ANALYZE, BUFFERS)` on `cycle_maintenance_bench` (`5436`)
Snapshot: `150` active tickets (+5 deleted), `55` active/inactive cycles (+5 deleted), `28` customers (+2 deleted), `16` users (+1 deleted). Zero DDL or speculative indexes added.

| Query | Plan Summary | Shared Buffers Hit | Planning (ms) | Execution (ms) |
|---|---|---:|---:|---:|
| Dashboard Summary Aggregation | `Aggregate` -> `Nested Loop` -> `Seq Scan` (`tickets`) + `Memoize` `Index Scan` (`statuses_pkey`) | `23` | `9.074` | **`0.448`** |
| Paged Tickets (`pageSize=20`) | `Limit` -> `Incremental Sort` -> `Index Scan` (`idx_tickets_createdat`) + `Memoize` (`statuses_pkey`) | `34` | `0.078` | **`0.320`** |
| Paged Cycles (`pageSize=20`) | `Limit` -> `Sort` (`top-N heapsort`) -> `Seq Scan` (`cycles`) | `1` | `1.912` | **`0.026`** |
| Bounded Misc Customers (`limit=50`) | `Limit` -> `Sort` (`quicksort`) -> `Index Scan` (`idx_customerprofiles_phone_unique`) | `5` | `0.910` | **`0.225`** |
| Users Workload (`16` users) | `GroupAggregate` -> `Sort` -> `Nested Loop` / `Hash Right Join` (`idx_users_isactive`, `tickets`, `statuses_pkey`) | `307` | `0.591` | **`0.163`** |

## 2. Correctness & Compatibility Tradeoffs
- All queries execute in **`< 0.5 ms`** on the controlled `150`-ticket snapshot with zero p50/p95 regression triggers (`>20%` and `>50ms`).
- `/customers` paged envelope (`6,015 B`) adds pagination metadata (`items`, `totalCount`, `page`, `pageSize`) vs legacy `/misc/customers` (`3,860 B`), enabling bounded server-side paging at scale.
- All legacy endpoints (`/api/tickets`, `/api/cycles`, `/api/misc/customers` without query bounds) remain intact and untested-for-retirement until separate operator approval.
