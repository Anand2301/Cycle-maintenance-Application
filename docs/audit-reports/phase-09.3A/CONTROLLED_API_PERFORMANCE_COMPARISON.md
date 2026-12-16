# Phase 09.3A — Controlled API Performance Comparison

## 1. Controlled Comparison Conditions
Both `b5aae4c` (`127.0.0.1:5289`) and Phase 09.3 (`127.0.0.1:5288`) were measured against the **exact same fresh disposable database (`127.0.0.1:5436`)** with identical caller tokens (`p093a_admin@example.com` and `p093a_tech1@example.com`) and 5 warm HTTP runs per endpoint (median ms reported).

## 2. Legacy vs Optimized Comparison (Identical Snapshot)
| Role | Endpoint | `b5aae4c` Bytes | `09.3` Bytes | Payload Delta | `b5aae4c` Med (ms) | `09.3` Med (ms) | Notes |
|---|---|---:|---:|---|---:|---:|---|
| Admin | `GET /api/dashboard/summary` | 195 | 6,646 | +6,451 B | 2.13 | 5.15 | Adds 9-status `openQueueTickets`, 7-day IST `activity`, 10-item `intakeQueue` |
| Tech | `GET /api/dashboard/summary` | 192 | 4,876 | +4,684 B | 0.91 | 2.96 | Preserves `assignedTickets = 43` (total), PII masked in `intakeQueue` |
| Admin | `GET /api/tickets` (legacy) | 98,697 | 98,697 | 0% | 6.94 | 7.34 | Exact legacy parity (100 items) |
| Admin | `GET /api/tickets?paged=true` | N/A | **19,841** | **-79.9%** | N/A | 6.76 | 20 items + `totalCount=150` + 9-status `statusCounts` |
| Tech | `GET /api/tickets?paged=true` | N/A | **20,051** | **-53.1%** vs legacy Tech (42,758 B) | N/A | 4.19 | 20 items + `totalCount=43` + caller-scoped facets |
| Admin | `GET /api/tickets?paged=true&customerId=...` | N/A | **6,202** | **-93.7%** vs legacy | N/A | 3.61 | 6 scoped items (replaces full 100-item download on `/customers/:id`) |
| Admin | `GET /api/tickets?paged=true&cycleId=...` | N/A | **3,231** | **-96.7%** vs legacy | N/A | 3.25 | 3 scoped items (replaces full 100-item download on `/bicycles/:id`) |
| Admin | `GET /api/cycles` (legacy) | 21,896 | 21,896 | 0% | 1.13 | 1.14 | Exact legacy parity (55 items) |
| Admin | `GET /api/cycles?paged=true` | N/A | **8,015** | **-63.4%** | N/A | 1.42 | 20 items + `totalCount=55` (scales to -98% on >1k rows) |
| Admin | `GET /api/misc/customers` (legacy) | 3,933 | 3,933 | 0% | 0.85 | 0.93 | Exact legacy parity (25 items) |
| Admin | `GET /api/misc/customers?search=P093A&limit=20` | N/A | **3,143** | **-20.1%** (scales to -99% on >1k rows) | N/A | 0.97 | Bounded 20 items |
| Admin | `GET /api/users/workload` | N/A | **1,335** | N/A | N/A | **1.09** | 16 non-deleted users (`0/0` preserved for zero-job/pending/inactive) |

## 3. Investigation of the `225,018`-Byte Workload Payload
- In Phase 09.3's shared `cycle_maintenance_test` (`5435`), `GET /api/users/workload` returned `225,018` bytes across **`2,711` non-deleted `Users` rows** (~83 bytes per `{userId, activeJobs, completedJobs}` JSON object).
- **Root cause of row count (`2,711`):**
  1. Repeated `dotnet test` runs in `5435` accumulated `~2,562` non-deleted `Staff` test accounts.
  2. `GET /api/users` (`GetUserEndpoint.cs`) queries `FROM Users WHERE DeletedAt IS NULL` without filtering `UserType = 'Staff'`, so `144` `UserType = 'Customer'` rows are also returned by `GET /api/users` (`1,102,354 B` on `5435`). `GET /api/users/workload` intentionally matched `GET /api/users` 1:1.
- **Metric Accuracy vs Payload Reduction:**
  - On `5436` (clean `16`-user snapshot), `/api/users/workload` is `1,335 B` (`1.09 ms`) vs `/api/tickets` `98,697 B` (**-98.6%**).
  - On `5435` (`2,711` accumulated users), `/api/users/workload` (`225,018 B`) is **larger** than `/api/tickets` (`102,575 B`) because `/api/tickets` is capped at `100` rows! Thus the primary benefit of `/api/users/workload` on large user tables is **authoritative server-side metric accuracy** across the entire non-deleted staff & ticket dataset (eliminating the bug where `/technicians` computed workload from only the newest 100 tickets), **not** guaranteed payload reduction when `users >> 100`.
