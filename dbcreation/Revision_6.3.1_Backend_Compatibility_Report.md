# Cycle Maintenance Platform — Backend Compatibility & Gap Analysis Report
**Document Version:** Revision 6.3.1 (Phase 1 Final — Focused Review Corrections)  
**Date:** November 2026  
**Status:** Complete & Validated  
**Backend Target:** ASP.NET Core 8 Web API / Dapper / AWS ECS / Neon PostgreSQL  

---

## 1. Executive Summary & Purpose

This report provides a strict, transparent audit of backend compatibility between the **Revision 6.3.1 Database Schema** and the existing .NET backend codebase located in `Cycle App/`.

### Critical Boundary Definition
Previous revisions occasionally conflated database schema readiness with backend application readiness. This report strictly distinguishes between:
1. **Database Schema Support:** The tables, views, constraints, indexes, and triggers implemented and verified in PostgreSQL.
2. **Existing Backend Endpoint Support:** The actual controllers and FastEndpoints currently present and functioning in the .NET codebase.
3. **New Backend API Work Required for Phase 1:** The specific C# endpoints, Dapper repositories, commands, validators, and DTOs that must be implemented by the backend engineering team to complete Phase 1.

> [!IMPORTANT]
> **No backend or frontend source code has been altered during this database review task.** All analysis reflects the untouched state of `Cycle App/`. Database CRUD support does **not** imply that backend CRUD endpoints already exist.

---

## 2. Phase 1 Endpoint Inventory & Implementation Matrix

The table below accurately reflects the current status of the backend API across the agreed Phase 1 modules:

| Module | Existing Endpoint Coverage (in Codebase) | Missing Phase 1 Backend Work Required | Database Schema Readiness (Revision 6.3.1) |
|---|---|---|---|
| **Customers** | `POST /api/customers`<br>`GET /api/customers/{id}` | - `PUT /api/customers/{id}` (Update customer details)<br>- `DELETE /api/customers/{id}` (Soft-delete / Deactivate)<br>- `GET /api/customers` (Paginated search/listing) | **100% Ready:** View `Customers` with INSTEAD OF triggers for INSERT, UPDATE, DELETE (soft-delete), plus auto +91 phone normalization. |
| **Bicycles** | `POST /api/bicycles`<br>`GET /api/bicycles/{id}` | - `PUT /api/bicycles/{id}` (Update bicycle details)<br>- `DELETE /api/bicycles/{id}` (Soft-delete / Deactivate)<br>- `GET /api/bicycles` (Customer bicycle listing/search) | **100% Ready:** Table `Cycles` with soft-delete triggers, auto QrToken generation, unique uppercase serial numbers, and `CycleOwnershipHistory`. |
| **Tickets** | `POST /api/tickets`<br>`GET /api/tickets/{id}`<br>`PUT /api/tickets/{id}` | - `DELETE /api/tickets/{id}` (Soft-delete ticket)<br>- `GET /api/tickets` (Centre ticket listing/queue)<br>- Appointment-to-Ticket linking validation in `POST /api/tickets` | **100% Ready:** Table `Tickets` with soft-delete discipline, bidirectional appointment linking, lead technician sync, and immutable `TicketStatusHistory`. |
| **Appointments** | **No existing appointment endpoints identified** | - `POST /api/appointments` (Book appointment)<br>- `GET /api/appointments/{id}` (Get details)<br>- `PUT /api/appointments/{id}` (Reschedule date/time/notes)<br>- `GET /api/appointments` (Filter by center/date)<br>- `GET /api/appointments/{id}/history` (Audit log)<br>- `POST /api/appointments/{id}/create-ticket` (Convert to ticket)<br>- `GET /api/dashboard/appointments` (Summary metrics) | **100% Ready:** Table `Appointments`, `AppointmentStatusHistory`, `AppointmentDashboardView`, and timezone-aware synchronization trigger `trg_appointments_sync_datetime`. |
| **Technicians** | **New endpoints required**<br>*(Only generic `Users` authentication endpoints currently exist)* | - `POST /api/technicians` (Create technician profile)<br>- `GET /api/technicians/{id}` (Get details)<br>- `GET /api/technicians` (List/search active technicians)<br>- `PUT /api/technicians/{id}` (Update profile/specialization)<br>- `PUT /api/technicians/{id}/status` (Activate/Deactivate) | **100% Ready:** Updatable view `Technicians` with INSTEAD OF triggers auto-managing `Users`, `EmployeeProfiles`, `UserRoles`, and `UserServiceCenters`. Prevents inactive assignments. |
| **Lookup Tables** | Seeded in database; backend references status constants | - Standardized lookup caching service in backend | **100% Ready:** Centrally managed `Statuses`, `Roles`, `Groups`, `Priorities` with ON DELETE RESTRICT and stable UUIDs. |

---

## 3. Deep Dive: Phase 1 Module Implementation Specifications

### 3.1. Customers Module

#### Existing Coverage
- `POST /api/customers`: Inserts customer record.
- `GET /api/customers/{id}`: Retrieves customer details by ID.

#### Missing Phase 1 Work Required
1. **`PUT /api/customers/{id}` (Update Customer):**
   - Must allow updating `Name`, `Address`, and `Email`.
   - Should target the `Customers` view directly via Dapper:
     ```sql
     UPDATE Customers 
     SET Name = @Name, Address = @Address, Email = @Email, UpdatedAt = NOW()
     WHERE Id = @Id;
     ```
2. **`DELETE /api/customers/{id}` (Soft-Delete Customer):**
   - Must execute `DELETE FROM Customers WHERE Id = @Id;`.
   - The database INSTEAD OF trigger intercepts this and safely sets `IsActive = FALSE` and `DeletedAt = NOW()`. Hard deletion is blocked.
3. **`GET /api/customers` (Search/List Customers):**
   - Support query parameters: `search` (matches name or normalized phone), `page`, and `pageSize`.
   - Query:
     ```sql
     SELECT Id, Name, PhoneNumber, Email, Address, CreatedAt
     FROM Customers
     WHERE (@Search IS NULL OR Name ILIKE '%' || @Search || '%' OR PhoneNumber LIKE '%' || @Search || '%')
     ORDER BY CreatedAt DESC
     LIMIT @PageSize OFFSET @Offset;
     ```

---

### 3.2. Bicycles Module

#### Existing Coverage
- `POST /api/bicycles`: Creates a bicycle associated with a customer.
- `GET /api/bicycles/{id}`: Retrieves bicycle details.

#### Missing Phase 1 Work Required
1. **`PUT /api/bicycles/{id}` (Update Bicycle):**
   - Update metadata: `Brand`, `Model`, `BicycleType`, `Colour`, `Notes`.
   - Must not permit changing `SerialNumber` if already set without managerial authorization.
2. **`DELETE /api/bicycles/{id}` (Soft-Delete Bicycle):**
   - Execute:
     ```sql
     UPDATE Cycles 
     SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() 
     WHERE Id = @Id;
     ```
   - Attempting a direct `DELETE FROM Cycles` is blocked by database trigger `trg_prevent_cycle_hard_delete`.
3. **`GET /api/customers/{customerId}/bicycles` (List Customer Bicycles):**
   - Query active bikes:
     ```sql
     SELECT Id, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, QrToken
     FROM Cycles
     WHERE CustomerId = @CustomerId AND IsActive = TRUE AND DeletedAt IS NULL
     ORDER BY CreatedAt DESC;
     ```

---

### 3.3. Tickets Module

#### Existing Coverage
- `POST /api/tickets`: Creates a service ticket.
- `GET /api/tickets/{id}`: Retrieves ticket details.
- `PUT /api/tickets/{id}`: Updates ticket status and assignments.

#### Missing Phase 1 Work Required
1. **Appointment-to-Ticket Linking in `POST /api/tickets`:**
   - When a ticket is created from an appointment, `AppointmentId` must be passed in the request payload.
   - Dapper insert statement:
     ```sql
     INSERT INTO Tickets (
         AppointmentId, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId,
         AssigneeId, ContactPhone, CreatedBy, Description
     )
     VALUES (
         @AppointmentId, @ServiceCenterId, @CustomerId, @CycleId, @StatusId, @PriorityId,
         @AssigneeId, @ContactPhone, @CreatedByUserId, @Description
     )
     RETURNING Id, TicketNumber;
     ```
   - **Database Automation:** Upon ticket insertion, `trg_sync_ticket_to_appointment` automatically:
     - Sets `Appointments.TicketId = NEW.Id`.
     - Transitions `Appointments.Status = 'TicketCreated'`.
     - Logs the transition in `AppointmentStatusHistory`.
2. **Duplicate Ticket Prevention & Concurrency Handling:**
   - The database enforces `CONSTRAINT uq_tickets_appointment UNIQUE (AppointmentId)`.
   - If two technicians concurrently attempt to create a ticket for the same appointment, one will succeed and the other will receive a PostgreSQL exception with SQLSTATE `23505` (`UniqueViolation`).
   - The backend controller must catch `PostgresException` where `SqlState == PostgresErrorCodes.UniqueViolation` and return an HTTP `409 Conflict` with message: `"A service ticket has already been created for this appointment."`
3. **`DELETE /api/tickets/{id}` (Soft-Delete Ticket):**
   - Direct `DELETE FROM Tickets` is blocked by database trigger `trg_prevent_ticket_hard_delete`.
   - The backend soft-delete endpoint must execute:
     ```sql
     UPDATE Tickets 
     SET DeletedAt = NOW(), UpdatedAt = NOW() 
     WHERE Id = @Id;
     ```

---

### 3.4. Appointments Module (Brand New API Required)

Because no appointment endpoints exist in the codebase today, the backend team must build the following controller and handlers:

#### Endpoints Required
1. **`POST /api/appointments` (Book Appointment):**
   - **Request Payload:**
     ```json
     {
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "customerId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "cycleId": "3fa85f64-5717-4562-b3fc-2c963f66afa6", // Nullable
       "appointmentDate": "2026-11-25",
       "appointmentTime": "10:30:00",
       "serviceDetails": "Periodic maintenance overhaul",
       "notes": "Customer requested chain check"
     }
     ```
   - **Database Synchronization:** The database trigger automatically derives `ScheduledAt` using the service centre's timezone (`ServiceCenters.TimeZone`).
2. **`GET /api/appointments/{id}` (Get Appointment Details):**
   - Queries `AppointmentDashboardView` to return full appointment, bicycle, customer, and ticket status details in a single efficient query.
3. **`PUT /api/appointments/{id}` (Reschedule Appointment):**
   - Allows updating `AppointmentDate`, `AppointmentTime`, `ServiceDetails`, or `Notes`.
   - The database trigger automatically resynchronizes `ScheduledAt` without producing stale timestamps.
4. **`GET /api/appointments/{id}/history` (Status History Audit Log):**
   - Queries `AppointmentStatusHistory` ordered by `ChangedAt ASC` to return an immutable audit trail of who changed the appointment status and when.
5. **`GET /api/dashboard/appointments` (Dashboard Analytics):**
   - High-performance aggregation queries:
     ```sql
     SELECT 
         COUNT(*) AS TotalAppointments,
         COUNT(TicketId) AS AppointmentsWithTickets,
         COUNT(*) - COUNT(TicketId) AS AppointmentsWithoutTickets
     FROM Appointments
     WHERE DeletedAt IS NULL 
       AND (@ServiceCenterId IS NULL OR ServiceCenterId = @ServiceCenterId);
     ```

---

### 3.5. Technicians Module (Brand New API Required)

Currently, the backend codebase only has generic user authentication endpoints. Technicians must be managed as dedicated domain entities.

#### Updatable View Architecture
The database provides the `Technicians` view. Backend developers do **NOT** need to write multi-table orchestrations across `Users`, `EmployeeProfiles`, `UserRoles`, and `UserServiceCenters`. Inserting, updating, or deleting on `Technicians` automatically handles all underlying tables via INSTEAD OF triggers.

#### Endpoints Required
1. **`POST /api/technicians` (Create Technician):**
   - Executes:
     ```sql
     INSERT INTO Technicians (
         FirstName, LastName, Email, PhoneNumber, EmployeeCode, JobTitle, Department, ServiceCenterId, IsActive
     )
     VALUES (
         @FirstName, @LastName, @Email, @PhoneNumber, @EmployeeCode, @JobTitle, @Department, @ServiceCenterId, TRUE
     )
     RETURNING Id, FullName, Email, PhoneNumber, EmployeeCode, JobTitle, ServiceCenterName, IsActive;
     ```
2. **`GET /api/technicians/{id}`:**
   - Selects directly from `Technicians WHERE Id = @Id;`.
3. **`GET /api/technicians` (List Active Technicians):**
   - Endpoint for ticket assignment dropdowns:
     ```sql
     SELECT Id, FullName, EmployeeCode, JobTitle, ServiceCenterId, ServiceCenterName
     FROM Technicians
     WHERE IsActive = TRUE
       AND (@ServiceCenterId IS NULL OR ServiceCenterId = @ServiceCenterId)
     ORDER BY FullName ASC;
     ```
4. **`PUT /api/technicians/{id}/status` (Activate / Deactivate):**
   - Setting `IsActive = FALSE` deactivates the technician.
   - **Enforcement:** The database trigger `trg_prevent_inactive_technician_assignment` strictly prevents assigning inactive technicians to any new tickets (`RaiseException`).
   - **Historical Preservation:** Deactivating a technician does **NOT** cascade or delete past assignments; `TicketAssignments` retains all historical records for performance and audit metrics.

---

## 4. Timezone Contract & Best Practices for .NET Developers

### Core Principles
1. **Database Storage:** `Appointments.ScheduledAt` is stored as `TIMESTAMPTZ` (UTC).
2. **Local Operating Hours:** `Appointments.AppointmentDate` (`DATE`) and `Appointments.AppointmentTime` (`TIME`) represent the workshop's local operating hours in the centre's configured timezone (`ServiceCenters.TimeZone`, default: `'Asia/Kolkata'`).
3. **C# Timezone Conversion:**
   When passing timestamps from C# to PostgreSQL, use `DateTimeOffset` or NodaTime:
   ```csharp
   // Recommended C# DTO pattern
   public record BookAppointmentRequest(
       Guid ServiceCenterId,
       Guid CustomerId,
       Guid? CycleId,
       DateOnly AppointmentDate,
       TimeOnly AppointmentTime,
       string? ServiceDetails,
       string? Notes
   );
   ```
   If supplying `scheduledAt` directly as a UTC timestamp:
   ```csharp
   var scheduledAtUtc = DateTimeOffset.UtcNow.AddDays(2);
   // PostgreSQL trigger will automatically derive AppointmentDate and AppointmentTime
   // in the service centre's local timezone.
   ```

---

## 5. Security & Role-Based Authorization Requirements

All newly required Phase 1 backend endpoints must enforce role-based access control (RBAC) in accordance with the security architecture:

| Endpoint | Permitted Roles | Authorization Policy |
|---|---|---|
| `POST /api/appointments` | Customer, Employee, Admin | Authenticated customer books own appointment; Staff books for customer |
| `PUT /api/appointments/{id}` | Customer, Employee, Admin | Customer can reschedule own appointment; Staff can update any |
| `POST /api/appointments/{id}/create-ticket` | Employee, Technician, Admin | Staff converts appointment into active workshop ticket |
| `GET /api/technicians` | Employee, Technician, Admin | Staff view available assignees |
| `POST /api/technicians` | Admin | Only System Admin can provision new technicians |
| `PUT /api/technicians/{id}/status` | Admin | Only System Admin can activate/deactivate technicians |
| `DELETE /api/tickets/{id}` | Admin | Managerial override required to soft-delete service tickets |

---

## 6. Implementation Action Plan for Backend Team

1. **Sprint 1: Complete Existing CRUD Gaps**
   - Implement `PUT /api/customers/{id}` and `DELETE /api/customers/{id}`.
   - Implement `PUT /api/bicycles/{id}` and `DELETE /api/bicycles/{id}`.
   - Implement `DELETE /api/tickets/{id}`.
2. **Sprint 2: Appointments API & Ticket Linking**
   - Create `Features/Appointments/` with Create, Get, Update, History, and Dashboard endpoints.
   - Update `POST /api/tickets` to accept `AppointmentId` and handle `409 Conflict` on unique violation.
3. **Sprint 3: Technicians Management API**
   - Create `Features/Technicians/` binding to the `Technicians` database view.
   - Implement active technician listing filter for ticket assignment UI.
