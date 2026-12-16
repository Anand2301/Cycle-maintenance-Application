# Phase 09.2 — Frontend Integration & Caching Plan

## 1. Component Call-Site Actions
- **Dashboard (`ServiceDashboardComponent`, `StatsWidget`, `ServiceTodayJobsWidget`, `ServiceActivityWidget`, `TodayScheduleWidget`):**
  - **Remove** `StatsWidget` duplicate KPI cards and `TicketService.getTickets()` + `MiscService` calls on dashboard load.
  - **Use** `DashboardService.getSummary(preset)` (`GET /api/dashboard/summary`) + `DashboardService.getTickets()` (`GET /api/dashboard/tickets`, `LIMIT 10`).
- **Services (`ServicesListComponent`, `ServiceFormComponent`):**
  - Replace `MiscService.loadAllLookups()` (6 calls) with scoped cached lookups: `statuses`, `priorities`, `misc/users` (no `roles`/`groups`), plus bounded `misc/customers` search.
  - Switch `ServicesListComponent` to server-side PrimeNG lazy pagination (`pageSize = 20`) + `debounceTime(300)` + `switchMap` cancellation.
  - On ticket mutations, refresh **only** the paged ticket list (and invalidate dashboard summary flag), **never** re-fetching static lookups.
- **Customers (`CustomersListComponent`, `CustomerDetailComponent`):**
  - Switch `CustomersListComponent` from `MiscService.getCustomers()` to `CustomerService.getCustomers({ page, pageSize: 20, search, isActive })`.
  - Switch `CustomerDetailComponent` to `GET /api/customers/{id}`, `GET /api/misc/customers/{id}/cycles`, `GET /api/tickets?customerId={id}&pageSize=20`, and lazy `GET /api/customers/{id}/service-history` tab.
- **Bicycles (`BicyclesListComponent`, `BicycleDetailComponent`):**
  - Switch `BicyclesListComponent` to paged `GET /api/cycles?page=1&pageSize=20` and lazy customer lookup on Add/Edit modal open.
  - Switch `BicycleDetailComponent` to `GET /api/tickets?cycleId={id}&pageSize=20` + lazy `GET /api/cycles/{id}/service-history` tab.
- **Technicians (`TechniciansListComponent`, `TechnicianDetailComponent`):**
  - Replace `GET /api/tickets` on `/technicians` with `GET /api/users/workload` (`UserService.getWorkload()`).
  - Switch `TechnicianDetailComponent` to `GET /api/tickets?assigneeId={id}&pageSize=20`.

## 2. Session Cache & Mutation Invalidation Matrix
- **Cache Keys:** `role + userId` scoped in `MiscService`; **clear all caches on logout or user/role change** (`AuthService.logout()`).
- **Static Lookups (`statuses`, `priorities`, `roles`, `groups`):** In-flight deduplication + session cache (`shareReplay(1)`), cleared on logout or manual Refresh.
- **Mutable Lookups (`misc/users`, `customers`, `cycles`):**
  - `User` create/update/deactivate/reactivate/delete → invalidate `misc/users` + `users` + `users/workload`.
  - `Customer` create/update/delete → invalidate `customers` page cache + `misc/customers`.
  - `Cycle` create/update/delete → invalidate `cycles` page cache + `customerCycles(customerId)`.
  - `Ticket` create/assign/update/complete/cancel → refresh current ticket page + invalidate `users/workload` + `dashboardSummary` dirty flag.

## 3. Request Budgets (Initial GETs: Measured/Estimated Baseline → Target)

| Route | Baseline | Target | Notes |
|---|---|---|---|
| `/`, `/dashboard` | `6` (static) | **`2`** | `dashboard/summary` + `dashboard/tickets` |
| `/services` | `7` (static) | **`1` + `0–3` cold** | Paged `tickets` + cached `statuses`/`priorities`/`misc/users` |
| `/services/new` | `6` (measured 03.2C) | **`0–3` cold** | Cached lookups; `cycles` on customer select |
| `/customers` | `1` (static) | **`1`** | Paged `GET /api/customers` |
| `/customers/:id` | `2–3` (static) | **`3` scoped** | `customers/{id}`, `cycles`, `tickets?customerId=` |
| `/bicycles` | `2` (static) | **`1`** | Paged `GET /api/cycles` (customer lookup on modal open) |
| `/bicycles/:id` | `2` (static) | **`2` scoped** | `cycles/{id}/service-info`, `tickets?cycleId=` |
| `/technicians` | `4` (measured 03.2C) | **`2` + `0–2` cold** | `users` + `users/workload` + cached `roles`/`groups` |
| `/technicians/:id` | `1–2` (static) | **`1–2` scoped** | `users` (if uncached) + `tickets?assigneeId=` |
| `/service-history` | `1` (static) | **`1`** | Already server-paginated (`pageSize=20`) |
