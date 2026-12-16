# Phase 09.5 — Performance Certification & Handoff

## 1. Unresolved Gaps & Carry-Forward Items for Phase 09.5
1. **Browser `PerformanceResourceTiming` Byte/Timing Capture:** `evaluate_script` timed out on a permission prompt during Phase 09.4 browser capture; Phase 09.5 should capture full HAR / `PerformanceResourceTiming` transferred bytes, decoded bytes, and p50/p95 timings across all 10 routes on the `5436` controlled snapshot.
2. **Remaining `NG0100` Polish:** Re-verify `/services` in browser (`priorityFilterOptions` signal fix applied post-capture) and convert `customerOptions` / `isLoadingCustomers` in `ServiceFormComponent` to `signal()`.
3. **Carried-Forward 09.3A Backend xUnit Gaps:** Add explicit xUnit tests in `Phase093ConsolidationAndSqlTests.cs` for `customerId`/`cycleId`/`priorityId`/`serviceCenterId`/`search`/`sortBy` on `/api/tickets`, `isActive`/`search`/`customerId` on `/api/cycles`, `preset=month`, `%`/`_` escaping in `/api/misc/customers`, and `Cancelled`/deleted exclusions in `/api/users/workload`.
4. **Staff Population Scalability:** Evaluate whether `GET /api/users` and `GET /api/users/workload` should filter `UserType = 'Staff'` (or paginate) in a future backend phase.
5. **Legacy Retirement:** Do NOT retire non-`paged=true` `/api/tickets`, `/api/cycles`, or unbounded `/api/misc/customers` until after Phase 09.5 certification and separate operator approval.

## 2. Reproducible Benchmark & Test Commands
- **Frontend:** `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false && npx tsc --noEmit && npm run build`
- **Backend:** `dotnet test "Cycle App.sln" --verbosity minimal`
- **Controlled DB (`5436`):** `cycle_maintenance_final_schema.sql` + `20261214_01..04` + `seed-test-secondary-service-center.sql` + controlled 150-ticket snapshot.
