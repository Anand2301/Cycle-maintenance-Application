# 03 — Relationship & Topological Insertion Order

## 1. Topological Insertion Order

1. **Pre-existing Reference Data (`05-preflight-validation.sql`):** Verify `ServiceCenters` (`MAIN`), `Roles` (5), `Statuses` (9), `Priorities` (4), `Groups` (4), `Accounts` (19), `ExpenseCategories` (6), `ServiceCategories` (5).
2. **Master Data (`06-master-data.sql`):**
   - `Users` (1 Admin, 2 Managers, 5 Technicians) → `trg_auto_create_employee_profile` auto-creates `EmployeeProfiles` → `UPDATE EmployeeProfiles`.
   - `UserRoles`, `UserServiceCenters`, `UserGroups`.
   - `Services` (reuse 5 + insert 30 = 35), `Products` (reuse 5 + insert 55 = 60).
3. **Customers & Bicycles (`07-customers-and-bicycles.sql`):**
   - `CustomerProfiles` (10), `CustomerAddresses` (10), `Cycles` (25: 5×2 + 5×3).
4. **Suppliers & Purchases (`08-suppliers-and-purchases.sql`):**
   - `Suppliers` (8).
   - `Purchases` (35 Posted, including 3 anonymous `SupplierId = NULL`), `PurchaseItems` (~90), `PurchasePayments` (35), `JournalEntries` + `JournalEntryLines` (35 purchase journals: `Dr 1200 Inventory Asset` + `Dr 1300/1310 Tax`, `Cr 1100 Cash / 1110 UPI`).
5. **Inventory (`09-inventory.sql`):**
   - `InventoryTransactions` (`Received` for all ~90 purchase lines) → `trg_process_inventory_transaction` initializes `ServiceCenterInventory` and sets `QuantityOnHand` and `QuantityAfter`.
   - `UPDATE ServiceCenterInventory` sets `AverageUnitCost`, `TotalInventoryValue`, `ValuationStatus = 'Known'`, and `LowStockThreshold`.
6. **Appointments (`10-appointments.sql`):**
   - `Appointments` (35 across `Booked`, `Confirmed`, `Completed`, `Cancelled`, `NoShow`; `TicketCreated` linked after ticket creation) → `trg_auto_log_appointment_history` logs `AppointmentStatusHistory`.
7. **Service Tickets & History (`11-service-tickets-and-history.sql`):**
   - Insert `Tickets` (150) in unlocked intermediate status (`In Progress` / `Ready for Collection` / `Assigned` / `New`), with `ServiceCenterId = MAIN`.
   - Insert `TicketServices` (~240), `TicketParts` (~200), `TicketPartReservationEvents`, `InventoryTransactions` (`ConsumedInTicket` for used parts), `JournalEntries` + `JournalEntryLines` (WIP `Dr 1250 / Cr 1200`), `TicketPartUsageEvents`, and `TicketNotes` (150).
   - Update `ServiceCenterInventory` (`ReservedQuantity` for active reserved tickets; `TotalInventoryValue = QuantityOnHand * AverageUnitCost`).
   - Transition 120 tickets to `Completed` + `IsLocked = TRUE` (`trg_enforce_ticket_completion_lock` validates & `trg_auto_log_ticket_status_history` logs history) and 6 tickets to `Cancelled` (with `SET LOCAL app.current_user_id` for Admin cancellation trigger).
   - Insert `ServiceHistory` (120) for completed tickets and link `TicketCreated` appointments.
8. **Invoices & Payments (`12-invoices-and-payments.sql`):**
   - Sync `ServiceCenterInvoiceSequences` (`MAIN` = 120).
   - Insert `Invoices` (120, `StockHandlingMode = 'TicketConsumption'`, `InvoiceStatus = 'Paid'`, `PaymentStatus = 'Paid'`).
   - Insert `InvoiceItems` (~360 services + parts).
   - Insert `JournalEntries` + `JournalEntryLines` (Sales + COGS `Dr 5100 / Cr 1250`, and Customer Payment `Dr 1100/1110 / Cr 1150`).
   - Insert `InvoiceItemConsumptionLinks` (~180) and `Payments` (120).
9. **Accounts & Expenses (`13-accounts-and-expenses.sql`):**
   - Insert `JournalEntries` + `JournalEntryLines` (`Dr 52xx / Cr 1100/1110`) and `Expenses` (36).
10. **Notifications & Audit (`14-notifications-and-audit.sql`):**
    - Insert `TicketFeedback` (30), `NotificationLogs` (60), `AuditLogs` (40).
