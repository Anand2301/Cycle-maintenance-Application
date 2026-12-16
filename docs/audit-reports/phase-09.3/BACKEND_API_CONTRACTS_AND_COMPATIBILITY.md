# Phase 09.3 — Backend API Contracts & Compatibility Matrix

## 1. Gate B Preflight Reconciliation
- **Repositories:** Backend `feature/phase-03-canonical-backend` (`b5aae4c`); Frontend `resetpassword` (`186ef06`, clean).
- **Routes:** `47` FastEndpoints + `1` minimal `GET /health` = `48` routes before 09.3; `49` routes after adding `GET /api/users/workload` (verified no `/api/users/{id}` GET route collision).
- **Canonical Statuses (live `cycle_maintenance_test` `Statuses`):** `New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`, `Delivered` (`IsTerminal = FALSE`, 7 non-terminal); `Completed`, `Cancelled` (`IsTerminal = TRUE`, 2 terminal).
- **Timestamp Types:** `Tickets.CreatedAt`, `Tickets.CompletedAt`, `Tickets.CancelledAt`, `Tickets.UpdatedAt`, `Tickets.DeletedAt` are all `timestamp with time zone` (`timestamptz`).
- **Staff Population (`GET /api/users`):** `GetUserEndpoint.cs` queries `FROM Users WHERE DeletedAt IS NULL` (includes active, pending `IsActive=FALSE, TokenVersion=1`, and inactive `IsActive=FALSE, TokenVersion>=2`, and does not filter `UserType`). `GET /api/users/workload` matches this exact `Users WHERE DeletedAt IS NULL` population so every row in `GET /api/users` has a corresponding workload entry.

## 2. Endpoint Contract Matrix

### 2.1 `GET /api/dashboard/summary`
- **Source:** `Cycle App/Cycle App/Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs`
- **Auth:** `Admin`, `Employee`, `Technician` (Customer -> 403, Anonymous -> 401).
- **Legacy Behavior Preserved:** Calling `GET /api/dashboard/summary` with no query params returns `200 OK` with all existing fields (`role`, `totalTickets`, `newTickets`, `assignedTickets`, `inProgressTickets`, `completedTickets`, `cancelledTickets`, `totalCustomers`, `totalCycles`, `pendingTickets`).
- **New Query Parameters:**
  - `preset` (`today` | `7d` | `month` | `custom`, default `7d`, case-insensitive)
  - `from`, `to` (`YYYY-MM-DD`, required iff `preset=custom`, `from <= to`, max `90` inclusive local IST days)
  - Rejects invalid `preset`, invalid date format, missing `from`/`to` on `custom`, `from > to`, span `> 90` days, or `from`/`to` supplied when `preset != 'custom'` with `400 Bad Request` (`VALIDATION_ERROR`).
- **New Response Fields:**
  - `openQueueTickets` (`int`): `COUNT(DISTINCT t.Id) FILTER (WHERE s.IsTerminal = FALSE)` across all 7 non-terminal statuses.
  - `otherOpenTickets` (`int`): `On Hold` + `Quality Check` + `Ready for Collection` + `Delivered`.
  - `unexpectedStatusTickets` (`int`): `0` for canonical dataset; detects non-canonical status rows.
  - `period`: `{ preset, from, to, timeZone: "Asia/Kolkata", days }`.
  - `activity`: `[{ date: "YYYY-MM-DD", createdCount, completedCount }]` (IST-bucketed, zero-filled ascending).
  - `intakeQueue`: Top 10 authorized non-deleted `New` / `Assigned` tickets ordered by `t.CreatedAt ASC, t.Id ASC` (oldest waiting first, `ContactPhone`/`ContactEmail` masked to `null` for non-Admin).
- **Scope:** Admin sees all non-deleted tickets + active customer/cycle counts; Technician/Employee sees only `t.AssigneeId = @UserId` and `totalCustomers = 0`, `totalCycles = 0`.

### 2.2 `GET /api/tickets`
- **Source:** `Cycle App/Cycle App/Features/Tickets/GetTickets/GetTicketsEndpoint.cs`, `GetTicketsResponse.cs`
- **Auth:** `Admin`, `Employee`, `Technician`. Non-Admin locked to `t.AssigneeId = @UserId`; passing `assigneeId != caller` returns `403 Forbidden`.
- **Legacy Behavior (`paged != true`):** Returns raw `List<GetTicketResponse>`, default `page=1`, `pageSize=100` (clamped `1..100`).
- **Opt-In Paged Behavior (`paged=true`):**
  - Default `page=1`, `pageSize=20`, max `100`. Invalid `page < 1`, `pageSize < 1`, or `pageSize > 100` returns `400 Bad Request` (`VALIDATION_ERROR`).
  - New filters: `customerId`, `cycleId`, `assigneeId` (plus existing `statusId`, `priorityId`, `serviceCenterId`, `search`, `sortBy`, `sortDir`).
  - Returns `PagedTicketsResponse`: `{ items, totalCount, statusCounts, page, pageSize }`.
  - `statusCounts` is computed across the entire authorized filtered dataset excluding `statusId`, containing all 9 canonical statuses (with `0` for empty statuses). `totalCount` includes `statusId` when specified. Executed inside a `RepeatableRead` snapshot.

### 2.3 `GET /api/cycles`
- **Source:** `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCyclesEndpoint.cs`, `GetCyclesRequest.cs`, `GetCycleResponse.cs`
- **Auth:** `Admin`, `Employee`, `Technician`.
- **Legacy Behavior (`paged != true`):** Returns raw `List<GetCyclesResponse>`.
- **Opt-In Paged Behavior (`paged=true`):**
  - Default `page=1`, `pageSize=20`, max `100`. Invalid `page < 1`, `pageSize < 1`, or `pageSize > 100` returns `400 Bad Request` (`VALIDATION_ERROR`).
  - Filters: `search`, `isActive` (`null`=All, `true`=Active, `false`=Inactive), `customerId`.
  - Returns `PagedCyclesResponse`: `{ items, totalCount, page, pageSize }` inside a `RepeatableRead` snapshot.
  - Note: `GET /api/misc/customers/{id}/cycles` remains active-only for form lookups; customer detail uses `GET /api/cycles?customerId={id}&paged=true` for full authorized bicycle history.

### 2.4 `GET /api/misc/customers`
- **Source:** `Cycle App/Cycle App/Features/Misc/GetCustomers/GetCustomersEndpoint.cs`
- **Auth:** `Admin`, `Employee`, `Technician`.
- **Legacy Behavior (no `search` query param and no `limit` param):** Returns full active non-deleted `List<Response>` array for existing consumers.
- **Opt-In Bounded Typeahead (`search` query param present or `limit` provided):**
  - Default `limit=50`, max `100` (`1..100`, invalid `limit` -> `400 Bad Request`).
  - Parameterized `ILIKE` on `Name`, `PhoneNumber`, `Email`, `CustomerCode` when `search` is non-whitespace.
  - Active-only (`IsActive = TRUE AND DeletedAt IS NULL`), deterministic order `ORDER BY Name ASC, Id ASC LIMIT @Limit`.

### 2.5 `GET /api/users/workload` (New)
- **Source:** `Cycle App/Cycle App/Features/Users/GetWorkload/GetUsersWorkloadEndpoint.cs`
- **Auth:** `Admin` only (Anonymous -> 401, Technician/Employee/Customer -> 403).
- **Response:** `List<UserWorkloadResponse>` (`[{ userId, activeJobs, completedJobs }]`).
- **Semantics:** All non-deleted `Users` (`u.DeletedAt IS NULL`, including pending/inactive and zero-job staff) via `LEFT JOIN Tickets t ON t.AssigneeId = u.Id AND t.DeletedAt IS NULL LEFT JOIN Statuses s ON s.Id = t.StatusId`. `activeJobs` = `s.IsTerminal = FALSE`; `completedJobs` = `s.Name = 'Completed'`; `Cancelled` excluded. Zero PII, zero `TokenVersion`, zero ticket payloads.
