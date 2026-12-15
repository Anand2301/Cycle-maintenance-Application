# Fresh PostgreSQL Database Setup and Backend Implementation Plan

**Target Solution:** Cycle Maintenance Platform (`Cycle App`)  
**Backend Architecture:** .NET 10.0, FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3  
**Database Architecture:** Neon Serverless PostgreSQL (Compatible with PostgreSQL 15 & 16)  
**Cloud Hosting:** AWS (ECS / EC2 / Secrets Manager / S3)  
**Clients:** Existing Angular Web Dashboard, Future Flutter Mobile Application  
**Schema Proposal Reference:** `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql`  
**Document Status:** Final Technical Blueprint & Implementation Plan  
**Execution Mode:** Documentation Only (Zero SQL executed, zero databases altered, zero application code modified)  

---

> [!IMPORTANT]
> **Strict Operational Boundary:**  
> This task is exclusively a planning, architecture audit, and documentation update. No SQL scripts have been executed, no database branches have been provisioned or altered on Neon or AWS, no backend C# code has been altered, and no Angular frontend files have been modified. All findings, schema counts, and code adjustments outlined herein represent the authoritative implementation roadmap awaiting user sign-off.

> [!WARNING]
> **Security Notice – Credential Rotation Required:**  
> Any database passwords, connection strings, or JWT secret keys previously present in repository configuration files (such as `appsettings.json`) or earlier draft documents must be treated as compromised. They must be immediately rotated in the Neon management console and AWS IAM before creating staging or production environments. Real credentials must never be committed to source control or reproduced in documentation.

---

## 1. Executive Summary & Core Architectural Decisions

This document details the complete technical implementation plan for establishing a **fresh PostgreSQL database from scratch** on Neon and adapting the existing .NET 10 FastEndpoints backend to operate with zero legacy dependencies.

### 1.1 Confirmed Architectural Principles
1. **Fresh Database from Scratch (Zero Data Migration):**  
   The platform will start with an empty, newly provisioned PostgreSQL database on Neon. No tables, sequences, views, or records from the legacy database will be imported or migrated.
2. **Neon Serverless Branching Strategy:**  
   Neon database branching will maintain complete isolation between environments:
   - `main` branch: Authoritative, restricted production database.
   - `dev` branch: Isolated development and staging environment branched from `main`.
3. **Backend-Mediated Access (API Gateway Pattern):**  
   External clients (Angular web application, future Flutter mobile application, third-party webhooks) will communicate exclusively via HTTPS through the FastEndpoints backend API. No client will ever connect directly to PostgreSQL.
4. **Multi-Service-Centre Architecture:**  
   The database schema natively supports multi-centre operations (`ServiceCenters`, `UserServiceCenters`, `ServiceCenterInventory`, `StockTransfers`). All transactional records, invoices, stock, and ticket workflows are centre-scoped.
5. **Separation of Authentication Identity vs. Domain Profiles:**  
   The central `Users` table manages login identity, credentials (Argon2id), verification state, and session tokens. Domain-specific attributes are cleanly separated into `EmployeeProfiles` (1:1 with staff users) and `CustomerProfiles` (1:1 or walk-in profiles).
6. **Mobile Client Readiness:**  
   All entity models, primary keys, and reference IDs utilize `UUID` (v4 via `gen_random_uuid()`). All timestamps are recorded in UTC with timezone (`TIMESTAMPTZ`). Secure unguessable tokens (`QrToken`) decouple deep links from physical primary keys.

---

## 2. Infrastructure Setup & Neon Configuration

### 2.1 PostgreSQL Engine & Extensions

| Component | Specification | Technical Justification |
| :--- | :--- | :--- |
| **Engine Version** | **PostgreSQL 16 (or 15)** | Community-supported major release supported by Neon and fully compatible with Npgsql 10.0.3. *(Note: PostgreSQL follows an annual major version cadence with 5 years of community support; it does not designate releases using "LTS" terminology).* |
| **Extension: `pgcrypto`** | Mandatory (`CREATE EXTENSION IF NOT EXISTS "pgcrypto";`) | Generates secure random UUIDs (`gen_random_uuid()`), random byte strings for tokens, and cryptographic digests. |
| **Extension: `citext`** | Optional / Evaluated | For case-insensitive email/lookup comparisons. Where not enabled, case-insensitivity is strictly guaranteed via functional partial indexes using `LOWER(TRIM(Email))`. |
| **Collation & Encoding** | `UTF8`, `en_US.UTF-8` | Guarantees consistent Unicode storage for multilingual names, special characters, and international phone formatting. |

### 2.2 Neon Connection Modes: Direct vs. PgBouncer Pooled

Neon provides two distinct connection endpoints that serve different operational roles:

```mermaid
flowchart TD
    subgraph Neon_Infrastructure [Neon Serverless Cloud]
        DirectEP["Direct Connection Endpoint<br/>ep-xxxx.c-4.aws.neon.tech:5432<br/>(Dedicated PostgreSQL Backend)"]
        PoolerEP["PgBouncer Pooler Endpoint<br/>ep-xxxx-pooler.c-4.aws.neon.tech:5432<br/>(Transaction-Mode Pooling)"]
    end

    subgraph Operations [Operational Workloads]
        DDL["Schema Migrations & DDL Execution<br/>(psql / Admin Runner)"] -->|Requires Session Locks & Multi-Statement DDL| DirectEP
        DotNetAPI["FastEndpoints Application Runtime<br/>(Npgsql 10.0.3)"] -->|High Concurrency Web Requests| PoolerEP
    end
```

#### Technical Differences & Configuration Guidelines:

1. **Direct Connection (`ep-xxxx.c-4.aws.neon.tech:5432`):**
   - **Characteristics:** Connects directly to a dedicated PostgreSQL server backend process.
   - **Recommended Usage:** **Mandatory for schema creation, DDL execution, and administrative maintenance.**
   - **Reason:** PgBouncer in transaction mode does not support multi-statement transactional DDL scripts containing custom PL/pgSQL functions, complex triggers, table locks, and session-level configurations.
2. **Pooled Connection (`ep-xxxx-pooler.c-4.aws.neon.tech:5432`):**
   - **Characteristics:** Runs through PgBouncer in **Transaction Mode**. A server backend is assigned to a client connection only for the duration of a single transaction.
   - **Recommended Usage:** **Application runtime for web API endpoints.** Prevents connection exhaustion in serverless environments when request volume spikes.
   - **Npgsql Driver Compatibility Considerations:**
     - In transaction pooling, connection state (session variables, temporary tables, prepared statements) does not persist across transactions because successive transactions may run on different PostgreSQL backend processes.
     - **Prepared Statements:** Npgsql by default attempts automatic prepared statement caching. When using PgBouncer transaction pooling, this can result in `42P05: prepared statement already exists` or statement not found errors.
     - **Recommendation:** In the runtime application connection string, set `Max Auto Prepare=0;` to disable server-side auto-preparation across pooled connections, or route through direct endpoints if server-side prepared statements are required.
     - **Option `No Reset On Close=true`:** Must be treated as an experimental option requiring explicit verification in staging; it is not a blanket default.
3. **Compute Autoscaling & Scale-to-Zero:**
   - **Development Branch (`dev`):** Compute size 0.25 CU to 1.0 CU. Auto-suspend set to 5 minutes of inactivity to preserve compute quotas. The API client must handle a cold-start activation delay (typically 1–3 seconds).
   - **Production Branch (`main`):** Minimum compute allocation 0.5 CU to 2.0 CU. Auto-suspend disabled or configured with a high idle threshold (e.g. 60+ minutes) to ensure zero cold-start latency for customers.

### 2.3 Secret Management & Secure Configuration

No real passwords, tokens, or private keys may ever appear in source code or documentation.

#### Local Development:
- Use **.NET User Secrets** (`Microsoft.Extensions.Configuration.UserSecrets`), already configured in `Cycle App.csproj` (`<UserSecretsId>27104ea9-f1cb-4318-8b23-f374d8adf37f</UserSecretsId>`):
  ```bash
  dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Host=[NEON_DEV_POOLER_HOST];Database=[DB_NAME];Username=[DEV_USER];Password=[DEV_PASSWORD];SSL Mode=VerifyFull;"
  dotnet user-secrets set "Jwt:Secret" "[LOCAL_DEV_32_BYTE_SECRET_KEY]"
  ```

#### Production Deployment (AWS ECS / EC2):
- Store credentials in **AWS Secrets Manager** under secret name `production/cycle-maintenance/database`.
- Inject secrets into container tasks as environment variables:
  - `ConnectionStrings__DefaultConnection` (maps to `ConnectionStrings:DefaultConnection`).
  - `Jwt__Secret`, `Jwt__Issuer`, `Jwt__Audience`.
- Enforce encrypted transit: `SSL Mode=VerifyFull;`.

---

## 3. Verified Schema Inventory & Structural Architecture

The schema specification is codified in `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql`. Below is the complete verified inventory derived directly from static code parsing of the proposal script:

### 3.1 Object Count Summary

```
+---------------------------------------------------------------------------------------------------+
| VERIFIED DATABASE SCHEMA INVENTORY (REVISION 5)                                                   |
+------------------------------------+--------------------------------+-----------------------------+
| Schema Object Type                 | Verified Count                 | Verification Method         |
+------------------------------------+--------------------------------+-----------------------------+
| Physical Tables                    | 42 Tables                      | CREATE TABLE statements     |
| Updatable Views                    | 1 View (Customers)             | CREATE OR REPLACE VIEW      |
| PL/pgSQL Functions                 | 17 Functions                   | CREATE OR REPLACE FUNCTION  |
| Triggers                           | 15 Triggers                    | CREATE OR REPLACE TRIGGER   |
| Explicit Indexes                   | 63 Indexes                     | CREATE [UNIQUE] INDEX       |
| Foreign Key Constraints            | 78 Column References           | REFERENCES clauses          |
| Lookup / Seed Inserts              | 10 Multi-Row Statements        | INSERT INTO statements      |
+------------------------------------+--------------------------------+-----------------------------+
```

### 3.2 Complete Table Inventory Across 8 Functional Modules

```mermaid
erDiagram
    Users ||--o| EmployeeProfiles : "1:1 profile"
    Users ||--o{ UserRoles : "assigned"
    Roles ||--o{ UserRoles : "maps"
    Users ||--o{ UserGroups : "assigned"
    Groups ||--o{ UserGroups : "maps"
    Users ||--o{ UserServiceCenters : "assigned"
    ServiceCenters ||--o{ UserServiceCenters : "maps"
    Users ||--o| CustomerProfiles : "optional 1:1"
    CustomerProfiles ||--o{ CustomerAddresses : "has"
    CustomerProfiles ||--o{ Cycles : "owns"
    ServiceCenters ||--o{ Tickets : "manages"
    CustomerProfiles ||--o{ Tickets : "books"
    Cycles ||--o{ Tickets : "serviced"
    Tickets ||--o{ TicketAssignments : "assigned"
    Tickets ||--o{ TicketServices : "bills labor"
    Tickets ||--o{ TicketParts : "bills parts"
    Tickets ||--o{ Invoices : "billed via"
    Invoices ||--o{ InvoiceItems : "itemizes"
    Invoices ||--o{ Payments : "settled via"
    Payments ||--o{ PaymentRefunds : "refunded via"
    ServiceCenters ||--o{ ServiceCenterInventory : "stocks"
    Products ||--o{ ServiceCenterInventory : "stocked at"
```

1. **Module 1: Reference Lookups (No Foreign Dependencies):**
   - `Roles` (1/42): System RBAC definitions (`Admin`, `Employee`, `Technician`, `Customer`).
   - `Groups` (2/42): Operational employee work groups (`Mechanics`, `Inspection`, `DeliveryBay`).
   - `Statuses` (3/42): Service ticket lifecycle statuses (9 seeded statuses).
   - `Priorities` (4/42): Urgency levels (`Low`, `Medium`, `High`, `Urgent`).
   - `ServiceCategories` (5/42): Grouping for service catalog.
   - `DemoRequestStatuses` (6/42): Dedicated statuses for sales demo leads (`NEW`, `CONTACTED`, `QUALIFIED`, `CONVERTED`, `REJECTED`, `CLOSED`).
2. **Module 2: Identity, Security & Multi-Centre Tenancy:**
   - `Users` (7/42): Central authentication credentials. Protected against hard delete.
   - `ApplicationSettings` (8/42): System-wide business configurations.
   - `EmployeeProfiles` (9/42): Staff employment details (auto-provisioned for staff via trigger).
   - `UserRoles` (10/42): Many-to-many user-to-role junction.
   - `UserGroups` (11/42): Many-to-many user-to-group junction.
   - `ServiceCenters` (12/42): Physical workshop locations.
   - `UserServiceCenters` (13/42): User centre assignments with primary centre flag.
   - `UserTokens` (14/42): Hashed tokens for account activation and password reset.
   - `UserSessions` (15/42): Refresh token tracking and session metadata.
   - `LoginHistory` (16/42): Security audit log of successful and failed authentication attempts.
   - `AuditLogs` (17/42): Generic JSONB audit log for critical administrative actions.
3. **Module 3: Customers, Addresses & Bicycles:**
   - `CustomerProfiles` (18/42): Physical customer records (supports walk-ins and app users).
   - *View:* `Customers`: Updatable backward-compatibility view mapping to `CustomerProfiles`.
   - `CustomerAddresses` (19/42): Doorstep pickup/delivery addresses with default address flag.
   - `Cycles` (20/42): Bicycle registry with unique unguessable `QrToken`.
   - `CycleOwnershipHistory` (21/42): Historical audit trail of bicycle transfers.
4. **Module 4: Marketing & Sales Leads:**
   - `DemoRequests` (22/42): Website demo leads decoupled from service tickets.
5. **Module 5: Catalog & Multi-Centre Inventory:**
   - `Services` (23/42): Labor catalog with standard prices, estimated durations, and HSN/SAC codes.
   - `Products` (24/42): Spare parts and consumables catalog with SKU, cost, and GST rates.
   - `ServiceCenterInventory` (25/42): Live stock on hand per workshop facility.
   - `StockTransfers` (26/42): Master inter-branch stock movement orders.
   - `StockTransferItems` (27/42): Detail items per stock transfer order.
6. **Module 6: Workshop Tickets & Workflow Operations:**
   - `Tickets` (28/42): Central service orders with default centre resolver and milestones.
   - `TicketStatusHistory` (29/42): State transition audit log (with nullable actor).
   - `TicketAssignments` (30/42): Multi-technician assignments with unique active lead mechanic.
   - `TicketServices` (31/42): Itemized labor services on ticket with price snapshots.
   - `TicketParts` (32/42): Itemized spare parts used on ticket.
   - `InventoryTransactions` (33/42): Immutable stock audit ledger.
   - `TicketNotes` (34/42): Internal mechanic and customer-visible notes.
7. **Module 7: Invoicing, Payments & Sequential Counters:**
   - `ServiceCenterInvoiceSequences` (35/42): Atomic per-centre invoice counters.
   - `Invoices` (36/42): Indian GST-compliant invoices with frozen snapshots and immutability trigger.
   - `InvoiceItems` (37/42): Immutable line items with tax calculations.
   - `Payments` (38/42): Payment transactions (Cash, UPI, Card, NetBanking).
   - `PaymentRefunds` (39/42): Formal refund records validated against payment balances.
8. **Module 8: Quality Assurance, Attachments & Notifications:**
   - `TicketFeedback` (40/42): Post-delivery customer ratings and reviews.
   - `Attachments` (41/42): S3 file metadata for intake condition, repair photos, and invoices.
   - `NotificationLogs` (42/42): Audit log of transactional WhatsApp and email notifications.

---

## 4. In-Depth Analysis of Core Business & Security Mechanics

### 4.1 Centre-Wise Invoice Numbering Mechanics

Invoice numbering must be independent per workshop centre, concurrency-safe, and formatted as `<CENTER_CODE>-000001` (e.g. `MAIN-000001`).

```mermaid
sequenceDiagram
    autonumber
    actor API as Backend Invoicing Service
    participant DB as PostgreSQL Transaction
    participant Seq as ServiceCenterInvoiceSequences
    participant Inv as Invoices Table

    API->>DB: BEGIN Transaction
    API->>DB: SELECT generate_service_center_invoice_number(p_service_center_id)
    Note over DB,Seq: Atomic INSERT ... ON CONFLICT DO UPDATE SET LastNumber = LastNumber + 1
    Seq-->>DB: Returns next number (e.g., MAIN-000042)
    API->>Inv: INSERT INTO Invoices (ServiceCenterId, InvoiceNumber, GrandTotal, Snapshots...)
    Note over Inv: Checked against UNIQUE(ServiceCenterId, InvoiceNumber)
    alt Invoice Creation Succeeds
        API->>DB: COMMIT Transaction
        Note over Seq,Inv: Number MAIN-000042 is permanently recorded
    else Application Failure / Rollback
        API->>DB: ROLLBACK Transaction
        Note over Seq,Inv: LastNumber counter remains at 42.<br/>Gap occurs in sequence!
    end
```

#### Detailed Technical Characteristics:
1. **Atomic Allocation:**  
   The function `generate_service_center_invoice_number(p_service_center_id UUID)` executes an atomic upsert:
   ```sql
   INSERT INTO ServiceCenterInvoiceSequences (ServiceCenterId, LastNumber, UpdatedAt)
   VALUES (p_service_center_id, 1, NOW())
   ON CONFLICT (ServiceCenterId)
   DO UPDATE SET LastNumber = ServiceCenterInvoiceSequences.LastNumber + 1, UpdatedAt = NOW()
   RETURNING LastNumber INTO v_next_number;
   ```
   PostgreSQL row-level locking on the sequence row serializes concurrent allocations without race conditions.
2. **Centre-Specific Uniqueness:**  
   Enforced by the compound unique constraint `CONSTRAINT uq_invoices_center_number UNIQUE (ServiceCenterId, InvoiceNumber)`. Two distinct centres (`MAIN` and `NORTH`) independently allocate `MAIN-000001` and `NORTH-000001` without conflict.
3. **The Gaps vs. Gapless Reality:**  
   - **Gapless numbering must NOT be promised.**  
   - If an invoice number is allocated inside a transaction that subsequently encounters an error or rolls back (e.g. invalid customer snapshot, connection abort), the sequence counter does not reverse. Attempting to roll back or reuse numbers across failed transactions introduces deadlocks and concurrency bottlenecks.
   - Gaps may legitimately occur in the sequence. For GST compliance, any unissued sequence numbers resulting from aborted drafts must be accounted for in a sequence audit report rather than reused.
4. **Immutability After Issue:**  
   The trigger `trg_enforce_invoice_immutability` guarantees that once an invoice reaches `Issued`, its `InvoiceNumber`, legal snapshots (`CustomerName`, `ServiceCenterGstin`), and financial totals (`GrandTotal`, `TotalTaxAmount`) can never be modified.

---

### 4.2 Admin-Only Appointment & Ticket Cancellation Security

Only administrators may cancel service tickets or appointments. Cancellation must record the administrative actor, timestamp, and mandatory reason.

```mermaid
flowchart TD
    ClientReq[Client: Request Ticket Cancellation] --> AuthFilter[Backend: Validate JWT & ClaimsPrincipal]
    AuthFilter --> CheckAdmin{Is User Active Admin?}
    CheckAdmin -- No --> Return403[Return HTTP 403 Forbidden]
    CheckAdmin -- Yes --> ValidateReason{Is Reason Non-Empty?}
    ValidateReason -- No --> Return400[Return HTTP 400 Bad Request]
    ValidateReason -- Yes --> StartTx[Start Database Transaction]
    StartTx --> ExecUpdate[Execute UPDATE Tickets SET StatusId = Cancelled, CancellationReason = @Reason, UpdatedBy = @AdminId]
    ExecUpdate --> DBTrigger[Database Trigger: trg_enforce_admin_ticket_cancellation]
    DBTrigger --> CheckDBRole{Trigger verifies Admin role in UserRoles}
    CheckDBRole -- Pass --> LogHistory[Trigger logs TicketStatusHistory with reason]
    LogHistory --> CommitTx[Commit Transaction]
    CommitTx --> Return200[Return HTTP 200 OK]
```

#### Multi-Tier Security Enforcement:
1. **Application Security Boundary (Primary Authority):**  
   The backend API must **never** trust client-supplied actor parameters (`UpdatedBy` or `UserId` in JSON payloads). The actor ID must be extracted exclusively from the authenticated JWT principal (`HttpContext.User.FindFirst(ClaimTypes.NameIdentifier)`).
2. **Authorization Enforcement:**  
   The endpoint verifies that the authenticated user possesses the active `Admin` role before issuing SQL commands. Non-admin users are rejected with HTTP 403 Forbidden.
3. **Database-Level Defense-in-Depth:**  
   The trigger `trg_enforce_admin_ticket_cancellation` acts as a fail-safe:
   - Validates that `NEW.UpdatedBy` is not null.
   - Queries `UserRoles` and `Roles` to verify that `NEW.UpdatedBy` has the active `Admin` role.
   - Validates that `NEW.CancellationReason` contains non-whitespace text.
   - Automatically populates `NEW.CancelledAt = NOW()` and `NEW.CancelledByUserId = NEW.UpdatedBy`.
   - **Reopening Prevention:** Blocks any update attempting to transition a ticket out of `Cancelled` (`RAISE EXCEPTION 'A cancelled appointment cannot be reopened by changing its status.'`).
4. **Trigger Limitation & Future Hardening:**  
   - *Limitation:* The database connection uses a shared application connection pool. PostgreSQL sees only the application DB user, relying on the application passing `NEW.UpdatedBy`.
   - *Future Enhancement (Phase 5):* Implement session-scoped PostgreSQL variables (`SET LOCAL app.current_user_id = '<admin-guid>'`) inside the transaction to eliminate reliance on table column values.

---

### 4.3 Financial Integrity: Invoicing, Payments & Refunds

Financial ledger rules must remain internally consistent across all transactions:

```
[Customer Advance / Intake] 
          │
          ▼
[Invoice Generation (Draft)] ──► [Issue Invoice (MAIN-000001)] ──► Legal Immutability Locked
                                               │
               ┌───────────────────────────────┴───────────────────────────────┐
               ▼                                                               ▼
    [Partial Payment (₹500)]                                        [Full Settlement (₹1500)]
    Due: ₹1000 | Status: PartiallyPaid                              Due: ₹0 | Status: Paid
               │                                                               │
               └───────────────────────────────┬───────────────────────────────┘
                                               ▼
                                  [Refund Processing (Max ₹1500)]
                                  Validates: Refund <= Total Paid
                                  Reopens DueAmount | Status: PartiallyPaid / Refunded
```

1. **Financial Calculations:**
   - `TaxableAmount = SubTotal - DiscountAmount` (enforced by `chk_invoices_taxable_calc`).
   - `TotalTaxAmount = CgstAmount + SgstAmount + IgstAmount` (enforced by `chk_invoices_tax_calc`).
   - `GrandTotal = TaxableAmount + TotalTaxAmount` (enforced by `chk_invoices_grand_total`).
   - `DueAmount = GrandTotal - PaidAmount` (enforced by `chk_invoices_due_calc`).
2. **Payment Processing & Immutability:**
   - Payments are **never physically deleted**. Once inserted, a payment row is an immutable audit record.
   - Trigger `trg_sync_invoice_payments` serializes concurrent payments using row-level locking (`SELECT GrandTotal FROM Invoices WHERE Id = NEW.InvoiceId FOR UPDATE`).
   - `PaidAmount` is dynamically recalculated as `SUM(Amount)` of all `Completed` payments.
   - `DueAmount` is recalculated as `GREATEST(0.00, GrandTotal - PaidAmount)`.
3. **Overpayment Prevention:**
   - Because `Invoices` enforces `CHECK (DueAmount >= 0)` and `DueAmount = GrandTotal - PaidAmount`, any payment where `Amount > DueAmount` causes `GrandTotal - PaidAmount` to become negative, failing the check constraint.
   - The application endpoint must check `Payment.Amount <= Invoice.DueAmount` and return HTTP 400 before issuing database inserts.
4. **Refund & Adjustment Handling:**
   - Refunds are recorded as distinct credit rows in `PaymentRefunds` linked to the original `PaymentId`.
   - Trigger `trg_validate_payment_refund` enforces that `RefundAmount <= (Payment.Amount - existing_refunds)`. Over-refunding is strictly blocked.
   - Refunds reduce net payments, increasing `DueAmount` or transitioning `InvoiceStatus` to `Refunded`.
5. **Gateway Status Lifecycles:**
   - `Pending`: Payment initiated at payment gateway; does not adjust `PaidAmount`.
   - `Failed`: Gateway declined; recorded for audit; does not adjust `PaidAmount`.
   - `Completed`: Gateway confirmed; triggers `trg_sync_invoice_payments` to update invoice balance.

---

### 4.4 User Deletion & Identity Lifecycle

Physical deletion of users is completely prohibited to safeguard relational integrity:

1. **Trigger `trg_prevent_user_hard_delete`:**  
   Attached as `BEFORE DELETE ON Users`. Any SQL `DELETE FROM Users` command is immediately aborted with:  
   `ERROR: Users cannot be physically deleted. Set DeletedAt and IsActive = FALSE instead.`
2. **Soft Deletion Workflow:**  
   Deactivating a user executes:  
   `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = @UserId AND DeletedAt IS NULL;`
3. **Authentication Boundary:**  
   `LoginEndpoint` and user token lookups explicitly filter `WHERE DeletedAt IS NULL`. Soft-deleted users cannot authenticate or generate access tokens.
4. **Audit Preservation:**  
   Historical tickets, invoice snapshots, assignments, status histories, and audit logs maintain intact foreign keys referencing the historical user ID.

---

### 4.5 Secure Initial Administrator Bootstrap

Predictable default accounts (e.g. `admin@freewheel.app` with hardcoded passwords) are strictly rejected. The platform requires a secure, non-repeatable one-time bootstrap workflow:

```mermaid
sequenceDiagram
    autonumber
    actor Ops as System Operator / Owner
    participant CLI as Secure CLI Bootstrap Utility
    participant API as Backend Auth Service
    participant DB as Neon PostgreSQL

    Ops->>CLI: Execute bootstrap with operator email & secure password
    CLI->>API: Internal request with one-time bootstrap secret
    API->>DB: Check if any active user has role 'Admin'
    alt Admin Already Exists
        DB-->>API: Active admin found
        API-->>CLI: Abort: Bootstrap permanently locked
    else Clean Database (Zero Admins)
        API->>API: Hash password with Argon2id (salt + memory parameters)
        API->>DB: INSERT INTO Users (Email, PasswordHash, UserType='Staff', IsActive=TRUE)
        API->>DB: Link Admin Role in UserRoles
        API->>DB: Link MAIN Service Centre in UserServiceCenters
        API->>DB: Auto-create EmployeeProfile via trigger
        API->>DB: INSERT INTO AuditLogs (Action='SYSTEM_BOOTSTRAP_ADMIN')
        API-->>CLI: Success: Root Administrator initialized
    end
```

#### Implementation Rules:
- The bootstrap routine checks `SELECT EXISTS (SELECT 1 FROM UserRoles ur JOIN Roles r ON ur.RoleId = r.Id WHERE r.Name = 'Admin')`. If an admin exists, bootstrap permanently self-locks.
- Credentials are supplied at deployment time via environment variables (`INITIAL_ADMIN_EMAIL`, `INITIAL_ADMIN_PASSWORD`).
- Password is encrypted using the existing Argon2id hasher (`Argon2PasswordHasher.cs`).
- Zero plaintext credentials appear in SQL files, documentation, or Git logs.

---

## 5. Existing Backend Endpoint Audit & Gap Analysis

### 5.1 Exact Verified Endpoint Inventory

Static parsing of all C# source files in `Cycle App/Cycle App/Features` confirmed exactly **33 Endpoint classes across 32 files**:
- **27 Functional Domain Endpoints**
- **5 Standard Diagnostics/Test Endpoints**
- **1 Temporary Development Endpoint** (`Features/Authentication/Temp.cs`)

Below is the exhaustive audit of every verified endpoint in the repository:

| # | Endpoint Class | Source File | HTTP Route | Auth / Roles | Schema Compatibility Status | Required Refactoring |
| :---: | :--- | :--- | :--- | :---: | :---: | :--- |
| **1** | `LoginEndpoint` | `Authentication/Login/LoginEndpoint.cs` | POST `/api/auth/login` | Anonymous | Compatible (Minor) | Filter `DeletedAt IS NULL`; record login into `LoginHistory`; inject `ServiceCenterId` claim into JWT. |
| **2** | `ActivateAccountEndpoint` | `Authentication/ActivateAccount/ActivateAccountEndpoint.cs` | POST `/api/auth/activate` | Anonymous | Fully Compatible | Tables `UserTokens` and `Users` match schema columns. |
| **3** | `CreateCustomerEndpoint` | `Customers/CreateCustomer/CreateCustomerEndpoint.cs` | POST `/api/customers` | Anonymous | Fully Compatible | Transparently writes to `CustomerProfiles` via updatable view `Customers`. |
| **4** | `CreateCycleEndpoint` | `Cycles/CreateCycle/CreateCycleEndpoint.cs` | POST `/api/cycles` | Anonymous | Compatible (Minor) | `QrToken` defaults via DB. Add validation for unique `SerialNumber`. |
| **5** | `GetCyclesEndpoint` | `Cycles/GetCycle/GetCyclesEndpoint.cs` | GET `/api/cycles` | Anonymous | Fully Compatible | Uses `Cycles` and `Customers` view. |
| **6** | `GetCycleServiceInfoEndpoint` | `Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs` | GET `/api/cycles/{CycleId}/service-info` | Authenticated | Compatible (Refactor) | Refactor hardcoded status GUIDs to include modern statuses (`Quality Check`, `On Hold`); add `Technician` role branch. |
| **7** | `GetDashboardSummaryEndpoint` | `DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs` | GET `/api/dashboard/summary` | Authenticated | Needs Modification | Update status counts to include all 9 statuses; add mandatory `ServiceCenterId` filter. |
| **8** | `GetDashboardTicketsEndpoint` | `DashBoards/GetTickets/GetDashboardTicketsEndpoint.cs` | GET `/api/dashboard/tickets` | Authenticated | Needs Modification | Add mandatory `ServiceCenterId` tenancy filtering. |
| **9** | `BookDemoEndpoint` | `DemoRequests/BookDemo/BookDemoEndpoint.cs` | POST `/api/demo-requests` | Anonymous | Needs Modification | Assign default `NEW` status UUID from `DemoRequestStatuses`. |
| **10** | `GetDemoRequestsEndpoint` | `DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs` | GET `/api/demo-requests` | Anonymous | Needs Modification | Join `DemoRequestStatuses` to expose status code and name. |
| **11** | `GetCustomerCyclesEndpoint` | `Misc/GetCustomerCycles/GetCustomerCyclesEndpoint.cs` | GET `/api/misc/customers/{CustomerId}/cycles` | Authenticated | Fully Compatible | Queries `Cycles` matching schema. |
| **12** | `GetCustomersEndpoint` | `Misc/GetCustomers/GetCustomersEndpoint.cs` | GET `/api/misc/customers` | Authenticated | Fully Compatible | Supported via `Customers` view. |
| **13** | `GetCyclesEndpoint` | `Misc/GetCycles/GetCyclesEndpoint.cs` | GET `/api/misc/cycles` | Authenticated | Fully Compatible | Supported via `Cycles` and `Customers` view. |
| **14** | `GetGroupsEndpoint` | `Misc/GetGroups/GetGroupsEndpoint.cs` | GET `/api/misc/groups` | Authenticated | Fully Compatible | `Groups` lookup matches schema. |
| **15** | `GetPrioritiesEndpoint` | `Misc/GetPriorities/GetPrioritiesEndpoint.cs` | GET `/api/misc/priorities` | Authenticated | Fully Compatible | `Priorities` lookup matches schema. |
| **16** | `GetStatusesEndpoint` | `Misc/GetStatuses/GetStatusesEndpoint.cs` | GET `/api/misc/statuses` | Authenticated | Fully Compatible | `Statuses` lookup matches schema. |
| **17** | `GetUsersEndpoint` | `Misc/GetUsers/GetUsersEndpoint.cs` | GET `/api/misc/users` | Authenticated | Compatible (Minor) | Add `WHERE DeletedAt IS NULL` filter. |
| **18** | `GetRolesEndpoint` | `Misc/roles/GetRolesEndpoint.cs` | GET `/api/misc/roles` | Authenticated | Fully Compatible | `Roles` lookup matches schema. |
| **19** | `CreateTicketEndpoint` | `Tickets/CreateTicket/CreateTicketEndpoint.cs` | POST `/api/tickets` | Authenticated | Compatible via Fallback | `ServiceCenterId` auto-resolves via `DEFAULT get_default_service_center_id()`. Add optional DTO property for multi-centre selection; validate `CreatedBy`. |
| **20** | `GetTicketsEndpoint` | `Tickets/GetTickets/GetTicketsEndpoint.cs` | GET `/api/tickets` | Anonymous | Needs Modification | Add `ServiceCenterId` tenancy filtering and pagination. |
| **21** | `GetTicketEndpoint` | `Tickets/GetTickets/GetTicketById.cs` | GET `/api/tickets/{TicketId}` | Authenticated | Fully Compatible | Query columns match schema. |
| **22** | `GetAssignedTicketsEndpoint` | `Tickets/GetAssignedTickets/GetAssignedTicketsEndpoint.cs` | GET `/api/tickets/assigned` | Authenticated | Fully Compatible | Supported via `Tickets.AssigneeId` synchronization trigger. |
| **23** | `UpdateTicketEndpoint` | `Tickets/UpdateTicket/UpdateTicketEndpoint.cs` | PUT `/api/tickets/{TicketId}` | Authenticated | Needs Modification | Pass `CancellationReason` and verify Admin role when status is set to `Cancelled`. |
| **24** | `CreateUserEndpoint` | `Users/Createuser/CreateUserEndpoint.cs` | POST `/api/users` | Anonymous | Needs Modification | Support `UserType`; assign staff to service centre in `UserServiceCenters`. |
| **25** | `GetUserEndpoint` | `Users/Getuser/GetUserEndpoint.cs` | GET `/api/users` | Anonymous | Compatible (Minor) | Filter `DeletedAt IS NULL`; expose employee profile. |
| **26** | `UpdateUserEndpoint` | `Users/Updateuser/UpdateUserEndpoint.cs` | PUT `/api/users/{id}` | Anonymous | Compatible (Minor) | Update user and refresh roles/groups. |
| **27** | `DeleteUserEndpoint` | `Users/Deleteuser/DeleteUserEndpoint.cs` | DELETE `/api/users/{id}` | Anonymous | Requires Refactor | Replace hard `DELETE FROM Users` with soft delete (`DeletedAt = NOW()`). |
| **28** | `AuthenticatedTestEndpoint` | `Test/AuthenticatedTestEndpoint.cs` | GET `/api/test/authenticated` | Authenticated | Diagnostics | Verification test endpoint. |
| **29** | `DatabaseTestEndpoint` | `Test/DatabaseTestEndpoint.cs` | GET `/api/test/database` | Anonymous | Diagnostics | Verification test endpoint (`SELECT 1`). |
| **30** | `TestEndpoint` | `Test/TestEndpoint.cs` | GET `/api/test` | Anonymous | Diagnostics | Verification test endpoint. |
| **31** | `PasswordHashTestEndpoint` | `Test/PasswordHash/PasswordHashTestEndpoint.cs` | GET `/api/test/password-hash` | Anonymous | Diagnostics | Verification test endpoint. |
| **32** | `JwtTestEndpoint` | `Test/jwt/JwtTestEndpoint.cs` | GET `/api/test/jwt` | Anonymous | Diagnostics | Verification test endpoint. |
| **33** | `PasswordHashTestEndpoint` | `Authentication/Temp.cs` | GET `/api/test/password-hash-temp` | Anonymous | Temporary | Duplicate test endpoint; mark for removal in Phase 3. |

---

### 5.2 Proposed New Endpoints for Modern Modules

To achieve full operational parity with the 42-table schema, the platform requires implementing 18 new endpoints across 5 delivery modules:

1. **Invoicing & Billing (`Features/Invoices`):**
   - `POST /api/invoices/generate`: Generate draft invoice, snapshot legal customer/centre data, calculate taxes.
   - `POST /api/invoices/{id}/issue`: Atomically allocates `<CENTER>-000001` number and locks invoice immutability.
   - `POST /api/invoices/{id}/cancel`: Enforces Admin authorization and records cancellation reason.
   - `GET /api/invoices/{id}`: Detailed invoice breakdown with line items and payment statuses.
   - `GET /api/invoices`: Centre-scoped list of invoices with status filters.
2. **Payments & Refunds (`Features/Payments`):**
   - `POST /api/payments`: Records payment transaction and syncs invoice `PaidAmount` and `DueAmount`.
   - `POST /api/payments/{id}/refund`: Records formal refund, validated against payment balance.
   - `GET /api/invoices/{id}/payments`: Payment and refund ledger for a specific invoice.
3. **Advanced Workshop Operations (`Features/Tickets`):**
   - `POST /api/tickets/{id}/cancel`: Dedicated Admin-only appointment cancellation endpoint.
   - `POST /api/tickets/{id}/services`: Adds billable labor services (`TicketServices`).
   - `POST /api/tickets/{id}/parts`: Issues spare parts (`TicketParts`) and decrements stock.
   - `POST /api/tickets/{id}/assignments`: Assigns lead mechanic, assistant, or quality inspector.
   - `POST /api/tickets/{id}/notes`: Adds internal mechanic notes or customer-visible updates.
   - `POST /api/tickets/{id}/feedback`: Submits customer satisfaction rating (1–5) and review.
4. **Inventory & Inter-Branch Stock Transfers (`Features/Inventory`):**
   - `GET /api/inventory`: Live on-hand stock levels per service centre.
   - `POST /api/stock-transfers`: Creates master transfer request (`StockTransfers`).
   - `PUT /api/stock-transfers/{id}/dispatch`: Dispatches stock from source centre.
   - `PUT /api/stock-transfers/{id}/receive`: Acknowledges receipt at destination centre.

---

## 6. Phased Implementation Roadmap

The implementation plan is structured into 9 chronological phases with explicit tasks, dependencies, completion criteria, and verification test requirements:

```mermaid
flowchart TD
    P1[Phase 1: Final SQL Validation] --> P2[Phase 2: Fresh Dev Database Setup]
    P2 --> P3[Phase 3: Backend Infrastructure & Security]
    P3 --> P4[Phase 4: Existing API Compatibility]
    P4 --> P5[Phase 5: Ticket & Appointment Workflows]
    P5 --> P6[Phase 6: Invoicing & Payments]
    P6 --> P7[Phase 7: Inventory & Service Catalogue]
    P7 --> P8[Phase 8: Notifications, Feedback & Reporting]
    P8 --> P9[Phase 9: Frontend Integration & Regression Testing]
```

### Phase 1: Final SQL Validation (Pre-Execution Audit)
- **Objective:** Complete static audit of `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql` before connecting to any cloud environment.
- **Tasks:**
  1. Verify topological DDL execution order across all 42 tables.
  2. Verify all 17 functions and 15 triggers compile cleanly in PostgreSQL 16 syntax.
  3. Verify `get_default_service_center_id()` correctly references `ServiceCenters(Code='MAIN')`.
  4. Confirm all check constraints, unique partial indexes, and foreign keys match business rules.
- **Dependencies:** None.
- **Files Involved:** `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql`.
- **Completion Criteria:** Zero syntax errors; all 78 foreign keys resolve upstream; schema execution plan verified.
- **Required Tests:** Local dry-run parsing via SQL linter or static verification script.
- **Risks / Unresolved Decisions:** None. Documentation task only.

### Phase 2: Fresh Development Database Setup
- **Objective:** Provision a completely new, clean database on a dedicated Neon `dev` branch.
- **Tasks:**
  1. Create a fresh Neon branch named `dev` isolated from `main`.
  2. Obtain the **Direct Connection string** (`port 5432` without `-pooler`).
  3. Execute `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql` using a direct CLI client (`psql`).
  4. Confirm creation of all 42 tables, 1 view, 17 functions, 15 triggers, and 63 indexes.
  5. Verify initial lookup seed data exists in `Statuses`, `Priorities`, `Roles`, `Groups`, `ServiceCenters`.
- **Dependencies:** User approval of Phase 1; Neon account access.
- **Files Involved:** Neon Cloud Console, `DATABASE_SCHEMA_PROPOSAL_REVISION_5.sql`.
- **Completion Criteria:** DDL script finishes with zero errors; `SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public'` returns exactly 42.
- **Required Tests:** Test direct connection handshake, query table counts, verify initial seed records.
- **Risks:** Neon scale-to-zero compute cold start during initial run.

### Phase 3: Backend Infrastructure & Security Hardening
- **Objective:** Sanitize repository secrets, configure secure connection strings, and establish root administration.
- **Tasks:**
  1. Strip hardcoded connection strings and JWT signing keys from `appsettings.json`.
  2. Configure local development credentials in .NET User Secrets.
  3. Update `DbConnectionFactory.cs` to handle Neon PgBouncer transaction pooling parameters (`Max Auto Prepare=0;`).
  4. Implement the secure one-time Root Administrator bootstrap routine.
  5. Update `CurrentUserService.cs` to return nullable `Guid?` and prevent unauthenticated `Guid.Empty` inserts.
  6. Remove duplicate test endpoint `Authentication/Temp.cs`.
- **Dependencies:** Phase 2 complete.
- **Files Involved:** `appsettings.json`, `DbConnectionFactory.cs`, `CurrentUserService.cs`, `Program.cs`.
- **Completion Criteria:** Application boots locally without plaintext secrets; `DatabaseTestEndpoint` returns 200 OK via Neon pooler.
- **Required Tests:** Connection pooler stress test; JWT authentication handshake; unauthenticated claim rejection test.
- **Risks:** Rotation of previously compromised credentials must be completed before this phase.

### Phase 4: Existing API Compatibility & Query Adaptation
- **Objective:** Adapt all existing endpoints to align with the new schema without breaking current frontend flows.
- **Tasks:**
  1. Refactor `DeleteUserEndpoint.cs` to execute soft delete (`DeletedAt = NOW()`, `IsActive = FALSE`).
  2. Update `UpdateTicketEndpoint.cs` to accept `CancellationReason` and enforce Admin role for cancellations.
  3. Update `CreateUserEndpoint.cs` to support `UserType` and assign staff to service centres (`UserServiceCenters`).
  4. Update `LoginEndpoint.cs` to filter `DeletedAt IS NULL`, log into `LoginHistory`, and inject `ServiceCenterId` claim.
  5. Update `BookDemoEndpoint.cs` to assign default `NEW` status from `DemoRequestStatuses`.
  6. Update `GetDashboardSummaryEndpoint.cs` to aggregate all 9 modern statuses and filter by `ServiceCenterId`.
  7. Confirm `CreateTicketEndpoint.cs` creates tickets using the fallback `MAIN` centre when `ServiceCenterId` is omitted.
- **Dependencies:** Phase 3 complete.
- **Files Involved:** Endpoints in `Features/Users`, `Features/Tickets`, `Features/Authentication`, `Features/DemoRequests`, `Features/DashBoards`.
- **Completion Criteria:** All 32 standard endpoints pass integration tests against the fresh Neon `dev` database.
- **Required Tests:** CRUD validation across Users, Customers, Cycles, Tickets, and Dashboards.
- **Risks:** Frontend sending unexpected nulls for required fields.

### Phase 5: Ticket & Appointment Workflow Enhancements
- **Objective:** Implement advanced workshop operations, multi-technician assignments, and admin cancellation.
- **Tasks:**
  1. Implement dedicated `CancelTicketEndpoint` (`POST /api/tickets/{id}/cancel`) with mandatory reason and Admin authorization.
  2. Implement `TicketAssignments` endpoints for assigning lead mechanics and inspectors.
  3. Implement `TicketNotes` endpoints for internal mechanic logs and customer updates.
  4. Implement status history auditing verification.
- **Dependencies:** Phase 4 complete.
- **Files Involved:** `Features/Tickets/*`.
- **Completion Criteria:** Admin successfully cancels tickets; non-admins receive 403 Forbidden; cancelled tickets cannot be reopened.
- **Required Tests:** Unit and integration tests for `trg_enforce_admin_ticket_cancellation` and assignment synchronization.
- **Risks:** Client attempting to reopen cancelled tickets.

### Phase 6: Invoicing, Payments & Sequential Counters
- **Objective:** Deliver Indian GST-compliant invoicing, atomic sequence generation, and payment settlement.
- **Tasks:**
  1. Implement `GenerateInvoiceEndpoint` to calculate taxable values, CGST, SGST, IGST, and freeze snapshots.
  2. Implement `IssueInvoiceEndpoint` calling `generate_service_center_invoice_number(ServiceCenterId)` atomically.
  3. Implement `CancelInvoiceEndpoint` requiring cancellation reasons.
  4. Implement `CreatePaymentEndpoint` supporting cash, UPI, card, and advance payments.
  5. Implement `CreateRefundEndpoint` validating against original payment balances.
- **Dependencies:** Phase 5 complete.
- **Files Involved:** `Features/Invoices/*`, `Features/Payments/*`.
- **Completion Criteria:** Invoices generate formatted sequential numbers (e.g. `MAIN-000001`); payments decrement `DueAmount`; issued invoices are immutable.
- **Required Tests:** 50-thread concurrent invoice generation test (no duplicates); overpayment rejection test; refund cap test.
- **Risks:** Concurrency deadlocks if invoice row locking is misordered.

### Phase 7: Inventory & Service Catalogue Management
- **Objective:** Implement catalog management, spare parts stock tracking, and inter-branch transfers.
- **Tasks:**
  1. Implement CRUD endpoints for `Services` and `Products`.
  2. Implement `AddTicketServiceEndpoint` and `IssueTicketPartEndpoint` (auto-deducting stock).
  3. Implement stock transfer workflow (`Draft` -> `Pending` -> `Dispatched` -> `Received`).
  4. Enforce negative stock prevention (`QuantityOnHand >= 0`).
- **Dependencies:** Phase 6 complete.
- **Files Involved:** `Features/Inventory/*`, `Features/Services/*`, `Features/Products/*`.
- **Completion Criteria:** Issuing parts decrements stock in `ServiceCenterInventory` and records `InventoryTransactions`; inter-branch transfers rebalance stock.
- **Required Tests:** Negative stock rejection test; stock transfer dispatch/receive quantity validation.
- **Risks:** Concurrency race conditions during high-volume parts issuance.

### Phase 8: Notifications, Customer Feedback & S3 Attachments
- **Objective:** Implement customer satisfaction surveys, S3 media management, and notification auditing.
- **Tasks:**
  1. Implement `SubmitTicketFeedbackEndpoint` (1–5 star ratings). Trigger verifies ticket is `Delivered` or `Completed`.
  2. Implement S3 presigned URL generation and metadata registration in `Attachments`.
  3. Update `WhatsAppService` to write delivery tracking logs to `NotificationLogs`.
- **Dependencies:** Phase 7 complete.
- **Files Involved:** `Features/Feedback/*`, `Features/Attachments/*`, `Services/WhatsApp/*`.
- **Completion Criteria:** Feedback blocked on in-progress tickets; attachment metadata preserved; notification logs recorded.
- **Required Tests:** Feedback eligibility trigger test; attachment size/type check constraint tests.
- **Risks:** S3 bucket permission misconfigurations.

### Phase 9: Frontend Integration & End-to-End Regression Testing
- **Objective:** Connect the existing Angular dashboard to the updated API and validate complete user workflows.
- **Tasks:**
  1. Update Angular API service models to match revised DTO contracts.
  2. Validate customer intake, bicycle registration, workshop wrenching, and invoice issuance.
  3. Validate multi-centre dashboard filtering.
  4. Prepare OpenAPI / Swagger specifications for future Flutter mobile app development.
- **Dependencies:** Phases 1 through 8 complete.
- **Files Involved:** Angular application codebase.
- **Completion Criteria:** Angular web application performs all daily service workflows with zero console errors.
- **Required Tests:** Full regression test suite; mobile viewport compatibility tests.
- **Risks:** Angular state management expecting deprecated field formats.

---

## 7. Assumptions & Pending Business Decisions

The following operational and business parameters are currently modeled using sample or placeholder values in the proposal script. They **must be confirmed by the business owner** before creating production seed data:

| # | Business Parameter | Current Placeholder Value | Decision Required Before Production |
| :---: | :--- | :--- | :--- |
| **1** | **Primary Service Centre Details** | `Freewheel Central Workshop`, 100 Cycling Boulevard, Indiranagar, Bengaluru, 560038 | Provide legal trading name, physical address, contact telephone, and operating timezone (`Asia/Kolkata`). |
| **2** | **GSTIN & State Tax Code** | `29AAAAA0000A1Z5`, State Code: `29` (Karnataka) | Provide the actual registered GSTIN for the workshop. |
| **3** | **Service Catalog & Labor Pricing** | 5 sample services (₹250.00 – ₹1999.00, 18% GST) | Provide confirmed list of labor services, base prices, duration estimates, and SAC codes. |
| **4** | **Spare Parts Catalog & Costing** | 5 sample products (Tubes, pads, chain, lube) | Provide actual SKU inventory list, unit prices, cost prices, and HSN codes. |
| **5** | **Initial Administrator Credentials** | `[SECURE_OPERATOR_SUPPLIED]` | Confirm the initial operator email and telephone number for one-time bootstrap. |
| **6** | **Invoice Sequence Reset Policy** | Strictly monotonic sequential counter (`MAIN-000001` onwards) without financial year resets | Confirm whether invoice numbers should run continuously or reset each financial year (e.g. `MAIN-2425-000001`). *(Current design: continuous).* |
| **7** | **AWS SES Email Configuration** | Master switch enabled in `ApplicationSettings` | Provide verified AWS SES sending domain and sender identity email address. |
| **8** | **AWS S3 Storage Configuration** | `Attachments` metadata modeled | Provide S3 bucket name, region, lifecycle retention rules, and CORS configuration. |
| **9** | **Payment Gateway Integration** | Schema supports `Razorpay`, `Stripe`, `UPI`, `Cash` | Confirm selected payment gateway provider for online invoices. |
| **10** | **WhatsApp Integration Provider** | Basic HTTP service stubbed in existing codebase | Confirm whether WhatsApp Business API or third-party aggregator (e.g. Twilio, Gupshup) will be utilized. |

---

## 8. Final Implementation Sign-Off Matrix

```
+---------------------------------------------------------------------------------------------------+
| IMPLEMENTATION READINESS VERIFICATION                                                             |
+------------------------------------+--------------------------------+-----------------------------+
| Verification Item                  | Verified State                 | Compliance Notes            |
+------------------------------------+--------------------------------+-----------------------------+
| Documentation Scope Enforced       | Confirmed                      | No SQL, code, or DB altered |
| Real Credentials Purged            | Confirmed                      | Zero passwords/secrets in MD|
| Approved Decisions Preserved       | Confirmed                      | All business rules intact   |
| Accurate Schema Object Counts      | Confirmed                      | Verified against Rev 5 SQL  |
| Accurate Endpoint Class Counts     | Confirmed                      | 33 classes in 32 files      |
| Phased Dependency Roadmap          | Confirmed                      | 9 structured phases defined |
+------------------------------------+--------------------------------+-----------------------------+
```

*This implementation plan is finalized and ready for review. Execution of Phase 1 (SQL dry-run) and Phase 2 (Neon dev database provisioning) will begin only after explicit user approval.*
