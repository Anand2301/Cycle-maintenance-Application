# Phase 09.2 — Metric Dictionary & Date Filter Semantics

## 1. Timezone & Date Preset Semantics (`Asia/Kolkata`, UTC+05:30)
All period metrics convert local IST (`Asia/Kolkata`) calendar boundaries to UTC instants using half-open intervals `[startUtc, endUtc)`:
- **Today:** `[today 00:00:00 IST, tomorrow 00:00:00 IST)`
- **Last 7 Days (default):** `[today - 6 days 00:00:00 IST, tomorrow 00:00:00 IST)` (7 local calendar days including today; zero-fill empty buckets)
- **This Month:** `[1st of current IST month 00:00:00 IST, tomorrow 00:00:00 IST)`
- **Custom Range:** `[fromDate 00:00:00 IST, (toDate + 1 day) 00:00:00 IST)`; validate `fromDate <= toDate` and max span `90` days (daily buckets) or `366` days (weekly/monthly buckets).

## 2. Canonical Metric Dictionary

| Metric ID | Label | Grain & SQL Predicate (`DeletedAt IS NULL`) | Statuses & Reconciliation | Scope & Date Behavior |
|---|---|---|---|---|
| `M-TKT-TOTAL` | Total Tickets | `COUNT(DISTINCT t.Id) FROM Tickets t WHERE t.DeletedAt IS NULL` | All 9 canonical statuses; `OpenQueue + Completed + Cancelled == TotalTickets` | Admin: all; Tech: `AssigneeId = @UserId`. Snapshot (lifetime). |
| `M-TKT-OPEN` | Open Queue | `COUNT(*) FILTER (WHERE s.IsTerminal = FALSE)` | Covers all 7 non-terminal statuses: `New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`, `Delivered` | Same role scope. Snapshot (point-in-time). |
| `M-TKT-COMP` | Completed Tickets | `COUNT(*) FILTER (WHERE s.Name = 'Completed')` | Terminal `Completed` (`IsTerminal=TRUE`) | Same role scope. Snapshot (or period if filtered). |
| `M-TKT-7D` | Service Activity Trend | Created: `GROUP BY (t.CreatedAt AT TIME ZONE 'Asia/Kolkata')::date`; Completed: `GROUP BY (t.CompletedAt AT TIME ZONE 'Asia/Kolkata')::date` (`WHERE t.CompletedAt IS NOT NULL`) | Zero-filled daily series across `[startUtc, endUtc)` | Period-scoped (`Today`, `Last 7 days`, `This month`, `Custom`). |
| `M-CUST-ACT` | Active Customers | `COUNT(*) FROM CustomerProfiles WHERE IsActive = TRUE AND DeletedAt IS NULL` | Active non-deleted | Global (authorized staff). Snapshot. |
| `M-CYC-ACT` | Active Bicycles | `COUNT(*) FROM Cycles WHERE IsActive = TRUE AND DeletedAt IS NULL` | Active non-deleted | Global (authorized staff). Snapshot. |
| `M-STAFF-LIFE` | Staff Lifecycle Counts | `Active`: `IsActive=TRUE`; `Pending`: `NOT IsActive AND TokenVersion=1`; `Inactive`: `NOT IsActive AND TokenVersion>=2` (`DeletedAt IS NULL`) | Never exposes `TokenVersion` | Admin-only. Snapshot. |
| `M-TECH-ELIG` | Eligible Technicians | `u.IsActive=TRUE AND u.DeletedAt IS NULL` + active `Employee`/`Technician` role + active `ServiceCenters` | Authoritative `/api/misc/users` | Service-center & role scoped. Snapshot. |
| `M-TECH-LOAD` | Technician Workload | `ActiveJobs`: `COUNT(*) FILTER (WHERE s.IsTerminal = FALSE)`; `CompletedJobs`: `COUNT(*) FILTER (WHERE s.Name = 'Completed')` grouped by `t.AssigneeId` | Includes zero-job eligible staff via `LEFT JOIN`; excludes `t.DeletedAt IS NULL` | Admin-only (`/api/users/workload`). Snapshot. |
