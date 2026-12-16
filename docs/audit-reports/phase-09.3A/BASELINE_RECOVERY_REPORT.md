# Phase 09.3A — Baseline Recovery Report

## 1. Dataset Count Reconciliation (Phase 09.3 Pre-Edit vs Post-Edit)
In Phase 09.3, pre-edit and post-edit measurements ran against the shared `cycle_maintenance_test` database (`127.0.0.1:5435`) with the full `dotnet test` (`103` tests) suite executed in between:
- **Pre-edit (09.3):** `1,315` active tickets, `1,094` active cycles, `1,381` active lookup customers, `2,554` non-deleted users.
- **Post-edit (09.3):** `1,382` active tickets (`+67`), `1,154` active cycles (`+60`), `1,455` active lookup customers (`+74`), `2,711` non-deleted users (`+157`).
- **Root cause:** `Cycle App.Tests` integration tests insert non-deleted users, customers, cycles, and tickets (including locked `Completed` tickets) into the shared `cycle_maintenance_test` database without rolling back all test fixtures, which inflated the shared dataset between the two runs.

To eliminate this drift, Phase 09.3A provisioned a **fresh disposable PostgreSQL 16 instance on `127.0.0.1:5436`** loaded with `cycle_maintenance_final_schema.sql` + delta migrations `20261214_01..04` + `seed-test-secondary-service-center.sql` and seeded with a deterministic controlled snapshot:
- `150` active tickets across all 9 canonical statuses (`New`: 20, `Assigned`: 20, `In Progress`: 20, `On Hold`: 10, `Quality Check`: 10, `Ready for Collection`: 10, `Delivered`: 10, `Completed`: 40, `Cancelled`: 10) + `5` soft-deleted tickets.
- `55` non-deleted cycles (`50` active, `5` inactive) + `5` soft-deleted cycles.
- `28` non-deleted customers (`25` active, `3` inactive) + `2` soft-deleted customers.
- `16` non-deleted users (`14` Staff including zero-job, pending-activation, and inactive; `2` `UserType='Customer'`) + `1` soft-deleted staff.

## 2. Recovered Pre-Edit Browser Baseline (`b5aae4c` + `186ef06`)
Captured via Chrome DevTools on `http://127.0.0.1:4201` (isolated Angular `186ef06` proxying `/api` to temporary Git worktree `/tmp/p093a_backend_b5aae4c` at `b5aae4c` on `127.0.0.1:5289` against `127.0.0.1:5436`). All values below are **measured** (not static estimates).

| Route / Action | `/api/*` Count | Method & Path | Status | Transferred (B) | Decoded (B) | Timing (ms) |
|---|---:|---|---|---:|---:|---:|
| `/admin/login` (initial) | `0` | *(none — only `/config.json` & PostHog)* | — | — | — | — |
| Sign In → `/services` | `8` | `POST /api/auth/login` | 200 | 1,029 | 729 | 300.0 |
| | | `GET /api/tickets` | 200 | 98,997 | 98,697 | 26.7 |
| | | `GET /api/misc/roles`, `users`, `statuses`, `priorities`, `groups`, `customers` | 200 | 8,849 | 7,049 | 34.0–50.3 |
| `/` (Dashboard warm reload) | `6` | `GET /api/tickets` | 200 | 98,997 | 98,697 | 20.4 |
| | | `GET /api/misc/customers`, `users`, `statuses`, `priorities` | 200 | 7,307 | 6,107 | 6.9–9.6 |
| | | `GET /api/dashboard/summary` | 200 | 495 | 195 | 9.8 |
| `/services` (SPA nav) | `7` | `GET /api/tickets` + 6 `misc/*` lookups | 200 | 107,846 | 105,746 | 20.4–30.3 |
| `/services/new` (init) | `6` | 6 `GET /api/misc/*` lookups | 200 | 8,849 | 7,049 | 32.8–34.5 |
| `/services/new` (select customer) | `1` | `GET /api/misc/customers/{id}/cycles` | 200 | 533 | 233 | 39.3 |
| `/customers` | `1` | `GET /api/misc/customers` | 200 | 4,233 | 3,933 | 14.3 |
| `/customers/:id` | `3` | `GET /api/misc/customers`, `customers/{id}/cycles`, `GET /api/tickets` | 200 | 103,763 | 102,863 | 12.0–16.5 |
| `/bicycles` | `2` | `GET /api/misc/customers`, `GET /api/cycles` | 200 | 26,429 | 25,829 | 5.0–7.9 |
| `/bicycles/:id` | `2` | `GET /api/cycles/{id}/service-info`, `GET /api/tickets` | 200 | 99,892 | 99,292 | 11.8–18.6 |
| `/technicians` | `4` | `GET /api/users`, `GET /api/tickets`, `misc/roles`, `misc/groups` | 200 | 108,200 | 107,000 | 3.9–15.7 |
| `/technicians/:id` | `2` | `GET /api/users`, `GET /api/tickets` | 200 | 106,658 | 106,058 | 7.1–12.3 |
| `/service-history` | `1` | `GET /api/service-history?page=1&pageSize=20&sortBy=serviceDate&sortDirection=desc` | 200 | 350 | 50 | 8.2 |

*Observed pre-edit frontend issues (for Phase 09.4):* `/services` had 0 search/filter `<input>` controls in `main`; `_CustomerDetailComponent`, `_BicycleDetailComponent`, and `_TechnicianDetailComponent` logged `NG0100: ExpressionChangedAfterItHasBeenCheckedError`.

## 3. Temporary Config & Environment Cleanup Verification
- Restored `/Users/shyamsv/Desktop/cycle/public/config.json` byte-for-byte from backup; verified `git -C /Users/shyamsv/Desktop/cycle status -sb` shows `## resetpassword...origin/resetpassword` with empty `git diff`.
- Stopped temporary `b5aae4c` (`5289`), `ng serve` (`4201`), and disposable PostgreSQL (`5436`), and removed `/tmp/p093a_backend_b5aae4c` and `/tmp/p093a_pg16`.
