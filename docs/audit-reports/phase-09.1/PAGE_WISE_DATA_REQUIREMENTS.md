# Phase 09.1 — Page-Wise Data Requirements & Metric Definitions

## 1. Metric Dictionary (Server-Authoritative Definitions)

| Metric ID | Label | Formula & Status Codes | Scope & Soft-Delete Rule | Point-in-Time vs Period |
|---|---|---|---|---|
| `M-TKT-TOTAL` | Total Tickets | `COUNT(*) FROM Tickets WHERE DeletedAt IS NULL` | Global (Admin) or Assigned (`AssigneeId = @UserId`) | Point-in-time |
| `M-TKT-OPEN` | Open / Pending Services | `COUNT(*) FILTER (WHERE s.Name IN ('New', 'Assigned', 'In Progress'))` | Same as above; excludes `Completed`, `Cancelled` | Point-in-time |
| `M-TKT-COMP` | Completed Tickets | `COUNT(*) FILTER (WHERE s.Name = 'Completed')` | Same as above | Point-in-time |
| `M-TKT-7D` | 7-Day Activity Trend | `GROUP BY DATE(CreatedAt AT TIME ZONE @Tz)` / `DATE(CompletedAt AT TIME ZONE @Tz)` for last 7 local days | `DeletedAt IS NULL`; timezone explicit (default workshop TZ) | Period (7-day window) |
| `M-CUST-ACT` | Active Customers | `COUNT(*) FROM CustomerProfiles WHERE IsActive = TRUE AND DeletedAt IS NULL` | Global | Point-in-time |
| `M-CYC-ACT` | Active Bicycles | `COUNT(*) FROM Cycles WHERE IsActive = TRUE AND DeletedAt IS NULL` | Global | Point-in-time |
| `M-STAFF-LIFE` | Staff Lifecycle Counts | `Active`: `IsActive=TRUE AND DeletedAt IS NULL`; `Admin Inactive`: `IsActive=FALSE AND DeletedAt IS NULL AND TokenVersion>=2`; `Pending`: `IsActive=FALSE AND DeletedAt IS NULL AND TokenVersion=1` | Non-deleted staff (`Admin` only) | Point-in-time |
| `M-TECH-ELIG` | Eligible Assignable Technicians | Active (`IsActive=TRUE, DeletedAt IS NULL`), `Employee`/`Technician` role, active `ServiceCenters` membership | Service-centre scoped | Point-in-time |
| `M-TECH-LOAD` | Technician Workload | `ActiveJobs`: `s.Name IN ('New','Assigned','In Progress')` per `AssigneeId`; `CompletedJobs`: `s.Name = 'Completed'` per `AssigneeId` | `t.DeletedAt IS NULL` | Point-in-time |

## 2. Page-Wise Requirements & Open Decisions
- **Workshop Dashboard (`/`, `/dashboard`):** Needs server-computed `summary` (`M-TKT-*`, `M-CUST-ACT`, `M-CYC-ACT`), top-10 recent tickets (`GET /api/dashboard/tickets`), and 7-day activity trend. **Remove duplicate `StatsWidget` client-side cards** (already covered by `dashboardSummary` strip).
- **Services List (`/services`):** Needs paginated tickets (`page`, `pageSize`, `totalCount`, filters) + status counts + cached reference lookups (`statuses`, `priorities`, `eligible technicians`, `customers` on demand).
- **Service Form (`/services/new`, `/services/:id/edit`):** Needs `statuses`, `priorities`, `eligible technicians`, `customers` (searchable/on-demand), `customer/{id}/cycles` on customer select, and `tickets/{id}` on edit. No dashboard cards needed.
- **Customers List (`/customers`):** Needs server-paginated `GET /api/customers` (`isActive` filter + search + `totalCount`).
- **Bicycles List (`/bicycles`):** Needs paginated `GET /api/cycles` (`totalCount`, search, `isActive`).
- **Technicians List (`/technicians`):** Needs `GET /api/users` + lightweight per-technician workload summary (`ActiveJobs`, `CompletedJobs`) without downloading 100 full ticket payloads.
- **Detail Pages (`/customers/:id`, `/bicycles/:id`, `/technicians/:id`):** Need scoped entity detail + scoped bicycles/tickets/service-history without downloading all tickets.
- **Open Business Decisions (for Phase 09.2 Approval):**
  1. Confirm default workshop timezone for 7-day dashboard activity chart (`Asia/Kolkata` vs UTC).
  2. Confirm whether `Dashboard` should drop the redundant `StatsWidget` cards in favor of one unified 4-card KPI row + status breakdown strip.
  3. Confirm whether `ServiceTickets` pagination should default to `pageSize = 20` on `/services`.
