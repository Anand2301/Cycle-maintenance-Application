# Revision 6.3 Changelog — Phase 1 Final

**Platform:** Cycle Maintenance Platform (`Cycle App`)  
**Previous Baseline:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6_2.sql`  
**Current Release:** `DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql` (Phase 1 Final Production Schema Proposal)  
**Date:** November 23, 2026  
**Status:** **READY FOR PHASE 1 DATABASE APPROVAL**  

---

## 1. Executive Summary

Revision 6.3 is the final, focused Phase 1 PostgreSQL database schema proposal for the Cycle Maintenance Platform. Building upon the verified foundation of Revision 6.2, this release delivers complete, end-to-end support for the client's confirmed Phase 1 scope:

1. **Appointment Booking & Booking History Log:** Dedicated `Appointments` and `AppointmentStatusHistory` tables with nullable `TicketId` tracking (avoiding redundant booleans), duplicate ticket creation prevention, immutable status change auditing, and comprehensive dashboard analytics (`AppointmentDashboardView`).
2. **Technician CRUD & Lifecycle Architecture:** Full technician abstraction via the `Technicians` view over `Users`, `EmployeeProfiles`, `UserRoles`, and `UserServiceCenters`, with active/inactive management via `IsActive`, prevention of new ticket assignments to inactive technicians, and preservation of historical ticket assignments.
3. **Hardened Ticket, Bicycle & Customer Lifecycles:** Strict soft-delete enforcement across `Tickets`, `Cycles`, `CustomerProfiles`, and `Appointments`, preventing accidental physical data loss and protecting audit trails.
4. **Centralized Constant & Lookup Tables:** Unification and validation of global lookups (`Statuses`, `Roles`, `Groups`, `Priorities`) with stable primary keys, active/inactive toggles, and foreign key referential integrity (`ON DELETE RESTRICT`).
5. **Explicit Deferral of Phase 2 Advanced Workflows:** Preservation of underlying foundation structures (`Invoices`, `Payments`, `PaymentRefunds`, `StockTransfers`) to prevent schema regressions and broken foreign keys, while explicitly deferring payment reservations, refund gateway lifecycles, and invoice voiding workflows to Phase 2.

Revision 6.3 has been tested and certified against fresh, disposable local PostgreSQL 16.16 (port 5433) and PostgreSQL 15.20 (port 5434) server instances. The automated test suite executed **116 validation checks across both database engines with a 100% pass rate (0 failures)**.

---

## 2. Detailed Technical Changes from Revision 6.2 to Revision 6.3

### 2.1 Module 5B: Appointment Booking & Booking History Log (New Scope)

- **Problem / Client Requirement:**  
  The platform lacked a structured relational model for customer service appointment bookings, historical booking transitions, and tracking whether an appointment has transitioned into a workshop service ticket.
- **Implementation in Rev 6.3:**
  1. **`Appointments` Table (Table 23/44):**
     - Primary key: `Id UUID DEFAULT gen_random_uuid()`.
     - Human-readable code: `AppointmentNumber VARCHAR(50) NULL UNIQUE`.
     - Multi-centre: `ServiceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT`.
     - Relationships: `CustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT`, `CycleId UUID NULL REFERENCES Cycles(Id) ON DELETE SET NULL`.
     - Timing: `AppointmentDate DATE NOT NULL`, `AppointmentTime TIME WITHOUT TIME ZONE NOT NULL`, `ScheduledAt TIMESTAMPTZ NOT NULL`.
     - Automatic timestamp sync trigger: `trg_appointments_sync_datetime` ensures `ScheduledAt` and `(AppointmentDate, AppointmentTime)` remain 100% consistent.
     - Cycle ownership validation: `trg_validate_appointment_cycle_ownership` verifies that if a bicycle is specified, it belongs to the booking customer.
     - Status: `Status VARCHAR(50) NOT NULL DEFAULT 'Booked' CHECK (Status IN ('Booked', 'Confirmed', 'TicketCreated', 'Completed', 'Cancelled', 'NoShow'))`.
     - Ticket relationship: `TicketId UUID NULL UNIQUE REFERENCES Tickets(Id) ON DELETE SET NULL`.
       * **No redundant boolean flag:** The ticket relationship is determined strictly by `TicketId IS NOT NULL`.
       * **Duplicate prevention:** `UNIQUE (TicketId)` on `Appointments` and `UNIQUE (AppointmentId)` on `Tickets` guarantee that an appointment cannot have multiple tickets.
     - Soft deletion: `DeletedAt TIMESTAMPTZ NULL`, `trg_prevent_appointment_hard_delete` prohibits physical deletions.
  2. **`AppointmentStatusHistory` Table (Table 24/44):**
     - Tracks state transitions: `OldStatus`, `NewStatus`, `TicketId`, `ChangedByUserId`, `ChangedAt`, `Notes`.
     - Immutability trigger: `trg_prevent_appointment_status_history_tamper` strictly rejects `UPDATE` and `DELETE` operations on history rows.
     - Auto-logging trigger: `trg_auto_log_appointment_history` logs initial booking on `INSERT` and state/ticket changes on `UPDATE`.
  3. **`AppointmentDashboardView` (View 3/3):**
     - Pre-aggregated projection joining `Appointments`, `CustomerProfiles`, `Cycles`, `ServiceCenters`, `Tickets`, and `Statuses`.
     - Computes `(a.TicketId IS NOT NULL) AS HasTicket`, exposing current ticket numbers and statuses for dashboard queries.

---

### 2.2 Module 2: Dedicated Technician CRUD & Lifecycle Enforcement

- **Problem / Client Requirement:**  
  The platform required complete Technician CRUD operations, service-centre assignment, and `IsActive` toggling without duplicating user identities or breaking the established 1:1 `Users` $\leftrightarrow$ `EmployeeProfiles` architecture. Furthermore, inactive technicians must not receive new ticket assignments, while historical assignments must remain preserved.
- **Implementation in Rev 6.3:**
  1. **`Technicians` View (View 2/3):**
     - Projects active technicians by joining `Users`, `EmployeeProfiles`, `UserRoles` (filtered by `Roles.Name = 'Technician'`), and `UserServiceCenters`.
     - Exposes `Id`, `FirstName`, `LastName`, `FullName`, `Email`, `PhoneNumber`, `EmployeeCode`, `JobTitle`, `Department`, `ServiceCenterId`, `ServiceCenterName`, `IsActive`, and timestamps.
  2. **View Triggers (`INSTEAD OF`):**
     - `trg_technicians_view_insert`: Creates `Users` record (`UserType = 'Staff'`), auto-provisions `EmployeeProfiles` row, assigns `Technician` role in `UserRoles` and `Mechanics` in `UserGroups`, maps primary `ServiceCenterId` in `UserServiceCenters`, and returns complete populated projection.
     - `trg_technicians_view_update`: Synchronizes modifications across `Users` (`FirstName`, `LastName`, `Email`, `PhoneNumber`, `IsActive`), `EmployeeProfiles` (`EmployeeCode`, `JobTitle`, `Department`), and `UserServiceCenters`.
     - `trg_technicians_view_delete`: Enforces soft deletion by setting `Users.IsActive = FALSE` and `Users.DeletedAt = NOW()`.
  3. **Inactive Assignment Blocking:**
     - Enforced by `trg_validate_ticket_assignment` and `trg_sync_primary_assignee_to_assignment`:
       ```sql
       SELECT EXISTS (
           SELECT 1 FROM Users u
           WHERE u.Id = NEW.UserId 
             AND u.IsActive = TRUE 
             AND u.DeletedAt IS NULL
             AND u.UserType IN ('Staff', 'SystemAdmin')
       ) INTO v_user_active;
       IF NOT v_user_active THEN
           RAISE EXCEPTION 'Assigned user % is not an active staff member.', NEW.UserId;
       END IF;
       ```
     - Any attempt to assign an inactive technician to `Tickets.AssigneeId` or `TicketAssignments` is rejected with `RaiseException`.
  4. **Historical Assignment Preservation:**
     - `TicketAssignments.UserId` uses `ON DELETE RESTRICT`. When a technician is deactivated (`IsActive = FALSE`), all existing and completed ticket assignments remain completely unchanged and queryable for audits and warranty verification.

---

### 2.3 Module 6 & 4: Hardened Ticket, Cycle & Customer Lifecycles

- **Problem / Client Requirement:**  
  Physical deletion of tickets, bicycles, and customers would orphan financial snapshots, warranty records, and audit logs. The schema needed explicit trigger-level safeguards enforcing soft-delete discipline across all Phase 1 entities.
- **Implementation in Rev 6.3:**
  1. **Tickets Soft-Delete Protection:**
     - Added column `AppointmentId UUID NULL UNIQUE REFERENCES Appointments(Id) ON DELETE SET NULL` to `Tickets`.
     - Added `trg_prevent_ticket_hard_delete` preventing physical deletion:
       `RAISE EXCEPTION 'Tickets cannot be physically deleted. Set DeletedAt instead to preserve historical service records.';`
     - Added bidirectional synchronization triggers `trg_sync_ticket_to_appointment` and `trg_sync_appointment_to_ticket` ensuring `Tickets.AppointmentId` and `Appointments.TicketId` stay 100% in sync and blocking duplicate ticket creation attempts.
  2. **Cycles Soft-Delete Protection:**
     - Added `trg_prevent_cycle_hard_delete` preventing physical deletion:
       `RAISE EXCEPTION 'Cycles cannot be physically deleted. Set DeletedAt and IsActive = FALSE instead.';`
     - Preserved unguessable `QrToken` (`UUID DEFAULT gen_random_uuid()`) and uppercase unique serial number indexing.
  3. **Customers Soft-Delete Protection:**
     - Preserved `trg_prevent_customer_profile_hard_delete` on `CustomerProfiles`.
     - Enhanced `trg_customers_view_update` with `COALESCE` expressions to ensure partial updates do not overwrite unsupplied fields with nulls.

---

### 2.4 Module 1: Centralized Lookup Tables

- **Problem / Client Requirement:**  
  Avoid duplicate lookup tables for the same purpose, ensure stable primary keys, support active/inactive toggles, seed required values, and document scope.
- **Implementation in Rev 6.3:**
  - Four canonical lookup tables verified: `Statuses`, `Roles`, `Groups`, and `Priorities`.
  - All four tables feature:
    - Primary keys: `Id UUID DEFAULT gen_random_uuid()`.
    - Natural keys: `Name VARCHAR NOT NULL UNIQUE`.
    - Lifecycle toggle: `IsActive BOOLEAN NOT NULL DEFAULT TRUE`.
    - Foreign key referential integrity: Referenced with `ON DELETE RESTRICT` (e.g. `Tickets.StatusId`, `Tickets.PriorityId`, `UserRoles.RoleId`, `UserGroups.GroupId`).
  - Pre-seeded initial records:
    - `Statuses`: 9 stable UUIDs matching existing C# backend endpoints (`New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`, `Delivered`, `Completed`, `Cancelled`).
    - `Roles`: `Admin`, `Employee`, `Technician`, `Customer`.
    - `Groups`: `General`, `Mechanics`, `Inspection`, `DeliveryBay`.
    - `Priorities`: `Low`, `Medium`, `High`, `Urgent`.
  - Scope: All four lookups are **global** across all workshop facilities.

---

### 2.5 Explicit Deferral of Phase 2 Functionality

- **Retained Phase 2 Foundation Structures:**
  - `Invoices`, `InvoiceItems`, `ServiceCenterInvoiceSequences`
  - `Payments`, `PaymentRefunds`
  - `StockTransfers`, `StockTransferItems`, `InventoryTransactions`, `ServiceCenterInventory`, `Products`
  - `TicketFeedback`, `Attachments`, `NotificationLogs`
- **Architectural Rationale for Retention:**
  1. `Invoices` maintains a strict foreign key to `Tickets(Id)` (`ON DELETE RESTRICT`). Removing `Invoices` would break referential integrity for tickets created in earlier revisions.
  2. Inventory and parts tables maintain foreign keys to `Tickets(Id)` and `ServiceCenters(Id)`.
  3. Retaining these tables guarantees that no future DDL migration or schema reconstruction is needed when transitioning from Phase 1 to Phase 2.
- **Explicitly Deferred Workflows (Not in Phase 1 Scope):**
  - Gateway payment pre-authorizations and reservations.
  - Razorpay/Stripe asynchronous webhook refund lifecycles.
  - Administrative invoice voiding and credit note reconciliation workflows.

---

## 3. Schema Object Count Reconciliation

| Object Category | Revision 6.2 | Revision 6.3 (Phase 1 Final) | Net Delta | Description of Changes |
| :--- | :---: | :---: | :---: | :--- |
| **Tables** | **42** | **44** | **+2** | Added `Appointments` and `AppointmentStatusHistory`. |
| **Views** | **1** | **3** | **+2** | Added `Technicians` view and `AppointmentDashboardView`. |
| **Functions** | **77** | **89** | **+12** | Added lifecycle, synchronization, and soft-delete triggers for Appointments and Technicians. |
| **Triggers** | **68** | **85** | **+17** | Added triggers for Appointments, AppointmentStatusHistory, Technicians, Tickets, and Cycles. |
| **Indexes** | **135** | **149** | **+14** | Added performance and unique partial indexes for Appointments, AppointmentStatusHistory, and Tickets. |
| **Foreign Keys** | **81** | **91** | **+10** | Added foreign keys connecting Appointments, Tickets, Cycles, Customers, and Users. |

---

## 4. Test Suite Execution & Engine Verification

The test harness [`run_validation_tests_6_3.py`](file:///Users/shyamsv/Desktop/c-api/run_validation_tests_6_3.py) executed 58 business rule and relational integrity tests across two clean, disposable database engines.

```text
================================================================================
CYCLE MAINTENANCE PLATFORM — DATABASE VALIDATION SUITE REVISION 6.3
Target: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters
================================================================================

FINAL TEST EXECUTION SUMMARY:
Total Tests Executed: 116
Passed:               116
Failed:               0
Pass Rate:             100.00%

ALL REVISION 6.3 VALIDATION TESTS PASSED SUCCESSFULLY ON POSTGRESQL 16 AND 15!
```

---

## 5. Summary of Deliverables for Revision 6.3

1. [DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql](file:///Users/shyamsv/Desktop/c-api/DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql): Complete standalone PostgreSQL DDL and seed data script (3,175 lines).
2. [REVISION_6_3_CHANGELOG.md](file:///Users/shyamsv/Desktop/c-api/REVISION_6_3_CHANGELOG.md): This document.
3. [REVISION_6_3_DATABASE_TEST_REPORT.md](file:///Users/shyamsv/Desktop/c-api/REVISION_6_3_DATABASE_TEST_REPORT.md): Comprehensive test methodology, object inventory, and test case results.
4. [REVISION_6_3_BACKEND_COMPATIBILITY_REPORT.md](file:///Users/shyamsv/Desktop/c-api/REVISION_6_3_BACKEND_COMPATIBILITY_REPORT.md): Dapper integration guide, endpoint audit, and backend action items.
5. [run_validation_tests_6_3.py](file:///Users/shyamsv/Desktop/c-api/run_validation_tests_6_3.py): Configurable, standalone Python test harness.
6. [REVISION_6_3_EXECUTION_LOG.txt](file:///Users/shyamsv/Desktop/c-api/REVISION_6_3_EXECUTION_LOG.txt): Unedited execution log proving 116/116 test passes on PG16 and PG15.

---

## 6. Deployment Approval Recommendation

Revision 6.3 satisfies all confirmed Phase 1 client requirements with zero regressions, complete historical data preservation, and strict relational integrity.

**Recommendation:** **READY FOR PHASE 1 DATABASE APPROVAL**
