# Phase 09.1 — API Optimization Proposal & Roadmap Alignment

## 1. Target Request Counts (Before vs Proposed)

| Route | Current Initial GETs | Target Initial GETs | Strategy |
|---|---|---|---|
| `/`, `/dashboard` | `6` (`summary`, `tickets`, `4` `misc/*`) | **`2–3`** (`dashboard/summary`, `dashboard/tickets`, optional `dashboard/activity`) | Consolidate KPI cards onto `dashboard/summary`, switch recent jobs to existing `GET /api/dashboard/tickets`, drop unused `tickets` & `misc/*` calls |
| `/services` | `7` (repeats all `7` on every mutation) | **`1` + cached lookups** (`tickets` paged + `misc/*` cached per session/role) | Paginate `tickets` (`totalCount` wrapper), cache static `statuses`/`priorities` in `MiscService`, remove unused `roles`/`groups` from `ServiceForm`/`ServicesList` |
| `/services/new` | `6` (`misc/*` including unused `roles`/`groups`) | **`0–4` on cold cache** (`statuses`, `priorities`, `users`, `customers` on demand) | Cache static lookups; load `roles`/`groups` only on `/technicians` |
| `/customers` | `1` (`misc/customers` unpaginated) | **`1`** (`GET /api/customers?page=1&pageSize=25`) | Switch to already-existing server-paginated `GET /api/customers` |
| `/customers/:id` | `2–3` (downloads all `tickets`) | **`2–3` scoped** (`customers/{id}`, `misc/customers/{id}/cycles`, `customers/{id}/service-history` or `tickets?customerId=`) | Replace full `GET /api/tickets` with scoped query |
| `/bicycles` | `2` (`cycles` unpaginated, `misc/customers`) | **`1–2`** (`GET /api/cycles?page=1&pageSize=25` + lazy customer lookup on modal open) | Add pagination to `GET /api/cycles`; load customer dropdown only when Add/Edit modal opens |
| `/bicycles/:id` | `2` (downloads all `tickets`) | **`2` scoped** (`cycles/{id}/service-info`, `cycles/{id}/service-history` or `tickets?cycleId=`) | Replace full `GET /api/tickets` with scoped query |
| `/technicians` | `4` (`users`, `tickets`, `roles`, `groups`) | **`2–4` lightweight** (`users`, `users/workload` or summary, cached `roles`/`groups`) | Replace full `GET /api/tickets` with lightweight `GROUP BY AssigneeId` workload aggregate |
| `/technicians/:id` | `1–2` (downloads all `tickets`) | **`1–2` scoped** (`users` or `users/{id}`, `tickets?assigneeId={id}`) | Filter tickets server-side by `AssigneeId` |
| `/service-history` | `1` | **`1`** | Already optimal (`GET /api/service-history`) |

## 2. Prioritized Optimization Candidates (Retain / Reuse / Optimize / Create)

1. **REUSE (Zero Backend Change):**
   - `GET /api/dashboard/tickets` → use on `ServiceDashboardComponent` (`ServiceTodayJobsWidget` + `TodayScheduleWidget`).
   - `GET /api/customers` & `GET /api/customers/{id}` → use on `CustomersListComponent` & `CustomerDetailComponent`.
   - `GET /api/customers/{id}/service-history` & `GET /api/cycles/{id}/service-history` → use on `CustomerDetailComponent` & `BicycleDetailComponent`.
2. **OPTIMIZE (Low-Risk Additive/Compatible Backend Extensions):**
   - Add `AssigneeId`, `CustomerId`, `CycleId` optional query filters + `PagedResult` (or `X-Total-Count` header for backwards compatibility) to `GET /api/tickets`.
   - Add optional `Page` / `PageSize` pagination support to `GET /api/cycles`.
   - Add 7-day `Activity` series (`Created` / `Completed` per day) to `GET /api/dashboard/summary` (or a lightweight `GET /api/dashboard/activity?days=7` endpoint).
   - Add lightweight `GET /api/users/workload` (Admin-only `SELECT AssigneeId, COUNT(*) FILTER (...) FROM Tickets WHERE DeletedAt IS NULL GROUP BY AssigneeId`) so `/technicians` never downloads 100 full tickets.
3. **OPTIMIZE (Frontend Caching):**
   - Add signal/TTL or per-session deduplication (`shareReplay(1)` keyed by user identity/role) in `MiscService` for static `statuses`, `priorities`, `roles`, and `groups`, with explicit invalidation on logout/role switch.
   - Remove `roles` and `groups` from `MiscService.loadAllLookups()` used by `/services` and `/services/new`.

## 3. Proposed Approval Sequence
- **Phase 09.2:** Approve dashboard layout consolidation (`StatsWidget` removal), metric definitions, and target endpoint contracts.
- **Phase 09.3:** Implement approved backend pagination/filters, 7-day activity aggregate, and `/api/users/workload`.
- **Phase 09.4:** Integrate frontend optimizations, `MiscService` caching, and remove redundant `GET /api/tickets` & `loadAllLookups()` calls.
- **Phase 09.5:** Measure before/after browser network payloads and verify zero functional regressions.
