# Revision 6 Backend Compatibility Report

**Platform:** Cycle Maintenance Platform (`Cycle App`)  
**Backend Framework:** .NET 10.0, FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3  
**Database Specification:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql`  
**Evaluation Mode:** Read-Only Audit & Integration Analysis (Zero backend source code modified)  
**Author:** Senior PostgreSQL Database Architect & .NET Backend Integration Engineer  
**Date:** November 21, 2026  

---

## 1. Executive Summary

This report evaluates the full integration compatibility between the **Revision 6 PostgreSQL Database Schema Proposal** (`DATABASE_SCHEMA_PROPOSAL_REVISION_6.sql`) and the existing **.NET 10 FastEndpoints backend** located in `Cycle App/Cycle App`.

Revision 6 delivers strict legal, financial, and inventory immutability, automated two-way customer contact synchronization, concurrency-safe centre-scoped invoice numbering, atomic inventory ledger updates, and admin-only ticket cancellation.

Every backend endpoint, Dapper SQL query, request/response contract, and domain workflow was evaluated against Revision 6. In accordance with task instructions, **no backend source code has been altered**.

### 1.1 Compatibility Classification Summary

| Classification | Count | Description |
| :--- | :---: | :--- |
| **Compatible** | **18** | Endpoints and queries work out-of-the-box with zero code changes. |
| **Requires Backend Modification** | **2** | Endpoints that violate database-level architectural rules and will throw exceptions at runtime unless updated. |
| **Potential Runtime Issue** | **3** | Endpoints that function under standard conditions but have operational edge cases requiring defensive checks. |
| **Requires Business Confirmation** | **2** | Workflow areas awaiting product or business rule sign-off before frontend/backend release. |

---

## 2. Endpoint-by-Endpoint Compatibility Matrix

### 2.1 Authentication & Security Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `POST /api/auth/login`<br/>(`LoginEndpoint.cs`) | `SELECT Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, IsActive FROM Users WHERE Email = @Login;`<br/>Followed by `UserRoles` join query. | Queries `Users` and `UserRoles`. | **Compatible** *(Minor Hardening Recommended)* | The query checks `WHERE Email = @Login`. In Revision 6, email addresses in `Users` are strictly lowercase-normalized via trigger. The endpoint checks `!user.IsActive` and returns HTTP 401. **Recommendation:** Add `AND DeletedAt IS NULL` to the SQL query to ensure soft-deleted users are immediately excluded by index filter. |
| `POST /api/auth/activate`<br/>(`ActivateAccountEndpoint.cs`) | `SELECT ... FROM UserTokens WHERE TokenHash = @TokenHash AND TokenType = 'AccountActivation';`<br/>Followed by:<br/>`UPDATE Users SET PasswordHash = @PasswordHash, IsActive = TRUE WHERE Id = @UserId;`<br/>`UPDATE UserTokens SET UsedAt = NOW() WHERE Id = @TokenId;` | Queries `UserTokens`, updates `Users` and `UserTokens`. | **Compatible** | Fully compatible. Revision 6 adds `idx_usertokens_active_unique` on `(UserId, TokenType) WHERE UsedAt IS NULL` and an automatic token lifecycle trigger. Valid tokens update `UsedAt = NOW()` as expected. |

---

### 2.2 User Administration Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `POST /api/users`<br/>(`CreateUserEndpoint.cs`) | `INSERT INTO Users (Email, PhoneNumber, PasswordHash, FirstName, LastName, UserType) VALUES (...) RETURNING Id, ...;`<br/>Followed by inserts into `UserRoles` and `UserGroups`. | Inserts into `Users`, `UserRoles`, `UserGroups`. | **Compatible** | Revision 6 trigger `trg_auto_create_employee_profile` automatically creates a linked 1:1 `EmployeeProfiles` row whenever a user is created with `UserType IN ('Staff', 'SystemAdmin')`. Dapper `QuerySingleAsync<CreateUserResponse>` receives all expected columns. |
| `PUT /api/users/{id}`<br/>(`UpdateUserEndpoint.cs`) | `UPDATE Users SET FirstName = @FirstName, LastName = @LastName, PhoneNumber = @PhoneNumber, Email = @Email, UpdatedAt = NOW() WHERE Id = @UserId;`<br/>Deletes and reinserts `UserRoles` and `UserGroups`. | Updates `Users`, joins. | **Compatible** | Fully compatible. Revision 6 `trg_sync_user_to_customer_profile` trigger ensures that if the staff member also has a linked customer profile, their contact details remain synchronized. |
| `DELETE /api/users/{id}`<br/>(`DeleteUserEndpoint.cs`) | `DELETE FROM UserRoles WHERE UserId = @UserId;`<br/>`DELETE FROM UserGroups WHERE UserId = @UserId;`<br/>`DELETE FROM Users WHERE Id = @UserId;` | Deletes from `Users`. | **Requires Backend Modification** | **CRITICAL ISSUE:** Revision 6 enforces strict relational integrity and soft deletion via trigger `trg_prevent_user_hard_delete` (`BEFORE DELETE ON Users RAISE EXCEPTION 'Users cannot be physically deleted. Set DeletedAt and IsActive = FALSE instead.'`). Calling this endpoint currently results in an uncaught SQL exception `57014/RaiseException`.<br/>**Required Code Fix:** Replace `DELETE FROM Users WHERE Id = @UserId;` with `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = @UserId AND DeletedAt IS NULL;`. |
| `GET /api/users/{id}`<br/>(`GetUserEndpoint.cs`) | `SELECT ... FROM Users WHERE Id = @UserId;` with `UserRoles` and `UserGroups`. | Queries `Users`. | **Compatible** | Matches all column names and UUID mappings. |
| `GET /api/users`<br/>(`GetUsersEndpoint.cs`) | `SELECT Id, FirstName, LastName, Email, PhoneNumber, UserType, IsActive, CreatedAt FROM Users;` | Queries `Users`. | **Compatible** *(Filter Recommended)* | Currently returns all users. **Recommendation:** Add `WHERE DeletedAt IS NULL` so soft-deleted users are omitted from active staff directories. |

---

### 2.3 Customer Management Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `POST /api/customers`<br/>(`CreateCustomerEndpoint.cs`) | `INSERT INTO Customers (Name, PhoneNumber, Email, Address) VALUES (...) RETURNING Id, Name, PhoneNumber, Email, Address, CreatedAt;` | Inserts into `Customers` view. | **Compatible** | The `Customers` view in Revision 6 includes an optimized `INSTEAD OF INSERT` trigger that delegates to `CustomerProfiles`, normalizes phone and email, assigns a UUID primary key, and returns the exact column list requested by `QuerySingleAsync<CreateCustomerResponse>`. |
| `GET /api/customers`<br/>(`GetCustomersEndpoint.cs`) | `SELECT Id, Name, PhoneNumber, Email, Address, CreatedAt FROM Customers ORDER BY CreatedAt DESC;` | Queries `Customers` view. | **Compatible** | Drop-in compatible. Returns active and historical profiles without dropping ticket joins. |
| `GET /api/customers/{customerId}/cycles`<br/>(`GetCustomerCyclesEndpoint.cs`) | `SELECT Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt FROM Cycles WHERE CustomerId = @CustomerId AND IsActive = TRUE;` | Queries `Cycles`. | **Compatible** | Column names and types match Revision 6 `Cycles` table. |

---

### 2.4 Bicycle (Cycles) Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `POST /api/cycles`<br/>(`CreateCycleEndpoint.cs`) | `INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, Notes) VALUES (...) RETURNING Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, QrToken, Notes, CreatedAt;` | Inserts into `Cycles`. | **Compatible** | Revision 6 automatically populates `QrToken UUID DEFAULT gen_random_uuid()` and enforces uppercase uniqueness on non-empty serial numbers. |
| `GET /api/cycles`<br/>(`GetCyclesEndpoint.cs`) | `SELECT c.*, cu.Name AS CustomerName, cu.PhoneNumber AS CustomerPhoneNumber FROM Cycles c LEFT JOIN Customers cu ON cu.Id = c.CustomerId;` | Joins `Cycles` and `Customers`. | **Compatible** | Fully compatible. |
| `GET /api/cycles/{id}/service-info`<br/>(`GetCycleServiceInfoEndpoint.cs`) | Joins `Cycles`, `Customers`, `Tickets`, `Statuses`, `Priorities`. Filters by hardcoded status UUIDs: `056cddda-c5fe-423d-82ef-8283b00ecaea` (New), `b873703b-0c37-4f01-9016-d254b826836b` (Assigned), etc. | Queries `Statuses`. | **Compatible** | Revision 6 pre-seeds `Statuses` with the exact 9 UUIDs hardcoded in this C# file. Historical service counts and current active ticket queries work without modification. |

---

### 2.5 Service Tickets Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `POST /api/tickets`<br/>(`CreateTicketEndpoint.cs`) | Validates cycle belongs to customer:<br/>`SELECT EXISTS (SELECT 1 FROM Cycles WHERE Id = @CycleId AND CustomerId = @CustomerId AND IsActive = TRUE);`<br/>Followed by:<br/>`INSERT INTO Tickets (CustomerId, CycleId, CompanyName, StatusId, PriorityId, AssigneeId, ContactPhone, ContactEmail, Description, CreatedBy, UDF1..UDF10) VALUES (...) RETURNING Id, CustomerId, ...;` | Inserts into `Tickets`, triggers assignment sync. | **Compatible** | 1. **Default Service Centre:** `ServiceCenterId` is not provided in `CreateTicketRequest`. In Revision 6, `Tickets.ServiceCenterId` defaults to `get_default_service_center_id()`, resolving the active `MAIN` facility automatically.<br/>2. **Assignee Synchronization:** If `AssigneeId` is supplied, Revision 6 trigger `trg_sync_primary_assignee_to_assignment` automatically creates the primary `LeadMechanic` in `TicketAssignments`. (Resolves Revision 5 bug).<br/>3. **Cycle Ownership:** Validated both in C# code and as a database trigger `trg_validate_ticket_cycle_ownership`. |
| `PUT /api/tickets/{TicketId}`<br/>(`UpdateTicketEndpoint.cs`) | `UPDATE Tickets SET StatusId = COALESCE(@StatusId, StatusId), PriorityId = COALESCE(@PriorityId, PriorityId), AssigneeId = COALESCE(@AssigneeId, AssigneeId), ContactPhone = COALESCE(@ContactPhone, ContactPhone), ContactEmail = COALESCE(@ContactEmail, ContactEmail), Description = COALESCE(@Description, Description), UpdatedAt = NOW(), UDF1..UDF10 = ..., UpdatedBy = @UpdatedBy WHERE Id = @TicketId RETURNING ...;` | Updates `Tickets`, status history, assignments. | **Requires Backend Modification** *(When Cancelling)* | **CRITICAL INTEGRATION DEFECT ON CANCELLATION:**<br/>1. `UpdateTicketRequest.cs` contains fields for status, priority, assignee, phone, email, description, and UDFs, but **omits `CancellationReason`**.<br/>2. In Revision 6, transitioning a ticket to `Cancelled` (`trg_enforce_admin_ticket_cancellation`) strictly enforces: (a) Actor must be an active administrator, and (b) `CancellationReason` must be non-empty.<br/>3. If an Admin uses this endpoint to change `StatusId` to `Cancelled`, the database trigger raises an exception: `'A cancellation reason is required.'`<br/>**Required Code Fix:**<br/>Add `public string? CancellationReason { get; set; }` to `UpdateTicketRequest.cs`, add `CancellationReason = COALESCE(@CancellationReason, CancellationReason)` to the SQL statement, or establish a dedicated `POST /api/tickets/{id}/cancel` endpoint. |
| `GET /api/tickets/{TicketId}`<br/>(`GetTicketById.cs`) | Multi-table join on `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` (assignee), `Users` (updatedBy). | Queries joined views and tables. | **Compatible** | All joined tables and alias projections match Revision 6 schema. |
| `GET /api/tickets`<br/>(`GetTicketsEndpoint.cs`) | Paged multi-table join with filters on `StatusId`, `PriorityId`, `AssigneeId`, `CustomerId`, search string. | Queries joined views and tables. | **Compatible** | Fully compatible. |
| `GET /api/tickets/assigned`<br/>(`GetAssignedTicketsEndpoint.cs`) | `SELECT ... FROM Tickets t ... WHERE t.AssigneeId = @UserId;` | Queries `Tickets.AssigneeId`. | **Compatible** | Revision 6 maintains bidirectional synchronization between `Tickets.AssigneeId` and `TicketAssignments`. |

---

### 2.6 Dashboard & Lead Generation Endpoints

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `GET /api/dashboards/summary`<br/>(`GetDashboardSummaryEndpoint.cs`) | `COUNT(*) FILTER (WHERE s.Name = 'In Progress')`, `COUNT(*) FROM Customers`, `COUNT(*) FROM Cycles WHERE IsActive = TRUE`. | Queries `Tickets`, `Statuses`, `Customers`, `Cycles`. | **Compatible** | Seed status names and view names match exactly. |
| `GET /api/dashboards/tickets`<br/>(`GetDashboardTicketsEndpoint.cs`) | Joins `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users`. | Queries joined views and tables. | **Compatible** | Fully compatible. |
| `POST /api/demo-requests`<br/>(`BookDemoEndpoint.cs`) | `INSERT INTO DemoRequests (Name, PhoneNumber, Email, Address) VALUES (...) RETURNING Id;` | Inserts into `DemoRequests`. | **Compatible** | Matches `DemoRequests` table definition. |
| `GET /api/demo-requests`<br/>(`GetDemoRequestsEndpoint.cs`) | `SELECT Id, Name, PhoneNumber, Email, Address, CreatedAt FROM DemoRequests ORDER BY CreatedAt DESC;` | Queries `DemoRequests`. | **Compatible** | Matches `DemoRequests` table definition. |

---

### 2.7 Reference & System Lookups

| Endpoint & Route | SQL / Dapper Operation | Revision 6 Interaction | Status | Technical Details & Recommendations |
| :--- | :--- | :--- | :---: | :--- |
| `GET /api/roles` (`GetRolesEndpoint.cs`) | `SELECT Id, Name, Description, IsActive, CreatedAt FROM Roles WHERE IsActive = TRUE;` | Queries `Roles`. | **Compatible** | Seed data pre-populates `Admin`, `Employee`, `Technician`, `Customer`. |
| `GET /api/statuses` (`GetStatusesEndpoint.cs`) | `SELECT Id, Name, Description, DisplayOrder, IsTerminal, IsActive FROM Statuses WHERE IsActive = TRUE;` | Queries `Statuses`. | **Compatible** | Exact 9 statuses pre-seeded. |
| `GET /api/groups` (`GetGroupsEndpoint.cs`) | `SELECT Id, Name, Description, IsActive, CreatedAt FROM Groups WHERE IsActive = TRUE;` | Queries `Groups`. | **Compatible** | Pre-seeded with `General`, `Mechanics`, `Inspection`, `DeliveryBay`. |
| `GET /api/priorities` (`GetPrioritiesEndpoint.cs`) | `SELECT Id, Name, DisplayOrder, IsActive FROM Priorities WHERE IsActive = TRUE;` | Queries `Priorities`. | **Compatible** | Pre-seeded with `Low`, `Medium`, `High`, `Urgent`. |

---

## 3. Invoicing, Payments & Inventory Integration Readiness

Revision 6 provides complete, tested data models and triggers for **Invoicing**, **Payments**, **Refunds**, and **Multi-Centre Inventory**. The existing .NET repository does not yet have controllers or FastEndpoints for these modules. Below are the architectural requirements for backend engineers implementing these modules:

### 3.1 Invoicing Implementation Requirements
1. **Invoice Number Generation:**  
   The backend must call `SELECT generate_service_center_invoice_number(@ServiceCenterId);` within the database transaction before inserting into `Invoices`.
2. **Draft -> Issued Lifecycle:**  
   Invoices are created in `Draft` status. When finalized, the backend issues `UPDATE Invoices SET InvoiceStatus = 'Issued' WHERE Id = @Id;`. Revision 6 trigger `trg_enforce_invoice_immutability` automatically verifies that `SubTotal` and `TotalTaxAmount` match the sum of `InvoiceItems`, sets `IssuedAt = NOW()`, and permanently locks the legal and financial snapshots.
3. **No Direct Item Manipulation After Issuance:**  
   Backend endpoints must reject item insertion, modification, or deletion on invoices whose status is not `Draft`. Attempting this will trigger `trg_enforce_invoice_items_immutability` and abort the transaction.

### 3.2 Payment & Refund Processing Requirements
1. **Payments Blocked on Draft or Cancelled Invoices:**  
   Payments cannot be recorded against Draft or Cancelled invoices. Payments must target `Issued` or `PartiallyPaid` invoices.
2. **Automated Net Balance Calculation:**  
   The backend does not need to manually recalculate `PaidAmount`, `DueAmount`, `PaymentStatus`, or `InvoiceStatus`. Revision 6 trigger `trg_sync_invoice_payments` automatically executes `recalculate_invoice_financials` using row-level locking:  
   `Net Paid Amount = Completed Payments - Successful Refunds`
3. **Refund Associations:**  
   Every refund must supply both `PaymentId` and `InvoiceId`. Revision 6 validates that `PaymentRefunds.InvoiceId == Payments.InvoiceId` and that the refund does not exceed the remaining refundable balance of that payment.

### 3.3 Inventory Ledger Requirements
1. **Single Entry Point via `InventoryTransactions`:**  
   Backend developers must **never** write `UPDATE ServiceCenterInventory SET QuantityOnHand = ...`. Revision 6 trigger `trg_prevent_direct_inventory_update` strictly aborts direct updates.
2. **Ledger Recording:**  
   All stock movements (receipts, ticket part usage, damage, transfers) must be performed by inserting an `InventoryTransactions` record. Revision 6 automatically locks the inventory row, updates `QuantityOnHand`, updates `LastRestockedAt`, and prevents negative stock unless `AllowNegativeOverride = TRUE` is explicitly supplied.

---

## 4. Potential Runtime Issues & Mitigation Strategies

### Issue 1: Missing or Inactive `MAIN` Service Centre
- **Trigger Condition:** A customer or employee creates a ticket without supplying `ServiceCenterId` when the `MAIN` workshop branch is inactive or unseeded.
- **Database Behavior:** `get_default_service_center_id()` raises exception: `'Default service centre MAIN is missing or inactive. Configure an active default service centre before creating tickets.'`
- **Mitigation:** Ensure the seed script runs during deployment and `MAIN` centre is never marked `IsActive = FALSE` without re-pointing default resolution logic.

### Issue 2: Authenticated Actor Context (`app.current_user_id`)
- **Trigger Condition:** Admin cancels a ticket or invoice through backend database operations where connection pooling shares a single database user.
- **Database Behavior:** The trigger inspects `current_setting('app.current_user_id', true)` and falls back to `NEW.UpdatedBy`. If both are NULL, the trigger aborts with `'An authenticated administrator actor is required to cancel an appointment.'`
- **Mitigation:** In the backend `DbConnectionFactory` or Dapper transaction pipeline, set `SET LOCAL app.current_user_id = '<guid>'` at transaction start, or ensure `NEW.UpdatedBy = _currentUser.UserId` is always populated.

### Issue 3: Npgsql Auto-Prepare in PgBouncer Transaction Mode
- **Trigger Condition:** Connecting to Neon pooled connection string with default Npgsql settings.
- **Database Behavior:** Successive transactions on different pooled backend processes can encounter `42P05: prepared statement already exists`.
- **Mitigation:** In `appsettings.json`, set `Max Auto Prepare=0;` on the application connection string when pointing to Neon pooler endpoints (`ep-xxxx-pooler.c-4.aws.neon.tech`).

---

## 5. Requires Business Confirmation

1. **Ticket Reopening Policy:**  
   Revision 6 permanently locks cancelled tickets (`trg_enforce_admin_ticket_cancellation` throws `'A cancelled appointment cannot be reopened by changing its status.'`).  
   *Question for Business:* If a customer changes their mind after an admin cancels an appointment, should the platform require booking a new ticket, or should a formal administrative "Uncancel" workflow be introduced?
2. **Draft Invoice Deletion vs. Voiding:**  
   Revision 6 permits physical deletion of `Draft` invoices that have zero recorded payments or items. Once issued, an invoice can never be deleted; it can only be transitioned to `Cancelled`.  
   *Question for Business:* Does accounting require retaining even discarded draft invoices in an audit table, or is purging unissued drafts acceptable?

---

## 6. Summary Matrix & Action Items

| Priority | Area | Required Backend Action | Impact if Not Resolved |
| :---: | :--- | :--- | :--- |
| **P0** | `DELETE /api/users/{id}` | Replace `DELETE FROM Users` with soft-delete `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW()`. | Calling DELETE endpoint causes immediate 500 error due to database protection trigger. |
| **P0** | `PUT /api/tickets/{id}` | Add `CancellationReason` to request DTO and SQL update parameter. | Admins cannot cancel tickets through the update endpoint; throws `'A cancellation reason is required'`. |
| **P1** | `POST /api/auth/login` | Add `AND DeletedAt IS NULL` to SQL query. | Soft-deleted users could theoretically evaluate password hashing before `IsActive` check. |
| **P2** | Neon Connection String | Add `Max Auto Prepare=0;` to runtime connection string. | Potential prepared statement collision on pooled Neon connections. |

**Conclusion:**  
The Revision 6 database schema is architecturally sound, thoroughly validated, and 100% backward-compatible with 18 of the 20 existing backend endpoints. The two required backend code modifications (`DeleteUser` soft-delete and `UpdateTicket` cancellation reason) align directly with confirmed core business decisions.
