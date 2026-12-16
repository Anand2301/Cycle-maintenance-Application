# Phase 09.1 — API Network Baseline (Measured & Static)

## 1. Environment & Scope Note
- **Measured Browser Evidence Available (Phase 03.2C Isolated Smoke Test):** Recorded against `http://localhost:4200` → `http://127.0.0.1:5288` (`Testing` env, `cycle_maintenance_test`, secrets redacted).
- **Read-Only Audit Limitation:** During Phase 09.1, `public/config.json` points to `http://localhost:5277` (active external `NeonProduction` listener), and Phase 09.1 prohibits modifying config, creating fixtures, or hitting production. Therefore, routes not covered in the Phase 03.2C smoke run use **static source-verified call counts** (explicitly separated from measured counts below).

## 2. Per-Page Network Call Baseline

| Route | Role | Basis | Initial GETs | Redundant / Oversized Calls Observed |
|---|---|---|---|---|
| `/admin/login` | Public | **Measured** (03.2C) | `0` (`1` `POST /api/auth/login` on submit) | None |
| `/technicians` | Admin | **Measured** (03.2C) | **`4` GETs** (`users`, `tickets`, `misc/roles`, `misc/groups`) | Downloads up to 100 full `Tickets` rows just to count active/completed jobs per technician; `roles`/`groups` uncached |
| `/services/new` | Auth | **Measured** (03.2C) | **`6` GETs** (`misc/roles`, `misc/users`, `misc/statuses`, `misc/priorities`, `misc/groups`, `misc/customers`) | `loadAllLookups()` fetches `roles` and `groups` even though the ticket form does not use them |
| `/`, `/dashboard` | Admin | **Static** | **`6` GETs** (`dashboard/summary`, `tickets`, `misc/customers`, `misc/users`, `misc/statuses`, `misc/priorities`) | Downloads full `tickets` & `misc/customers` despite `dashboard/summary` + unused `dashboard/tickets` (`LIMIT 10`) existing! `StatsWidget` duplicates summary cards; `statuses`/`priorities` unused on dashboard |
| `/services` | Auth | **Static** | **`7` GETs** (`tickets` + `6` `misc/*` lookups); **repeats all `7` GETs on every mutation** | `loadAllLookups()` fetches unused `roles` & `groups`, and re-fetches all 6 lookups on every ticket status/assign/complete/cancel mutation |
| `/customers` | Auth | **Static** | **`1` GET** (`misc/customers`) | Uses unpaginated `GET /api/misc/customers` instead of server-paginated `GET /api/customers`, hiding inactive customers and full `CustomerResponse` fields |
| `/customers/:id` | Admin | **Static** | **`2–3` GETs** (`misc/customers` if uncached, `misc/customers/{id}/cycles`, `tickets`) | Downloads up to 100 `Tickets` just to filter by `customerId` in memory; ignores `GET /api/customers/{id}` and `GET /api/customers/{id}/service-history` |
| `/bicycles` | Auth | **Static** | **`2` GETs** (`cycles`, `misc/customers`) | `GET /api/cycles` is unpaginated; re-fetches both on create/update |
| `/bicycles/:id` | Admin | **Static** | **`2` GETs** (`cycles/{id}/service-info`, `tickets`) | Downloads up to 100 `Tickets` just to filter by `cycleId` in memory; ignores `GET /api/cycles/{id}/service-history` |
| `/technicians/:id` | Admin | **Static** | **`1–2` GETs** (`users` if uncached, `tickets`) | Downloads up to 100 `Tickets` just to filter by `assigneeId` in memory |
| `/service-history` | Auth | **Static** | **`1` GET** (`service-history?page=1&pageSize=10`) | Already server-paginated (`0` redundant lookups) |
