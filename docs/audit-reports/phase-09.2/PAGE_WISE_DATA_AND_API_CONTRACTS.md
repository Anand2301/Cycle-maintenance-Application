# Phase 09.2 — Page-Wise Data & API Contracts

## 1. Endpoint Action Matrix
- **REUSE AS-IS:** `GET /api/dashboard/tickets`, `GET /api/customers`, `GET /api/customers/{id}`, `GET /api/customers/{id}/service-history`, `GET /api/cycles/{id}/service-info`, `GET /api/cycles/{id}/service-history`, `GET /api/service-history`, `GET /api/misc/users`, `GET /api/misc/customers/{id}/cycles`, `GET /api/misc/statuses`, `GET /api/misc/priorities`, `GET /api/misc/roles`, `GET /api/misc/groups`.
- **OPTIMIZE / EXTEND:**
  1. `GET /api/dashboard/summary`: Add optional `?preset=7d|today|month|custom&from=YYYY-MM-DD&to=YYYY-MM-DD`, add `openQueueTickets` (`s.IsTerminal = FALSE`) + `otherOpenTickets` so counts reconcile, and include `activity: [{ date, createdCount, completedCount }]` (IST).
  2. `GET /api/tickets`: Return `PagedTicketsResponse { items, totalCount, statusCounts, page, pageSize }` with default `pageSize=20` (max `100`), stable sort `ORDER BY ... , t.Id ASC`, and optional `customerId`, `cycleId`, `assigneeId` filters (non-Admin callers remain strictly locked to `t.AssigneeId = @CurrentUserId`). `statusCounts` computes faceted counts across the full authorized dataset matching all filters *except* `statusId`.
  3. `GET /api/cycles`: Return `PagedCyclesResponse { items, totalCount, page, pageSize }` with default `pageSize=20` (max `100`), `search`, `isActive`, `customerId`.
  4. `GET /api/misc/customers`: Add optional `search` + `limit` (default `50`, max `100`) for bounded typeahead lookups.
- **CREATE (Justified Minimal Addition):**
  - `GET /api/users/workload` (**Admin-only**): Returns `List<UserWorkloadDto> { userId, activeJobs, completedJobs }` via single grouped SQL query (`SELECT u.Id AS UserId, COUNT(t.Id) FILTER (WHERE s.IsTerminal = FALSE) AS ActiveJobs, COUNT(t.Id) FILTER (WHERE s.Name = 'Completed') AS CompletedJobs FROM Users u LEFT JOIN Tickets t ON t.AssigneeId = u.Id AND t.DeletedAt IS NULL LEFT JOIN Statuses s ON s.Id = t.StatusId WHERE u.DeletedAt IS NULL GROUP BY u.Id`).
  - *Rejected alternative:* Embedding ticket counts into `GET /api/users` couples user directory queries to `Tickets` scans; a dedicated lightweight `/api/users/workload` endpoint keeps `GET /api/users` fast and allows independent refresh.

## 2. Sample Response Contracts (Target)

### `GET /api/tickets?page=1&pageSize=20`
```json
{
  "items": [ { "id": "...", "status": "In Progress", "priority": "High" } ],
  "totalCount": 148,
  "statusCounts": { "New": 6, "Assigned": 8, "In Progress": 9, "Completed": 118, "Cancelled": 7 },
  "page": 1,
  "pageSize": 20
}
```

### `GET /api/users/workload`
```json
[
  { "userId": "91d9f00b-e8bb-4d5f-ad78-d4b70fee0d24", "activeJobs": 3, "completedJobs": 14 }
]
```
