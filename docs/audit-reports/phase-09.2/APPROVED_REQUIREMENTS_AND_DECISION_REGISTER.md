# Phase 09.2 — Approved Requirements & Decision Register

## 1. Preflight Reconciliation (09.1 → 09.2)
- **Repositories:**
  - Backend: `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application`, branch `feature/phase-03-canonical-backend`, HEAD `b5aae4c`.
  - Frontend: `/Users/shyamsv/Desktop/cycle`, branch `resetpassword`, HEAD `186ef06`.
- **Route & Component Count Reconciliation:** [`src/app/app.routes.ts`](file:///Users/shyamsv/Desktop/cycle/src/app/app.routes.ts#L24-L125) has **`32` route entries** (`1` `AppLayout` parent shell + `30` leaf/alias/redirect routes + `1` `**` wildcard) mapping to **`20` unique routed components** (`7` public, `5` authenticated, `8` Admin-only including `Documentation`, `Crud`, `Empty`). Commented-out `appointments`, `appointments/new`, `settings` and unrouted `Inventory`/`Payments`/`Reports` remain out of scope.
- **Backend Endpoint Count Reconciliation:** **`47` FastEndpoints** (`25` `Endpoint<...>` + `22` `EndpointWithoutRequest<...>`) plus `1` minimal `GET /health` in `Program.cs` = **`48` total routes** (`28` used by frontend, `10` unused ready endpoints, `4` test/utility endpoints, `6` auth/public/demo/health endpoints).
- **Canonical Statuses Reconciliation:** `dbcreation/cycle_maintenance_final_schema.sql` seeds **9 statuses** (`New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`, `Delivered` [`IsTerminal=FALSE`]; `Completed`, `Cancelled` [`IsTerminal=TRUE`]). `GetDashboardSummaryEndpoint.cs` previously omitted the 4 intermediate non-terminal statuses.

## 2. Binding Approved Decisions (1–10)
| # | Decision | Status | Specification Impact |
|---|---|---|---|
| 1 | Workshop timezone `Asia/Kolkata` | **Approved** | All date presets (`Today`, `Last 7 days`, `This month`, `Custom`) convert local IST day boundaries to UTC instants (`[startUtc, endUtc)`). |
| 2 | Date presets (`Today`, `Last 7 days`, `This month`, `Custom`) | **Approved** | Applied to dashboard period activity (`M-TKT-7D` / trend) and optional period counts; snapshot queues/fleet/staff labeled date-independent. |
| 3 | Remove duplicate `StatsWidget` cards | **Approved** | Single 4-card KPI row on `/`, `/admin`, `/dashboard` backed by `GET /api/dashboard/summary`. |
| 4 | Default table page size `20` | **Approved** | Supersedes `25`/`10` in 09.1; applies to `/services`, `/customers`, `/bicycles`, `/service-history` (max `100`). |
| 5 | Server-side bicycle pagination | **Approved** | Extend `GET /api/cycles` with `PagedResult` (`page=1`, `pageSize=20`, `totalCount`). |
| 6 | Ticket API `totalCount`, `statusCounts`, scoped filters | **Approved** | Add `PagedTicketsResponse` (`items`, `totalCount`, `statusCounts`, `page`, `pageSize`) + `customerId`, `cycleId`, `assigneeId` filters. |
| 7 | Server-computed technician workload | **Approved** | Add Admin-only `GET /api/users/workload` grouped aggregate; remove `GET /api/tickets` from `/technicians`. |
| 8 | Session lookup caching with invalidation | **Approved** | Cache static `statuses`, `priorities`, `roles`, `groups` in `MiscService` keyed by identity/role; invalidate on logout/auth change. |
| 9 | Reuse existing APIs first; preserve Angular/PrimeNG UI | **Approved** | Reuse `GET /api/dashboard/tickets`, `GET /api/customers/{id}`, `GET /api/customers/{id}/service-history`, `GET /api/cycles/{id}/service-history`. |
| 10 | No financial/payment metrics or new modules | **Approved** | Out of scope. |

## 3. Remaining Open Decisions (Non-Blocking Proposals for 09.3 Approval)
1. **Dashboard Total/Completed Cards vs Selected Date Preset:** Recommend keeping the 4-card KPI strip (`Total Tickets`, `Open Queue`, `Completed`, `Fleet & Clients`) as **current operational snapshot** (lifetime totals matching `GetDashboardSummaryEndpoint`), while the **Activity Chart** reflects the selected date preset (`Today`, `Last 7 days`, `This month`, `Custom`), with explicit subtitle labels (`Lifetime` vs `Selected Period`).
2. **Coordinated Wrapper Migration for `GET /api/tickets` and `GET /api/cycles`:** Both endpoints currently return raw JSON arrays (`List<T>`). Recommend updating `TicketService` / `CycleService` and endpoints together in Phases 09.3–09.4 (or supporting `?paged=true` / coordinated PR) so no consumer breaks.
3. **Intake Queue on Dashboard:** Recommend deriving `TodayScheduleWidget` from `GET /api/dashboard/tickets` (or adding an optional `intakeQueue` array of top-10 `New`/`Assigned` tickets to `GET /api/dashboard/summary`) rather than adding a 3rd ticket endpoint.
