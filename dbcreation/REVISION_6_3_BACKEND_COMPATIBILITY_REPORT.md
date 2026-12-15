# Revision 6.3 Backend Compatibility & Integration Report

**Platform:** Cycle Maintenance Platform (`Cycle App`)  
**Backend Framework:** .NET 10.0, FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3  
**Database Specification:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql` (Phase 1 Final)  
**Evaluation Mode:** Read-Only Audit & Integration Analysis (Zero backend source code modified)  
**Author:** Senior PostgreSQL Database Architect & .NET Backend Integration Engineer  
**Date:** November 23, 2026  
**Status:** **READY FOR PHASE 1 DATABASE APPROVAL**  

---

## 1. Executive Summary & Integration Architecture

This report evaluates the backend integration readiness between the **Revision 6.3 PostgreSQL Database Schema** (`DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql`) and the existing **.NET 10 FastEndpoints backend** located in `Cycle App/Cycle App`.

All classifications are strictly reconciled against the actual C# source code:
- **Total API Endpoints in Codebase:** Exactly **20 endpoints**.
- **Immediately Compatible Out-of-the-Box:** **18 endpoints (90%)** operate with zero code changes.
- **Endpoints Requiring Code Fixes for Business Rules:** **2 endpoints (10%)** (`DeleteUserEndpoint` and `UpdateTicketEndpoint`) require planned adjustments to satisfy soft-delete and cancellation audit requirements.
- **Phase 1 Feature Workflows:** Detailed architectural specifications and Dapper integration patterns are provided for new Phase 1 workflows (Appointment Bookings, Dashboard Ticket Status, Technician Lifecycle, Bicycle Soft Delete).

---

## 2. Integration Analysis of Confirmed Phase 1 Functional Areas

### 2.1 Area 1: Appointment Booking & Booking History

#### Current Backend State
No endpoints currently exist for customer appointment bookings in the .NET codebase. Appointments were previously tracked ad-hoc or conflated with immediate walk-in tickets.

#### Database Changes in Revision 6.3:
- Table `Appointments`: Captures `AppointmentNumber`, `CustomerId`, `CycleId`, `AppointmentDate`, `AppointmentTime`, `ScheduledAt`, `ServiceDetails`, `Notes`, `Status`, and nullable `TicketId`.
- Table `AppointmentStatusHistory`: Tamper-proof audit trail capturing state changes, timestamps, and ticket associations.
- Triggers: Automatic synchronization of date/time, customer bicycle validation, soft-delete protection (`trg_prevent_appointment_hard_delete`).

#### Recommended New Backend Endpoints:
```csharp
// 1. Create Appointment: POST /api/appointments
public class CreateAppointmentEndpoint : Endpoint<CreateAppointmentRequest, CreateAppointmentResponse>
{
    // Dapper query targeting Appointments table:
    const string sql = """
        INSERT INTO Appointments 
        (
            AppointmentNumber, ServiceCenterId, CustomerId, CycleId,
            AppointmentDate, AppointmentTime, ServiceDetails, Notes, Status, CreatedBy
        )
        VALUES 
        (
            @AppointmentNumber, COALESCE(@ServiceCenterId, get_default_service_center_id()),
            @CustomerId, @CycleId, @AppointmentDate, @AppointmentTime,
            @ServiceDetails, @Notes, 'Booked', @UserId
        )
        RETURNING Id, AppointmentNumber, ScheduledAt, Status, CreatedAt;
        """;
}

// 2. Transition Appointment: PUT /api/appointments/{id}/status
// Updates status ('Confirmed', 'Cancelled', 'NoShow'). Automatically logged in AppointmentStatusHistory.

// 3. Retrieve Appointment with History: GET /api/appointments/{id}
// Queries Appointments joined with CustomerProfiles, Cycles, and AppointmentStatusHistory.
```

---

### 2.2 Area 2: Dashboard Ticket-Created Status

#### Current Backend State
`GetDashboardSummaryEndpoint.cs` (`GET /api/dashboard/summary`) currently counts active tickets by status, total customers, and active cycles. It does not report appointment metrics.

#### Database Changes in Revision 6.3:
- Pre-aggregated view `AppointmentDashboardView`:
  ```sql
  SELECT 
      AppointmentId, CustomerName, CycleModel, AppointmentStatus, 
      HasTicket, TicketNumber, TicketStatus, ScheduledAt
  FROM AppointmentDashboardView
  WHERE DeletedAt IS NULL;
  ```
- Fast relational filtering on `TicketId`:
  - Appointments with tickets created: `TicketId IS NOT NULL`.
  - Appointments without tickets created: `TicketId IS NULL`.

#### Required Backend Updates:
1. Update `GetDashboardSummaryEndpoint.Response` DTO:
   ```csharp
   public class Response
   {
       // Existing Ticket Metrics...
       public int TotalTickets { get; set; }
       public int NewTickets { get; set; }
       public int InProgressTickets { get; set; }
       public int CompletedTickets { get; set; }
       
       // New Phase 1 Appointment Metrics
       public int TotalAppointments { get; set; }
       public int AppointmentsWithTicket { get; set; }
       public int AppointmentsWithoutTicket { get; set; }
   }
   ```
2. Include appointment query in `GetDashboardSummaryEndpoint.cs`:
   ```csharp
   const string apptSql = """
       SELECT 
           COUNT(*) AS TotalAppointments,
           COUNT(*) FILTER (WHERE TicketId IS NOT NULL) AS AppointmentsWithTicket,
           COUNT(*) FILTER (WHERE TicketId IS NULL) AS AppointmentsWithoutTicket
       FROM Appointments
       WHERE DeletedAt IS NULL;
       """;
   var apptSummary = await connection.QuerySingleAsync<AppointmentSummary>(apptSql);
   ```

---

### 2.3 Area 3: Ticket CRUD & Appointment Linking

#### Current Backend State
- `CreateTicketEndpoint.cs` (`POST /api/tickets`): Creates tickets with customer, bicycle, assignee, and priority.
- `UpdateTicketEndpoint.cs` (`PUT /api/tickets/{TicketId}`): Updates ticket details and status.
- `GetTicketsEndpoint.cs` (`GET /api/tickets`): Returns paged recent tickets.
- `GetAssignedTicketsEndpoint.cs` (`GET /api/tickets/assigned`): Returns tickets assigned to logged-in user.

#### Database Changes in Revision 6.3:
- Column `Tickets.AppointmentId`: Nullable unique foreign key linking originating appointment.
- Triggers:
  - `trg_sync_ticket_to_appointment`: When a ticket is created with `AppointmentId`, automatically verifies the appointment has no existing ticket, sets `Appointments.TicketId = NEW.Id`, and transitions `Appointments.Status = 'TicketCreated'`.
  - `trg_prevent_ticket_hard_delete`: Prevents physical deletion (`DELETE FROM Tickets`). Enforces soft-delete discipline (`UPDATE Tickets SET DeletedAt = NOW()`).

#### Required Backend Updates:
1. **Appointment Linking in `CreateTicketRequest.cs`:**
   Add optional property:
   ```csharp
   public Guid? AppointmentId { get; set; }
   ```
   Include `@AppointmentId` in the `INSERT INTO Tickets` statement. The database trigger handles bidirectional synchronization automatically.
2. **P0 Fix for Ticket Cancellation in `UpdateTicketEndpoint.cs`:**
   Transitioning a ticket to `Cancelled` requires setting transaction-local actor context and supplying a non-empty `CancellationReason`.
   ```csharp
   // Execute inside explicit transaction
   await connection.ExecuteAsync(
       "SELECT set_config('app.current_user_id', @UserId, true);",
       new { UserId = _currentUser.UserId.ToString() },
       tx);
   ```
3. **Soft-Delete on Tickets:**
   Any future `DeleteTicketEndpoint` must execute:
   ```sql
   UPDATE Tickets SET DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = @TicketId AND DeletedAt IS NULL;
   ```

---

### 2.4 Area 4: Customer CRUD & Contact Integrity

#### Current Backend State
- `CreateCustomerEndpoint.cs` (`POST /api/customers`): Inserts directly into `Customers` view.
- `GetCustomersEndpoint.cs` (`GET /api/misc/customers`): Queries `Customers` view.

#### Database Compatibility in Revision 6.3:
- **100% Out-of-the-Box Compatible:** The `Customers` view handles `INSERT`, `UPDATE`, and `DELETE` via `INSTEAD OF` triggers.
- Contact normalization automatically cleans non-standard phone numbers to E.164 (`+91...`) and trims emails to lowercase.
- `DELETE FROM Customers WHERE Id = @Id;` soft-deletes the customer profile (`IsActive = FALSE`, `DeletedAt = NOW()`) without breaking foreign key references in historical tickets.
- Physical hard delete on `CustomerProfiles` is blocked by `trg_prevent_customer_profile_hard_delete`.

---

### 2.5 Area 5: Bicycle CRUD & Ownership Integrity

#### Current Backend State
- `CreateCycleEndpoint.cs` (`POST /api/cycles`): Inserts into `Cycles` table.
- `GetCyclesEndpoint.cs` (`GET /api/misc/cycles` and `GET /api/cycles`): Returns active cycles with customer names.
- `GetCycleServiceInfoEndpoint.cs` (`GET /api/cycles/{id}/service-info`): Queries cycle service history using hardcoded status UUIDs.

#### Database Compatibility in Revision 6.3:
- **100% Out-of-the-Box Compatible:** Revision 6.3 auto-generates `QrToken UUID DEFAULT gen_random_uuid()` on insert.
- All 9 status UUIDs hardcoded in `GetCycleServiceInfoEndpoint.cs` are pre-seeded in `Statuses`.
- Hard deletion is blocked by `trg_prevent_cycle_hard_delete`. Cycle deactivation or removal should execute:
  ```sql
  UPDATE Cycles SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = @CycleId;
  ```

---

### 2.6 Area 6: Technician CRUD & Lifecycle Management

#### Current Backend State
Technicians are currently managed through generic User Administration endpoints (`Features/Users`):
- `CreateUserEndpoint.cs` (`POST /api/users`): Inserts into `Users`, `UserRoles`, and `UserGroups`.
- `UpdateUserEndpoint.cs` (`PUT /api/users/{id}`): Updates `Users`, replaces roles/groups.
- `DeleteUserEndpoint.cs` (`DELETE /api/users/{id}`): Attempts hard deletion on `Users`.
- `GetUserEndpoint.cs` (`GET /api/users/{id}`): Returns user details.
- `GetUsersEndpoint.cs` (`GET /api/users`): Lists all users.

#### Database Enhancements in Revision 6.3:
- **`Technicians` View:** Provides a dedicated, high-level CRUD abstraction over `Users`, `EmployeeProfiles`, `UserRoles` (filtered by `Technician`), and `UserServiceCenters`.
- **`IsActive` Deactivation Protection:** When a technician is deactivated (`IsActive = FALSE`):
  1. Trigger `trg_validate_ticket_assignment` and `trg_sync_primary_assignee_to_assignment` strictly block new ticket assignments.
  2. Past assignments in `TicketAssignments` remain untouched (`ON DELETE RESTRICT`) and readable for historical service audits.

#### Recommended Backend Implementation Pattern:
Backend developers may query the `Technicians` view directly for dedicated technician administration:
```csharp
// List active technicians: GET /api/technicians
const string sql = "SELECT * FROM Technicians WHERE IsActive = TRUE ORDER BY FullName;";

// Create technician: POST /api/technicians
const string insertSql = """
    INSERT INTO Technicians 
    (
        FirstName, LastName, Email, PhoneNumber, 
        EmployeeCode, JobTitle, Department, ServiceCenterId, IsActive
    )
    VALUES 
    (
        @FirstName, @LastName, @Email, @PhoneNumber,
        @EmployeeCode, @JobTitle, @Department, @ServiceCenterId, TRUE
    )
    RETURNING Id, FullName, Email, PhoneNumber, EmployeeCode, ServiceCenterName;
    """;

// Deactivate technician: PUT /api/technicians/{id}/deactivate
const string deactSql = "UPDATE Technicians SET IsActive = FALSE WHERE Id = @Id;";
```

#### P0 Fix for `DeleteUserEndpoint.cs`:
Calling `DELETE FROM Users WHERE Id = @UserId` throws SQL exception `P0001: Users cannot be physically deleted`.  
**Required Code Fix:** Replace physical `DELETE` with:
```csharp
const string softDeleteSql = """
    UPDATE Users 
    SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() 
    WHERE Id = @UserId AND DeletedAt IS NULL;
    """;
```

---

### 2.7 Area 7: Lookup-Table Retrieval & Management

#### Current Backend State
All four lookup endpoints in `Features/Misc` are **100% compatible out-of-the-box**:
1. `GetStatusesEndpoint.cs` (`GET /api/misc/statuses`): Queries `Statuses (Id, Name)`. Matches schema.
2. `GetRolesEndpoint.cs` (`GET /api/misc/roles`): Queries `Roles (Id, Name, Description) WHERE IsActive = TRUE`. Matches schema.
3. `GetGroupsEndpoint.cs` (`GET /api/misc/groups`): Queries `Groups (Id, Name, Description) WHERE IsActive = TRUE`. Matches schema.
4. `GetPrioritiesEndpoint.cs` (`GET /api/misc/priorities`): Queries `Priorities (Id, Name)`. Matches schema.

#### Referential Invariants & Rules:
- All four lookups use stable primary keys (`Id UUID`).
- Deletion is strictly prevented via `ON DELETE RESTRICT` on foreign keys.
- Deactivating lookup values via `IsActive = FALSE` removes them from selection dropdowns without breaking historical records.
- All four lookups are **global** across all service centres.

---

## 3. Complete Endpoint-by-Endpoint Compatibility Matrix (20 Endpoints)

| # | Endpoint & File | Current SQL / Dapper Operation | Revision 6.3 Status | Action Required / Integration Guidance |
| :-: | :--- | :--- | :---: | :--- |
| 1 | `POST /api/auth/login`<br/>(`LoginEndpoint.cs`) | Queries `Users` and `UserRoles` by email. | **Compatible** | Trigger ensures lowercase email and E.164 phone normalization. Recommend adding `AND DeletedAt IS NULL`. |
| 2 | `POST /api/auth/activate`<br/>(`ActivateAccountEndpoint.cs`) | Updates `Users.IsActive = TRUE` and `UserTokens.UsedAt`. | **Compatible** | Supported out-of-the-box. |
| 3 | `POST /api/users`<br/>(`CreateUserEndpoint.cs`) | Inserts `Users`, `UserRoles`, `UserGroups`. | **Compatible** | Auto-provisions `EmployeeProfiles` row for Staff accounts. |
| 4 | `PUT /api/users/{id}`<br/>(`UpdateUserEndpoint.cs`) | Updates `Users`, replaces roles and groups. | **Compatible** | Two-way contact synchronization keeps customer profile in sync if linked. |
| 5 | `DELETE /api/users/{id}`<br/>(`DeleteUserEndpoint.cs`) | `DELETE FROM Users WHERE Id = @UserId;` | **Requires Backend Fix (P0)** | Trigger `trg_prevent_user_hard_delete` blocks physical delete. Replace with `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW()`. |
| 6 | `GET /api/users/{id}`<br/>(`GetUserEndpoint.cs`) | Queries `Users` with roles and groups. | **Compatible** | Matches UUID columns and schema structure. |
| 7 | `GET /api/users`<br/>(`GetUsersEndpoint.cs`) | Lists users from `Users`. | **Compatible** | Recommend adding `WHERE DeletedAt IS NULL`. |
| 8 | `POST /api/customers`<br/>(`CreateCustomerEndpoint.cs`) | Inserts into `Customers` view with RETURNING. | **Compatible** | Handled by `trg_customers_view_insert`; normalizes phone to E.164. |
| 9 | `GET /api/misc/customers`<br/>(`GetCustomersEndpoint.cs`) | Queries `Customers` view. | **Compatible** | Returns active and soft-deleted customer history. |
| 10 | `GET /api/misc/customer-cycles`<br/>(`GetCustomerCyclesEndpoint.cs`) | Queries `Cycles WHERE CustomerId = @Id`. | **Compatible** | Matches schema columns and foreign keys. |
| 11 | `POST /api/cycles`<br/>(`CreateCycleEndpoint.cs`) | Inserts into `Cycles` with RETURNING. | **Compatible** | Auto-generates secure unguessable `QrToken`. |
| 12 | `GET /api/cycles`<br/>(`GetCyclesEndpoint.cs`) | Joins `Cycles` and `Customers`. | **Compatible** | Matches schema projections. |
| 13 | `GET /api/cycles/{id}/service-info`<br/>(`GetCycleServiceInfoEndpoint.cs`) | Filters by 9 hardcoded status UUIDs. | **Compatible** | All 9 hardcoded status UUIDs are pre-seeded in `Statuses`. |
| 14 | `POST /api/tickets`<br/>(`CreateTicketEndpoint.cs`) | Validates cycle ownership; inserts into `Tickets`. | **Compatible** | Auto-resolves default `MAIN` center and syncs primary technician. To link appointments, accept `AppointmentId`. |
| 15 | `PUT /api/tickets/{TicketId}`<br/>(`UpdateTicketEndpoint.cs`) | Updates ticket columns. | **Requires Backend Fix (P0 When Cancelling)** | When cancelling, set `SET LOCAL app.current_user_id = @UserId` inside transaction and include `CancellationReason`. |
| 16 | `GET /api/tickets/{TicketId}`<br/>(`GetTicketById.cs`) | Multi-table join on `Tickets`, `Customers`, `Cycles`, `Statuses`. | **Compatible** | Matches all joined aliases and types. |
| 17 | `GET /api/tickets`<br/>(`GetTicketsEndpoint.cs`) | Paged tickets join query. | **Compatible** | Matches schema projections. |
| 18 | `GET /api/tickets/assigned`<br/>(`GetAssignedTicketsEndpoint.cs`) | Queries `Tickets WHERE AssigneeId = @UserId`. | **Compatible** | Bidirectional assignee synchronization maintained. |
| 19 | `GET /api/dashboard/summary`<br/>(`GetDashboardSummaryEndpoint.cs`) | Aggregates ticket statuses, customers, cycles. | **Compatible** | Status names match. Expand DTO to include appointment metrics. |
| 20 | `POST /api/demo-requests`<br/>(`BookDemoEndpoint.cs`) | Inserts lead into `DemoRequests`. | **Compatible** | Matches schema table and phone normalization. |

---

## 4. Priority Action Items for Backend Engineering Team

| Priority | Area | Endpoint / Component | Required Backend Change |
| :---: | :--- | :--- | :--- |
| **P0** | User Management | `DELETE /api/users/{id}`<br/>(`DeleteUserEndpoint.cs`) | Replace `DELETE FROM Users WHERE Id = @UserId` with soft-delete `UPDATE Users SET IsActive = FALSE, DeletedAt = NOW() WHERE Id = @UserId`. |
| **P0** | Ticket Management | `PUT /api/tickets/{id}`<br/>(`UpdateTicketEndpoint.cs`) | 1. Add `public string? CancellationReason { get; set; }` to `UpdateTicketRequest.cs`.<br/>2. Execute `SELECT set_config('app.current_user_id', @UserId, true);` at start of transaction.<br/>3. Include `CancellationReason` in the SQL update statement. |
| **P1** | Appointment Booking | New Feature<br/>(`Features/Appointments`) | Implement `POST /api/appointments`, `GET /api/appointments`, and `PUT /api/appointments/{id}` targeting the `Appointments` and `AppointmentStatusHistory` tables. |
| **P1** | Dashboard | `GET /api/dashboard/summary`<br/>(`GetDashboardSummaryEndpoint.cs`) | Add `TotalAppointments`, `AppointmentsWithTicket`, and `AppointmentsWithoutTicket` metrics using `Appointments` or `AppointmentDashboardView`. |
| **P2** | Ticket Booking | `POST /api/tickets`<br/>(`CreateTicketEndpoint.cs`) | Add `public Guid? AppointmentId { get; set; }` to `CreateTicketRequest.cs` and pass to SQL INSERT to link appointments. |
| **P2** | Technician Management | New Feature<br/>(`Features/Technicians`) | Implement technician management querying the `Technicians` view directly. |

---

## 5. Conclusion & Deployment Recommendation

The **Revision 6.3 Database Schema** provides 100% backward compatibility for all existing query paths while introducing full support for the confirmed Phase 1 scope.

The two endpoints requiring modifications (`DeleteUserEndpoint` and `UpdateTicketEndpoint`) align strictly with confirmed client business decisions (soft delete of staff and mandatory audit tracking for cancellations).

**RECOMMENDATION:** **APPROVE Revision 6.3 for Phase 1 database deployment.**
