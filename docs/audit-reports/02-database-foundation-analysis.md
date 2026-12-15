# Phase 02 — Database Foundation Analysis & Migration Plan

**Date:** 2026-12-09  
**Backend Project:** `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/Cycle App/Cycle App`  
**Frontend Project:** `/Users/shyamsv/Desktop/cycle`  
**Database:** Neon PostgreSQL 18.7 (`neondb`, `public` schema) — inspected in read-only transaction mode (`readonly=True`)

---

## 1. Executive Summary

A live, strictly read-only inspection of the Neon PostgreSQL 18.7 database (`neondb`, `public` schema) and the .NET 10 / Dapper backend confirmed **16 base tables**, **0 triggers**, and **37 `pgcrypto` functions**. All core user, role, customer, cycle, and ticket tables are active and populated, while `servicehistory`, `audithistory`, `servicecenters`, and `servicecenterusers` currently hold `0` rows and have no backend endpoint references.

Comparing the live database against the approved business requirements identified key structural gaps:
- `customers` lacks `customertype` (`WalkIn` / `Appointment`) and soft-deactivation audit columns (`deactivatedat`, `deactivatedby`), and currently contains **1 duplicate phone number** and **1 duplicate non-null email**.
- `cycles` lacks mandatory `brand` and 7 optional bicycle specification fields, has nullable `customerid` and `serialnumber` columns (though `0` nulls exist in the 19 live rows), and already enforces `ux_cycles_serialnumber` (`WHERE serialnumber IS NOT NULL`).
- `tickets` lacks `finalamount` (`NUMERIC(12,2)`), `completedat`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked`, `fk_tickets_createdby`, and all secondary indexes.
- `ticketstatushistory`, `servicecategories`, and `servicecatalogue` do not exist.
- `servicehistory` (`0` rows) lacks `customerid`, `finalamount`, immutable snapshot columns, and a unique constraint on `ticketid`.

This report defines an 8-step, additive, transaction-wrapped SQL migration plan (`001`–`008`) with paired rollback scripts and pre-migration validation queries. **No database modifications or migrations were executed.**

---

## 2. Actual Database Schema Inventory

| Table | Rows | Primary Key | Foreign Keys | Unique Indexes / Constraints |
| --- | ---: | --- | --- | --- |
| `users` | 5 | `id` (`uuid`) | — | `ux_users_email` (where `email IS NOT NULL`), `ux_users_phonenumber` |
| `usertokens` | 10 | `id` (`uuid`) | `userid -> users(id)` (`CASCADE`) | `ux_usertokens_tokenhash_tokentype` |
| `roles` | 2 | `id` (`uuid`) | — | `ux_roles_name` (`Admin`, `Employee`) |
| `userroles` | 5 | `id` (`uuid`) | `userid -> users(id)`, `roleid -> roles(id)` (`CASCADE`) | `uq_userroles_user_role` (`userid, roleid`) |
| `groups` | 2 | `id` (`uuid`) | — | `ux_groups_name` (`Admin Team`, `Service Team`) |
| `usergroups` | 4 | `id` (`uuid`) | `userid -> users(id)`, `groupid -> groups(id)` (`CASCADE`) | `uq_usergroups_user_group` (`userid, groupid`) |
| `customers` | 22 | `id` (`uuid`) | — | PK only |
| `cycles` | 19 | `id` (`uuid`) | `customerid -> customers(id)` (`SET NULL`) | `ux_cycles_qrtoken`, `ux_cycles_serialnumber` (`WHERE serialnumber IS NOT NULL`) |
| `tickets` | 21 | `id` (`uuid`) | `customerid`, `cycleid`, `statusid`, `priorityid`, `updatedby` (`NO ACTION`); `assigneeid -> users(id)` (`SET NULL`). **No FK on `createdby`** | PK only (no secondary indexes) |
| `statuses` | 5 | `id` (`uuid`) | — | `ux_statuses_name` (`New`, `Assigned`, `In Progress`, `Completed`, `Cancelled`) |
| `priorities` | 4 | `id` (`uuid`) | — | `ux_priorities_name` (`Low`, `Medium`, `High`, `Critical`) |
| `demorequests` | 4 | `id` (`uuid`) | `servicecenterid -> servicecenters(id)` (`SET NULL`), `statusid -> statuses(id)` (`SET NULL`) | PK only |
| `audithistory` | 0 | `id` (`uuid`) | `userid -> users(id)` (`SET NULL`) | PK only |
| `servicecenters` | 0 | `id` (`uuid`) | — | PK only |
| `servicecenterusers` | 0 | `id` (`uuid`) | `servicecenterid -> servicecenters(id)`, `userid -> users(id)` (`CASCADE`) | `uq_servicecenterusers` (`servicecenterid, userid`) |
| `servicehistory` | 0 | `id` (`uuid`) | `cycleid`, `statusid` (`NO ACTION`), `technicianid -> users(id)` (`SET NULL`), `ticketid -> tickets(id)` (`SET NULL`) | PK only |

### Key Business Table Columns (Verified Types, Nullability & Defaults)

- **`customers`**: `id` (`uuid`, PK, `gen_random_uuid()`), `name` (`varchar(200)`, `NOT NULL`), `phonenumber` (`varchar(20)`, `NOT NULL`), `email` (`varchar(255)`, `NULL`), `address` (`text`, `NULL`), `isactive` (`bool`, `NOT NULL`, `true`), `createdat` (`timestamptz`, `NOT NULL`, `now()`), `updatedat` (`timestamptz`, `NULL`).
- **`cycles`**: `id` (`uuid`, PK, `gen_random_uuid()`), `customerid` (`uuid`, `NULL`), `model` (`varchar(150)`, `NOT NULL`), `serialnumber` (`varchar(100)`, `NULL`), `qrtoken` (`uuid`, `NOT NULL`, `gen_random_uuid()`), `isactive` (`bool`, `NOT NULL`, `true`), `createdat` (`timestamptz`, `NOT NULL`, `now()`), `updatedat` (`timestamptz`, `NULL`).
- **`tickets`**: `id` (`uuid`, PK, `gen_random_uuid()`), `customerid` (`uuid`, `NOT NULL`), `cycleid` (`uuid`, `NOT NULL`), `companyname` (`varchar(200)`, `NULL`), `statusid` (`uuid`, `NOT NULL`), `priorityid` (`uuid`, `NOT NULL`), `assigneeid` (`uuid`, `NULL`), `contactphone` (`varchar(20)`, `NOT NULL`), `contactemail` (`varchar(255)`, `NULL`), `description` (`text`, `NULL`), `createdat` (`timestamptz`, `NOT NULL`, `now()`), `updatedat` (`timestamptz`, `NULL`), `createdby` (`uuid`, `NULL`), `updatedby` (`uuid`, `NULL`), `udf1`..`udf10` (`text`, `NULL`).
- **`servicehistory`**: `id` (`uuid`, PK, `gen_random_uuid()`), `cycleid` (`uuid`, `NOT NULL`), `ticketid` (`uuid`, `NULL`), `technicianid` (`uuid`, `NULL`), `statusid` (`uuid`, `NOT NULL`), `servicedate` (`timestamptz`, `NOT NULL`, `now()`), `nextservicedate` (`timestamptz`, `NULL`), `servicenotes` (`text`, `NULL`), `createdat` (`timestamptz`, `NOT NULL`, `now()`).
- **`audithistory`**: `id` (`uuid`, PK, `gen_random_uuid()`), `userid` (`uuid`, `NULL`), `entityname` (`varchar(100)`, `NOT NULL`), `entityid` (`uuid`, `NULL`), `action` (`varchar(100)`, `NOT NULL`), `oldvalue` (`jsonb`, `NULL`), `newvalue` (`jsonb`, `NULL`), `createdat` (`timestamptz`, `NOT NULL`, `now()`).

---

## 3. Existing Entity Relationships

```mermaid
erDiagram
    users ||--o{ userroles : "has"
    roles ||--o{ userroles : "assigned"
    users ||--o{ usergroups : "member"
    groups ||--o{ usergroups : "contains"
    users ||--o{ usertokens : "owns"
    users ||--o{ audithistory : "actors"
    users ||--o{ servicecenterusers : "belongs"
    servicecenters ||--o{ servicecenterusers : "has"
    servicecenters ||--o{ demorequests : "receives"
    statuses ||--o{ demorequests : "tracks"

    customers ||--o{ cycles : "owns (SET NULL)"
    customers ||--o{ tickets : "requests (NO ACTION)"
    cycles ||--o{ tickets : "serviced_in (NO ACTION)"
    statuses ||--o{ tickets : "status (NO ACTION)"
    priorities ||--o{ tickets : "priority (NO ACTION)"
    users ||--o{ tickets : "assignee (SET NULL)"
    users ||--o{ tickets : "updatedby (NO ACTION)"

    cycles ||--o{ servicehistory : "history (NO ACTION)"
    tickets ||--o{ servicehistory : "originates (SET NULL)"
    users ||--o{ servicehistory : "technician (SET NULL)"
    statuses ||--o{ servicehistory : "status (NO ACTION)"
```

---

## 4. Existing Backend Database Dependencies

All database access uses **Dapper 2.1.79** and **Npgsql 10.0.3** via `IDbConnectionFactory` (`DbConnectionFactory.cs`), with SQL embedded directly in FastEndpoints `HandleAsync` methods.

- **Transactions:** `BeginTransactionAsync` / `BeginTransaction` is used only in `CreateUserEndpoint.cs`, `UpdateUserEndpoint.cs`, `ForgotPasswordEndpoint.cs`, and `ResetPasswordEndpoint.cs`.
- **Customers:** `CreateCustomerEndpoint.cs` inserts `Name`, `PhoneNumber`, `Email`, `Address`. `GetCustomersEndpoint.cs` (`GET /api/misc/customers`) and `GetDashboardSummaryEndpoint.cs` query `Customers` without filtering `IsActive = TRUE`.
- **Bicycles (`Cycles`):** `CreateCycleEndpoint.cs` inserts `CustomerId`, `Model`, `SerialNumber`. `GetCyclesEndpoint.cs` (`GET /api/cycles`) does not filter `IsActive = TRUE`. `GetCycleServiceInfoEndpoint.cs` **hardcodes 3 `StatusId` GUIDs** (`New`, `Assigned`, `In Progress`) and reads `PreviousServices` from `Tickets` (`OFFSET 1`) instead of `ServiceHistory`.
- **Tickets:** `CreateTicketEndpoint.cs` validates `Cycles.CustomerId = @CustomerId AND IsActive = TRUE` and inserts `UDF1..UDF10`. `GetTicketsEndpoint.cs`, `GetTicketById.cs`, and `GetAssignedTicketsEndpoint.cs` join `Customers`, `Cycles`, `Statuses`, `Priorities`, and `Users`. `UpdateTicketEndpoint.cs` uses `COALESCE` updates without checking completion lock or writing status history.
- **Users:** `DeleteUserEndpoint.cs` hard-deletes from `Users`, `UserRoles`, `UserGroups` instead of soft-deactivating (`IsActive = FALSE`).
- **Authentication:** `LoginEndpoint.cs`, `ForgotPasswordEndpoint.cs`, `ResetPasswordEndpoint.cs`, `ActivateAccountEndpoint.cs` depend on `Users`, `Roles`, `UserRoles`, `Groups`, `UserGroups`, and `UserTokens`.
- **Unused Tables:** `audithistory`, `servicehistory`, `servicecenters`, and `servicecenterusers` have **0 references** in backend code.

---

## 5. Data Integrity Findings

Live non-PII aggregate checks on `neondb` confirmed:
1. **Duplicate Customer Contact Data:** `customers` (22 rows) has **1 duplicate `phonenumber`** (both exact and `LOWER(TRIM(phonenumber))`) and **1 duplicate non-null `email`** (`LOWER(TRIM(email))`). `0` inactive customers.
2. **Cycles Data:** All `19` rows have non-null `customerid`, non-empty `serialnumber`, and `isactive = TRUE`. `ux_cycles_serialnumber` already enforces uniqueness on non-null `serialnumber` values.
3. **Tickets Data:** `21` rows (`Assigned`: 5, `Cancelled`: 3, `Completed`: 6, `In Progress`: 6, `New`: 1). `2` rows have `assigneeid IS NULL`; `1` row has `createdby IS NULL`; `0` orphan `createdby` values.
4. **Missing FK & Secondary Indexes:** `tickets.createdby` has no FK constraint; `tickets`, `cycles`, `servicehistory`, and `audithistory` lack secondary indexes for common filter/join columns.

---

## 6. Approved Requirements Comparison

| Approved Requirement | Current DB State | Gap / Action |
| --- | --- | --- |
| **Customers** (walk-in & appointment, create/view/edit/deactivate, never hard-delete) | Has `isactive`, `createdat`, `updatedat`; lacks `customertype`, `deactivatedat`, `deactivatedby` | Add `customertype` (`WalkIn` default), `deactivatedat`, `deactivatedby` |
| **Bicycles** (`Brand`, `Model`, `SerialNumber` mandatory; optional specs; customer ownership; never hard-delete) | Has `model` (`NOT NULL`), `serialnumber` (`NULL`), `customerid` (`NULL`), `ux_cycles_serialnumber`, `isactive`; lacks `brand` and 7 optional specs | Add `brand` (backfill then `NOT NULL`), 7 optional spec columns, `deactivatedat`, `deactivatedby`; set `customerid` & `serialnumber` `NOT NULL`; `ON DELETE RESTRICT` |
| **Tickets** (1 technician via `Employee` role, manual `FinalAmount`, completed lock, no reopen, status history) | Has `assigneeid`; lacks `finalamount`, `completedat`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked`, `fk_tickets_createdby`; no status history table | Add completion/amount/lock columns + `fk_tickets_createdby`; create `ticketstatushistory` |
| **Service History** (permanent snapshot on completion, transactional, no duplicates per ticket) | `servicehistory` (`0` rows) lacks `customerid`, `finalamount`, snapshot columns, unique `ticketid` | Extend `servicehistory` with snapshot columns, `customerid`, `finalamount`, and `ux_servicehistory_ticketid` |
| **Service Catalogue** (DB-backed, Admin-managed services & categories, no auto-pricing) | Missing | Create `servicecategories` and `servicecatalogue` |
| **Future Features** (Appointments & Payments) | Not implemented | Prepare `customers.customertype` and `finalamount` columns only |

---

## 7. Proposed Database Changes

### 7.1 Baseline Schema Documentation
- **Current Schema:** Only 1 index patch (`20261129_AddUserTokensPasswordResetIndexes.sql`) exists in `Data/Migrations/`.
- **Proposed Schema:** Add a non-executed `000_baseline_schema_reference.sql` documenting all 16 existing tables.
- **Why Required & Requirement Supported:** Establishes version-controlled baseline (Database Foundation #1).
- **Data / FK / Compatibility Impact:** None (documentation only).
- **Migration Order & Rollback:** Pre-migration reference; no rollback needed.

### 7.2 `customers` Walk-In/Appointment Support & Soft-Deactivation
- **Current Schema:** `id, name, phonenumber, email, address, isactive, createdat, updatedat`.
- **Proposed Schema:** Add `customertype VARCHAR(30) NOT NULL DEFAULT 'WalkIn'` (`CHECK (customertype IN ('WalkIn', 'Appointment'))`), `deactivatedat TIMESTAMPTZ NULL`, `deactivatedby UUID NULL REFERENCES users(id) ON DELETE SET NULL`.
- **Why Required & Requirement Supported:** Supports walk-in/appointment classification, soft-deactivation auditability, and future appointment readiness (Customers & Future Features).
- **Existing Data Impact:** 22 existing rows default to `'WalkIn'` and `NULL` deactivation fields.
- **FK Impact & Backward Compatibility:** Additive only; existing `CreateCustomerEndpoint` and `GetCustomersEndpoint` continue working unchanged. Do **not** add a `UNIQUE` constraint on `phonenumber` or `email` due to existing duplicate data.
- **Migration Order & Rollback:** `001`; rollback drops added columns.

### 7.3 `cycles` Mandatory `Brand`, Optional Specs, Ownership & Soft-Deactivation
- **Current Schema:** `customerid (NULL)`, `model (NOT NULL)`, `serialnumber (NULL)`, `qrtoken`, `isactive`, `createdat`, `updatedat`, `ux_cycles_serialnumber`.
- **Proposed Schema:** Add `brand VARCHAR(100) NULL` -> backfill -> `SET NOT NULL`; add optional `type VARCHAR(100)`, `color VARCHAR(50)`, `framenumber VARCHAR(100)`, `framesize VARCHAR(50)`, `wheelsize VARCHAR(50)`, `material VARCHAR(100)`, `purchasedate DATE`; add `deactivatedat TIMESTAMPTZ NULL`, `deactivatedby UUID NULL REFERENCES users(id) ON DELETE SET NULL`; set `customerid` and `serialnumber` to `NOT NULL`; update `fk_cycles_customers` to `ON DELETE RESTRICT`. Note: `ux_cycles_serialnumber` already exists in the live DB and is preserved as-is without adding new global uniqueness rules.
- **Why Required & Requirement Supported:** Enforces mandatory `Brand`, `Model`, `SerialNumber`, customer ownership, optional specs, and never-delete policy (Bicycles).
- **Existing Data Impact:** 19 rows already have `customerid` and `serialnumber`; `brand` requires backfill (e.g., `'Unknown'`) before `NOT NULL`.
- **FK Impact & Backward Compatibility:** `CreateCycleEndpoint` must be updated to supply `Brand` when `NOT NULL` is enforced (or use a temporary default until API deployment).
- **Migration Order & Rollback:** `002`; rollback drops added columns and restores `NULL`/FK `SET NULL`.

### 7.4 `tickets` Completion, Manual Final Amount, Lock & Creator FK
- **Current Schema:** `tickets` lacks completion, amount, lock, and `createdby` FK.
- **Proposed Schema:** Add `finalamount NUMERIC(12,2) NULL CHECK (finalamount IS NULL OR finalamount >= 0)`, `completedat TIMESTAMPTZ NULL`, `completedby UUID NULL REFERENCES users(id) ON DELETE SET NULL`, `diagnosis TEXT NULL`, `workperformed TEXT NULL`, `completionnotes TEXT NULL`, `islocked BOOLEAN NOT NULL DEFAULT FALSE`, and `fk_tickets_createdby FOREIGN KEY (createdby) REFERENCES users(id) ON DELETE SET NULL`.
- **Why Required & Requirement Supported:** Stores manually entered final service amount, permanently locks completed tickets, and enforces creator FK integrity (Tickets & Future Payments readiness).
- **Existing Data Impact:** 6 existing `Completed` tickets have `finalamount = NULL` (so `finalamount` must remain nullable in DB and be required in the completion API); `islocked` backfill for those 6 rows is configurable.
- **FK Impact & Backward Compatibility:** Additive; existing ticket endpoints continue working.
- **Migration Order & Rollback:** `003`; rollback drops added columns and `fk_tickets_createdby`.

### 7.5 `ticketstatushistory` Table
- **Current Schema:** Does not exist.
- **Proposed Schema:** `id UUID PK DEFAULT gen_random_uuid()`, `ticketid UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE`, `fromstatusid UUID NULL REFERENCES statuses(id)`, `tostatusid UUID NOT NULL REFERENCES statuses(id)`, `changedby UUID NULL REFERENCES users(id) ON DELETE SET NULL`, `notes TEXT NULL`, `changedat TIMESTAMPTZ NOT NULL DEFAULT now()`.
- **Why Required & Requirement Supported:** Preserves immutable ticket status transition history (Tickets).
- **Existing Data Impact:** Empty at creation; optional seed of 21 initial rows from current `tickets`.
- **FK Impact & Backward Compatibility:** New table; zero breaking impact.
- **Migration Order & Rollback:** `004`; rollback `DROP TABLE IF EXISTS ticketstatushistory;`.

### 7.6 `servicehistory` Snapshot Extension & Deduplication
- **Current Schema:** `id, cycleid, ticketid, technicianid, statusid, servicedate, nextservicedate, servicenotes, createdat` (`0` rows).
- **Proposed Schema:** Add `customerid UUID NULL REFERENCES customers(id) ON DELETE RESTRICT`, `finalamount NUMERIC(12,2) NULL`, `diagnosis TEXT NULL`, `workperformed TEXT NULL`, `completionnotes TEXT NULL`, `customername VARCHAR(200) NULL`, `customerphone VARCHAR(20) NULL`, `cyclebrand VARCHAR(100) NULL`, `cyclemodel VARCHAR(150) NULL`, `cycleserialnumber VARCHAR(100) NULL`, `technicianname VARCHAR(200) NULL`, and `CREATE UNIQUE INDEX ux_servicehistory_ticketid ON servicehistory(ticketid) WHERE ticketid IS NOT NULL;`.
- **Why Required & Requirement Supported:** Stores permanent completion snapshot and prevents duplicate service-history records per ticket (Service History).
- **Existing Data Impact:** `0` rows exist — zero conflict risk.
- **FK Impact & Backward Compatibility:** Additive; `ticketid` remains nullable with `ON DELETE SET NULL`.
- **Migration Order & Rollback:** `005`; rollback drops index and added columns.

### 7.7 `servicecategories` & `servicecatalogue` Tables
- **Current Schema:** Do not exist.
- **Proposed Schema:**
  - `servicecategories`: `id UUID PK`, `name VARCHAR(120) NOT NULL UNIQUE`, `description TEXT NULL`, `sortorder INT NOT NULL DEFAULT 0`, `isactive BOOLEAN NOT NULL DEFAULT TRUE`, `createdat TIMESTAMPTZ NOT NULL DEFAULT now()`, `updatedat TIMESTAMPTZ NULL`.
  - `servicecatalogue`: `id UUID PK`, `categoryid UUID NOT NULL REFERENCES servicecategories(id) ON DELETE RESTRICT`, `name VARCHAR(150) NOT NULL`, `description TEXT NULL`, `estimateddurationminutes INT NULL`, `isactive BOOLEAN NOT NULL DEFAULT TRUE`, `createdat TIMESTAMPTZ NOT NULL DEFAULT now()`, `updatedat TIMESTAMPTZ NULL`, `deactivatedat TIMESTAMPTZ NULL`, `deactivatedby UUID NULL REFERENCES users(id) ON DELETE SET NULL`, `UNIQUE (categoryid, name)`.
- **Why Required & Requirement Supported:** Provides Admin-managed, DB-backed service catalogue without automatic service-charge calculations (Service Catalogue).
- **Existing Data Impact / FK / Compatibility:** New tables; no impact on existing tables.
- **Migration Order & Rollback:** `006`; rollback drops `servicecatalogue` then `servicecategories`.

### 7.8 `users` Soft-Deactivation & `audithistory` Support
- **Current Schema:** `users` has `isactive`, `createdat`, `updatedat` (no `deactivatedat`/`deactivatedby`). `audithistory` (`0` rows) already has `id, userid, entityname, entityid, action, oldvalue (jsonb), newvalue (jsonb), createdat`.
- **Proposed Schema:** Add `deactivatedat TIMESTAMPTZ NULL` and `deactivatedby UUID NULL REFERENCES users(id) ON DELETE SET NULL` to `users`. Keep `audithistory` structure unchanged (no duplicate table).
- **Why Required & Requirement Supported:** Supports soft-deactivation auditability on users and prepares `audithistory` for application-level audit logging (Database Foundation #7 & #8).
- **Migration Order & Rollback:** `007`; rollback drops added columns on `users`.

### 7.9 Performance Indexes
- **Current Schema:** `tickets`, `cycles`, `servicehistory`, `audithistory`, and `customers` lack secondary indexes.
- **Proposed Schema:** Create non-unique B-tree indexes: `ix_cycles_customerid`, `ix_tickets_customerid`, `ix_tickets_cycleid`, `ix_tickets_statusid`, `ix_tickets_assigneeid`, `ix_tickets_createdat`, `ix_ticketstatushistory_ticketid_changedat`, `ix_servicehistory_cycleid_servicedate`, `ix_servicehistory_customerid_servicedate`, `ix_audithistory_entity`, `ix_customers_phonenumber`.
- **Why Required & Requirement Supported:** Improves query performance for ticket filtering, dashboards, and history lookups (Database Foundation #10).
- **Migration Order & Rollback:** `008`; rollback `DROP INDEX IF EXISTS ...;`.

---

## 8. Detailed Migration Sequence

> [!NOTE]
> **Reconciliation Notice (Phase 02.1):** Several proposals in this original table (combined `002`, `'Unknown'` brand backfill, optional `ticketstatushistory` seeding, `ON DELETE CASCADE`, and 11-index list) were revised in Section 15 and formally reconciled in the **[Phase 02.1 Canonical Migration Plan](02.1-database-migration-preparation.md)**. Historical rows below are preserved for auditability.

Recommended strategy for Neon PostgreSQL: version-controlled, transaction-wrapped (`BEGIN; ... COMMIT;`) SQL scripts in `Cycle App/Cycle App/Data/Migrations/` tracked in a `schemaversions` table (manual CLI/DbUp execution, no automatic schema sync, and a Neon branch/snapshot taken beforehand).

| ID | Purpose | Tables | Columns & Constraints Affected | Data Transformation | Dependencies | Validation Query | Rollback Approach |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `001_customers_soft_deactivation` | Walk-in/appointment type & soft-deactivation | `customers` | Add `customertype`, `deactivatedat`, `deactivatedby` + `CHECK` & `FK` | Default `'WalkIn'` on 22 rows | None | `SELECT COUNT(*) FROM customers WHERE customertype IS NULL;` (`0`) | `ALTER TABLE customers DROP COLUMN ...` |
| `002_cycles_specs_ownership` | Mandatory `brand`, optional specs, ownership | `cycles` | Add `brand` + 7 specs + deactivation cols; `NOT NULL` on `brand`, `customerid`, `serialnumber`; `FK RESTRICT` | Backfill `brand = 'Unknown'` on 19 rows before `NOT NULL` | `001` | `SELECT COUNT(*) FROM cycles WHERE brand IS NULL OR customerid IS NULL OR serialnumber IS NULL;` (`0`) | Drop added cols; restore `NULL` & `FK SET NULL` |
| `003_tickets_completion_lock` | Completion fields, manual amount, lock, creator FK | `tickets` | Add `finalamount`, `completedat`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked`, `fk_tickets_createdby` | Optional `islocked = TRUE` on 6 existing `Completed` rows | None | `SELECT COUNT(*) FROM tickets t LEFT JOIN users u ON t.createdby=u.id WHERE t.createdby IS NOT NULL AND u.id IS NULL;` (`0`) | Drop added cols & `fk_tickets_createdby` |
| `004_create_ticketstatushistory` | Ticket status transition audit trail | `ticketstatushistory` | Create table + FKs to `tickets`, `statuses`, `users` | Optional initial seed of 21 rows from `tickets` | `003` | `SELECT to_regclass('public.ticketstatushistory');` (non-null) | `DROP TABLE IF EXISTS ticketstatushistory;` |
| `005_extend_servicehistory` | Completion snapshot & deduplication | `servicehistory` | Add `customerid`, `finalamount`, diagnosis/work/notes, 6 snapshot cols, `ux_servicehistory_ticketid` | None (`0` existing rows) | `003` | `SELECT COUNT(*) FROM pg_indexes WHERE indexname='ux_servicehistory_ticketid';` (`1`) | Drop index & added cols |
| `006_create_service_catalogue` | Admin-managed service categories & items | `servicecategories`, `servicecatalogue` | Create both tables + `UNIQUE` & `FK RESTRICT` | None | None | `SELECT to_regclass('public.servicecatalogue');` (non-null) | `DROP TABLE servicecatalogue; DROP TABLE servicecategories;` |
| `007_users_soft_deactivation` | Soft-deactivation audit on users | `users` | Add `deactivatedat`, `deactivatedby` + `FK` | None | None | `SELECT COUNT(*) FROM information_schema.columns WHERE table_name='users' AND column_name='deactivatedat';` (`1`) | Drop added cols |
| `008_performance_indexes` | Secondary indexes for queries | `cycles`, `tickets`, `ticketstatushistory`, `servicehistory`, `audithistory`, `customers` | Create 11 non-unique B-tree indexes | None | `004`, `005` | `SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public' AND indexname LIKE 'ix_%';` | `DROP INDEX IF EXISTS ...;` |

---

## 9. Data Preservation Risks

1. **Duplicate Customer Phone/Email:** Adding a `UNIQUE` index on `customers.phonenumber` or `customers.email` will fail against the 1 duplicate phone and 1 duplicate non-null email currently in `customers`.
2. **Legacy `cycles.brand` Backfill:** `cycles.brand` cannot be `NOT NULL` until existing 19 rows are backfilled and `CreateCycleEndpoint` is updated (or given a temporary default).
3. **Existing `Completed` Tickets (6 rows):** Historical completed tickets have no `finalamount` or `completedat`, so `finalamount` must stay nullable at the DB column level.
4. **Neon Pooler vs. Direct Connection:** DDL migrations and advisory locks should run against Neon's direct endpoint rather than the PgBouncer pooler.

---

## 10. Rollback and Recovery Strategy

- **Primary Recovery:** Create a Neon branch / point-in-time snapshot immediately before running migrations `001`–`008`.
- **Scripted Rollback:** Maintain paired down-scripts in `Data/Migrations/Rollback/` (`001_rollback.sql`–`008_rollback.sql`). Because all migrations are additive and non-destructive, rolling back drops only newly added tables, columns, constraints, and indexes without losing pre-existing data.

---

## 11. Recommended Implementation Phases

1. **Phase 02.1 — Migration Execution:** Author `001`–`008` + rollback scripts, dry-run on a Neon branch, and apply to `neondb`.
2. **Phase 03 — Customer & Bicycle Management:** Implement customer/cycle CRUD, soft-deactivation, `Brand` + optional specs, and duplicate handling.
3. **Phase 04 — Ticket Lifecycle, Completion & Service History:** Implement `ticketstatushistory`, transactional `POST /api/tickets/{id}/complete`, `islocked` enforcement on `PUT`, and `GET /api/service-history*`.
4. **Phase 05 — Service Catalogue & Dashboard Enhancements:** Implement `servicecategories` / `servicecatalogue` Admin CRUD and dashboard date-range/analytics endpoints.

---

## 12. Unverified Items and Blockers

1. **Duplicate Customer Records Cause:** Only aggregate counts (`1` duplicate phone, `1` duplicate email) were inspected to avoid PII exposure; Admin review is needed before any uniqueness rule is considered.
2. **Historical `Completed` Tickets Lock Policy:** Confirm whether the 6 pre-existing `Completed` tickets should be backfilled with `islocked = TRUE`.
3. **Legacy `cycles.brand` Backfill Value:** Confirm whether the 19 existing `cycles` rows should be backfilled with `'Unknown'` or mapped from `model`.

---

## 13. Confirmation of Read-Only Execution

- Database inspection was executed using a read-only PostgreSQL session (`readonly=True`).
- **No database modifications, migrations, table/column creations, data changes, or source-code edits were performed.**

---

## 14. Master Implementation Log Update Confirmation

- `docs/PROJECT-IMPLEMENTATION-LOG.md` has been created/updated with the full historical backfill (Phase 00, Phase 01, Phase 01.1, Phase 01.2 including the verified `ServicesListComponent` `(${u.email || 'Staff'})` frontend fix) and the Phase 02 summary linking to this report.

---

## 15. Phase 02 Review & Migration Plan Corrections (2026-12-09)

> [!IMPORTANT]
> This section records mandatory corrections to the original Phase 02 analysis (Sections 1–14 above) prior to any database implementation. Original findings above are preserved intact for historical auditability. **No SQL migrations, Neon database changes, migration file creations, or application source edits were performed during this review.**

### Status Legend
- **Verified:** Confirmed directly via read-only PostgreSQL metadata/data inspection or source code inspection.
- **Approved:** Confirmed business/architectural rule from the approved specification.
- **Proposed:** Revised migration/implementation recommendation pending explicit user approval.
- **Implemented:** Not applicable to Phase 02 (no DB or code changes executed yet).

---

### 15.1 Correction 1 — Staged Bicycle `brand` Backfill & `NOT NULL` Strategy (`Proposed`)

The original plan (Sections 7.3 & 8) proposed backfilling `cycles.brand = 'Unknown'` on all 19 existing rows and immediately enforcing `NOT NULL`. **Revised rule:** Do **not** automatically assign `'Unknown'` without explicit user approval.

#### Staged Rollout Sequence
1. **Stage A — Additive Nullable Schema (`Proposed`):**
   - Add `brand VARCHAR(100) NULL`, the 7 optional specification columns (`type`, `color`, `framenumber`, `framesize`, `wheelsize`, `material`, `purchasedate`), `deactivatedat`, and `deactivatedby` to `cycles`.
   - Set `customerid` to `NOT NULL` (verified `0` nulls in 19 rows) and update `fk_cycles_customers` to `ON DELETE RESTRICT`.
   - Defer `cycles.serialnumber SET NOT NULL` until Stage B deploys `CreateCycleValidator` requiring `SerialNumber` (currently `CreateCycleRequest.SerialNumber` is `string?` and `CreateCycleValidator` permits empty/null values).
2. **Stage B — API Compatibility Update (`Proposed`):**
   - Update cycle write/read endpoints to accept, validate, persist, and return `Brand` (required on new/updated cycles) and optional spec fields, while `cycles.brand` remains `NULL`-tolerant in PostgreSQL for the 19 legacy rows.
3. **Stage C — Verified Backfill (`Proposed — Requires User Approval`):**
   - Admin/owner reviews the 19 existing `cycles` rows (either mapping `brand` from `model` or explicitly approving `'Unknown'` / specific values) and executes a verified backfill.
4. **Stage D — `NOT NULL` Enforcement (`Proposed`):**
   - Only after `SELECT COUNT(*) FROM cycles WHERE brand IS NULL` returns `0` **and** Stage B is deployed, execute `ALTER TABLE cycles ALTER COLUMN brand SET NOT NULL;`.

#### Exact Backend Files Requiring Updates (`Verified` via source inspection)
- `Cycle App/Cycle App/Features/Cycles/CreateCycle/CreateCycleRequest.cs` (add `Brand`, optional specs; make `SerialNumber` required)
- `Cycle App/Cycle App/Features/Cycles/CreateCycle/CreateCycleValidator.cs` (require `Brand` and `SerialNumber`, validate lengths/optional specs)
- `Cycle App/Cycle App/Features/Cycles/CreateCycle/CreateCycleEndpoint.cs` (insert/return `Brand` and optional specs)
- `Cycle App/Cycle App/Features/Cycles/CreateCycle/CreateCycleResponse.cs` (include `Brand` and optional specs)
- `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCyclesEndpoint.cs` (select `c.Brand`, optional specs, and filter `c.IsActive = TRUE`)
- `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCycleResponse.cs` (include `Brand` and optional specs)
- `Cycle App/Cycle App/Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs` & `GetCycleServiceInfoResponse.cs` (include `cy.Brand`)
- `Cycle App/Cycle App/Features/Misc/GetCycles/GetCyclesEndpoint.cs` (include `cy.Brand` in `SELECT` and `Response`)
- `Cycle App/Cycle App/Features/Misc/GetCustomerCycles/GetCustomerCyclesEndpoint.cs` (include `Brand` in `SELECT` and `Response`)
- *(Note: Phase 03 new endpoints `GetCycleById`, `UpdateCycle`, `DeactivateCycle` and ticket read endpoints will also include `Brand`.)*

---

### 15.2 Correction 2 — API Compatibility & Coordinated Deployment Order (`Verified` / `Proposed`)

Existing endpoints must continue functioning throughout the migration sequence without `23502` (`NOT NULL`), `23503` (FK), or DTO breakage.

| Database Change | Compatibility Impact on Current Code | Safe Deployment Order |
| --- | --- | --- |
| `customers`: add `customertype` (`DEFAULT 'WalkIn'`), `deactivatedat`, `deactivatedby` | **None** — `CreateCustomerEndpoint.cs` and `GetCustomersEndpoint.cs` remain compatible. | DB migration `001` anytime -> Phase 03 API updates. |
| `cycles`: add `brand` (`NULL`), 7 optional specs, `deactivatedat`, `deactivatedby` | **None** while `brand` is `NULL`. | DB migration `002a` (nullable) -> Deploy Cycle API updates -> Verified backfill -> DB migration `002b` (`brand SET NOT NULL`). |
| `cycles.serialnumber SET NOT NULL` | **Breaking** if deployed before API: `CreateCycleRequest.cs` has `string? SerialNumber` and `CreateCycleValidator.cs` allows null/empty. | Deploy `CreateCycleValidator` requiring `SerialNumber` -> Verify `0` nulls -> DB `ALTER COLUMN serialnumber SET NOT NULL`. |
| `cycles.fk_cycles_customers` -> `ON DELETE RESTRICT` | **None** currently (no customer hard-delete endpoint exists). | Verify `0` orphan/null `customerid` -> Alter FK in `002a` -> Implement customer soft-deactivation in Phase 03. |
| `tickets`: add `finalamount`, `completedat`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked` (`DEFAULT FALSE`), `fk_tickets_createdby` | **Additive only** — existing ticket/dashboard endpoints continue working; however, `UpdateTicketEndpoint.cs` does not yet check `islocked`. | DB migration `003` -> Deploy `UpdateTicketEndpoint.cs` lock check + `CompleteTicket` in Phase 04. |
| `ticketstatushistory`, `servicecategories`, `servicecatalogue`, `servicehistory` extensions | **None** — new tables / unused table (`0` rows, `0` backend references). | DB migrations `004`–`006` -> Phase 04/05 API implementation. |
| `users`: add `deactivatedat`, `deactivatedby` | **Additive only** — `DeleteUserEndpoint.cs` still hard-deletes until Phase 03/04 refactor. | DB migration `007` -> Convert `DeleteUserEndpoint.cs` to soft-deactivation. |

---

### 15.3 Correction 3 — `ticketstatushistory` FK Behaviour & Baseline Seeding (`Proposed`)

1. **Remove `ON DELETE CASCADE`:** The original Section 7.5 proposed `ticketid UUID NOT NULL REFERENCES tickets(id) ON DELETE CASCADE`. `ON DELETE CASCADE` risks silently destroying audit history if a ticket were ever deleted. Change to **`ON DELETE RESTRICT`** (`CONSTRAINT fk_ticketstatushistory_tickets FOREIGN KEY (ticketid) REFERENCES tickets(id) ON DELETE RESTRICT`), aligning with the never-hard-delete ticket policy.
2. **Do Not Falsify Historical Transitions:** Seeding `ticketstatushistory` from current `tickets.statusid` does **not** represent genuine historical transitions (intermediate states, actual transition timestamps, and actors are unknown for the 21 existing tickets).
3. **Baseline Snapshot Identification (If Seeding Is Approved):**
   - Add `isbaseline BOOLEAN NOT NULL DEFAULT FALSE` (or `recordtype VARCHAR(30) NOT NULL DEFAULT 'Transition'` with `CHECK (recordtype IN ('Transition', 'BaselineSnapshot'))`) to `ticketstatushistory`.
   - If initial baseline seeding is approved, seed rows must set `fromstatusid = NULL`, `isbaseline = TRUE` (or `recordtype = 'BaselineSnapshot'`), and `notes = 'Baseline status snapshot captured during Phase 02 migration (not a historical transition)'`.
   - **Alternative (`Proposed` default):** Leave `ticketstatushistory` empty at creation and record only genuine transitions from go-live onward. *(Requires user approval.)*

---

### 15.4 Correction 4 — `servicehistory` Snapshot Preservation, FKs & Transactional Deduplication (`Verified` / `Proposed`)

1. **Independent Snapshot Preservation (`Approved`):** `servicehistory` must preserve denormalized snapshot columns (`customername`, `customerphone`, `cyclebrand`, `cyclemodel`, `cycleserialnumber`, `technicianname`, `finalamount`, `diagnosis`, `workperformed`, `completionnotes`, `servicedate`, `nextservicedate`, `servicenotes`) so subsequent updates or deactivations on `customers`, `cycles`, `users`, or `tickets` never mutate historical service records.
2. **Foreign-Key Behaviour (`Verified` + `Proposed`):**
   - Existing verified FKs on `servicehistory`:
     - `fk_servicehistory_cycles`: `FOREIGN KEY (cycleid) REFERENCES cycles(id)` (`NO ACTION`)
     - `fk_servicehistory_status`: `FOREIGN KEY (statusid) REFERENCES statuses(id)` (`NO ACTION`)
     - `fk_servicehistory_technician`: `FOREIGN KEY (technicianid) REFERENCES users(id) ON DELETE SET NULL`
     - `fk_servicehistory_tickets`: `FOREIGN KEY (ticketid) REFERENCES tickets(id) ON DELETE SET NULL`
   - New FK: `fk_servicehistory_customers`: `FOREIGN KEY (customerid) REFERENCES customers(id) ON DELETE RESTRICT` (blocks hard-deleting customers with service history; column remains `NULL`-able in DDL for schema compatibility, populated `NOT NULL` on ticket completion).
3. **Transactional Completion & Duplicate Prevention (`Approved`):**
   - `POST /api/tickets/{id}/complete` must run inside a single PostgreSQL transaction (`BeginTransactionAsync`):
     1. Lock the ticket row with `SELECT ... FROM tickets WHERE id = @TicketId FOR UPDATE`.
     2. Verify ticket exists, `islocked = FALSE`, status is not `Completed` or `Cancelled`, `assigneeid IS NOT NULL`, and manual `FinalAmount >= 0`.
     3. Update `tickets` (`statusid = Completed`, `finalamount`, `completedat = NOW()`, `completedby`, `diagnosis`, `workperformed`, `completionnotes`, `islocked = TRUE`, `updatedat = NOW()`, `updatedby`).
     4. Insert 1 transition row into `ticketstatushistory`.
     5. Insert 1 snapshot row into `servicehistory`.
     6. Commit transaction.
   - **Duplicate Prevention:** Enforced at both DB level (`CREATE UNIQUE INDEX ux_servicehistory_ticketid ON servicehistory(ticketid) WHERE ticketid IS NOT NULL;`) and application level (`FOR UPDATE` lock + lock/status check, mapping `23505` to `409 Conflict`).

---

### 15.5 Correction 5 — Verification of the 6 Existing `Completed` Tickets (`Verified` / `Proposed`)

Read-only inspection of `tickets` joined with `statuses` (`name = 'Completed'`) confirmed **6 rows** with the following non-PII metadata:
- `b3d78bb3-590a-4769-8ec1-e950ecc91770`: `assigneeid` is `NULL`, `createdby` is `NULL`, `updatedat = 2026-09-29 01:39:11Z`, `updatedby` is non-null.
- `c09c62b5-202b-4e73-923c-5da3e707a7f6`: `assigneeid`, `createdby`, `updatedat`, `updatedby` all non-null.
- `cad4e0ce-5454-4d8c-9c2a-4c805ea7b132`: `assigneeid`, `createdby`, `updatedat`, `updatedby` all non-null.
- `622166cc-0547-4315-b00d-1ca9808a6400`: `assigneeid`, `createdby`, `updatedat`, `updatedby` all non-null.
- `bf62b6a7-d618-4622-b4a1-dd011dd1ad3f`: `assigneeid`, `createdby` non-null; `updatedat` is `NULL`, `updatedby` is `NULL`.
- `bb921ba0-e941-46ae-854f-51218c727644`: `assigneeid`, `createdby` non-null; `updatedat` is `NULL`, `updatedby` is `NULL`.

**Revised Policy (`Proposed — Requires User Approval`):**
- Recommend setting `islocked = TRUE` on these 6 verified `Completed` tickets during migration `003`.
- Keep missing `finalamount`, `completedat`, `completedby`, `diagnosis`, `workperformed`, and `completionnotes` as **`NULL`**.
- **Do not invent historical data** (never copy `updatedat` or `createdat` into `completedat`, and never default `finalamount` to `0.00`).

---

### 15.6 Correction 6 — `schemaversions`, Rollback Data-Loss Risk & Migration Pre/Postconditions (`Proposed`)

#### `schemaversions` Table Structure (`000_create_schemaversions`)
```sql
CREATE TABLE IF NOT EXISTS schemaversions (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scriptname VARCHAR(255) NOT NULL UNIQUE,
    checksum VARCHAR(64) NOT NULL,
    appliedat TIMESTAMPTZ NOT NULL DEFAULT now(),
    appliedby VARCHAR(100) NOT NULL DEFAULT current_user,
    executiontimems INT NULL
);
```
- **Recording Process:** Each migration executes against Neon's direct endpoint inside `BEGIN; ... COMMIT;` with `pg_advisory_xact_lock`, verifies `scriptname` is absent from `schemaversions`, runs DDL/DML, and inserts the `scriptname` + SHA-256 `checksum` into `schemaversions` in the same transaction.

#### Why Rollback Scripts Cause Data Loss After Application Writes Begin
- The original Section 10 stated rollbacks would not lose pre-existing data. While true *immediately* after a migration before application traffic resumes, **once the updated application begins writing to new columns or tables** (`cycles.brand`, `tickets.finalamount`, `tickets.completedat`, `ticketstatushistory`, `servicehistory` snapshots, `servicecatalogue`), executing `DROP COLUMN` or `DROP TABLE` **permanently destroys production data written after deployment**.
- **Mandatory Rule:** **Explicit user approval is required before executing any rollback script.** After application writes begin, prefer forward-fix migrations or Neon branch / point-in-time recovery (PITR) after impact assessment.

#### Per-Migration Preconditions & Postconditions
| Migration | Preconditions | Postconditions |
| --- | --- | --- |
| `000_schemaversions` | Neon direct connection; Neon branch/snapshot taken. | `to_regclass('public.schemaversions')` is non-null. |
| `001_customers_soft_deactivation` | `000` applied; `customertype` not yet present. | All 22+ `customers` rows have `customertype IN ('WalkIn','Appointment')`; `0` nulls. |
| `002a_cycles_nullable_specs_ownership` | `001` applied; `SELECT COUNT(*) FROM cycles WHERE customerid IS NULL` = `0`. | `brand` (`NULL`) + 7 specs + deactivation cols exist; `customerid` is `NOT NULL`; `fk_cycles_customers` is `ON DELETE RESTRICT`. |
| `002b_cycles_enforce_not_null` | `002a` applied; Stage B API deployed; `0` nulls in `brand` and `serialnumber`. | `cycles.brand` and `cycles.serialnumber` are `NOT NULL`. |
| `003_tickets_completion_lock` | `000` applied; `SELECT COUNT(*) FROM tickets t LEFT JOIN users u ON t.createdby=u.id WHERE t.createdby IS NOT NULL AND u.id IS NULL` = `0`. | Completion/lock cols + `fk_tickets_createdby` exist; `islocked` set per approved policy. |
| `004_create_ticketstatushistory` | `003` applied. | `ticketstatushistory` exists with `fk_ticketstatushistory_tickets` (`ON DELETE RESTRICT`). |
| `005_extend_servicehistory` | `003` applied; `SELECT COUNT(*) FROM servicehistory WHERE ticketid IS NOT NULL GROUP BY ticketid HAVING COUNT(*) > 1` = `0` rows. | Snapshot cols, `fk_servicehistory_customers` (`RESTRICT`), and `ux_servicehistory_ticketid` exist. |
| `006_create_service_catalogue` | `000` applied. | `servicecategories` and `servicecatalogue` exist with `estimateddurationminutes >= 0` check and no price columns. |
| `007_users_soft_deactivation` | `000` applied. | `users.deactivatedat` and `users.deactivatedby` exist with `fk_users_deactivatedby`. |
| `008_performance_indexes` | `004`, `005` applied. | All approved non-duplicate `ix_*` indexes exist in `pg_indexes`. |

---

### 15.7 Correction 7 — Verified Existing PostgreSQL Foreign-Key Names (`Verified`)

Migration scripts must **never** assume constraint names. The following exact foreign-key constraint names and definitions were verified via `pg_constraint` (`contype = 'f'`, `public` schema):

| Table | Verified Constraint Name | Verified PostgreSQL Definition |
| --- | --- | --- |
| `audithistory` | `fk_audithistory_users` | `FOREIGN KEY (userid) REFERENCES users(id) ON DELETE SET NULL` |
| `cycles` | `fk_cycles_customers` | `FOREIGN KEY (customerid) REFERENCES customers(id) ON DELETE SET NULL` |
| `demorequests` | `fk_demorequests_servicecenters` | `FOREIGN KEY (servicecenterid) REFERENCES servicecenters(id) ON DELETE SET NULL` |
| `demorequests` | `fk_demorequests_statuses` | `FOREIGN KEY (statusid) REFERENCES statuses(id) ON DELETE SET NULL` |
| `servicecenterusers` | `fk_servicecenterusers_servicecenters` | `FOREIGN KEY (servicecenterid) REFERENCES servicecenters(id) ON DELETE CASCADE` |
| `servicecenterusers` | `fk_servicecenterusers_users` | `FOREIGN KEY (userid) REFERENCES users(id) ON DELETE CASCADE` |
| `servicehistory` | `fk_servicehistory_cycles` | `FOREIGN KEY (cycleid) REFERENCES cycles(id)` |
| `servicehistory` | `fk_servicehistory_status` | `FOREIGN KEY (statusid) REFERENCES statuses(id)` |
| `servicehistory` | `fk_servicehistory_technician` | `FOREIGN KEY (technicianid) REFERENCES users(id) ON DELETE SET NULL` |
| `servicehistory` | `fk_servicehistory_tickets` | `FOREIGN KEY (ticketid) REFERENCES tickets(id) ON DELETE SET NULL` |
| `tickets` | `fk_tickets_assignee` | `FOREIGN KEY (assigneeid) REFERENCES users(id) ON DELETE SET NULL` |
| `tickets` | `fk_tickets_customers` | `FOREIGN KEY (customerid) REFERENCES customers(id)` |
| `tickets` | `fk_tickets_cycles` | `FOREIGN KEY (cycleid) REFERENCES cycles(id)` |
| `tickets` | `fk_tickets_priorities` | `FOREIGN KEY (priorityid) REFERENCES priorities(id)` |
| `tickets` | `fk_tickets_statuses` | `FOREIGN KEY (statusid) REFERENCES statuses(id)` |
| `tickets` | `fk_tickets_updatedby` | `FOREIGN KEY (updatedby) REFERENCES users(id)` |
| `usergroups` | `fk_usergroups_groups` | `FOREIGN KEY (groupid) REFERENCES groups(id) ON DELETE CASCADE` |
| `usergroups` | `fk_usergroups_users` | `FOREIGN KEY (userid) REFERENCES users(id) ON DELETE CASCADE` |
| `userroles` | `fk_userroles_roles` | `FOREIGN KEY (roleid) REFERENCES roles(id) ON DELETE CASCADE` |
| `userroles` | `fk_userroles_users` | `FOREIGN KEY (userid) REFERENCES users(id) ON DELETE CASCADE` |
| `usertokens` | `fk_usertokens_user` | `FOREIGN KEY (userid) REFERENCES users(id) ON DELETE CASCADE` |

---

### 15.8 Correction 8 — Service Catalogue Non-Negative Duration & Pricing Rule (`Approved` / `Proposed`)

- Add `CHECK (estimateddurationminutes IS NULL OR estimateddurationminutes >= 0)` to `servicecatalogue.estimateddurationminutes` (`Proposed`).
- Preserve the approved rule that `servicecategories` and `servicecatalogue` store **no pricing columns** and **never** automatically calculate ticket prices (`Approved`).

---

### 15.9 Correction 9 — Index Verification & Deduplication (`Verified` / `Proposed`)

Existing `pg_indexes` inspection confirmed only PKs, `ux_*` / `uq_*` unique indexes, and 3 `usertokens` secondary indexes currently exist. Reviewing the 11 proposed indexes in Section 7.9 against actual Dapper queries:
- **Keep & Optimize for Query Patterns:**
  - `ix_cycles_customerid` on `cycles(customerid)` (used by `GetCustomerCyclesEndpoint.cs`).
  - `ix_tickets_customerid` on `tickets(customerid)` (customer ticket lookups).
  - `ix_tickets_cycleid_createdat` on `tickets(cycleid, createdat DESC)` (replaces plain `ix_tickets_cycleid` to directly serve `GetCycleServiceInfoEndpoint.cs` `WHERE t.CycleId = @CycleId ORDER BY t.CreatedAt DESC`).
  - `ix_tickets_statusid` on `tickets(statusid)` (status filtering & dashboard aggregations).
  - `ix_tickets_assigneeid_createdat` on `tickets(assigneeid, createdat DESC)` (replaces plain `ix_tickets_assigneeid` to directly serve `GetTicketsEndpoint.cs`, `GetAssignedTicketsEndpoint.cs`, and `GetDashboardTicketsEndpoint.cs`).
  - `ix_tickets_createdat` on `tickets(createdat DESC)` (Admin list & planned dashboard date-range filters).
  - `ix_ticketstatushistory_ticketid_changedat` on `ticketstatushistory(ticketid, changedat DESC)`.
  - `ix_servicehistory_cycleid_servicedate` on `servicehistory(cycleid, servicedate DESC)`.
  - `ix_servicehistory_customerid_servicedate` on `servicehistory(customerid, servicedate DESC)`.
  - `ix_customers_phonenumber` on `customers(phonenumber)` (non-unique search index).
- **Avoid Duplicate / Premature Indexes:**
  - Do **not** add a separate index on `servicecatalogue(categoryid)` because `UNIQUE (categoryid, name)` already provides a leading B-tree index on `categoryid`.
  - `ix_audithistory_entity` on `audithistory(entityname, entityid, createdat DESC)` can be deferred until application audit logging is implemented (`audithistory` currently has `0` rows and `0` code references).

---

### 15.10 Decisions Still Requiring User Approval

> [!NOTE]
> **Resolved in Phase 02.1 (2026-12-09):** Items 1–4 below were decided by the user and incorporated into the [Phase 02.1 Canonical Migration Plan](02.1-database-migration-preparation.md): (1) `brand` stays nullable until Admin-verified values are supplied; (2) the 6 existing `Completed` tickets will be locked (`islocked = TRUE`) with unavailable fields left `NULL`; (3) `ticketstatushistory` will be created empty; (4) duplicate customer records are preserved for Admin review with no unique phone/email constraints.

1. **Legacy `cycles.brand` Backfill Value:** Confirm how the 19 existing `cycles` rows should be populated (e.g., Admin-reviewed mapping from `model` vs. explicit approval of `'Unknown'`) before Stage D `NOT NULL` enforcement.
2. **Existing 6 `Completed` Tickets Lock Policy:** Approve setting `islocked = TRUE` on the 6 verified `Completed` tickets while keeping missing `finalamount` and `completedat` as `NULL`.
3. **`ticketstatushistory` Initial Seeding:** Approve leaving `ticketstatushistory` empty at migration vs. seeding 21 explicitly marked `BaselineSnapshot` rows (`isbaseline = TRUE`).
4. **Duplicate Customer Records:** Review the 1 duplicate phone and 1 duplicate non-null email in `customers` (no `UNIQUE` constraint is planned unless duplicates are resolved).
