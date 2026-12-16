# Phase 09.2 — Baseline & Acceptance Test Plan

## 1. Baseline Evidence & Deferred Capture Procedure
- **Preserved Measured Evidence (Phase 03.2C):** `/admin/login` (`1` POST), `/technicians` (`4` GETs), `/services/new` (`6` GETs).
- **Deferred Isolated Runtime Capture (Before 09.3 Edits):**
  - Port `5277` is bound to external `NeonProduction` (never touch). Before executing Phase 09.3 backend changes, run an isolated `Testing` backend on `127.0.0.1:5288` against `cycle_maintenance_test` (with `>100` synthetic tickets across all 9 statuses, zero-job staff, multi-center users, and IST midnight boundary timestamps) and record transferred/decoded bytes, timings, and `EXPLAIN (ANALYZE, BUFFERS)` for read-only `GET` queries.

## 2. Mandatory Acceptance Test Cases (Phases 09.3–09.5)
1. **>100 Tickets Pagination & Status Reconciliation:** Seed `125` tickets across all 9 statuses (`New`..`Cancelled`); verify `OpenQueue + Completed + Cancelled == TotalTickets == 125`, `GET /api/tickets?page=1&pageSize=20` returns `20` items + `totalCount = 125` + faceted `statusCounts`.
2. **IST Timezone Boundaries (`Asia/Kolkata`):** Ticket created at `18:35 UTC` (`00:05 IST` next day) falls into **next IST day** bucket; `18:25 UTC` (`23:55 IST`) falls into **current IST day** bucket; empty days zero-filled.
3. **Role Scoping & PII Masking:** Non-Admin callers on `GET /api/tickets?assigneeId={other}` cannot escalate to see another technician's tickets; `GET /api/dashboard/tickets` masks `ContactPhone`/`ContactEmail` for non-Admin callers.
4. **Technician Workload (`GET /api/users/workload`):** Includes zero-job staff (`0/0`), excludes soft-deleted tickets (`DeletedAt IS NOT NULL`), and never returns ticket payloads or `TokenVersion`.
5. **Frontend Cache & Debounce:** Logout clears `MiscService` lookup caches; search input debounces (`300ms`) and cancels stale HTTP requests; mutations refresh only affected lists/summaries.
6. **Zero Regression Gate:** Full backend `dotnet test` + frontend `npm test -- --watch=false`, `npx tsc --noEmit`, `npm run build` pass with `0` errors.
