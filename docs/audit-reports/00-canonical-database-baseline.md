# Canonical Database Baseline — Revision 6.3.1 (Phase 1 Final)

**Source Script:** [`dbcreation/cycle_maintenance_final_schema.sql`](../../dbcreation/cycle_maintenance_final_schema.sql) (identical to `Revision_6.3.1_Final_Schema.sql` modulo whitespace)  
**Verified Locally On:** PostgreSQL 16.16 & PostgreSQL 15.20 (`44` base tables, `3` views, `47` triggers)  
**Live Neon `cycle-maintenance` Status:** Pending read-only verification (no `cycle-maintenance` credentials configured locally).

## Core Object Summary
- **Multi-Service-Centre & Lookup Core:** `Roles` (`Admin`, `Employee`, `Technician`, `Customer`), `Groups`, `Statuses` (9 seeded statuses), `Priorities`, `ServiceCategories`, `DemoRequestStatuses`, `ServiceCenters` (default `Asia/Kolkata`), `ApplicationSettings`.
- **Identity & Auth:** `Users`, `EmployeeProfiles`, `UserRoles`, `UserGroups`, `UserServiceCenters`, `UserTokens`, `UserSessions`, `LoginHistory`, `AuditLogs`, `Technicians` (updatable view).
- **Customers & Bicycles:** `CustomerProfiles`, `CustomerAddresses`, `Customers` (updatable view with E.164 phone normalization and soft-delete trigger), `Cycles` (`Brand VARCHAR(100) NULL`, `BicycleType`, `Colour`, `PurchaseDate`, `SerialNumber`, `QrToken`, `DeletedAt`, `ON DELETE RESTRICT` on `CustomerId`), `CycleOwnershipHistory`.
- **Tickets & Appointments:** `Appointments`, `AppointmentStatusHistory`, `AppointmentDashboardView`, `Tickets`, `TicketStatusHistory` (auto-logged & tamper-protected), `TicketAssignments`, `TicketServices`, `TicketParts`, `TicketNotes`.
- **Catalogue, Inventory & Deferred Phase 2 Structures:** `Services`, `Products`, `ServiceCenterInventory`, `StockTransfers`, `StockTransferItems`, `InventoryTransactions`, `ServiceCenterInvoiceSequences`, `Invoices`, `InvoiceItems`, `Payments`, `PaymentRefunds`, `TicketFeedback`, `Attachments`, `NotificationLogs`.

## Targeted Delta Required for Approved Phase 1/2 Features
1. `schemaversions` migration tracking table.
2. `Tickets` completion/lock columns: `FinalAmount NUMERIC(12,2) NULL CHECK (FinalAmount IS NULL OR FinalAmount >= 0)`, `CompletedBy UUID NULL`, `Diagnosis TEXT NULL`, `WorkPerformed TEXT NULL`, `CompletionNotes TEXT NULL`, `IsLocked BOOLEAN NOT NULL DEFAULT FALSE`.
3. `ServiceHistory` table (absent from Revision 6.3.1) for immutable completion snapshots with `ux_servicehistory_ticketid` (`WHERE TicketId IS NOT NULL`).
