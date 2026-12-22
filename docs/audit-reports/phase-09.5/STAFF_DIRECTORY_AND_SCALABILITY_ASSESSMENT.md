# Phase 09.5 — Staff Directory & Scalability Assessment (Read-Only)

## 1. Current Contract Observation
- `GET /api/users` (`GetUserResponse.cs`) and `GET /api/users/workload` (`GetUsersWorkloadEndpoint.cs`) return all non-deleted `Users` rows (`DeletedAt IS NULL`), including `UserType = 'Customer'` accounts, and `GetUserResponse` does **not** expose `userType`.
- Frontend strictly follows the approved Phase 09.4 contract and does not infer `Staff` vs `Customer` from names or emails.

## 2. Synthetic Scalability Measurements (`cycle_maintenance_scale` on `5436`)
Measured JSON payload sizes and `EXPLAIN (ANALYZE, BUFFERS)` SQL execution across `100`, `1,000`, and `2,700` non-deleted users (`250` Staff + `2,450` Customer at `2,700`):

| User Count | All-Users Workload JSON (B) | Staff-Only (`250`) Workload JSON (B) | SQL Execution Time (ms) |
|---:|---:|---:|---:|
| `16` (09.3A snapshot) | `1,527` *(CDP wire)* | — | `0.163` |
| `100` | `15,942` | — | — |
| `1,000` | `160,944` | — | — |
| `2,700` | **`496,964`** | **`28,820`** (**-94.2%**) | **`0.920`** (`54` buffers) |

## 3. Classification & Separately Approvable Options
- **Release Blocker Classification:** **Non-blocking for Phase 09.5 local certification** (accurate counts, SQL `< 1 ms`, and `Admin`-only workload authorization enforced; `Customer` role accounts are excluded from `Technician`/`Employee` operational assignment by backend role/service-centre triggers).
- **Recommended Post-09.5 Options (Require Separate Operator Approval):**
  1. Add an opt-in query parameter `userType=Staff` (preserving default backward compatibility) or expose `userType` in `GetUserResponse.cs` + `UserWorkloadResponse`.
  2. Add opt-in `paged=true` support on `/api/users` and page-scoped `userIds` filtering on `/api/users/workload` if total user count exceeds `1,000+`.
