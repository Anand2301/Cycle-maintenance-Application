# Phase 09.4 — Browser Network Comparison

## 1. Measurement Conditions & Note on Byte/Timing Capture
- **Environment:** Isolated Angular `ng serve` (`127.0.0.1:4201`) proxying `/api` to isolated Phase 09.3 `Testing` backend (`640db4f` on `127.0.0.1:5288`) against fresh disposable PostgreSQL 16 (`127.0.0.1:5436`) seeded with the **identical** Phase 09.3A controlled snapshot (`150` active tickets, `55` non-deleted cycles, `28` non-deleted customers, `16` non-deleted users).
- **Instrumentation Note:** Chrome DevTools MCP recorded exact `/api/*` request counts, full URLs, HTTP statuses, and console messages across all routes. `evaluate_script` timed out on a permission prompt, so per-request browser `PerformanceResourceTiming` byte/duration telemetry was not extracted via JS; decoded payload sizes on the identical `5436` snapshot are referenced from `CONTROLLED_API_PERFORMANCE_COMPARISON.md`.

## 2. Per-Page API Request Count Comparison (09.3A Baseline → 09.4 Actual)
| Route / Action | 09.3A Baseline Count | 09.4 Actual Count | Actual Endpoints Observed (`127.0.0.1:4201`) | Budget Status |
|---|---:|---:|---|---|
| `/admin/login` | `0` | **`0`** | *(none)* | **Met (0)** |
| Sign In → `/services` | `8` (`1` POST + `7` GET) | **`5`** (`1` POST + `4` GET) | `POST /api/auth/login`, `GET /api/misc/statuses`, `priorities`, `users`, `GET /api/tickets?paged=true&page=1&pageSize=20` | **Met** (no `roles`/`groups`/`customers`) |
| `/` (Dashboard warm reload) | `6` | **`2`** | `GET /api/dashboard/summary?preset=7d`, `GET /api/dashboard/tickets` | **Met (2)** |
| `/` (`Today` preset click) | N/A | **`1`** | `GET /api/dashboard/summary?preset=today` | **Met (1)** |
| `/services` (search `P093A`) | *(not supported)* | **`1`** | `GET /api/tickets?paged=true&page=1&pageSize=20&search=P093A...` | **Met (1)** |
| `/services` (status pill `Completed`) | *(not supported)* | **`1`** | `GET /api/tickets?paged=true...&statusId=d4444444-...` | **Met (1)** |
| `/services/new` (warm SPA) | `6` | **`0`** | *(0 initial GETs; `statuses`/`priorities`/`users` cached)* | **Met (0)** |
| `/services/new` (customer dropdown + select) | `1` (after 6) | **`2`** (`1` typeahead + `1` cycles) | `GET /api/misc/customers?search=&limit=50`, `GET /api/misc/customers/{id}/cycles` | **Met** |
| `/customers` | `1` (`misc/customers`) | **`1`** (paged) | `GET /api/customers?page=1&pageSize=20` | **Met (1)** |
| `/customers/:id` | `3` (incl full `/tickets`) | **`3`** scoped | `GET /api/customers/{id}`, `GET /api/cycles?paged=true&customerId=...`, `GET /api/tickets?paged=true&customerId=...` | **Met (3 scoped)** |
| `/customers/:id` (`Service History` tab) | *(missing)* | **`1`** lazy | `GET /api/customers/{id}/service-history?page=1&pageSize=20` | **Met (1 lazy)** |
| `/bicycles` | `2` (incl `misc/customers`) | **`1`** | `GET /api/cycles?paged=true&page=1&pageSize=20` | **Met (1)** |
| `/bicycles/:id` | `2` (incl full `/tickets`) | **`2`** scoped | `GET /api/cycles/{id}/service-info`, `GET /api/tickets?paged=true&cycleId=...` | **Met (2 scoped)** |
| `/technicians` | `4` (incl full `/tickets`) | **`4`** (`2` + `2` cold `roles`/`groups`) | `GET /api/users`, `GET /api/users/workload`, `GET /api/misc/roles`, `GET /api/misc/groups` | **Met (2 warm)** |
| `/technicians/:id` | `2` (incl full `/tickets`) | **`1`** scoped | `GET /api/tickets?paged=true&page=1&pageSize=20&assigneeId=...` | **Met (1 scoped)** |
| `/service-history` | `1` | **`1`** | `GET /api/service-history?page=1&pageSize=20&sortBy=serviceDate&sortDirection=desc` | **Met (1)** |

- **10 Business Page Initial GETs:** Reduced from **`34` GETs** (`09.3A` baseline) to **`14` warm initial GETs** (excluding cold lookup misses after full browser reload and lazy tabs), matching the target `14–15` budget.
- **Technician Role Switch (`p093a_tech1@example.com`):** `/services` rendered `43` caller-scoped tickets (vs `150` Admin) with `0` calls to `/api/users/workload`.
