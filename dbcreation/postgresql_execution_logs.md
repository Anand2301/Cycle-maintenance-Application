# Cycle Maintenance Platform — PostgreSQL Raw Execution Logs
**Document Version:** Revision 6.3.1 (Phase 1 Final — Focused Review Corrections)  
**Date:** November 2026  
**Status:** 100% Passed (135/135 Tests) — Verified & Complete  
**Engines Validated:** PostgreSQL 16.16 & PostgreSQL 15.20 (Disposable Local Clusters)  
**Execution Exit Code:** `0`  

---

## 1. Test Execution Metadata & Environment

```text
CYCLE MAINTENANCE PLATFORM — DATABASE VALIDATION SUITE REVISION 6.3.1
Target: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters
Workspace Directory:     /Users/shyamsv/Desktop/c-api
Schema Script Path:      /Users/shyamsv/Desktop/c-api/cycle_maintenance_revision_6_3_1.sql
Isolated Parent Temp:    /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz
================================================================================
```

---

## 2. Harness Safety & Cleanup Verification Unit Tests (Raw Output)

The following 5 unit tests executed prior to cluster provisioning, verifying all shutdown check return codes, process status checks, ownership markers, and path containment rules:

```text
Stopping PostgreSQL cluster in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/safety_test_shutdown_ok using pg_ctl stop -m immediate...
[CLEANUP VERIFIED] Cleaned up verified stopped PostgreSQL data directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/safety_test_shutdown_ok
[PASS] Harness Safety :: Successful shutdown permits cleanup - Verified cluster stopped cleanly and data directory was safely removed.
Stopping PostgreSQL cluster in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/safety_test_failed_stop using pg_ctl stop -m immediate...
[SAFETY REFUSED] SAFETY REFUSAL: pg_ctl stop failed with exit code 1: FATAL: simulated pg_ctl stop failure. Leaving data directory untouched.
[PASS] Harness Safety :: Failed pg_ctl stop prevents cleanup - Correctly refused cleanup and preserved directory on stop failure: SAFETY REFUSAL: pg_ctl stop failed with exit code 1: FATAL: simulated pg_ctl stop failure. Leaving data directory untouched.
Stopping PostgreSQL cluster in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/safety_test_server_remains_running using pg_ctl stop -m immediate...
[SAFETY REFUSED] SAFETY REFUSAL: PostgreSQL shutdown verification failed! Server or PID 4428 is still active. Refusing cleanup and leaving data directory untouched.
[SAFETY REFUSED] SAFETY REFUSAL: Cannot clean up parent directory /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz. PostgreSQL server is still running in child 'safety_test_server_remains_running' (PID: 4428, postmaster process (PID 4428) is active and running). Leaving parent directory untouched.
[PASS] Harness Safety :: A server that remains running prevents cleanup - Cluster and parent cleanup strictly refused while server process was active.
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/unmarked_test_dir_o87nj0_z: Refusing cleanup: '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/unmarked_test_dir_o87nj0_z' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[PASS] Harness Safety :: An unowned or unmarked directory is never deleted - Refused deletion of unmarked directory: SAFETY REFUSAL: Skipping cleanup of /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/unmarked_test_dir_o87nj0_z: Refusing cleanup: '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/unmarked_test_dir_o87nj0_z' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /tmp: Refusing cleanup: '/private/tmp' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /var: Refusing cleanup: '/private/var' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /etc: Refusing cleanup: '/private/etc' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /usr: Refusing cleanup: '/usr' is a protected system or user root
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /Users/shyamsv: Refusing cleanup: '/Users/shyamsv' is a protected system or user root
[SAFETY REFUSED] SAFETY REFUSAL: Skipping cleanup of /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/outside_harness_test_w1gi5y5p: Refusing cleanup: '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/outside_harness_test_w1gi5y5p' does not reside inside expected parent '/private/var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz'
[PASS] Harness Safety :: Cleanup cannot escape the harness temporary directory - All external system paths and directories outside harness workspace refused.

```

---

## 3. PostgreSQL 16.16 Validation Suite (Raw Output)

**Target Version:** PostgreSQL 16.16 (Homebrew Cellar)  
**Assigned Port:** `5433`  
**Execution Mode:** Disposable Cluster with Verified Shutdown & Directory Deletion  
**DDL Installation:** Clean (44 Tables, 3 Views, 89 Functions, 85 Triggers, 149 Indexes, 91 Foreign Keys)  

```text
--- Setting up disposable PostgreSQL 16 cluster on port 5433 ---
Data directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg16_data
PostgreSQL 16 is running and ready on port 5433 (socket in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz).

[EXEC] Installing schema on PostgreSQL 16 (Port 5433)...
[PASS] PostgreSQL 16 :: Clean Schema Installation (PG16) - Successfully installed Revision 6.3.1 schema on PG16.

[EXEC] Verifying object counts on PostgreSQL 16...
[PASS] PostgreSQL 16 :: Object Verification & Counts (PG16) - Tables: 44, Views: 3, Funcs: 89, Triggers: 85, Indexes: 149, FKs: 91

[EXEC] Executing Phase 1 validation tests on PostgreSQL 16...
[PASS] Lookup Tables :: Statuses seed data & backend UUID stability - All 9 stable Status UUIDs confirmed.
[PASS] Lookup Tables :: Roles seed data & active status - All 4 core roles active and verified.
[PASS] Lookup Tables :: Groups seed data & active status - All 4 employee work groups verified.
[PASS] Lookup Tables :: Priorities seed data & active status - All 4 ticket priorities verified.
[PASS] Lookup Tables :: Lookup active/inactive toggle - Successfully deactivated and reactivated lookup record.
[PASS] Lookup Tables :: Lookup deletion protection (RESTRICT) - Protected from deletion via RESTRICT constraint: ForeignKeyViolation
[PASS] Customer CRUD :: Customer creation via Customers view - Customer a798a329-9036-4852-a96f-d424a18290f4 created with normalized contacts.
[PASS] Customer CRUD :: Walk-in customer creation (null email) - Walk-in customer 1e700a2f-d203-4f6a-b522-f0c10eb18b49 created with auto +91 prefix.
[PASS] Customer CRUD :: Customer retrieval and search - Retrieved customer a798a329-9036-4852-a96f-d424a18290f4 by ID and search query.
[PASS] Customer CRUD :: Customer updates via Customers view - Customer details updated successfully.
[PASS] Customer CRUD :: Customer phone uniqueness enforcement - Correctly blocked duplicate phone: UniqueViolation
[PASS] Customer CRUD :: Customer phone format bypass prevention - Correctly normalized and blocked duplicate formatted phone: UniqueViolation
[PASS] Customer CRUD :: Customer soft-deletion via view - Customer 1e700a2f-d203-4f6a-b522-f0c10eb18b49 soft-deleted with DeletedAt timestamp.
[PASS] Customer CRUD :: Customer hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Bicycle CRUD :: Bicycle creation with QrToken - Cycle b41b8fc1-a63f-43b1-bff4-ba574e78192d created with QrToken 8b68c0ce-c71d-4b1d-b832-4d8f0562dc98.
[PASS] Bicycle CRUD :: Bicycle retrieval by ID and QrToken - Retrieved bicycle via direct ID and secure QrToken.
[PASS] Bicycle CRUD :: Bicycle updates - Bicycle metadata updated successfully.
[PASS] Bicycle CRUD :: Bicycle listing & search - Found 1 active bicycles joined with customer details.
[PASS] Bicycle CRUD :: Bicycle serial uppercase uniqueness - Correctly blocked duplicate serial case-insensitively: UniqueViolation
[PASS] Bicycle CRUD :: Bicycle ownership history tracking - Recorded bicycle ownership transfer 78c1d698-bb55-4e64-ae4c-23c80499120d.
[PASS] Bicycle CRUD :: Bicycle soft-deletion - Bicycle 1afed13f-e432-4e86-b6f6-0aaf3ac1d987 soft-deleted with timestamp.
[PASS] Bicycle CRUD :: Bicycle hard-deletion prevention - Hard delete blocked by trigger: RaiseException
[PASS] Technician CRUD :: Technician creation via Technicians view - Technician eda543c2-5e4d-498d-adc3-dc6109f8fef3 (Mahesh Gowda) auto-provisioned staff, role, profile, and center.
[PASS] Technician CRUD :: Technician details retrieval - Retrieved technician profile for Mahesh Gowda.
[PASS] Technician CRUD :: Technician updates via Technicians view - Updated technician title and normalized phone.
[PASS] Technician CRUD :: Technician listing & search - Found 1 active technicians.
[PASS] Technician CRUD :: Technician deactivation via IsActive - Technician eda543c2-5e4d-498d-adc3-dc6109f8fef3 deactivated (IsActive=FALSE).
[PASS] Technician CRUD :: Inactive technician assignment prevention - Correctly blocked inactive technician assignment: RaiseException
[PASS] Appointment Sync & Timezone :: Appointment creation with date/time in Asia/Kolkata - Stored local 10:30:00 -> ScheduledAt 2026-11-25 10:30:00+05:30 (Kolkata local matches exactly).
[PASS] Appointment Sync & Timezone :: Appointment date update & ScheduledAt resynchronization - Updated date to 2026-11-26, ScheduledAt correctly updated to 2026-11-26 10:30:00+05:30 without stale values.
[PASS] Appointment Sync & Timezone :: Appointment time update & ScheduledAt resynchronization - Updated time to 14:30:00, ScheduledAt correctly updated to 2026-11-26 14:30:00+05:30.
[PASS] Appointment Sync & Timezone :: ScheduledAt update & local Date/Time synchronization - ScheduledAt set to UTC; local Date=2026-11-30, Time=12:00:00 in Kolkata.
[PASS] Appointment Sync & Timezone :: Conflicting input source-of-truth precedence - Local Date/Time (2026-12-05 09:00) took precedence; ScheduledAt synchronized to 2026-12-05 09:00:00+05:30.
[PASS] Appointment Sync & Timezone :: Non-UTC service centre timezone (America/New_York) - 10:30:00 in America/New_York converted correctly to 2026-11-25 21:00:00+05:30 (local 10:30 preserved).
[PASS] Appointment Sync & Timezone :: Invalid service centre timezone rejection - Invalid timezone explicitly rejected: RaiseException
[PASS] Appointment Booking :: Appointment booking without cycle - Appointment a1ebb081-63a4-42dc-b514-40b0b35c5ff3 booked successfully with NULL CycleId.
[PASS] Appointment Booking :: Appointment cycle ownership validation - Cycle ownership enforced: RaiseException
[PASS] Appointment Booking :: Appointment history initial log - Initial booking logged in history (OldStatus=NULL, NewStatus=Booked).
[PASS] Appointment Booking :: Appointment status transition logging - Status change logged: Booked -> Confirmed.
[PASS] Appointment Booking :: Appointment history immutability - History records protected by trigger: RaiseException
[PASS] Appointment Booking :: Appointment hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Appointment Booking :: Appointment soft-delete - Appointment a1ebb081-63a4-42dc-b514-40b0b35c5ff3 soft-deleted with timestamp.
[PASS] Ticket & Appointment Link :: Ticket creation linked to appointment - Ticket 867e68e4-e2d9-464d-8f15-dd87f95b3d66 linked to appointment db3be336-4a9f-4b2d-aa1f-bfeaafa3b5fb.
[PASS] Ticket & Appointment Link :: Bidirectional ticket synchronization - Appointments.TicketId auto-synced to 867e68e4-e2d9-464d-8f15-dd87f95b3d66 and status transitioned to TicketCreated.
[PASS] Ticket & Appointment Link :: Duplicate ticket creation prevention (sequential) - Correctly blocked duplicate ticket creation: UniqueViolation
[PASS] Ticket & Appointment Link :: Concurrent duplicate ticket prevention - Concurrency serialized: Exactly 1 thread succeeded (9253920c-462c-42e7-a60a-a044f2c9fe70), 1 failed (UniqueViolation). Relational state intact.
[PASS] Dashboard Analytics :: Dashboard total appointments count - Total active appointments: 4 (Reconciled: 2 with tickets + 2 without tickets = 4; soft-deleted excluded: 1; view matches: 4).
[PASS] Dashboard Analytics :: Dashboard appointments with tickets - Appointments with tickets: 2 (Verified complement: 4 total - 2 without tickets = 2; matches AppointmentDashboardView).
[PASS] Dashboard Analytics :: Dashboard appointments without tickets - Appointments without tickets: 2 (Verified complement: 4 total - 2 with tickets = 2; matches AppointmentDashboardView).
[PASS] Dashboard Analytics :: AppointmentDashboardView details projection - Dashboard view verified: Customer=Aarav K. Patel, Model=Domane AL 2, HasTicket=True, Status=New, TimeZone=Asia/Kolkata; documented GET /api/appointments query executed successfully (2 rows).
[PASS] Ticket CRUD :: Primary assignee synchronization - Ticket primary assignee synced to TicketAssignments (LeadMechanic: eda543c2-5e4d-498d-adc3-dc6109f8fef3).
[PASS] Ticket CRUD :: Ticket status transition logging - Ticket transition logged in TicketStatusHistory.
[PASS] Ticket CRUD :: Ticket notes CRUD - Created and retrieved ticket note b644e889-9419-4e6d-9eda-f427d0d091ff.
[PASS] Ticket CRUD :: Ticket status history immutability - Tampering blocked by trigger: RaiseException
[PASS] Ticket CRUD :: Ticket cancellation actor context requirement - Actor context enforced: RaiseException
[PASS] Ticket CRUD :: Admin ticket cancellation with reason - Ticket cancelled by admin 3186ac51-8191-4e20-bb96-187abad04ab8 with reason and timestamp.
[PASS] Ticket CRUD :: Reopening cancelled ticket blocked - Reopening prevented: RaiseException
[PASS] Technician CRUD :: Historical ticket assignments available after deactivation - Found 1 historical assignments for deactivated technician.
[PASS] Ticket CRUD :: Ticket hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Ticket CRUD :: Ticket soft-deletion - Ticket 867e68e4-e2d9-464d-8f15-dd87f95b3d66 soft-deleted with timestamp.
[PASS] Multi-Center :: Multi-service-centre creation - Created secondary service centre d0e27ae0-617d-4608-9d00-7fb036f2d21d (NORTH).
[PASS] Multi-Center :: Cross-centre assignment authorization - Cross-centre authorization enforced: RaiseException
[PASS] Transaction Consistency :: Transaction rollback consistency - Transaction rolled back cleanly without orphaned rows.
Initiating verified shutdown and cleanup for PostgreSQL 16 on port 5433...
Stopping PostgreSQL cluster in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg16_data using pg_ctl stop -m immediate...
[CLEANUP VERIFIED] Cleaned up verified stopped PostgreSQL data directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg16_data

```

---

## 4. PostgreSQL 15.20 Validation Suite (Raw Output)

**Target Version:** PostgreSQL 15.20 (Homebrew Cellar)  
**Assigned Port:** `5434`  
**Execution Mode:** Disposable Cluster with Verified Shutdown & Directory Deletion  
**DDL Installation:** Clean (44 Tables, 3 Views, 89 Functions, 85 Triggers, 149 Indexes, 91 Foreign Keys)  

```text
--- Setting up disposable PostgreSQL 15 cluster on port 5434 ---
Data directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg15_data
PostgreSQL 15 is running and ready on port 5434 (socket in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz).

[EXEC] Installing schema on PostgreSQL 15 (Port 5434)...
[PASS] PostgreSQL 15 :: Clean Schema Installation (PG15) - Successfully installed Revision 6.3.1 schema on PG15.

[EXEC] Verifying object counts on PostgreSQL 15...
[PASS] PostgreSQL 15 :: Object Verification & Counts (PG15) - Tables: 44, Views: 3, Funcs: 89, Triggers: 85, Indexes: 149, FKs: 91

[EXEC] Executing Phase 1 validation tests on PostgreSQL 15...
[PASS] Lookup Tables :: Statuses seed data & backend UUID stability - All 9 stable Status UUIDs confirmed.
[PASS] Lookup Tables :: Roles seed data & active status - All 4 core roles active and verified.
[PASS] Lookup Tables :: Groups seed data & active status - All 4 employee work groups verified.
[PASS] Lookup Tables :: Priorities seed data & active status - All 4 ticket priorities verified.
[PASS] Lookup Tables :: Lookup active/inactive toggle - Successfully deactivated and reactivated lookup record.
[PASS] Lookup Tables :: Lookup deletion protection (RESTRICT) - Protected from deletion via RESTRICT constraint: ForeignKeyViolation
[PASS] Customer CRUD :: Customer creation via Customers view - Customer f7fdaff1-1a84-420e-a5e8-39e4392b5af7 created with normalized contacts.
[PASS] Customer CRUD :: Walk-in customer creation (null email) - Walk-in customer 0c56eed7-fbda-48e6-b8c1-70eb68c29112 created with auto +91 prefix.
[PASS] Customer CRUD :: Customer retrieval and search - Retrieved customer f7fdaff1-1a84-420e-a5e8-39e4392b5af7 by ID and search query.
[PASS] Customer CRUD :: Customer updates via Customers view - Customer details updated successfully.
[PASS] Customer CRUD :: Customer phone uniqueness enforcement - Correctly blocked duplicate phone: UniqueViolation
[PASS] Customer CRUD :: Customer phone format bypass prevention - Correctly normalized and blocked duplicate formatted phone: UniqueViolation
[PASS] Customer CRUD :: Customer soft-deletion via view - Customer 0c56eed7-fbda-48e6-b8c1-70eb68c29112 soft-deleted with DeletedAt timestamp.
[PASS] Customer CRUD :: Customer hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Bicycle CRUD :: Bicycle creation with QrToken - Cycle 03071e29-bdc0-4231-a001-123f24cbda01 created with QrToken 24165cea-8616-4180-833b-5cbc98047167.
[PASS] Bicycle CRUD :: Bicycle retrieval by ID and QrToken - Retrieved bicycle via direct ID and secure QrToken.
[PASS] Bicycle CRUD :: Bicycle updates - Bicycle metadata updated successfully.
[PASS] Bicycle CRUD :: Bicycle listing & search - Found 1 active bicycles joined with customer details.
[PASS] Bicycle CRUD :: Bicycle serial uppercase uniqueness - Correctly blocked duplicate serial case-insensitively: UniqueViolation
[PASS] Bicycle CRUD :: Bicycle ownership history tracking - Recorded bicycle ownership transfer ce386367-b650-4d2a-a2f1-f05c609988a8.
[PASS] Bicycle CRUD :: Bicycle soft-deletion - Bicycle 53c0dcf9-7adc-4098-89c4-f6f222f0b6a6 soft-deleted with timestamp.
[PASS] Bicycle CRUD :: Bicycle hard-deletion prevention - Hard delete blocked by trigger: RaiseException
[PASS] Technician CRUD :: Technician creation via Technicians view - Technician 3097a035-9b35-4e6b-b0f4-a4c375f8dd36 (Mahesh Gowda) auto-provisioned staff, role, profile, and center.
[PASS] Technician CRUD :: Technician details retrieval - Retrieved technician profile for Mahesh Gowda.
[PASS] Technician CRUD :: Technician updates via Technicians view - Updated technician title and normalized phone.
[PASS] Technician CRUD :: Technician listing & search - Found 1 active technicians.
[PASS] Technician CRUD :: Technician deactivation via IsActive - Technician 3097a035-9b35-4e6b-b0f4-a4c375f8dd36 deactivated (IsActive=FALSE).
[PASS] Technician CRUD :: Inactive technician assignment prevention - Correctly blocked inactive technician assignment: RaiseException
[PASS] Appointment Sync & Timezone :: Appointment creation with date/time in Asia/Kolkata - Stored local 10:30:00 -> ScheduledAt 2026-11-25 10:30:00+05:30 (Kolkata local matches exactly).
[PASS] Appointment Sync & Timezone :: Appointment date update & ScheduledAt resynchronization - Updated date to 2026-11-26, ScheduledAt correctly updated to 2026-11-26 10:30:00+05:30 without stale values.
[PASS] Appointment Sync & Timezone :: Appointment time update & ScheduledAt resynchronization - Updated time to 14:30:00, ScheduledAt correctly updated to 2026-11-26 14:30:00+05:30.
[PASS] Appointment Sync & Timezone :: ScheduledAt update & local Date/Time synchronization - ScheduledAt set to UTC; local Date=2026-11-30, Time=12:00:00 in Kolkata.
[PASS] Appointment Sync & Timezone :: Conflicting input source-of-truth precedence - Local Date/Time (2026-12-05 09:00) took precedence; ScheduledAt synchronized to 2026-12-05 09:00:00+05:30.
[PASS] Appointment Sync & Timezone :: Non-UTC service centre timezone (America/New_York) - 10:30:00 in America/New_York converted correctly to 2026-11-25 21:00:00+05:30 (local 10:30 preserved).
[PASS] Appointment Sync & Timezone :: Invalid service centre timezone rejection - Invalid timezone explicitly rejected: RaiseException
[PASS] Appointment Booking :: Appointment booking without cycle - Appointment 1b9ab986-9c87-433b-bebb-c562f5c76aea booked successfully with NULL CycleId.
[PASS] Appointment Booking :: Appointment cycle ownership validation - Cycle ownership enforced: RaiseException
[PASS] Appointment Booking :: Appointment history initial log - Initial booking logged in history (OldStatus=NULL, NewStatus=Booked).
[PASS] Appointment Booking :: Appointment status transition logging - Status change logged: Booked -> Confirmed.
[PASS] Appointment Booking :: Appointment history immutability - History records protected by trigger: RaiseException
[PASS] Appointment Booking :: Appointment hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Appointment Booking :: Appointment soft-delete - Appointment 1b9ab986-9c87-433b-bebb-c562f5c76aea soft-deleted with timestamp.
[PASS] Ticket & Appointment Link :: Ticket creation linked to appointment - Ticket 976ca87d-3b80-4970-98aa-74e4345be15f linked to appointment 4f628f57-7618-43ca-8dc0-8884fe1d3c90.
[PASS] Ticket & Appointment Link :: Bidirectional ticket synchronization - Appointments.TicketId auto-synced to 976ca87d-3b80-4970-98aa-74e4345be15f and status transitioned to TicketCreated.
[PASS] Ticket & Appointment Link :: Duplicate ticket creation prevention (sequential) - Correctly blocked duplicate ticket creation: UniqueViolation
[PASS] Ticket & Appointment Link :: Concurrent duplicate ticket prevention - Concurrency serialized: Exactly 1 thread succeeded (c5663823-cdb2-4329-b8c9-c6c2ddcdd1d2), 1 failed (UniqueViolation). Relational state intact.
[PASS] Dashboard Analytics :: Dashboard total appointments count - Total active appointments: 4 (Reconciled: 2 with tickets + 2 without tickets = 4; soft-deleted excluded: 1; view matches: 4).
[PASS] Dashboard Analytics :: Dashboard appointments with tickets - Appointments with tickets: 2 (Verified complement: 4 total - 2 without tickets = 2; matches AppointmentDashboardView).
[PASS] Dashboard Analytics :: Dashboard appointments without tickets - Appointments without tickets: 2 (Verified complement: 4 total - 2 with tickets = 2; matches AppointmentDashboardView).
[PASS] Dashboard Analytics :: AppointmentDashboardView details projection - Dashboard view verified: Customer=Aarav K. Patel, Model=Domane AL 2, HasTicket=True, Status=New, TimeZone=Asia/Kolkata; documented GET /api/appointments query executed successfully (2 rows).
[PASS] Ticket CRUD :: Primary assignee synchronization - Ticket primary assignee synced to TicketAssignments (LeadMechanic: 3097a035-9b35-4e6b-b0f4-a4c375f8dd36).
[PASS] Ticket CRUD :: Ticket status transition logging - Ticket transition logged in TicketStatusHistory.
[PASS] Ticket CRUD :: Ticket notes CRUD - Created and retrieved ticket note 25ad2bbc-349c-40f3-84dd-13589fad4df6.
[PASS] Ticket CRUD :: Ticket status history immutability - Tampering blocked by trigger: RaiseException
[PASS] Ticket CRUD :: Ticket cancellation actor context requirement - Actor context enforced: RaiseException
[PASS] Ticket CRUD :: Admin ticket cancellation with reason - Ticket cancelled by admin aff21519-c2b5-476b-8489-b2661cd59b26 with reason and timestamp.
[PASS] Ticket CRUD :: Reopening cancelled ticket blocked - Reopening prevented: RaiseException
[PASS] Technician CRUD :: Historical ticket assignments available after deactivation - Found 1 historical assignments for deactivated technician.
[PASS] Ticket CRUD :: Ticket hard-delete prevention - Hard delete blocked by trigger: RaiseException
[PASS] Ticket CRUD :: Ticket soft-deletion - Ticket 976ca87d-3b80-4970-98aa-74e4345be15f soft-deleted with timestamp.
[PASS] Multi-Center :: Multi-service-centre creation - Created secondary service centre 4fea7ddc-2db6-49bf-903f-b2109f8a826a (NORTH).
[PASS] Multi-Center :: Cross-centre assignment authorization - Cross-centre authorization enforced: RaiseException
[PASS] Transaction Consistency :: Transaction rollback consistency - Transaction rolled back cleanly without orphaned rows.
Initiating verified shutdown and cleanup for PostgreSQL 15 on port 5434...
Stopping PostgreSQL cluster in /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg15_data using pg_ctl stop -m immediate...
[CLEANUP VERIFIED] Cleaned up verified stopped PostgreSQL data directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz/pg15_data
[CLEANUP VERIFIED] Cleaned up verified disposable parent temporary directory: /var/folders/wg/f461shgj7f3c4q7dwc1sz2dr0000gn/T/pg_disp_631_4402_1795527311_zwf9f5wz
```

---

## 5. Final Execution Summary & Exit Code Verification

```text
================================================================================
FINAL TEST EXECUTION SUMMARY:
================================================================================
Total Tests Executed: 135
Passed:               135
Failed:               0
Pass Rate:             100.00%

ALL REVISION 6.3.1 VALIDATION TESTS PASSED SUCCESSFULLY ON POSTGRESQL 16 AND 15!
```
