# 19 — Final Seed Data Generation & Verification Report

**Date:** 2026-12-23  
**Scope:** Complete database analysis, realistic 6-month synthetic seed dataset (`dbcreation/test-data/`), and isolated PostgreSQL 16 + `.NET 10` API verification.  
**Safety Confirmation:** Zero Neon/production access, zero production writes/migrations, zero schema/business-logic modifications, triggers/constraints never disabled, zero real SMS/WhatsApp/email delivery, zero Git commits/pushes/deployments.

---

## 1. Executive Summary & Effective Schema Baseline

- **Effective Schema:** `Revision_6.3.1_Final_Schema.sql` + 12 migrations (`20261214_01`–`20261220_02`) → **60 public base tables**, **3 views**, **103 triggers**, **97 functions**, **19 protected system accounts**.
- **Tables Analysed:** `60 / 60` (100% documented in `02-TABLE-COVERAGE-MATRIX.md`).
- **Tables Populated (Reference + Seeded):** `49` tables populated (`12` pre-seeded reference/system tables preserved + `37` operational/transactional/financial/audit tables populated via seed SQL + triggers).
- **Tables Intentionally Left Empty (`11`):** `usertokens`, `usersessions`, `loginhistory`, `customerotpchallenges` (security-sensitive / postponed OTP), `cycleownershiphistory` (no transfers), `stocktransfers` & `stocktransferitems` (single active center `MAIN`), `ticketadvances` (full settlement at invoice), `attachments` (no binary files in SQL), `paymentrefunds` (refunds deferred), `demorequests` (public marketing form).

---

## 2. Generated Dataset Summary (`dbcreation/test-data/`)

- **Staff:** `8` synthetic users (`1` Admin, `2` Managers, `5` Technicians; Tech 5 has `0` assigned jobs) + trigger-created `EmployeeProfiles` + `UserRoles`, `UserServiceCenters`, `UserGroups`.
- **Catalogue:** `35` Services (`5` pre-seeded + `30` new) and `60` Products (`5` pre-seeded + `55` new across `0%`–`28%` GST, `51` stocked + `4` out-of-stock).
- **Customers & Bicycles:** `10` Customers (`5` with `2` bikes + `5` with `3` bikes = `25` Bicycles).
- **Suppliers & Purchases:** `8` Suppliers, `35` Posted full-paid purchases (including `3` anonymous `SupplierId = NULL`), repeat purchases at varying costs for WAC, `Exclusive` & `Inclusive` GST, `35` `PurchasePayments`, `35` balanced journals.
- **Appointments & Tickets:** `35` Appointments; `150` Service Tickets (`6` per bicycle: `120` Completed/Locked, `24` Active, `6` Cancelled), `TicketServices`, `TicketParts`, `TicketPartReservationEvents`, `TicketPartUsageEvents`, `InventoryTransactions`, `ServiceHistory` (`120`), `TicketNotes` (`150`).
- **Invoices, Payments & Expenses:** `120` `TicketConsumption` Paid Invoices, `InvoiceItems`, `InvoiceItemConsumptionLinks`, `120` Cash/UPI `Payments`, `36` Workshop `Expenses` across 6 months & 6 categories, all with balanced double-entry `JournalEntries` & `JournalEntryLines`.
- **Feedback, Notifications & Audit:** `30` `TicketFeedback`, `60` `NotificationLogs` (`PushNotification` only), `40` `AuditLogs`.

---

## 3. Integrity, Idempotency, Cleanup & API Verification Results

- **Preflight (`05-preflight-validation.sql`):** **PASS** (`tables=60, versions=12, system_accounts=19, main_center=1, roles=3`).
- **Integrity Verification (`16-DATA-INTEGRITY-VERIFICATION.sql`) — Run 1 & Run 2 (Idempotency):** **16 / 16 PASS (`0` violations)** on both runs:
  - `01_exactly_10_seeded_customers` (`PASS`), `02_exactly_25_seeded_bicycles` (`PASS`), `03_every_seeded_customer_owns_2_to_3_bicycles` (`PASS`), `04_every_seeded_bicycle_has_at_least_5_tickets` (`PASS`), `05_ticket_customer_matches_cycle_owner` (`PASS`), `06_completed_tickets_are_locked_with_service_history` (`PASS`), `07_no_negative_stock_or_over_reserved` (`PASS`), `08_inventory_qty_matches_ledger_sum` (`PASS`), `09_inventory_valuation_matches_purchase_minus_cogs` (`PASS`), `10_invoice_totals_match_invoice_items` (`PASS`), `11_no_technician_authorized_discounts` (`PASS`), `12_payments_match_paid_invoices` (`PASS`), `13_all_journal_entries_balanced` (`PASS`), `14_wip_account_1250_net_zero_after_matched_invoices` (`PASS`), `15_tech5_has_zero_assigned_tickets` (`PASS`), `16_no_duplicate_normalized_skus` (`PASS`).
- **Cleanup (`17-TEST-DATA-CLEANUP.sql`) + Re-Apply:** **PASS** (deleted mutable seeded rows cleanly without disabling triggers, then re-applied `15-COMPLETE-TEST-DATA.sql` and re-verified `16/16 PASS`).
- **API Verification (`127.0.0.1:5299` → `cycle_maintenance_test` on PG16 `5440`):**
  - `POST /api/auth/login` (`seed.admin@example.com`): `200 OK`
  - `/api/customers` (`10`), `/api/cycles` (`25`), `/api/parts` (`60`), `/api/services` (`35`), `/api/suppliers` (`8`), `/api/purchases` (`35`), `/api/inventory` (`51`), `/api/tickets` (`150`), `/api/invoices` (`120`), `/api/users/workload` (`8`), `/api/accounts/dashboard` (`200 OK`), `/api/accounts/trial-balance` (`isBalanced=True`), `/api/accounts/stock-valuation` (`knownSubtotal=410048.85` — exact match to `18-EXPECTED-REPORT-RESULTS.md`).
- **Unsupported Scenarios (Documented, Not Fabricated):** Supplier credit/partial purchase payments (`chk_purchases_posted_paid`), opening balances (`P17-06`), refunds/invoice corrections (`P17-07`), active OTP/tokens (postponed).

---

## 4. Final Verdicts

| Dimension | Verdict |
| :--- | :---: |
| **SQL Generation Readiness** | **GO (LOCAL)** |
| **Isolated Database Execution** | **GO (LOCAL)** |
| **Relational Data Integrity** | **GO (LOCAL)** |
| **Inventory Reconciliation** | **GO (LOCAL)** |
| **Invoice & Payment Reconciliation** | **GO (LOCAL)** |
| **Accounting Reconciliation** | **GO (LOCAL)** |
| **Application Integration Readiness** | **GO (LOCAL)** |

> **PRODUCTION NOTE:** A `GO (LOCAL)` verdict is strictly for isolated local PostgreSQL 16 testing and does **not** authorize executing `15-COMPLETE-TEST-DATA.sql` against Neon production.
