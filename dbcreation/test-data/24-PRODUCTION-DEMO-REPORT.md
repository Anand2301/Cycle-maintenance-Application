# Phase — Neon Production Demo Data Population Report (Approval Gate)

**Date:** 2026-12-23  
**Status:** **EXECUTED & VERIFIED ON NEON PRODUCTION (`cycle-maintenance`)**  
**Verdict:** **PASS — COMPLETE**

---

## 1. Confirmed Production Database Identity

- **Project / Endpoint Host:** `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech` (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we`)
- **Database:** `cycle-maintenance`
- **Role:** `cycle-maintenance_owner`
- **PostgreSQL Version:** `16.16`
- **Schema Baseline:** `60` public base tables, `3` views, `12` `SchemaVersions` entries (`20261214_01` through `20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql`), `19` protected system accounts.
- **Schema Compatibility:** **100% compatible** with the six-month synthetic dataset (`dbcreation/test-data/`). Zero missing migrations or schema mismatches.

---

## 2. Production Backup Location & Verification

- **Backup File:** `/Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump`
- **Format:** PostgreSQL custom archive (`pg_dump -Fc --no-owner --no-privileges`)
- **Size:** `383,060` bytes
- **SHA-256:** `061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d`
- **Archive Entries:** `647`
- **Restoration Verification:** Restored cleanly with zero errors into disposable local PostgreSQL 16 (`cycle_prod_rehearsal`, `127.0.0.1:5442`), confirming `60` tables, `12` `SchemaVersions`, and `19` system accounts.

---

## 3. Existing vs. Proposed Inserted Record Counts

| Entity | Existing in Production | Proposed Demo Insert | Total After Insert | Existing Rows Altered? |
|---|---:|---:|---:|---|
| Service Centres | 1 (`MAIN`) | 0 (reused) | 1 | No |
| Roles | 3 | 0 (reused) | 3 | No |
| System Accounts | 19 | 0 (reused) | 19 | No |
| Staff (`Users`) | 5 (`3` Admin, `2` Tech) | 8 (`1` Admin, `2` Mgr, `5` Tech; **non-loginable**) | 13 | No |
| Customers (`CustomerProfiles`) | 2 | 10 (`CUST-SEED-*`) | 12 | No |
| Bicycles (`Cycles`) | 2 | 25 (`FF-SN-*`) | 27 | No |
| Services (`Services`) | 5 | 30 (`SRV-SEED-*`) | 35 | No |
| Products (`Products`) | 8 | 55 (`FF-*`) | 63 | No |
| Suppliers (`Suppliers`) | 1 | 8 | 9 | No |
| Purchases (`Purchases`) | 3 | 35 (`PUR-SEED-*`) | 38 | No |
| Inventory (`ServiceCenterInventory`) | 3 (`12` units) | 51 (`673` units) | 54 (`685` units) | **No (`12` existing units preserved)** |
| Appointments | 0 | 35 | 35 | No |
| Service Tickets (`Tickets`) | 1 | 150 (`TKT-SEED-*`: `120` Completed/Locked, `24` Active, `6` Cancelled) | 151 | No |
| Invoices (`Invoices`) | 0 | 120 (`MAIN-SEED-*`, Paid) | 120 | No |
| Payments (`Payments`) | 0 | 120 | 120 | No |
| Expenses (`Expenses`) | 0 | 36 (`EXP-SEED-*`) | 36 | No |
| Journal Entries | 3 | 431 (`JE-SEED-*`) | 434 | No |
| NotificationLogs (In-Portal) | 0 | 60 | 60 | No |
| TicketFeedback | 0 | 30 | 30 | No |
| AuditLogs | 3 | 40 | 43 | No |

---

## 4. Existing Records or Balances Affected

1. **`ServiceCenterInvoiceSequences` (`MAIN`):** Currently `0` rows in production. Inserting demo invoices sets `LastNumber = 120` for `MAIN` (`INV-SEED` / `MAIN-SEED-0001..0120`), so any subsequent real invoice created during or after the demo will start at sequence `121` (`MAIN-YYYY-0121`) without colliding with demo invoices.
2. **All Other Existing Production Records:** **Zero existing records or balances are modified.** Verified in rehearsal: all `5` existing staff accounts/passwords, `2` existing customers, `2` existing bicycles, `8` existing products, `1` existing supplier, `3` existing purchases, `3` existing inventory rows (`12` units total), `1` existing ticket, and `3` existing journal entries remain 100% intact.

---

## 5. Detected Conflicts & Security Hardening

- **ID / Natural-Key Collisions:** **0 conflicts** (`20-PRODUCTION-PREFLIGHT.sql` verified zero collisions across `seed.%@example.com`, `CUST-SEED-%`, `FF-SN-%`, `FF-%`, `TKT-SEED-%`, `MAIN-SEED-%`, `PUR-SEED-%`, `JE-SEED-%`).
- **Credential Security:** Replaced all `8` predictable `argon2id$` (`ValidPass123!`) password hashes from `15-COMPLETE-TEST-DATA.sql` with `'!DEMO_LOCKED_NON_LOGIN_ACCOUNT!'` in `21-PRODUCTION-DEMO-DATA.sql`. No predictable demo login credentials are introduced into production, and existing admin/technician passwords are never touched.
- **External Messaging:** Zero real SMS, WhatsApp, or email messages are triggered (`NotificationLogs` are `in-portal` historical records only).

---

## 6. Rehearsal & Cleanup Verification Results

Rehearsed end-to-end on isolated local PostgreSQL 16 (`cycle_prod_rehearsal`, restored from `neon_prod_pre_demo_20261223.dump`):

1. **`20-PRODUCTION-PREFLIGHT.sql`:** **PASS** (`60` tables, `12` migrations, `19` system accounts, `MAIN` center, `3` roles, `0` collisions).
2. **`21-PRODUCTION-DEMO-DATA.sql`:** **PASS** (`ON_ERROR_STOP=1`, zero errors).
3. **`22-PRODUCTION-DEMO-VERIFICATION.sql`:** **PASS** (`0` predictable `argon2id$` hashes, `0` unbalanced journals, `0` negative stock, `0` invoice balance mismatches, existing `12` inventory units 100% preserved).
4. **`16-DATA-INTEGRITY-VERIFICATION.sql`:** **16 / 16 PASS (`0` violations)** across customers, bicycles, ticket ownership, completion locks, inventory ledger reconciliation, valuation, COGS, WIP `1250` net zero, Tech 5 zero workload, and normalized SKUs.
5. **`23-PRODUCTION-DEMO-CLEANUP.sql`:** **Executed cleanly with zero errors**, deleting mutable/unlocked demo rows (`60` `NotificationLogs`, `30` `TicketFeedback`, `40` `AuditLogs`, `21` `TicketPartReservationEvents`, `21` `TicketParts`, `36` `TicketServices`, `150` `TicketNotes`, `10` `CustomerAddresses`, `5` `UserGroups`, `8` `UserServiceCenters`, `8` `UserRoles`).
   - **Important Cleanup Limitation (Immutability Triggers):** Production enforces `19` `BEFORE DELETE` immutability triggers (covering `Invoices`, `InvoiceItems`, `Payments`, `Purchases`, `PurchaseItems`, `InventoryTransactions`, `JournalEntries`, `JournalEntryLines`, `Expenses`, `Tickets`, `ServiceHistory`, `Appointments`, `CustomerProfiles`, `Cycles`, `Users`). Because disabling triggers is prohibited, **full post-demo removal of immutable demo records requires restoring `neon_prod_pre_demo_20261223.dump`** (or resetting to a pre-demo Neon branch).

---

## 7. Deliverables Created

- `dbcreation/test-data/20-PRODUCTION-PREFLIGHT.sql`
- `dbcreation/test-data/21-PRODUCTION-DEMO-DATA.sql`
- `dbcreation/test-data/22-PRODUCTION-DEMO-VERIFICATION.sql`
- `dbcreation/test-data/23-PRODUCTION-DEMO-CLEANUP.sql`
- `dbcreation/test-data/24-PRODUCTION-DEMO-REPORT.md`

---

## 8. Final Verdict & Approval Gate

- **Technical Readiness Verdict:** **PASS — EXECUTED**
- **Execution Mode:** Executed atomically inside **one single PostgreSQL transaction** (`BEGIN; ... COMMIT;`, `ON_ERROR_STOP=1`, elapsed `63.1s`) with all `9` internal `BEGIN;`/`COMMIT;` pairs stripped from `21-PRODUCTION-DEMO-DATA.sql` and all `20`, `22`, and `16` assertions enforced inside the transaction before `COMMIT`.

---

## 9. Production Execution Evidence (2026-12-23)

### 9.1 Pre-Demo Recovery Assets
- **Neon Recovery Branch Created:** `pre-demo-20261223` (`br-falling-moon-bdapmzdu`, compute `ep-silent-bar-bd4uc6vb`, created `2026-12-22T19:46:22Z`).
- **Pre-Demo `pg_dump` Archive:** `/Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump` (`383,060` bytes, `SHA-256: 061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d`, `647` entries).
- **Baseline Unchanged Check:** Verified `60` tables, `12` migrations, `19` system accounts, `5` users, `2` customers, `2` bicycles, `8` products, `1` supplier, `3` purchases, `12` inventory units, `1` ticket, `0` invoices, `0` active sessions prior to insertion.

### 9.2 Single-Transaction Notices & Commit
- `PRODUCTION PREFLIGHT PASS: 60 tables, 12 migrations, 19 system accounts, MAIN center, 3 roles, 0 collisions.`
- `PRODUCTION DEMO VERIFICATION PASS: 0 security issues, 0 unbalanced journals, 0 negative stock, existing inventory (12 units) preserved.`
- `ALL 16 INTEGRITY CHECKS PASSED INSIDE TRANSACTION.`
- Transaction committed cleanly (`EXIT: 0`, `63.1s`).

### 9.3 Post-Insertion Committed Counts (Read-Only Verified)
- `Accounts (System)`: `19` | `ServiceCenters`: `1` | `Services`: `35` (`5` existing + `30` demo)
- `Users`: `13` (`5` existing with `has_argon2 = t` + `8` demo with `has_argon2 = f`) | `EmployeeProfiles`: `13` | `UserRoles`: `13` | `UserServiceCenters`: `13` | `UserGroups`: `10`
- `CustomerProfiles`: `12` (`2` existing + `10` demo) | `CustomerAddresses`: `10` | `Cycles`: `27` (`2` existing + `25` demo)
- `Products`: `63` (`8` existing + `55` demo) | `Suppliers`: `9` (`1` existing + `8` demo)
- `Purchases`: `38` (`3` existing + `35` demo) | `PurchaseItems`: `79` | `PurchasePayments`: `38`
- `ServiceCenterInventory`: `54` rows / `685` total units (`12` existing preserved + `673` demo) | `InventoryTransactions`: `199`
- `Appointments`: `35` | `Tickets`: `151` (`1` existing + `150` demo: `120` Completed, `24` Active, `6` Cancelled) | `TicketServices`: `225` | `TicketParts`: `141` | `TicketPartReservationEvents`: `141` | `TicketPartUsageEvents`: `120` | `TicketNotes`: `150` | `ServiceHistory`: `120`
- `Invoices`: `120` | `InvoiceItems`: `300` | `InvoiceItemConsumptionLinks`: `120` | `Payments`: `120` | `ServiceCenterInvoiceSequences` (`MAIN`): `120`
- `Expenses`: `36` | `JournalEntries`: `434` (`3` existing + `431` demo) | `JournalEntryLines`: `1,288`
- `NotificationLogs`: `60` (in-portal only) | `TicketFeedback`: `30` | `AuditLogs`: `43` (`3` existing + `40` demo)

### 9.4 Financial Reconciliation & Integrity (Read-Only Verified)
- `16-DATA-INTEGRITY-VERIFICATION.sql`: **16 / 16 PASS (`0` violations)** on committed Neon production.
- **Trial Balance:** Total Debits `₹1,837,096.33` = Total Credits `₹1,837,096.33` (diff `₹0.00`).
- **Inventory Valuation:** Demo `₹410,048.85` + Existing `₹9,115.50` = Total `₹419,164.35`.
- **Demo Expenses:** `₹613,500.00` | **Demo Invoice Grand Total:** `₹254,461.52` | **WIP Account `1250`:** `₹0.00`.
- **Existing Records Preserved:** All `2` customers (`test customer`, `test2`), `2` bicycles (`sn-1313`, `test-12`), `8` products, `3` purchases (`PUR-20261221-*`), `3` inventory rows (`12` units, `₹9,115.50`), `1` ticket, and `5` staff credentials confirmed intact.

### 9.5 Deployed Application Verification
- **Frontend (`https://freewheeldashboard.netlify.app/`):** `HTTP 200 OK`.
- **Backend (`https://c-api-7x7e.onrender.com`):** Reachable; `POST /api/auth/login` with locked synthetic staff `seed.admin@example.com` + `ValidPass123!` returned **`HTTP 401 Unauthorized`** (no unhandled `500` error; confirms synthetic staff cannot authenticate).
- **Note on Authenticated UI Verification:** Admin login credentials were not requested or stored; client/user should sign in with their real Admin account on `https://freewheeldashboard.netlify.app/` to visually verify dashboards, tickets, inventory, invoices, and financial reports.

### 9.6 Recovery Instructions (After Client Demo)
- Because `19` `BEFORE DELETE` immutability triggers prevent in-place deletion of financial/inventory/ticket/customer/user rows:
  1. **Preferred:** Restore Neon `production` branch from pre-demo branch `pre-demo-20261223` (`br-falling-moon-bdapmzdu`) via Neon Console / `neonctl`, **OR**
  2. Restore `/Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump` (`SHA-256: 061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d`) using `pg_restore`.
- *Caution:* Restoring the pre-demo state will remove any genuine transactions created after `2026-12-22T19:46:22Z`.
