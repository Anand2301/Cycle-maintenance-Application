# Phase 09.2 — Phase 09 Implementation Sequence & Traceability

## 1. Roadmap Numbering Alignment
Preserves existing roadmap structure; Phase 09 executes in 3 subsequent gated sub-phases:
- **Phase 09.3 — Backend API Consolidation & SQL Optimization:**
  1. Capture read-only baseline metrics & `EXPLAIN` plans on `cycle_maintenance_test` (`>100` tickets).
  2. Extend `GetDashboardSummaryEndpoint.cs` (`Asia/Kolkata` date presets, `OpenQueueTickets` using `s.IsTerminal = FALSE`, 7-day/period `Activity` series).
  3. Extend `GetTicketsEndpoint.cs` (`PagedTicketsResponse` with `totalCount`, faceted `statusCounts`, `pageSize=20` default, `customerId`/`cycleId`/`assigneeId` filters).
  4. Extend `GetCyclesEndpoint.cs` (`PagedCyclesResponse` with `pageSize=20` default).
  5. Add `GetUsersWorkloadEndpoint.cs` (`GET /api/users/workload`, Admin-only grouped SQL).
  6. Add backend integration tests for >100 tickets, IST boundaries, faceted counts, role scoping, and workload.
- **Phase 09.4 — Frontend Optimization & Session Caching:**
  1. Update `api.models.ts`, `DashboardService`, `TicketService`, `CycleService`, `UserService`, `MiscService` (identity-keyed session cache + logout invalidation).
  2. Update `ServiceDashboardComponent` (remove `StatsWidget`, adopt `GET /api/dashboard/tickets` + IST date presets).
  3. Update `ServicesListComponent`, `ServiceFormComponent`, `CustomersListComponent`, `CustomerDetailComponent`, `BicyclesListComponent`, `BicycleDetailComponent`, `TechniciansListComponent`, `TechnicianDetailComponent`, `ServiceHistoryListComponent` (`pageSize=20`).
  4. Update/add Vitest specs for caching, pagination, and request budgets.
- **Phase 09.5 — End-to-End Verification & Measured Comparison:**
  1. Execute full backend/frontend suites + live isolated browser network capture comparing transferred bytes, request counts, and timings against Phase 09.2 baseline.

## 2. End-to-End Traceability Matrix
| Route / Widget | Metric / Field | Target Endpoint | SQL / Cache | Auth | Target Phase |
|---|---|---|---|---|---|
| `/` KPI Strip | `M-TKT-TOTAL/OPEN/COMP`, `M-CUST/CYC-ACT` | `GET /api/dashboard/summary` | `COUNT(*) FILTER (WHERE s.IsTerminal = FALSE)` | Admin UI / Staff API | `09.3` → `09.4` |
| `/` Activity Chart | `M-TKT-7D` | `GET /api/dashboard/summary?preset=` | `AT TIME ZONE 'Asia/Kolkata'` | Admin UI / Staff API | `09.3` → `09.4` |
| `/` Recent Tickets | Top 10 masked | `GET /api/dashboard/tickets` | `LIMIT 10`, PII masked | Admin UI / Staff API | `09.4` (reuse) |
| `/services` | Paged tickets + `statusCounts` | `GET /api/tickets?page=1&pageSize=20` | Faceted `COUNT(*)` + `LIMIT/OFFSET` | Auth + Tech-scoped | `09.3` → `09.4` |
| `/customers` | Paged customers | `GET /api/customers?page=1&pageSize=20` | Existing `PagedCustomersResponse` | Auth | `09.4` (reuse) |
| `/bicycles` | Paged bicycles | `GET /api/cycles?page=1&pageSize=20` | `COUNT(*)` + `LIMIT/OFFSET` | Auth | `09.3` → `09.4` |
| `/technicians` | `M-TECH-LOAD` | `GET /api/users/workload` | `LEFT JOIN Tickets ... GROUP BY u.Id` | Admin | `09.3` → `09.4` |
| `/customers/:id`, `/bicycles/:id` | Scoped tickets & history | `GET /api/tickets?...` + `/{entity}/{id}/service-history` | Indexed FK filters | Admin | `09.3` → `09.4` |
