# Phase 09.3 — Isolated Network and SQL Baseline (Pre-Edit)

## 1. Environment & Isolation Verification
- **Backend repository:** `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application`, branch `feature/phase-03-canonical-backend`, HEAD `b5aae4c`.
- **Frontend repository:** `/Users/shyamsv/Desktop/cycle`, branch `resetpassword`, HEAD `186ef06` (clean working tree).
- **Isolated API target:** `http://127.0.0.1:5288` (`ASPNETCORE_ENVIRONMENT=Testing`, `CYCLE_ENABLE_SWAGGER=false`). Port `5277` (`NeonProduction`) was never called, stopped, or reconfigured.
- **Isolated PostgreSQL target:** `127.0.0.1:5435`, database `cycle_maintenance_test`, schema `public`, verified via `SELECT current_database(), inet_server_addr(), inet_server_port()`.
- **Pre-edit build & test totals:**
  - Backend: `dotnet test "Cycle App.sln" --verbosity minimal` → **98/98 passed** (0 failed, 0 skipped, 34s).
  - Frontend: `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` → **80/80 passed** across 13 files (Node `v26.15.0` requires `--localstorage-file` for native `localStorage` global under Vitest/jsdom); `npx tsc --noEmit` → **0 errors**; `npm run build` → **0 errors**.

## 2. Disposable Synthetic Fixture Set (`p093`, tag `bd2f6cfc`)
Seeded into `cycle_maintenance_test` (in addition to existing `1,185` active tickets, `1,380` active customers, `1,105` active cycles, `2,477` active users):
- **Staff users:** 1 Admin (`p093_admin_bd2f6cfc@example.com`), 1 Technician (`p093_tech_bd2f6cfc@example.com`), 1 zero-job active Employee (`TEST_SECONDARY` center), 1 pending-activation staff (`IsActive=false, TokenVersion=1`), 1 inactive staff (`IsActive=false, TokenVersion=2`), 1 soft-deleted staff (`DeletedAt IS NOT NULL`).
- **Customers & Cycles:** 5 active customers, 1 inactive customer, 1 soft-deleted customer; 10 active cycles, 1 inactive cycle, 1 soft-deleted cycle.
- **Tickets:** **130 active synthetic tickets** across all 9 canonical statuses (`New`: 15, `Assigned`: 15, `In Progress`: 20, `On Hold`: 10, `Quality Check`: 10, `Ready for Collection`: 10, `Delivered`: 10, `Completed`: 30, `Cancelled`: 10) + **3 soft-deleted tickets** (`DeletedAt IS NOT NULL`), distributed across `MAIN` and `TEST_SECONDARY` centers, with IST midnight boundary timestamps (`18:25 UTC` = `23:55 IST` and `18:35 UTC` = `00:05 IST`) and completions of tickets created outside the 7-day window.
- **Total active dataset at baseline:** `1,315` active tickets, `1,094` active cycles (with non-deleted customer), `1,381` active customers (lookup), `2,554` non-deleted users.

## 3. Pre-Edit HTTP/API Baseline (`127.0.0.1:5288`, 3 warm-loop runs each)
| Role | Endpoint | Status | Payload Bytes | Returned Count / Shape | Run Timings (ms) | Median (ms) |
|---|---|---:|---:|---|---:|---:|
| Admin | `GET /api/dashboard/summary` | 200 | 204 | 9-key summary (missing 4 open statuses, no `activity`/`intakeQueue`) | 2.29, 1.69, 1.57 | 1.69 |
| Tech | `GET /api/dashboard/summary` | 200 | 192 | 9-key summary (`PendingTickets` omits `Delivered`) | 0.79, 0.92, 0.85 | 0.85 |
| Admin | `GET /api/dashboard/tickets` | 200 | 6,882 | 10 items (recent) | 3.51, 3.77, 3.65 | 3.65 |
| Tech | `GET /api/dashboard/tickets` | 200 | 6,518 | 10 items (PII masked) | 1.73, 1.68, 1.56 | 1.68 |
| Admin | `GET /api/tickets` | 200 | 102,693 | 100 items (default max cap, no `totalCount`/`statusCounts`) | 21.72, 10.85, 10.91 | 10.91 |
| Tech | `GET /api/tickets` | 200 | 60,437 | 58 items (locked to caller) | 3.50, 2.60, 2.38 | 2.60 |
| Admin | `GET /api/cycles` | 200 | 430,866 | 1,094 items (unbounded full table dump) | 7.98, 3.11, 3.03 | 3.11 |
| Admin | `GET /api/misc/customers` | 200 | 192,915 | 1,381 items (unbounded full table dump) | 3.85, 2.52, 2.04 | 2.52 |
| Admin | `GET /api/users` | 200 | 1,102,354 | 2,554 users | 30.32, 11.26, 11.04 | 11.26 |
| Admin | `GET /api/customers?page=1&pageSize=20` | 200 | 6,148 | `items=20, total=1423` | 7.72, 1.28, 1.25 | 1.28 |
| Admin | `GET /api/service-history?page=1&pageSize=20` | 200 | 17,587 | `items=20, total=414` | 13.54, 1.37, 1.35 | 1.37 |

*Browser capture note:* An isolated Angular dev server (`127.0.0.1:4201` proxying `/api` to `127.0.0.1:5288`) was started and `browser` subagent invoked, but `new_page` timed out after 60s waiting on the interactive `execute_url` permission prompt. `public/config.json` was restored via `git checkout` and verified clean (`git diff` empty). Full API and PostgreSQL `EXPLAIN (ANALYZE, BUFFERS)` baselines were captured directly against the isolated `Testing` runtime.

## 4. Pre-Edit SQL `EXPLAIN (ANALYZE, BUFFERS)` Baseline (`statement_timeout = 5000ms`)
| Query Key | Plan Summary | Shared Hit Buffers | Planning (ms) | Execution (ms) |
|---|---|---:|---:|---:|
| `dashboard_summary_admin` | Hash Join (`Tickets` Seq Scan 1,315 rows, 3 filtered + `Statuses` Seq Scan 9 rows) | 57 | 0.755 | 0.493 |
| `dashboard_tickets_admin` | Index Scan `idx_tickets_createdat` + Memoize PK lookups, `LIMIT 10` | 55 | 2.579 | 0.139 |
| `tickets_list_admin_legacy` | Top-N heapsort (76 kB) over 1,315 joined rows, `LIMIT 100` | 121 | 1.964 | 1.494 |
| `cycles_list_legacy` | Quicksort (180 kB) over 1,094 joined rows (unbounded) | 63 | 0.623 | 1.304 |
| `misc_customers_legacy` | Quicksort (162 kB) over 1,381 rows (unbounded) | 28 | 0.307 | 0.932 |
| `users_list_admin` | Quicksort (377 kB) over 2,554 rows (`3,101` soft-deleted filtered) | 190 | 0.280 | 1.308 |
