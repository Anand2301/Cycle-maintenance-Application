# Phase 09.5 — Backend Acceptance Test Mapping

## 1. Phase 09.5C xUnit Closure (`Phase093ConsolidationAndSqlTests.cs`)
Added 5 deterministic integration tests (total suite: **`108/108` passing** on isolated `127.0.0.1:5436`):

| Acceptance Area | New / Existing xUnit Test | Key Assertions |
|---|---|---|
| Dashboard (`preset=month`, `7d`, `today`, `custom`, IST, `intakeQueue`) | `DashboardSummary_ReconcilesAllNineStatuses_IstBoundaries_Presets_And_IntakeQueue` + `DashboardSummary_CoversMonthPreset_IntakeQueueMax10TieBreak_And_RoleAuth` | 401 anon, 403 Customer, Employee `assignedTickets == totalTickets`, `preset=month`, `<=10` `New`/`Assigned` oldest-first, IST `18:25`/`18:35 UTC` |
| Tickets (`paged=true`, facets, filters, sorting, paging, deleted exclusion, auth) | `TicketsEndpoint_SupportsLegacyAndPagedOptIn_Facets_And_RoleScoping` + `TicketsEndpoint_CoversAllFilters_Sorting_DeletedExclusion_StablePaging_And_RoleAuth` | 401 anon, 403 Customer, 403 cross-assignee Tech, combined `customerId`+`cycleId`+`assigneeId`+`priorityId`+`serviceCenterId`+`search`+`sortBy`/`sortDirection`, `DeletedAt` exclusion, disjoint `page=1`/`page=2` |
| Cycles (`isActive` true/false/omitted, search, customer, deleted, empty page) | `CyclesEndpoint_SupportsLegacyAndPagedOptIn_WithFilters` + `CyclesEndpoint_CoversIsActiveTrueFalseOmitted_Search_Customer_DeletedExclusion_And_EmptyPage` | Raw array legacy, `isActive=true`/`false`/omitted, `search`, `customerId`, soft-deleted exclusion, `page=99` empty |
| Customer Lookup (`misc/customers`) | `MiscCustomers_PreservesLegacyFullArray_AndSupportsBoundedTypeahead` + `MiscCustomers_CoversLegacyUnbounded_SpecialCharEscaping_InactiveDeletedExclusion_And_Auth` | 401 anon, 403 Customer, legacy unbounded, `limit=50`/`max=100`/400 validation, inactive & deleted exclusion |
| Staff Workload (`users/workload`) | `UsersWorkload_AdminOnly_IncludesZeroJobAndPendingInactive_ExcludesDeleted` + `UsersWorkload_ExcludesDeletedUsersDeletedTicketsAndCancelled_And_EnforcesRoleMatrix` | 401 anon, 403 Customer/Employee/Technician, zero-job & pending/inactive included, soft-deleted staff/tickets & `Cancelled` excluded, no `tokenVersion` |

## 2. Disclosed Backend Finding (No Silent Production Edit)
- **`GetCustomersEndpoint.cs` `%`/`_` Wildcard Escaping:** `GET /api/misc/customers?search=%25` currently wraps `req.Search` as `$"%{req.Search.Trim()}%"` without escaping literal `%` / `_` with `ESCAPE '\'`. Documented for separate operator approval before modifying production backend code.
