# Phase 09.1 — Backend API Endpoint & SQL Inventory

**Repository:** `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application` (`feature/phase-03-canonical-backend`, HEAD `b5aae4c`)  
**Runtime Registered Endpoints:** `47` (`45` FastEndpoints in `Features/` + `2` minimal endpoints in `Program.cs` such as `/health` and `/api/roles/public` or test/health).

## Endpoint Classification Summary
- **Used by Frontend:** `28` endpoints
- **Unused by Frontend (Available & Ready):** `10` endpoints (`GET /api/customers`, `GET /api/customers/{id}`, `GET /api/cycles/{id}`, `GET /api/misc/cycles`, `GET /api/dashboard/tickets`, `GET /api/tickets/assigned`, `GET /api/customers/{customerId}/service-history`, `GET /api/cycles/{cycleId}/service-history`, `GET /api/demo-requests`, `POST /api/demo-requests`)
- **Test/Utility Endpoints:** `4` (`/api/test`, `/api/test/authenticated`, `/api/test/database`, `/api/test/password-hash`)

## Key Endpoints, SQL Patterns & Pagination Audit

| Route | Method | Auth | Frontend Usage | Pagination / SQL Notes |
|---|---|---|---|---|
| `/api/auth/login`, `forgot-password`, `reset-password/{token}`, `activate`, `resend-activation` | `POST` | `AllowAnonymous` | Used | Parameterized Dapper + `FOR UPDATE` locks |
| `/api/dashboard/summary` | `GET` | `Admin, Employee, Technician` | Used (`ServiceDashboardComponent`) | **Aggregate SQL (`COUNT(*) FILTER`)**; returns Admin or Technician scoped counts (`1` round-trip per section) |
| `/api/dashboard/tickets` | `GET` | `Admin, Employee, Technician` | **UNUSED** | **Aggregate/Top-10 SQL (`LIMIT 10`)** with PII masking (`ContactPhone`/`ContactEmail` masked for non-Admin); built specifically for dashboard recent tickets! |
| `/api/tickets` | `GET` | `Admin, Employee, Technician` | Overused (called on 6 pages!) | Clamped `PageSize` max `100` (`default 100`), returns `List<Response>` **without `totalCount`**; causes silent truncation above 100 tickets for client-side counts |
| `/api/tickets/assigned` | `GET` | `Admin, Employee, Technician` | **UNUSED** | Filtered to current user's assigned tickets |
| `/api/tickets/{TicketId}` | `GET` | `Admin, Employee, Technician` | Used (`ServiceFormComponent` edit) | Single-ticket detail with joins |
| `/api/tickets`, `/api/tickets/{id}`, `/complete`, `/cancel` | `POST`/`PUT` | Role-scoped | Used | Transactional lifecycle + `ServiceHistory` snapshot |
| `/api/customers` | `GET` | `Admin, Employee, Technician` | **UNUSED** | **Server-side paginated (`PagedResult`, `COUNT(*)`, `LIMIT/OFFSET`, `search`, `isActive`)**; ignored in favor of `/api/misc/customers` |
| `/api/customers/{id}` | `GET` | `Admin, Employee, Technician` | **UNUSED** | Single-customer detail; ignored in favor of scanning `/api/misc/customers` |
| `/api/misc/customers` | `GET` | `Admin, Employee, Technician` | Overused (`CustomersList`, `CustomerDetail`, `Dashboard`, `ServicesList`, `ServiceForm`, `BicyclesList`) | Unpaginated active customer lookup (`Id, Name, PhoneNumber, Email`) |
| `/api/cycles` | `GET` | `Admin, Employee, Technician` | Used (`BicyclesListComponent`) | **Unpaginated** (`SELECT ... FROM Cycles c INNER JOIN CustomerProfiles cu ...`) |
| `/api/cycles/{CycleId}/service-info` | `GET` | `Admin, Employee, Technician` | Used (`BicycleDetailComponent`) | Single-bicycle service info |
| `/api/misc/customers/{CustomerId}/cycles` | `GET` | `Admin, Employee, Technician` | Used (`ServiceForm`, `CustomerDetail`) | Scoped active cycles for one customer |
| `/api/service-history` | `GET` | `Admin, Employee, Technician` | Used (`ServiceHistoryList`) | **Server-side paginated** (`page`, `pageSize`, `totalCount`, filters) |
| `/api/customers/{id}/service-history`, `/api/cycles/{id}/service-history` | `GET` | `Admin, Employee, Technician` | **UNUSED** | Server-paginated history per customer/cycle |
| `/api/users` | `GET` | `Admin` | Used (`TechniciansList`, `TechnicianDetail`) | Returns all non-deleted staff + roles/groups/serviceCenters + `IsPendingActivation` (`3` lookup queries, no N+1) |
| `/api/misc/users` | `GET` | `Admin, Employee, Technician` | Used (`Dashboard`, `ServicesList`, `ServiceForm`) | Returns active, role-eligible, service-center-assigned technicians only |
| `/api/misc/roles`, `groups`, `statuses`, `priorities` | `GET` | `Admin, Employee, Technician` | Used | Lightweight static reference lookups (currently re-fetched on every page entry/mutation) |
