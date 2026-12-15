# Cycle Maintenance Application — Master Implementation Log

**Backend Repository:** `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/Cycle App/Cycle App`  
**Frontend Repository:** `/Users/shyamsv/Desktop/cycle`  
**Databases:**
- **Historical Legacy Database (Phases 00–02.2A):** Neon PostgreSQL 18.7 (`neondb`, `public` schema, 16-table legacy baseline referenced by `.NET User Secrets`).
- **Canonical Target Database (Phases 02.3+):** Neon PostgreSQL 16.16 (`cycle-maintenance-dev` / `cycle-maintenance`, `public` schema, 44-table Revision 6.3.1 baseline; isolated dry-run branch `dryrun-phase-02-2a`).

This log tracks the chronological evolution of the Cycle Maintenance application across all phases, distinguishing implemented changes from planned/unverified items.

---

## Phase 00 — Schema & API Verification

- **Date:** 2026-12-09
- **Status:** Completed (Read-Only Analysis)
- **Detailed Report:** [00-schema-verification-report.md](audit-reports/00-schema-verification-report.md)
- **Objective:** Establish a verified baseline of the .NET 10 Web API, Neon PostgreSQL database schema, and endpoint security before implementing new features.
- **What Was Inspected:**
  - Live read-only inspection (`default_transaction_read_only=on`) of `neondb` (`public` schema): 16 tables, 0 triggers, 37 `pgcrypto` functions.
  - All 106 backend source/config files under `Cycle App/Cycle App/`, including 35 FastEndpoints across 9 feature folders (`Authentication`, `Customers`, `Cycles`, `DashBoards`, `DemoRequests`, `Misc`, `Tickets`, `Users`, `Test`).
  - Frontend repository was not present inside the backend repo during Phase 00 (later linked via `CycleMaintenance.code-workspace` at `/Users/shyamsv/Desktop/cycle`).
- **Key Findings & Identified Risks:**
  - **P0 — Broken Role-Based Authorization:** `JwtService.cs` did not emit `ClaimTypes.Role`, causing `CurrentUserService.Role` to always return `null` and `/api/dashboard/*` endpoints to return `403 Forbidden`.
  - **P0 — Public Token Minting & Unprotected Endpoints:** `JwtTestEndpoint.cs` (`GET /api/test/jwt`) minted signed JWTs anonymously; `POST /api/customers`, `POST/GET /api/cycles`, `GET /api/tickets`, `GET /api/demo-requests`, and all `/api/users*` endpoints were `AllowAnonymous()`.
  - **P0 — Plaintext Secrets in Source:** `appsettings.json` contained plaintext DB connection string, SMTP password, and JWT signing secret.
  - **P1 — Schema & Feature Gaps:** `cycles` lacked `brand` and 7 optional spec fields; `tickets` lacked `completedat`, `finalamount`, `diagnosis`, `workperformed`, `completionnotes`; `servicehistory` had 0 rows and lacked snapshot columns and unique `ticketid`; `servicecatalogue` and `ticketstatushistory` tables did not exist.
- **Confirmation:** Strictly read-only; no source code or database objects were modified.

---

## Phase 01 — Authentication & Security Implementation

- **Date:** 2026-12-09
- **Status:** Completed (Code & Configuration Implemented; Build result: Not Documented in Phase 01 report)
- **Planning Report:** [01-authentication-security.md](audit-reports/01-authentication-security.md)
- **Objective:** Resolve all P0/P1 authentication, authorization, and secret-management gaps without modifying the database schema or breaking existing `Admin`/`Employee` role semantics.
- **Implemented Changes (Verified via `git status` & Source Inspection):**
  - **JWT Role Claims & Nullable Email Fix:** Updated `IJwtService.cs`, `JwtService.cs`, and `LoginEndpoint.cs` to emit `ClaimTypes.Role` claims and handle nullable `user.Email` safely.
  - **Employee-to-Technician Mapping:** Updated `ICurrentUserService.cs` and `CurrentUserService.cs` with `Roles`, `IsAdmin`, and `IsTechnician` (mapping both `"Employee"` and `"Technician"` database/JWT roles to `IsTechnician`).
  - **Authorization Policies:** Configured `AdminOnly` (`Admin`) and `TechnicianOrAdmin` (`Admin`, `Employee`, `Technician`) in `Program.cs` with `RoleClaimType = ClaimTypes.Role`.
  - **Endpoint Protection & Ticket Scoping:**
    - Restricted `Features/Users/*` (`CreateUserEndpoint`, `GetUserEndpoint`, `UpdateUserEndpoint`, `DeleteUserEndpoint`) and `GetDemoRequestsEndpoint` to `Roles("Admin")`. *(Note: `DeleteUserEndpoint` retains `DELETE FROM Users` hard-delete logic from before Phase 01; soft-deactivation conversion remains pending.)*
    - Restricted `CreateCustomerEndpoint`, `CreateCycleEndpoint`, `GetCyclesEndpoint`, `GetCycleServiceInfoEndpoint`, `CreateTicketEndpoint`, `GetAssignedTicketsEndpoint`, `GetDashboardSummaryEndpoint`, and `GetDashboardTicketsEndpoint` to `Roles("Admin", "Employee", "Technician")`.
    - Enforced technician ownership scoping (`AssigneeId == _currentUser.UserId` for non-Admins) in `GetTicketsEndpoint.cs`, `GetTicketById.cs`, and `UpdateTicketEndpoint.cs` (including blocking technician ticket reassignment).
  - **User Secrets Configuration:** Cleared `ConnectionStrings:DefaultConnection`, `Email:Password`, and `Jwt:Secret` in `appsettings.json` (moved to `.NET User Secrets` ID `27104ea9-f1cb-4318-8b23-f374d8adf37f`); updated `.gitignore`.
  - **Development Test Endpoints:** Deleted `Features/Test/jwt/JwtTestEndpoint.cs` and `Features/Authentication/Temp.cs`; restricted `DatabaseTestEndpoint.cs` and `PasswordHashTestEndpoint.cs` to `Roles("Admin")`.
- **Note on Phase 01 Build/Verification:** Exact Phase 01 build output was not saved in `docs/audit-reports/01-authentication-security.md` (which captured the implementation plan); runtime verification was executed in Phase 01.1.

---

## Phase 01.1 — Authentication & Authorization Runtime Verification

- **Date:** 2026-12-09
- **Status:** Completed (Read-Only Runtime Verification)
- **Detailed Report:** [01.1-authentication-runtime-verification-report.md](audit-reports/01.1-authentication-runtime-verification-report.md)
- **Objective:** Verify JWT role claims, policy enforcement, ticket ownership rules, anonymous endpoint protection, and User Secrets configuration against the running .NET 10 backend (`https://localhost:7167`).
- **Verification Results:**
  - **Passed:**
    - Admin login (`POST /api/auth/login`) emitted `ClaimTypes.Role = "Admin"` in JWT.
    - Admin access to `GET /api/users` and `GET /api/tickets` / `GET /api/tickets/{id}` (across all technicians) returned `200 OK`.
    - All 17 tested protected endpoints returned `401 Unauthorized` when unauthenticated.
    - Removed endpoint `/api/test/password-hash-temp` returned `404 Not Found`.
    - Password reset / account activation validation paths (`POST /api/auth/forgot-password`, `reset-password`, `activate`) functioned without mutating DB data.
    - `.NET User Secrets` verified configured while `appsettings.json` held empty secret strings.
  - **Not Verified (Blocked by Missing Local Dev Employee Password):**
    - Employee login (`goarunv@gmail.com`), Employee `403` on `/api/users*`, Employee assigned-only ticket access, Employee `403` on unassigned tickets, and Employee reassignment block (source code confirmed correct, runtime blocked by policy prohibiting credential creation/modification).
  - **Findings:**
    - `GET /api/misc/users` (`GetUsersEndpoint.cs`) required authentication but lacked `Roles(...)` and exposed active user emails to any authenticated user.
    - `GET /api/test` (`TestEndpoint.cs`) remained `AllowAnonymous()` (later confirmed intentional in Phase 01.2).

---

## Phase 01.2 — Authentication & Authorization Security Hardening

- **Date:** 2026-12-09
- **Status:** Completed
- **Detailed Report:** [01.2-security-hardening-report.md](audit-reports/01.2-security-hardening-report.md)
- **Objective:** Address Phase 01.1 findings on `/api/misc/*` without breaking Angular frontend workflows or removing the original `GET /api/test` endpoint.
- **Implemented Changes:**
  - **All 8 Miscellaneous Endpoints Hardened (`Features/Misc/`):** Added `Roles("Admin", "Employee", "Technician")` to:
    - `GetUsersEndpoint.cs` (`GET /api/misc/users`)
    - `GetRolesEndpoint.cs` (`GET /api/misc/roles`)
    - `GetGroupsEndpoint.cs` (`GET /api/misc/groups`)
    - `GetStatusesEndpoint.cs` (`GET /api/misc/statuses`)
    - `GetPrioritiesEndpoint.cs` (`GET /api/misc/priorities`)
    - `GetCustomersEndpoint.cs` (`GET /api/misc/customers`)
    - `GetCustomerCyclesEndpoint.cs` (`GET /api/misc/customers/{CustomerId}/cycles`)
    - `GetCyclesEndpoint.cs` (`GET /api/misc/cycles`)
  - **`/api/misc/users` Email Masking & Frontend Compatibility:**
    - Angular inspection (`ServicesListComponent`, `ServiceFormComponent`, `MiscService.loadAllLookups()`) confirmed `Employee` users require `GET /api/misc/users` for the required `assigneeId` dropdown on `/services/new` and `/services/:id/edit`.
    - Injected `ICurrentUserService` into `GetUsersEndpoint.cs` so `Email` is returned to `Admin` callers and masked as `null` for non-Admin (`Employee`/`Technician`) callers while preserving the DTO contract.
  - **Preserved `GET /api/test`:** Left `TestEndpoint.cs` untouched with `AllowAnonymous()`.
  - **Subsequent Frontend Correction (Verified in Source):**
    - Updated `ServicesListComponent` (`/Users/shyamsv/Desktop/cycle/src/app/pages/services-mgmt/services-list.component.ts`, line 1048) to format assignee labels as `(${u.email || 'Staff'})` so masked `null` emails render cleanly as `(Staff)` for Employee users.
- **Build & Verification:**
  - `dotnet build` on `Cycle App.sln` succeeded (`0 Error(s)`, `11 Warning(s)`).
  - Runtime: `GET /api/test` returned `200 OK`; all 17 protected endpoints returned `401 Unauthorized` anonymously.
  - **Not Verified at Runtime:** Authenticated `Admin` vs `Employee` responses on `/api/misc/users` and `/api/misc/*` (blocked by unavailable local dev credentials).
- **Remaining Concerns:** `AuthenticatedTestEndpoint.cs`, `DatabaseTestEndpoint.cs`, and `PasswordHashTestEndpoint.cs` remain in `Features/Test/` for local dev and should be removed before production deployment.

---

## Phase 02 — Database Foundation (Analysis & Migration Planning)

- **Date:** 2026-12-09
- **Status:** Completed (Read-Only Analysis & Migration Plan; Pending Approval)
- **Detailed Report:** [02-database-foundation-analysis.md](audit-reports/02-database-foundation-analysis.md)
- **Why Required:** Before implementing Customer/Bicycle enhancements, Ticket completion/locking, Status History, Service History snapshots, and the Service Catalogue, the live Neon PostgreSQL schema, data integrity, and backend SQL dependencies had to be verified to plan zero-data-loss migrations.
- **What Was Inspected:**
  - Live read-only inspection (`readonly=True`) of `neondb` (`public` schema): all 16 tables, columns, types, constraints, indexes, triggers (0), functions (37 `pgcrypto`), row counts, and non-PII aggregate data-integrity checks.
  - Backend Dapper queries, transaction usage, and Angular frontend API models/services.
- **Key Findings & Risks:**
  - `customers` (22 rows) has **1 duplicate `phonenumber`** and **1 duplicate non-null `email`** — unique constraints cannot be added without duplicate resolution.
  - `cycles` (19 rows) has 0 `NULL` `customerid` or `serialnumber` rows (and already has `ux_cycles_serialnumber`), but lacks `brand` and optional specification columns.
  - `tickets` (21 rows) lacks `finalamount`, `completedat`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked`, `fk_tickets_createdby`, and secondary indexes.
  - `servicehistory` (0 rows) lacks `customerid`, `finalamount`, snapshot columns, and unique constraint on `ticketid`.
  - `ticketstatushistory`, `servicecategories`, and `servicecatalogue` do not exist.
  - `audithistory`, `servicehistory`, `servicecenters`, and `servicecenterusers` are not referenced anywhere in backend code.
- **Proposed Changes & Migration Sequence (Planned Only — Not Executed):**
  - `001`–`008` ordered, additive, transaction-wrapped SQL migrations in `Data/Migrations/` covering: `customers` (`customertype`, soft-deactivation), `cycles` (`brand` backfill + `NOT NULL`, optional specs, ownership/soft-deactivation), `tickets` (completion, `finalamount`, `islocked`, `fk_tickets_createdby`), `ticketstatushistory`, `servicehistory` (snapshots + `ux_servicehistory_ticketid`), `servicecategories` & `servicecatalogue`, `users` (soft-deactivation columns), and performance indexes, paired with rollback scripts and Neon branch/snapshot recovery.
- **Tests Performed / Not Performed:**
  - Performed: Read-only PostgreSQL schema, constraint, index, row-count, and aggregate integrity queries.
  - Not Performed: Any DDL/DML execution, migration dry-run on a Neon branch, or PII-level duplicate inspection.
- **Confirmation:** Strictly read-only; no database modifications, migrations, or source-code changes occurred in Phase 02.

---

## Phase 02 Review — Migration Plan Corrections

- **Date:** 2026-12-09
- **Status:** Completed (Read-Only Review & Plan Revision; Pending User Approval)
- **Detailed Report:** [02-database-foundation-analysis.md](audit-reports/02-database-foundation-analysis.md#15-phase-02-review--migration-plan-corrections-2026-12-09)
- **Objective:** Revise the Phase 02 database migration plan to enforce API compatibility, audit-trail integrity, verified PostgreSQL metadata, and safe rollback/tracking governance before any database implementation.
- **Verified Facts (Read-Only DB & Source Inspection):**
  - Verified all 21 existing foreign-key constraint names and definitions via `pg_constraint` (e.g., `fk_cycles_customers` `ON DELETE SET NULL`, `fk_servicehistory_tickets` `ON DELETE SET NULL`, `fk_servicehistory_cycles` `NO ACTION`, `fk_tickets_updatedby` `NO ACTION`).
  - Verified all 6 existing `Completed` tickets in `tickets` (2 lack `updatedat`/`updatedby`; 1 lacks `assigneeid`/`createdby`; all 6 lack `finalamount` and `completedat`).
  - Verified exact backend files requiring updates for `cycles.brand` and `cycles.serialnumber` (`CreateCycle*`, `GetCyclesEndpoint.cs`, `GetCycleServiceInfo*`, `Misc/GetCycles`, `Misc/GetCustomerCycles`).
- **Approved Rules Preserved:**
  - `servicecategories` and `servicecatalogue` store no pricing columns and never auto-calculate ticket prices.
  - `servicehistory` stores immutable completion snapshots independently of current customer, cycle, technician, and ticket records, with transactional creation and `ux_servicehistory_ticketid` deduplication.
- **Proposed Corrections (Pending User Approval — Not Executed):**
  1. **Staged `cycles.brand` Backfill (`002a` -> API -> Verified Backfill -> `002b`):** Do not auto-assign `'Unknown'`; add `brand` nullable first, update Cycle endpoints, run Admin-verified backfill, then enforce `NOT NULL` (coordinate `serialnumber NOT NULL` with `CreateCycleValidator` too).
  2. **API Compatibility & Deployment Order:** Keep all existing endpoints functional across every migration step; deploy `CreateCycle*` and `UpdateTicketEndpoint.cs` lock checks in the documented order.
  3. **`ticketstatushistory` Integrity:** Replace `ON DELETE CASCADE` with `ON DELETE RESTRICT`; do not represent current status snapshots as historical transitions (if seeded, mark explicitly as `BaselineSnapshot` / `isbaseline = TRUE`).
  4. **`servicehistory` FKs & Transactional Deduplication:** Add `fk_servicehistory_customers` (`ON DELETE RESTRICT`), keep `fk_servicehistory_tickets` (`ON DELETE SET NULL`), enforce `SELECT ... FOR UPDATE` + single-transaction completion + `ux_servicehistory_ticketid`.
  5. **Existing 6 `Completed` Tickets:** Recommend `islocked = TRUE`, keeping missing `finalamount` and `completedat` as `NULL` (never invent historical timestamps/amounts).
  6. **`schemaversions` & Rollback Governance:** Define `schemaversions` (`scriptname`, `checksum`, `appliedat`, `appliedby`, `executiontimems`), add preconditions/postconditions per migration, document post-write rollback data-loss risk, and require explicit approval before any rollback.
  7. **Verified FK Names:** Reference exact `pg_constraint` names in all future migration scripts.
  8. **Service Catalogue Check:** Add `CHECK (estimateddurationminutes IS NULL OR estimateddurationminutes >= 0)`.
  9. **Index Optimization:** Upgrade `ix_tickets_cycleid` and `ix_tickets_assigneeid` to composite `(cycleid, createdat DESC)` and `(assigneeid, createdat DESC)`, and avoid duplicate index on `servicecatalogue(categoryid)`.
- **Decisions Still Requiring User Approval:**
  1. Verified backfill values for `brand` on the 19 existing `cycles` rows.
  2. Setting `islocked = TRUE` on the 6 existing `Completed` tickets (with `finalamount` / `completedat` left `NULL`).
  3. Whether `ticketstatushistory` starts empty or is seeded with marked `BaselineSnapshot` rows for the 21 existing tickets.
  4. Admin review of the 1 duplicate phone and 1 duplicate non-null email in `customers`.
- **Next Recommended Phase:** **Phase 02.1 — Migration Script Authoring & Neon Branch Dry-Run** (only after user approves the decisions above; still no production execution without approval).
- **Confirmation:** Strictly read-only; no SQL migrations, Neon database modifications, migration file creations, or application source/config changes occurred.

---

## Phase 02.1 — Database Migration Preparation (NO EXECUTION)

- **Date:** 2026-12-09
- **Status:** Completed (Preparation Only — Zero Database Execution)
- **Detailed Report:** [02.1-database-migration-preparation.md](audit-reports/02.1-database-migration-preparation.md)
- **Why Necessary:** Reconcile Phase 02 original proposals with Section 15 corrections and final user decisions, author transaction-safe SQL migration scripts (`000`–`008`), prepare read-only validation and Admin review artifacts, and document application compatibility and ticket completion safety before any database execution.
- **Approved User Decisions Incorporated:**
  - `cycles.brand` stays nullable in `002a` (no `'Unknown'` or guessed backfill); `002b` (`brand` and `serialnumber` `NOT NULL`) is gated on Admin-verified mapping and Cycle API readiness.
  - Lock the 6 verified existing `Completed` tickets (`islocked = TRUE`) in `003` via `statuses.name = 'Completed'` with unavailable historical fields left `NULL` and an exact-6 precondition guard.
  - Create `ticketstatushistory` empty (`0` rows) in `004` with `ON DELETE RESTRICT` (no 21 baseline rows).
  - Preserve duplicate customer records for Admin review with no unique constraints on `phonenumber` or `email`.
- **What Was Inspected:**
  - Existing migration directory `Cycle App/Cycle App/Data/Migrations/` (`20261129_AddUserTokensPasswordResetIndexes.sql`).
  - Backend endpoints, validators, DTOs, `DatabaseExceptionMapper.cs`, `CurrentUserService.cs`, `Program.cs`.
  - Angular frontend `api.models.ts`, `cycle-management.models.ts`, `cycle.service.ts`, `ticket.service.ts`, `customer.service.ts`.
- **Exact Files Created / Updated:**
  - **Migration Scripts (`Cycle App/Cycle App/Data/Migrations/`):**
    - `000_create_schemaversions.sql`
    - `001_customers_type_soft_deactivation.sql`
    - `002a_cycles_nullable_brand_specs_ownership.sql`
    - `002b_cycles_enforce_not_null.sql`
    - `003_tickets_completion_amount_lock.sql`
    - `004_create_ticketstatushistory.sql`
    - `005_extend_servicehistory_snapshots.sql`
    - `006_create_service_catalogue.sql`
    - `007_users_soft_deactivation.sql`
    - `008_approved_performance_indexes.sql`
  - **Read-Only Validation Scripts (`Cycle App/Cycle App/Data/Validation/`):**
    - `01_schema_and_constraints_check.sql`
    - `02_data_integrity_and_review_checks.sql`
    - `03_migration_tracking_and_gate_checks.sql`
  - **Documentation & Admin Templates (`docs/`):**
    - `docs/audit-reports/02-database-foundation-analysis.md` (reconciliation notes added; history preserved)
    - `docs/audit-reports/02.1-database-migration-preparation.md`
    - `docs/audit-reports/02.1-admin-bicycle-brand-mapping-template.md`
    - `docs/audit-reports/02.1-admin-duplicate-customers-review.md`
    - `docs/PROJECT-IMPLEMENTATION-LOG.md`
- **Planned vs. Implemented:**
  - Prepared (Not Executed): All 10 SQL migration scripts (`000`–`008`), 3 read-only validation scripts, Admin review templates, and Phase 03–05 compatibility/completion design.
  - Not Implemented / Not Executed: No DDL/DML run on Neon, no C#/Angular source code edits, no migration runner endpoint.
- **Validation Performed / Not Performed:**
  - Performed: Static SQL review of all 10 migration scripts and 3 validation scripts against verified Phase 02 PostgreSQL 18.7 schema and `pg_constraint` FK names.
  - Not Performed: Live database execution, Neon branch dry-run, or runtime API tests.
- **Outstanding Risks & Next Phase:**
  - Gates before `002b`: Admin-verified brand backfill for 19 cycles + Cycle API deployment.
  - **Next Phase:** **Phase 02.2 — Neon Branch Dry-Run & Approved Migration Execution** (blocked pending separate explicit user approval).

---

## Phase 02.2A — Revised Bicycle Brand Decision & Neon Isolated Branch Dry-Run

- **Date:** 2026-12-10
- **Status:** Stopped at Isolation Gate (Reconciliation & Checksums Completed; Zero DB Execution)
- **Detailed Report:** [02.2A-neon-branch-dry-run.md](audit-reports/02.2A-neon-branch-dry-run.md)
- **Approved Brand Revision Recorded:**
  - `cycles.brand` is nullable (`VARCHAR(100) NULL` in `002a`); existing 19 bicycle records are **not** backfilled (`NULL` retained, no `'Unknown'`/guessed values); Admin verification of the 19 existing brands is **not** a prerequisite; `brand NOT NULL` enforcement is **deferred**; `serialnumber NOT NULL` is evaluated independently in `002b`; Phase 03 will implement `Brand` in the backend API (required on new bicycles).
- **Independent `002b` Evaluation:**
  - Removed `brand NOT NULL` from `002b_cycles_enforce_not_null.sql` and updated `002a`/`002b` SQL + SHA-256 checksums.
  - Evaluated `serialnumber NOT NULL` independently: **Deferred** because `CreateCycleRequest.cs` (`string? SerialNumber`) and `CreateCycleValidator.cs` still allow null/empty `SerialNumber` until Phase 03.
- **Isolation Gate Stop:**
  - `neon`/`neonctl` not installed, no Neon API token or child branch connection string configured, and `.NET User Secrets` points to the original Neon branch (`neondb` pooler). Per mandatory branch isolation rules, **no migrations were executed** against any database.
- **Files Created / Updated:**
  - `Cycle App/Cycle App/Data/Migrations/002a_cycles_nullable_brand_specs_ownership.sql` (comment reconciliation; updated SHA-256)
  - `Cycle App/Cycle App/Data/Migrations/002b_cycles_enforce_not_null.sql` (removed `brand NOT NULL`; `serialnumber NOT NULL` only, marked deferred; updated SHA-256)
  - `docs/audit-reports/02.1-database-migration-preparation.md` (Phase 02.2A revision note added; history preserved)
  - `docs/audit-reports/02.2A-neon-branch-dry-run.md`
  - `docs/PROJECT-IMPLEMENTATION-LOG.md`
- **Next Step:** Provision/supply an isolated Neon child branch direct connection string to execute the Phase 02.2A dry-run (`000`, `001`, `002a`, `003`–`008`; `002b` deferred). Original Neon branch remains untouched; Phase 02.2B is **not approved**.

---

## Phase 02.3 — Canonical Neon Schema & Backend Compatibility Audit

- **Date:** 2026-12-11
- **Status:** Completed (Read-Only Local Audit; Live Neon `cycle-maintenance` Inspection Blocked by Missing Credentials)
- **Detailed Report:** [02.3-canonical-neon-schema-backend-compatibility-audit.md](audit-reports/02.3-canonical-neon-schema-backend-compatibility-audit.md)
- **Canonical Baseline:** [00-canonical-database-baseline.md](audit-reports/00-canonical-database-baseline.md)
- **What Was Inspected:**
  - `dbcreation/` folder: `cycle_maintenance_final_schema.sql`, `Revision_6.3.1_Final_Schema.sql`, `cycle_maintenance_revision_6_3_1.sql`, `REVISION_6_3_1_EXECUTION_LOG.txt`, `Revision_6.3.1_Test_Report.md`, `Revision_6.3.1_Backend_Compatibility_Report.md`, `Revision_6.3.1_Changelog.md`, `postgresql_execution_logs.md`, `final_handoff_summary.md`.
  - `.NET User Secrets` target check and backend endpoints (`Cycle App/Cycle App/`).
  - Phase 02 migrations `000`–`008` reconciled against Revision 6.3.1.
- **Key Findings:**
  - `cycle_maintenance_final_schema.sql` is Revision 6.3.1 (44 tables, 3 views, 47 triggers), verified locally on disposable PG 15/16 clusters (`133`/`135` tests passed, zero Neon calls in `dbcreation/` logs).
  - Live Neon `cycle-maintenance` (`cycle-maintenance-dev` / `production`) could not be inspected because no `cycle-maintenance` credentials or `neonctl`/Neon API token exist locally; `.NET User Secrets` points to `neondb` (legacy 16-table DB).
  - Phase 02 migrations `000`–`008` target the 16-table `neondb` schema and **must not** be run against Revision 6.3.1 (`Customers` is a `VIEW` over `CustomerProfiles`; `Cycles.Brand`, `TicketStatusHistory`, `ServiceCategories`, `Services`, and `Users.DeletedAt` already exist in Rev 6.3.1).
  - Against Revision 6.3.1, only `schemaversions`, `Tickets` (`FinalAmount`, `CompletedBy`, `Diagnosis`, `WorkPerformed`, `CompletionNotes`, `IsLocked`), and the new `ServiceHistory` snapshot table (+ its indexes) are genuinely missing.
  - Backend requires updates for `CreateCycle*` (`Brand` required), `DeleteUserEndpoint` (incompatible with hard-delete trigger), `UpdateTicketEndpoint` lock guard, and `POST /api/tickets/{id}/complete`.
- **Confirmation:** Strictly read-only; zero database modifications, zero migrations executed, zero application code edits.
- **Next Recommended Phase:** **Phase 02.3B — Live Neon `cycle-maintenance` Read-Only Verification** (supply read-only connection string), followed by **Phase 02.4 — Targeted Delta Migrations for Revision 6.3.1**.

---

## Phase 02.3B — Live Neon Schema Read-Only Verification

- **Date:** 2026-12-13
- **Status:** Completed (Read-Only Live Verification on `dryrun-phase-02-2a`; Zero Writes)
- **Detailed Report:** [02.3B-live-neon-schema-read-only-verification.md](audit-reports/02.3B-live-neon-schema-read-only-verification.md)
- **Scope:** Neon project `cycle-maintenance-dev`, child branch `dryrun-phase-02-2a`, database `cycle-maintenance`, schema `public`, PostgreSQL `16.16 (529ab33)`. Parent `production` branch untouched.
- **Live Evidence Verified (4 User-Executed SQL Editor Batches):**
  - **100% Match with Canonical Revision 6.3.1:** `44` base tables, `3` views (`appointmentdashboardview`, `customers`, `technicians`), `91` FKs, `149` indexes, `47` enabled triggers (`0` disabled), `89` functions (`53` schema-owned + `36` `pgcrypto`), `2` extensions (`pgcrypto 1.3`, `plpgsql 1.0`).
  - **Seeded & Operational State:** `0` rows in `users`, `customerprofiles`, `cycles`, `tickets`, `appointments`, `ticketstatushistory`; seeded `4` roles, `4` groups, `9` statuses, `4` priorities, `6` demorequeststatuses, `1` service center (`MAIN`, `Asia/Kolkata`), `5` service categories, `5` services.
  - **Confirmed Missing Delta Objects:** `schemaversions`, `ServiceHistory`, and `Tickets` completion/lock columns (`FinalAmount`, `CompletedBy`, `Diagnosis`, `WorkPerformed`, `CompletionNotes`, `IsLocked`) all returned `false`.
  - **Audit-Reader Caveat:** Catalog-reported `SELECT` privileges for `cycle_audit_reader` verified on 44 tables and 3 views; independent login as `cycle_audit_reader` was not tested.
- **Backend Compatibility Risks Confirmed:** `DeleteUserEndpoint.cs` hard-delete blocked by trigger; `CreateUserEndpoint.cs` must populate `UserServiceCenters` for ticket assignment trigger; `UpdateTicketEndpoint.cs` must coordinate with `trg_auto_log_ticket_status_history` and `app.current_user_id` cancellation trigger; `CreateCycle*` needs `Brand` (with `Cycles.Brand` and `Cycles.SerialNumber` remaining nullable until Phase 03).
- **Confirmation:** Zero database writes, zero migrations executed, zero application code or config edits.
- **Next Recommended Phase:** **Phase 02.4 — Targeted Delta Migrations for Revision 6.3.1** on `dryrun-phase-02-2a` (requires separate explicit user approval).

---

## Phase 02.4 — Schema Delta Preparation & Isolated Dry-Run Plan (Gate Reached)

- **Date:** 2026-12-14
- **Status:** `PREPARATION COMPLETE` (Stopped at Section 8 Mandatory Approval Gate — Zero SQL Executed)
- **Detailed Report:** [02.4-schema-delta-preparation-and-dry-run-plan.md](audit-reports/02.4-schema-delta-preparation-and-dry-run-plan.md)
- **What Was Prepared (Revision 6.3.1 Delta Only — Legacy `000`–`008` Untouched):**
  - `Cycle App/Cycle App/Data/Migrations/20261214_01_R631_CreateSchemaVersions.sql` (SHA-256: `5412474c655d22b6ec35f557f3e287b674ae2d03520590663725ab2a2072354b`)
  - `Cycle App/Cycle App/Data/Migrations/20261214_02_R631_TicketsCompletionAndLock.sql` (SHA-256: `6f43cecc73e5e65ce2b27376e3710c1820d4cb6fbfff86b54c5cbb46730d6e26`)
  - `Cycle App/Cycle App/Data/Migrations/20261214_03_R631_CreateServiceHistory.sql` (SHA-256: `dc48542ea811b2facd59699c66d81e6050cd61bcc024adbb945034cab6e9a532`)
  - `Cycle App/Cycle App/Data/Validation/R631_01_PreMigration_Check.sql` & `R631_02_PostMigration_Check.sql`
  - `Cycle App/Cycle App/Data/Migrations/Rollback/20261214_R631_Rollback_Delta.sql`
- **Confirmation:** Zero SQL executed, zero database changes, production untouched, awaiting explicit user approval to proceed to Phase 02.4D (`dryrun-phase-02-2a`).

---

## Phase 02.4.1 — Schema Delta Corrections & Safety Review

- **Date:** 2026-12-14
- **Status:** `CORRECTIONS COMPLETE — READY FOR REVIEW` (Zero SQL Executed; Neon Untouched)
- **Detailed Report:** [02.4.1-schema-delta-corrections-and-safety-review.md](audit-reports/02.4.1-schema-delta-corrections-and-safety-review.md)
- **Corrections Applied:**
  - `20261214_01_R631_CreateSchemaVersions.sql` (SHA-256: `63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33`): Enforced 64-char SHA-256 hex check, fail-fast on unexpected pre-existing table, exact postcondition verification.
  - `20261214_02_R631_TicketsCompletionAndLock.sql` (SHA-256: `2127fb8c027b6da71d40c5ab315a8f4c6481a3b29f93368c9b9feaff43eb01e4`): Upgraded lock trigger to `BEFORE INSERT OR UPDATE`, failed on missing/inactive/ambiguous `Completed` status, enforced bidirectional `Completed <-> IsLocked` + `FinalAmount >= 0` (`0.00` valid) + `CompletedAt` + `CompletedBy` (`ON DELETE RESTRICT`).
  - `20261214_03_R631_CreateServiceHistory.sql` (SHA-256: `33aa76fd20b525a21425ce88d2d96b09e937102e756b8664d61883ba23b1eb65`): Changed all user/history FKs to `ON DELETE RESTRICT`, added `BEFORE INSERT` validation trigger (`trg_validate_service_history_insert_trigger`) matching parent ticket completion/lock/relationships, kept tamper trigger and unique index.
  - `20261214_R631_Rollback_Delta.sql` (SHA-256: `2674a992022e135be69c651411c6042d223fed8a9a99ea394b8b0fcc8a276d26`): Added migration advisory lock, operational data refusal guards, partial-state handling, and post-rollback `44`/`47` baseline check.
  - Updated `R631_01_PreMigration_Check.sql` and `R631_02_PostMigration_Check.sql` (`46` tables, `98` FKs, `156` indexes, `50` triggers, `92` functions).
- **Confirmation:** Zero SQL executed, zero database modifications, production untouched, awaiting explicit approval for Phase 02.4D isolated dry-run.

---

## Phase 02.4.2 — Local PostgreSQL Validation & Dry-Run Readiness

- **Date:** 2026-12-14
- **Status:** `LOCAL VALIDATION PASSED — READY FOR NEON DRY-RUN APPROVAL` (Disposable Local PG 16.16 Only; Neon Untouched)
- **Detailed Report:** [02.4.2-local-postgresql-validation-and-dry-run-readiness.md](audit-reports/02.4.2-local-postgresql-validation-and-dry-run-readiness.md)
- **Final Corrections & Revised Checksums:**
  - `20261214_01_R631_CreateSchemaVersions.sql` (`63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33`)
  - `20261214_02_R631_TicketsCompletionAndLock.sql` (`cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130`): Added `NaN`/`Infinity` rejection, `AssigneeId IS NOT NULL` check, dependency checksum check, and unexpected pre-existing function rejection.
  - `20261214_03_R631_CreateServiceHistory.sql` (`1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4`): Added `NaN`/`Infinity` rejection, `VARCHAR(255)` for `TechnicianName`/`CompletedByName`, `ServiceDate = CompletedAt` & ticket-derived field validation, and unexpected function rejection.
  - `20261214_R631_Rollback_Delta.sql` (`3ef9e1c00e3c75e585473d338169a9fde62d8574e6dfcb44ade31ce4a82df838`): Added `ACCESS EXCLUSIVE` table locks before safety checks and expected checksum verification.
- **Local PG 16.16 Execution Results:** **34/34 tests passed, 0 failed** (baseline `44/3/91/149/47/0/89`, post-migration `46/3/98/156/50/0/92`, 22 behavioral & concurrency tests, 5 rollback & re-apply repeatability tests). Disposable cluster cleaned up.
- **Confirmation:** Zero Neon connections, `dryrun-phase-02-2a` and `production` untouched, awaiting explicit user approval for Phase 02.4D.

---

## Phase 02.4D — Neon Isolated Branch Migration Execution (Completed)

- **Date:** 2026-12-14
- **Status:** `ISOLATED DRY-RUN PASSED` (Completed via `run-r631-neon-dryrun.sh`)
- **Detailed Report & Log:** [02.4D-neon-isolated-branch-migration-execution-report.md](audit-reports/02.4D-neon-isolated-branch-migration-execution-report.md) | [02.4D-dryrun-20261214T094712Z.log](audit-reports/logs/02.4D-dryrun-20261214T094712Z.log)
- **Execution Summary:**
  - Executed `20261214_01`, `02`, `03` in strict order on `dryrun-phase-02-2a` (`ep-proud-dust-bddo1hc6.c-8.us-east-2.aws.neon.tech`, `cycle-maintenance`, PG `16.16`) with verified SHA-256 checksums (`63b4f04a...`, `cf013bbf...`, `1da1c431...`).
  - Committed cleanly (`2026-12-14T09:48:25Z`–`09:49:04Z`), passing `R631_01` (`44/3/91/149/47/0/89`), per-step count/ledger assertions, `R631_02` (`46/3/98/156/50/0/92`), and identical reference fingerprint `f34b7b2484ea5b87358a9bb0a84ce9d7`.
- **Note on Initial Gate:** The earlier `BLOCKED` entry below reflects the pre-runner state before `run-r631-neon-dryrun.sh` was created and executed; preserved intact for chronological auditability.

---

## Phase 02.4D — Neon Isolated Branch Migration Execution (Initial Gate)

- **Date:** 2026-12-14
- **Status:** `BLOCKED — NO MIGRATION EXECUTED`
- **Detailed Report:** [02.4D-neon-isolated-branch-migration-execution-report.md](audit-reports/02.4D-neon-isolated-branch-migration-execution-report.md)
- **SHA-256 Manifest Verification:** All 4 SQL files (`20261214_01..03` and `20261214_R631_Rollback_Delta.sql`) matched the Phase 02.4.2 manifest byte-for-byte.
- **Blocker:** `neon`/`neonctl` CLI is not installed, no Neon API token or `dryrun-phase-02-2a` direct endpoint/credentials exist in the environment, and `.NET User Secrets` points to legacy `neondb`. Per Section 2 (*"If identity, connectivity, privileges or recovery readiness cannot be established, STOP and report BLOCKED"*), zero SQL was executed.
- **Confirmation:** Zero migrations executed; `dryrun-phase-02-2a`, `production`, and legacy `neondb` remain completely untouched.
- **Next Step:** Supply verified `dryrun-phase-02-2a` Neon metadata + ephemeral direct connection string (or run the frozen batches manually in Neon SQL Editor) to complete Phase 02.4D before Phase 02.4E review.

---

## Phase 02.4D (Blocker Resolution) — Local Dry-Run Runner Prepared

- **Date:** 2026-12-14
- **Status:** `RUNNER PREPARED — AWAITING USER TERMINAL EXECUTION` (Not Executed by Antigravity)
- **Blocker Resolved:** Antigravity's `run_command` subshell does not inherit `NEON_DRYRUN_DATABASE_URL` exported in the user's interactive Mac terminal, and persistent credential storage (`~/.zshenv`, `~/.zshrc`, User Secrets, `appsettings.json`) is prohibited.
- **Artifact Created:** `Cycle App/Cycle App/Data/Migrations/run-r631-neon-dryrun.sh` (`chmod +x`, `bash -n` validated).
- **Runner Safety Controls:**
  - Reads `NEON_DRYRUN_DATABASE_URL` strictly from inherited env without printing/logging/persisting credentials.
  - Verifies direct hostname `ep-proud-dust-bddo1hc6.c-8.us-east-2.aws.neon.tech` (rejects `-pooler`), database `cycle-maintenance`, role `cycle-maintenance_owner`, schema `public`, PG `16.16`, and requires interactive Neon Console branch confirmation (`dryrun-phase-02-2a`).
  - Verifies all 4 frozen SHA-256 checksums, runs `R631_01_PreMigration_Check.sql` (`44/3/91/149/47/0/89` + `0` operational rows), requires explicit `EXECUTE_DRYRUN_PHASE_02_4D` confirmation, executes `01` -> `02` -> `03` via `psql -v ON_ERROR_STOP=1` with in-memory `SET LOCAL migration.checksum` injection and per-step count/ledger assertions, runs `R631_02_PostMigration_Check.sql` (`46/3/98/156/50/0/92`, `3` `SchemaVersions` rows, `0` `ServiceHistory` rows), and writes sanitized logs to `docs/audit-reports/logs/`.
- **Confirmation:** Zero Neon connections or migrations executed from Antigravity; awaiting user's manual terminal execution and sanitized log output.

---

## Phase 02.4D (Runner Hardening) — Final Migration Runner Corrections

- **Date:** 2026-12-14
- **Status:** `RUNNER HARDENED & VALIDATED LOCALLY — AWAITING USER TERMINAL EXECUTION`
- **File Updated:** `Cycle App/Cycle App/Data/Migrations/run-r631-neon-dryrun.sh` (frozen SQL files untouched; all 4 SHA-256 checksums verified unchanged).
- **Corrections Implemented:**
  - Fixed `pg_is_in_recovery()::text` comparison from `'f'` to `'false'`.
  - Replaced `psql "${NEON_DRYRUN_DATABASE_URL}"` process-arg invocation with strict URL parsing (scheme, direct host, port 5432, db, role, non-empty password, reject override/duplicate/unexpected query params, require `sslmode` in `require`/`verify-ca`/`verify-full`) exporting temporary `PG*` libpq env vars (cleared on `EXIT` trap).
  - Enforced `PGOPTIONS="-c default_transaction_read_only=on"` for all verification queries, added schema `USAGE, CREATE` + table ownership checks, canonical definition checks, pre/post seeded reference data MD5 fingerprint comparison, and immediate pre-step SHA-256 re-verification.
- **Local Validation Results:** `bash -n` passed; 16/16 URL parser security tests passed; disposable local PG 16.16 end-to-end test passed (`'false'` recovery check, read-only DDL block, privilege/ownership check, `R631_01` -> `01..03` -> `R631_02`).
- **Subsequent Targeted Runner Fixes (2026-12-14):** Replaced direct `eval "$(python3 ...)"` with explicit exit-status + non-empty output checks; cleared all inherited libpq overrides (`PGHOSTADDR`, `PGSERVICE`, `PGSERVICEFILE`, `PGPASSFILE`, `PGOPTIONS`, `PGCHANNELBINDING`, etc.) before configuring target and validated `channel_binding`; updated `report_committed_state` to report `UNKNOWN` when DB is unavailable; upgraded `REF_FINGERPRINT_SQL` to hash complete `to_jsonb(...)` rows across all 8 reference tables; verified via 7/7 full-runner shell tests (mock `psql` + conflicting `PG*` env) that rejected URLs exit `1` with `0` `psql` invocations.
- **Confirmation:** Zero Neon connections or migrations executed; awaiting user's manual terminal execution.

---

## Phase 02.4E — Independent Post-Migration Verification & Acceptance

- **Date:** 2026-12-14
- **Status:** **`PASS`** (Independent Live Read-Only Verification Completed as `cycle_audit_reader`; Phase 03 `GO` Recommended)
- **Detailed Report:** [02.4E-post-migration-verification-and-acceptance-report.md](audit-reports/02.4E-post-migration-verification-and-acceptance-report.md)
- **Live Verification Evidence (`cycle_audit_reader` on `dryrun-phase-02-2a`):**
  - Initial run (`Cycle App/docs/audit-reports/logs/02.4E-readonly-verify-20261214T100843Z.log`): Verified `46|3|98|156|50|0|92` and failed on `R631_02_PostMigration_Check.sql:26` (`permission denied for table schemaversions`).
  - Controlled permission correction: `GRANT SELECT` on `public.schemaversions` and `public.servicehistory` granted to `cycle_audit_reader` (strictly read-only privilege fix; no migration re-execution or data changes).
  - Successful run (`Cycle App/docs/audit-reports/logs/02.4E-readonly-verify-20261214T101219Z.log`): Verified `cycle-maintenance|cycle_audit_reader|public|16.16 (529ab33)|false`, counts `46|3|98|156|50|0|92`, all 3 `SchemaVersions` SHA-256 ledger rows, `Tickets` completion/lock columns & constraints, `ServiceHistory` columns/6 `RESTRICT` FKs/indexes/triggers, `Cycles.Brand` & `Cycles.SerialNumber` nullable (`YES|YES`), `0` operational rows, `0` `ServiceHistory` rows, and identical seeded reference fingerprint `f34b7b2484ea5b87358a9bb0a84ce9d7`.
- **Known Limitation Preserved:** Atomic ticket completion + `ServiceHistory` insertion must be enforced in a single Phase 03 transaction (`BeginTransactionAsync` + `SELECT ... FOR UPDATE`).
- **Next Recommended Phase:** **Phase 03 — Backend API Implementation** (`GO`, awaiting explicit user approval; `production` remains untouched).

---

## Phase 03.0 — Backend Implementation Readiness & Execution Plan

- **Date:** 2026-12-14
- **Status:** `COMPLETED — PHASE 03.1 GO (Awaiting Explicit User Approval)` (Readiness & Planning Only; Zero Code or DB Changes)
- **Deliverables Created:**
  - [03.0-backend-implementation-readiness-report.md](audit-reports/03.0-backend-implementation-readiness-report.md)
  - [03.0-api-compatibility-and-implementation-matrix.md](audit-reports/03.0-api-compatibility-and-implementation-matrix.md)
  - [03.0-backend-implementation-roadmap.md](audit-reports/03.0-backend-implementation-roadmap.md)
  - [03.0-backend-test-plan.md](audit-reports/03.0-backend-test-plan.md)
- **Verified Findings:**
  - Backend: `.NET 10` (`net10.0`), `FastEndpoints 8.2.0`, `Dapper 2.1.79`, `Npgsql 10.0.3`, `JwtBearer 9.0.11`, `Argon2 1.3.1`, `MailKit 5.0.0`, `0` test projects.
  - Endpoints Inspected: `33` existing (`12` Compatible, `17` Partially Compatible, `4` Incompatible: `DeleteUserEndpoint`, `CreateUserEndpoint`, `CreateCycleEndpoint`, `UpdateTicketEndpoint`), plus `12` proposed new endpoints.
  - Critical Blockers: `.NET User Secrets` still targets legacy `neondb`; `DeleteUserEndpoint` hard-deletes; `CreateUserEndpoint` lacks `UserServiceCenters` assignment; `CreateCycle*` lacks required `Brand`; `UpdateTicketEndpoint` lacks `IsLocked` guard & `app.current_user_id` cancel context; `P0001` trigger exceptions map to `500` in `DatabaseExceptionMapper`.
- **Proposed Sequence:** `03.1` (DB access/exceptions) -> `03.2` (Users/Technicians) -> `03.3` (Customers/Bicycles) -> `03.4` (Ticket Lifecycle) -> `03.5` (Atomic Completion) -> `03.6` (ServiceHistory APIs) -> `03.7` (Dashboard/Misc) -> `03.8` (Integration/Security Tests) -> `03.9` (Acceptance).
- **Phase 03.1 Recommendation:** **GO** (awaiting explicit user approval; zero application code, config, or DB modifications made).

---

## Phase 03.1 — Database Access and Compatibility Foundations

- **Date:** 2026-12-14
- **Status:** `COMPLETED — PHASE 03.2 GO`
- **Detailed Reports:** [03.1-database-access-and-compatibility-foundations-report.md](audit-reports/03.1-database-access-and-compatibility-foundations-report.md) | [03.1-local-development-database-setup.md](audit-reports/03.1-local-development-database-setup.md)
- **Git Checkpoints & Branch (`feature/phase-03-canonical-backend`, not pushed):**
  - Committed Phase 01 (`174ef78`, 36 files): `chore(phase-01): authentication, role-based authorization, and secret-management hardening`
  - Committed Phase 02 (`9ea1321`, 21 files): `docs(phase-02): canonical schema delta migrations, dry-run validation, and audit logs`
  - Committed Phase 03.1 (`e9e43f5`, 15 files): `feat(phase-03.1): database access, transaction infrastructure and automated test foundations`
  - Committed Dependency Remediation (`efe32ec`, `Cycle App/Cycle App/Cycle App.csproj`): `fix(security): remediate vulnerable cryptography dependency and align authentication packages`
- **Local PostgreSQL 16.16 Provisioning:**
  - Initialized isolated cluster at `~/Library/Application Support/cycle-maintenance-pg16/data` (`127.0.0.1:5435`, `scram-sha-256`, superuser `cycle_pg_admin`).
  - Provisioned `cycle_maintenance_dev` and `cycle_maintenance_test` with Revision 6.3.1 + frozen delta migrations `20261214_01..03` (verified `46|3|98|156|50|0|92`, `3` `SchemaVersions` rows, `0` `ServiceHistory` rows on both).
  - Created least-privilege roles `cycle_app_runtime` (dev only) and `cycle_app_test_runtime` (test only); verified cross-DB isolation and negative privilege blocks (`schemaversions`, `CREATE TABLE`, `servicehistory` `UPDATE`/`DELETE`, `users` `DELETE`).
  - Updated `.NET User Secrets` `ConnectionStrings:DefaultConnection` to `cycle_maintenance_dev` (preserving `Jwt:Secret` & `Email:Password`); stored test connection string (`0600`) at `~/.config/cycle-maintenance-local/test-connection.txt`.
- **Backend, Test & Dependency Remediation:**
  - Added `CreateOpenConnectionAsync` and database target guards (`IDbConnectionFactory.cs`, `DbConnectionFactory.cs`), transaction-local `app.current_user_id` helper (`DbTransactionExtensions.cs`), `P0001` canonical trigger exception mapping (`ErrorCodes.cs`, `DatabaseExceptionMapper.cs`), `DeletedAt IS NULL` auth compatibility (`LoginEndpoint.cs`, `ForgotPasswordEndpoint.cs`), and `public partial class Program { }` (`Program.cs`).
  - Created `Cycle App.Tests` (`Microsoft.NET.Test.Sdk 17.13.0`, `xunit 2.9.3`, `xunit.runner.visualstudio 3.0.2`, `Microsoft.AspNetCore.Mvc.Testing 10.0.0`) with `DbConnectionFactoryTests`, `DbTransactionTests`, `DatabaseExceptionMapperTests`, and `ApiIntegrationTests` (`NoOpEmailService`).
  - Remediated `GHSA-jhxf-6qff-p2jg` (`CVE-2026-128145`, High, CVSS `7.5`): updated `Microsoft.AspNetCore.Authentication.JwtBearer` `9.0.11` → `10.0.16` and added explicit `Microsoft.Bcl.Cryptography` `10.0.16` (replacing transitive `10.0.2`).
- **Build, Test & Audit Verification (Post-Remediation):**
  - `dotnet restore "Cycle App.sln"`: Clean (`0` `NU1903` warnings).
  - `dotnet build "Cycle App.sln" --no-restore`: Succeeded (`0` errors, `11` pre-existing `CS0108` warnings).
  - `dotnet test "Cycle App.sln" --no-build`: Passed (`29/29` passed, `0` failed, `0` skipped).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages in `Cycle App` and `Cycle App.Tests`.
- **Local .NET 10 Runtime Security Maintenance (2026-12-14):**
  - Upgraded via Homebrew (`dotnet-sdk@10`): `.NET 10` SDK `10.0.404` → `10.0.405`; `Microsoft.NETCore.App` `10.0.15` → `10.0.16`; `Microsoft.AspNetCore.App` `10.0.15` → `10.0.16` (`.NET 11.0.100` SDK and `11.0.0` runtimes preserved).
  - Verified actual runtime selection (`64-bit .NET 10.0.16` in xUnit test host and `net10.0` rollForward in `Cycle App.runtimeconfig.json`), `0` build errors, `29/29` tests passing, and `0` vulnerable NuGet packages.
- **Remaining Security Notes:**
  - Existing JWTs issued prior to user deactivation (`IsActive = false` / `DeletedAt IS NOT NULL`) remain valid until expiry; active-user validation on authenticated requests is mandatory in Phase 03.2.
- **Next Recommended Phase:** **Phase 03.2 — Users, Technicians & Soft-Deactivation Compatibility** (`GO`, awaiting explicit user approval).

---

## Phase 03.2 — User and Technician Management

- **Date:** 2026-12-14
- **Status:** `COMPLETED & COMMITTED (d48c6fb) — PHASE 03.3 GO` (Local commit on `feature/phase-03-canonical-backend`, unpushed; `23` files: `17` modified, `6` new)
- **Detailed Report:** [03.2-user-and-technician-management-report.md](audit-reports/03.2-user-and-technician-management-report.md)
- **Implemented Changes (20 backend/test files):**
  - **Centralized JWT DB Validation:** Added `ITokenUserValidationService` / `TokenUserValidationService` wired into `JwtBearerEvents.OnTokenValidated` in `Program.cs` (validates user existence, `IsActive = TRUE`, `DeletedAt IS NULL`, and exact active DB role set match; fails closed with `503` on DB error).
  - **User Lifecycle & Soft-Deactivation:** Added shared `UserLifecycleHelper.cs`; updated `CreateUser*` (atomic tx + actor context, default `'MAIN'` `UserServiceCenters`, role/group/center validation, `Customer` exclusion, in-tx `AccountActivation` token), `UpdateUser*` (`FOR UPDATE` on `DeletedAt IS NULL`, omitted-vs-empty preservation, `IsActive = false` soft-deactivation), `DeleteUserEndpoint` (soft-deactivation `204` + token revocation, `404` on repeat), and `GetUser*` (`DeletedAt IS NULL` + `ServiceCenters`).
  - **Guards Enforced:** Admin self-deactivation/self-role-removal (`409`), concurrency-safe last-Admin protection via `pg_advisory_xact_lock(7303201)` (`409`), and open-ticket/service-centre removal guards (`409`, `FOR UPDATE OF t`).
  - **Technician & Auth Lifecycle:** Updated `Features/Misc/GetUsers/GetUsersEndpoint.cs` (`Employee`/`Technician` active role + active `UserServiceCenters`, `DeletedAt IS NULL`, non-Admin `Email = NULL` masking) and hardened `ActivateAccountEndpoint.cs` (`FOR UPDATE OF ut, u`, `DeletedAt IS NULL`) + `ResetPasswordEndpoint.cs` (`DeletedAt IS NULL`).
- **Build, Test & Audit Verification (2026-12-14 Final Phase 03.2 Closure):**
  - `dotnet build "Cycle App.sln" --no-restore`: `0` errors (`11` pre-existing `CS0108` warnings only, `0` new warnings).
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: `54/54` passed (`29` Phase 03.1 baseline + `25` Phase 03.2 tests, `0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages.
- **Stage A.4 & Stage D Completion:**
  - Provisioned idempotent `TEST_SECONDARY` service centre fixture (`Cycle App.Tests/Fixtures/seed-test-secondary-service-center.sql`) in `cycle_maintenance_test` as `cycle_pg_admin`; verified `ServiceCenterRemoval_BlocksRemovalWithOpenTicketAtCenter_AllowsUnrelatedOrTerminalCenterRemoval` (`409` on open ticket at `TEST_SECONDARY`, `200` on unrelated/terminal).
  - Implemented Stage D post-commit activation email delivery in `CreateUserEndpoint.cs` + `FrontendSettings.ActivationPath` + `CreateUserResponse.ActivationEmailSent` (pending accounts require valid email + configured activation path; immediate active accounts skip token/email; email failure after commit preserves committed account and reports `ActivationEmailSent = false`).
- **Stage C Lock-Order Correction:** Updated `ResetPasswordEndpoint.cs` and `ActivateAccountEndpoint.cs` to resolve `(TokenId, UserId)` first, lock `Users` (`FOR UPDATE`), lock `UserTokens` (`FOR UPDATE`), revalidate eligibility/token, and update atomically (`ConcurrentPasswordReset_Versus_AdminDeactivation_MaintainsConsistentState` passed).
- **Mandatory Carried-Forward Requirements Recorded in Roadmap (`03.0-backend-implementation-roadmap.md`):**
  - **Phase 03.4:** Mandatory `Users` row locking + post-lock revalidation in `CreateTicketEndpoint`, `UpdateTicketEndpoint`, and `TicketAssignments` against concurrent technician deactivation/role removal/service-centre removal.
  - **Phase 03.8:** Mandatory JWT revocation security review (password change/reset and role removal + restoration) and secure activation resend/recovery workflow.
  - **Phase 03.9:** Final review of the `11` pre-existing `CS0108` warnings.
  - **Phase 04 & Phase 05:** Angular `/activate` page, `Frontend:ActivationPath` config, pending-account UX, and E2E verification.
- **Local Git Checkpoint:** Committed **`d48c6fb`** (`feat(phase-03.2): canonical user and technician management with secure soft-deactivation`, `23` files, unpushed).
- **Next Recommended Phase:** **Phase 03.3 — Customers & Bicycles Compatibility** (`GO`, awaiting explicit user approval).

---

## Phase 03.3 — Customer and Bicycle Management

- **Date:** 2026-12-14
- **Status:** `COMPLETED — PHASE 03.4 GO` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.3-customer-and-bicycle-management-report.md](audit-reports/03.3-customer-and-bicycle-management-report.md)
- **Implemented Changes (26 backend/test files — 16 modified, 10 new):**
  - **Customers:** Updated `POST /api/customers` (`CustomerProfiles` + `PreferredContactChannel` + `Notes` + E.164 normalization), added `GET /api/customers` (paginated, parameterized `Search`, whitelisted `SortBy`, `DeletedAt IS NULL`), `GET /api/customers/{id}`, `PUT /api/customers/{id}` (`FOR UPDATE`, overposting protection), and `DELETE /api/customers/{id}` (open-ticket `409` guard, soft-deactivation preserving bicycles/history, `404` on repeat).
  - **Bicycles:** Updated `POST /api/cycles` (locks customer `FOR SHARE`, requires non-blank `Brand`, `Model`, `SerialNumber`, validates `BicycleType`, `idx_cycles_serial_unique` `409`), `GET /api/cycles` (adds `Brand`/specs/`DeletedAt IS NULL` filter + `CustomerId`/`Search`/`IsActive`, preserves `List<>` contract), added `GET /api/cycles/{id}`, `PUT /api/cycles/{id}` (full update validation, blocks `CustomerId` reassignment `409`, preserves `QrToken`), `DELETE /api/cycles/{id}` (open-ticket `409` guard, soft-deactivation, `404` on repeat), updated `GetCycleServiceInfoEndpoint` (`Brand`, `DeletedAt IS NULL`, `Statuses.Name`), and registered Dapper `DateOnlyTypeHandler` in `DbConnectionFactory`.
  - **Misc Lookups:** Added `IsActive = TRUE AND DeletedAt IS NULL` to `Features/Misc/GetCustomers` and `DeletedAt IS NULL` + `Brand` to `Features/Misc/GetCustomerCycles`.
- **Build, Test & Audit Verification:**
  - `dotnet build "Cycle App.sln" --no-restore`: `0` errors (`11` pre-existing `CS0108` warnings only, `0` new warnings).
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: `62/62` passed (`54` baseline + `8` new Phase 03.3 tests in `CustomerAndBicycleLifecycleTests.cs`, `0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages.
- **Next Recommended Phase:** **Phase 03.4 — Ticket Lifecycle Management** (`GO`, awaiting explicit user approval).

---

## Phase 03.4 — Ticket Lifecycle Management

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (473e1a0)` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.4-ticket-lifecycle-management-report.md](audit-reports/03.4-ticket-lifecycle-management-report.md)
- **Specification & Phase 03.3 Reconciliation:**
  - Created [cycle-maintenance-reconstructed-spec.md](implementation-specification/cycle-maintenance-reconstructed-spec.md) (preserving empty `cycle-maintenance-final-spec.md` untouched).
  - Reconciled `DELETE /api/customers/{id}` and `DELETE /api/cycles/{id}` to `Roles("Admin")` (`Employee`/`Technician` receive `403`).
- **Implemented Changes (16 Phase 03.4 files — 13 modified, 3 new):**
  - **Ticket Lifecycle & Global Lock Protocol:** Added `TicketLifecycleHelper.cs` (`CustomerProfiles → Cycles → Users → Admin Advisory Lock → Tickets → TicketAssignments`); updated `CreateTicketEndpoint` (locks customer/cycle `FOR SHARE`, locks assignee `Users FOR SHARE`, defaults to `New` & `'MAIN'`, allows `Assigned` only with eligible assignee, enforces non-Admin self-assignment only), `GetTicketsEndpoint`/`GetTicketById`/`GetAssignedTicketsEndpoint` (adds `Brand`, `IsLocked`, `FinalAmount`, `CompletedAt`, `CancelledAt`, `CancellationReason`, `ServiceCenterId`; preserves historical tickets after related entity deactivation; bounded pagination/sorting/search), `UpdateTicketEndpoint` (locks `Users FOR SHARE` then `Tickets FOR UPDATE` with bounded retry, enforces transition matrix, Admin-only reassignment, blocks locked/terminal tickets and `Completed`/`Delivered`/`Cancelled` transitions), and added `CancelTicketEndpoint` (`POST /api/tickets/{id}/cancel`, `Admin` only, mandatory `CancellationReason`, `BeginTransactionWithActorAsync`).
- **Build, Test & Audit Verification:**
  - `dotnet build "Cycle App.sln" --no-restore`: `0` errors (`11` pre-existing `CS0108` warnings only, `0` new warnings).
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: `70/70` passed (`62` baseline + `8` new Phase 03.4 tests in `TicketLifecycleTests.cs`, `0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages.
- **Git Checkpoint:** `473e1a0` — `feat(phase-03.4): canonical ticket lifecycle and concurrency-safe assignment` (16 files).
- **Next Recommended Phase:** **Phase 03.5 — Atomic Ticket Completion** (`GO`).

---

## Phase 03.5 — Atomic Ticket Completion

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (a43e7a4)` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.5-atomic-ticket-completion-report.md](audit-reports/03.5-atomic-ticket-completion-report.md)
- **Implemented Changes (3 files — 1 modified, 2 new):**
  - Added `POST /api/tickets/{id}/complete` (`CompleteTicketEndpoint.cs`, `ICompletionTransactionHook` + `NoOpCompletionTransactionHook` registered in `Program.cs`) enforcing `Ready for Collection` source status, `Admin` or assigned eligible technician authorization, manual `FinalAmount` (`0.00` to `9999999999.99`, max 2 decimals), global lock order (`CustomerProfiles -> Cycles -> Users -> Tickets`), and atomic `Tickets` lock + `TicketStatusHistory` + `ServiceHistory` snapshot insertion.
  - Added `TicketCompletionTests.cs` (`7` integration, fault-injection rollback, and concurrency tests).
- **Build, Test & Audit Verification:**
  - `dotnet build "Cycle App.sln" --no-restore`: `0` errors.
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: `77/77` passed (`70` baseline + `7` new, `0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages.
- **Git Checkpoint:** `a43e7a4` — `feat(phase-03.5): atomic ticket completion and immutable service history`.
- **Next Recommended Phase:** **Phase 03.6 — ServiceHistory Read APIs** (`GO`).

---

## Phase 03.6 — ServiceHistory Read APIs

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (5cbe203)` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.6-service-history-apis-report.md](audit-reports/03.6-service-history-apis-report.md)
- **Implemented Changes (6 files — 1 modified, 5 new):**
  - Added `ServiceHistoryDtos.cs`, `GetServiceHistoryEndpoint.cs` (`GET /api/service-history`), `GetCycleServiceHistoryEndpoint.cs` (`GET /api/cycles/{cycleId}/service-history`), and `GetCustomerServiceHistoryEndpoint.cs` (`GET /api/customers/{customerId}/service-history`) reading immutable snapshot columns with `Admin` full access vs `Employee`/`Technician` `(TechnicianId = currentUserId OR CompletedBy = currentUserId)` scoping and `CustomerPhone` masking.
  - Updated `GetCycleServiceInfoEndpoint.cs` (`PreviousServices`) to read from `ServiceHistory` instead of `Tickets`.
  - Added `ServiceHistoryApiTests.cs` (`3` integration tests).
- **Build, Test & Audit Verification:**
  - `dotnet build "Cycle App.sln" --no-restore`: `0` errors (`11` pre-existing `CS0108` warnings only, `0` new warnings).
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: `80/80` passed (`77` baseline + `3` new, `0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: `0` vulnerable packages.
- **Git Checkpoint:** `5cbe203` — `feat(phase-03.6): authorized immutable service history retrieval`.
- **Next Recommended Phase:** **Phase 03.7 — Dashboard & Misc Read Endpoints** (`GO`).

---

## Phase 03.7 — Dashboard and Miscellaneous APIs

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (540a0f4)` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.7-dashboard-and-miscellaneous-apis-report.md](audit-reports/03.7-dashboard-and-miscellaneous-apis-report.md)
- **Implemented Changes (7 files — 6 modified, 1 new):**
  - Fixed `GetDashboardSummaryEndpoint` (`DeletedAt IS NULL`, `CustomerProfiles`/`Cycles` active counts, all 6 open statuses in `PendingTickets`), `GetDashboardTicketsEndpoint` (removed non-existent `t.CompanyName`, preserved historical tickets via `CustomerProfiles`, masked `ContactPhone`/`ContactEmail` for non-Admin), `GetStatusesEndpoint` & `GetPrioritiesEndpoint` (`IsActive = TRUE`), `GetCyclesEndpoint` & `GetCustomerCyclesEndpoint` (active non-deleted `CustomerProfiles` join), and added `DashboardAndMiscTests.cs` (`2` integration tests).
- **Build, Test & Audit Verification:** `0` errors (`11` pre-existing `CS0108`), `82/82` passed (`0` failed, `0` skipped, `.NET 10.0.16`), `0` vulnerable packages.
- **Git Checkpoint:** `540a0f4` — `feat(phase-03.7): canonical dashboard and miscellaneous read APIs`.
- **Next Recommended Phase:** **Phase 03.8 — Backend Integration and Security Hardening** (`GO`).

---

## Phase 03.8 — Backend Integration and Security Hardening

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (d66e408, 2f5bf00)` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.8-backend-integration-and-security-testing-report.md](audit-reports/03.8-backend-integration-and-security-testing-report.md)
- **Implemented Changes:**
  - Added and executed additive migration `20261214_04_R631_UsersTokenVersion.sql` (`e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df`) + rollback (`7ab01d5a8eaefddef9a7a1b08a8e2e34650bfe73f46f77955f601f24ba099a47`) on disposable DB, `cycle_maintenance_dev`, and `cycle_maintenance_test`.
  - Implemented `ver` claim issuance (`JwtService`, `LoginEndpoint` with `FOR SHARE`), validation (`TokenUserValidationService`), and atomic `TokenVersion` increments (`ResetPasswordEndpoint`, `UpdateUserEndpoint`, `UserLifecycleHelper`).
  - Implemented `POST /api/users/{id}/resend-activation` (`Admin` only) and `POST /api/auth/resend-activation` (enumeration-safe `200 OK`, `"ActivationResendPolicy"`, persistent 5m cooldown / 5-per-24h cap in `UserTokens`, post-commit email).
  - Added `TokenVersionAndActivationRecoveryTests.cs` (`4` tests).
- **Build, Test & Audit Verification:** `0` errors (`11` pre-existing `CS0108`), `86/86` passed (`0` failed, `0` skipped, `.NET 10.0.16`), `0` vulnerable packages.
- **Git Checkpoints:** `d66e408` (3 files), `2f5bf00` (14 files).
- **Next Recommended Phase:** **Phase 03.9 — Final Backend Acceptance** (`GO`).

---

## Phase 03.9 — Final Backend Acceptance

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (8b64b36) — PHASE 04 GO` (`feature/phase-03-canonical-backend`)
- **Detailed Report:** [03.9-final-backend-acceptance-report.md](audit-reports/03.9-final-backend-acceptance-report.md)
- **Implemented Changes (11 files modified):**
  - Resolved all `11` pre-existing `CS0108` warnings via explicit `public new class Response` declarations across `DashBoards/*`, `Misc/*`, and `Tickets/GetAssignedTickets` without altering serialized contracts.
- **Build, Test & Audit Verification:**
  - `dotnet build "Cycle App.sln" --no-restore`: **`0` Error(s), `0` Warning(s)**.
  - `dotnet test "Cycle App.sln" --no-build --verbosity normal`: **`86/86` passed** (`0` failed, `0` skipped, `.NET 10.0.16`).
  - `dotnet list "Cycle App.sln" package --vulnerable --include-transitive`: **`0` vulnerable packages**.
- **Git Checkpoint:** `8b64b36` — `chore(phase-03.9): final backend acceptance and frontend handoff`.
- **Final Verdict & Next Recommended Phase:** **`PASS` — Phase 04 (Angular Frontend Integration) `GO`**.

---

## Phase 04 — Angular Frontend Integration

- **Date:** 2026-12-14
- **Status:** `COMPLETED — COMMITTED (PHASE 05 GO)` (`/Users/shyamsv/Desktop/cycle`, branch `resetpassword`)
- **Detailed Report:** [04-angular-frontend-integration-report.md](audit-reports/04-angular-frontend-integration-report.md)
- **Implemented Changes (12 files in `/Users/shyamsv/Desktop/cycle`):**
  - **04.1 Auth & Activation:** Fixed `AuthService.userRole` default to `null`; added `activateAccount`, `resendActivation`, `/activate` & `/activate/:token` routes, `ActivateAccountComponent`, and `authInterceptor` updates.
  - **04.2–04.4 Canonical Services & Models:** Added `UserService.resendActivation`, full `CustomerService` CRUD (`isGetAvailable = true`), `CycleService` detail/update/delete, `TicketService` `completeTicket`/`cancelTicket`/`ALLOWED_TICKET_TRANSITIONS`, `ServiceHistoryService`, `DashboardService`, and canonical DTOs in `api.models.ts`.
  - **Tests:** Added `phase04-integration.spec.ts` (`6` contract tests).
- **Build & Test Verification:** `ng build` (`PASS`, `5.504s`), `ng test --watch=false` (`72/72` passed across `12` test files, `0` failed).
- **Next Recommended Phase:** **Phase 05 — End-to-End Integration & Browser Verification** (`GO`).

---

## Phase 05 — End-to-End Integration and Browser Verification

- **Date:** 2026-12-15
- **Status:** `CONDITIONAL PASS — UI WIRED & PUBLIC/AUTH BROWSER VERIFIED` (`/Users/shyamsv/Desktop/cycle`, branch `resetpassword`)
- **Detailed Report:** [05-end-to-end-integration-and-browser-verification-report.md](audit-reports/05-end-to-end-integration-and-browser-verification-report.md)
- **Implemented UI & Fixes (11 files committed in `/Users/shyamsv/Desktop/cycle`):**
  - Fixed `AuthService.loginAdmin` URL slash and removed fabricated local-credential fallback; added zoneless `ChangeDetectorRef.markForCheck()` in `AdminLoginComponent`; converted `ActivateAccountComponent` state to signals; added Admin Resend Activation button in `TechniciansListComponent`; added Complete & Lock + Admin Cancel modals in `ServicesListComponent`; created `ServiceHistoryListComponent` (`/service-history`) and menu link; wired `DashboardService.getSummary()` in `ServiceDashboardComponent`.
- **Verification:**
  - Backend: `86/86` tests passed, `0` errors, `0` warnings, `0` vulnerable NuGet packages.
  - Frontend: `ng build` PASS (`5.502s`), `ng test --watch=false` (`12/12` files, `72/72` passed), `npm audit --omit=dev` (`10` pre-existing advisories).
  - Browser E2E (`http://localhost:4200` → `http://localhost:5277`): Verified unauthenticated redirect, `401` login without fallback, `/activate` resend `200`, `/forgot-password` `200`, CORS, desktop/mobile layout; authenticated browser journey blocked by lack of disclosed dev Admin credentials and `execute_url` timeout on final re-check.
- **Next Recommended Phase:** **Phase 06** (`CONDITIONAL GO` — complete authenticated browser smoke test with provisioned dev/staging Admin & triage `npm audit` before deployment).

---

## Phase 05.6 — Acceptance Closure

- **Date:** 2026-12-15
- **Status:** `COMPLETED — COMMITTED (fe99af2) — PHASE 06 GO` (`/Users/shyamsv/Desktop/cycle`, branch `resetpassword`)
- **Detailed Report:** [05.6-acceptance-closure-report.md](audit-reports/05.6-acceptance-closure-report.md)
- **Implemented Changes (`7` files committed in `fe99af2`):**
  - Fixed `BicyclesListComponent` & `CreateCycleRequest`/`CreateCycleResponse` (`src/app/pages/bicycles/bicycles-list.component.ts`, `src/app/models/api.models.ts`, `bicycles-list.component.spec.ts`, `cycle.service.spec.ts`) so `POST /api/cycles` sends `brand`, `model`, and `serialNumber` separately.
  - Stabilized `PosthogService` tests (`src/app/services/posthog.service.ts`, `src/app/services/posthog.service.spec.ts`) via `POSTHOG_SDK` `InjectionToken` (`3/3` consecutive parallel `72/72` passes).
  - Ran `npm audit fix` (`package-lock.json`, `10 → 7` advisories; remaining `1` high is SSR-only `@angular/router`).
- **Verification:**
  - Provisioned synthetic dev accounts (`Admin`, `Technician`, `Customer`) on `cycle_maintenance_dev` and verified all 7 live Chrome E2E steps (`401`/`200` login, `/dashboard`, Customer, Bicycle, Ticket completion/lock, Admin cancel, `/service-history`, Technician guard & phone masking); deleted scratch files and stopped temporary daemons.
  - Backend (`8b64b36`): `86/86` tests passed, `0` errors, `0` warnings, `0` vulnerable NuGet packages; frozen migration SHA-256 hashes unchanged.
  - Frontend (`fe99af2`): `npm ci`, `ng build` PASS, `ng test --watch=false` (`12/12` files, `72/72` passed).
- **Next Recommended Phase:** **Phase 06** (`GO`).

---

## Phase 06A — Production Readiness and Staging Preparation

- **Date:** 2026-12-15
- **Status:** `PASS (LOCAL READINESS COMPLETE) — STOPPED AT EXTERNAL STAGING / NEON GATE (06B)`
- **Detailed Report:** [06A-production-readiness-and-staging-preparation-report.md](audit-reports/06A-production-readiness-and-staging-preparation-report.md)
- **Implemented Changes (`5` files committed in `/Users/shyamsv/Desktop/cycle` @ `380697d`):**
  - Removed unused `primeclt` (`npm uninstall primeclt`, `96` transitive packages removed; `npm audit --omit=dev` reduced `7 → 2`: `1` low `quill`, `1` high SSR-only `@angular/router`).
  - Fixed `NG0100` (`isLoadingCycles = signal<boolean>(false)`) in `service-form.component.ts` and wired Admin-only Deactivate (`DELETE /api/customers/{id}`, `DELETE /api/cycles/{id}`) in `customers-list.component.ts` and `bicycles-list.component.ts`.
  - Created secret-free release artifacts in `docs/release/`: `backend.env.production.template`, `frontend.config.production.template.json`, `06.2-database-rollout-and-recovery-plan.md`, `06.3-release-manifest-and-checklist.md`.
- **Verification:**
  - Backend (`8b64b36`): `86/86` tests passed, `0` errors, `0` warnings, `0` vulnerable NuGet packages; all `6` frozen R631 SHA-256 hashes verified unchanged.
  - Frontend (`380697d`): `ng build` PASS (`2.82 MB` initial total) + **3 consecutive `72/72` test runs** (`12/12` files).
  - Local Production-Like Check: `dist/admin-cy/browser` SPA refresh routing (`200` on 5 routes) + Release API CORS (`http://localhost:4200`) + `cycle_app_runtime` least-privilege check (`schemaversions` denied).
- **Next Recommended Phase:** **Phase 06B** (`CONDITIONAL GO` — awaiting explicit approval of residual risks, external staging/Neon target, and optional Swagger/test-endpoint gating).

---

## Phase 06B.1 — Local Final Hardening & Phase 06B.2 Gate

- **Date:** 2026-12-15
- **Status:** `06B.1 PASS (COMMITTED 77cc0f9 / 95158d8) — STOPPED AT 06B.2 EXTERNAL GATE`
- **Detailed Report:** [06B.1-local-hardening-and-06B.2-gate-report.md](audit-reports/06B.1-local-hardening-and-06B.2-gate-report.md)
- **Implemented Changes:**
  - **Backend (`77cc0f9`):** Gated Swagger UI/JSON and `/api/test*` routes in non-Development (`Production`/`Staging` return `404`), added anonymous minimal `/health` (`{"status":"healthy"}`), and added `4` regression tests in `ProductionHardeningTests.cs` (`90/90` tests passing, `0` warnings, `0` errors, `0` vulnerable NuGet packages).
  - **Frontend (`95158d8`):** Removed unused `quill` (`package.json`, `package-lock.json`, `angular.json`); `npm audit --omit=dev` reduced `2 → 1` (only SSR-only `@angular/router 21.2.22`); `npm ci`, `ng build`, and 3 consecutive `72/72` test runs passed.
- **Gate / Next Action:** Stopped at `06B.2` because `neonctl`, `render`, and `netlify` CLIs are not installed and no scoped external credentials are available in this environment.

---

## Phase 06B.2 — External Neon Read-Only Catalog Verification & Render/Netlify Gate

- **Date:** 2026-12-15
- **Status:** `NEON READ-ONLY CATALOG VERIFIED — BLOCKED ON RENDER/NETLIFY & OPERATOR PRECHECK`
- **Detailed Report:** [06B.2-external-verification-and-gate-report.md](audit-reports/06B.2-external-verification-and-gate-report.md)
- **Verified Neon Production (`production` branch `br-crimson-heart-bd1eo6we`, `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`, `cycle_audit_reader`, `BEGIN READ ONLY`):**
  - Exact object-by-object match vs `dbcreation/Revision_6.3.1_Final_Schema.sql`: `2` extensions, `44` tables, `535` columns (`pg_attribute`), `259` constraints (`91` FKs), `149` indexes, `3` views, `47` enabled triggers (`0` disabled), `89` functions (`58` exact match, `31` `pgcrypto` platform symbol diffs), and all `8` reference table counts.
  - Confirmed `schemaversions`, `servicehistory`, `6` ticket completion/lock columns, and `users.tokenversion` are absent; pending migrations = `01 → 02 → 03 → 04`.
  - Generated operator read-only precheck script [06B.2-operator-production-prechecks.sql](release/06B.2-operator-production-prechecks.sql) and derived exact post-04 expected counts (`46` tables, `3` views, `98` FKs, `275` constraints, `156` indexes, `50` triggers, `92` functions, `Users.TokenVersion` `NOT NULL DEFAULT 1` + `chk_users_tokenversion_positive`).
- **Remaining Gate Before `06B.3A–06B.3D`:** Operator execution of `06B.2-operator-production-prechecks.sql`, Render/Netlify dashboard or CLI evidence, and formal acceptance of `@angular/router 21.2.22` SSR-only residual risk.

---

## Phase 07 — Client Demo Acceptance, Git Repository Hygiene & Technical Handover

- **Date:** 2026-12-15
- **Status:** `COMPLETED — CLIENT DEMO GO (DEPLOYMENT EXPLICITLY DEFERRED)`
- **Detailed Report:** [07-client-demo-and-handover-report.md](audit-reports/07-client-demo-and-handover-report.md)
- **Changes & Handover Artifacts:**
  - Updated `.gitignore` in both repos (backend allows `docs/` and `dbcreation/` while ignoring `.DS_Store`, `*.log`, `docs/audit-reports/logs/`, local secrets, and DB dumps; frontend ignores `Library/`, `*.log`, `*.local.json`, `.env*`).
  - Created `README.md`, `docs/README.md`, `docs/CLIENT-DEMO-GUIDE.md`, `docs/REPOSITORY-FILE-MANIFEST.md`, and `Cycle App/Cycle App/Data/Migrations/README.md`.
  - Marked Phase 06B external staging/deployment (`06B.3A–06B.6`) as explicitly deferred to operator-managed rollout.
- **Verification:** Backend `90/90` tests (`0` warnings/errors, `0` vulnerable NuGet packages); Frontend `ng build` PASS + `72/72` tests PASS on `Node v24.21.0`; frozen checksums and secret scan `CLEAN`.

---

## Phase 07.1 — Final Git Handover Verification

- **Date:** 2026-12-15
- **Status:** `COMPLETED — REPOSITORY HANDOVER GO (DEPLOYMENT DEFERRED)`
- **Detailed Report:** [07.1-final-git-handover-report.md](audit-reports/07.1-final-git-handover-report.md)
- **Changes & Verification:**
  - Committed backend UTF-8 BOM normalization (`8a72812`), portable `Revision_6.3.1_Test_Harness.py` (`0ae5009`), and frontend `BicycleDetailComponent` signal refactor (`5d0b445`).
  - Preserved local `public/config.json` override and outdated `ROUTES-PAGES-API-AUDIT.md` outside Git.
  - Verified clean-clone builds & tests in both repos (`90/90` backend, `72/72` frontend on `Node v24.21.0`), tracked DB/migration/validation/runner files, frozen SHA-256 hashes, and `CLEAN_SECRETS` scan.

---

## Database Connection Verification & Anonymous User Creation

- **Date:** 2026-12-15
- **Status:** `IMPLEMENTED & TESTED (94/94) — DEVELOPMENT RUNTIME GUARDED BY USER SECRETS -> NEON`
- **Prompt:** [database-connection-verification-and-anonymous-user-creation.md](implementation-prompts/database-connection-verification-and-anonymous-user-creation.md)
- **Findings & Changes:**
  - Verified User Secrets `ConnectionStrings:DefaultConnection` points to Neon `production` (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech:5432`, `cycle-maintenance`, `PostgreSQL 16.16`), which `DbConnectionFactory` intentionally blocks in `Development` (`InvalidOperationException` -> HTTP 500).
  - Enabled `AllowAnonymous()` on `POST /api/users` in `Development`/`Testing` only (`CreateUserEndpoint.cs`), blocking anonymous `Admin` role assignment (`403`) and avoiding `BeginTransactionWithActorAsync(Guid.Empty)` (`ArgumentException` HTTP 500).
  - Added `4` tests in `AnonymousUserCreationTests.cs`; `dotnet test` passed **`94/94`** against local `cycle_maintenance_test`.
