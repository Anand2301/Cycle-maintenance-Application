# Phase 09.4 — Preflight & Consumer Migration Map

## 1. Execution Gate & Repository Verification
- **Backend:** `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application`, branch `feature/phase-03-canonical-backend`, verified commit `640db4f` (`feat(phase-09.3): consolidate dashboard, paged tickets/cycles, bounded customer lookup, and staff workload APIs`), clean working tree. Zero backend source edits performed.
- **Frontend:** `/Users/shyamsv/Desktop/cycle`, branch `resetpassword`, baseline HEAD `186ef06` (dirty only with Phase 09.4 changes; no commits or pushes executed).

## 2. Route & Consumer Migration Map (32 Route Entries / 20 Unique Routed Components)
| Route(s) | Component | Action | Target Endpoints |
|---|---|---|---|
| `/`, `/admin`, `/dashboard` | `ServiceDashboardComponent` | **Migrated** | `GET /api/dashboard/summary?preset=7d` + `GET /api/dashboard/tickets` (removed `StatsWidget`, `TicketService.getTickets()`, `MiscService`) |
| `/services` (`/service-jobs` redirect) | `ServicesListComponent` | **Migrated** | `GET /api/tickets?paged=true&page=1&pageSize=20` + cached `statuses`, `priorities`, `misc/users` |
| `/services/new`, `/services/create`, `/services/:id/edit`, `/services/edit/:id` | `ServiceFormComponent` | **Migrated** | Cached `statuses`, `priorities`, `misc/users`; lazy debounced `GET /api/misc/customers?search=...&limit=50`; `GET /api/misc/customers/{id}/cycles`; `GET /api/tickets/{id}` + `GET /api/customers/{id}` on edit |
| `/customers` | `CustomersListComponent` | **Migrated** | `GET /api/customers?page=1&pageSize=20` (`search`, `isActive`) |
| `/customers/:id` | `CustomerDetailComponent` | **Migrated** | `GET /api/customers/{id}`, `GET /api/cycles?customerId={id}&paged=true&pageSize=20`, `GET /api/tickets?customerId={id}&paged=true&pageSize=20`, lazy `GET /api/customers/{id}/service-history?pageSize=20` |
| `/bicycles` | `BicyclesListComponent` | **Migrated** | `GET /api/cycles?paged=true&page=1&pageSize=20` (`search`, `isActive`); lazy bounded `misc/customers` on modal open |
| `/bicycles/:id` | `BicycleDetailComponent` | **Migrated** | `GET /api/cycles/{id}/service-info`, `GET /api/tickets?cycleId={id}&paged=true&pageSize=20`, lazy `GET /api/cycles/{id}/service-history?pageSize=20` |
| `/technicians` | `TechniciansListComponent` | **Migrated** | `GET /api/users`, `GET /api/users/workload`, cached `roles`/`groups` |
| `/technicians/:id` | `TechnicianDetailComponent` | **Migrated** | Cached `GET /api/users`, `GET /api/tickets?assigneeId={id}&paged=true&pageSize=20` |
| `/service-history` | `ServiceHistoryListComponent` | **Reused** | `GET /api/service-history?page=1&pageSize=20&sortDirection=desc` |
| `/admin/login`, `/auth/login`, `/forgot-password`, `/resetpassword*`, `/activate*`, `/auth/access`, `/auth/error`, `/notfound`, `/pages/*`, `/documentation`, `/crud`, `/empty` | Auth & Template Pages | **Preserved** | Unchanged (`StatsWidget` kept in `pages/dashboard/dashboard.ts` demo only) |

## 3. Legacy Transition Compatibility
- Legacy methods `TicketService.getTickets()`, `CycleService.getCycles()`, and `MiscService.getCustomers()` remain intact in services for transition safety and existing unit specs; zero migrated business pages call unbounded lists.
