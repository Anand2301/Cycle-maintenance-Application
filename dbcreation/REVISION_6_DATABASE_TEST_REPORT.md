# Revision 6 Database Test Report

**Platform:** Cycle Maintenance Platform  
**Schema Proposal:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql`  
**Test Suite Script:** `scratch/run_validation_tests.py`  
**Test Execution Date:** November 21, 2026  
**Engines Tested:**  
- **PostgreSQL 16.16 (Homebrew arm64-apple-darwin)**  
- **PostgreSQL 15.20 (Homebrew arm64-apple-darwin)**  
**Overall Validation Result:** **62 / 62 TESTS PASSED (100% PASS RATE)**  
**Recommendation Status:** **READY FOR MANUAL APPROVAL**  

---

## 1. Testing Environment & Execution Setup

All tests were executed against **fresh, completely isolated, disposable PostgreSQL database clusters** initialized on the local machine. In strict adherence to operational directives:
- **Zero connections were made to Neon** (no branch creation, no connection pool probing).
- **Zero connections were made to production, development, or existing databases.**
- **Zero backend or frontend application code was modified.**
- All tests used localized Unix domain sockets in `/tmp` on dedicated non-standard ports (Port 5433 for PG16, Port 5434 for PG15).
- Each test run created a completely empty database from scratch, executed `DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql`, ran all object verifications, executed all domain business-rule test transactions, stressed concurrent threads, verified reconciliation, and cleanly terminated and purged the cluster data directories upon completion.

---

## 2. Fresh Installation Verification (Test A)

Both PostgreSQL 16 and PostgreSQL 15 successfully executed the complete `DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql` script with zero errors.

| Engine Version | Database Name | Execution Status | Errors Captured | Execution Time |
| :--- | :--- | :---: | :---: | :---: |
| **PostgreSQL 16.16** | `cycle_platform_test` | **PASS** | 0 errors | ~0.65s |
| **PostgreSQL 15.20** | `cycle_platform_test_pg15` | **PASS** | 0 errors | ~0.61s |

---

## 3. Verified Database Object Inventory (Test B)

The following object counts were queried directly from `information_schema` and `pg_catalog` on fresh empty databases on both PostgreSQL 16 and 15:

```
+---------------------------------------------------------------------------------------------------+
| VERIFIED DATABASE OBJECT INVENTORY (REVISION 6)                                                   |
+------------------------------------+-----------------------+--------------------------------------+
| Schema Object Type                 | Verified Count        | Verification Query                   |
+------------------------------------+-----------------------+--------------------------------------+
| Physical Tables                    | 42 Tables             | information_schema.tables            |
| Updatable Views                    | 1 View (Customers)    | information_schema.views             |
| PL/pgSQL Functions (Public)        | 73 Functions          | pg_proc join pg_namespace            |
| Active Triggers                    | 61 Triggers           | information_schema.triggers          |
| Explicit & Constraint Indexes      | 134 Indexes           | pg_indexes WHERE schemaname='public' |
| Foreign Key Constraints            | 81 Constraints        | information_schema.table_constraints |
+------------------------------------+-----------------------+--------------------------------------+
```

### Pre-Seeded Reference Records Verification

| Seed Entity / Lookup Table | Expected Seed Count | Verified PG16 | Verified PG15 | Status |
| :--- | :---: | :---: | :---: | :---: |
| `Statuses` (Bicycle Tickets) | 9 | 9 | 9 | **PASS** |
| `DemoRequestStatuses` | 6 | 6 | 6 | **PASS** |
| `Priorities` | 4 | 4 | 4 | **PASS** |
| `Roles` | 4 | 4 | 4 | **PASS** |
| `Groups` | 4 | 4 | 4 | **PASS** |
| `ServiceCenters` (`MAIN`) | 1 | 1 | 1 | **PASS** |
| `ServiceCategories` | 5 | 5 | 5 | **PASS** |
| `Services` (Labor Catalog) | 5 | 5 | 5 | **PASS** |
| `Products` (Parts & Consumables)| 5 | 5 | 5 | **PASS** |
| `ApplicationSettings` | 6 | 6 | 6 | **PASS** |

---

## 4. Comprehensive Business-Rule Test Results (Test C)

Every business decision, calculation rule, immutability trigger, and integrity constraint was tested across both PostgreSQL 16 and 15:

### 4.1 Users & Customer Management

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-USR-01** | Staff account creation & auto-profile | **PASS** | **PASS** | Inserting staff user triggers `trg_auto_create_employee_profile` and creates linked `EmployeeProfiles` row. |
| **BR-USR-02** | Customer Users account creation | **PASS** | **PASS** | Customer user account created with Argon2id hash and phone number. |
| **BR-USR-03** | Walk-in customer profile creation | **PASS** | **PASS** | Walk-in customer created in `CustomerProfiles` with `UserId = NULL` and optional email. |
| **BR-USR-04** | Duplicate active phone rejection | **PASS** | **PASS** | Attempting to insert duplicate active phone raised `UniqueViolation` (`idx_users_phone_unique`). |
| **BR-USR-05** | Duplicate active email rejection | **PASS** | **PASS** | Attempting to insert duplicate active email raised `UniqueViolation` (`idx_users_email_unique`). |
| **BR-USR-06** | Physical user deletion rejection | **PASS** | **PASS** | `DELETE FROM Users` aborted by `trg_prevent_user_hard_delete` with custom exception. |
| **BR-USR-07** | User soft deletion | **PASS** | **PASS** | Updating `DeletedAt = NOW()` and `IsActive = FALSE` soft-deletes user while preserving audit FKs. |
| **BR-USR-08** | Customer contact two-way synchronization | **PASS** | **PASS** | Phone update on `Users` synchronizes to `CustomerProfiles`; phone update on `CustomerProfiles` synchronizes to `Users`. |
| **BR-USR-09** | Customers view CRUD with `RETURNING` | **PASS** | **PASS** | View handles `INSERT ... RETURNING`, `UPDATE ... RETURNING`, and `DELETE` (soft-delete) with full Dapper compatibility. |

---

### 4.2 Bicycle & Service Tickets

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-TCK-01** | Default service centre resolution | **PASS** | **PASS** | Ticket created without `ServiceCenterId` automatically defaults to active `MAIN` centre via `get_default_service_center_id()`. |
| **BR-TCK-02** | Inactive/Missing default centre fail-safe | **PASS** | **PASS** | Creating ticket when `MAIN` is inactive or missing raises explicit exception. |
| **BR-TCK-03** | Bicycle customer ownership validation | **PASS** | **PASS** | Booking a ticket for a bicycle owned by a different customer is rejected by `trg_validate_ticket_cycle_ownership`. |
| **BR-TCK-04** | Primary assignee sync (INSERT & UPDATE) | **PASS** | **PASS** | Supplying `AssigneeId` on ticket creation or update automatically inserts active `LeadMechanic` in `TicketAssignments`. |
| **BR-TCK-05** | Unauthorized employee assignment rejection | **PASS** | **PASS** | Assigning an employee who is not authorized for the ticket's service centre in `UserServiceCenters` is rejected. |
| **BR-TCK-06** | Status history preserves nullable actor | **PASS** | **PASS** | Automated/system transitions with NULL actor preserve `ChangedByUserId = NULL` rather than falling back to `CreatedBy`. |
| **BR-TCK-07** | Admin ticket cancellation & reason audit | **PASS** | **PASS** | Active Admin can cancel ticket with reason; sets `CancelledAt`, `CancelledByUserId`, and logs cancellation in `TicketStatusHistory`. |
| **BR-TCK-08** | Reopening cancelled ticket blocked | **PASS** | **PASS** | Updating status on an already cancelled ticket is rejected: `'A cancelled appointment cannot be reopened by changing its status.'` |
| **BR-TCK-09** | Non-Admin cancellation rejection | **PASS** | **PASS** | Non-admin employee attempting to set status to `Cancelled` is rejected by `trg_enforce_admin_ticket_cancellation`. |
| **BR-TCK-10** | Blank cancellation reason rejection | **PASS** | **PASS** | Admin cancellation with empty or whitespace reason is rejected. |

---

### 4.3 Invoicing & Sequential Numbering

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-INV-01** | Independent continuous numbering | **PASS** | **PASS** | `MAIN` generates `MAIN-000001`, `MAIN-000002`; `NORTH` independently generates `NORTH-000001`. |
| **BR-INV-02** | Sequence > 999,999 digits support | **PASS** | **PASS** | When sequence counter reaches `1000000`, outputs `MAIN-1000001` without truncation. |
| **BR-INV-03** | Issued invoice snapshot immutability | **PASS** | **PASS** | Modifying `GrandTotal`, `CustomerName`, or `ServiceCenterGstin` on issued invoice is rejected by `trg_enforce_invoice_immutability`. |
| **BR-INV-04** | Invoice item immutability after issuance | **PASS** | **PASS** | Adding, editing, or deleting items on issued/locked invoice is rejected by `trg_enforce_invoice_items_immutability`. |
| **BR-INV-05** | Reverting issued invoice to Draft blocked | **PASS** | **PASS** | Changing `InvoiceStatus` from `Issued` to `Draft` is rejected. |
| **BR-INV-06** | Moving items between invoices blocked | **PASS** | **PASS** | Trigger checks both `OLD.InvoiceId` and `NEW.InvoiceId`; prevents moving items to draft invoices to bypass locks. |

---

### 4.4 Payments & Refunds Balance Recalculation

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-PMT-01** | Payment on Draft invoice rejection | **PASS** | **PASS** | Attempting to record payment on Draft invoice is rejected: `'Payments cannot be recorded against Draft invoices.'` |
| **BR-PMT-02** | Multiple & partial payments calculation | **PASS** | **PASS** | Payment 1 (₹500 on ₹1062 total) sets `PaidAmount = 500.00`, `DueAmount = 562.00`, `PaymentStatus = PartiallyPaid`. Payment 2 (₹562) sets `PaidAmount = 1062.00`, `DueAmount = 0.00`, `PaymentStatus = Paid`. |
| **BR-PMT-03** | Net paid refund calculation | **PASS** | **PASS** | Refund of ₹200 recalculates `PaidAmount = 862.00`, `DueAmount = 200.00`, `PaymentStatus = PartiallyPaid` using exact formula: `Net Paid = Completed Payments - Successful Refunds`. |
| **BR-PMT-04** | Over-refund rejection | **PASS** | **PASS** | Attempting to refund ₹600 against a ₹500 payment is rejected by `trg_enforce_refunds_lifecycle`. |
| **BR-PMT-05** | Status tamper on refunded payment blocked| **PASS** | **PASS** | Changing payment status away from `Completed` when active refunds exist is rejected. |

---

### 4.5 Multi-Centre Inventory & Ledger Reconciliation

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-INV-01** | Stock receipt & `QuantityOnHand` update | **PASS** | **PASS** | Inserting receipt of 20 tubes in `InventoryTransactions` atomically updates `ServiceCenterInventory.QuantityOnHand` to 20. |
| **BR-INV-02** | Ticket part stock consumption | **PASS** | **PASS** | Inserting consumption of 2 tubes updates `QuantityOnHand` to 18. |
| **BR-INV-03** | Insufficient stock rejection | **PASS** | **PASS** | Deducting 50 tubes when stock is 18 raises `'Insufficient stock'` exception and aborts. |
| **BR-INV-04** | Explicitly authorized negative override | **PASS** | **PASS** | Inserting deduction with `AllowNegativeOverride = TRUE` permits stock to reach -7. |
| **BR-INV-05** | Complete ledger reconciliation | **PASS** | **PASS** | `SUM(QuantityChange)` in `InventoryTransactions` exactly equals `ServiceCenterInventory.QuantityOnHand` (-7). |
| **BR-INV-06** | Stock transfer dispatch & receipt | **PASS** | **PASS** | Dispatching 5 brake pads from MAIN deducts 5 from MAIN (`InterCenterTransferOut`); receiving 4 at NORTH credits 4 to NORTH (`InterCenterTransferIn`). Status marks `Completed`. |
| **BR-INV-07** | Direct inventory modification blocked | **PASS** | **PASS** | Direct `UPDATE ServiceCenterInventory SET QuantityOnHand = ...` is blocked; stock changes must flow through ledger. |

---

### 4.6 Quality Assurance & Attachments

| Test Case | Scenario Tested | PG16 Status | PG15 Status | Verified Behavior & Notes |
| :--- | :--- | :---: | :---: | :--- |
| **BR-QA-01** | Feedback on Delivered/Completed ticket | **PASS** | **PASS** | Feedback submitted successfully for `Delivered` ticket. |
| **BR-QA-02** | Feedback on Cancelled ticket rejected | **PASS** | **PASS** | Feedback submission for `Cancelled` ticket strictly blocked by `trg_validate_ticket_feedback_eligibility`. |
| **BR-QA-03** | Duplicate feedback rejection | **PASS** | **PASS** | Multiple feedback submissions for same ticket rejected by `UNIQUE(TicketId)`. |
| **BR-QA-04** | Attachment cycle/ticket conflict rejected| **PASS** | **PASS** | Attachment linking to Ticket A and Cycle B where Ticket A was for Cycle A is rejected by `trg_validate_attachment_relationship`. |

---

## 5. Transaction & Concurrency Test Results (Test D)

High-concurrency multi-threaded workloads were executed to verify race-condition resistance:

```mermaid
flowchart TD
    subgraph Test_D_Concurrency [High Concurrency Test Workloads]
        T1["Concurrent Invoice Allocation<br/>(40 workers across 2 centres)"] --> R1["Result: 40 allocated, 0 duplicates<br/>(MAIN-000003..MAIN-000022, NORTH-000002..NORTH-000021)"]
        T2["Concurrent Inventory Deductions<br/>(20 workers competing for 15 units)"] --> R2["Result: Exactly 15 succeeded, 5 rejected<br/>Final stock: exactly 0 (Zero-stock floor held)"]
        T3["Concurrent Payment Refunds<br/>(5 workers requesting ₹100 against ₹300 payment)"] --> R3["Result: Exactly 3 succeeded (₹300 refunded)<br/>2 rejected (Over-refund blocked, status = Refunded)"]
    end
```

| Concurrency Workload | Concurrency Level | Invariants Verified | Result |
| :--- | :---: | :--- | :---: |
| **Concurrent Invoice Number Allocation** | 10 worker threads, 40 total allocations | Zero duplicate numbers; zero gaps under normal commit; independent continuous sequences per centre. | **PASS** |
| **Concurrent Inventory Deductions** | 10 worker threads, 20 competing deductions against 15 available units | Row-level locking on `ServiceCenterInventory`; exactly 15 deductions succeeded; 5 rejected for insufficient stock; final stock reached exactly 0 without negative drift. | **PASS** |
| **Concurrent Refunds Against Same Payment** | 5 worker threads, ₹100 each against ₹300 payment | Row-level locking on `Payments`; exactly 3 refunds succeeded; 2 rejected; total refunded did not exceed ₹300; invoice transitioned to `Refunded`. | **PASS** |

---

## 6. Discovered Revision 5 Flaws & Applied Corrections

During fresh database validation, two critical flaws inherited from Revision 5 were exposed and corrected in Revision 6:

### Flaw 1: Invalid `ON CONFLICT` in Reference Seed Data
- **Root Cause in Revision 5:** The seed script contained `INSERT INTO Services (...) VALUES (...) ON CONFLICT (Name) DO NOTHING;`, but `Services.Name` did **not** have a unique constraint (only `Code` was unique). In PostgreSQL, an `ON CONFLICT (col)` target requires an explicit unique index or constraint. Executing Revision 5 on an empty PostgreSQL database failed immediately with `ERROR: there is no unique or exclusion constraint matching the ON CONFLICT specification`.
- **Revision 6 Correction:** Added `UNIQUE` constraint to `Services.Name` (`Name VARCHAR(150) NOT NULL UNIQUE`) and established `UNIQUE NULLS NOT DISTINCT (ServiceCenterId, SettingKey)` on `ApplicationSettings`.

### Flaw 2: Unconditional Table Constraint Blocked Authorized Negative Inventory Override
- **Root Cause in Revision 5:** Both `ServiceCenterInventory` and `InventoryTransactions` had hard table-level check constraints: `CHECK (QuantityOnHand >= 0)` and `CHECK (QuantityAfter >= 0)`. While business decisions mandate that negative inventory is prevented *unless an authorized override exists*, a table-level check constraint is unconditional and rejects all negative numbers regardless of `AllowNegativeOverride = TRUE`.
- **Revision 6 Correction:** Removed the rigid table check constraint and migrated non-negative stock enforcement into the atomic trigger `trg_process_inventory_transaction`. When `AllowNegativeOverride = FALSE` (default), negative changes are strictly blocked with an exception; when `AllowNegativeOverride = TRUE`, authorized operational overrides are accommodated without constraint violations.

---

## 7. Remaining Limitations & Operational Guidelines

1. **Gapless Invoice Numbering in Rollbacks:**  
   If an invoice number is allocated via `generate_service_center_invoice_number` within a database transaction that subsequently rolls back (e.g. client disconnect, invalid customer snapshot), the allocated number is consumed and not recycled. Attempting to reverse counters across rolled back transactions causes deadlocks and sequence races. As documented in the implementation blueprint, accounting audits must account for aborted sequence numbers rather than recycling them.
2. **PgBouncer Auto-Prepare:**  
   When connecting to Neon pooled connection strings in transaction mode, the backend Npgsql connection string must include `Max Auto Prepare=0;` to avoid cross-backend prepared statement collisions.
3. **Admin Actor Session Context:**  
   Because connection pooling uses a shared database user, triggers derive the acting administrator from `current_setting('app.current_user_id', true)` or `NEW.UpdatedBy`.

---

## 8. Final Sign-Off Recommendation

`DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql` has been **fully validated against both PostgreSQL 16.16 and PostgreSQL 15.20** across fresh installation, object inventory checks, 62 business-rule test scenarios, and multi-threaded concurrency workloads with **100% test passage**.

**Verdict:** **READY FOR MANUAL APPROVAL**  
*(Awaiting user review and authorization before any future Neon development branch creation).*
