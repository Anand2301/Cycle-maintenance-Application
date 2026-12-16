# Phase 09.3A — Acceptance Criteria to Test Mapping

## 1. Mapping Against `Phase093ConsolidationAndSqlTests.cs`

| Requirement / Acceptance Criterion | Automated Test (`Phase093ConsolidationAndSqlTests.cs`) | Controlled `5436` Verification | Status / Notes |
|---|---|---|---|
| `GET /api/dashboard/summary` Auth (401 Anon, 403 Customer) | `DashboardSummary_ReconcilesAllNineStatuses_...` | Verified via `DashboardAndMiscTests` + `09.3` | **Covered** |
| All 9 canonical statuses reconciled (`Total = Open + Completed + Cancelled`, `Unexpected = 0`) | `DashboardSummary_ReconcilesAllNineStatuses_...` | `verify_p093a_contracts.py` (`150 = 100 + 40 + 10`) | **Covered** |
| Presets `7d`, `today`, `custom`, 90/91-day & invalid bounds validation | `DashboardSummary_ReconcilesAllNineStatuses_...` | `measure_p093a_api.py` | **Covered** (`preset=month` not in xUnit) |
| `Asia/Kolkata` boundaries (`18:25 UTC` vs `18:35 UTC`), completion outside created window, zero-fill | `DashboardSummary_ReconcilesAllNineStatuses_...` | Seeded in `5436` | **Covered** |
| `intakeQueue` oldest-first `New`/`Assigned`, max 10, PII masked for Tech | `DashboardSummary_ReconcilesAllNineStatuses_...` (2 items) | `verify_p093a_contracts.py` (10 of >10 items, sorted) | **Covered** (`>10` & zero-queue gap in xUnit) |
| `GET /api/tickets` legacy array vs `paged=true` (`pageSize=20`, max `100`, 400 validation) | `TicketsEndpoint_SupportsLegacyAndPagedOptIn_...` | `verify_p093a_contracts.py` (`100` legacy, `20` paged) | **Covered** |
| `GET /api/tickets` faceted `statusCounts` (9 statuses, excludes `statusId`, `totalCount` includes `statusId`) | `TicketsEndpoint_SupportsLegacyAndPagedOptIn_...` | `verify_p093a_contracts.py` (sum = `150`) | **Covered** |
| `GET /api/tickets` non-Admin locked to caller, `assigneeId != caller` -> 403 | `TicketsEndpoint_SupportsLegacyAndPagedOptIn_...` | `verify_p093a_contracts.py` | **Covered** |
| `GET /api/tickets` `customerId`, `cycleId`, `priorityId`, `serviceCenterId`, `search`, `sortBy` | *Not asserted in xUnit* | `customerId` & `cycleId` verified on `5436` | **Gap in xUnit** |
| `GET /api/cycles` legacy array vs `paged=true` (`pageSize=20`, 400 validation) | `CyclesEndpoint_SupportsLegacyAndPagedOptIn_WithFilters` | `verify_p093a_contracts.py` (`55` legacy, `20` paged) | **Covered** |
| `GET /api/cycles` `isActive`, `search`, `customerId`, soft-deleted exclusion, empty page | *Not asserted in xUnit* | `isActive=false` (`5` items) verified on `5436` | **Gap in xUnit** |
| `GET /api/misc/customers` legacy no-param + bounded `search`/`limit` + 400 validation | `MiscCustomers_PreservesLegacyFullArray_AndSupportsBoundedTypeahead` | `verify_p093a_contracts.py` (`25` legacy, `10` bounded) | **Partial** (no-param, `%`/`_`, deleted covered in `DashboardAndMiscTests` only) |
| `GET /api/users/workload` Admin-only (401/403), zero-job & pending/inactive, no `TokenVersion`/PII | `UsersWorkload_AdminOnly_IncludesZeroJobAndPendingInactive_ExcludesDeleted` | `verify_p093a_contracts.py` (`16` rows, `0/0` verified) | **Covered** |
| `GET /api/users/workload` deleted staff/ticket exclusion, `Cancelled` exclusion, all 7 non-terminal statuses | *Not asserted in xUnit* | `deleted_staff_id` excluded on `5436` | **Gap in xUnit** |

## 2. Summary of Missing Assertions & Security Coverage Gaps
1. **Filter & Sort Coverage:** `Phase093ConsolidationAndSqlTests.cs` does not explicitly assert `customerId`, `cycleId`, `priorityId`, `serviceCenterId`, `search`, `sortBy`/`sortDir` on `/api/tickets`, nor `isActive`/`search`/`customerId` on `/api/cycles`.
2. **Boundary & Edge Coverage:** `preset=month`, leap/month boundaries, `intakeQueue` with `>10` items / zero items, and `misc/customers` special-character escaping (`%`, `_`) are not explicitly tested in `Phase093ConsolidationAndSqlTests.cs`.
3. **Workload Deletion & Status Exclusion:** Explicit xUnit assertions that soft-deleted staff, soft-deleted tickets (`t.DeletedAt IS NOT NULL`), and `Cancelled` tickets are excluded from `activeJobs`/`completedJobs` are missing in `Phase093ConsolidationAndSqlTests.cs` (soft-deleted staff exclusion was verified on `5436`).
4. **Role Matrix:** `Customer` -> 403 on `/api/tickets`, `/api/cycles`, `/api/users/workload` and `Employee` -> 403 on `/api/users/workload` are enforced by `Roles(...)` attributes and verified for `Technician`, but `Customer` 403 on `/api/users/workload` is not explicitly asserted in `Phase093ConsolidationAndSqlTests.cs`.
