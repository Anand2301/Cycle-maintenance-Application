# 01 — Application & Effective Schema Analysis

**Effective Database Schema:** `Revision_6.3.1_Final_Schema.sql` + 12 migrations (`20261214_01` through `20261220_02`).  
**Object Counts:** `60` public base tables, `3` views (`appointmentdashboardview`, `customers`, `technicians`), `103` triggers, `97` functions, `19` protected system accounts, `5` roles (`Admin`, `Manager`, `Technician`, `Employee`, `Customer`).

---

## 1. Key Architectural & Trigger Constraints Governing Seed Data

1. **Staff & EmployeeProfiles Auto-Creation (`trg_auto_create_employee_profile_trigger`):**
   - Inserting a `Users` row with `UserType IN ('Staff', 'SystemAdmin')` automatically inserts a corresponding `EmployeeProfiles` row (`ON CONFLICT (UserId) DO NOTHING`).
   - Seed SQL inserts `Users` first and then `UPDATE`s `EmployeeProfiles` with `EmployeeCode`, `Designation`, `Department`, `HireDate`, and `Specialization`.
   - Passwords are never plaintext; seeded synthetic staff reuse a verified PBKDF2-HMAC-SHA256 hash format compatible with `PasswordHasher` (non-production synthetic test password only, never overwriting existing Admin accounts).
2. **Inventory Ledger Enforcement (`trg_prevent_direct_inventory_update_trigger` & `trg_process_inventory_transaction_trigger`):**
   - Direct `UPDATE` on `ServiceCenterInventory.QuantityOnHand` is blocked when `pg_trigger_depth() <= 1`.
   - Inserting into `InventoryTransactions` (`Received` / `ConsumedInTicket`) automatically initializes `ServiceCenterInventory` and updates `QuantityOnHand`, `QuantityAfter`, and `LastRestockedAt`.
   - `AverageUnitCost`, `TotalInventoryValue`, `ValuationStatus`, `ReservedQuantity`, and `LowStockThreshold` are maintained alongside the ledger.
3. **Ticket Completion Lock & Admin Cancellation (`trg_enforce_ticket_completion_lock_trigger`, `trg_enforce_admin_ticket_cancellation_trigger`):**
   - Completed tickets require `IsLocked = TRUE`, `AssigneeId IS NOT NULL`, `FinalAmount >= 0`, `CompletedAt IS NOT NULL`, and `CompletedBy IS NOT NULL`.
   - Line-item triggers (`trg_enforce_ticketservices_lock_trigger`, `trg_enforce_ticketparts_lock_trigger`) block inserting/updating child lines once a ticket is locked. Therefore, tickets must be inserted in an unlocked status (`Ready for Collection`), populated with `TicketServices` / `TicketParts` / `TicketPartUsageEvents` / `TicketNotes`, and then `UPDATE`d to `Completed` + `IsLocked = TRUE` (which also logs `TicketStatusHistory` automatically).
   - Transitioning a ticket to `Cancelled` requires transaction-local `SET LOCAL app.current_user_id = '<admin_uuid>'` and a non-empty `CancellationReason`.
4. **Purchase & Tax Constraints (`chk_purchases_posted_paid`, `chk_purchases_tax_split`):**
   - Every `Posted` purchase must be paid in full (`PaymentMethod IN ('Cash', 'UPI')`, `PaidAmount = GrandTotal`, `PostedAt IS NOT NULL`, `PostedBy IS NOT NULL`). Supplier credit/partial purchases are **not supported** by the current schema.
   - If `TaxEligibility = 'Unknown'`, `RecoverableTaxAmount = 0` and `NonRecoverableTaxAmount = 0`; for `Eligible`/`Ineligible`, `TotalTaxAmount = RecoverableTaxAmount + NonRecoverableTaxAmount`.
5. **Double-Entry Accounting & WIP Clearing (`chk_journalentries_balanced`, `chk_journallines_one_side`, Account `1250`):**
   - Every `JournalEntries` row has `Status = 'Posted'` and `TotalDebit = TotalCredit > 0`.
   - Every `JournalEntryLines` row has strictly one positive side (`DebitAmount > 0` XOR `CreditAmount > 0`).
   - Phase 17.4 WIP Clearing flow: `ConfirmPartUse` posts `Dr 1250 Workshop Job Cost / WIP Clearing` / `Cr 1200 Inventory Asset`; `IssueInvoice` (`StockHandlingMode = 'TicketConsumption'`) posts `Dr 1150 Customer Receivable`, `Cr 4100/4200 Revenue`, `Cr 2300 Output Tax`, and `Dr 5100 COGS` / `Cr 1250 WIP Clearing`; `RecordPayment` posts `Dr 1100 Cash / 1110 UPI` / `Cr 1150 Customer Receivable`.
6. **Immutability Triggers:**
   - `expenses`, `inventorytransactions`, `journalentries`, `journalentrylines`, `purchases` (`Posted`), `purchaseitems` (`Posted`), `servicehistory`, `ticketadvances`, `ticketstatushistory`, `appointmentstatushistory`, `customerprofiles`, `cycles`, `tickets`, `appointments`, `users` have `BEFORE DELETE` / tamper-prevention triggers.
   - Because triggers are **never disabled**, `17-TEST-DATA-CLEANUP.sql` cleans all mutable/unlocked seeded tables cleanly and documents the immutable ledger tables that require database recreation (or `dropdb`/`createdb`) in disposable local environments.
