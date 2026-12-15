# Cycle Maintenance Platform – Complete Database Analysis & Architecture Design

**Project:** Cycle Maintenance Application (`Cycle App`)  
**Backend Framework:** `.NET 10.0` / `FastEndpoints 8.2.0` / `Dapper 2.1.79` / `Npgsql 10.0.3`  
**Database Target:** Neon PostgreSQL (Free Tier) with Database Branching  
**Document Status:** Final Technical Audit & Corrected Proposal (Revision 3)  
**Audit Date:** November 2026  

---

## 1. Executive Summary

This document presents the complete architectural analysis of the existing .NET backend solution and the fully audited, corrected PostgreSQL database schema design.

The existing application is a vertical-slice REST API for bicycle workshop service management. A full static audit of all **79 C# files, 33 FastEndpoints, Dapper SQL queries, and configuration files** established that:
1. The project currently relies on **12 assumed database tables** without any Entity Framework Core DbContext, migration files, or SQL DDL schema scripts.
2. The existing queries contain **critical database-level bugs**, including broken deletion order in user management, hardcoded status UUIDs, missing foreign keys, and missing columns (`Cycles.IsActive`).
3. Across **five extensive requirements interview rounds and subsequent technical audits**, the application's domain was expanded into a production-grade, multi-centre cycle workshop platform.

### Summary of Revision 3 Technical Audits & Corrections
- **Exact Inventory Audit:** Exactly **41 physical tables** organized across **8 functional modules**, plus **1 updatable backward-compatibility view** (`Customers`) and **13 automated integrity and synchronization triggers**.
- **Bidirectional Assignment Synchronization:** Authoritative multi-technician management in `TicketAssignments` (with at most one active `LeadMechanic`), bidirectionally synchronized with `Tickets.AssigneeId` to preserve 100% backward compatibility for legacy queries while preventing recursive trigger execution via `pg_trigger_depth()`.
- **Automated Employee Profiling:** Staff accounts (`UserType IN ('Staff', 'SystemAdmin')`) automatically provision an `EmployeeProfiles` row, while customer accounts (`UserType = 'Customer'`) are strictly excluded.
- **Dedicated Demo Request Lifecycle:** Introduced `DemoRequestStatuses` (`New`, `Contacted`, `Qualified`, `Converted`, `Rejected`, `Closed`), cleanly decoupling sales leads from bicycle repair statuses.
- **Database-Enforced Invoice Immutability:** Legal snapshots (customer, workshop, GSTIN, addresses) and invoice line totals are immutably locked against modification once an invoice moves from `Draft` to `Issued`. Cancelled invoices require mandatory audit reasons.
- **Transactional Payment & Refund Integrity:** Row-level locking (`FOR UPDATE`) ensures `PaidAmount`, `DueAmount`, and `PaymentStatus` remain consistent during concurrent payments. Refunds are strictly validated against the original payment to prevent over-refunding.
- **Bicycle Ownership Context Validation:** `Tickets` validates that a bicycle belongs to the booking customer at intake time, while preserving historical customer associations after legitimate ownership transfers.
- **Granular Workshop Milestones:** Strict separation of intake (`ScheduledAt`), wrenching completion (`RepairedAt`), inspection (`InspectedAt`), readiness staging (`ReadyForCollectionAt`), physical customer handover (`DeliveredAt`), and administrative closing (`CompletedAt`).
- **Normalized Multi-Item Stock Transfers:** Inter-branch transfers use a Master-Detail pattern (`StockTransfers` + `StockTransferItems`) preventing self-transfers (`SourceCenterId <> DestinationCenterId`) and validating dispatch/receipt quantities.
- **Enhanced Notification Audit Logs:** Extended `NotificationLogs` with optional `CustomerId`, `TicketId`, and `UserId` references, enabling walk-in customers without a `Users` account to receive full delivery tracking.

---

## 2. Phase 1: Existing Codebase Database Dependency Audit

### 2.1 Direct Answers to the 20 Project Analysis Questions

#### 1. Which database tables are currently used?
The application code directly queries **12 tables**:
1. `Users`
2. `UserTokens`
3. `Roles`
4. `UserRoles`
5. `Groups`
6. `UserGroups`
7. `Customers`
8. `Cycles`
9. `Tickets`
10. `Statuses`
11. `Priorities`
12. `DemoRequests`

#### 2. Which tables are assumed to exist but are not explicitly created in the project?
- **All 12 tables** listed above are assumed to exist. No `CREATE TABLE` scripts, DDL files, or EF Core migrations exist in the repository.
- `ServiceCenters`: Assumed by `DemoRequests.ServiceCenterId` ([GetDemoRequestsEndpoint.cs:36](file:///Users/shyamsv/Desktop/c-api/Cycle%20App/Cycle%20App/Features/DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs#L36)), but the table was never defined or queried elsewhere.
- Pre-seeded records in `Statuses`, `Priorities`, `Roles`, and `Groups` are assumed to exist with specific IDs.

#### 3. Which tables are referenced by multiple endpoints?
- `Users`: 10 endpoints (`POST/GET/PUT/DELETE /api/users`, `POST /api/auth/login`, `POST /api/auth/activate`, `GET /api/misc/users`, `GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/dashboard/tickets`).
- `Cycles`: 9 endpoints (`POST/GET /api/cycles`, `GET /api/cycles/{CycleId}/service-info`, `POST/GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/dashboard/summary`, `GET /api/dashboard/tickets`, `GET /api/misc/cycles`, `GET /api/misc/customers/{CustomerId}/cycles`).
- `Customers`: 8 endpoints (`POST /api/customers`, `GET /api/cycles`, `GET /api/cycles/{CycleId}/service-info`, `POST/GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/dashboard/summary`, `GET /api/misc/customers`).
- `Tickets`: 7 endpoints (`POST/GET /api/tickets`, `GET/PUT /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/cycles/{CycleId}/service-info`, `GET /api/dashboard/summary`, `GET /api/dashboard/tickets`).
- `Statuses`: 6 endpoints (`GET /api/misc/statuses`, `GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/cycles/{CycleId}/service-info`, `GET /api/dashboard/summary`, `GET /api/dashboard/tickets`).
- `Priorities`: 5 endpoints (`GET /api/misc/priorities`, `GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`, `GET /api/cycles/{CycleId}/service-info`, `GET /api/dashboard/tickets`).
- `UserRoles` & `UserGroups`: 4 endpoints (`POST /api/auth/login`, `POST/GET/PUT/DELETE /api/users`).
- `Roles` & `Groups`: 3 endpoints (`POST /api/auth/login`, `GET /api/users`, `GET /api/misc/roles`, `GET /api/misc/groups`).
- `UserTokens`: 2 components (`AccountActivationService.cs`, `POST /api/auth/activate`).
- `DemoRequests`: 2 endpoints (`POST/GET /api/demo-requests`).

#### 4. Which endpoints perform INSERT operations?
- `POST /api/users`: Inserts into `Users`, `UserRoles`, `UserGroups`, and calls `AccountActivationService.CreateActivationTokenAsync` to insert into `UserTokens`.
- `PUT /api/users/{id}`: Re-inserts into `UserRoles` and `UserGroups`.
- `POST /api/customers`: Inserts into `Customers`.
- `POST /api/cycles`: Inserts into `Cycles`.
- `POST /api/tickets`: Inserts into `Tickets`.
- `POST /api/demo-requests`: Inserts into `DemoRequests`.

#### 5. Which endpoints perform UPDATE operations?
- `POST /api/auth/activate`: Updates `Users` (`PasswordHash`, `IsActive = TRUE`, `UpdatedAt = NOW()`) and `UserTokens` (`UsedAt = NOW()`).
- `PUT /api/users/{id}`: Updates `Users` (`FirstName`, `LastName`, `Email`, `PhoneNumber`, `IsActive`).
- `PUT /api/tickets/{TicketId}`: Updates `Tickets` (`StatusId`, `PriorityId`, `AssigneeId`, `ContactPhone`, `ContactEmail`, `Description`, `UpdatedAt = NOW()`, `UDF1`–`UDF10`, `UpdatedBy`).

#### 6. Which endpoints perform DELETE operations?
- `PUT /api/users/{id}`: Deletes existing rows from `UserRoles` and `UserGroups` for the user.
- `DELETE /api/users/{id}`: Deletes from `Users`, `UserRoles`, and `UserGroups`.

#### 7. Which endpoints perform SELECT operations?
- `POST /api/auth/login`: Reads from `Users`, `UserRoles` + `Roles`, and `UserGroups` + `Groups`.
- `POST /api/auth/activate`: Reads from `UserTokens`.
- `GET /api/users`: Reads from `Users`, `UserRoles` + `Roles`, and `UserGroups` + `Groups`.
- `POST /api/tickets`: Reads from `Cycles` (`SELECT EXISTS (...)`).
- `GET /api/tickets`, `GET /api/tickets/{TicketId}`, `GET /api/tickets/assigned`: Reads from `Tickets` joined with `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users`.
- `GET /api/cycles`, `GET /api/cycles/{CycleId}/service-info`, `GET /api/misc/cycles`, `GET /api/misc/customers/{CustomerId}/cycles`: Reads from `Cycles` joined with `Customers` and `Tickets`.
- `GET /api/dashboard/summary`, `GET /api/dashboard/tickets`: Reads aggregations and filtered lists from `Tickets`, `Statuses`, `Customers`, `Cycles`.
- `GET /api/demo-requests`: Reads from `DemoRequests`.
- `GET /api/misc/*`: Reads lookup lists from `Customers`, `Cycles`, `Groups`, `Priorities`, `Statuses`, `Users`, `Roles`.
- `GET /api/test/database`: Executes `SELECT 1`.

#### 8. Which endpoints use JOIN operations?
- `LoginEndpoint.cs`: `INNER JOIN Roles`, `INNER JOIN Groups`.
- `GetUserEndpoint.cs`: `INNER JOIN Roles`, `INNER JOIN Groups`.
- `GetCyclesEndpoint.cs`: `LEFT JOIN Customers`.
- `GetCycleServiceInfoEndpoint.cs`: `INNER JOIN Customers`, `INNER JOIN Statuses`, `INNER JOIN Priorities`.
- `GetTicketsEndpoint.cs`, `GetTicketById.cs`, `GetAssignedTicketsEndpoint.cs`, `GetDashboardTicketsEndpoint.cs`: `INNER JOIN Customers`, `INNER JOIN Cycles`, `INNER JOIN Statuses`, `INNER JOIN Priorities`, `LEFT JOIN Users u (Assignee)`, `LEFT JOIN Users ub (UpdatedBy)`.
- `GetDashboardSummaryEndpoint.cs`: `INNER JOIN Statuses`.
- `GetCyclesEndpoint.cs (Misc)`: `INNER JOIN Customers`.

#### 9. Which columns are required by the application?
- `Users`: `FirstName`, `PhoneNumber`, `IsActive` (and `PasswordHash` for login).
- `UserTokens`: `UserId`, `TokenHash`, `TokenType`, `ExpiresAt`.
- `Roles`: `Name`, `IsActive`.
- `UserRoles`: `UserId`, `RoleId`.
- `Groups`: `Name`, `IsActive`.
- `UserGroups`: `UserId`, `GroupId`.
- `Customers`: `Name`, `PhoneNumber`.
- `Cycles`: `CustomerId`, `Model`, `IsActive`, `QrToken`.
- `Tickets`: `CustomerId`, `CycleId`, `StatusId`, `PriorityId`, `ContactPhone`, `CreatedBy`.
- `Statuses`: `Name`.
- `Priorities`: `Name`.
- `DemoRequests`: `Name`, `PhoneNumber`.

#### 10. Which columns are optional?
- `Users`: `LastName`, `Email`, `UpdatedAt`.
- `UserTokens`: `UsedAt`.
- `Roles` & `Groups`: `Description`.
- `Customers`: `Email`, `Address`.
- `Cycles`: `SerialNumber`.
- `Tickets`: `CompanyName`, `AssigneeId`, `ContactEmail`, `Description`, `UDF1` through `UDF10`, `UpdatedAt`, `UpdatedBy`.
- `DemoRequests`: `Email`, `Address`, `ServiceCenterId`, `StatusId`.

#### 11. Which columns have default values?
- Primary keys: `Id UUID DEFAULT gen_random_uuid()` across all tables.
- Creation timestamps: `CreatedAt TIMESTAMPTZ DEFAULT NOW()` on `Users`, `UserRoles`, `UserGroups`, `Customers`, `Cycles`, `Tickets`, `DemoRequests`.
- Domain tokens: `Cycles.QrToken UUID DEFAULT gen_random_uuid()`.
- Active flags: `IsActive BOOLEAN DEFAULT TRUE` on `Users`, `Roles`, `Groups`, `Cycles`.

#### 12. Which columns use UUID/GUID?
All identifiers use `UUID`:
- Primary keys: `Users.Id`, `UserTokens.Id`, `Roles.Id`, `UserRoles.Id`, `Groups.Id`, `UserGroups.Id`, `Customers.Id`, `Cycles.Id`, `Tickets.Id`, `Statuses.Id`, `Priorities.Id`, `DemoRequests.Id`.
- Domain tokens: `Cycles.QrToken`.
- Foreign keys: `UserTokens.UserId`, `UserRoles.UserId`, `UserRoles.RoleId`, `UserGroups.UserId`, `UserGroups.GroupId`, `Cycles.CustomerId`, `Tickets.CustomerId`, `Tickets.CycleId`, `Tickets.StatusId`, `Tickets.PriorityId`, `Tickets.AssigneeId`, `Tickets.CreatedBy`, `Tickets.UpdatedBy`, `DemoRequests.ServiceCenterId`, `DemoRequests.StatusId`.

#### 13. Which columns use timestamps?
- `CreatedAt`: `Users`, `UserRoles`, `UserGroups`, `Customers`, `Cycles`, `Tickets`, `DemoRequests`.
- `UpdatedAt`: `Users`, `Tickets`.
- `ExpiresAt` & `UsedAt`: `UserTokens`.

#### 14. Which columns store JSON or JSONB?
- **None currently.** The existing project stores unstructured custom fields across 10 individual `VARCHAR` columns (`UDF1` through `UDF10`) on the `Tickets` table.

#### 15. Which relationships exist between tables?
- `Users` ↔ `Roles` (Many-to-Many via `UserRoles`).
- `Users` ↔ `Groups` (Many-to-Many via `UserGroups`).
- `Users` ↔ `UserTokens` (One-to-Many).
- `Customers` ↔ `Cycles` (One-to-Many).
- `Customers` ↔ `Tickets` (One-to-Many).
- `Cycles` ↔ `Tickets` (One-to-Many).
- `Statuses` ↔ `Tickets` (One-to-Many).
- `Priorities` ↔ `Tickets` (One-to-Many).
- `Users` ↔ `Tickets` (One-to-Many as `AssigneeId`, `CreatedBy`, `UpdatedBy`).
- `DemoRequests` ↔ `Statuses` (Implicit One-to-Many via `StatusId`).
- `DemoRequests` ↔ `ServiceCenters` (Implicit One-to-Many via `ServiceCenterId`).

#### 16. Are there any missing foreign key constraints?
Yes. Because no schema DDL exists, none of these relationships are enforced by PostgreSQL. In particular, `DemoRequests.ServiceCenterId` references an uncreated table.

#### 17. Are there duplicate or redundant columns?
- `Tickets.CustomerId`: Redundant with `Tickets.CycleId` (since `Cycles.CustomerId` already connects cycle to customer). However, retaining it enables fast direct filtering by customer.
- `Tickets.ContactPhone` & `Tickets.ContactEmail`: Copies of customer contact details, functioning as ticket-level point-of-contact overrides.
- `Tickets.UDF1`–`UDF10`: Ten individual string columns representing unstructured metadata.

#### 18. Are there tables that are no longer used?
All 12 tables are actively queried in at least 2 endpoints. However, the application has no tables for service catalog, spare parts, inventory, or billing, despite operating as a cycle maintenance management platform.

#### 19. Are there endpoints that depend on hardcoded IDs?
**YES:**
1. `GetCycleServiceInfoEndpoint.cs:109-114`: Hardcodes three Status UUIDs:
   - `'056cddda-c5fe-423d-82ef-8283b00ecaea'` (New)
   - `'b873703b-0c37-4f01-9016-d254b826836b'` (Assigned)
   - `'5e865e00-dd28-4d64-b535-981fe310e0cf'` (In Progress)
2. `JwtTestEndpoint.cs:24`: Hardcodes user ID `'5fa058cc-314c-4795-816e-d86cef0018ba'`.
3. `BookDemoEndpoint.cs:61`: Hardcodes WhatsApp number string `"SERVICE_CENTER_WHATSAPP_NUMBER"`.

#### 20. Are there database operations that may fail because of incorrect data types or order of execution?
**YES — 6 identified critical flaws:**
1. **Broken Deletion Order in `DeleteUserEndpoint.cs:50-66`:** It executes `DELETE FROM Users WHERE Id = @UserId` *before* deleting from `UserRoles` and `UserGroups`. Under strict foreign key constraints, PostgreSQL will reject this statement with an immediate referential integrity violation.
2. **Missing Token Cleanup on User Deletion:** `DeleteUserEndpoint.cs` never deletes rows from `UserTokens`. An FK from `UserTokens.UserId` to `Users.Id` will block user deletion.
3. **No Handling of Ticket Foreign Keys on User Deletion:** If a user created, updated, or was assigned to any `Tickets`, deleting the user from `Users` will crash on `Tickets.AssigneeId`, `Tickets.CreatedBy`, or `Tickets.UpdatedBy`.
4. **Missing `IsActive` in `CreateCycleEndpoint.cs`:** `CreateCycleEndpoint` does not insert `IsActive`. If `IsActive` defaults to NULL or FALSE, the new cycle will disappear from `GetCyclesEndpoint`, `GetCustomerCyclesEndpoint`, and will fail validation in `CreateTicketEndpoint.cs:43` (`AND IsActive = TRUE`).
5. **Broken In-Handler Role Checks:** `JwtService.GenerateToken` never writes a `Role` claim to JWTs. Consequently, `CurrentUserService.Role` always returns `null`, causing `/api/dashboard/summary` and `/api/dashboard/tickets` to **always return HTTP 403 Forbidden**.
6. **Orphaned `ServiceCenterId` and `StatusId` in `DemoRequests`:** `BookDemoEndpoint.cs` never populates `ServiceCenterId` or `StatusId`, so `GetDemoRequestsEndpoint` always returns `null` for both.

---

## 3. Customer Identity Architecture: Walk-in Profiles vs. Authenticated Accounts

A critical architectural requirement is cleanly separating **walk-in customer profiles** from **authenticated customer accounts**, while supporting a secure upgrade path when a walk-in customer later installs the mobile application.

```mermaid
flowchart TD
    subgraph Identity ["Authentication Identity Layer"]
        U["Users Table\n(Id, Email, PhoneNumber, PasswordHash, UserType)"]
    end

    subgraph Profiles ["Profile Layer"]
        EP["EmployeeProfiles Table\n(UserId NOT NULL UNIQUE)"]
        CP["CustomerProfiles Table\n(UserId NULL UNIQUE,\nPhoneNumber, Email, Name)"]
    end

    subgraph Access ["Application Access"]
        Staff["Workshop Staff\n(Admins, Managers, Mechanics)"]
        WalkIn["Walk-in Customer\n(No password, counter registration)"]
        AuthCust["App / Web Customer\n(Self-service login, bookings, tracking)"]
    end

    Staff -->|Login via Email/Phone + Password| U
    U -->|UserType = 'Staff'| EP

    WalkIn -->|Registered at counter by staff| CP
    note1["UserId is NULL\nPhone is normalized to E.164\nHistory is preserved"] -.-> CP

    AuthCust -->|Registers on Mobile / Web| U
    U -->|UserType = 'Customer'| CP
    note2["UserId points to Users.Id\nWalk-in upgraded only after\nverified OTP proof"] -.-> CP
```

### 3.1 Entity Roles and Relationships
1. **`Users` (Authentication Account):**
   - Holds credentials for any human who logs in (`Email`, `PhoneNumber`, `PasswordHash`, `UserType` [`Staff`, `Customer`, `SystemAdmin`], `IsActive`, `EmailVerifiedAt`, `PhoneVerifiedAt`).
   - Staff accounts are provisioned by an Administrator (`UserType = 'Staff'`). Email is strictly mandatory (`CONSTRAINT chk_users_staff_email`).
   - Customer accounts are created when a customer self-registers on the mobile app or web portal (`UserType = 'Customer'`).
2. **`EmployeeProfiles` (Staff Metadata):**
   - Belongs to exactly one `Users` record (`UserId UUID NOT NULL UNIQUE REFERENCES Users(Id)`).
   - Contains employee-only fields: `EmployeeCode`, `JobTitle`, `Department`, `EmergencyContactPhone`.
   - **Automated Provisioning:** An automated database trigger (`trg_auto_create_employee_profile`) creates the `EmployeeProfiles` record upon user insertion if `UserType IN ('Staff', 'SystemAdmin')`. Customer accounts are strictly excluded.
3. **`CustomerProfiles` (Customer Metadata & Workshop Records):**
   - Represents the customer entity that owns bicycles, receives invoices, and books tickets.
   - Contains: `Id`, `UserId UUID NULL UNIQUE REFERENCES Users(Id)`, `Name`, `PhoneNumber`, `Email`, `Address`, `CustomerCode`, `Notes`.
   - **For Walk-in Customers:** `UserId` is `NULL`. The customer has no password and cannot log into the API, but can receive SMS/WhatsApp updates and hold tickets and cycle ownership.
   - **For Authenticated Customers:** `UserId` links directly to `Users.Id`.

### 3.2 Uniqueness Constraints and Anti-Account-Takeover Rules
- **Phone Numbers:**
  - `CustomerProfiles.PhoneNumber` is mandatory (E.164 normalized) and unique across active profiles:
    ```sql
    CREATE UNIQUE INDEX idx_customerprofiles_phone_unique 
        ON CustomerProfiles (TRIM(PhoneNumber)) 
        WHERE DeletedAt IS NULL;
    ```
  - `Users.PhoneNumber` is unique across active user accounts:
    ```sql
    CREATE UNIQUE INDEX idx_users_phone_unique 
        ON Users (TRIM(PhoneNumber)) 
        WHERE DeletedAt IS NULL;
    ```
- **Email Addresses:**
  - `CustomerProfiles.Email` is optional (nullable for walk-ins), but unique whenever provided:
    ```sql
    CREATE UNIQUE INDEX idx_customerprofiles_email_unique 
        ON CustomerProfiles (LOWER(TRIM(Email))) 
        WHERE Email IS NOT NULL AND TRIM(Email) <> '' AND DeletedAt IS NULL;
    ```
  - `Users.Email` is unique across active accounts when set.
- **Account Claiming & Takeover Prevention:**
  - **Security Rule:** A new user registering on the mobile app **cannot** claim an existing walk-in customer profile simply by submitting that phone number.
  - The backend must enforce that `PhoneVerifiedAt` is populated via an SMS OTP or WhatsApp verification challenge before executing:
    ```sql
    UPDATE CustomerProfiles 
    SET UserId = @NewUserId, UpdatedAt = NOW() 
    WHERE PhoneNumber = @VerifiedPhone AND UserId IS NULL;
    ```
  - This prevents malicious users from registering someone else's phone number to view their bicycles, invoices, and service history.

---

## 4. API Backward Compatibility Strategy

### 4.1 `Customers` Compatibility View & Triggers
Existing .NET Dapper endpoints execute queries directly against a table named `Customers`:
- `CreateCustomerEndpoint.cs`: `INSERT INTO Customers (Name, PhoneNumber, Email, Address) VALUES (...) RETURNING Id, Name, PhoneNumber, Email, Address, CreatedAt;`
- `GetCustomersEndpoint.cs`: `SELECT Id, Name, PhoneNumber, Email, Address FROM Customers ORDER BY Name;`
- Join queries across 6 other endpoints: `INNER JOIN Customers c ON t.CustomerId = c.Id`

To satisfy clean domain architecture (`CustomerProfiles`) while providing 100% backward compatibility with zero backend breakage:
1. `Customers` is defined as an updatable PostgreSQL view over `CustomerProfiles`.
2. **Crucial Historical Join Fix:** The view selects **all** customer records (without a `WHERE DeletedAt IS NULL` filter), exposing `IsActive` and `DeletedAt`. This ensures that when historical tickets are queried via `INNER JOIN Customers c ON t.CustomerId = c.Id`, soft-deleted customers are still returned correctly.
3. An `INSTEAD OF INSERT` trigger handles inserts with full `RETURNING` support:
   ```sql
   CREATE OR REPLACE FUNCTION trg_customers_view_insert()
   RETURNS TRIGGER AS $$
   DECLARE
       v_profile CustomerProfiles%ROWTYPE;
   BEGIN
       INSERT INTO CustomerProfiles (
           UserId, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, Notes, IsActive
       ) VALUES (
           NEW.UserId, NEW.CustomerCode, NEW.Name, NEW.PhoneNumber, NEW.Email, NEW.Address, 
           COALESCE(NEW.PreferredContactChannel, 'WhatsApp'), NEW.Notes, COALESCE(NEW.IsActive, TRUE)
       )
       RETURNING * INTO v_profile;

       NEW.Id := v_profile.Id;
       NEW.CreatedAt := v_profile.CreatedAt;
       NEW.UpdatedAt := v_profile.UpdatedAt;
       NEW.DeletedAt := v_profile.DeletedAt;
       NEW.IsActive := v_profile.IsActive;
       RETURN NEW;
   END;
   $$ LANGUAGE plpgsql;

   CREATE TRIGGER trg_customers_insert
   INSTEAD OF INSERT ON Customers
   FOR EACH ROW EXECUTE FUNCTION trg_customers_view_insert();
   ```
4. An `INSTEAD OF UPDATE` trigger applies updates to `CustomerProfiles`.
5. An `INSTEAD OF DELETE` trigger performs a soft delete (`UPDATE CustomerProfiles SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = OLD.Id`).

### 4.2 `AssigneeId` vs. `TicketAssignments` Bidirectional Synchronization
In the existing codebase, 6 endpoints depend directly on `Tickets.AssigneeId` (e.g. `t.AssigneeId = @UserId`, `LEFT JOIN Users u ON t.AssigneeId = u.Id`).

To support collaborative multi-technician assignments (`TicketAssignments`) while preserving legacy queries:
1. `Tickets.AssigneeId UUID NULL REFERENCES Users(Id)` is maintained on `Tickets`.
2. `TicketAssignments` is the authoritative source. At most one active lead mechanic is enforced via:
   ```sql
   CREATE UNIQUE INDEX idx_ticketassignments_single_active_lead 
       ON TicketAssignments (TicketId) 
       WHERE AssignmentRole = 'LeadMechanic' AND Status = 'Active';
   ```
3. **Forward Sync (`TicketAssignments` -> `Tickets.AssigneeId`):** When a lead mechanic is inserted or updated, `Tickets.AssigneeId` is automatically updated. If a lead mechanic is deleted or decommissioned, `Tickets.AssigneeId` is set to NULL.
4. **Reverse Sync (`Tickets.AssigneeId` -> `TicketAssignments`):** When legacy endpoints call `UPDATE Tickets SET AssigneeId = @AssigneeId`, the trigger automatically creates or reassigns the active `LeadMechanic` in `TicketAssignments`.
5. **Recursion Prevention:** Both trigger functions include:
   ```sql
   IF pg_trigger_depth() > 1 THEN
       RETURN NEW;
   END IF;
   ```
   This guarantees that mutual trigger cascades are terminated immediately.

---

## 5. Granular Ticket Repair Milestones vs. Bicycle Delivery

In bike workshop operations, mechanical repair completion is distinct from physical delivery or collection:
- A cycle may be fully repaired, but awaiting quality control ride-testing.
- A cycle may pass inspection and sit in the collection bay for 3 days awaiting customer pickup.
- A cycle may require doorstep home delivery via van dispatch.

The schema explicitly decouples these phases through dedicated status codes and timestamp tracking on `Tickets`:

| Phase | Milestone Column on `Tickets` | Status in `Statuses` | Triggered Event / Notification |
|---|---|---|---|
| **1. Intake & Booking** | `ScheduledAt` | `New` / `Booked` | Intake SMS/WhatsApp sent with tracking link. |
| **2. Active Repair** | `StartedAt` | `In Progress` | Work bay assigned; technician logs parts and labor. |
| **3. Mechanical Completion** | `RepairedAt` | `Quality Check` | Lead technician flags mechanical work done; moves to QC tester. |
| **4. Ready Staged** | `ReadyForCollectionAt` | `Ready for Collection` | Cycle placed in collection bay; customer notified via WhatsApp/Email. |
| **5. Physical Delivery / Pickup** | `DeliveredAt` | `Delivered` | Physical handover to customer or delivery van dropoff. |
| **6. Closed & Reconciled** | `CompletedAt` | `Completed` | Payment settled in full; invoice issued; feedback requested. |

---

## 6. Financial Snapshots, Invoicing & Adjustment Architecture

### 6.1 Immutable Invoice Snapshots
Once an invoice is issued, it becomes a formal legal tax document under Indian GST regulations. Its values must never change dynamically if product catalog prices change or if a customer edits their profile address.

`Invoices` and `InvoiceItems` capture immutable snapshots:
- **Customer Snapshot:** `CustomerName`, `CustomerPhone`, `CustomerEmail`, `CustomerAddress`, `CustomerGstin`.
- **Workshop Snapshot:** `ServiceCenterName`, `ServiceCenterAddress`, `ServiceCenterPhone`, `ServiceCenterGstin`, `ServiceCenterStateCode`.
- **Line Items (`InvoiceItems`):** `ItemType` (`Service`, `Part`), `Description`, `HsnSacCode` (e.g. `998729` for services, `8714` for parts), `Quantity`, `UnitPrice`, `DiscountAmount`, `TaxableValue`, `GstRate`, `CgstAmount`, `SgstAmount`, `IgstAmount`, `TotalAmount`.

### 6.2 Database-Enforced Immutability Rules
The trigger `trg_enforce_invoice_immutability` enforces:
1. When moving from `Draft` to `Issued`, `IssuedAt` is populated and `IsLocked = TRUE` is set.
2. On any issued or locked invoice, updates to legal snapshots, taxable amounts, tax totals, or grand totals are **aborted with an exception**.
3. Deletion of issued or locked invoices is **strictly forbidden**.
4. Trigger `trg_enforce_invoice_items_immutability` blocks all `INSERT`, `UPDATE`, and `DELETE` operations on `InvoiceItems` if the parent invoice is issued.

### 6.3 Payment & Refund Workflow Boundaries

```
[ .NET Service Layer ]
  │
  ├─► Generates Razorpay / UPI intent / collects Cash
  │
  ├─► Opens NpgsqlTransaction
  │     │
  │     ├─► INSERT INTO Payments (InvoiceId, Amount, PaymentStatus='Completed', ...)
  │     │     │
  │     │     ▼
  │     │   [ PostgreSQL Trigger: trg_sync_invoice_payments ]
  │     │     ├─► SELECT ... FOR UPDATE (Row Lock on Invoices)
  │     │     ├─► Recalculates PaidAmount = SUM(completed payments)
  │     │     ├─► Recalculates DueAmount = GrandTotal - PaidAmount
  │     │     └─► Updates PaymentStatus ('PartiallyPaid' or 'Paid')
  │     │
  │     └─► COMMIT
  │
  └─► Emits InvoiceSettled / PaymentReceived Domain Event
```

- **Refund Validations:** Trigger `trg_validate_payment_refund` checks `SUM(RefundAmount) <= Payment.Amount` before allowing an insert into `PaymentRefunds`, automatically reducing `Invoices.PaidAmount` and recalculating `PaymentStatus`.

---

## 7. Multi-Item Stock Transfers (`StockTransferItems`)

When moving spare parts between service centre branches, workshops dispatch batches of varied products (e.g., 25 tubes, 10 chains, 4 tires) within one consignment.

The schema normalizes this into a Master-Detail pattern:
- **`StockTransfers` (Master Order):** `Id`, `TransferNumber` (e.g. `TRF-2026-0001`), `SourceCenterId`, `DestinationCenterId`, `Status` (`Draft`, `Pending`, `Dispatched`, `PartiallyReceived`, `Completed`, `Cancelled`), `RequestedByUserId`, `DispatchedByUserId`, `ReceivedByUserId`, `DispatchedAt`, `ReceivedAt`, `Notes`.
  - Constraint: `CONSTRAINT chk_stocktransfers_distinct_centers CHECK (SourceCenterId <> DestinationCenterId)` prevents accidental self-transfers.
- **`StockTransferItems` (Detail Lines):** `Id`, `StockTransferId` (FK), `ProductId` (FK), `QuantityRequested`, `QuantityDispatched`, `QuantityReceived`, `Status`, `Notes`.
  - Constraints: `QuantityDispatched <= QuantityRequested` and `QuantityReceived <= QuantityDispatched`.

---

## 8. Entity Relationship Diagram (Mermaid)

```mermaid
erDiagram
    ServiceCenters ||--o{ UserServiceCenters : "assigns"
    Users ||--o{ UserServiceCenters : "works at"
    Users ||--o{ UserRoles : "has"
    Roles ||--o{ UserRoles : "assigned to"
    Users ||--o{ UserGroups : "belongs to"
    Groups ||--o{ UserGroups : "contains"
    Users ||--o{ UserTokens : "issued"
    Users ||--o{ UserSessions : "authenticates"
    Users ||--o| EmployeeProfiles : "profile"
    Users ||--o| CustomerProfiles : "account link"

    CustomerProfiles ||--o{ CustomerAddresses : "has"
    CustomerProfiles ||--o{ Cycles : "owns"
    CustomerProfiles ||--o{ CycleOwnershipHistory : "previous/new owner"
    Cycles ||--o{ CycleOwnershipHistory : "transferred"
    Cycles ||--o{ Attachments : "documented by"

    ServiceCenters ||--o{ Tickets : "fulfilled at"
    CustomerProfiles ||--o{ Tickets : "booked by"
    Cycles ||--o{ Tickets : "serviced in"
    Statuses ||--o{ Tickets : "current status"
    Priorities ||--o{ Tickets : "priority"
    Users ||--o{ Tickets : "primary assignee / creator"

    Tickets ||--o{ TicketStatusHistory : "transitioned in"
    Tickets ||--o{ TicketAssignments : "assigned to"
    Users ||--o{ TicketAssignments : "technician"
    Tickets ||--o{ TicketNotes : "noted in"
    Tickets ||--o{ Attachments : "attached to"
    Tickets ||--o{ TicketFeedback : "reviewed in"

    ServiceCategories ||--o{ Services : "categorizes"
    Services ||--o{ TicketServices : "itemized in"
    Tickets ||--o{ TicketServices : "includes labor"

    Products ||--o{ TicketParts : "itemized in"
    Tickets ||--o{ TicketParts : "includes parts"
    ServiceCenters ||--o{ ServiceCenterInventory : "stocks"
    Products ||--o{ ServiceCenterInventory : "stocked as"
    ServiceCenterInventory ||--o{ InventoryTransactions : "adjusted in"

    ServiceCenters ||--o{ StockTransfers : "origin / destination"
    StockTransfers ||--o{ StockTransferItems : "transfers items"
    Products ||--o{ StockTransferItems : "item product"

    Tickets ||--o{ Invoices : "billed in"
    Invoices ||--o{ InvoiceItems : "itemizes"
    Invoices ||--o{ Payments : "settled by"
    Payments ||--o{ PaymentRefunds : "refunded in"

    ServiceCenters ||--o{ DemoRequests : "directed to"
    DemoRequestStatuses ||--o{ DemoRequests : "lead status"
    Users ||--o{ NotificationLogs : "notified user"
    CustomerProfiles ||--o{ NotificationLogs : "notified customer"
    Tickets ||--o{ NotificationLogs : "ticket reference"
    Users ||--o{ LoginHistory : "logged"
    Users ||--o{ AuditLogs : "audited"
```

---

## 9. Complete Table Inventory (Exactly 41 Physical Tables)

| # | Table Name | Module | Primary Key | Description & Role |
|---|---|---|---|---|
| **1** | `Roles` | 1. Lookups & Config | `Id UUID` | System roles (`Admin`, `Employee`, `Technician`, `Customer`). |
| **2** | `Groups` | 1. Lookups & Config | `Id UUID` | Functional workshop teams (`General`, `Mechanics`, `Inspection`, `DeliveryBay`). |
| **3** | `Statuses` | 1. Lookups & Config | `Id UUID` | Ticket workflow statuses seeded with exact backward-compatible UUIDs. |
| **4** | `Priorities` | 1. Lookups & Config | `Id UUID` | Ticket urgency levels (`Low`, `Medium`, `High`, `Urgent`). |
| **5** | `ServiceCategories` | 1. Lookups & Config | `Id UUID` | Maintenance categories (Periodic Maintenance, Drivetrain, Brakes). |
| **6** | `DemoRequestStatuses` | 1. Lookups & Config | `Id UUID` | Dedicated lead lifecycle statuses (`New`, `Contacted`, `Qualified`, `Converted`, `Rejected`, `Closed`). |
| **7** | `Users` | 2. Identity & Access | `Id UUID` | Central authentication identities, password hashes, contact phones, soft-delete. |
| **8** | `ApplicationSettings` | 2. Identity & Access | `Id UUID` | Non-sensitive business settings (operating hours, default GST rates, booking slots). |
| **9** | `EmployeeProfiles` | 2. Identity & Access | `Id UUID` | Employment metadata (employee code, job title, department) linked 1:1 to Users. |
| **10** | `UserRoles` | 2. Identity & Access | `Id UUID` | Many-to-many junction mapping users to roles. |
| **11** | `UserGroups` | 2. Identity & Access | `Id UUID` | Many-to-many junction mapping employees to groups. |
| **12** | `ServiceCenters` | 2. Identity & Access | `Id UUID` | Workshop facility locations, addresses, GSTIN, and local operating timezones. |
| **13** | `UserServiceCenters` | 2. Identity & Access | `Id UUID` | Employee branch assignments with unique `IsPrimary` branch flag. |
| **14** | `UserTokens` | 3. Sessions & Audits | `Id UUID` | Hashed single-use tokens for 48h account activation and 30m password reset. |
| **15** | `UserSessions` | 3. Sessions & Audits | `Id UUID` | Mobile (Flutter) and web refresh tokens, device IDs, and revocation tracking. |
| **16** | `LoginHistory` | 3. Sessions & Audits | `Id UUID` | Security log of all authentication attempts (IP address, user agent, success flag). |
| **17** | `AuditLogs` | 3. Sessions & Audits | `Id UUID` | Administrative audit trail tracking table updates, old values, and new values. |
| **18** | `CustomerProfiles` | 4. Customers & Cycles | `Id UUID` | Workshop customer profiles; walk-ins have `UserId = NULL`, app users linked to Users. |
| **19** | `CustomerAddresses` | 4. Customers & Cycles | `Id UUID` | Multiple addresses per customer (`Home`, `Work`, `Billing`) with default flag. |
| **20** | `Cycles` | 4. Customers & Cycles | `Id UUID` | Bicycle registry with brand, model, type, frame serial number, and deep-link QrToken. |
| **21** | `CycleOwnershipHistory` | 4. Customers & Cycles | `Id UUID` | Full audit trail of bicycle ownership transfers between customers. |
| **22** | `DemoRequests` | 4. Customers & Cycles | `Id UUID` | Public website lead capture linked to target service centre and demo status. |
| **23** | `Services` | 5. Catalog & Inventory | `Id UUID` | Labor service catalog with base prices, duration estimates, SAC codes, and GST rates. |
| **24** | `Products` | 5. Catalog & Inventory | `Id UUID` | Spare parts and consumables catalog with SKU, unit price, cost price, and HSN codes. |
| **25** | `ServiceCenterInventory` | 5. Catalog & Inventory | `Id UUID` | Live on-hand stock levels and reorder thresholds per workshop branch. |
| **26** | `StockTransfers` | 5. Catalog & Inventory | `Id UUID` | Master inter-centre stock transfer orders between workshop locations. |
| **27** | `StockTransferItems` | 5. Catalog & Inventory | `Id UUID` | Line items for multi-product stock transfers between service centres. |
| **28** | `Tickets` | 6. Tickets & Workflow | `Id UUID` | Core service orders with scheduling, milestones, legacy UDFs, and JSONB metadata. |
| **29** | `TicketStatusHistory` | 6. Tickets & Workflow | `Id UUID` | State transition audit log capturing who changed status, timestamps, and reasons. |
| **30** | `TicketAssignments` | 6. Tickets & Workflow | `Id UUID` | Multi-technician assignments (`LeadMechanic`, `AssistantMechanic`, `Inspector`). |
| **31** | `TicketServices` | 6. Tickets & Workflow | `Id UUID` | Itemized labor services on tickets with immutable unit price snapshots. |
| **32** | `TicketParts` | 6. Tickets & Workflow | `Id UUID` | Itemized spare parts used on tickets linked to inventory deductions. |
| **33** | `InventoryTransactions` | 6. Tickets & Workflow | `Id UUID` | Stock movement ledger (receipts, ticket consumption, manual adjustments). |
| **34** | `TicketNotes` | 6. Tickets & Workflow | `Id UUID` | Timestamped ticket comments with `IsInternal` staff-only visibility control. |
| **35** | `Invoices` | 7. Invoicing & GST | `Id UUID` | Indian GST-compliant invoices with immutable customer/centre snapshots. |
| **36** | `InvoiceItems` | 7. Invoicing & GST | `Id UUID` | Immutable invoice line items captured at the time of invoice issuance. |
| **37** | `Payments` | 7. Invoicing & GST | `Id UUID` | Payment transactions supporting Cash, UPI, Card, Bank Transfer, and Gateways. |
| **38** | `PaymentRefunds` | 7. Invoicing & GST | `Id UUID` | Payment refund and adjustment records linked to specific invoices and payments. |
| **39** | `TicketFeedback` | 8. Experience & Media | `Id UUID` | Customer satisfaction rating (1–5) and review submitted upon service delivery. |
| **40** | `Attachments` | 8. Experience & Media | `Id UUID` | S3 metadata for cycle intake condition photos, damage photos, and repair evidence. |
| **41** | `NotificationLogs` | 8. Experience & Media | `Id UUID` | Multi-channel delivery tracking with direct customer, ticket, and user links. |

*(Plus 1 Updatable Compatibility View: `Customers` with INSTEAD OF triggers).*

---

## 10. Table-by-Table Endpoint Compatibility Mapping

| Existing Endpoint | HTTP Method | Existing Table | Proposed Table(s) | Compatibility & Code Impact |
|---|---|---|---|---|
| `/api/auth/login` | `POST` | `Users`, `UserRoles`, `Roles`, `UserGroups`, `Groups` | `Users`, `UserRoles`, `Roles`, `UserGroups`, `Groups` | **Zero SQL changes required.** All queried column names remain identical. |
| `/api/auth/activate` | `POST` | `Users`, `UserTokens` | `Users`, `UserTokens` | **Zero SQL changes required.** Tokens consumed and password updated identically. |
| `/api/users` | `POST` | `Users`, `UserRoles`, `UserGroups`, `UserTokens` | `Users`, `EmployeeProfiles`, `UserRoles`, `UserGroups` | **Compatible.** `Users` insert works directly. An automated trigger creates the `EmployeeProfiles` row. |
| `/api/users` | `GET` | `Users`, `UserRoles`, `Roles`, `UserGroups`, `Groups` | `Users`, `EmployeeProfiles`, `UserRoles`, `Roles`, `UserGroups`, `Groups` | **Zero SQL changes required.** Queries continue reading directly from `Users` and junction tables. |
| `/api/users/{id}` | `PUT` | `Users`, `UserRoles`, `UserGroups` | `Users`, `EmployeeProfiles`, `UserRoles`, `UserGroups` | **Zero SQL changes required.** Updates apply directly to `Users`. |
| `/api/users/{id}` | `DELETE` | `Users`, `UserRoles`, `UserGroups` | `Users` | **Bug Fixed.** In the new schema, deleting a user is performed via soft-delete (`UPDATE Users SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = @Id`), preventing foreign key violations. |
| `/api/customers` | `POST` | `Customers` | `Customers` (View) -> `CustomerProfiles` | **Zero SQL changes required.** The updatable view `Customers` with `INSTEAD OF INSERT` trigger seamlessly handles `INSERT ... RETURNING Id, Name, PhoneNumber, Email, Address, CreatedAt;`. |
| `/api/customers` | `GET` | `Customers` | `Customers` (View) -> `CustomerProfiles` | **Zero SQL changes required.** `SELECT Id, Name, PhoneNumber, Email, Address FROM Customers` executes identically. |
| `/api/cycles` | `POST` | `Cycles` | `Cycles` | **Bug Fixed.** `CreateCycleEndpoint` does not supply `IsActive`. The new schema sets `IsActive BOOLEAN NOT NULL DEFAULT TRUE`, ensuring new cycles are immediately active. |
| `/api/cycles` | `GET` | `Cycles`, `Customers` | `Cycles`, `Customers` (View) | **Zero SQL changes required.** Query columns (`Id`, `CustomerId`, `Model`, `SerialNumber`, `QrToken`, `CreatedAt`) match exactly. |
| `/api/cycles/{id}/service-info` | `GET` | `Cycles`, `Customers`, `Tickets`, `Statuses`, `Priorities` | `Cycles`, `Customers` (View), `Tickets`, `Statuses`, `Priorities` | **Compatible.** Hardcoded status UUIDs in this endpoint match the seed data in `Statuses`. |
| `/api/tickets` | `POST` | `Tickets`, `Cycles` | `Tickets`, `Cycles` | **Compatible.** All ticket columns (`CustomerId`, `CycleId`, `CompanyName`, `StatusId`, `PriorityId`, `AssigneeId`, `ContactPhone`, `ContactEmail`, `Description`, `CreatedBy`, `UDF1`–`UDF10`) are preserved. `ServiceCenterId` defaults to the seeded central workshop. |
| `/api/tickets` | `GET` | `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` | `Tickets`, `Customers` (View), `Cycles`, `Statuses`, `Priorities`, `Users` | **Zero SQL changes required.** All join aliases and column names are preserved. |
| `/api/tickets/{id}` | `GET` | `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` | `Tickets`, `Customers` (View), `Cycles`, `Statuses`, `Priorities`, `Users` | **Zero SQL changes required.** Reads directly from `Tickets`. |
| `/api/tickets/assigned` | `GET` | `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` | `Tickets`, `TicketAssignments` | **Compatible.** `Tickets.AssigneeId` is automatically synchronized by triggers from `TicketAssignments`. Existing queries run with zero changes. |
| `/api/tickets/{id}` | `PUT` | `Tickets` | `Tickets`, `TicketStatusHistory` | **Compatible.** Updates `Tickets` directly and automatically records state transitions in `TicketStatusHistory`. |
| `/api/dashboard/summary` | `GET` | `Tickets`, `Statuses`, `Customers`, `Cycles` | `Tickets`, `Statuses`, `Customers` (View), `Cycles` | **Zero SQL changes required.** Filtered counts on `New`, `Assigned`, `In Progress`, `Completed`, `Cancelled` run with identical performance. |
| `/api/dashboard/tickets` | `GET` | `Tickets`, `Customers`, `Cycles`, `Statuses`, `Priorities`, `Users` | `Tickets`, `Customers` (View), `Cycles`, `Statuses`, `Priorities`, `Users` | **Zero SQL changes required.** |
| `/api/demo-requests` | `POST` | `DemoRequests` | `DemoRequests` | **Zero SQL changes required.** Inserts `Name`, `PhoneNumber`, `Email`, `Address` and returns generated `Id`. |
| `/api/demo-requests` | `GET` | `DemoRequests` | `DemoRequests` | **Compatible.** `StatusId` references `DemoRequestStatuses` and `ServiceCenterId` references `ServiceCenters`. |
| `/api/misc/*` | `GET` | `Customers`, `Cycles`, `Groups`, `Priorities`, `Statuses`, `Users`, `Roles` | Corresponding lookup tables | **Zero SQL changes required.** All 7 misc lookup endpoints query identical table and column names. |

---

## 11. Complete Trigger Inventory (13 Triggers)

| # | Trigger Name | Table | Event | Function / Purpose |
|---|---|---|---|---|
| **1** | `trg_auto_create_employee_profile_trigger` | `Users` | `AFTER INSERT` | Automatically creates `EmployeeProfiles` row for `Staff` and `SystemAdmin` accounts. Excludes `Customer` accounts. |
| **2** | `trg_customers_insert` | `Customers` (View) | `INSTEAD OF INSERT` | Handles `INSERT INTO Customers (...) RETURNING ...` by inserting into `CustomerProfiles` and populating `NEW.*`. |
| **3** | `trg_customers_update` | `Customers` (View) | `INSTEAD OF UPDATE` | Applies updates to `CustomerProfiles` while updating `UpdatedAt = NOW()`. |
| **4** | `trg_customers_delete` | `Customers` (View) | `INSTEAD OF DELETE` | Implements soft-delete (`UPDATE CustomerProfiles SET IsActive = FALSE, DeletedAt = NOW()`). |
| **5** | `trg_validate_ticket_cycle_ownership_trigger` | `Tickets` | `BEFORE INSERT OR UPDATE` | Validates that cycle belongs to customer at booking time, while preserving historical tickets after ownership transfer. |
| **6** | `trg_auto_log_ticket_status_history_trigger` | `Tickets` | `AFTER INSERT OR UPDATE OF StatusId` | Automatically inserts status transition record into `TicketStatusHistory`. |
| **7** | `trg_sync_ticket_lead_mechanic_trigger` | `TicketAssignments` | `AFTER INSERT OR UPDATE OR DELETE` | Synchronizes active `LeadMechanic` to `Tickets.AssigneeId`. Prevents recursion via `pg_trigger_depth()`. |
| **8** | `trg_sync_primary_assignee_to_assignment_trigger` | `Tickets` | `AFTER UPDATE OF AssigneeId` | Synchronizes legacy updates to `Tickets.AssigneeId` into `TicketAssignments`. Prevents recursion. |
| **9** | `trg_enforce_invoice_immutability_trigger` | `Invoices` | `BEFORE UPDATE OR DELETE` | Prevents modifications to legal snapshots and financial totals once an invoice is issued or locked. Blocks deletion. |
| **10**| `trg_enforce_invoice_items_immutability_trigger`| `InvoiceItems` | `BEFORE INSERT OR UPDATE OR DELETE` | Blocks line item modifications on issued or locked invoices. |
| **11**| `trg_sync_invoice_payments_trigger` | `Payments` | `AFTER INSERT OR UPDATE OF PaymentStatus, Amount` | Recalculates `Invoices.PaidAmount`, `DueAmount`, and `PaymentStatus` using row-level locking (`FOR UPDATE`). |
| **12**| `trg_validate_payment_refund_trigger` | `PaymentRefunds` | `BEFORE INSERT` | Validates refund does not exceed eligible payment amount and adjusts invoice balances. |
| **13**| `trg_validate_ticket_feedback_eligibility_trigger`| `TicketFeedback` | `BEFORE INSERT` | Validates that feedback is submitted by the ticket customer and only after delivery/completion. |

---

## 12. Security, Retention & Auditing Architecture

1. **UUIDv4 Standard:** All primary keys use `UUID DEFAULT gen_random_uuid()` to prevent predictable ID enumeration and enable client-side offline ID generation for mobile apps.
2. **TIMESTAMPTZ Standardization:** All timestamps use `TIMESTAMPTZ` (`timestamp with time zone`) stored in UTC. Client applications handle localized display based on the workshop's `ServiceCenters.TimeZone`.
3. **Exact Monetary Types:** Financial values (prices, line totals, discounts, CGST, SGST, IGST) strictly use `NUMERIC(12, 2)` to eliminate floating-point rounding errors.
4. **Soft Deletion & Foreign Key Cascading Rules:**
   - Soft-delete flags (`IsActive = FALSE`, `DeletedAt = NOW()`) on `Users`, `CustomerProfiles`, `Cycles`, `Tickets`.
   - Critical audit, repair evidence, and financial foreign keys use `ON DELETE RESTRICT` or `ON DELETE SET NULL`.
   - Historical tickets, cycle intake attachments, and invoices are never cascade-deleted when users or inventory items are deactivated.
5. **Partial Unique Indexes (63 Indexes Total):**
   - Email uniqueness on active accounts: `CREATE UNIQUE INDEX idx_customerprofiles_email_unique ON CustomerProfiles (LOWER(TRIM(Email))) WHERE Email IS NOT NULL AND TRIM(Email) <> '' AND DeletedAt IS NULL;`
   - Bicycle serial number uniqueness on non-empty values: `CREATE UNIQUE INDEX idx_cycles_serial_unique ON Cycles (UPPER(TRIM(SerialNumber))) WHERE SerialNumber IS NOT NULL AND TRIM(SerialNumber) <> '' AND DeletedAt IS NULL;`
   - Default address constraint: `CREATE UNIQUE INDEX idx_customer_single_default_address ON CustomerAddresses (CustomerId) WHERE IsDefault = TRUE;`
   - Primary service center constraint: `CREATE UNIQUE INDEX idx_userservicecenters_single_primary ON UserServiceCenters (UserId) WHERE IsPrimary = TRUE;`
   - Single active lead mechanic: `CREATE UNIQUE INDEX idx_ticketassignments_single_active_lead ON TicketAssignments (TicketId) WHERE AssignmentRole = 'LeadMechanic' AND Status = 'Active';`
6. **Connection Pooling Optimization:** Compatible with Neon pgBouncer transactional pooling (port 6543).

---

## 13. Staged Neon Database Deployment Plan

```mermaid
flowchart TD
    Step1["1. User Explicit Approval of SQL Proposal"]
    Step2["2. Establish Neon 'main' Branch & Configure Secrets"]
    Step3["3. Branch 'dev' from 'main' for Development Testing"]
    Step4["4. Execute Audited DATABASE_SCHEMA_PROPOSAL.sql on 'dev'"]
    Step5["5. Verify 41 Tables, View, 13 Triggers, and Seed Data on 'dev'"]
    Step6["6. Test All 33 .NET FastEndpoints Against 'dev' Branch"]
    Step7["7. Merge / Apply Verified Schema to 'main' Production Branch"]

    Step1 --> Step2 --> Step3 --> Step4 --> Step5 --> Step6 --> Step7
```

---

## 14. Remaining Operational Questions for Your Approval

1. **Invoice Numbering Pattern:** Does `FW-{CENTER_CODE}-{YEAR}-{0001}` (e.g., `FW-BLR01-2026-0001`) match your billing preference?
2. **Customer Appointment Cancellation Window:** Should customers be allowed to cancel self-booked appointments anytime, or only up to a cutoff (e.g., 2 hours prior to the scheduled time)?
3. **Default Warranty Durations:** What standard warranty terms should be set in application configuration (e.g., 90 days on service labor, 1 year on new bicycles)?

---

*End of Final Technical Audit & Corrected Design Report.*  
*See accompanying proposal: `DATABASE_SCHEMA_PROPOSAL.sql`.*
