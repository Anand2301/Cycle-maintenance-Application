# Phase 09.3 — SQL Performance Comparison

## 1. Measurement Methodology
- **Environment:** Isolated `Testing` API (`127.0.0.1:5288`) + local PostgreSQL 16 (`127.0.0.1:5435`, `cycle_maintenance_test`, `statement_timeout = 5000ms`).
- **Dataset:** Same `p093` fixture-augmented dataset (`1,382` active tickets across all 9 statuses, `1,154` active cycles, `1,455` active lookup customers, `2,711` non-deleted users).
- **Method:** 3 warm HTTP runs per endpoint (reporting median ms and exact payload bytes) + `EXPLAIN (ANALYZE, BUFFERS)` on representative read-only SQL.

## 2. HTTP Payload & Latency Comparison (Pre-Edit vs Post-Edit)
| Endpoint | Pre-Edit Bytes | Post-Edit Bytes | Payload Delta | Pre-Edit Median (ms) | Post-Edit Median (ms) | Notes |
|---|---:|---:|---:|---:|---:|---|
| `GET /api/dashboard/summary` (Admin) | 204 | 7,110 | +6,906 B | 1.69 | 7.83 | Now includes 9-status reconciliation, 7-day IST `activity`, and 10-item `intakeQueue` (replaces `StatsWidget` + `GET /api/tickets` + 4 `misc/*` calls) |
| `GET /api/tickets` (Admin legacy) | 102,693 | 102,575 | ~0% | 10.91 | 12.51 | Legacy contract preserved |
| `GET /api/tickets?paged=true` (Admin, 20/page) | 102,693 | **20,377** | **-80.2%** | 10.91 | 14.79 | Includes `totalCount=1382` + 9-status `statusCounts` in `RepeatableRead` |
| `GET /api/cycles` (Admin legacy) | 430,866 | 454,497 | ~0% | 3.11 | 7.12 | Legacy contract preserved |
| `GET /api/cycles?paged=true` (Admin, 20/page) | 430,866 | **7,950** | **-98.2%** | 3.11 | **1.98** | Eliminates full-table transfer & sort |
| `GET /api/misc/customers` (legacy) | 192,915 | 203,336 | ~0% | 2.52 | 4.64 | Legacy contract preserved |
| `GET /api/misc/customers?search=P093&limit=20` | 192,915 | **891** | **-99.5%** | 2.52 | **2.11** | Bounded typeahead |
| `GET /api/users/workload` (Admin, 2,711 staff) | N/A (used `/api/tickets`) | 225,018 | N/A | N/A | **6.62** | Single grouped SQL; replaces `GET /api/tickets` on `/technicians` |

## 3. SQL `EXPLAIN (ANALYZE, BUFFERS)` Comparison
| Query | Plan Summary | Shared Hit Buffers | Planning (ms) | Execution (ms) |
|---|---|---:|---:|---:|
| `dashboard_summary_admin_new` | Hash Left Join (`Tickets` + `Statuses`) + Sort `t.id` for `COUNT(DISTINCT)` | 60 | 0.634 | 0.719 |
| `dashboard_activity_7d` | Seq Scan (`t.CreatedAt >= @StartUtc AND < @EndUtc`, no function in `WHERE`) + HashAggregate | 56 | 0.536 | 0.714 |
| `dashboard_intake_queue` | Hash Join (`Tickets` + `Statuses IN ('New','Assigned')`) + PK Index Scans + Top-N heapsort `LIMIT 10` | 1,733 | 2.454 | 0.903 |
| `tickets_paged_20` | Hash Join + Top-N heapsort (35 kB vs 76 kB legacy) `LIMIT 20` | 123 | 2.061 | 1.533 |
| `tickets_facets` | Hash Right Join (`Statuses` + filtered `Tickets`) + HashAggregate (9 rows) | 119 | 1.300 | 1.110 |
| `cycles_paged_20` | Index Scan `idx_customerprofiles_name` + `idx_cycles_customerid` + Incremental Sort `LIMIT 20` | 228 | 0.712 | **0.186** (vs 1.304 legacy) |
| `misc_customers_bounded_20` | Seq Scan `CustomerProfiles` + Top-N Sort `LIMIT 20` | 33 | 0.412 | **0.474** (vs 0.932 legacy) |
| `users_workload_grouped` | Hash Right Join (`Tickets` + `Users`) + GroupAggregate (2,711 rows) | 260 | 0.907 | 2.409 |

## 4. Index & Limitation Notes
- All queries execute well under `3 ms` on the `~1.4k` ticket / `~2.7k` user local dataset with zero DDL changes.
- `Tickets` has `idx_tickets_createdat`, `idx_tickets_customerid`, `idx_tickets_cycleid`, `idx_tickets_assigneeid`, `idx_tickets_statusid`, `idx_tickets_priorityid`, `idx_tickets_centerid`.
- **Recommendation (no DDL executed now):** If ticket volume grows above ~50k rows, consider a partial composite index `CREATE INDEX idx_tickets_active_createdat ON Tickets (CreatedAt DESC, Id ASC) WHERE DeletedAt IS NULL;` in a future approved migration phase.
