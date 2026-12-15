PHASE 01 — SECURITY & AUTHENTICATION FOUNDATION: IMPLEMENTATION PLAN

Mode: Planning Only — No source files, database objects, or configurations have been modified.

1. Security Issue Inventory
   ID Priority Issue Evidence
   SEC-01 P0 Plaintext database connection string, SMTP credentials, and JWT signing secret committed in source control appsettings.json
   SEC-02 P0 Anonymous endpoint mints valid signed JWTs for a hardcoded user GUID (GET /api/test/jwt) JwtTestEndpoint.cs
   SEC-03 P0 JwtService.GenerateToken omits role claims (ClaimTypes.Role), causing CurrentUserService.Role to always return null and breaking all role checks JwtService.cs, CurrentUserService.cs
   SEC-04 P0 User management CRUD (POST/GET/PUT/DELETE /api/users\*) is AllowAnonymous() CreateUserEndpoint.cs, GetUserEndpoint.cs, UpdateUserEndpoint.cs, DeleteUserEndpoint.cs
   SEC-05 P0 Business PII/write endpoints are AllowAnonymous() (POST /api/customers, POST /api/cycles, GET /api/cycles, GET /api/tickets, GET /api/demo-requests) CreateCustomerEndpoint.cs, CreateCycleEndpoint.cs, GetCyclesEndpoint.cs, GetTicketsEndpoint.cs, GetDemoRequestsEndpoint.cs
   SEC-06 P0 Raw account activation token logged to stdout (Console.WriteLine) in CreateUserEndpoint CreateUserEndpoint.cs
   SEC-07 P1 Technicians/Employees can read (GET /api/tickets/{TicketId}) and modify (PUT /api/tickets/{TicketId}) tickets not assigned to them GetTicketById.cs, UpdateTicketEndpoint.cs
   SEC-08 P1 Anonymous diagnostic/hashing test endpoints exposed in all environments (/api/test/password-hash, /api/test/password-hash-temp, /api/test/database) PasswordHashTestEndpoint.cs, Temp.cs, DatabaseTestEndpoint.cs
   SEC-09 P1 LoginEndpoint passes user.Email! to GenerateToken even though users.email is nullable in PostgreSQL LoginEndpoint.cs
   SEC-10 P1 Role name mismatch (Employee in DB vs Technician in specification) & DeleteUserEndpoint performs hard delete without transaction GetDashboardSummaryEndpoint.cs, DeleteUserEndpoint.cs
2. Exact Affected File Paths
   Cycle App/Cycle App/appsettings.json
   Cycle App/Cycle App/Program.cs
   Cycle App/Cycle App/Services/Authentication/IJwtService.cs
   Cycle App/Cycle App/Services/Authentication/JwtService.cs
   Cycle App/Cycle App/Services/Authentication/ICurrentUserService.cs
   Cycle App/Cycle App/Services/Authentication/CurrentUserService.cs
   Cycle App/Cycle App/Features/Authentication/Login/LoginEndpoint.cs
   Cycle App/Cycle App/Features/Authentication/Temp.cs
   Cycle App/Cycle App/Features/Test/jwt/JwtTestEndpoint.cs
   Cycle App/Cycle App/Features/Test/PasswordHash/PasswordHashTestEndpoint.cs
   Cycle App/Cycle App/Features/Test/DatabaseTestEndpoint.cs
   Cycle App/Cycle App/Features/Test/TestEndpoint.cs
   Cycle App/Cycle App/Features/Users/Createuser/CreateUserEndpoint.cs
   Cycle App/Cycle App/Features/Users/Getuser/GetUserEndpoint.cs
   Cycle App/Cycle App/Features/Users/Updateuser/UpdateUserEndpoint.cs
   Cycle App/Cycle App/Features/Users/Deleteuser/DeleteUserEndpoint.cs
   Cycle App/Cycle App/Features/Customers/CreateCustomer/CreateCustomerEndpoint.cs
   Cycle App/Cycle App/Features/Cycles/CreateCycle/CreateCycleEndpoint.cs
   Cycle App/Cycle App/Features/Cycles/GetCycle/GetCyclesEndpoint.cs
   Cycle App/Cycle App/Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs
   Cycle App/Cycle App/Features/DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs
   Cycle App/Cycle App/Features/Tickets/GetTickets/GetTicketsEndpoint.cs
   Cycle App/Cycle App/Features/Tickets/GetTickets/GetTicketById.cs
   Cycle App/Cycle App/Features/Tickets/UpdateTicket/UpdateTicketEndpoint.cs
   Cycle App/Cycle App/Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs
   Cycle App/Cycle App/Features/DashBoards/GetTickets/GetDashboardTicketsEndpoint.cs
3. Current Behavior vs. Required Behavior
   Area Current Behavior Required Behavior
   Secrets & Config DB password, SMTP password, and JWT secret stored in plaintext in appsettings.json. Empty/placeholder values in appsettings.json; real secrets injected via .NET User Secrets (dev) and environment variables (prod).
   JWT Claims Token contains sub, email, ClaimTypes.Name. email uses user.Email! (unsafe if null). No role claims. Token includes sub, ClaimTypes.Name, optional email (only if non-null/non-empty), and one ClaimTypes.Role claim per active role.
   Current User CurrentUserService.Role returns null for all requests. Returns primary role, plus helper properties/methods (Roles, IsAdmin, IsTechnician) supporting multi-role & Employee/Technician mapping.
   Test Endpoints /api/test/jwt, /api/test/password-hash, /api/test/password-hash-temp, /api/test/database are AllowAnonymous(). Remove /api/test/jwt and /api/test/password-hash-temp; restrict /api/test/password-hash and /api/test/database to Admin (or Development-only).
   Endpoint Auth 10+ business/user endpoints use AllowAnonymous(). Only login, activate, forgot-password, reset-password, POST /api/demo-requests, and GET /api/test (health) are anonymous.
   Ticket Access Any authenticated user can GET /api/tickets/{id} or PUT /api/tickets/{id} for any ticket; GET /api/tickets is anonymous. Admin sees/edits all tickets. Technician (Employee) only sees/updates tickets where AssigneeId == CurrentUser.UserId.
   User Lifecycle CreateUserEndpoint sets IsActive = TRUE and prints activation token to Console.WriteLine. DeleteUserEndpoint hard-deletes rows. CreateUserEndpoint restricted to Admin, removes Console.WriteLine of token, sets IsActive per activation flow (or false until activated if email is sent). DeleteUserEndpoint soft-deactivates (IsActive = FALSE).
4. Proposed Changes for Each File
   appsettings.json (P0): Replace ConnectionStrings:DefaultConnection, Email:Password, and Jwt:Secret with empty strings ("") so startup fails fast if secrets are not provided via User Secrets / env vars.
   Program.cs (P0/P1):
   P0: Remove Console.WriteLine secret diagnostics (lines 183-187).
   P1: Add authorization policies in AddAuthorization(options => ...) for AdminOnly (Admin) and TechnicianOrAdmin (Admin, Technician, Employee). Ensure RoleClaimType = ClaimTypes.Role in TokenValidationParameters.
   P1: Enforce HTTPS / Swagger gating (e.g., app.UseSwaggerGen() only in Development or behind config flag).
   Services/Authentication/IJwtService.cs & JwtService.cs (P0):
   Change signature to string GenerateToken(Guid userId, string? email, string firstName, IEnumerable<string> roles).
   Only add JwtRegisteredClaimNames.Email claim if !string.IsNullOrWhiteSpace(email).
   Add new Claim(ClaimTypes.Role, role) for each distinct non-empty role.
   Services/Authentication/ICurrentUserService.cs & CurrentUserService.cs (P0/P1):
   Add IReadOnlyList<string> Roles, bool IsAdmin, and bool IsTechnician (treating "Technician" and "Employee" as technician-equivalent during transition).
   Keep Role returning the first ClaimTypes.Role claim for backward compatibility.
   Features/Authentication/Login/LoginEndpoint.cs (P0/P1):
   Pass user.Email (nullable, no !) and roles.Select(r => r.Name) to \_jwtService.GenerateToken(...).
   Preserve existing Argon2id verification, IsActive check, RoleResponse/GroupResponse payload, and IST ExpiresAt.
   Features/Test/jwt/JwtTestEndpoint.cs & Features/Authentication/Temp.cs (P0):
   Delete both files (or if kept temporarily for local dev, guard with if (!Env.IsDevelopment()) ThrowError(...) and remove AllowAnonymous(), though removal is strongly recommended).
   Features/Test/PasswordHash/PasswordHashTestEndpoint.cs & DatabaseTestEndpoint.cs (P1):
   Remove AllowAnonymous() and restrict to Roles("Admin") (or remove PasswordHashTestEndpoint entirely). Keep TestEndpoint.cs (GET /api/test) as a minimal health check.
   Features/Users/Createuser/CreateUserEndpoint.cs (P0/P1):
   P0: Remove AllowAnonymous(), add Roles("Admin"). Remove Console.WriteLine of activationToken.
   P1: Review IsActive behavior: if Password is supplied by Admin at creation, either keep IsActive = TRUE and skip generating unused activation tokens, or set IsActive = FALSE and email the activation link via IEmailService. (Preserve existing request DTO contract.)
   Features/Users/Getuser/GetUserEndpoint.cs & Updateuser/UpdateUserEndpoint.cs (P0):
   Remove AllowAnonymous(), add Roles("Admin").
   Features/Users/Deleteuser/DeleteUserEndpoint.cs (P0/P1):
   P0: Remove AllowAnonymous(), add Roles("Admin").
   P1: Change from hard DELETE FROM Users (which fails with FK violation if user has tickets/audit history) to UPDATE Users SET IsActive = FALSE, UpdatedAt = NOW() WHERE Id = @UserId (soft deactivation).
   Features/Customers/CreateCustomer/CreateCustomerEndpoint.cs (P0):
   Remove AllowAnonymous(), add Roles("Admin", "Technician", "Employee").
   Features/Cycles/CreateCycle/CreateCycleEndpoint.cs & GetCycle/GetCyclesEndpoint.cs (P0):
   Remove AllowAnonymous(), add Roles("Admin", "Technician", "Employee").
   Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs (P1):
   Restrict to Roles("Admin", "Technician", "Employee") and update role checks to use \_currentUser.IsAdmin / \_currentUser.IsTechnician.
   Features/DemoRequests/GetDemoRequests/GetDemoRequestsEndpoint.cs (P0):
   Remove AllowAnonymous(), add Roles("Admin"). (POST /api/demo-requests remains AllowAnonymous() for public demo booking.)
   Features/Tickets/GetTickets/GetTicketsEndpoint.cs (P0/P1):
   P0: Remove AllowAnonymous(), add Roles("Admin", "Technician", "Employee").
   P1: If !\_currentUser.IsAdmin, filter WHERE t.AssigneeId = @UserId so technicians only see their own tickets.
   Features/Tickets/GetTickets/GetTicketById.cs (P1):
   Add Roles("Admin", "Technician", "Employee"). If !\_currentUser.IsAdmin and ticket.AssigneeId != \_currentUser.UserId, return 403 Forbidden.
   Features/Tickets/UpdateTicket/UpdateTicketEndpoint.cs (P1):
   Add Roles("Admin", "Technician", "Employee"). Before updating, check ticket existence & if !\_currentUser.IsAdmin verify AssigneeId == \_currentUser.UserId (return 403 Forbidden otherwise). Also prevent technicians from reassigning AssigneeId to another user.
   Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs & GetTickets/GetDashboardTicketsEndpoint.cs (P1):
   Replace raw string "Employee" checks with \_currentUser.IsAdmin and \_currentUser.IsTechnician so both "Employee" and "Technician" roles work seamlessly.
5. Recommended Role Mapping & Impact on Existing Users
   Current DB State: roles table contains Admin and Employee (5 rows in userroles).
   Recommended Strategy (Zero-Downtime Backward-Compatible Mapping):
   Phase 01 (Code-level): Treat "Employee" and "Technician" as equivalent in CurrentUserService.IsTechnician and FastEndpoints Roles("Admin", "Technician", "Employee") / policy "TechnicianOrAdmin".
   Phase 02 (DB Migration): Optionally seed/rename "Employee" -> "Technician" in roles once the Angular frontend is aligned.
   Impact on Existing Users: Zero breaking impact. Existing users with Employee role in userroles immediately gain working access to Dashboard, Assigned Tickets, and scoped Ticket/Cycle endpoints as soon as JwtService emits ClaimTypes.Role.
6. Endpoint-by-Endpoint Authorization Matrix
   Endpoint Current Auth Target Auth Allowed Roles / Rules
   POST /api/auth/login Anon Anon Public
   POST /api/auth/activate Anon Anon Public (valid token required)
   POST /api/auth/forgot-password Anon Anon Public (rate-limited)
   POST /api/auth/reset-password/{token} Anon Anon Public (rate-limited, valid token)
   POST /api/demo-requests Anon Anon Public lead capture
   GET /api/demo-requests Anon JWT Admin
   POST/GET/PUT/DELETE /api/users* Anon JWT Admin
   POST /api/customers Anon JWT Admin, Technician / Employee
   POST /api/cycles, GET /api/cycles Anon JWT Admin, Technician / Employee
   GET /api/cycles/{CycleId}/service-info JWT JWT Admin, Technician / Employee
   GET /api/tickets Anon JWT Admin (all), Technician/Employee (assigned only)
   GET /api/tickets/{TicketId} JWT JWT Admin (any), Technician/Employee (assigned only → else 403)
   POST /api/tickets JWT JWT Admin, Technician / Employee
   PUT /api/tickets/{TicketId} JWT JWT Admin (any), Technician/Employee (assigned only → else 403)
   GET /api/tickets/assigned JWT JWT Admin, Technician / Employee
   GET /api/dashboard/summary, /tickets JWT JWT Admin, Technician / Employee
   GET /api/misc/* JWT JWT Admin, Technician / Employee (roles/groups → Admin recommended)
   GET /api/test Anon Anon Minimal health check
   GET /api/test/authenticated JWT JWT Any authenticated user (Dev/Admin)
   GET /api/test/database, /password-hash Anon JWT Admin (or remove)
   GET /api/test/jwt, /password-hash-temp Anon REMOVED Delete endpoints
7. Configuration and Credential-Rotation Plan
   Rotate Exposed Credentials Immediately (Manual Ops Step):
   Rotate Neon PostgreSQL neondb_owner password in Neon console.
   Revoke/regenerate Gmail App Password for SMTP (Email:Password).
   Generate a new >= 256-bit random Jwt:Secret (invalidating any tokens previously minted by /api/test/jwt).
   Local Development Setup:
   Use dotnet user-secrets (project already defines <UserSecretsId>27104ea9-f1cb-4318-8b23-f374d8adf37f</UserSecretsId> in Cycle App.csproj) for ConnectionStrings:DefaultConnection, Email:Password, and Jwt:Secret.
   Production / Container Setup:
   Inject ConnectionStrings**DefaultConnection, Email**Password, and Jwt\_\_Secret via hosting platform environment variables (e.g., Render/Docker/Fly).
   Sanitize appsettings.json: Replace secret values with "" so no secrets remain in Git.
8. Test Cases for Authentication, Authorization, and Regression
   ID Category Test Case Expected Result
   T-01 Auth POST /api/auth/login with valid Admin credentials 200 OK; JWT contains sub, ClaimTypes.Name, and ClaimTypes.Role = "Admin".
   T-02 Auth POST /api/auth/login for user with Email = null (phone login) 200 OK; no NullReferenceException; JWT generated without email claim.
   T-03 Auth POST /api/auth/forgot-password & reset-password/{token} 200 OK; existing password reset flow works end-to-end.
   T-04 Security GET /api/test/jwt & GET /api/test/password-hash-temp 404 Not Found (endpoints removed).
   T-05 Security Unauthenticated calls to /api/users, /api/customers, /api/cycles, /api/tickets, /api/demo-requests (GET) 401 Unauthorized with ApiErrorResponse.
   T-06 AuthZ Technician (Employee) calls GET/POST/PUT/DELETE /api/users or GET /api/demo-requests 403 Forbidden.
   T-07 AuthZ Technician (Employee) calls GET /api/dashboard/summary and GET /api/dashboard/tickets 200 OK with Role = "Employee" and scoped counts/tickets (previously 403).
   T-08 AuthZ Technician calls GET /api/tickets/{id} or PUT /api/tickets/{id} for a ticket assigned to another user 403 Forbidden.
   T-09 AuthZ Technician calls GET /api/tickets 200 OK returning only tickets assigned to that technician.
   T-10 AuthZ Admin calls GET /api/tickets/{id}, PUT /api/tickets/{id}, GET /api/users, GET /api/dashboard/summary 200 OK.
9. Implementation Order and Dependencies
   Step 1 (Credential & Config Hygiene): Rotate secrets out-of-band, configure dotnet user-secrets, sanitize appsettings.json.
   Step 2 (JWT & CurrentUser): Update IJwtService, JwtService, ICurrentUserService, CurrentUserService, LoginEndpoint, and Program.cs (RoleClaimType + policies).
   Step 3 (Remove Dangerous Test Endpoints): Delete JwtTestEndpoint.cs and Temp.cs; lock down remaining Features/Test/_ endpoints.
   Step 4 (Lock Down Anonymous Endpoints): Update Features/Users/_, Features/Customers/_, Features/Cycles/_, Features/DemoRequests/GetDemoRequests/_, Features/Tickets/GetTickets/_.
   Step 5 (Ticket Resource Scoping & Dashboard Alignment): Add AssigneeId ownership checks in GetTicketById.cs, UpdateTicketEndpoint.cs, GetTicketsEndpoint.cs; update Dashboard and GetCycleServiceInfoEndpoint to use IsAdmin/IsTechnician.
   Step 6 (Verification): Run build (dotnet build) and execute test suite T-01 through T-10.
10. Risks and Rollback Considerations
    Risk 1 — Frontend Calls Previously Anonymous Endpoints Without Token: If the Angular app calls GET /api/cycles, GET /api/tickets, or POST /api/customers before attaching the Bearer token, those calls will now receive 401 Unauthorized. Mitigation: Verify Angular HTTP interceptor attaches Authorization: Bearer <token> on all authenticated routes.
    Risk 2 — Startup Failure After Secret Removal: Clearing appsettings.json will cause Program.cs / DbConnectionFactory to throw at startup if User Secrets or environment variables are missing. Mitigation: Configure User Secrets / env vars before deploying/running the updated appsettings.json.
    Risk 3 — Soft-Delete Behavior on DELETE /api/users/{id}: Changing DeleteUserEndpoint to set IsActive = FALSE preserves audit/ticket FKs; existing GetUserEndpoint still returns inactive users unless filtered (verify whether UI expects inactive users visible with isActive: false).
    Rollback: All code changes are isolated to C# endpoints/services/config (no DB schema changes in Phase 01) and can be reverted cleanly via git revert if needed—except credential rotation, which is one-way and must remain rotated.

Stopped as instructed. Please review and approve this Phase 01 plan before any files or configurations are modified.
