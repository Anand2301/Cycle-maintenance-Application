# Phase 09.4 — Frontend Integration & Caching Handoff

*(No frontend source edits were made in Phase 09.3. This document specifies exact Phase 09.4 integration targets.)*

## 1. Consumer-by-Consumer Migration Map
| Route / Component | Current Calls | Phase 09.4 Target Calls | Warm Initial GET Budget |
|---|---|---|---|
| `/`, `/admin`, `/dashboard` (`ServiceDashboardComponent`) | `dashboard/summary`, `tickets`, 4 `misc/*` + duplicate `StatsWidget` | Remove `StatsWidget`; call `GET /api/dashboard/summary?preset=` (`7d` default, `today`, `month`, `custom`) + `GET /api/dashboard/tickets`. Render `intakeQueue` from summary. | **2** |
| `/services` (`ServicesListComponent`) | `GET /api/tickets` (raw array) + `MiscService.loadAllLookups()` (6 calls, repeated on mutations) | `GET /api/tickets?paged=true&page=1&pageSize=20` (with `statusId`, `priorityId`, `assigneeId`, `search`) + cached `statuses`, `priorities`, `misc/users`. Refresh only ticket list on mutation; mark summary dirty. | **1** (+ 0–3 cold) |
| `/services/new`, `/services/:id/edit` (`ServiceFormComponent`) | `loadAllLookups()` + full `misc/customers` | Cached `statuses`, `priorities`, `misc/users`; debounced (`300ms`, `switchMap`) `GET /api/misc/customers?search=...&limit=50`; `GET /api/misc/customers/{id}/cycles` on select; on edit hydrate selected customer via `GET /api/customers/{id}` if not in typeahead page. | **0–3** cold (+1 on edit) |
| `/customers` (`CustomersListComponent`) | `MiscService.getCustomers()` (full array) | `CustomerService.getCustomers({ page, pageSize: 20, search, isActive })` (`GET /api/customers`). | **1** |
| `/customers/:id` (`CustomerDetailComponent`) | Client-side filtered `GET /api/tickets` | `GET /api/customers/{id}`, `GET /api/cycles?customerId={id}&paged=true&pageSize=20` (or active-only `misc/customers/{id}/cycles`), `GET /api/tickets?customerId={id}&paged=true&pageSize=20`, lazy `GET /api/customers/{id}/service-history?pageSize=20`. | **3** scoped |
| `/bicycles` (`BicyclesListComponent`) | Unbounded `GET /api/cycles` + `misc/customers` on init | `GET /api/cycles?paged=true&page=1&pageSize=20` (`search`, `isActive`); lazy bounded `misc/customers?search=&limit=50` on Add/Edit modal open. | **1** |
| `/bicycles/:id` (`BicycleDetailComponent`) | Client-side filtered `GET /api/tickets` | `GET /api/cycles/{id}/service-info`, `GET /api/tickets?cycleId={id}&paged=true&pageSize=20`, lazy `GET /api/cycles/{id}/service-history?pageSize=20`. | **2** scoped |
| `/technicians` (`TechniciansListComponent`) | `GET /api/users` + `GET /api/tickets` + `roles`/`groups` | `GET /api/users` + `GET /api/users/workload` + cached `roles`/`groups`. Preserve Phase 03.2C `isPendingActivation` & lifecycle guards. | **2** (+ 0–2 cold) |
| `/technicians/:id` (`TechnicianDetailComponent`) | `GET /api/tickets` (never `/api/tickets/assigned`) | `GET /api/users` (cached) + `GET /api/tickets?assigneeId={id}&paged=true&pageSize=20`. | **1–2** scoped |
| `/service-history` (`ServiceHistoryListComponent`) | `GET /api/service-history` | Align default `pageSize=20`. | **1** |

## 2. Session Cache & Invalidation Rules
- **Cache Keys:** Scope all `MiscService` / directory caches by `${userId}:${role}:${scopeKey}` + query params (`search`, `limit`, `page`, `pageSize`).
- **Invalidation:**
  - `AuthService.logout()` or user/role switch -> clear all caches immediately.
  - `User` mutation -> invalidate `users`, `users/workload`, `misc/users`.
  - `Customer` mutation -> invalidate `customers`, `misc/customers`.
  - `Cycle` mutation -> invalidate `cycles`, `customerCycles(customerId)`.
  - `Ticket` mutation -> refresh current paged ticket query + invalidate `users/workload` + mark `dashboardSummary` dirty.
- **Stale Request Cancellation:** Use `debounceTime(300)` + `distinctUntilChanged()` + `switchMap()` on all search/filter streams.
- **Legacy Retirement:** Existing non-`paged=true` array responses on `GET /api/tickets`, `GET /api/cycles`, and no-param `GET /api/misc/customers` remain intact until separately approved after Phase 09.5.
