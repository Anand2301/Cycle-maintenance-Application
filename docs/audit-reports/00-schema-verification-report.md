CYCLE MAINTENANCE — PHASE 00: COMPLETE SCHEMA AND API VERIFICATION REPORT

1. Executive Summary

Verified Facts:

The backend is an ASP.NET Core .NET 10.0 (net10.0) Web API using FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3, Argon2id (Konscious.Security.Cryptography.Argon2 1.3.1), MailKit 5.0.0, and JWT Bearer authentication (Microsoft.AspNetCore.Authentication.JwtBearer 9.0.11).
Live read-only inspection of the PostgreSQL 18.7 database (neondb, executed with default_transaction_read_only=on) confirmed 16 tables in public, 0 triggers, and 37 pgcrypto extension functions.
The codebase contains 35 FastEndpoints across 9 feature folders (Authentication, Customers, Cycles, DashBoards, DemoRequests, Misc, Tickets, Users, Test) with no service/repository layer (SQL is embedded directly inside endpoint HandleAsync methods).
Critical Blockers Discovered:
P0 — Broken Role-Based Authorization: JwtService.cs does not emit any ClaimTypes.Role claim, so CurrentUserService.Role always returns null. Consequently, /api/dashboard/summary and /api/dashboard/tickets return 403 Forbidden for all users, and /api/cycles/{CycleId}/service-info skips Employee/Admin branches.
P0 — Public Token Minting & Unprotected Endpoints: JwtTestEndpoint.cs (GET /api/test/jwt) is AllowAnonymous() and issues a valid signed JWT for a hardcoded user GUID. Multiple PII/write endpoints (POST /api/customers, POST /api/cycles, GET /api/cycles, GET /api/tickets, GET /api/demo-requests, all /api/users\*) are AllowAnonymous().
P0 — Secrets Committed in Source: appsettings.json contains plaintext database credentials, SMTP password, and JWT signing secret.
P1 — Major Schema & Feature Gaps: cycles lacks brand, type, color, framenumber, framesize, wheelsize, material, purchasedate. tickets lacks completedat, finalamount, diagnosis, workperformed, completionnotes. servicehistory lacks customerid and finalamount / snapshot columns and has 0 rows. service_catalogue and ticket_status_history tables do not exist. roles currently has Admin and Employee (no Technician role).

Overall Readiness: NOT READY for production or Phase 01 feature work until P0 security/auth fixes and P1 schema migrations are planned and approved.

2. Verified Technology Stack and Project Structure
   Component Verified Value Evidence
   Target Framework .NET 10.0 (net10.0), Nullable enabled, ImplicitUsings enabled Cycle App.csproj
   API Framework FastEndpoints 8.2.0 + FastEndpoints.Swagger 8.2.0 Cycle App.csproj
   Data Access Dapper 2.1.79 + Npgsql 10.0.3 (raw SQL in endpoints, no EF Core) Cycle App.csproj
   Database PostgreSQL 18.7 (neondb, Neon pooler) Live SELECT version()
   Authentication Microsoft.AspNetCore.Authentication.JwtBearer 9.0.11, System.IdentityModel.Tokens.Jwt 8.22.0 Cycle App.csproj
   Password Hashing Konscious.Security.Cryptography.Argon2 1.3.1 (Argon2id, 64MB, t=3, p=4) Argon2PasswordHasher.cs
   Email MailKit 5.0.0 Cycle App.csproj
   Rate Limiting ASP.NET Core AddRateLimiter (PasswordResetPolicy: 10 req / 15 min per IP+path) Program.cs
   Error Handling Custom GlobalExceptionMiddleware + DatabaseExceptionMapper + ApiErrorFactory GlobalExceptionMiddleware.cs
   CORS Policy "Frontend" allowing http://localhost:4200 and https://freewheeldashboard.netlify.app Program.cs
   Logging Built-in ILogger (Default: Information, Microsoft.AspNetCore: Warning) + Console.WriteLine in Program.cs appsettings.json, Program.cs
   Migrations 1 manual SQL script only (no migration runner like DbUp/FluentMigrator) 20261129_AddUserTokensPasswordResetIndexes.sql

Solution & Project Files:

Solution: Cycle App/Cycle App.sln
Dockerfile: Cycle App/Dockerfile
Project: Cycle App/Cycle App/Cycle App.csproj
Docs: README.md, api-error-response-analysis.md, docs/implementation-prompts/00-schema-verification.md, docs/implementation-specification/cycle-maintenance-final-spec.md (0 bytes / empty). 3. Complete Backend File Inventory

All 106 source/config files under Cycle App/Cycle App/ (excluding bin/ and obj/):

Area Files
Root & Config (5) Cycle App.csproj, Program.cs, appsettings.json, appsettings.Development.json, Properties/launchSettings.json
Data (3) Data/IDbConnectionFactory.cs, Data/DbConnectionFactory.cs, Data/Migrations/20261129_AddUserTokensPasswordResetIndexes.sql
Common/Errors (6) Common/Errors/ApiErrorFactory.cs, ApiErrorResponse.cs, DatabaseExceptionMapper.cs, EndpointErrorExtensions.cs, ErrorCodes.cs, GlobalExceptionMiddleware.cs
Services/Authentication (11) AccountActivationService.cs, Argon2PasswordHasher.cs, CurrentUserService.cs, FrontendSettings.cs, IAccountActivationService.cs, ICurrentUserService.cs, IJwtService.cs, IPasswordHasher.cs, JwtService.cs, JwtSettings.cs, PasswordResetTokenHelper.cs
Services/Email & WhatsApp (5) Services/Email/EmailService.cs, EmailSettings.cs, IEmailService.cs, Services/WhatsApp/IWhatsAppService.cs, WhatsAppService.cs
Features/Authentication (17) ActivateAccount/{Endpoint,Request,Response,Validator}.cs, ForgotPassword/{Endpoint,Request,Response,Validator}.cs, Login/{Endpoint,Request,Response,Validator}.cs, ResetPassword/{Endpoint,Request,Response,Validator}.cs, Temp.cs
Features/Customers (4) CreateCustomer/{Endpoint,Request,Response,Validator}.cs
Features/Cycles (9) CreateCycle/{Endpoint,Request,Response,Validator}.cs, GetCycle/{GetCyclesEndpoint,GetCyclesRequest,GetCycleResponse}.cs, GetCycleServiceInfo/{Endpoint,Response}.cs
Features/DashBoards (2) GetSummary/GetDashboardSummaryEndpoint.cs, GetTickets/GetDashboardTicketsEndpoint.cs
Features/DemoRequests (7) BookDemo/{Endpoint,Request,Response,Validator}.cs, GetDemoRequests/{Endpoint,Request,Response}.cs
Features/Misc (8) GetCustomerCycles/GetCustomerCyclesEndpoint.cs, GetCustomers/GetCustomersEndpoint.cs, GetCycles/GetCyclesEndpoint.cs, GetGroups/GetGroupsEndpoint.cs, GetPriorities/GetPrioritiesEndpoint.cs, GetStatuses/GetStatusesEndpoint.cs, GetUsers/GetUsersEndpoint.cs, roles/GetRolesEndpoint.cs
Features/Tickets (14) CreateTicket/{Endpoint,Request,Response,Validator}.cs, GetAssignedTickets/GetAssignedTicketsEndpoint.cs, GetTickets/{GetTicketById,GetTicketsEndpoint,GetTicketsResponse}.cs, UpdateTicket/{Endpoint,Request,Response,Validator}.cs (note: CreateTicket has 4, GetAssigned 1, GetTickets 3, UpdateTicket 4 — total 12 files)
Features/Users (13) Createuser/{Endpoint,Request,Response,Validator}.cs, Deleteuser/DeleteUserEndpoint.cs, Getuser/{Endpoint,Request,Response}.cs, Updateuser/{Endpoint,Request,Response,Validator}.cs
Features/Test (5) TestEndpoint.cs, AuthenticatedTestEndpoint.cs, DatabaseTestEndpoint.cs, PasswordHash/PasswordHashTestEndpoint.cs, jwt/JwtTestEndpoint.cs 4. Actual PostgreSQL Schema Inventory

Verified via information_schema and pg_indexes on neondb (public schema, PostgreSQL 18.7). All identifiers in PostgreSQL are lowercase.

Table Summary & Record Counts
Table Rows PK Notable Constraints & Indexes
users 5 id (uuid) ux_users_email (unique where email IS NOT NULL), ux_users_phonenumber (unique)
usertokens 10 id (uuid) FK userid -> users.id (CASCADE); ux_usertokens_tokenhash_tokentype, ix_usertokens_tokentype, ix_usertokens_userid, ix_usertokens_userid_tokentype_active
roles 2 id (uuid) ux_roles_name (Admin, Employee)
userroles 5 id (uuid) uq_userroles_user_role (userid, roleid); FKs to users, roles (CASCADE)
groups 2 id (uuid) ux_groups_name (Admin Team, Service Team)
usergroups 4 id (uuid) uq_usergroups_user_group (userid, groupid); FKs to users, groups (CASCADE)
customers 22 id (uuid) PK only; no unique index on phonenumber or email
cycles 19 id (uuid) FK customerid -> customers.id (SET NULL); ux_cycles_qrtoken, ux_cycles_serialnumber (unique where serialnumber IS NOT NULL)
tickets 21 id (uuid) FKs: customerid -> customers.id, cycleid -> cycles.id, statusid -> statuses.id, priorityid -> priorities.id, updatedby -> users.id (all NO ACTION); assigneeid -> users.id (SET NULL). No FK on createdby!
statuses 5 id (uuid) ux_statuses_name (New, Assigned, In Progress, Completed, Cancelled)
priorities 4 id (uuid) ux_priorities_name (Low, Medium, High, Critical)
demorequests 4 id (uuid) FKs: servicecenterid -> servicecenters.id (SET NULL), statusid -> statuses.id (SET NULL)
audithistory 0 id (uuid) FK userid -> users.id (SET NULL)
servicecenters 0 id (uuid) PK only
servicecenterusers 0 id (uuid) uq_servicecenterusers (servicecenterid, userid); FKs to servicecenters, users (CASCADE)
servicehistory 0 id (uuid) FKs: cycleid -> cycles.id (NO ACTION), statusid -> statuses.id (NO ACTION), technicianid -> users.id (SET NULL), ticketid -> tickets.id (SET NULL)

Missing Tables vs. Spec: service_catalogue (or servicecatalogue) and ticket_status_history (or ticketstatushistory) do not exist.

Key Table Column Details & Specific Checks
customers: id (uuid, PK, gen_random_uuid()), name (varchar(200), NOT NULL), phonenumber (varchar(20), NOT NULL), email (varchar(255), NULL), address (text, NULL), isactive (bool, NOT NULL, true), createdat (timestamptz, NOT NULL, now()), updatedat (timestamptz, NULL).
IsActive, CreatedAt, UpdatedAt exist. No DeactivatedAt/DeactivatedBy columns.
cycles: id (uuid, PK), customerid (uuid, NULL), model (varchar(150), NOT NULL), serialnumber (varchar(100), NULL), qrtoken (uuid, NOT NULL, gen_random_uuid()), isactive (bool, NOT NULL, true), createdat (timestamptz, NOT NULL, now()), updatedat (timestamptz, NULL).
Missing columns: brand, type, color, framenumber, framesize, wheelsize, material, purchasedate.
Data quality (verified on 19 rows): null_customerid = 0, missing_serialnumber = 0, empty_model = 0, inactive_cycles = 0, case-insensitive/trimmed duplicate serial numbers = 0.
tickets: id, customerid (NOT NULL), cycleid (NOT NULL), companyname (varchar(200), NULL), statusid (NOT NULL), priorityid (NOT NULL), assigneeid (uuid, NULL), contactphone (varchar(20), NOT NULL), contactemail (varchar(255), NULL), description (text, NULL), createdat (timestamptz, NOT NULL), updatedat (timestamptz, NULL), createdby (uuid, NULL), updatedby (uuid, NULL), udf1..udf10 (text, NULL).
Missing columns: completedat, finalamount, diagnosis, workperformed, completionnotes.
Missing indexes: No indexes on tickets(customerid), tickets(cycleid), tickets(statusid), tickets(assigneeid), or tickets(createdat).
Data quality (verified on 21 rows): New: 1, Assigned: 5, In Progress: 6 (1 unassigned), Completed: 6 (1 unassigned), Cancelled: 3.
servicehistory: id, cycleid (NOT NULL), ticketid (NULL), technicianid (NULL), statusid (NOT NULL), servicedate (timestamptz, NOT NULL, now()), nextservicedate (timestamptz, NULL), servicenotes (text, NULL), createdat (timestamptz, NOT NULL, now()).
Gaps: No customerid, no finalamount, no workperformed/diagnosis, no unique constraint on ticketid (one ticket can produce duplicate history rows), relies on live joins rather than snapshot columns.
Triggers & Functions: 0 triggers; 37 pgcrypto functions only. 5. Database Relationships and ER Diagram 6. Complete API Endpoint Inventory

All 35 FastEndpoints discovered in Cycle App/Cycle App/Features/:

Method Route Feature Endpoint File Auth AuthZ Validation Pagination / Search Status Codes
POST /api/auth/login Auth LoginEndpoint.cs Anon None LoginValidator (Login, Password required) N/A 200, 400, 401
POST /api/auth/activate Auth ActivateAccountEndpoint.cs Anon None ActivateAccountValidator (Token, NewPassword 8-100) N/A 200, 400
POST /api/auth/forgot-password Auth ForgotPasswordEndpoint.cs Anon RateLimited ForgotPasswordValidator (Email) N/A 200, 400, 429, 500
POST /api/auth/reset-password/{token} Auth ResetPasswordEndpoint.cs Anon RateLimited ResetPasswordValidator (Token, NewPassword 8-100) N/A 200, 400, 429
POST /api/customers Customers CreateCustomerEndpoint.cs Anon None CreateCustomerValidator N/A 200 (should be 201), 400
POST /api/cycles Cycles CreateCycleEndpoint.cs Anon None CreateCycleValidator (Brand missing) N/A 200 (should be 201), 400, 409
GET /api/cycles Cycles GetCyclesEndpoint.cs Anon None None Missing 200
GET /api/cycles/{CycleId}/service-info Cycles GetCycleServiceInfoEndpoint.cs JWT Role check (broken) None N/A 200, 401, 404
GET /api/dashboard/summary Dashboard GetDashboardSummaryEndpoint.cs JWT Role check (broken → 403) None Missing date filter 200, 401, 403
GET /api/dashboard/tickets Dashboard GetDashboardTicketsEndpoint.cs JWT Role check (broken → 403) None Hardcoded LIMIT 10 200, 401, 403
POST /api/demo-requests Demo BookDemoEndpoint.cs Anon None BookDemoValidator N/A 200, 400
GET /api/demo-requests Demo GetDemoRequestsEndpoint.cs Anon None None Missing 200
GET /api/misc/customers Misc GetCustomersEndpoint.cs JWT None None Missing 200, 401
GET /api/misc/customers/{CustomerId}/cycles Misc GetCustomerCyclesEndpoint.cs JWT None None None 200, 401
GET /api/misc/cycles Misc GetCyclesEndpoint.cs JWT None None Missing 200, 401
GET /api/misc/groups Misc GetGroupsEndpoint.cs JWT None None N/A 200, 401
GET /api/misc/priorities Misc GetPrioritiesEndpoint.cs JWT None None N/A 200, 401
GET /api/misc/statuses Misc GetStatusesEndpoint.cs JWT None None N/A 200, 401
GET /api/misc/users Misc GetUsersEndpoint.cs JWT None None Missing 200, 401
GET /api/misc/roles Misc GetRolesEndpoint.cs JWT None None N/A 200, 401
POST /api/tickets Tickets CreateTicketEndpoint.cs JWT None CreateTicketValidator + Cycle/Customer check N/A 200 (should be 201), 400, 401
GET /api/tickets Tickets GetTicketsEndpoint.cs Anon None None Missing 200
GET /api/tickets/{TicketId} Tickets GetTicketById.cs JWT None (no Tech scope) None N/A 200, 401, 404
GET /api/tickets/assigned Tickets GetAssignedTicketsEndpoint.cs JWT None None Missing 200, 401
PUT /api/tickets/{TicketId} Tickets UpdateTicketEndpoint.cs JWT None UpdateTicketValidator (no status transition or lock check) N/A 200, 400, 401, 404
POST /api/users Users CreateUserEndpoint.cs Anon None CreateUserValidator N/A 200, 400
GET /api/users Users GetUserEndpoint.cs Anon None None Missing 200
PUT /api/users/{id} Users UpdateUserEndpoint.cs Anon None UpdateUserValidator N/A 200, 400, 404
DELETE /api/users/{id} Users DeleteUserEndpoint.cs Anon None GUID non-empty check N/A 204, 400, 404
GET /api/test Test TestEndpoint.cs Anon None None N/A 200
GET /api/test/authenticated Test AuthenticatedTestEndpoint.cs JWT None None N/A 200, 401
GET /api/test/database Test DatabaseTestEndpoint.cs Anon None None N/A 200
GET /api/test/password-hash Test PasswordHashTestEndpoint.cs Anon None None N/A 200
GET /api/test/password-hash-temp Test Temp.cs Anon None None N/A 200
GET /api/test/jwt Test JwtTestEndpoint.cs Anon None None N/A 200

Anomalies Identified:

Duplicate/Overlapping Routes: GET /api/cycles vs GET /api/misc/cycles.
Hardcoded UUIDs: GetCycleServiceInfoEndpoint.cs hardcodes 3 StatusId GUIDs; JwtTestEndpoint.cs hardcodes a user GUID.
Hardcoded Placeholder: BookDemoEndpoint.cs passes literal "SERVICE_CENTER_WHATSAPP_NUMBER" instead of reading WhatsApp:ServiceCenterNumber.
SQL Bug in DeleteUserEndpoint: DeleteUserEndpoint.cs deletes Users before UserRoles/UserGroups (without a transaction, relying on ON DELETE CASCADE), and hard-deletes users instead of soft-deactivating.
NullRef Bug in LoginEndpoint: LoginEndpoint.cs passes user.Email! to GenerateToken, which will throw if a phone-only user (users.email is nullable) logs in. 7. Authentication and Authorization Audit
JWT Generation (JwtService.cs): Uses HS256 with JwtSettings.Secret (validated >= 32 bytes). Emits sub, email, and ClaimTypes.Name only. Does NOT emit ClaimTypes.Role or any role/group claims.
JWT Validation (Program.cs): Validates issuer, audience, lifetime (ClockSkew = Zero), and signing key. Custom OnChallenge and OnForbidden return standardized ApiErrorResponse.
Current User (CurrentUserService.cs): Reads ClaimTypes.NameIdentifier, ClaimTypes.Email, Identity.Name, and ClaimTypes.Role (always null!).
Role Distinction (Admin vs Technician):
Database roles table has Admin and Employee (no Technician role).
No endpoint uses FastEndpoints Roles("Admin") or policy authorization.
Technicians/Employees can currently call GET /api/tickets (anonymous!), GET /api/tickets/{TicketId} (any ticket!), PUT /api/tickets/{TicketId} (any ticket!), and POST /api/users (anonymous!).
Password Hashing & Reset:
Argon2id (MemorySize = 65536, Iterations = 3, DegreeOfParallelism = 4, FixedTimeEquals).
Forgot/Reset password (ForgotPasswordEndpoint.cs, ResetPasswordEndpoint.cs) are well-structured: SHA-256 hex token hashing, FOR UPDATE row locking, transactional token invalidation, rate limiting, and non-enumerating responses.
Account Activation (ActivateAccountEndpoint.cs) works with Base64 SHA-256 tokens, though CreateUserEndpoint sets IsActive = TRUE immediately on creation and never emails the activation token. 8. Customer and Bicycle Gap Analysis
Customers:
Implemented: POST /api/customers (anonymous), GET /api/misc/customers (unpaginated), GET /api/misc/customers/{CustomerId}/cycles.
Missing: GET /api/customers (paginated/searchable), GET /api/customers/{id}, PUT /api/customers/{id}, PATCH /api/customers/{id}/deactivate, GET /api/customers/{id}/cycles, GET /api/customers/{id}/service-history.
DB customers table already has isactive, createdat, updatedat, and cycles.customerid FK supports multiple bicycles.
Bicycles (cycles):
Implemented: POST /api/cycles (anonymous, only accepts CustomerId, Model, SerialNumber), GET /api/cycles (anonymous, unpaginated), GET /api/cycles/{CycleId}/service-info.
Missing endpoints: GET /api/cycles/{id}, PUT /api/cycles/{id}, PATCH /api/cycles/{id}/deactivate, GET /api/cycles/{id}/service-history.
Missing DB columns: brand (mandatory in spec), type, color, framenumber, framesize, wheelsize, material, purchasedate.
DB nullability conflict: cycles.customerid and cycles.serialnumber are currently nullable in PostgreSQL, whereas the spec requires CustomerId, Brand, Model, SerialNumber to be mandatory. 9. Ticket Lifecycle and Completion Gap Analysis
Implemented: GET /api/tickets (anonymous, unpaginated), GET /api/tickets/{TicketId} (no role scoping), POST /api/tickets, PUT /api/tickets/{TicketId} (allows arbitrary updates, no status transition validation, no lock on completed tickets), GET /api/tickets/assigned.
Missing endpoints: PATCH /api/tickets/{id}/assign, PATCH /api/tickets/{id}/status, POST /api/tickets/{id}/complete.
Missing DB columns in tickets: completedat, finalamount (NUMERIC(12,2)), diagnosis, workperformed, completionnotes.
Service Charges & Completion: Currently not implemented. No FinalAmount field exists anywhere; no transactional completion workflow exists; completed tickets are not locked against PUT /api/tickets/{TicketId} edits. 10. Service History and Catalogue Gap Analysis
Service History:
servicehistory table exists (0 rows) with cycleid, ticketid, technicianid, statusid, servicedate, nextservicedate, servicenotes, createdat.
Gaps: No GET /api/service-history* endpoints exist; table lacks customerid, finalamount (NUMERIC(12,2)), snapshot fields (customer/bicycle/technician/service details), and unique constraint on ticketid.
ticket_status_history table does not exist; status changes are not audited.
Service Catalogue:
COMPLETELY MISSING in both PostgreSQL (service_catalogue table does not exist) and backend API (GET/POST/PUT/PATCH /api/service-catalogue* do not exist).
Frontend usage could not be verified (frontend repo is separate and not present in this repository). 11. Dashboard Gap Analysis
Implemented: GET /api/dashboard/summary and GET /api/dashboard/tickets.
Conflicts & Gaps:
Both fail with 403 Forbidden due to missing ClaimTypes.Role in JWT.
Spec requires: GET /api/dashboard/summary, GET /api/dashboard/service-statistics, GET /api/dashboard/recent-activities, GET /api/dashboard/upcoming-jobs, plus date-range filtering (Today, Last 7 days, Last 30 days, This month, Custom date range, All time).
GET /api/dashboard/tickets is non-spec (or legacy) with hardcoded LIMIT 10 and no date-range filtering. 12. Approved Specification Comparison Matrix
Requirement Current Implementation Status Actual Files Actual DB Objects Required Changes
Auth & Role Claims (Admin/Technician) JWT omits role claims; Employee role in DB CONFLICT JwtService.cs, LoginEndpoint.cs, CurrentUserService.cs roles (Admin, Employee) Emit ClaimTypes.Role in JWT; align Technician/Employee role policy; enforce endpoint auth
GET/POST/PUT/PATCH /api/customers* Only POST /api/customers (anon) & /api/misc/customers PARTIALLY IMPLEMENTED CreateCustomerEndpoint.cs, GetCustomersEndpoint.cs customers Secure endpoints; add GET list (paginated), GET by id, PUT, PATCH deactivate, cycles & history
GET/POST/PUT/PATCH /api/cycles* POST /api/cycles (anon), GET /api/cycles (anon), service-info PARTIALLY IMPLEMENTED CreateCycleEndpoint.cs, GetCyclesEndpoint.cs, GetCycleServiceInfoEndpoint.cs cycles Add brand + 7 spec columns; enforce NOT NULL customerid/serialnumber; add missing endpoints
GET/POST/PUT/PATCH /api/tickets* GET, GET/{id}, POST, PUT, GET/assigned PARTIALLY IMPLEMENTED Features/Tickets/* tickets Add pagination/search/filters; add assign, status, complete; lock completed tickets; scope Technician access
Service Charges (FinalAmount manual) Not implemented MISSING None None (tickets lacks column) Add finalamount NUMERIC(12,2) on tickets and servicehistory; validate manual entry on completion
Ticket Completion Transaction Not implemented MISSING None tickets, servicehistory Implement POST /api/tickets/{id}/complete in single DB transaction + status history + snapshot
Ticket Status History Not implemented MISSING None None Create ticketstatushistory table; record on create, status change, and completion
Service History (/api/service-history*) Table exists (0 rows), no endpoints PARTIALLY IMPLEMENTED None servicehistory Extend servicehistory with snapshot columns & finalamount; add unique ticketid; build 4 GET endpoints
Service Catalogue (/api/service-catalogue*) Not implemented MISSING None None Create servicecatalogue table; build 6 endpoints (no auto-pricing on tickets)
Dashboard (/api/dashboard/\*) summary & tickets (broken 403, no date filters) PARTIALLY IMPLEMENTED GetDashboardSummaryEndpoint.cs, GetDashboardTicketsEndpoint.cs tickets, customers, cycles, statuses Fix role claims; add date-range filters; add service-statistics, recent-activities, upcoming-jobs 13. File-by-File Modification Mapping
Phase File Path Action Required Changes

1. Auth & Security appsettings.json Modify Remove hardcoded secrets; move to User Secrets / env vars (and rotate exposed credentials).
1. Auth & Security Services/Authentication/JwtService.cs Modify Accept IEnumerable<string> roles and emit ClaimTypes.Role claims.
1. Auth & Security Services/Authentication/IJwtService.cs Modify Update GenerateToken signature to include roles.
1. Auth & Security Features/Authentication/Login/LoginEndpoint.cs Modify Pass roles to GenerateToken; handle nullable user.Email safely.
1. Auth & Security Features/Test/jwt/JwtTestEndpoint.cs Remove/Disable Remove or gate behind Development environment only (AllowAnonymous token minting is P0).
1. Auth & Security Features/Test/PasswordHash/PasswordHashTestEndpoint.cs, Features/Authentication/Temp.cs Remove/Disable Remove anonymous test endpoints from production builds.
1. Auth & Security Features/Users/\* (Create, Get, Update, Delete) Modify Remove AllowAnonymous(), restrict to Roles("Admin"); convert DeleteUserEndpoint to soft deactivation.
1. Auth & Security Features/DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs Modify Remove AllowAnonymous(), restrict to Admin.
1. Customers Features/Customers/CreateCustomer/CreateCustomerEndpoint.cs Modify Remove AllowAnonymous(), return 201 Created, handle duplicate phone/email cleanly.
1. Bicycles Features/Cycles/CreateCycle/_, GetCycle/_, GetCycleServiceInfo/\* Modify Remove AllowAnonymous(), add Brand + optional spec fields, add pagination/search, remove hardcoded status GUIDs.
1. Tickets Features/Tickets/GetTickets/_, CreateTicket/_, UpdateTicket/_, GetAssignedTickets/_ Modify Remove AllowAnonymous() on GET /api/tickets; add pagination/filtering; scope Technician access; prevent editing completed tickets in PUT; remove AllowAnonymous().
1. Dashboard Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs Modify Add date-range query parameters (Today, 7d, 30d, ThisMonth, Custom, AllTime) and support Technician/Employee role.
1. Dashboard Features/DashBoards/GetTickets/GetDashboardTicketsEndpoint.cs Reuse/Modify Either deprecate or align with recent-activities / date filters.
1. New Files Required (Proposed — Do Not Create Yet)
   Phase 2 (DB & DTO Foundation): SQL migration scripts in Data/Migrations/ for cycles columns, tickets completion columns, ticketstatushistory, servicehistory snapshot columns, servicecatalogue, indexes, and statuses/roles alignment. Shared PagedRequest/PagedResponse<T> DTOs in Common/Pagination/.
   Phase 3 (Customers): Features/Customers/{GetCustomers,GetCustomerById,UpdateCustomer,DeactivateCustomer,GetCustomerCycles,GetCustomerServiceHistory}/_.
   Phase 4 (Bicycles): Features/Cycles/{GetCycleById,UpdateCycle,DeactivateCycle,GetCycleServiceHistory}/_.
   Phase 5 (Tickets): Features/Tickets/{AssignTicket,UpdateTicketStatus,CompleteTicket}/_ (with TicketStateMachine validator).
   Phase 6 (Service History): Features/ServiceHistory/{GetServiceHistory,GetServiceHistoryById}/_.
   Phase 7 (Service Catalogue): Features/ServiceCatalogue/{GetCatalogue,GetCatalogueById,CreateCatalogueItem,UpdateCatalogueItem,DeactivateCatalogueItem,GetCategories}/_.
   Phase 8 (Dashboard): Features/DashBoards/{GetServiceStatistics,GetRecentActivities,GetUpcomingJobs}/_.
1. PostgreSQL Migration Plan and Risks
   Risk Area What Could Go Wrong Affected Data / Feature Pre-Migration Verification / Cleanup Rollback Possible?
   cycles.brand NOT NULL Adding brand VARCHAR(100) NOT NULL will fail on the 19 existing rows. cycles table, POST/GET /api/cycles Add nullable first or DEFAULT 'Unknown', backfill, then SET NOT NULL. Yes (drop column)
   cycles.customerid & serialnumber NOT NULL Spec requires mandatory CustomerId and SerialNumber. Currently 0 nulls/duplicates exist, so safe now, but concurrent writes could violate. cycles table Re-verify 0 nulls/duplicates in migration transaction before ALTER COLUMN SET NOT NULL. Yes (DROP NOT NULL)
   tickets unassigned rows 1 In Progress and 1 Completed ticket have assigneeid IS NULL. CompleteTicket, tickets queries Keep assigneeid nullable in DB for historical rows; enforce non-null in app logic for new assignments/completions. N/A
   roles naming (Employee vs Technician) DB has Employee; spec says Technician. Renaming breaks existing LoginEndpoint / GetCycleServiceInfo checks. Auth, Dashboard, Ticket assignment Decide whether to rename Employee -> Technician or map both in authorization policy. Yes
   servicehistory snapshot & uniqueness Adding UNIQUE (ticketid) fails if duplicate ticketids exist (currently 0 rows, so safe). servicehistory Safe while 0 rows; add customerid, finalamount NUMERIC(12,2), snapshot text columns. Yes
   Column casing & Dapper PostgreSQL columns are lowercase (customerid), Dapper maps case-insensitively to PascalCase C# properties. Keep snake/lowercase in PG. All Dapper queries Maintain consistent column aliases in SQL. N/A
   Timestamps All existing tables use timestamptz (NOW()). All new tables/columns Use timestamptz consistently for all new date/time columns. N/A
1. Critical Security Issues (Prioritized)
   [P0] Exposed Secrets in appsettings.json: Production/Neon DB credentials, Gmail SMTP password, and JWT secret are committed in appsettings.json. Immediate action required: rotate all credentials and move to environment variables / secret manager.
   [P0] Anonymous JWT Minting Endpoint: GET /api/test/jwt (JwtTestEndpoint.cs) allows any unauthenticated caller to obtain a valid JWT.
   [P0] Missing ClaimTypes.Role in JWT: JwtService.cs omits role claims, breaking all role-based checks.
   [P0] Unauthenticated PII & Write Endpoints: POST /api/users, GET /api/users, PUT /api/users/{id}, DELETE /api/users/{id}, POST /api/customers, POST /api/cycles, GET /api/cycles, GET /api/tickets, GET /api/demo-requests all use AllowAnonymous().
   [P1] No Technician Resource Scoping: Authenticated technicians can read (GET /api/tickets/{id}) and modify (PUT /api/tickets/{id}) tickets not assigned to them.
1. Dependencies and Implementation Order
   Phase 1: Security & Auth Foundation (rotate secrets, fix JwtService role claims, remove/gate Test endpoints, lock down AllowAnonymous() endpoints).
   Phase 2: Database Migrations & Shared DTOs (alter cycles, tickets, servicehistory; create ticketstatushistory & servicecatalogue; add FK indexes; add pagination DTOs).
   Phase 3: Customer Management (CRUD + soft-deactivate + customer cycles/history).
   Phase 4: Bicycle Management (CRUD + soft-deactivate + Brand & spec fields + service history).
   Phase 5: Ticket Lifecycle & Completion (paginated list, assign, status transition state machine, transactional complete with manual FinalAmount).
   Phase 6: Service History & Status History (4 GET endpoints reading snapshot data).
   Phase 7: Service Catalogue (6 database-backed CRUD/category endpoints, decoupled from ticket pricing).
   Phase 8: Dashboard (summary, service-statistics, recent-activities, upcoming-jobs with date-range filters).
   Phase 9: Angular Integration Alignment (verify frontend contracts against new paginated/secured endpoints).
   Phase 10: Testing & Deployment Readiness (integration tests, security verification, production config hardening).
1. Testing Checklist
   Auth & Security: Verify JWT contains ClaimTypes.Role; verify 401 on all protected routes without token; verify 403 when Technician calls Admin-only routes (/api/users, /api/customers/{id}/deactivate, etc.) or accesses unassigned tickets; verify /api/test/jwt is removed/disabled.
   Customers & Cycles: Verify walk-in customer + cycle creation; verify 409 Conflict on duplicate SerialNumber; verify soft-deactivation (IsActive = false) retains tickets and history.
   Tickets & Completion: Verify invalid status transitions return 400; verify POST /api/tickets/{id}/complete requires assigned technician + valid manual FinalAmount >= 0, creates 1 servicehistory snapshot + ticketstatushistory row atomically, and locks the ticket against subsequent PUT/PATCH edits.
   Dashboard & Catalogue: Verify all 6 date-range presets on dashboard endpoints; verify catalogue deactivation does not affect historical tickets.
1. Unverified Items and Access Limitations
   Angular Frontend: The Angular frontend repository is maintained separately and is not present in /Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application, so frontend API usage and whether it hardcodes service catalogue items could not be verified.
   Approved Spec File: cycle-maintenance-final-spec.md in the repo is empty (0 bytes); the specification in the Phase 00 prompt was used as the authoritative target.
   Runtime Endpoint Execution: Live HTTP endpoints were not executed against the running app (read-only audit only); endpoint behavior was verified by static code inspection + live PostgreSQL schema/data inspection.
1. Final Readiness Assessment
   Current State: Not Ready (P0 security exposures, broken role claims in JWT, missing core schema columns/tables, and unimplemented ticket completion / service history / catalogue workflows).
   Recommended Next Step: Obtain explicit approval to proceed to Phase 01 (Security & Auth Foundation) and Phase 02 (PostgreSQL Schema Migrations), starting with credential rotation and JWT role claim fixes.
