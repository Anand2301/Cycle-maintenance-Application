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

The table below reflects the status of the backend API across all Phase 1 modules, strictly distinguishing existing endpoints from pending implementations:

| Module | Existing Endpoint Coverage (in Codebase) | Missing Phase 1 Backend Work Required | Database Schema Readiness (Revision 6.3.1) |
|---|---|---|---|
| **Customers** | `POST /api/customers`<br>`GET /api/customers/{id}` | - `PUT /api/customers/{id}` (Update customer details)<br>- `DELETE /api/customers/{id}` (Soft-delete / Deactivate)<br>- `GET /api/customers` (Paginated search/listing) | **100% Ready:** View `Customers` with INSTEAD OF triggers for INSERT, UPDATE, DELETE (soft-delete), plus auto +91 phone normalization. |
| **Bicycles** | `POST /api/bicycles`<br>`GET /api/bicycles/{id}` | - `PUT /api/bicycles/{id}` (Update bicycle details)<br>- `DELETE /api/bicycles/{id}` (Soft-delete / Deactivate)<br>- `GET /api/bicycles` (Harmonized: Customer bicycle listing & search) | **100% Ready:** Table `Cycles` with soft-delete triggers, auto QrToken generation, unique uppercase serial numbers, and `CycleOwnershipHistory`. |
| **Tickets** | `POST /api/tickets`<br>`GET /api/tickets/{id}`<br>`PUT /api/tickets/{id}` | - `DELETE /api/tickets/{id}` (Soft-delete ticket)<br>- `GET /api/tickets` (Centre ticket listing/queue)<br>- Appointment-to-Ticket linking validation in `POST /api/tickets` | **100% Ready:** Table `Tickets` with soft-delete discipline, bidirectional appointment linking, lead technician sync, and immutable `TicketStatusHistory`. |
| **Appointments** | **No existing appointment endpoints identified** | - `POST /api/appointments` (Book appointment)<br>- `GET /api/appointments/{id}` (Get details)<br>- `GET /api/appointments` (Harmonized: Filter by center/date/status)<br>- `PUT /api/appointments/{id}` (Reschedule date/time/notes)<br>- `GET /api/appointments/{id}/history` (Audit log)<br>- `POST /api/appointments/{id}/create-ticket` (Convert to ticket)<br>- `GET /api/dashboard/appointments` (Summary metrics) | **100% Ready:** Table `Appointments`, `AppointmentStatusHistory`, `AppointmentDashboardView`, and timezone-aware synchronization trigger `trg_appointments_sync_datetime`. |
| **Technicians** | **New endpoints required**<br>*(Only generic `Users` authentication endpoints currently exist)* | - `POST /api/technicians` (Create technician profile)<br>- `GET /api/technicians/{id}` (Get details)<br>- `GET /api/technicians` (List/search active technicians)<br>- `PUT /api/technicians/{id}` (Harmonized: Update profile/specialization)<br>- `PUT /api/technicians/{id}/status` (Activate/Deactivate) | **100% Ready:** Updatable view `Technicians` with INSTEAD OF triggers auto-managing `Users`, `EmployeeProfiles`, `UserRoles`, and `UserServiceCenters`. Prevents inactive assignments. |
| **Lookup Tables** | Seeded in database; backend references status constants | - Standardized lookup caching service in backend | **100% Ready:** Centrally managed `Statuses`, `Roles`, `Groups`, `Priorities` with ON DELETE RESTRICT and stable UUIDs. |

---

## 3. Deep Dive: Phase 1 Module Implementation Specifications

### 3.1. Customers Module

#### Existing Coverage
- `POST /api/customers`: Inserts customer record via `CreateCustomerEndpoint.cs`.
- `GET /api/customers/{id}`: Retrieves customer details by ID.

#### Missing Phase 1 Work Required
1. **`PUT /api/customers/{id}` (Update Customer):**
   - **Method:** `PUT`
   - **Route:** `/api/customers/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "name": "Aarav K. Patel",
       "email": "aarav.patel@example.com",
       "address": "45 MG Road, Indiranagar, Bengaluru"
     }
     ```
   - **Response:** `200 OK` with updated customer DTO.
   - **Authorization:** Customer (self), Employee, Admin.
   - **Validation:** Valid UUID for `id`, `name` non-empty (max 200), valid `email` format (max 255).
   - **Expected Behaviour:** Direct Dapper update against `Customers` view:
     ```sql
     UPDATE Customers 
     SET Name = @Name, Address = @Address, Email = @Email, UpdatedAt = NOW()
     WHERE Id = @Id;
     ```

2. **`DELETE /api/customers/{id}` (Soft-Delete Customer):**
   - **Method:** `DELETE`
   - **Route:** `/api/customers/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Response:** `204 No Content`.
   - **Authorization:** Admin only.
   - **Validation:** Valid UUID format.
   - **Expected Behaviour:** Executes `DELETE FROM Customers WHERE Id = @Id;`. Database trigger intercepts and sets `IsActive = FALSE`, `DeletedAt = NOW()`. Hard deletion is strictly blocked.

3. **`GET /api/customers` (Search/List Customers):**
   - **Method:** `GET`
   - **Route:** `/api/customers`
   - **Parameters (Query):**
     - `search` (string, optional): Matches customer name or normalized phone number.
     - `page` (int, default 1, min 1).
     - `pageSize` (int, default 20, min 1, max 100).
   - **Response:** `200 OK` with paginated items and total count.
   - **Authorization:** Employee, Technician, Admin.
   - **Validation:** `page` >= 1, `pageSize` between 1 and 100.
   - **Expected Behaviour:**
     ```sql
     SELECT Id, Name, PhoneNumber, Email, Address, CreatedAt
     FROM Customers
     WHERE (@Search IS NULL OR Name ILIKE '%' || @Search || '%' OR PhoneNumber LIKE '%' || @Search || '%')
     ORDER BY CreatedAt DESC
     LIMIT @PageSize OFFSET @Offset;
     ```

---

### 3.2. Bicycles Module (Harmonized Route Specification)

#### Existing Coverage
- `POST /api/bicycles`: Creates a bicycle associated with a customer.
- `GET /api/bicycles/{id}`: Retrieves bicycle details by ID.

#### Missing Phase 1 Work Required
1. **`PUT /api/bicycles/{id}` (Update Bicycle):**
   - **Method:** `PUT`
   - **Route:** `/api/bicycles/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "brand": "Trek",
       "model": "Domane AL 2 Disc",
       "bicycleType": "Road",
       "colour": "Deep Metallic Blue",
       "notes": "Upgraded Continental GP5000 tires"
     }
     ```
   - **Response:** `200 OK` with updated bicycle record.
   - **Authorization:** Customer (owner), Employee, Admin.
   - **Validation:** Valid UUID format, `brand` non-empty (max 100), `model` non-empty (max 100). Changing `SerialNumber` requires managerial authorization.
   - **Expected Behaviour:**
     ```sql
     UPDATE Cycles
     SET Brand = @Brand, Model = @Model, BicycleType = @BicycleType,
         Colour = @Colour, Notes = @Notes, UpdatedAt = NOW()
     WHERE Id = @Id;
     ```

2. **`DELETE /api/bicycles/{id}` (Soft-Delete Bicycle):**
   - **Method:** `DELETE`
   - **Route:** `/api/bicycles/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Response:** `204 No Content`.
   - **Authorization:** Admin, Employee.
   - **Validation:** Valid UUID format.
   - **Expected Behaviour:** Executes soft-delete:
     ```sql
     UPDATE Cycles 
     SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() 
     WHERE Id = @Id;
     ```
     Direct `DELETE FROM Cycles` is blocked by database trigger `trg_prevent_cycle_hard_delete`.

3. **`GET /api/bicycles` (Harmonized Bicycle Listing & Search):**
   - **Method:** `GET`
   - **Route:** `/api/bicycles` *(Harmonized across matrix, specifications, and action plan)*
   - **Parameters (Query):**
     - `customerId` (UUID, optional): Filter bicycles owned by a specific customer.
     - `search` (string, optional): Search by Brand, Model, or SerialNumber.
     - `page` (int, default 1, min 1).
     - `pageSize` (int, default 20, min 1, max 100).
   - **Response:** `200 OK` with paginated array of bicycle objects including customer metadata:
     ```json
     {
       "items": [
         {
           "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "customerId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "customerName": "Aarav Patel",
           "brand": "Trek",
           "model": "Domane AL 2",
           "bicycleType": "Road",
           "serialNumber": "WTU1234567X",
           "colour": "Deep Metallic Blue",
           "purchaseDate": "2025-06-15",
           "qrToken": "7b8e1a2c-3d4e-5f6a-7b8c-9d0e1f2a3b4c",
           "createdAt": "2026-11-23T10:00:00Z"
         }
       ],
       "page": 1,
       "pageSize": 20,
       "totalCount": 1
     }
     ```
   - **Authorization:** Customer (filtered to own bicycles), Employee, Technician, Admin.
   - **Validation:** Valid UUID format for `customerId` if supplied, `page` >= 1, `pageSize` between 1 and 100.
   - **Expected Behaviour:** Queries active cycles joined with customer details:
     ```sql
     SELECT cy.Id, cy.CustomerId, cu.Name AS CustomerName, cy.Brand, cy.Model,
            cy.BicycleType, cy.SerialNumber, cy.Colour, cy.PurchaseDate, cy.QrToken, cy.CreatedAt
     FROM Cycles cy
     INNER JOIN Customers cu ON cu.Id = cy.CustomerId
     WHERE cy.IsActive = TRUE AND cy.DeletedAt IS NULL
       AND (@CustomerId IS NULL OR cy.CustomerId = @CustomerId)
       AND (@Search IS NULL OR cy.Brand ILIKE '%' || @Search || '%' OR cy.Model ILIKE '%' || @Search || '%' OR cy.SerialNumber ILIKE '%' || @Search || '%')
     ORDER BY cy.CreatedAt DESC
     LIMIT @PageSize OFFSET @Offset;
     ```

---

### 3.3. Tickets Module

#### Existing Coverage
- `POST /api/tickets`: Creates a service ticket.
- `GET /api/tickets/{id}`: Retrieves ticket details.
- `PUT /api/tickets/{id}`: Updates ticket status and assignments.

#### Missing Phase 1 Work Required
1. **Appointment-to-Ticket Linking in `POST /api/tickets`:**
   - When a ticket is generated from an appointment, `AppointmentId` must be passed in request body:
     ```json
     {
       "appointmentId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "customerId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "cycleId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "statusId": "056cddda-c5fe-423d-82ef-8283b00ecaea",
       "priorityId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "assigneeId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "contactPhone": "+919845012345",
       "description": "Comprehensive overhaul initiated from booking"
     }
     ```
   - **Database Automation:** Upon insertion, `trg_sync_ticket_to_appointment` automatically:
     - Sets `Appointments.TicketId = NEW.Id`.
     - Transitions `Appointments.Status = 'TicketCreated'`.
     - Logs transition in `AppointmentStatusHistory`.
2. **Duplicate Ticket Prevention & Concurrency Handling:**
   - Enforced by database constraint `CONSTRAINT uq_tickets_appointment UNIQUE (AppointmentId)`.
   - Backend controller must catch `PostgresException` with `SqlState == "23505"` and return `HTTP 409 Conflict` with JSON:
     ```json
     {
       "error": "Conflict",
       "message": "A service ticket has already been created for this appointment."
     }
     ```
3. **`DELETE /api/tickets/{id}` (Soft-Delete Ticket):**
   - Direct `DELETE FROM Tickets` is blocked by database trigger `trg_prevent_ticket_hard_delete`.
   - Backend endpoint must execute:
     ```sql
     UPDATE Tickets SET DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = @Id;
     ```

---

### 3.4. Appointments Module (Brand New API Required)

Because no appointment endpoints exist in the codebase today, the backend team must build the full appointment feature set.

#### Endpoints Required
1. **`POST /api/appointments` (Book Appointment):**
   - **Method:** `POST`
   - **Route:** `/api/appointments`
   - **Request Body (JSON):**
     ```json
     {
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "customerId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "cycleId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "appointmentDate": "2026-11-25",
       "appointmentTime": "10:30:00",
       "serviceDetails": "Periodic maintenance overhaul",
       "notes": "Customer requested chain check"
     }
     ```
   - **Response:** `201 Created` with full appointment object including derived `scheduledAt`.
   - **Authorization:** Customer (self), Employee, Admin.
   - **Database Synchronization:** `trg_appointments_sync_datetime` derives `ScheduledAt` using `ServiceCenters.TimeZone`.

2. **`GET /api/appointments/{id}` (Get Appointment Details):**
   - **Method:** `GET`
   - **Route:** `/api/appointments/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Response:** `200 OK` with full projected dashboard view object.
   - **Authorization:** Customer (self), Employee, Technician, Admin.
   - **Expected Behaviour:** Queries `AppointmentDashboardView` by primary key `AppointmentId`:
     ```sql
     SELECT 
         AppointmentId AS Id,
         AppointmentNumber,
         ServiceCenterId,
         ServiceCenterName,
         ServiceCenterCode,
         ServiceCenterTimeZone,
         CustomerId,
         CustomerName,
         CustomerPhone,
         CustomerEmail,
         CycleId,
         CycleBrand,
         CycleModel,
         CycleSerialNumber,
         ScheduledAt,
         AppointmentDate,
         AppointmentTime,
         ServiceDetails,
         Notes,
         AppointmentStatus AS Status,
         TicketId,
         HasTicket,
         TicketNumber,
         TicketStatus,
         CreatedAt,
         UpdatedAt
     FROM AppointmentDashboardView
     WHERE AppointmentId = @Id;
     ```

3. **`GET /api/appointments` (Harmonized Appointment Listing & Filtering):**
   - **Method:** `GET`
   - **Route:** `/api/appointments` *(Harmonized across matrix, specifications, and action plan)*
   - **Parameters (Query):**
     - `serviceCenterId` (UUID, optional): Filter by service centre.
     - `date` (Date `YYYY-MM-DD`, optional): Filter by local appointment date.
     - `status` (string, optional): Filter by status (`'Booked'`, `'Confirmed'`, `'TicketCreated'`, `'Cancelled'`).
     - `hasTicket` (bool, optional): Filter appointments with/without ticket.
     - `page` (int, default 1, min 1).
     - `pageSize` (int, default 20, min 1, max 100).
   - **Response:** `200 OK` with paginated list:
     ```json
     {
       "items": [
         {
           "id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "serviceCenterName": "Freewheel Central Workshop",
           "serviceCenterTimeZone": "Asia/Kolkata",
           "customerId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "customerName": "Aarav Patel",
           "customerPhone": "+919845012345",
           "cycleId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
           "cycleBrand": "Trek",
           "cycleModel": "Domane AL 2",
           "scheduledAt": "2026-11-25T05:00:00Z",
           "appointmentDate": "2026-11-25",
           "appointmentTime": "10:30:00",
           "status": "Booked",
           "ticketId": null,
           "serviceDetails": "Periodic maintenance overhaul",
           "createdAt": "2026-11-23T10:00:00Z"
         }
       ],
       "page": 1,
       "pageSize": 20,
       "totalCount": 1
     }
     ```
   - **Authorization:** Customer (sees own appointments), Employee, Technician, Admin.
   - **Expected Behaviour:** Queries `AppointmentDashboardView` using exact view column names and aliases:
     ```sql
     SELECT 
         AppointmentId AS Id,
         AppointmentNumber,
         ServiceCenterId,
         ServiceCenterName,
         ServiceCenterCode,
         ServiceCenterTimeZone,
         CustomerId,
         CustomerName,
         CustomerPhone,
         CustomerEmail,
         CycleId,
         CycleBrand,
         CycleModel,
         CycleSerialNumber,
         ScheduledAt,
         AppointmentDate,
         AppointmentTime,
         ServiceDetails,
         Notes,
         AppointmentStatus AS Status,
         TicketId,
         HasTicket,
         TicketNumber,
         TicketStatus,
         CreatedAt,
         UpdatedAt
     FROM AppointmentDashboardView
     WHERE (@ServiceCenterId IS NULL OR ServiceCenterId = @ServiceCenterId)
       AND (@Date IS NULL OR AppointmentDate = @Date)
       AND (@Status IS NULL OR AppointmentStatus = @Status)
       AND (@HasTicket IS NULL OR HasTicket = @HasTicket)
     ORDER BY ScheduledAt ASC
     LIMIT @PageSize OFFSET @Offset;
     ```

   > [!NOTE]
   > **Column Alignment with `AppointmentDashboardView` DDL:**
   > In the underlying database view `AppointmentDashboardView`, the appointment identifier is defined as `AppointmentId` (not `Id`) and appointment lifecycle status is defined as `AppointmentStatus` (not `Status`). This distinguishes them from linked ticket identifiers (`TicketId`, `TicketNumber`, `TicketStatus`). When querying the view for C# Dapper endpoints, use explicit aliases (`AppointmentId AS Id`, `AppointmentStatus AS Status`) in the `SELECT` projection, and filter on the view's actual column names (`AppointmentStatus`, `HasTicket`) in the `WHERE` clause.

4. **`PUT /api/appointments/{id}` (Reschedule Appointment):**
   - **Method:** `PUT`
   - **Route:** `/api/appointments/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "appointmentDate": "2026-11-26",
       "appointmentTime": "14:30:00",
       "serviceDetails": "Updated overhaul details",
       "notes": "Rescheduled per customer request"
     }
     ```
   - **Response:** `200 OK` with updated appointment and resynchronized `ScheduledAt`.
   - **Authorization:** Customer (self), Employee, Admin.
   - **Database Synchronization:** `trg_appointments_sync_datetime` recomputes `ScheduledAt` automatically without producing stale values.

5. **`GET /api/appointments/{id}/history` (Status History Audit Log):**
   - **Method:** `GET`
   - **Route:** `/api/appointments/{id}/history`
   - **Parameters:** `id` (UUID, path, required).
   - **Response:** `200 OK` with array of audit events from `AppointmentStatusHistory` ordered by `ChangedAt ASC`.
   - **Authorization:** Employee, Technician, Admin.

6. **`POST /api/appointments/{id}/create-ticket` (Convert Appointment to Ticket):**
   - **Method:** `POST`
   - **Route:** `/api/appointments/{id}/create-ticket`
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "priorityId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "assigneeId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "description": "Standard workshop overhaul"
     }
     ```
   - **Response:** `201 Created` with created ticket details.
   - **Authorization:** Employee, Technician, Admin.

7. **`GET /api/dashboard/appointments` (Dashboard Analytics):**
   - **Method:** `GET`
   - **Route:** `/api/dashboard/appointments`
   - **Parameters (Query):** `serviceCenterId` (UUID, optional).
   - **Response:** `200 OK` with total active appointments, appointments with tickets, and appointments without tickets:
     ```json
     {
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
       "totalAppointments": 4,
       "appointmentsWithTickets": 2,
       "appointmentsWithoutTickets": 2
     }
     ```
   - **Authorization:** Employee, Technician, Admin.
   - **Expected Behaviour:** Aggregates directly from `AppointmentDashboardView` (or `Appointments` table):
     ```sql
     SELECT 
         COUNT(*) AS TotalAppointments,
         COUNT(*) FILTER (WHERE HasTicket = TRUE) AS AppointmentsWithTickets,
         COUNT(*) FILTER (WHERE HasTicket = FALSE) AS AppointmentsWithoutTickets
     FROM AppointmentDashboardView
     WHERE (@ServiceCenterId IS NULL OR ServiceCenterId = @ServiceCenterId);
     ```
     *(Because `AppointmentDashboardView` excludes soft-deleted rows (`WHERE DeletedAt IS NULL`), `TotalAppointments = AppointmentsWithTickets + AppointmentsWithoutTickets` is guaranteed).*

---

### 3.5. Technicians Module (Brand New API Required)

Currently, the backend codebase only contains generic user authentication endpoints. Technicians must be managed via dedicated domain endpoints binding directly to the updatable `Technicians` view.

#### Updatable View Architecture
The `Technicians` view handles insertions, updates, and soft-deletes via `INSTEAD OF` triggers, automatically managing underlying rows in `Users`, `EmployeeProfiles`, `UserRoles`, and `UserServiceCenters`.

#### Endpoints Required
1. **`POST /api/technicians` (Create Technician Profile):**
   - **Method:** `POST`
   - **Route:** `/api/technicians`
   - **Request Body (JSON):**
     ```json
     {
       "firstName": "Mahesh",
       "lastName": "Gowda",
       "email": "mahesh.gowda@freewheel.app",
       "phoneNumber": "+91 97410 55555",
       "employeeCode": "TECH-001",
       "jobTitle": "Lead Bicycle Mechanic",
       "department": "Workshop Service",
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6"
     }
     ```
   - **Response:** `201 Created` with created technician profile.
   - **Authorization:** Admin only.
   - **Expected Behaviour:** Direct insert on `Technicians` view; INSTEAD OF trigger provisions `Users` (Staff), `UserRoles` (Technician), `EmployeeProfiles`, and `UserServiceCenters`.

2. **`GET /api/technicians/{id}` (Get Technician Details):**
   - **Method:** `GET`
   - **Route:** `/api/technicians/{id}`
   - **Parameters:** `id` (UUID, path, required).
   - **Response:** `200 OK` with technician details.
   - **Authorization:** Employee, Technician, Admin.

3. **`GET /api/technicians` (List Active Technicians):**
   - **Method:** `GET`
   - **Route:** `/api/technicians`
   - **Parameters (Query):**
     - `serviceCenterId` (UUID, optional): Filter by workshop centre.
     - `search` (string, optional): Filter by name or employee code.
   - **Response:** `200 OK` with active technician list for assignment dropdowns.
   - **Authorization:** Employee, Technician, Admin.

4. **`PUT /api/technicians/{id}` (Harmonized: Update Technician Profile & Specialization):**
   - **Method:** `PUT`
   - **Route:** `/api/technicians/{id}` *(Harmonized across matrix, specifications, and action plan)*
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "firstName": "Mahesh",
       "lastName": "Gowda",
       "email": "mahesh.gowda@freewheel.app",
       "phoneNumber": "+91 97410 99999",
       "jobTitle": "Senior Diagnostic Specialist",
       "department": "Advanced Diagnostics",
       "serviceCenterId": "3fa85f64-5717-4562-b3fc-2c963f66afa6"
     }
     ```
   - **Response:** `200 OK` with updated profile.
   - **Authorization:** Admin only.
   - **Validation:** Valid UUID for `id`, non-empty `firstName`, valid email format, valid phone format.
   - **Expected Behaviour:** Direct update against `Technicians` view:
     ```sql
     UPDATE Technicians
     SET FirstName = @FirstName,
         LastName = @LastName,
         Email = @Email,
         PhoneNumber = @PhoneNumber,
         JobTitle = @JobTitle,
         Department = @Department,
         ServiceCenterId = @ServiceCenterId
     WHERE Id = @Id
     RETURNING Id, FullName, Email, PhoneNumber, EmployeeCode, JobTitle, Department, ServiceCenterId, ServiceCenterName, IsActive;
     ```
     The view trigger `trg_technicians_view_update` updates `Users`, `EmployeeProfiles`, and `UserServiceCenters` atomically.

5. **`PUT /api/technicians/{id}/status` (Activate / Deactivate Technician):**
   - **Method:** `PUT`
   - **Route:** `/api/technicians/{id}/status`
   - **Parameters:** `id` (UUID, path, required).
   - **Request Body (JSON):**
     ```json
     {
       "isActive": false
     }
     ```
   - **Response:** `200 OK` with updated status.
   - **Authorization:** Admin only.
   - **Database Enforcement:** Setting `IsActive = FALSE` prevents new ticket assignments via trigger `trg_prevent_inactive_technician_assignment`.
   - **Historical Preservation:** Does not cascade or delete past assignments; `TicketAssignments` retains all historical records for reporting.

---

## 4. Timezone Contract & Best Practices for .NET Developers

### Core Principles
1. **Database Storage:** `Appointments.ScheduledAt` is stored as `TIMESTAMPTZ` (UTC).
2. **Local Operating Hours:** `Appointments.AppointmentDate` (`DATE`) and `Appointments.AppointmentTime` (`TIME`) represent workshop local operating hours in the centre's configured timezone (`ServiceCenters.TimeZone`, default: `'Asia/Kolkata'`).
3. **C# DTO Pattern:**
   ```csharp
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
4. **Rescheduling Guarantees:** Updating `AppointmentDate` or `AppointmentTime` automatically derives the new `ScheduledAt` via the PostgreSQL trigger without producing stale timestamps.

---

## 5. Security & Role-Based Authorization Requirements

All newly required Phase 1 backend endpoints must enforce role-based access control (RBAC):

| Endpoint | Permitted Roles | Authorization Policy |
|---|---|---|
| `POST /api/customers` | Customer, Employee, Admin | Self-registration or staff customer creation |
| `GET /api/customers/{id}` | Customer, Employee, Admin | Customer views self; Staff views any |
| `PUT /api/customers/{id}` | Customer, Employee, Admin | Customer updates self; Staff updates any |
| `DELETE /api/customers/{id}` | Admin | Managerial override required to deactivate customer |
| `GET /api/customers` | Employee, Technician, Admin | Staff directory search |
| `POST /api/bicycles` | Customer, Employee, Admin | Customer registers own cycle; Staff registers for customer |
| `GET /api/bicycles/{id}` | Customer, Employee, Technician, Admin | Customer views own bike; Staff views any |
| `PUT /api/bicycles/{id}` | Customer, Employee, Admin | Customer updates own bike; Staff updates any |
| `DELETE /api/bicycles/{id}` | Employee, Admin | Soft-delete cycle from active fleet |
| `GET /api/bicycles` | Customer, Employee, Technician, Admin | Customer lists own bikes; Staff lists/searches across fleet |
| `POST /api/appointments` | Customer, Employee, Admin | Authenticated customer books own appointment; Staff books for customer |
| `GET /api/appointments/{id}` | Customer, Employee, Technician, Admin | Customer views own booking; Staff views any |
| `GET /api/appointments` | Customer, Employee, Technician, Admin | Customer views own bookings; Staff filters by centre/date/status |
| `PUT /api/appointments/{id}` | Customer, Employee, Admin | Customer reschedules own booking; Staff reschedules any |
| `GET /api/appointments/{id}/history` | Employee, Technician, Admin | Immutable audit log review |
| `POST /api/appointments/{id}/create-ticket` | Employee, Technician, Admin | Staff converts booking into active workshop ticket |
| `GET /api/dashboard/appointments` | Employee, Technician, Admin | Centre manager appointment workload analytics |
| `POST /api/technicians` | Admin | Only System Admin can provision technician profiles |
| `GET /api/technicians/{id}` | Employee, Technician, Admin | Workshop staff view technician details |
| `GET /api/technicians` | Employee, Technician, Admin | Staff view available assignees |
| `PUT /api/technicians/{id}` | Admin | Only System Admin can update technician profiles and specializations |
| `PUT /api/technicians/{id}/status` | Admin | Only System Admin can activate/deactivate technicians |
| `DELETE /api/tickets/{id}` | Admin | Managerial override required to soft-delete service tickets |

---

## 6. Implementation Action Plan for Backend Team

1. **Sprint 1: Complete Existing CRUD Gaps**
   - Implement `PUT /api/customers/{id}` and `DELETE /api/customers/{id}`.
   - Implement `GET /api/customers` paginated search endpoint.
   - Implement `PUT /api/bicycles/{id}` and `DELETE /api/bicycles/{id}`.
   - Implement `GET /api/bicycles` (Harmonized customer and fleet bicycle listing).
   - Implement `DELETE /api/tickets/{id}` soft-delete endpoint.

2. **Sprint 2: Appointments API & Ticket Linking**
   - Create `Features/Appointments/` containing:
     - `POST /api/appointments` (Booking)
     - `GET /api/appointments/{id}` (Details)
     - `GET /api/appointments` (Harmonized listing with center/date/status filters)
     - `PUT /api/appointments/{id}` (Rescheduling)
     - `GET /api/appointments/{id}/history` (Audit log)
     - `POST /api/appointments/{id}/create-ticket` (Ticket creation)
     - `GET /api/dashboard/appointments` (Summary metrics)
   - Update `POST /api/tickets` to accept `AppointmentId` and handle `409 Conflict` on unique violation (`SqlState == "23505"`).

3. **Sprint 3: Technicians Management API**
   - Create `Features/Technicians/` binding to the `Technicians` database view:
     - `POST /api/technicians` (Create profile)
     - `GET /api/technicians/{id}` (Details)
     - `GET /api/technicians` (List active technicians for ticket assignments)
     - `PUT /api/technicians/{id}` (Harmonized: Update profile & specialization)
     - `PUT /api/technicians/{id}/status` (Activate / Deactivate)
   - Implement inactive technician validation guard handling database trigger exceptions gracefully.
