# Cycle Maintenance Platform — Database Schema Revision 6.3.1 Changelog
**Document Version:** Revision 6.3.1 (Phase 1 Final — Focused Review Corrections)  
**Date:** November 2026  
**Status:** Complete & Validated — Ready for Final Approval  
**Target Engines:** PostgreSQL 15.20 & PostgreSQL 16.16 (Disposable Local Clusters) / Neon PostgreSQL (Production Target)

---

## 1. Executive Summary

**Revision 6.3.1** is a focused correction release for the Cycle Maintenance Platform PostgreSQL database proposal. Building directly upon **Revision 6.3**, it resolves the essential defects, synchronization gaps, and testing deficiencies identified during architectural and security review.

This release does **NOT** alter the agreed Phase 1 scope, redesign table structures, or introduce breaking changes to existing client applications. All modifications are targeted, surgical, and backward-compatible.

### Summary of Key Corrections
1. **Appointment Date/Time Synchronization Fix:** Replaced the flawed NULL-only synchronization trigger (`trg_appointments_sync_datetime`) with a comprehensive trigger covering both `INSERT` and `UPDATE` operations across date, time, and timestamp columns.
2. **Service Center Timezone-Aware Scheduling:** Eliminated hardcoded UTC conversions. Appointment bookings are now interpreted in the relevant service centre's configured IANA timezone (`ServiceCenters.TimeZone`, default: `'Asia/Kolkata'`), preserving the customer's intended local wall-clock booking slot.
3. **Disposable Test Harness Safety Hardening:** Re-engineered the Python test harness (`Revision_6.3.1_Test_Harness.py`) to generate unique temporary parent directories per run, record cryptographic/process ownership markers (`.disposable_test_cluster_marker`), verify directory containment and marker presence prior to any stop/cleanup command, and explicitly refuse deletion of unmarked or external system directories.
4. **Added Missing Critical Verification Tests:** Implemented automated test coverage for appointment date/time updates, timezone transformations across timezones (`Asia/Kolkata` and `America/New_York`), conflict precedence rules, multi-threaded concurrent duplicate ticket creation races (simulating 2 simultaneous requests via `threading.Barrier`), and test harness safety unit tests.
5. **SQL Comment and Metadata Alignment:** Corrected outdated comments, including a stale footer referencing Revision 6.1, ensuring 100% metadata consistency throughout the 3,280-line DDL script.
6. **Backend Compatibility Realities:** Updated the compatibility report to strictly delineate between database schema capabilities, existing backend endpoint coverage, and pending Phase 1 backend implementation work.

---

## 2. Detailed Breakdown of Changes

### 2.1. Appointment Date/Time Synchronization (`trg_appointments_sync_datetime`)

#### The Problem in Revision 6.3
In Revision 6.3, the synchronization trigger contained logic that only populated columns if one was `NULL`:
```sql
-- FLAWED LOGIC IN REV 6.3:
IF NEW.ScheduledAt IS NULL AND NEW.AppointmentDate IS NOT NULL AND NEW.AppointmentTime IS NOT NULL THEN
    NEW.ScheduledAt := (NEW.AppointmentDate + NEW.AppointmentTime) AT TIME ZONE 'UTC';
ELSIF NEW.ScheduledAt IS NOT NULL AND (NEW.AppointmentDate IS NULL OR NEW.AppointmentTime IS NULL) THEN
    NEW.AppointmentDate := (NEW.ScheduledAt AT TIME ZONE 'UTC')::DATE;
    NEW.AppointmentTime := (NEW.ScheduledAt AT TIME ZONE 'UTC')::TIME;
END IF;
```
**Impact:** On `UPDATE`, if an existing appointment's `AppointmentDate` or `AppointmentTime` was changed, `NEW.ScheduledAt` was non-null (holding the old timestamp). The trigger did nothing, resulting in a silent desynchronization where `ScheduledAt` was stale while `AppointmentDate`/`AppointmentTime` were updated (or vice-versa).

#### The Solution in Revision 6.3.1
The trigger was completely rewritten to inspect `TG_OP` and detect which specific columns were modified using `IS DISTINCT FROM`:
- **On INSERT:**
  - If `(AppointmentDate, AppointmentTime)` are provided: `ScheduledAt` is derived by combining them and evaluating at `ServiceCenters.TimeZone`.
  - If only `ScheduledAt` is provided: `(AppointmentDate, AppointmentTime)` are derived by evaluating `ScheduledAt` at `ServiceCenters.TimeZone`.
  - If neither or incomplete: Raises an explicit exception (`'Appointment booking requires either ScheduledAt or both AppointmentDate and AppointmentTime.'`).
- **On UPDATE:**
  - **Case 1 (Date or Time Changed):** If `(AppointmentDate, AppointmentTime)` changed but `ScheduledAt` did not, `ScheduledAt` is recomputed in the centre's timezone.
  - **Case 2 (ScheduledAt Changed):** If `ScheduledAt` changed but `(AppointmentDate, AppointmentTime)` did not, `(AppointmentDate, AppointmentTime)` are re-derived in the centre's timezone.
  - **Case 3 (Conflicting Concurrent Changes):** If both local date/time and `ScheduledAt` were changed in the same statement, the documented **source-of-truth precedence rule** applies: the local wall-clock `(AppointmentDate, AppointmentTime)` takes precedence, and `ScheduledAt` is aligned to match.
  - **Case 4 (Service Center Changed):** If `ServiceCenterId` changed (e.g. appointment transferred to another workshop), `ScheduledAt` is recomputed in the new centre's timezone so that the customer's intended local wall-clock time is preserved.

---

### 2.2. Service Center Timezone Handling & Backend Contract

#### The Problem in Revision 6.3
Revision 6.3 hardcoded `'UTC'` in all appointment synchronization conversions, ignoring the `ServiceCenters.TimeZone` column. A customer booking an appointment for 10:30 AM at the Bengaluru workshop (`Asia/Kolkata`, UTC+05:30) had their appointment stored as 10:30 AM UTC (which corresponds to 4:00 PM local time), shifting the appointment by 5.5 hours.

#### The Solution in Revision 6.3.1
1. **Dynamic Timezone Resolution:** The trigger queries `ServiceCenters.TimeZone` for `NEW.ServiceCenterId`. If `NULL` or empty, it defaults to the platform standard `'Asia/Kolkata'`.
2. **PostgreSQL Timezone Validation:** Before applying the timezone, the trigger verifies validity using a block-scoped `TRY/CATCH`:
   ```sql
   BEGIN
       PERFORM ('2020-01-01 00:00:00'::TIMESTAMP AT TIME ZONE v_timezone);
   EXCEPTION WHEN OTHERS THEN
       RAISE EXCEPTION 'Invalid service centre timezone "%" for ServiceCenterId %.', v_timezone, NEW.ServiceCenterId;
   END;
   ```
3. **Timezone Conversion Formula:**
   - **Local to UTC `TIMESTAMPTZ`:**
     $$\text{ScheduledAt} = (\text{AppointmentDate} + \text{AppointmentTime}) \text{ AT TIME ZONE } \text{TimeZone}$$
     *Example:* `2026-11-25` + `10:30:00` in `'Asia/Kolkata'` converts to `2026-11-25 05:00:00+00` UTC.
   - **UTC `TIMESTAMPTZ` to Local Date/Time:**
     $$\text{AppointmentDate} = (\text{ScheduledAt} \text{ AT TIME ZONE } \text{TimeZone})::\text{DATE}$$
     $$\text{AppointmentTime} = (\text{ScheduledAt} \text{ AT TIME ZONE } \text{TimeZone})::\text{TIME}$$
4. **Dashboard View Projection:** `AppointmentDashboardView` now projects `sc.TimeZone AS ServiceCenterTimeZone`, allowing frontend and backend clients to display the exact timezone alongside booking slots.

#### Backend Developer Timezone Contract
- **Storage Convention:** `Appointments.ScheduledAt` is stored as `TIMESTAMPTZ` (internally UTC in PostgreSQL).
- **Display Convention:** `Appointments.AppointmentDate` (`DATE`) and `Appointments.AppointmentTime` (`TIME`) represent the workshop's local wall-clock operating hours.
- **API Payloads:** Backend APIs may supply either:
  1. `appointmentDate` (`YYYY-MM-DD`) and `appointmentTime` (`HH:mm:ss`) — Recommended for customer-facing UI.
  2. `scheduledAt` (ISO 8601 string with UTC offset, e.g., `2026-11-25T05:00:00Z`).
  The database trigger guarantees that both representations remain 100% in sync at all times.

---

### 2.3. Disposable Test Harness Safety Architecture

#### The Problem in Previous Harnesses
Previous Python test scripts used `shutil.rmtree()` on data directories that could potentially be misconfigured or overridden via environment variables. If an environment variable pointed to an existing development directory, standard system path, or user root, automated scripts could execute destructive commands (`pg_ctl stop`, `rmtree`).

#### The Solution in Revision 6.3.1
`Revision_6.3.1_Test_Harness.py` incorporates an uncompromising multi-layer safety verification protocol:
1. **Dedicated Temporary Parent Directory:** Every test invocation calls `tempfile.mkdtemp(prefix=f"pg_disp_631_{os.getpid()}_{int(time.time())}_")`. All sockets, logs, and database clusters reside strictly within this unique parent directory.
2. **Cryptographic/Process Ownership Marker:** An ownership marker file (`.disposable_test_cluster_marker`) containing process ID, run timestamp, run ID, and creator signature is written into the directory immediately upon creation.
3. **Safety Verification Function (`verify_cleanup_safety`):**
   - Validates that the path is an absolute, existing path.
   - Rejects protected system roots (`/`, `/tmp`, `/var`, `/etc`, `/usr`, `/opt`, `~`).
   - Verifies that the path resolves strictly inside the dedicated parent temporary directory.
   - Inspects the directory (or immediate parent) for `.disposable_test_cluster_marker`.
   - If any verification check fails, the harness raises a fatal runtime error and refuses to stop processes or delete files.
4. **No Destructive Overrides:** Environment variables cannot supply arbitrary external data directories for cleanup.
5. **Harness Self-Testing:** The test harness includes three dedicated unit tests that verify:
   - Valid marker-based ownership validation passes.
   - Unmarked directories are strictly protected from deletion.
   - Protected system paths (`/tmp`) are refused unconditionally.

---

### 2.4. Missing Critical Test Implementations

Revision 6.3.1 implements automated validation for critical business scenarios that were previously untested:
1. **Timezone Conversions:**
   - Validated `'Asia/Kolkata'` (+05:30) booking: `10:30:00` local converts to `05:00:00` UTC; retrieved local matches `10:30:00`.
   - Validated `'America/New_York'` (-05:00 EST) booking: `10:30:00` local converts to `15:30:00` UTC; retrieved local matches `10:30:00`.
   - Validated invalid timezone rejection (`'Mars/Phobos'`) with explicit `RaiseException`.
2. **Appointment Date/Time Synchronization:**
   - Updating `AppointmentDate` updates `ScheduledAt` without altering `AppointmentTime`.
   - Updating `AppointmentTime` updates `ScheduledAt` without altering `AppointmentDate`.
   - Updating `ScheduledAt` synchronizes both `AppointmentDate` and `AppointmentTime`.
   - Conflicting updates adhere to the local date/time precedence rule.
3. **Concurrent Duplicate Ticket Creation Prevention:**
   - Multi-threaded race test using Python's `threading.Barrier(2)` simulating two simultaneous requests attempting to create tickets for the same appointment.
   - Validated that PostgreSQL unique constraint (`uq_tickets_appointment`) serializes execution: exactly 1 thread succeeds (201 Created), exactly 1 thread fails (`UniqueViolation`), and relational links (`Appointments.TicketId`) remain intact.
4. **Technician Lifecycle & Historical Auditability:**
   - Verified that inactive technicians (`IsActive = FALSE`) are prevented from receiving new ticket assignments.
   - Verified that deactivating a technician preserves all historical ticket assignments in `TicketAssignments` for audit reporting.

---

### 2.5. Stale SQL Comment and Marker Corrections

The following comment anomalies were corrected in [`Revision_6.3.1_Final_Schema.sql`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Final_Schema.sql):
- **Stale Footer Comment:** Corrected `-- END OF REVISED DATABASE SCHEMA PROPOSAL (REVISION 6.1)` at the end of the file to `-- END OF DATABASE SCHEMA PROPOSAL — REVISION 6.3.1 (PHASE 1 FINAL)`.
- **Script Header:** Updated header comment block from Revision 6.3 to Revision 6.3.1 with complete change descriptions.
- **Trigger Definition Markers:** Corrected accidental numeric token replacements on `trg_appointments_sync_datetime` to ensure standard `$$` PL/pgSQL block quoting.

---

## 3. Comparison Matrix: Revision 6.3 vs. Revision 6.3.1

| Dimension | Revision 6.3 (Previous) | Revision 6.3.1 (Current) | Status |
|---|---|---|---|
| **Appointment Date/Time Sync** | Only synchronized if field was `NULL`; caused stale values on `UPDATE` | Comprehensive `INSERT` & `UPDATE` synchronization across date, time, and timestamp | **FIXED** |
| **Appointment Timezone Handling** | Hardcoded `UTC`; shifted local appointment times by centre offset | Queries `ServiceCenters.TimeZone` (default: `Asia/Kolkata`); validates IANA timezone | **FIXED** |
| **Non-UTC Timezone Support** | Untested / broken for regional service centres | Verified with `Asia/Kolkata` and `America/New_York`; local wall-clock preserved | **FIXED** |
| **Conflicting Input Resolution** | Undefined behaviour | Clear source-of-truth precedence: local date/time overrides `ScheduledAt` | **FIXED** |
| **Test Harness Safety** | Direct `rmtree()` and `pg_ctl stop` without provenance verification | Ownership marker (`.disposable_test_cluster_marker`), containment check, self-tests | **FIXED** |
| **Concurrency Race Testing** | Sequential duplicate checks only | Real 2-thread simultaneous barrier test verifying `UniqueViolation` serialization | **FIXED** |
| **SQL Script Markers** | Stale "Revision 6.1" footer comment | Fully aligned to Revision 6.3.1 Phase 1 Final | **FIXED** |
| **Backend Compatibility Doc** | Inaccurately conflated DB schema CRUD with backend endpoint readiness | Strictly distinguishes DB support, existing endpoints, and missing Phase 1 work | **FIXED** |

---

## 4. Deliverables Index

1. **Schema DDL:** [`Revision_6.3.1_Final_Schema.sql`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Final_Schema.sql) (3,280 lines)
2. **Changelog:** [`Revision_6.3.1_Changelog.md`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Changelog.md)
3. **Backend Compatibility Report:** [`Revision_6.3.1_Backend_Compatibility_Report.md`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Backend_Compatibility_Report.md)
4. **Database Test Report:** [`Revision_6.3.1_Test_Report.md`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Test_Report.md)
5. **Test Harness:** [`Revision_6.3.1_Test_Harness.py`](file:///Users/shyamsv/Desktop/c-api/Revision_6.3.1_Test_Harness.py) (1,524 lines)
6. **Raw Execution Evidence:** [`REVISION_6_3_1_EXECUTION_LOG.txt`](file:///Users/shyamsv/Desktop/c-api/REVISION_6_3_1_EXECUTION_LOG.txt) (133/133 tests passed, 100% pass rate)
