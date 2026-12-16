# Phase 09.1 — Page-Wise Dashboard & Layout Design Draft

*(All wireframe numbers below are **fictional sample values** for layout review.)*

## 1. Main Workshop Dashboard (`/`, `/dashboard` — Admin)
- **Current Issue:** Renders 4 client-computed `StatsWidget` KPI cards **plus** a 4-card `dashboardSummary()` strip (8 cards total, overlapping metrics), and downloads full `/api/tickets` + `/api/misc/customers` + unused `/api/misc/statuses` & `/api/misc/priorities`.
- **Proposed Unified Layout (Desktop):**
```text
+-----------------------------------------------------------------------+
| Workshop Operations Dashboard             [Refresh]  [+ Add Service]  |
+------------------+------------------+----------------+----------------+
| Total Tickets    | Open Queue       | Completed      | Fleet & Clients|
| 148              | 23 (New:6/Prog:9)| 118            | 64 Cust / 92 Cy|
+------------------+------------------+----------------+----------------+
| 7-Day Service Activity (Server Trend)  | Intake Queue (New/Assigned)  |
| [Bar/Line Chart: Created vs Completed] | #TKT-1042  Trek Marlin (New) |
|                                        | #TKT-1041  Giant Escape(Asg) |
+----------------------------------------+------------------------------+
| Recent Service Tickets (Top 10 via GET /api/dashboard/tickets)        |
| #ID | Customer | Bicycle | Technician | Priority | Status | Action    |
+-----------------------------------------------------------------------+
```
- **Decision Each Card Supports:**
  - *Open Queue (New/Assigned/In Progress):* Identifies intake backlog and unassigned bottlenecks; drills down to `/services?status=...`.
  - *Completed:* Tracks workshop throughput; drills down to `/service-history`.
  - *Fleet & Clients:* Tracks active customer/bicycle base (`M-CUST-ACT`, `M-CYC-ACT`).
  - *7-Day Activity Chart:* Compares daily intake vs completion velocity.
  - *Recent Service Tickets:* Immediate triage without loading full ticket table.

## 2. Services Management (`/services`)
- **Proposed Top Strip (4 compact status pills from server metadata):** `All (148)` | `New (6)` | `Assigned (8)` | `In Progress (9)` | `Completed (118)` | `Cancelled (7)`.
- **Table:** Server-paginated (`20/page`), filters (`Status`, `Priority`, `Technician`, `Search`).

## 3. Technicians & Staff (`/technicians` — Admin)
- **Proposed Top Strip (4 accurate lifecycle/workload cards):**
  - `Total Non-Deleted Staff: 12` | `Active Staff: 9` | `Pending Activation: 2` | `Inactive: 1` *(replaces ambiguous `Available Staff` calculation that subtracted all busy tickets from total users)*.
- **Table:** Existing `All | Active | Inactive | Pending Activation` filter + per-tech `Active Jobs` & `Completed` from lightweight workload aggregate.

## 4. Customers (`/customers`) & Bicycles (`/bicycles`)
- **Customers:** Compact header count (`Showing 25 of 64 active/inactive customers`) + server-paginated table with `All / Active / Inactive` filter + Search.
- **Bicycles:** Compact header count (`Showing 25 of 92 bicycles`) + server-paginated table with `All / Active / Inactive` filter + Search.

## 5. Forms & Detail Pages (`/services/new`, `/services/:id/edit`, `/customers/:id`, `/bicycles/:id`, `/technicians/:id`)
- **No dashboard KPI cards needed** on create/edit forms or detail profiles; detail pages display scoped entity info + scoped child lists (cycles, tickets, service history) directly.
