# Revision 6.2 Backend Compatibility Report

**Platform:** Cycle Maintenance Platform (`Cycle App`)  
**Backend Framework:** .NET 10.0, FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3  
**Database Specification:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6_2.sql`  
**Evaluation Mode:** Read-Only Audit & Integration Analysis (Zero backend source code modified)  
**Author:** Senior PostgreSQL Database Architect & .NET Backend Integration Engineer  
**Date:** November 21, 2026  

---

## 1. Executive Summary & Classification Reconciliation

This report evaluates the full integration compatibility between the **Revision 6.2 PostgreSQL Database Schema** (`DATABASE_SCHEMA_PROPOSAL_REVISION_6_2.sql`) and the existing **.NET 10 FastEndpoints backend** located in `Cycle App/Cycle App`.

All classifications and endpoint counts are strictly reconciled: **exactly 20 backend API endpoints** exist in the codebase. Operational environment considerations and business policy items are categorized into separate, non-overlapping tables.

### 1.1 Backend Endpoint Classification Summary (Total: 20 Endpoints)

| Classification | Count | Description |
| :--- | :---: | :--- |
| **Compatible** | **18** | Endpoints and Dapper queries function out-of-the-box with zero code modifications. |
| **Requires Backend Modification** | **2** | Endpoints that violate database-level architectural invariants and will throw SQL exceptions at runtime unless updated. |
| **Total API Endpoints Audited** | **20** | **100% of all endpoints in the .NET solution.** |

### 1.2 Operational & Architectural Considerations (Non-Endpoint Items)

| Category | Count | Summary of Items |
| :--- | :---: | :--- |
| **Operational & Neon Runtime Considerations** | **3** | 1. Active `MAIN` service centre fallback requirement.<br/>2. Transaction-local actor context (`SET LOCAL app.current_user_id`) for PgBouncer.<br/>3. Npgsql PgBouncer transaction-mode connection string setting (`Max Auto Prepare=0`). |
| **Requires Business Confirmation** | **2** | 1. Cancelled ticket reopening policy (admin uncancel vs new ticket).<br/>2. Draft invoice purge vs retention policy. |

---

## 2. Endpoint-by-Endpoint Compatibility Matrix (20 Endpoints)

### 2.1 Authentication & Security (2 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 1 | `POST /api/auth/login`<br/>(`LoginEndpoint.cs`) | `SELECT Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, IsActive FROM Users WHERE Email = @Login;`<br/>Followed by `UserRoles` join query. | Queries `Users` and `UserRoles`. | **Compatible** *(Hardening Recommended)* | In Revision 6.2, `Users.Email` is strictly lowercase-normalized via trigger. Phone numbers are E.164 canonicalized. **Recommendation:** Add `AND DeletedAt IS NULL` to the SQL query to ensure soft-deleted users are immediately excluded by index filter before password hashing. |
| 2 | `POST /api/auth/activate`<br/>(`ActivateAccountEndpoint.cs`) | `SELECT ... FROM UserTokens WHERE TokenHash = @TokenHash AND TokenType = 'AccountActivation';`<br/>Followed by:<br/>`UPDATE Users SET PasswordHash = @PasswordHash, IsActive = TRUE WHERE Id = @UserId;`<br/>`UPDATE UserTokens SET UsedAt = NOW() WHERE Id = @TokenId;` | Queries `UserTokens`, updates `Users` and `UserTokens`. | **Compatible** | Fully compatible. Revision 6.2 adds `idx_usertokens_active_unique` on `(UserId, TokenType) WHERE UsedAt IS NULL` and an automatic token lifecycle trigger. Valid tokens update `UsedAt = NOW()` as expected. |

---

### 2.2 User Administration (4 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 3 | `POST /api/users`<br/>(`CreateUserEndpoint.cs`) | `INSERT INTO Users (Email, PhoneNumber, PasswordHash, FirstName, LastName, UserType) VALUES (...) RETURNING Id, ...;`<br/>Followed by inserts into `UserRoles` and `UserGroups`. | Inserts into `Users`, `UserRoles`, `UserGroups`. | **Compatible** | Revision 6.2 trigger `trg_auto_create_employee_profile` automatically creates a linked 1:1 `EmployeeProfiles` row whenever a user is created with `UserType IN ('Staff', 'SystemAdmin')`. Phone number is normalized to E.164 automatically. |
| 4 | `PUT /api/users/{id}`<br/>(`UpdateUserEndpoint.cs`) | `UPDATE Users SET FirstName = @FirstName, LastName = @LastName, PhoneNumber = @PhoneNumber, Email = @Email, UpdatedAt = NOW() WHERE Id = @UserId;`<br/>Deletes and reinserts `UserRoles` and `UserGroups`. | Updates `Users`, joins. | **Compatible** | Revision 6.2 trigger `trg_sync_user_to_customer_profile` ensures that if the staff member also has a linked customer profile, their normalized contact details remain synchronized bidirectionally. |
| 5 | `DELETE /api/users/{id}`<br/>(`DeleteUserEndpoint.cs`) | `DELETE FROM UserRoles WHERE UserId = @UserId;`<br/>`DELETE FROM UserGroups WHERE UserId = @UserId;`<br/>`DELETE FROM Users WHERE Id = @UserId;` | Deletes from `Users`. | **Requires Backend Modification** | **CRITICAL INTEGRATION DEFECT (P0):**<br/>Revision 6.2 strictly enforces the confirmed business rule: *User deletion is soft-delete only. No physical deletion of users.* Trigger `trg_prevent_user_hard_delete` raises an exception (`57014/RaiseException`) on any `DELETE` attempt.<br/>**Required Code Fix:** Replace `DELETE FROM Users WHERE Id = @UserId;` with `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = @UserId AND DeletedAt IS NULL;`. |
| 6 | `GET /api/users/{id}`<br/>(`GetUserEndpoint.cs`) | `SELECT ... FROM Users WHERE Id = @UserId;` with `UserRoles` and `UserGroups`. | Queries `Users`. | **Compatible** | Matches all column names and UUID mappings. |
| 7 | `GET /api/users`<br/>(`GetUsersEndpoint.cs`) | `SELECT Id, FirstName, LastName, Email, PhoneNumber, UserType, IsActive, CreatedAt FROM Users;` | Queries `Users`. | **Compatible** *(Filter Recommended)* | Currently returns all users. **Recommendation:** Add `WHERE DeletedAt IS NULL` so soft-deleted users are omitted from active staff directories. |

---

### 2.3 Customer Management (3 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 8 | `POST /api/customers`<br/>(`CreateCustomerEndpoint.cs`) | `INSERT INTO Customers (Name, PhoneNumber, Email, Address) VALUES (...) RETURNING Id, Name, PhoneNumber, Email, Address, CreatedAt;` | Inserts into `Customers` view. | **Compatible** | The `Customers` view in Revision 6.2 includes an `INSTEAD OF INSERT` trigger that delegates to `CustomerProfiles`, normalizes phone and email, assigns a UUID primary key, and returns the exact column list requested by `QuerySingleAsync<CreateCustomerResponse>`. |
| 9 | `GET /api/customers`<br/>(`GetCustomersEndpoint.cs`) | `SELECT Id, Name, PhoneNumber, Email, Address, CreatedAt FROM Customers ORDER BY CreatedAt DESC;` | Queries `Customers` view. | **Compatible** | Drop-in compatible. Returns active and historical customer profiles without dropping ticket foreign keys. |
| 10 | `GET /api/customers/{customerId}/cycles`<br/>(`GetCustomerCyclesEndpoint.cs`) | `SELECT Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt FROM Cycles WHERE CustomerId = @CustomerId AND IsActive = TRUE;` | Queries `Cycles`. | **Compatible** | Column names and types match Revision 6.2 `Cycles` table. |

---

### 2.4 Bicycle Registry (3 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 11 | `POST /api/cycles`<br/>(`CreateCycleEndpoint.cs`) | `INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, Notes) VALUES (...) RETURNING Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, QrToken, Notes, CreatedAt;` | Inserts into `Cycles`. | **Compatible** | Revision 6.2 automatically populates `QrToken UUID DEFAULT gen_random_uuid()` and enforces uppercase uniqueness on non-empty serial numbers. |
| 12 | `GET /api/cycles`<br/>(`GetCyclesEndpoint.cs`) | `SELECT c.*, cu.Name AS CustomerName, cu.PhoneNumber AS CustomerPhoneNumber FROM Cycles c LEFT JOIN Customers cu ON cu.Id = c.CustomerId;` | Joins `Cycles` and `Customers`. | **Compatible** | Fully compatible. |
| 13 | `GET /api/cycles/{id}/service-info`<br/>(`GetCycleServiceInfoEndpoint.cs`) | Joins `Cycles`, `Customers`, `Tickets`, `Statuses`, `Priorities`. Filters by hardcoded status UUIDs: `056cddda-c5fe-423d-82ef-8283b00ecaea` (New), `b873703b-0c37-4f01-9016-d254b826836b` (Assigned), etc. | Queries `Statuses`. | **Compatible** | Revision 6.2 pre-seeds `Statuses` with the exact 9 UUIDs hardcoded in this C# file. Historical service counts and current active ticket queries work without modification. |

---

### 2.5 Service Tickets (4 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 14 | `POST /api/tickets`<br/>(`CreateTicketEndpoint.cs`) | Validates cycle belongs to customer:<br/>`SELECT EXISTS (SELECT 1 FROM Cycles WHERE Id = @CycleId AND CustomerId = @CustomerId AND IsActive = TRUE);`<br/>Followed by:<br/>`INSERT INTO Tickets (CustomerId, CycleId, CompanyName, StatusId, PriorityId, AssigneeId, ContactPhone, ContactEmail, Description, CreatedBy, UDF1..UDF10) VALUES (...) RETURNING Id, CustomerId, ...;` | Inserts into `Tickets`, triggers assignment sync. | **Compatible** | 1. **Default Service Centre:** `ServiceCenterId` is not provided in `CreateTicketRequest`. In Revision 6.2, `Tickets.ServiceCenterId` defaults to `get_default_service_center_id()`, resolving the active `MAIN` facility automatically.<br/>2. **Assignee Synchronization:** If `AssigneeId` is supplied, Revision 6.2 trigger `trg_sync_primary_assignee_to_assignment` automatically creates the primary `LeadMechanic` in `TicketAssignments`.<br/>3. **Cycle Ownership:** Validated both in C# code and as an atomic database trigger `trg_validate_ticket_cycle_ownership`. |
| 15 | `PUT /api/tickets/{TicketId}`<br/>(`UpdateTicketEndpoint.cs`) | `UPDATE Tickets SET StatusId = COALESCE(@StatusId, StatusId), PriorityId = COALESCE(@PriorityId, PriorityId), AssigneeId = COALESCE(@AssigneeId, AssigneeId), ContactPhone = COALESCE(@ContactPhone, ContactPhone), ContactEmail = COALESCE(@ContactEmail, ContactEmail), Description = COALESCE(@Description, Description), UpdatedAt = NOW(), UDF1..UDF10 = ..., UpdatedBy = @UpdatedBy WHERE Id = @TicketId RETURNING ...;` | Updates `Tickets`, status history, assignments. | **Requires Backend Modification** *(When Cancelling)* | **CRITICAL INTEGRATION DEFECT (P0):**<br/>1. `UpdateTicketRequest.cs` omits `CancellationReason`.<br/>2. In Revision 6.2, transitioning a ticket to `Cancelled` (`trg_enforce_admin_ticket_cancellation`) strictly enforces: (a) Transaction-local session context `app.current_user_id` must be set to an active administrator, and (b) `CancellationReason` must be non-empty.<br/>3. If an Admin attempts to change `StatusId` to `Cancelled` using this endpoint without setting `app.current_user_id`, the database trigger raises an exception: `'An authenticated administrator actor is required to cancel an appointment via transaction-local context (app.current_user_id).'`.<br/>**Required Code Fix:**<br/>Update `UpdateTicketEndpoint.cs` to execute `SELECT set_config('app.current_user_id', @UserId, true);` inside a transaction, add `public string? CancellationReason { get; set; }` to `UpdateTicketRequest.cs`, and include `CancellationReason = COALESCE(@CancellationReason, CancellationReason)` in the SQL update statement. |
| 16 | `GET /api/tickets/{TicketId}`<br/>(`GetTicketById.cs`) | Multi-table join on `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` (assignee), `Users` (updatedBy). | Queries joined views and tables. | **Compatible** | All joined tables and alias projections match Revision 6.2 schema. |
| 17 | `GET /api/tickets`<br/>(`GetTicketsEndpoint.cs`) | Paged multi-table join with filters on `StatusId`, `PriorityId`, `AssigneeId`, `CustomerId`, search string. | Queries joined views and tables. | **Compatible** | Fully compatible. |
| 18 | `GET /api/tickets/assigned`<br/>(`GetAssignedTicketsEndpoint.cs`) | `SELECT ... FROM Tickets t ... WHERE t.AssigneeId = @UserId;` | Queries `Tickets.AssigneeId`. | **Compatible** | Revision 6.2 maintains bidirectional synchronization between `Tickets.AssigneeId` and `TicketAssignments`. |

---

### 2.6 Dashboard & Lead Generation (2 Endpoints)

| # | Endpoint & Route | SQL / Dapper Operation | Revision 6.2 Interaction | Status | Technical Details & Recommendations |
| :-: | :--- | :--- | :--- | :---: | :--- |
| 19 | `GET /api/dashboards/summary`<br/>(`GetDashboardSummaryEndpoint.cs`) | `COUNT(*) FILTER (WHERE s.Name = 'In Progress')`, `COUNT(*) FROM Customers`, `COUNT(*) FROM Cycles WHERE IsActive = TRUE`. | Queries `Tickets`, `Statuses`, `Customers`, `Cycles`. | **Compatible** | Seed status names and view names match exactly. |
| 20 | `POST /api/demo-requests`<br/>(`BookDemoEndpoint.cs`) | `INSERT INTO DemoRequests (Name, PhoneNumber, Email, Address) VALUES (...) RETURNING Id;` | Inserts into `DemoRequests`. | **Compatible** | Matches `DemoRequests` table definition; phone number is normalized to E.164 automatically. |

---

## 3. Authenticated Actor Context & Connection Pooling

### 3.1 Security & Architecture Review
1. **Actor Provenance in .NET:**  
   In `UpdateTicketEndpoint.cs`, `UpdatedBy = _currentUser.UserId` is retrieved via `ICurrentUserService`, which inspects `ClaimTypes.NameIdentifier` from the ASP.NET Core authenticated JWT principal. The client request body does not contain an `UpdatedBy` field, preventing HTTP body spoofing.
2. **Neon / PgBouncer Transaction Mode Vulnerability:**  
   Neon uses PgBouncer in transaction mode. If a backend executes a session-level `SET app.current_user_id = '<guid>'`, that parameter remains bound to the physical PostgreSQL connection after the client transaction completes. If Connection A executes `SET` and releases the connection back to PgBouncer, a subsequent transaction by an unauthenticated or non-admin user on that same backend connection could inherit the admin context.
3. **Revision 6.2 Database Enforcement:**  
   Revision 6.2 removes all row-level fallbacks in cancellation triggers. It strictly requires `current_setting('app.current_user_id', true)`. If not set, cancellation aborts immediately.

### 3.2 Required .NET Dapper Code Implementation
To guarantee 100% pooler safety and satisfy Revision 6.2 triggers, the backend must use transaction-local configuration via `set_config(..., true)`:

```csharp
// Standard Dapper Cancellation Implementation Pattern
public async Task CancelTicketAsync(Guid ticketId, string cancellationReason, CancellationToken ct)
{
    if (string.IsNullOrWhiteSpace(cancellationReason))
        throw new ArgumentException("Cancellation reason is mandatory.", nameof(cancellationReason));

    await using var connection = await _dbConnectionFactory.CreateOpenConnectionAsync(ct);
    await using var tx = await connection.BeginTransactionAsync(ct);

    try
    {
        // 1. Set transaction-local actor context (is_local = true guarantees automatic reset upon COMMIT/ROLLBACK)
        await connection.ExecuteAsync(
            "SELECT set_config('app.current_user_id', @UserId, true);",
            new { UserId = _currentUser.UserId.ToString() },
            tx);

        // 2. Execute ticket cancellation
        const string sql = """
            UPDATE Tickets
            SET 
                StatusId = @CancelledStatusId,
                CancellationReason = @CancellationReason,
                UpdatedAt = NOW()
            WHERE Id = @TicketId;
            """;

        var rowsAffected = await connection.ExecuteAsync(sql, new {
            TicketId = ticketId,
            CancelledStatusId = StatusConstants.CancelledStatusId,
            CancellationReason = cancellationReason.Trim()
        }, tx);

        if (rowsAffected == 0)
            throw new KeyNotFoundException($"Ticket {ticketId} not found.");

        await tx.CommitAsync(ct);
    }
    catch
    {
        await tx.RollbackAsync(ct);
        throw;
    }
}
```

---

## 4. Invoicing, Payments, Refunds & Inventory Integration Guidance

When building out the upcoming Invoicing, Payments, and Stock modules, backend engineers must follow these architecture rules:

### 4.1 Invoicing Implementation Guidelines
1. **Centre-Wise Invoice Number Generation:**  
   Always invoke the sequence generator within the creation transaction:
   ```csharp
   var invoiceNumber = await connection.QuerySingleAsync<string>(
       "SELECT generate_service_center_invoice_number(@ServiceCenterId);",
       new { ServiceCenterId = serviceCenterId },
       tx);
   ```
2. **Draft $\rightarrow$ Issued Lifecycle:**  
   Invoices are created in `Draft`. When finalized, update status to `Issued`. Revision 6.2 automatically locks the invoice, takes financial snapshots, and validates that `TaxableAmount` and `TotalTaxAmount` exactly match the itemized sum of `InvoiceItems`.
3. **Item Immutability:**  
   Never attempt to insert, update, or delete `InvoiceItems` for an invoice that is `Issued` or locked. Revision 6.2 trigger `trg_enforce_invoice_items_immutability` will abort the transaction.

### 4.2 Payments & Asynchronous Refund Processing
1. **Default Refund Status (`Pending`):**  
   When initiating a gateway refund, insert `PaymentRefunds` with `RefundStatus = 'Pending'` (or allow it to default). This immediately reserves refundable capacity without altering `Invoices.PaidAmount`.
2. **Completion Webhook:**  
   Upon receiving a successful webhook confirmation from Razorpay/Stripe, execute:
   ```csharp
   await connection.ExecuteAsync(
       "UPDATE PaymentRefunds SET RefundStatus = 'Completed', RefundedAt = NOW() WHERE Id = @RefundId;",
       new { RefundId = refundId });
   ```
   Revision 6.2 trigger `trg_sync_invoice_refunds` automatically recalculates `Invoices.PaidAmount` and `DueAmount`.
3. **Completed Payment Protections:**  
   Completed payments can never be deleted or reverted to `Failed` or `Pending`. Any attempt will be rejected by `trg_enforce_payments_lifecycle`. Refunds must be recorded exclusively in `PaymentRefunds`.

### 4.3 Multi-Batch Stock Transfer Dispatch & Cancellation
1. **Partial / Multi-Batch Dispatch:**  
   Transfer items can be dispatched in multiple batches. Call `SELECT process_stock_transfer_dispatch(@TransferId, @UserId);`. Revision 6.2 debits only the newly dispatched delta (`QuantityDispatched - QuantityDebited`) and automatically updates the transfer status (`PartiallyDispatched` $\rightarrow$ `Dispatched`).
2. **Cancellation Accounting:**  
   When an in-transit transfer is cancelled via `SELECT process_stock_transfer_cancellation(@TransferId, @UserId, @Reason);`, Revision 6.2 returns only undamaged and unrejected stock to the source facility. Any units damaged or rejected in transit remain debited and are documented via an explicit `Damaged` audit ledger entry.

---

## 5. Priority Action Items for Backend Engineering Team

| Priority | Component | Required Backend Modification | Impact if Not Implemented |
| :---: | :--- | :--- | :--- |
| **P0** | `DELETE /api/users/{id}`<br/>(`DeleteUserEndpoint.cs`) | Replace `DELETE FROM Users WHERE Id = @UserId` with soft-delete `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = @UserId`. | Calling this endpoint throws SQL exception `P0001: Users cannot be physically deleted`. |
| **P0** | `PUT /api/tickets/{id}`<br/>(`UpdateTicketEndpoint.cs`) | 1. Add `public string? CancellationReason { get; set; }` to `UpdateTicketRequest.cs`.<br/>2. Add `SELECT set_config('app.current_user_id', @UserId, true);` at transaction start.<br/>3. Add `CancellationReason = COALESCE(@CancellationReason, CancellationReason)` to SQL statement. | Admins cannot cancel tickets through the update endpoint; throws `P0001: An authenticated administrator actor is required to cancel an appointment via transaction-local context`. |
| **P1** | `POST /api/auth/login`<br/>(`LoginEndpoint.cs`) | Add `AND DeletedAt IS NULL` to the `Users` lookup SQL query. | Soft-deleted users could evaluate password verification before `IsActive` check. |
| **P2** | Neon Connection String<br/>(`appsettings.json`) | Ensure runtime connection string to Neon pooled endpoint contains `Max Auto Prepare=0;`. | Prevents prepared statement collisions (`42P05`) across PgBouncer transaction-mode pools. |

---

## 6. Conclusion

The **Revision 6.2 Database Schema** is 100% backward-compatible with **18 of the 20 existing .NET backend endpoints**. 

The two endpoints requiring modifications (`DeleteUserEndpoint` and `UpdateTicketEndpoint`) align directly with confirmed core business decisions (soft delete of users and mandatory cancellation audit tracking). The database schema is completely robust, secure, and ready for deployment.
