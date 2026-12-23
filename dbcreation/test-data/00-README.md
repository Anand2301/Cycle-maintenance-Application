# Freewheel Factory — Comprehensive Realistic Test Dataset (`dbcreation/test-data/`)

**Effective Schema Baseline:** `Revision_6.3.1_Final_Schema.sql` + 12 migrations (`20261214_01` through `20261220_02`) → **60 public base tables**, **3 views**, **103 triggers**, **97 functions**, **19 protected system accounts**.

> [!CAUTION]
> **ISOLATED LOCAL POSTGRESQL 16 ONLY:** Never execute these seed scripts against Neon production (`cycle-maintenance`) or any live customer database. All data is 100% synthetic (fictional Tamil Nadu names, `+919000...` test phone numbers, `@example.com` emails).

---

## 1. Deliverables Index

| File | Purpose |
| :--- | :--- |
| `00-README.md` | Overview, quick-start execution order, and safety rules |
| `01-APPLICATION-AND-SCHEMA-ANALYSIS.md` | Effective 60-table schema, triggers, constraints, and business rules |
| `02-TABLE-COVERAGE-MATRIX.md` | Complete 60-table classification, dependencies, and seed counts |
| `03-RELATIONSHIP-AND-INSERTION-ORDER.md` | Topological FK insertion graph and trigger-handling strategy |
| `04-BUSINESS-SCENARIO-MATRIX.md` | Covered vs unsupported business scenarios (honest schema mapping) |
| `05-preflight-validation.sql` | Read-only pre-seed schema & reference-data verification |
| `06-master-data.sql` | Staff (1 Admin, 2 Managers, 5 Technicians), 35 Services, 60 Products |
| `07-customers-and-bicycles.sql` | 10 Customers, CustomerAddresses, 25 Bicycles (5×2 + 5×3) |
| `08-suppliers-and-purchases.sql` | 8 Suppliers, 35 Posted Purchases, PurchaseItems, PurchasePayments, Journals |
| `09-inventory.sql` | InventoryTransactions (`Received`), ServiceCenterInventory WAC/valuation |
| `10-appointments.sql` | 35 Appointments across all supported statuses |
| `11-service-tickets-and-history.sql` | 150 Service Tickets (6/bike), TicketServices, TicketParts, Usage/Reservation Events |
| `12-invoices-and-payments.sql` | Invoices (`TicketConsumption`), InvoiceItems, ConsumptionLinks, Payments, Journals |
| `13-accounts-and-expenses.sql` | 36 Workshop Expenses + double-entry JournalEntries / JournalEntryLines |
| `14-notifications-and-audit.sql` | TicketFeedback, NotificationLogs (in-portal/3-day reminders), AuditLogs |
| `15-COMPLETE-TEST-DATA.sql` | Standalone single-transaction/idempotent script combining `06`–`14` |
| `16-DATA-INTEGRITY-VERIFICATION.sql` | Automated PASS/FAIL structural, inventory, billing, and accounting checks |
| `17-TEST-DATA-CLEANUP.sql` | Safe seed-only cleanup (handles immutable ledger triggers cleanly) |
| `18-EXPECTED-REPORT-RESULTS.md` | Independently computed expected totals vs actual API/DB report totals |
| `19-FINAL-VERIFICATION-REPORT.md` | Execution evidence, idempotency, cleanup, API/dashboard checks, and verdicts |

---

## 2. Quick Execution Order (Isolated Local PG16 Only)

```bash
psql -h 127.0.0.1 -p 5440 -U postgres -d cycle_seed_test -v ON_ERROR_STOP=1 -f dbcreation/test-data/05-preflight-validation.sql
psql -h 127.0.0.1 -p 5440 -U postgres -d cycle_seed_test -v ON_ERROR_STOP=1 -f dbcreation/test-data/15-COMPLETE-TEST-DATA.sql
psql -h 127.0.0.1 -p 5440 -U postgres -d cycle_seed_test -v ON_ERROR_STOP=1 -f dbcreation/test-data/16-DATA-INTEGRITY-VERIFICATION.sql
```
