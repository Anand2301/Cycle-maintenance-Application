# Cycle Maintenance Platform — Database Schema Revision 6.3.1 Changelog
**Document Version:** Revision 6.3.1 (Phase 1 Final — Focused Review Corrections)  
**Date:** November 2026  
**Status:** Complete & Validated — Ready for Final Approval  
**Target Engines:** PostgreSQL 15.20 & PostgreSQL 16.16 (Disposable Local Clusters) / Neon PostgreSQL (Production Target)

---

## 1. Executive Summary

**Revision 6.3.1** is a focused correction release for the Cycle Maintenance Platform PostgreSQL database proposal. Building directly upon **Revision 6.3**, it resolves the essential defects, synchronization gaps, testing deficiencies, and documentation inconsistencies identified during architectural and safety reviews.

This release does **NOT** alter the agreed Phase 1 scope, redesign table structures, or introduce breaking changes to existing client applications. All modifications are targeted, surgical, and backward-compatible.

### Summary of Key Corrections
1. **PostgreSQL Test Harness Cleanup Safety Hardening (Critical):**
   - Re-engineered `postgresql_test_harness.py` to check `pg_ctl stop` return codes.
   - Verified PostgreSQL is actually stopped using `pg_ctl status` and process/PID liveness checks.
   - Ensured cluster data directories are deleted only after successful shutdown verification.
   - If shutdown fails or the server remains running, cleanup is strictly refused and data directories are left completely untouched.
   - Applied identical safety protections to parent temporary directory cleanup (`cleanup_base_temp_dir()`), scanning all subdirectories for active server processes prior to deletion.
   - Preserved ownership markers (`.disposable_test_cluster_marker`) and path containment checks to ensure deletion can never escape the harness-created temporary workspace.
   - Implemented 5 automated safety unit tests proving that successful shutdown permits cleanup, failed stop prevents cleanup, running server prevents cleanup, unmarked directories are never deleted, and cleanup cannot escape the temporary workspace.
2. **Backend Endpoint Documentation Harmonization:**
   - **Technician Update:** Fully documented `PUT /api/technicians/{id}` across the endpoint matrix, detailed specifications, and implementation action plan, defining request parameters, JSON body, responses, RBAC authorization, validation rules, and atomic execution against the `Technicians` updatable view.
   - **Appointment Listing:** Fully defined `GET /api/appointments` across the endpoint matrix, detailed specifications, and implementation action plan, supporting query filtering by service centre, appointment date, booking status, ticket linkage, and pagination.
   - **Bicycle Listing:** Harmonized route to `GET /api/bicycles` across all documentation sections, resolving previous route discrepancies and supporting both customer-specific filtering and general fleet search.
   - **Clear Boundary Distinction:** Clearly separated existing backend endpoints currently in `Cycle App/` from new Phase 1 endpoints requiring backend implementation.
3. **Appointment Date/Time Synchronization Fix (`trg_appointments_sync_datetime`):**
   - Replaced flawed NULL-only synchronization trigger with a comprehensive trigger covering both `INSERT` and `UPDATE` operations across date, time, and timestamp columns.
   - Supports rescheduling date, time, or timestamp without producing stale values.
   - Defined clear source-of-truth precedence rules: on conflicting input, local wall-clock date and time take precedence.
4. **Service Center Timezone-Aware Scheduling:**
   - Converted appointment bookings using the relevant service centre's configured IANA timezone (`ServiceCenters.TimeZone`, default: `'Asia/Kolkata'`), eliminating hardcoded UTC shifts and preserving the customer's intended local booking slot across regional workshops (e.g. `Asia/Kolkata` and `America/New_York`).
5. **Concurrent Duplicate Ticket Prevention & Concurrency Handling:**
   - Enforced database serialization via unique constraint `uq_tickets_appointment`.
   - Verified via multi-threaded race condition tests (using `threading.Barrier`) that concurrent ticket creation requests result in exactly one successful ticket and one serialized conflict (`UniqueViolation` / HTTP 409 Conflict).
6. **SQL Comment and Metadata Alignment:**
   - Corrected outdated comments, including a stale footer referencing Revision 6.1, ensuring 100% metadata consistency throughout the 3,280-line DDL script.

---

## 2. Detailed Breakdown of Changes

### 2.1. Test Harness Cleanup Safety Hardening

#### The Problem in Previous Harnesses
Previous Python test scripts called `pg_ctl stop` without checking its return code or verifying that postmaster processes had actually terminated before invoking `shutil.rmtree()`. If `pg_ctl stop` failed or hung, directories could be removed while processes were still running, or processes could be left orphaned.

#### The Solution in Revision 6.3.1
`postgresql_test_harness.py` implements a multi-layer verification protocol:
1. **Return Code Inspection:** Evaluates the exit code of `pg_ctl stop`. If non-zero, cleanup is refused and the data directory is left untouched.
2. **Process and PID Liveness Verification:**
   - Reads `postmaster.pid` if present and tests process existence via `os.kill(pid, 0)`.
   - Executes `pg_ctl status -D <dir>` to confirm server termination (exit code 3 or non-zero).
   - Verifies the removal of `postmaster.pid`.
3. **Safety Verification Function (`verify_cleanup_safety`):**
   - Enforces absolute path requirements.
   - Rejects protected system roots (`/`, `/tmp`, `/var`, `/etc`, `/usr`, `/opt`, `~`).
   - Verifies path containment strictly within `BASE_TEMP_DIR`.
   - Positively verifies the presence of `.disposable_test_cluster_marker`.
4. **Parent Directory Cleanup Protection:**
   - Prior to removing `BASE_TEMP_DIR`, `cleanup_base_temp_dir()` recursively checks all subdirectories for active PostgreSQL instances or living postmaster processes. If any process remains running, cleanup is refused.
5. **Automated Safety Unit Tests:**
   - Proved successful shutdown permits cleanup.
   - Proved failed `pg_ctl stop` prevents cleanup and preserves data directory.
   - Proved active server process prevents cleanup and preserves directory.
   - Proved unmarked directories are never deleted.
   - Proved cleanup operations cannot escape the temporary workspace.

---

### 2.2. Backend Endpoint Documentation Harmonization

#### The Inconsistencies in Previous Revisions
- **Technician Update:** The endpoint matrix listed `PUT /api/technicians/{id}`, but Section 3.5 did not provide the detailed endpoint specification.
- **Appointment Listing:** The matrix listed `GET /api/appointments`, but the detailed specifications and action plan omitted it.
- **Bicycle Listing:** The matrix referenced `GET /api/bicycles`, while Section 3.2 specified `GET /api/customers/{customerId}/bicycles`.

#### The Harmonized Solution in Revision 6.3.1
All documentation files have been aligned:
- **`PUT /api/technicians/{id}`:** Fully specified with route, parameters, request body, responses, RBAC authorization (Admin only), validation rules, and atomic execution against the `Technicians` updatable view.
- **`GET /api/appointments`:** Fully specified with route, query parameters (`serviceCenterId`, `date`, `status`, `hasTicket`, pagination), response schemas, authorization rules, and projection from `AppointmentDashboardView`.
- **`GET /api/bicycles`:** Harmonized as the single standard listing endpoint accepting an optional `customerId` query parameter and search keyword, deprecating conflicting route references.
- **Action Plan Alignment:** Sprints 1, 2, and 3 now mirror all harmonized endpoints.

---

### 2.3. Appointment Date/Time Synchronization (`trg_appointments_sync_datetime`)

The trigger inspects `TG_OP` and detects column modifications using `IS DISTINCT FROM`:
- **On INSERT:**
  - Evaluates local `(AppointmentDate, AppointmentTime)` in `ServiceCenters.TimeZone` to compute `ScheduledAt`.
  - Derives `(AppointmentDate, AppointmentTime)` if only `ScheduledAt` is provided.
- **On UPDATE:**
  - If date or time is modified, `ScheduledAt` is recomputed in the centre's timezone.
  - If `ScheduledAt` is modified, local date and time are synchronized.
  - If conflicting values are supplied in the same statement, the local wall-clock date/time takes precedence.
  - If `ServiceCenterId` changes, `ScheduledAt` is recomputed in the new centre's timezone, preserving the customer's intended local booking slot.

---

### 2.4. Service Center Timezone Handling

- Dynamically resolves `ServiceCenters.TimeZone` (default: `'Asia/Kolkata'`).
- Validates timezone strings in PostgreSQL using block-scoped exception trapping.
- Formulas:
  $$\text{ScheduledAt} = (\text{AppointmentDate} + \text{AppointmentTime}) \text{ AT TIME ZONE } \text{TimeZone}$$
  $$\text{AppointmentDate} = (\text{ScheduledAt} \text{ AT TIME ZONE } \text{TimeZone})::\text{DATE}$$
  $$\text{AppointmentTime} = (\text{ScheduledAt} \text{ AT TIME ZONE } \text{TimeZone})::\text{TIME}$$

---

### 2.5. Dashboard Metrics Reconciliation & Test Consistency

#### The Anomaly in Previous Runs
Test 46 queried total active appointments (returning 3), Test 47 queried appointments with tickets (returning 2), and then an unlinked appointment `APT-NO-TICKET` was inserted before Test 48, which then queried appointments without tickets (returning 2). This produced $3 \neq 2 + 2$ in the logs because test state was mutated mid-suite.

#### The Reconciliation in Revision 6.3.1
1. **Pre-Seeded Stable Test State:** All test appointments are prepared and committed *before* metric calculation begins.
2. **Single-Snapshot Atomic Calculation:** The harness queries active, ticketed, unlinked, and soft-deleted counts atomically:
   $$\text{total\_active} = \text{with\_ticket} + \text{without\_ticket}$$
3. **Strict Soft-Delete Exclusion:** Confirmed that soft-deleted appointments (`DeletedAt IS NOT NULL`) are strictly excluded from active counts and from `AppointmentDashboardView`.
4. **Relational Consistency Invariant:** Verified that $4 = 2 + 2$ holds identically across both PostgreSQL 15 and PostgreSQL 16.

---

### 2.6. `AppointmentDashboardView` Column Verification & Query Alignment

#### DDL Column Verification
In `AppointmentDashboardView`, the appointment identifier is `AppointmentId` (not `Id`) and appointment booking status is `AppointmentStatus` (not `Status`). These names prevent column collisions with joined ticket columns (`TicketId`, `TicketNumber`, `TicketStatus`).

#### Query Alignment in Documentation & Test Harness
1. **Projection Aliases:** Documented `GET /api/appointments` queries now project `AppointmentId AS Id` and `AppointmentStatus AS Status` for C# Dapper DTO binding.
2. **Filter Predicates:** Filter clauses explicitly use the view's real column names: `AppointmentStatus = @Status` and `HasTicket = @HasTicket`.
3. **Automated Verification:** Added test in `postgresql_test_harness.py` executing the exact documented parameterized query against `AppointmentDashboardView`, confirming error-free execution.

---

## 3. Comparison Matrix: Revision 6.3 vs. Revision 6.3.1

| Dimension | Revision 6.3 (Previous) | Revision 6.3.1 (Current) | Status |
|---|---|---|---|
| **Harness Stop Safety** | Unchecked `pg_ctl stop`; unconditional `rmtree` | Checked stop exit code; dual PID/status shutdown verification before delete | **FIXED** |
| **Parent Directory Cleanup** | Unchecked delete of parent temp dir | Scans child dirs for active PostgreSQL instances; refuses delete if running | **FIXED** |
| **Harness Safety Self-Tests** | 3 tests (ownership/system paths) | 5 tests (successful shutdown, failed stop, running server, unmarked dir, escape prevention) | **FIXED** |
| **Technician Update Documentation** | Listed in matrix; omitted from detailed specs | Fully documented `PUT /api/technicians/{id}` with DTO, RBAC, SQL, validation | **FIXED** |
| **Appointment Listing Documentation** | Listed in matrix; omitted from specs & action plan | Fully documented `GET /api/appointments` with query filtering, pagination, RBAC | **FIXED** |
| **Bicycle Listing Route Consistency** | Conflicting routes (`/api/bicycles` vs `/api/customers/{id}/bicycles`) | Harmonized single route `GET /api/bicycles` with `customerId` filter | **FIXED** |
| **Appointment Date/Time Sync** | Only synchronized if field was `NULL` | Full `INSERT` & `UPDATE` synchronization across date, time, and timestamp | **FIXED** |
| **Appointment Timezone Handling** | Hardcoded `UTC` | Queries `ServiceCenters.TimeZone`; preserves local wall-clock time | **FIXED** |
| **Concurrent Ticket Creation** | Unique constraint present; untested | Automated 2-thread barrier race test; verified 1 success + 1 serialized conflict | **FIXED** |
| **Dashboard Metrics Reconciliation** | Mutated state mid-suite ($3 \ne 2 + 2$) | Pre-seeded state; asserted $\text{total} = \text{with} + \text{without}$ ($4 = 2 + 2$) | **FIXED** |
| **AppointmentDashboardView Column Alignment** | Assumed `Id` and `Status` existed in view | Aligned `AppointmentId AS Id`, `AppointmentStatus AS Status`, validated in harness | **FIXED** |
| **SQL Metadata & Comments** | Stale Revision 6.1 footer comment | 100% consistent Revision 6.3.1 headers, comments, and footer | **FIXED** |
