Cycle Maintenance — Master Implementation Roadmap

1. Purpose and authority
   This roadmap defines the planned implementation sequence for the Cycle Maintenance application (.NET backend, PostgreSQL/Neon database and Angular frontend). The approved cycle-maintenance-final-spec.md remains the authoritative functional specification. This roadmap does not independently authorize source code changes, database execution or deployment. Each implementation prompt must explicitly define its authorized scope.

Use the existing workspace and existing implementation-prompts/ directory. Resolve actual repository paths before editing; do not create a duplicate workspace or prompt directory. Reuse existing implementations wherever compatible. Preserve historical reports and migration files. 2. Approved technical principles

- Store only the final manually entered service amount; do not introduce automatic charge calculation without approval.
- Require bicycle brand, model and serial number in the target API. Other specifications are optional. Preserve legacy nullable brand/serial values until a separately approved constraint migration; never invent backfill values.
- Completed tickets are permanently locked and cannot be reopened.
- Customers and bicycles must support soft deactivation, never permanent deletion.
- Preserve the existing Employee role and map it to technician behavior; do not introduce a new role as a side effect.
- Enforce authorization server-side, minimize PII exposure and keep credentials in local secret storage, not committed configuration.
- Use database transactions for multi-record operations, particularly ticket completion and service-history snapshots.
- Use isolated staging/dry-run databases for migration testing. Production changes require explicit approval, verified backup and recovery planning.
- Integrate Angular features only after their backend contracts pass validation.

3. Planned implementation sequence
   The filenames below are proposed logical work packages. Reuse existing prompt files where their scope matches; do not overwrite historical prompts merely to normalize naming. Split or combine packages only when justified and record the decision. Numbering is not evidence of completion.
   Package Planned prompt filename Scope and acceptance gate
   00 00-schema-verification.md Read-only file-by-file mapping of schema, endpoints, reusable files, gaps and migration risks against the approved specification. No edits.
   01 01-authentication-security.md JWT roles, real authentication, authorization, unsafe endpoint access and PII; positive and negative security tests.
   02 02-database-migrations.md Prepare and review versioned migrations, verify canonical schema, test on isolated backup/staging database, validate legacy records and recovery procedure.
   03.2 03.2-user-and-technician-management.md User lifecycle, technician mapping, service-centre membership, authorization and deactivation behavior; verify token handling for inactive users.
   03.3 03.3-customer-management.md Customer CRUD contracts, validation, soft deactivation, search and relationship integrity.
   03.4 03.4-customer-and-user-api-acceptance.md Integration tests, role matrix, error contracts and legacy compatibility.
   04.1 04.1-bicycle-api-implementation.md Bicycle create/read/update/deactivate, ownership and mandatory target fields; preserve legacy records.
   04.2 04.2-bicycle-validation-and-acceptance.md Validation, ownership, authorization and legacy compatibility tests.
   05.1 05.1-ticket-creation-and-retrieval.md Ticket creation, detail/list contracts, filtering and relationship validation.
   05.2 05.2-technician-assignment.md Authorized assignment/reassignment, service-centre eligibility and assignment history.
   05.3 05.3-ticket-status-lifecycle.md Allowed transitions, cancellation rules, status history and authorization.
   05.4 05.4-ticket-completion-and-locking.md Atomic completion, manually entered final amount, completion details, immutable snapshot and permanent lock; coordinate with Phase 06.
   05.5 05.5-ticket-acceptance.md Lifecycle, concurrency, rollback, duplicate completion and locked-ticket tests.
   06.1 06.1-service-history-snapshot.md Implement or verify snapshot persistence and retrieval; integrate with completion transaction without duplicate writers.
   06.2 06.2-service-history-acceptance.md Snapshot immutability, authorization, historical accuracy and retrieval tests.
   07.1 07.1-service-catalogue.md Database-backed categories and services, approved management operations and validation.
   07.2 07.2-service-catalogue-acceptance.md Catalogue contracts, permissions and inactive-record behavior.
   08.1 08.1-dashboard-aggregation.md Real aggregation queries, date filtering, timezone handling and role/service-centre scope.
   08.2 08.2-dashboard-acceptance.md Compare totals with controlled database records, test boundaries and empty results.
   09.1 09.1-angular-auth-and-users.md Authentication, guards, user and technician integration.
   09.2 09.2-angular-customers-and-bicycles.md Customer and bicycle API integration, forms and error handling.
   09.3 09.3-angular-tickets.md Ticket lifecycle, assignment, completion and locked-state UI.
   09.4 09.4-angular-history-and-catalogue.md Service history and catalogue integration.
   09.5 09.5-angular-dashboard.md Real dashboard data, filters, loading and empty/error states.
   09.6 09.6-angular-mock-removal-and-validation.md Remove verified feature mocks, validate builds, routes and regressions.
   10.1 10.1-end-to-end-validation.md Full workflow with controlled real database records; role and failure-path testing.
   10.2 10.2-production-readiness-audit.md Security, configuration, secrets, migration readiness, backups and deployment checklist.
   10.3 10.3-production-migration-and-deployment.md Separately authorized production migration/deployment, smoke tests and recovery checks.

The roadmap contains three foundational work packages and 25 detailed functional/integration/release packages. Additional audit, correction or migration sub-prompts may be required. Existing historical numbering takes precedence over these proposed filenames. 4. Execution and acceptance rules
Before each package, inspect the approved specification, this roadmap, actual files, previous reports and applicable schema. Identify dependencies and conflicts. Stop for clarification when a required decision is missing. Do not expand the scope silently.

For each authorized implementation, document files reused, modified and created; API and schema changes; commands executed; test results; and any deviations. Test success and failure paths, authorization, validation, data integrity and regressions as applicable. A build alone is not sufficient evidence of functional acceptance. Never claim a test passed if it was not executed.

Do not advance past a failed mandatory acceptance gate. If blocked, record the blocker and propose a narrowly scoped corrective prompt. Do not commit, push, deploy or execute production migrations unless explicitly authorized. 5. Mandatory instruction for every future prompt
Include the following block verbatim in every new implementation, audit, corrective, testing or deployment prompt:
Mandatory roadmap maintenance

Locate and read implementation-prompts/IMPLEMENTATION-ROADMAP.md and the approved implementation specification before beginning. Use the existing workspace. Confirm the requested scope, dependencies and acceptance criteria against actual project evidence.

At the end of the task, append a dated entry to the roadmap's Execution Log describing the prompt executed, authorized scope, actual work performed, files affected, validation evidence, unresolved risks, decisions and proposed next action. Record blocked, partial and failed outcomes as accurately as successful outcomes. Preserve earlier entries and the approved roadmap. Do not silently change requirements or mark unverified work complete.

For read-only audits, the roadmap log update is documentation-only; do not modify application code or databases. If the prompt prohibits all file writes, return the proposed log entry instead and request authorization to append it.

Include the roadmap update in the final execution report, with its exact path. Do not claim it was updated unless the write was verified. If the roadmap is missing or inaccessible, report the blocker rather than creating a duplicate or guessing its contents.

6. Execution Log
   Append entries chronologically using the following template. This section intentionally starts without historical progress entries. Backfill only from verified reports when explicitly requested.
   Entry template

- Date and time (with timezone):
- Prompt filename / work package:
- Authorized scope:
- Outcome: PASS / PARTIAL / FAIL / BLOCKED / PREPARATION ONLY
- Work performed:
- Files inspected, reused, modified or created:
- Database target and changes (or none):
- Validation commands and actual results:
- Evidence/report paths:
- Decisions and deviations:
- Unresolved risks or blockers:
- Proposed next action:
  End of baseline roadmap. Preserve the plan above; append execution entries below as work proceeds.

### Execution Entry — Phase 03.2 (Reconciled Prior Reported Baseline)
- Date and time (with timezone): 2026-12-14T18:50:00+05:30
- Prompt filename / work package: `03.2-user-and-technician-management.md` (prior reported results)
- Authorized scope: Canonical user/technician management, soft-deactivation, centralized JWT DB validation, activation email delivery, and isolated `TEST_SECONDARY` test fixture.
- Outcome: PASS *(prior reported results, not re-executed as part of Phase 03.3)*
- Work performed: Implemented `TokenUserValidationService`, `UserLifecycleHelper`, soft-deactivation (`DELETE` & `PUT IsActive=false`), default `'MAIN'` `UserServiceCenters`, explicit lock ordering in `ResetPasswordEndpoint`/`ActivateAccountEndpoint`, and post-commit activation email delivery.
- Files inspected, reused, modified or created: 23 files committed in `d48c6fb` (`17` modified, `6` new including `Fixtures/seed-test-secondary-service-center.sql`).
- Database target and changes (or none): `cycle_maintenance_test` received idempotent `TEST_SECONDARY` row; zero schema/grant changes.
- Validation commands and actual results: Prior reported `54/54` tests passed, `0` build errors, `0` vulnerable NuGet packages.
- Evidence/report paths: `docs/audit-reports/03.2-user-and-technician-management-report.md`
- Decisions and deviations: Activation resend endpoint deferred to Phase 03.8; Angular `/activate` UI deferred to Phase 04.
- Unresolved risks or blockers: Concurrent ticket assignment vs technician eligibility race carried forward to Phase 03.4; JWT invalidation after password reset/role restoration carried forward to Phase 03.8.
- Proposed next action: Execute Phase 03.3 Customer & Bicycle Management.

### Execution Entry — Phase 03.3
- Date and time (with timezone): 2026-12-14T20:32:00+05:30
- Prompt filename / work package: `03.3-customer-and-bicycle-management.md`
- Authorized scope: Canonical customer and bicycle CRUD, soft-deactivation, `Brand`/`Model`/`SerialNumber` validation, legacy nullable `Brand`/`SerialNumber` compatibility, automated tests, and documentation on `feature/phase-03-canonical-backend`.
- Outcome: PASS
- Work performed: Implemented paginated/filtered/sorted `GET /api/customers`, `GET /api/customers/{id}`, `PUT /api/customers/{id}`, `DELETE /api/customers/{id}`, updated `POST /api/customers` (`CustomerProfiles`); implemented `GET /api/cycles/{id}`, `PUT /api/cycles/{id}`, `DELETE /api/cycles/{id}`, updated `POST /api/cycles` (required `Brand`/`Model`/`SerialNumber` + customer `FOR SHARE`), `GET /api/cycles`, `GetCycleServiceInfoEndpoint`, `Features/Misc/GetCustomers`, `Features/Misc/GetCustomerCycles`, and Dapper `DateOnlyTypeHandler`. Added 8 integration/security tests in `CustomerAndBicycleLifecycleTests.cs`.
- Files inspected, reused, modified or created: 16 modified files + 10 new files (`CustomerAndBicycleLifecycleTests.cs`, customer/bicycle endpoints and DTOs).
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`cycle_app_test_runtime`); zero schema, grant, or frozen migration changes; zero `cycle_maintenance_dev` or Neon writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `11` pre-existing `CS0108` warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`62/62` passed: `54` baseline + `8` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.3-customer-and-bicycle-management-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: `cycle-maintenance-final-spec.md` is 0 bytes on disk, so contracts were reconciled from `03.0-api-compatibility-and-implementation-matrix.md`, `03.0-backend-implementation-roadmap.md`, canonical Revision 6.3.1 schema, and Angular frontend models.
- Unresolved risks or blockers: Mandatory Phase 03.4 concurrency locks (`Users` `FOR SHARE` + active customer/cycle checks in `CreateTicketEndpoint`, `UpdateTicketEndpoint`, `TicketAssignments`); Phase 03.8 JWT revocation & activation resend review; Phase 03.9 `11` `CS0108` warnings; Phase 04/05 Angular activation UI & E2E.
- Proposed next action: Commit Phase 03.3 locally and request approval for Phase 03.4 (Ticket Lifecycle Management).

### Execution Entry — Phase 03.4 (Stage A Read-Only Inspection)
- Date and time (with timezone): 2026-12-14T20:42:00+05:30
- Prompt filename / work package: `03.4-ticket-lifecycle-management.md` (Stage A only)
- Authorized scope: Read-only inspection of branch/baseline, empty specification recovery, canonical ticket/assignment/history schema and triggers, Angular contracts, global concurrency lock protocol, and approval checkpoint.
- Outcome: PREPARATION ONLY
- Work performed: Verified `feature/phase-03-canonical-backend` at `7d42021` (`62/62` tests, `.NET 10.0.16`); confirmed `docs/implementation-specification/cycle-maintenance-final-spec.md` is 0 bytes with no Git history and reconstructed ticket contracts from `03.0-api-compatibility-and-implementation-matrix.md`, `03.0-backend-implementation-roadmap.md`, Revision 6.3.1 triggers/constraints, and Angular `TicketService`/`api.models.ts`. Designed global lock order (`CustomerProfiles` -> `Cycles` -> `Users` -> `pg_advisory_xact_lock(7303201)` -> `Tickets` -> `TicketAssignments`).
- Files inspected, reused, modified or created: Inspected `Features/Tickets/*`, `Features/Users/UserLifecycleHelper.cs`, `cycle_maintenance_test` triggers/grants, and `/Users/shyamsv/Desktop/cycle/src/app/{models/api.models.ts,services/ticket.service.ts}`. Modified `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md` (Stage A log entry only).
- Database target and changes (or none): Read-only inspection of `cycle_maintenance_test`; zero schema, grant, or data changes.
- Validation commands and actual results: Inspected schema, triggers, and grants via `cycle_app_test_runtime`.
- Evidence/report paths: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Presented 5 business decisions for explicit approval before Stage B–G implementation.
- Unresolved risks or blockers: Awaiting user approval of reconstructed specification, Phase 03.3 `DELETE` role reconciliation, ticket status/cancellation rules, and global lock protocol.
- Proposed next action: Await explicit user approval to execute Phase 03.4 Stages B–G.

### Execution Entry — Phase 03.4 (Implementation & Verification Complete)
- Date and time (with timezone): 2026-12-14T20:55:00+05:30
- Prompt filename / work package: `03.4-ticket-lifecycle-management.md` (Stages B–F + Stage G preparation)
- Authorized scope: Reconstructed specification, Phase 03.3 `DELETE` `Admin`-only reconciliation, canonical ticket creation/retrieval/update/transition/cancellation, global concurrency lock protocol, and automated tests on `feature/phase-03-canonical-backend`.
- Outcome: PASS
- Work performed: Created `cycle-maintenance-reconstructed-spec.md`; restricted `DELETE /api/customers/{id}` and `DELETE /api/cycles/{id}` to `Admin` only; implemented `TicketLifecycleHelper.cs`, `CancelTicketEndpoint.cs` (`POST /api/tickets/{id}/cancel`), and updated `CreateTicketEndpoint`, `GetTicketsEndpoint`, `GetTicketById`, `GetAssignedTicketsEndpoint`, and `UpdateTicketEndpoint` with global lock ordering (`CustomerProfiles -> Cycles -> Users -> Admin Advisory Lock -> Tickets`) and bounded retry; added 8 integration/concurrency tests in `TicketLifecycleTests.cs` and updated `CustomerAndBicycleLifecycleTests.cs`.
- Files inspected, reused, modified or created: 13 modified + 3 new Phase 03.4 code/test files (`03.4-ticket-lifecycle-management-report.md` lists exact paths), plus `cycle-maintenance-reconstructed-spec.md`, `03.0-api-compatibility-and-implementation-matrix.md`, `PROJECT-IMPLEMENTATION-LOG.md`, and `IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`cycle_app_test_runtime`); zero schema, grant, or frozen migration changes; zero `cycle_maintenance_dev` or Neon writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `11` pre-existing `CS0108` warnings, `0` new warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`70/70` passed: `62` baseline + `8` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.4-ticket-lifecycle-management-report.md`, `docs/implementation-specification/cycle-maintenance-reconstructed-spec.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Enforced `Employee`/`Technician` role requirement in `TicketLifecycleHelper.ValidateAssigneeEligibilityAsync` alongside active `UserServiceCenters` membership; `TicketAssignments` rows are preserved on cancellation.
- Unresolved risks or blockers: Phase 03.4 committed at `473e1a0`; Phase 03.5 atomic completion, Phase 03.6 ServiceHistory APIs, Phase 03.8 JWT/activation review, Phase 03.9 warnings, and Phase 04/05 Angular E2E remain deferred.
- Proposed next action: Proceed to Phase 03.5 (Atomic Ticket Completion).

### Execution Entry — Phase 03.5 (Atomic Ticket Completion Complete & Committed)
- Date and time (with timezone): 2026-12-14T22:59:00+05:30
- Prompt filename / work package: `03.5-03.6-atomic-completion-and-service-history.md` (Phase 03.4 closure + Phase 03.5)
- Authorized scope: Commit Phase 03.4 (`473e1a0`), implement `POST /api/tickets/{id}/complete` with atomic `Tickets` lock/completion + `ServiceHistory` snapshot insertion, fault-injection & concurrency tests, and local commit `a43e7a4`.
- Outcome: PASS
- Work performed: Committed Phase 03.4 (`473e1a0`, 16 files); added `TicketCompletionTests.cs` (7 integration/fault-injection/concurrency tests) verifying `CompleteTicketEndpoint.cs` (`ICompletionTransactionHook`, global lock ordering, `NULL` legacy brand/serial preservation, snapshot immutability, `409` on duplicate/edit/cancel, and atomic rollback on simulated failure); committed Phase 03.5 (`a43e7a4`, 3 files).
- Files inspected, reused, modified or created: `Cycle App/Cycle App/Features/Tickets/CompleteTicket/CompleteTicketEndpoint.cs`, `Cycle App/Cycle App/Program.cs`, `Cycle App/Cycle App.Tests/TicketCompletionTests.cs`, `docs/audit-reports/03.4-ticket-lifecycle-management-report.md`, `docs/audit-reports/03.5-atomic-ticket-completion-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`cycle_app_test_runtime`); zero schema, grant, or frozen migration changes; zero `cycle_maintenance_dev` or Neon writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`77/77` passed: `70` baseline + `7` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.5-atomic-ticket-completion-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Used `ICompletionTransactionHook` DI seam (`NoOpCompletionTransactionHook` in production; `FaultingCompletionTransactionHook` in `WithWebHostBuilder` test) to verify atomic rollback before `ServiceHistory` insert.
- Unresolved risks or blockers: None for Phase 03.5; Phase 03.6 ServiceHistory Read APIs next.
- Proposed next action: Implement Phase 03.6 (`GET /api/service-history`, `GET /api/cycles/{cycleId}/service-history`, `GET /api/customers/{customerId}/service-history`, and `GetCycleServiceInfoEndpoint` `ServiceHistory` migration).

### Execution Entry — Phase 03.6 (ServiceHistory Read APIs Complete & Committed)
- Date and time (with timezone): 2026-12-14T23:06:00+05:30
- Prompt filename / work package: `03.5-03.6-atomic-completion-and-service-history.md` (Phase 03.6)
- Authorized scope: Implement `GET /api/service-history`, `GET /api/cycles/{cycleId}/service-history`, `GET /api/customers/{customerId}/service-history`, migrate `GetCycleServiceInfoEndpoint` `PreviousServices` to `ServiceHistory`, add automated tests, and commit `5cbe203`.
- Outcome: PASS
- Work performed: Added `ServiceHistoryDtos.cs` and the 3 read-only `ServiceHistory` endpoints with snapshot-only queries, bounded pagination/sorting/filtering, `Admin` full view vs `Employee`/`Technician` `(TechnicianId = UserId OR CompletedBy = UserId)` scoping + `CustomerPhone` masking; updated `GetCycleServiceInfoEndpoint.cs` `PreviousServices`; added `ServiceHistoryApiTests.cs` (3 tests); committed `5cbe203` (6 files).
- Files inspected, reused, modified or created: `Cycle App/Cycle App/Features/ServiceHistory/ServiceHistoryDtos.cs`, `Cycle App/Cycle App/Features/ServiceHistory/GetServiceHistory/GetServiceHistoryEndpoint.cs`, `Cycle App/Cycle App/Features/ServiceHistory/GetCycleServiceHistory/GetCycleServiceHistoryEndpoint.cs`, `Cycle App/Cycle App/Features/ServiceHistory/GetCustomerServiceHistory/GetCustomerServiceHistoryEndpoint.cs`, `Cycle App/Cycle App/Features/Cycles/GetCycleServiceInfo/GetCycleServiceInfoEndpoint.cs`, `Cycle App/Cycle App.Tests/ServiceHistoryApiTests.cs`, `docs/audit-reports/03.6-service-history-apis-report.md`, `docs/audit-reports/03.0-api-compatibility-and-implementation-matrix.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`cycle_app_test_runtime`); zero schema, grant, or frozen migration changes; zero `cycle_maintenance_dev` or Neon writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `11` pre-existing `CS0108` warnings only, `0` new warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`80/80` passed: `77` baseline + `3` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.6-service-history-apis-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: `GetCycleServiceInfoEndpoint` `PreviousServices` populates `PriorityId = Guid.Empty` and `Priority = null` so it has zero joins to mutable `Tickets`; `CustomerPhone` is masked to `null` for non-Admin staff on all 3 `ServiceHistory` endpoints.
- Unresolved risks or blockers: None for Phase 03.6; Phase 03.7 Dashboard & Misc Read Endpoints, Phase 03.8 JWT/activation review, Phase 03.9 warnings, and Phase 04/05 Angular E2E remain deferred.
- Proposed next action: Await explicit user approval before beginning Phase 03.7.

### Execution Entry — Phase 03.7 (Dashboard & Misc APIs Complete & Committed)
- Date and time (with timezone): 2026-12-14T23:20:00+05:30
- Prompt filename / work package: `03.7-03.9-backend-finalization.md` (Phase 03.7)
- Authorized scope: Audit and fix Dashboard and Misc read endpoints, add automated integration tests, and commit `540a0f4`.
- Outcome: PASS
- Work performed: Fixed `GetDashboardSummaryEndpoint` (`DeletedAt IS NULL`, `CustomerProfiles`, all 6 open statuses for `PendingTickets`), `GetDashboardTicketsEndpoint` (replaced invalid `t.CompanyName`, switched `Customers` view to `CustomerProfiles`, masked non-Admin `ContactPhone`/`ContactEmail`), `GetStatusesEndpoint` & `GetPrioritiesEndpoint` (`IsActive = TRUE`), `GetCyclesEndpoint` & `GetCustomerCyclesEndpoint` (active `CustomerProfiles` + `DeletedAt IS NULL`); added `DashboardAndMiscTests.cs` (2 tests); committed `540a0f4` (7 files).
- Files inspected, reused, modified or created: `GetDashboardSummaryEndpoint.cs`, `GetDashboardTicketsEndpoint.cs`, `GetStatusesEndpoint.cs`, `GetPrioritiesEndpoint.cs`, `GetCyclesEndpoint.cs`, `GetCustomerCyclesEndpoint.cs`, `DashboardAndMiscTests.cs`, `docs/audit-reports/03.7-dashboard-and-miscellaneous-apis-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`cycle_app_test_runtime`); zero schema, grant, or frozen migration changes; zero `cycle_maintenance_dev` or Neon writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `11` pre-existing `CS0108` warnings only, `0` new warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`82/82` passed: `80` baseline + `2` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.7-dashboard-and-miscellaneous-apis-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Preserved `CompanyName` DTO property as `NULL` in `GetDashboardTicketsEndpoint` for Angular contract compatibility instead of removing the property.
- Unresolved risks or blockers: None for Phase 03.7; proceeding to Phase 03.8 Integration & Security Hardening.
- Proposed next action: Execute Phase 03.8 (`03.7-03.9-backend-finalization.md`).

### Execution Entry — Phase 03.8 (Security Hardening & TokenVersion Complete & Committed)
- Date and time (with timezone): 2026-12-14T23:38:00+05:30
- Prompt filename / work package: `03.7-03.9-backend-finalization.md` (Phase 03.8)
- Authorized scope: Additive `Users.TokenVersion` migration `04` + rollback, durable JWT `ver` invalidation, Admin & Public activation recovery endpoints, and automated security/concurrency tests.
- Outcome: PASS
- Work performed: Validated migration `20261214_04_R631_UsersTokenVersion.sql` (`e71ae672...`) apply/rollback/reapply on disposable DB and applied to `cycle_maintenance_dev` & `cycle_maintenance_test`; implemented `ver` claim issuance (`LoginEndpoint` `FOR SHARE`), validation (`TokenUserValidationService`), atomic increments (`ResetPasswordEndpoint`, `UpdateUserEndpoint`, `UserLifecycleHelper`); implemented `POST /api/users/{id}/resend-activation` and `POST /api/auth/resend-activation` with 5m cooldown & 5/24h cap; added `TokenVersionAndActivationRecoveryTests.cs` (`4` tests); committed `d66e408` and `2f5bf00`.
- Files inspected, reused, modified or created: Migration `04`, Rollback `04`, `apply-r631-04-local-tokenversion.sh`, `IJwtService.cs`, `JwtService.cs`, `TokenUserValidationService.cs`, `FrontendSettings.cs`, `ActivationPolicySettings.cs`, `ActivationRecoveryHelper.cs`, `LoginEndpoint.cs`, `ResetPasswordEndpoint.cs`, `PublicResendActivationEndpoint.cs`, `UserLifecycleHelper.cs`, `UpdateUserEndpoint.cs`, `AdminResendActivationEndpoint.cs`, `Program.cs`, `TokenVersionAndActivationRecoveryTests.cs`, `03.8-backend-integration-and-security-testing-report.md`, `PROJECT-IMPLEMENTATION-LOG.md`, `IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Applied additive migration `04` (`Users.TokenVersion` + `chk_users_tokenversion_positive` + `SchemaVersions` row 4) to `cycle_maintenance_dev` & `cycle_maintenance_test` (`127.0.0.1:5435`); zero runtime grant changes; zero Neon/production writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `11` pre-existing `CS0108` warnings only, `0` new warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`86/86` passed: `82` baseline + `4` new, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.8-backend-integration-and-security-testing-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Enforced persistent 5m cooldown & 5/24h cap directly against `UserTokens` under `Users FOR UPDATE` lock without adding new tables.
- Unresolved risks or blockers: Existing JWTs without `ver` claim become invalid after rollout (users must log in again); `20261214_04` must be applied to Neon before deploying Phase 03.8+ backend.
- Proposed next action: Execute Phase 03.9 Final Backend Acceptance (`03.7-03.9-backend-finalization.md`).

### Execution Entry — Phase 03.9 (Final Backend Acceptance Complete & Committed)
- Date and time (with timezone): 2026-12-14T23:39:30+05:30
- Prompt filename / work package: `03.7-03.9-backend-finalization.md` (Phase 03.9)
- Authorized scope: Resolve 11 pre-existing `CS0108` warnings safely, complete final backend acceptance and Phase 04 handoff documentation, run full verification, and commit `8b64b36`.
- Outcome: PASS
- Work performed: Updated 11 nested `Response` classes to `public new class Response` (`0` warnings, `0` errors); verified all 47 FastEndpoints routes, all 6 migration/rollback SHA-256 hashes, local DB isolation, and frontend isolation; created `03.9-final-backend-acceptance-report.md`; updated `PROJECT-IMPLEMENTATION-LOG.md` and `IMPLEMENTATION-ROADMAP.md`; committed `8b64b36`.
- Files inspected, reused, modified or created: 11 endpoint files (`GetDashboardSummaryEndpoint.cs`, `GetDashboardTicketsEndpoint.cs`, `GetCustomerCyclesEndpoint.cs`, `GetCustomersEndpoint.cs`, `GetCyclesEndpoint.cs`, `GetGroupsEndpoint.cs`, `GetPrioritiesEndpoint.cs`, `GetStatusesEndpoint.cs`, `GetUsersEndpoint.cs`, `GetRolesEndpoint.cs`, `GetAssignedTicketsEndpoint.cs`), `03.9-final-backend-acceptance-report.md`, `PROJECT-IMPLEMENTATION-LOG.md`, `IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` (`127.0.0.1:5435`); zero schema, grant, or frozen migration changes; zero Neon/production writes.
- Validation commands and actual results: `dotnet restore "Cycle App.sln"`, `dotnet build "Cycle App.sln" --no-restore` (`0` errors, `0` warnings), `dotnet test "Cycle App.sln" --no-build --verbosity normal` (`86/86` passed, `0` failed, `0` skipped on `.NET 10.0.16`), `dotnet list "Cycle App.sln" package --vulnerable --include-transitive` (`0` vulnerable packages).
- Evidence/report paths: `docs/audit-reports/03.9-final-backend-acceptance-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Used `new` keyword on nested `Response` DTO classes to eliminate all 11 `CS0108` warnings without altering JSON property names or OpenAPI contracts.
- Unresolved risks or blockers: Production Neon migrations `01–04` and deployment secrets configuration remain deferred until deployment phase; local `docs/` is gitignored and not versioned in Git.
- Proposed next action: Await explicit user approval to begin Phase 04 (Angular Frontend Integration).

### Execution Entry — Phase 04 (Angular Frontend Integration Complete & Committed)
- Date and time (with timezone): 2026-12-14T23:59:50+05:30
- Prompt filename / work package: `04-angular-frontend-integration.md` (Phases 04.0–04.5)
- Authorized scope: Inspect Angular repository, integrate canonical auth/activation, user/customer/bicycle, ticket lifecycle/completion, service history, and dashboard contracts, add unit tests, verify build/tests, and commit locally in `/Users/shyamsv/Desktop/cycle`.
- Outcome: PASS
- Work performed: Added `ActivateAccountComponent` (`/activate`, `/activate/:token`), `AuthService.activateAccount`/`resendActivation` (and fixed `userRole` default to `null`), `authInterceptor` `/api/auth/resend-activation` + `/activate` + `403` handling, `UserService.resendActivation`, `CustomerService` CRUD, `CycleService` detail/update/delete, `TicketService` `completeTicket`/`cancelTicket`/`ALLOWED_TICKET_TRANSITIONS`, `ServiceHistoryService`, `DashboardService`, canonical DTOs in `api.models.ts`, and `phase04-integration.spec.ts` (`6` tests).
- Files inspected, reused, modified or created: 12 Angular files committed in `/Users/shyamsv/Desktop/cycle`; `docs/audit-reports/04-angular-frontend-integration-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md` in backend repo.
- Database target and changes (or none): None (no backend/database changes; mocked HTTP tests in Angular).
- Validation commands and actual results: `npm run build` (`PASS`, `5.504s`, zero errors); `npm test -- --watch=false` (`72/72` passed across `12` test files, `0` failed).
- Evidence/report paths: `docs/audit-reports/04-angular-frontend-integration-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Preserved pre-existing dirty files (`package-lock.json`, `public/config.json`, `bicycle-detail.component.ts`, `services-list.component.ts`, `Library/`, `ROUTES-PAGES-API-AUDIT.md`) untouched.
- Unresolved risks or blockers: Full browser E2E verification against local backend + `cycle_maintenance_dev` remains for Phase 05; local `docs/` in backend repo is gitignored.
- Proposed next action: Await explicit user approval to begin Phase 05 (End-to-End Verification).

### Execution Entry — Phase 05 (UI Wiring, Browser E2E & Regression Complete)
- Date and time (with timezone): 2026-12-15T00:32:00+05:30
- Prompt filename / work package: `05-end-to-end-integration-and-browser-verification.md` (Phases 05.0–05.5)
- Authorized scope: Complete remaining Angular UI bindings, run live browser verification against local backend (`http://localhost:5277` + `cycle_maintenance_dev` + local SMTP sink `:2525`), run full backend/frontend regression & dependency audits, commit frontend changes locally, and produce Phase 05 report.
- Outcome: CONDITIONAL PASS
- Work performed: Fixed `AuthService.loginAdmin` URL & removed fabricated local-login fallback; added `cdr.markForCheck()` in `AdminLoginComponent`; converted `ActivateAccountComponent` state to signals; added Admin Resend Activation in `TechniciansListComponent`, Complete/Cancel modals in `ServicesListComponent`, `ServiceHistoryListComponent` (`/service-history`), and live `DashboardService` summary in `ServiceDashboardComponent`; committed 11 files in `/Users/shyamsv/Desktop/cycle`; executed live Chrome browser tests and full backend/frontend regressions.
- Files inspected, reused, modified or created: 11 Angular files committed in `/Users/shyamsv/Desktop/cycle`; `docs/audit-reports/05-end-to-end-integration-and-browser-verification-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Local `cycle_maintenance_dev` (read/auth check via local backend `:5277`) and `cycle_maintenance_test` (86 backend tests); zero schema, grant, or frozen migration changes; zero Neon/production access.
- Validation commands and actual results: Backend `dotnet build` (`0` errors, `0` warnings), `dotnet test` (`86/86` passed), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable); Frontend `ng build` (PASS), `ng test --watch=false` (`12/12` files, `72/72` passed), `npm audit --omit=dev` (`10` pre-existing advisories). Browser: `/services` redirect, `401` login no-fallback, `/activate` resend `200`, `/forgot-password` `200`, CORS, desktop/mobile layout PASS.
- Evidence/report paths: `docs/audit-reports/05-end-to-end-integration-and-browser-verification-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Authenticated multi-role Chrome journey blocked by lack of disclosed dev Admin credentials on `cycle_maintenance_dev` (covered by backend `86/86` integration tests); final login spinner re-check timed out on `execute_url` permission prompt.
- Unresolved risks or blockers: Triage 10 pre-existing `npm audit` advisories; run authenticated Chrome smoke test once dev/staging Admin is provisioned; Neon migrations `01–04` and production secrets remain deferred.
- Proposed next action: Await explicit user approval for Phase 06 / staging deployment preparation.

### Execution Entry — Phase 05.6 (Acceptance Closure Complete & Committed)
- Date and time (with timezone): 2026-12-15T01:22:00+05:30
- Prompt filename / work package: `05.6-acceptance-closure.md` (Phases 05.6A–05.6E)
- Authorized scope: Provision synthetic dev accounts on `cycle_maintenance_dev`, execute authenticated Chrome E2E verification, apply compatible `npm audit fix` updates, stabilize `posthog.service.spec.ts`, run final backend/frontend regressions, commit frontend changes, and update acceptance documentation.
- Outcome: PASS
- Work performed: Provisioned synthetic `Admin`, `Technician`, and `Customer` accounts on `cycle_maintenance_dev` (scratch files deleted after); fixed `BicyclesListComponent` `POST /api/cycles` payload (`brand`/`model`/`serialNumber`); verified all 7 authenticated Chrome E2E steps (`http://localhost:4200` → `http://localhost:5277`); stabilized `posthog.service.spec.ts` via `POSTHOG_SDK` `InjectionToken` (`3/3` consecutive parallel runs); ran `npm audit fix` (`10 → 7` advisories); committed `fe99af2` in `/Users/shyamsv/Desktop/cycle`.
- Files inspected, reused, modified or created: 7 Angular files committed in `/Users/shyamsv/Desktop/cycle` (`fe99af2`); `docs/audit-reports/05.6-acceptance-closure-report.md`, `docs/audit-reports/05-end-to-end-integration-and-browser-verification-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md` in backend repo.
- Database target and changes (or none): Synthetic dev accounts inserted into local `cycle_maintenance_dev` (`127.0.0.1:5435`, `cycle_app_runtime`); zero schema, grant, or frozen migration changes; zero Neon/production access.
- Validation commands and actual results: Backend (`8b64b36`): `dotnet restore`, `dotnet build --no-restore` (`0` errors, `0` warnings), `dotnet test --no-build --verbosity normal` (`86/86` passed, `.NET 10.0.16`), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable); Frontend (`fe99af2`): `npm ci`, `npm run build` (`PASS`), `npm test -- --watch=false` (`12/12` files, `72/72` passed), `npm audit --omit=dev` (`7` advisories: `1` low, `5` moderate, `1` SSR-only high); `shasum -a 256` on all 6 R631 migration/rollback scripts unchanged.
- Evidence/report paths: `docs/audit-reports/05.6-acceptance-closure-report.md`, `docs/audit-reports/05-end-to-end-integration-and-browser-verification-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Left `7` residual `npm audit` advisories unforced (`@angular/router` SSR-only high hits `ERESOLVE` without `--force`; `esbuild`/`minimatch` under unused `primeclt` have no upstream fix; `quill` requires breaking downgrade); noted non-blocking `NG0100` console error on `/services/new`.
- Unresolved risks or blockers: Production Neon migrations `01–04` and deployment secrets remain deferred to Phase 06; local `docs/` in backend repo is gitignored.
- Proposed next action: Await explicit user approval to begin Phase 06 (Production Deployment & Staging Preparation).

### Execution Entry — Phase 06A (Production Readiness and Staging Preparation)
- Date and time (with timezone): 2026-12-15T10:05:00+05:30
- Prompt filename / work package: `06A-production-readiness-and-staging-preparation.md` (Phases 06.0–06.4)
- Authorized scope: Local inventory and secret audit (06.0), compatible frontend dependency/UI fixes (06.1), database rollout/recovery planning (06.2), secret-free release templates/manifest (06.3), local production-like verification (06.4), and documentation/roadmap updates. No Neon, external staging, or production writes.
- Outcome: PASS (Local Readiness Complete; Stopped at External Staging / Neon Gate)
- Work performed: Inspected Git/hosting/runtime configs; verified `86/86` backend & `72/72` frontend baselines; uninstalled unused `primeclt` (`npm audit --omit=dev` `7 → 2`); fixed `NG0100` (`isLoadingCycles` signal) in `service-form.component.ts`; wired Admin-only Customer & Bicycle deactivation dialogs in `customers-list.component.ts` & `bicycles-list.component.ts`; verified `ng build` + 3 consecutive `72/72` test runs; committed `380697d` in `/Users/shyamsv/Desktop/cycle`; authored `docs/release/*` templates, rollout plan, and release manifest; ran local Release API + Production SPA refresh routing & CORS checks; stopped temporary daemons.
- Files inspected, reused, modified or created: 5 Angular files committed (`380697d`: `package.json`, `package-lock.json`, `service-form.component.ts`, `customers-list.component.ts`, `bicycles-list.component.ts`); `docs/release/backend.env.production.template`, `docs/release/frontend.config.production.template.json`, `docs/release/06.2-database-rollout-and-recovery-plan.md`, `docs/release/06.3-release-manifest-and-checklist.md`, `docs/audit-reports/06A-production-readiness-and-staging-preparation-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Local `127.0.0.1:5435` (`cycle_maintenance_dev` read-only synthetic user check, `cycle_maintenance_test` 86 tests); zero schema, grant, data, or frozen migration changes; zero Neon/production access.
- Validation commands and actual results: Backend (`8b64b36`): `dotnet restore`, `dotnet build --no-restore` (`0` errors, `0` warnings), `dotnet test --no-build` (`86/86` passed), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable); Frontend (`380697d`): `npm run build` (`PASS`), 3x `npm test -- --watch=false` (`12/12` files, `72/72` passed each), `npm audit --omit=dev --json` (`2` advisories: `1` low `quill`, `1` SSR-only high `@angular/router`); local SPA refresh routing (`200` on 5 routes) + CORS (`http://localhost:4200`) PASS; live Chrome subagent timed out on `execute_url` permission prompt.
- Evidence/report paths: `docs/audit-reports/06A-production-readiness-and-staging-preparation-report.md`, `docs/release/06.2-database-rollout-and-recovery-plan.md`, `docs/release/06.3-release-manifest-and-checklist.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`
- Decisions and deviations: Left `@angular/router` (`21.2.22`, SSR-only high, hits `ERESOLVE` without `--force`) and `quill` (`2.0.3`, unused, `low`) as documented residual risks; noted unconditional `UseSwaggerGen()` and missing `/health` endpoint for 06B approval.
- Unresolved risks or blockers: External staging/Neon target & credentials require explicit user approval before 06B; local `docs/` in backend repo is gitignored.
- Proposed next action: Request explicit user approval of residual risks, external staging/Neon target, and optional backend production hardening (`Swagger`/`/health`) before Phase 06B / 06.5–06.7.

### Execution Entry — Phase 06B.1 (Local Final Hardening) & Phase 06B.2 Gate
- Date and time (with timezone): 2026-12-15T10:25:00+05:30
- Prompt filename / work package: `06B-preparation-and-external-verification.md` (06B.1 completed; stopped at 06B.2)
- Authorized scope: Local backend/frontend security hardening (06B.1) and read-only CLI/credential readiness check for external verification (06B.2).
- Outcome: 06B.1 PASS; 06B.2 BLOCKED (missing provider CLIs/credentials)
- Work performed: Gated Swagger and `/api/test*` in non-Development (`Program.cs`), added anonymous minimal `/health`, added `ProductionHardeningTests.cs` (`4` tests), committed backend `77cc0f9`; uninstalled unused `quill` (`package.json`, `package-lock.json`, `angular.json`), verified `npm ci`/`ng build`/3x `72/72` tests/`npm audit --omit=dev` (`1` SSR-only high), committed frontend `95158d8`; checked `neonctl`/`neon`/`render`/`netlify` availability (`NOT_INSTALLED`).
- Files inspected, reused, modified or created: `Cycle App/Cycle App/Program.cs`, `Cycle App/Cycle App.Tests/ProductionHardeningTests.cs` (`77cc0f9`); `package.json`, `package-lock.json`, `angular.json` (`95158d8`); `docs/audit-reports/06B.1-local-hardening-and-06B.2-gate-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Local `cycle_maintenance_test` (`90/90` tests); zero schema, grant, or frozen migration changes; zero Neon/production access.
- Validation commands and actual results: Backend (`77cc0f9`): `dotnet build` (`0` errors, `0` warnings), `dotnet test --no-build` (`90/90` passed), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable); Frontend (`95158d8`): `npm ci`, `npm run build` (`PASS`), 3x `npm test -- --watch=false` (`12/12` files, `72/72` passed each), `npm audit --omit=dev --json` (`1` SSR-only high `@angular/router`).
- Evidence/report paths: `docs/audit-reports/06B.1-local-hardening-and-06B.2-gate-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Stopped cleanly before `06B.2` external queries rather than guessing provider IDs or requesting secrets in chat; preserved all unrelated working tree files.
- Unresolved risks or blockers: `@angular/router 21.2.22` SSR-only high advisory (review `2026-12-31`); external provider CLIs/credentials required for `06B.2–06B.3D`.
- Proposed next action: Operator installs/authenticates `neonctl`, `render`, and `netlify` CLIs (or provides scoped read-only terminal verification) and resumes `06B.2–06B.3D`.
- Gate status: STOPPED AT 06B.2 EXTERNAL GATE

### Execution Entry — Phase 06B.2 (Neon Read-Only Catalog Verification & Render/Netlify Gate)
- Date and time (with timezone): 2026-12-15T12:20:00+05:30
- Prompt filename / work package: `06B-preparation-and-external-verification.md` (Phase 06B.2 resumed)
- Authorized scope: Read-only Neon production schema catalog verification using `cycle_audit_reader`, operator SQL script generation for restricted tables, and Render/Netlify read-only verification. Zero production writes or staging mutations.
- Outcome: NEON READ-ONLY CATALOG VERIFIED (EXACT R6.3.1 BASELINE); BLOCKED ON RENDER/NETLIFY CLIS & OPERATOR PRECHECK
- Work performed: Verified Neon `cycle-maintenance-dev` (`cool-waterfall-29086461`) branches (`production` `br-crimson-heart-bd1eo6we`, `dryrun-phase-02-2a` `br-tiny-dust-bdps6be9`) via `neonctl`; connected as `cycle_audit_reader` (`tx_read_only = on`, `PostgreSQL 16.16`) and ran object-by-object catalog comparison against `Revision_6.3.1_Final_Schema.sql` (`44` tables, `535` columns, `259` constraints/`91` FKs, `149` indexes, `3` views, `47` triggers, `89` functions, `8` reference tables); derived post-04 expected counts from `cycle_maintenance_test`; generated `docs/release/06B.2-operator-production-prechecks.sql`; checked `render` and `netlify` CLIs (`NOT_INSTALLED`).
- Files inspected, reused, modified or created: `dbcreation/Revision_6.3.1_Final_Schema.sql`, `docs/release/06B.2-operator-production-prechecks.sql`, `docs/audit-reports/06B.2-external-verification-and-gate-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Read-only inspection on Neon `production` (`cycle_audit_reader`) and local `cycle_maintenance_test`; zero schema, grant, data, or branch changes.
- Validation commands and actual results: `neonctl branches list --project-id cool-waterfall-29086461` (`2` branches); `psql` `BEGIN READ ONLY` catalog diff vs `Revision_6.3.1_Final_Schema.sql` (`EXACT_MATCH` on extensions, tables, columns, constraints, indexes, views, triggers, ref_counts; `58/89` functions exact + `31` `pgcrypto` platform diffs); `render`/`netlify` `NOT_INSTALLED`.
- Evidence/report paths: `docs/audit-reports/06B.2-external-verification-and-gate-report.md`, `docs/release/06B.2-operator-production-prechecks.sql`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Stopped before `06B.3A–06B.3D` isolated staging creation because `render` and `netlify` CLIs/dashboard evidence and operator restricted-table precheck results are required first.
- Unresolved risks or blockers: Missing Render/Netlify CLI/dashboard evidence; pending operator execution of `06B.2-operator-production-prechecks.sql`; pending formal acceptance of `@angular/router 21.2.22` SSR-only advisory.
- Proposed next action: Operator runs `06B.2-operator-production-prechecks.sql`, provides Render/Netlify service/site IDs and config keys, and confirms `@angular/router` residual risk acceptance to proceed with `06B.3A–06B.3D`.
- Gate status: STOPPED AT 06B.2 RENDER/NETLIFY & OPERATOR PRECHECK GATE

### Execution Entry — Phase 07 (Client Demo Acceptance, Git Hygiene & Technical Handover)
- Date and time (with timezone): 2026-12-15T12:40:00+05:30
- Prompt filename / work package: Phase 07 — Client Demo Acceptance, Git Repository Hygiene and Technical Handover
- Authorized scope: Repository hygiene & `.gitignore` updates, database & documentation handover, final local build/test verification, focused local Git commits (no push/merge), and roadmap/log closure. External staging/production deployment explicitly deferred.
- Outcome: PASS — CLIENT DEMO GO (EXTERNAL DEPLOYMENT DEFERRED)
- Work performed: Audited both repos and classified files (`docs/REPOSITORY-FILE-MANIFEST.md`); updated `.gitignore` in backend & frontend; verified `dbcreation/Revision_6.3.1_Final_Schema.sql` vs `cycle_maintenance_revision_6_3_1.sql` duplicate SHA-256; created `README.md`, `docs/README.md`, `docs/CLIENT-DEMO-GUIDE.md`, `Cycle App/Cycle App/Data/Migrations/README.md`, and `docs/audit-reports/07-client-demo-and-handover-report.md`; verified `90/90` backend tests, `72/72` frontend tests (Node `v24.21.0`), `6` frozen migration checksums, and secret-free docs; created focused local commits.
- Files inspected, reused, modified or created: `.gitignore` (both repos), `README.md`, `Cycle App/Cycle App/Data/Migrations/README.md`, `docs/README.md`, `docs/CLIENT-DEMO-GUIDE.md`, `docs/REPOSITORY-FILE-MANIFEST.md`, `docs/audit-reports/07-client-demo-and-handover-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Local `cycle_maintenance_test` (`90/90` tests); zero Neon/production connections or writes.
- Validation commands and actual results: Backend: `dotnet restore`, `dotnet build --no-restore` (`0` errors, `0` warnings), `dotnet test --no-build` (`90/90` passed), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable); Frontend: `npm run build` (`PASS`), `npm test -- --watch=false` (`72/72` passed on Node `v24.21.0`); `shasum -a 256` on all 6 frozen R631 scripts + `Revision_6.3.1_Final_Schema.sql` unchanged; doc secret scan `CLEAN`.
- Evidence/report paths: `docs/audit-reports/07-client-demo-and-handover-report.md`, `docs/REPOSITORY-FILE-MANIFEST.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Operator deferred Phase 06B.3A–06B.6 external staging/deployment; preserved 7 BOM-only `.cs` files, historical `dbcreation/` drafts, and frontend `public/config.json`, `bicycle-detail.component.ts`, `Library/`, `ROUTES-PAGES-API-AUDIT.md`.
- Unresolved risks or blockers: Remaining `@angular/router 21.2.22` SSR-only high advisory (unreachable in static SPA, review `2026-12-31`); Node 26 requires `--localstorage-file` for Vitest `ng test` (use Node 24 LTS).
- Proposed next action: Operator conducts local client demo via `docs/CLIENT-DEMO-GUIDE.md` and manages remote Git push / deployment separately when ready.
- Gate status: PHASE 07 COMPLETE — CLIENT DEMO GO (DEPLOYMENT DEFERRED)

### Execution Entry — Phase 07.1 (Final Git Handover Verification)
- Date and time (with timezone): 2026-12-15T12:48:00+05:30
- Prompt filename / work package: Phase 07.1 — Final Git Handover Verification
- Authorized scope: Verify remaining working tree changes, commit harmless BOM normalization, portable R631 test harness, and frontend signal refactor, verify clean-clone reproducibility and secret scan, and commit final handover report/roadmap.
- Outcome: PASS — REPOSITORY HANDOVER GO (DEPLOYMENT DEFERRED)
- Work performed: Verified and committed 7 BOM-only `.cs` files (`8a72812`), `dbcreation/Revision_6.3.1_Test_Harness.py` (`0ae5009`), and frontend `bicycle-detail.component.ts` (`5d0b445`); retained `public/config.json` local override and outdated `ROUTES-PAGES-API-AUDIT.md` uncommitted; verified clean clones (`/private/tmp/clean_be` and `/tmp/clean_fe`), secret scans, and frozen SHA-256 hashes; authored `07.1-final-git-handover-report.md`.
- Files inspected, reused, modified or created: 7 `.cs` files (`8a72812`), `dbcreation/Revision_6.3.1_Test_Harness.py` (`0ae5009`), `src/app/pages/bicycles/bicycle-detail.component.ts` (`5d0b445`), `docs/audit-reports/07.1-final-git-handover-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local `cycle_maintenance_test` during clean-clone `90/90` test run; zero Neon/production access.
- Validation commands and actual results: Backend clean clone: `dotnet restore`, `dotnet build --no-restore` (`0` errors, `0` warnings), `dotnet test --no-build` (`90/90` passed); Frontend clean clone (`Node v24.21.0`): `npm ci`, `npm run build` (`PASS`), `npm test -- --watch=false` (`72/72` passed); secret scans `CLEAN_SECRETS`; frozen SHA-256 hashes verified.
- Evidence/report paths: `docs/audit-reports/07.1-final-git-handover-report.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
- Decisions and deviations: Excluded `ROUTES-PAGES-API-AUDIT.md` (outdated pre-Phase-04 + local machine paths) and `public/config.json` (`localhost:5277` local demo override) from commits; external staging/deployment remains deferred.
- Unresolved risks or blockers: `@angular/router 21.2.22` SSR-only high advisory (unreachable in static SPA, review `2026-12-31`); Node 24 LTS required for Vitest `ng test` without `--localstorage-file`.
- Proposed next action: Operator shares/pushes branches manually and runs local client demo using `docs/CLIENT-DEMO-GUIDE.md`.
- Gate status: PHASE 07.1 COMPLETE — HANDOVER GO (DEPLOYMENT DEFERRED)

### Execution Entry — Database Connection Verification and Anonymous User Creation
- Date and time (with timezone): 2026-12-15T16:02:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/database-connection-verification-and-anonymous-user-creation.md`
- Implementation objective: Verify active runtime PostgreSQL database connection, identify HTTP 500 causes, and enable environment-specific anonymous `POST /api/users` in `Development`/`Testing` while blocking privileged role escalation and preserving `Staging`/`Production` Admin-only auth.
- Verified database connection details: `.NET` User Secrets (`27104ea9-f1cb-4318-8b23-f374d8adf37f`) `ConnectionStrings:DefaultConnection` currently points to remote Neon PostgreSQL (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech:5432`, database `cycle-maintenance`, role `cycle-maintenance_owner`, schema `public`, `PostgreSQL 16.16`, verified read-only via `SELECT current_database(), ...` and `information_schema.tables`). `Cycle App.Tests` (`Testing`) targets local `127.0.0.1:5435` (`cycle_maintenance_test`, `cycle_app_test_runtime`).
- Files inspected: `Program.cs`, `DbConnectionFactory.cs`, `appsettings.json`, `appsettings.Development.json`, `launchSettings.json`, `DbTransactionExtensions.cs`, `CurrentUserService.cs`, `CreateUserEndpoint.cs`, `CreateUserValidator.cs`, `UserLifecycleHelper.cs`.
- Files modified / created: `Cycle App/Cycle App/Features/Users/Createuser/CreateUserEndpoint.cs`, `Cycle App/Cycle App.Tests/AnonymousUserCreationTests.cs`, `docs/implementation-prompts/database-connection-verification-and-anonymous-user-creation.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Actual changes implemented: Injected `IHostEnvironment` into `CreateUserEndpoint`; allowed `AllowAnonymous()` in `Development`/`Testing` while keeping `Roles("Admin")` in `Staging`/`Production`; returned `403` for authenticated non-Admins and anonymous privileged-role (`Admin`) attempts; used `BeginTransactionAsync` when `_currentUser.UserId == Guid.Empty` (avoiding `ArgumentException` HTTP 500 in `SetActorAsync`).
- Authorization behavior changes: `POST /api/users` accepts anonymous requests in `Development`/`Testing` for `Employee`/`Technician` roles only (`403` for `Admin`); `Staging`/`Production` continue to return `401` without an Admin JWT.
- Test results: `dotnet restore`, `dotnet build --no-restore` (`0` Error(s), `1` pre-existing `CS8602` warning in `LoginEndpoint.cs`), `dotnet test --no-build` (**`94/94` passed**, `0` failed, `0` skipped), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable packages).
- Security considerations: `DbConnectionFactory` safety guards preserved; global JWT auth preserved; other endpoints remain protected (`GET /api/users` -> `401`); no credentials exposed or committed.
- Blockers: User Secrets `DefaultConnection` currently points to Neon `production`, so running the API locally in `ASPNETCORE_ENVIRONMENT=Development` triggers `DbConnectionFactory.ValidateConnectionTarget` (`InvalidOperationException`: remote/Neon hosts prohibited in Development/Testing) until the operator repoints User Secrets to local `cycle_maintenance_dev` (`127.0.0.1:5435`).
- Technical decisions: Preserved `DbConnectionFactory` remote-host guard rather than bypassing it; avoided fabricating a fake actor GUID for anonymous transactions.
- Recommended next action: Operator updates local User Secrets `ConnectionStrings:DefaultConnection` to local `cycle_maintenance_dev` (`127.0.0.1:5435`) before running `POST /api/users` in `Development`.
- Gate status: IMPLEMENTED & VERIFIED IN TESTING (DEVELOPMENT RUNTIME BLOCKED BY USER SECRETS -> NEON GUARD)

### Execution Entry — Fix Database Connection Restriction & Opt-In Anonymous Development User Creation
- Date and time (with timezone): 2026-12-15T16:10:00+05:30
- Prompt filename / work package: Fix Database Connection Restriction and Enable Development User Creation Without JWT
- Startup failure root cause: `.NET` User Secrets (`27104ea9-f1cb-4318-8b23-f374d8adf37f`) `ConnectionStrings:DefaultConnection` points to Neon `production` (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`), which `DbConnectionFactory.ValidateConnectionTarget()` (introduced in Phase 03.1) intentionally rejects in `Development`/`Testing` (`InvalidOperationException`).
- Previous database configuration: Neon `production` (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech:5432`, database `cycle-maintenance`, role `cycle-maintenance_owner`).
- Verified database target: Local PostgreSQL 16 on `127.0.0.1:5435` is running (`pg_isready` accepting connections) with `cycle_maintenance_dev` and `cycle_maintenance_test`; awaiting operator confirmation/password to repoint User Secrets `DefaultConnection` to `cycle_maintenance_dev` (or explicit approval of an isolated Neon dev branch).
- Configuration changes: Added opt-in `DevelopmentAuth:AllowAnonymousUserCreation` (defaults to `false`). User Secrets and `DbConnectionFactory` safety guards were NOT modified.
- Authorization changes: `CreateUserEndpoint` (`POST /api/users`) now requires BOTH `(IsDevelopment() || IsEnvironment("Testing"))` AND `DevelopmentAuth:AllowAnonymousUserCreation = true` for anonymous requests (disabled by default); `Staging`/`Production` always require `Admin` JWT, and anonymous callers cannot assign `Admin` (`403 Forbidden`).
- Files modified: `Cycle App/Cycle App/Features/Users/Createuser/CreateUserEndpoint.cs`, `Cycle App/Cycle App.Tests/AnonymousUserCreationTests.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Validation results: `dotnet build --no-restore` (`0` Error(s), `1` pre-existing `CS8602` warning in `LoginEndpoint.cs`), `dotnet test --no-build` (`95/95` passed against `cycle_maintenance_test`), `dotnet list package --vulnerable --include-transitive` (`0` vulnerable packages).
- Security considerations: `DbConnectionFactory` remote-host guard preserved; anonymous user creation disabled by default; privileged role assignment blocked (`403`); no credentials exposed or committed.
- Blockers: User Secrets `DefaultConnection` currently points to Neon `production`, and `cycle_app_runtime` password for `cycle_maintenance_dev` is not stored in local config files — operator confirmation required before changing User Secrets.
- Decisions: Stopped before `dotnet run` against `Development` rather than silently altering User Secrets or bypassing `DbConnectionFactory.ValidateConnectionTarget`.
- Recommended next action: Operator confirms target (`cycle_maintenance_dev` on `127.0.0.1:5435` recommended) and updates User Secrets `ConnectionStrings:DefaultConnection` + `DevelopmentAuth:AllowAnonymousUserCreation=true` (if desired), then verifies `dotnet run`.
- Gate status: OPT-IN IMPLEMENTED (95/95 TESTS PASS) — AWAITING OPERATOR DB TARGET CONFIRMATION FOR DEVELOPMENT STARTUP

### Execution Entry — NeonProduction Launch Profile & Secure Local Execution Against Neon Production
- Date and time (with timezone): 2026-12-15T16:22:00+05:30
- Objective: Enable running the backend locally against the existing Neon production PostgreSQL database (`cycle-maintenance`) with JWT authentication enabled, while preserving Development/Testing remote-DB guards.
- Root cause: Committed `DbConnectionFactory.ValidateConnectionTarget()` (Phase 03.1) prohibits remote/Neon hosts in `Development`/`Testing`, and `launchSettings.json` defaults to `ASPNETCORE_ENVIRONMENT=Development` while `.NET` User Secrets holds the Neon `production` connection string.
- Files inspected: `DbConnectionFactory.cs`, `Program.cs`, `Properties/launchSettings.json`, `.NET` User Secrets (`27104ea9-f1cb-4318-8b23-f374d8adf37f`), `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`.
- Files modified: `Cycle App/Cycle App/Properties/launchSettings.json`, `Cycle App/Cycle App/Program.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Actual implementation: Added `NeonProduction` launch profile (`ASPNETCORE_ENVIRONMENT=Production`, `CYCLE_USE_LOCAL_USER_SECRETS=true`, `applicationUrl=http://localhost:5277`) in `launchSettings.json`; updated `Program.cs` to load User Secrets only when `!IsDevelopment()` and `CYCLE_USE_LOCAL_USER_SECRETS=true`. Preserved `DbConnectionFactory` Development/Testing remote-host guards, `Roles("Admin")` on `POST /api/users` (anonymous disabled), and zero startup DB writes/migrations.
- Validation results: `dotnet build "Cycle App.sln"` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`90/90` passed); `dotnet run --no-build --launch-profile NeonProduction` started on `http://localhost:5277` (`GET /health` `200`, `POST /api/users` no-JWT `401`, `GET /swagger/index.html` `404`); read-only SQL verified `cycle-maintenance` / `cycle-maintenance_owner` / `pg_is_in_recovery = f`.
- Blockers: Neon `production` is at canonical Revision 6.3.1 (migrations `01–04` not yet applied: `schemaversions`, `servicehistory`, `users.tokenversion`, `tickets.islocked` are `false`); login and endpoints querying `TokenVersion`/`IsLocked`/`ServiceHistory` require applying migrations `01–04` separately before full runtime compatibility. Also User Secrets connects as `cycle-maintenance_owner` (least-privilege runtime role recommended for production).
- Technical decisions: Scoped User Secrets loading in `Production` strictly behind `CYCLE_USE_LOCAL_USER_SECRETS=true` so containerized Render production behavior is unaffected.
- Next action: Run `dotnet run --launch-profile NeonProduction` from `Cycle App/Cycle App` to start locally against Neon, and schedule separate approval for migrations `01–04` on Neon `production` if full authenticated endpoints are needed.
- Gate status: NEONPRODUCTION PROFILE VERIFIED (`90/90` TESTS PASS, ZERO STARTUP WRITES)

### Execution Entry — Enable Swagger for Local NeonProduction Launch Profile
- Date and time (with timezone): 2026-12-15T16:30:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-production-local-swagger-enablement.md`
- Objective: Enable Swagger UI and OpenAPI JSON for the local `NeonProduction` launch profile via `CYCLE_ENABLE_SWAGGER=true` with loopback-only access, keeping deployed `Production` Swagger disabled by default.
- Root cause: `Program.cs` gated `app.UseSwaggerGen()` strictly on `isDevOrTest` (`IsDevelopment() || IsEnvironment("Testing")`), so `NeonProduction` (`ASPNETCORE_ENVIRONMENT=Production`) returned `404 ROUTE_NOT_FOUND` on `/swagger`.
- Files inspected: `Program.cs`, `Properties/launchSettings.json`, `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`.
- Files modified: `Cycle App/Cycle App/Properties/launchSettings.json`, `Cycle App/Cycle App/Program.cs`, `docs/implementation-prompts/neon-production-local-swagger-enablement.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Actual implementation: Added `"CYCLE_ENABLE_SWAGGER": "true"` to `NeonProduction` in `launchSettings.json`; updated `Program.cs` to enable `app.UseSwaggerGen()` when `isDevOrTest || (swaggerOptIn && !hasWildcardListener)` with a `/swagger` loopback-only middleware (`IPAddress.IsLoopback` + `localhost`/`127.0.0.1`/`::1` Host check) when `!isDevOrTest`.
- Security considerations: Deployed `Production` (including Render `http://+:10000`) keeps Swagger disabled; `/api/test*` remains `404`; JWT Bearer (`JWTBearerAuth`) and `Roles("Admin")` remain enforced; `DbConnectionFactory` unmodified.
- Build and test results: `dotnet build "Cycle App.sln"` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`90/90` passed).
- Validation evidence: Verified `NeonProduction` live (`GET /health` `200`, `GET /swagger` `302 -> /swagger/index.html`, `GET /swagger/index.html` `200`, `GET /swagger/v1/swagger.json` `200` with `37` paths and `JWTBearerAuth`, `Host: example.com` on `/swagger/index.html` `404`, `POST /api/users` no-JWT `401`, `GET /api/test` `404`).
- Blockers: Known Neon `production` Revision 6.3.1 schema compatibility gap (migrations `01–04` not yet applied) remains outside this task's scope.
- Technical decisions: Enforced both wildcard-listener exclusion (`0.0.0.0`/`+`/`*`) and per-request loopback IP+Host verification for opted-in Swagger in `Production`.
- Recommended next action: Restart your local `NeonProduction` process (`dotnet run --launch-profile NeonProduction`) on port `5277` and open `http://localhost:5277/swagger`.
- Gate status: LOCAL NEONPRODUCTION SWAGGER ENABLED & VERIFIED (`90/90` TESTS PASS)

### Execution Entry — Implement Anonymous GET Roles Endpoint (`/api/roles/public`)
- Date and time (with timezone): 2026-12-15T16:55:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-public-roles-lookup-endpoint.md`
- Implementation objective: Add read-only `GET /api/roles/public` returning all role `Id` and `Name` values ordered by `Name` without requiring JWT in `Development`/`Testing` or local `NeonProduction` opt-in (`CYCLE_ENABLE_PUBLIC_ROLES=true`), while keeping deployed `Production`, `GET /api/misc/roles`, and `POST /api/users` protected.
- Files inspected: `Features/Misc/roles/GetRolesEndpoint.cs`, `Common/Errors/ApiErrorResponse.cs`, `Program.cs`, `Properties/launchSettings.json`, `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`.
- Files created or modified: `Cycle App/Cycle App/Features/Misc/roles/GetPublicRolesEndpoint.cs`, `Cycle App/Cycle App.Tests/PublicRolesTests.cs`, `Cycle App/Cycle App/Program.cs`, `Cycle App/Cycle App/Properties/launchSettings.json`, `docs/implementation-prompts/neon-public-roles-lookup-endpoint.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Actual implementation: Created `GetPublicRolesEndpoint` (`GET /api/roles/public`) with `PublicRoleResponse` and `PublicRolesEnvelope` (`success: true`, `data: [...]`), rate-limited via `PublicRolesPolicy` (`30 req/min/IP`), tagged under `Roles`, and gated by `IsDevelopment() || IsEnvironment("Testing") || (CYCLE_ENABLE_PUBLIC_ROLES=true && !hasWildcardListener)`.
- Endpoint route and response structure: `GET /api/roles/public` -> `200 OK` `{"success":true,"data":[{"id":"...","name":"..."}]}`.
- Database query: `SELECT Id, Name FROM Roles ORDER BY Name;` via `IDbConnectionFactory.CreateOpenConnectionAsync(ct)`.
- Security and authorization decisions: Disabled by default in deployed `Production` (`401` without opt-in); `GET /api/misc/roles` and `POST /api/users` remain strictly protected (`401` without JWT).
- Build and test results: `dotnet build "Cycle App.sln"` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`93/93` passed on `cycle_maintenance_test`).
- Neon read-only verification results: `dotnet run --no-build --launch-profile NeonProduction` returned `200 OK` with `4` ordered roles (`Admin`, `Customer`, `Employee`, `Technician`), Swagger `security: None` under `Roles`, and `401` on `GET /api/misc/roles` and `POST /api/users`.
- Remaining blockers: Known Neon `production` Revision 6.3.1 schema gap (migrations `01–04` not yet applied) remains outside this task's scope.
- Recommended next action: Restart your local `NeonProduction` instance on port `5277` and call `curl -i http://localhost:5277/api/roles/public`.
- Gate status: PUBLIC ROLES ENDPOINT IMPLEMENTED & VERIFIED (`93/93` TESTS PASS)

### Execution Entry — Enable POST User Creation Without JWT Token (`NeonProduction` Opt-In)
- Date and time (with timezone): 2026-12-15T17:12:00+05:30
- Prompt filename / work package: Enable POST User Creation Without JWT Token
- Objective: Modify `POST /api/users` (`CreateUserEndpoint.cs`) to permit anonymous user creation for non-privileged roles (`Employee`, `Technician`) when `DevelopmentAuth__AllowAnonymousUserCreation=true` in local `NeonProduction` loopback mode, while preserving `Admin`-only auth in deployed `Production` and blocking privileged role escalation.
- Files inspected and modified: Inspected `CreateUserEndpoint.cs`, `CreateUserRequest.cs`, `Properties/launchSettings.json`, `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`. Modified `CreateUserEndpoint.cs`, `Properties/launchSettings.json`, created `Cycle App.Tests/AnonymousUserCreationTests.cs`, updated `IMPLEMENTATION-ROADMAP.md`.
- Authorization changes: `CreateUserEndpoint` uses `AllowAnonymous()` only when `DevelopmentAuth:AllowAnonymousUserCreation=true` and `!hasWildcardListener`; `HandleAsync` enforces loopback (`IPAddress.IsLoopback` + `localhost`/`127.0.0.1`/`::1`) for anonymous callers, returns `403` for authenticated non-Admins or anonymous attempts to assign `Admin`, and skips `SetActorAsync` when `_currentUser.UserId == Guid.Empty`.
- Implementation details: Preserved `CreateUserRequest`/`CreateUserResponse`, Argon2 password hashing, email/phone/duplicate validation, transaction integrity, and `DbConnectionFactory` safety guards. Verified Neon `production` Revision 6.3.1 schema supports `INSERT INTO Users`/`UserRoles`/`UserGroups`/`UserServiceCenters`/`UserTokens` (does not reference `Users.TokenVersion`, though subsequent login still requires Migration `04`).
- Security considerations: Disabled by default on deployed `Production` (`401` without opt-in); all other protected endpoints (`GET /api/users`, etc.) remain `401` without JWT; zero test users written to Neon production.
- Build and test results: `dotnet build "Cycle App.sln"` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`96/96` passed on `cycle_maintenance_test`). `NeonProduction` startup verified (`GET /health` `200`, `POST /api/users` no-JWT `{}` `400`, `GET /api/users` no-JWT `401`).
- Blockers: Subsequent login/authenticated requests for created users on Neon `production` still require applying migrations `01–04` (`Users.TokenVersion`) separately.
- Technical decisions: Rejected wildcard listeners (`0.0.0.0`/`+`/`*`) and non-loopback `Host`/IPs for anonymous user creation; preserved `BeginTransactionAsync` without fabricating an actor GUID.
- Next action: Restart local `NeonProduction` (`dotnet run --launch-profile NeonProduction`) and call `POST http://localhost:5277/api/users` with an `Employee` or `Technician` `roleId` from `GET /api/roles/public`.
- Gate status: ANONYMOUS USER CREATION OPT-IN IMPLEMENTED & VERIFIED (`96/96` TESTS PASS)

### Execution Entry — Neon Production Schema Compatibility & Migration Readiness
- Date and time (with timezone): 2026-12-15T17:18:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-production-schema-compatibility-and-migration-readiness.md`
- Objective: Investigate `SQLSTATE 42703: column "tokenversion" does not exist` in `ResetPasswordEndpoint.cs:line 188`, audit backend-vs-Neon `production` compatibility, prepare migration readiness plan (`01–04`), and validate auth tests on `cycle_maintenance_test`.
- Authentication error root cause: Neon `production` (`cycle-maintenance`) is at Revision 6.3.1 and lacks Migration `04` (`Users.TokenVersion`). Failed `UPDATE Users` in `ResetPasswordEndpoint` rolls back the transaction before `UPDATE UserTokens SET UsedAt`, leaving the reset token unused and still valid until expiry.
- Verified database target: Neon `cycle-maintenance` (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`, `cycle-maintenance_owner`, `PostgreSQL 16.16`, `users_total=1`, `tickets_total=0`, `tickets_completed=0`).
- Files inspected: `ResetPasswordEndpoint.cs`, `LoginEndpoint.cs`, `TokenUserValidationService.cs`, `UpdateUserEndpoint.cs`, `UserLifecycleHelper.cs`, `CreateUserEndpoint.cs`, `DbConnectionFactory.cs`, `20261214_01..04`, `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`.
- Missing database objects: `public.SchemaVersions` (`01`), `Tickets` completion/lock columns + triggers (`02`), `public.ServiceHistory` (`03`), `Users.TokenVersion` + `chk_users_tokenversion_positive` (`04`).
- Migration dependencies: Strict order `20261214_01` → `02` → `03` → `04`.
- Compatibility findings: `Roles`, `CustomerProfiles`, `Cycles`, and `POST /api/users` match Revision 6.3.1; `Login`, `ResetPassword`, `UpdateUser`, `DeleteUser`, `TokenUserValidationService`, `CompleteTicket`, and `ServiceHistory` require migrations `01–04`.
- Actual work completed: Completed read-only Neon inspection, full compatibility matrix, migration/backup/rollback readiness plan, and local auth test verification; zero production migrations executed.
- Validation results: `dotnet build "Cycle App.sln" --no-restore` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`96/96` passed on `cycle_maintenance_test`).
- Security considerations: `TokenVersion` validation preserved; no production writes; no credentials exposed.
- Blockers: Neon `production` requires operator approval to execute migrations `01–04` (after fresh isolated branch dry-run and PITR snapshot).
- Technical decisions: Recommended fresh isolated Neon branch dry-run + PITR snapshot before `production` migration `01–04`.
- Recommended next action: Operator reviews `docs/audit-reports/neon-production-schema-compatibility-and-migration-readiness-report.md` and approves isolated Neon dry-run + `production` migrations `01–04`.
- Gate status: MIGRATION READINESS COMPLETE (`96/96` TESTS PASS) — AWAITING MIGRATION APPROVAL

### Execution Entry — One-Time Local Admin Provisioning (`AdminBootstrap`)
- Date and time (with timezone): 2026-12-15T17:22:00+05:30
- Objective: Implement a secure, one-time local Admin provisioning mechanism in `CreateUserEndpoint.cs` using an explicit operator-configured single-use secret (`X-Bootstrap-Secret`), restricted to local loopback and disabled by default.
- Modified files: `Cycle App/Cycle App/Features/Users/Createuser/CreateUserEndpoint.cs`, `Cycle App/Cycle App.Tests/AnonymousUserCreationTests.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Implementation details: Added `IsValidBootstrapHeader()` checking `AdminBootstrap:Enabled = true`, `AdminBootstrap:Secret` (>= 32 bytes), and constant-time `CryptographicOperations.FixedTimeEquals` against `X-Bootstrap-Secret`. Inside the transaction, acquires `UserLifecycleHelper.AcquireAdminMutationLockAsync` (`7303201`) and checks whether any non-deleted `Admin` already exists (`409 Conflict` if `>= 1`).
- Security decisions: Disabled by default (`AdminBootstrap:Enabled = false`); loopback-only (`HandleAsync` + `!hasWildcardListener`); preserves Argon2 hashing, `TokenVersion` security, and all other endpoint protections.
- Validation results: `dotnet build "Cycle App.sln"` (`0` Error(s), `0` Warning(s)); `dotnet test "Cycle App.sln" --no-build` (`97/97` passed on `cycle_maintenance_test`). Read-only check on Neon `production` confirmed `non_deleted_admin_count = 1`, meaning Neon `production` already has an Admin and will safely reject duplicate Admin bootstrap with `409 Conflict`.
- Blockers: Neon `production` already has `1` non-deleted Admin account, and still requires migrations `01–04` (`Users.TokenVersion`) for login/reset-password.
- Next actions: If you want to create a new Admin on a 0-Admin DB, set `AdminBootstrap:Enabled=true` and `AdminBootstrap:Secret` in User Secrets, call `POST /api/users` with `X-Bootstrap-Secret`, then immediately remove both User Secrets keys. On Neon `production` (which already has 1 Admin), use that existing Admin account or approve migrations `01–04` + reset password.
- Gate status: ONE-TIME ADMIN BOOTSTRAP IMPLEMENTED & VERIFIED (`97/97` TESTS PASS)

### Execution Entry — Resolve Existing Admin Authentication (`TokenVersion` Migration Readiness)
- Date and time (with timezone): 2026-12-15T17:28:00+05:30
- Objective: Prepare the exact migration readiness plan to add `Users.TokenVersion` on Neon `production` so the existing Admin account can complete password reset, login, JWT validation, and authenticated user management.
- Root cause: Neon `production` (`cycle-maintenance`) is at Revision 6.3.1 and lacks `Users.TokenVersion` (`SQLSTATE 42703` in `ResetPasswordEndpoint.cs:line 188`, `LoginEndpoint`, `TokenUserValidationService`, `UpdateUserEndpoint`, `UserLifecycleHelper`).
- Files inspected: `20261214_01..04`, `Rollback/20261214_04_R631_Rollback_UsersTokenVersion.sql`, `ResetPasswordEndpoint.cs`, `LoginEndpoint.cs`, `TokenUserValidationService.cs`, `CreateUserEndpoint.cs`, `IMPLEMENTATION-ROADMAP.md`, `cycle-maintenance-reconstructed-spec.md`.
- Database compatibility findings: Read-only check on Neon `production` confirmed `1` existing Admin (`isactive = t`, `is_deleted = f`, `has_password_hash = t`, `usertype = Staff`). `Users.TokenVersion` (`INTEGER NOT NULL DEFAULT 1`, `chk_users_tokenversion_positive`) will initialize cleanly to `1` without data loss.
- Migration dependencies: `20261214_04_R631_UsersTokenVersion.sql` CANNOT be applied standalone — it requires `public.SchemaVersions` (`01`) and `20261214_03_R631_CreateServiceHistory.sql` (`03`, which depends on `02` and `01`) plus `migration.checksum`.
- Proposed migration SQL: Frozen sequence `20261214_01_R631_CreateSchemaVersions.sql` → `20261214_02_R631_TicketsCompletionAndLock.sql` → `20261214_03_R631_CreateServiceHistory.sql` → `20261214_04_R631_UsersTokenVersion.sql`.
- Validation results: Existing automated suite `97/97` passing on `cycle_maintenance_test`; zero production migrations executed.
- Security considerations: Preserves `TokenVersion` validation, `AdminBootstrap` controls, and existing Admin account; pre-rollout JWTs lacking `ver` will be rejected (`401`) after Migration `04`.
- Blockers: Awaiting explicit operator approval for isolated Neon branch dry-run and `production` execution of migrations `01–04`.
- Technical decisions: Enforce strict `01 → 02 → 03 → 04` order with PITR snapshot before `production` execution; never bypass `01–03` dependencies.
- Next action: Operator approves isolated Neon branch dry-run (`01–04`) and subsequent `production` migration execution.
- Gate status: TOKENVERSION MIGRATION READINESS COMPLETE — AWAITING EXPLICIT MIGRATION APPROVAL

### Execution Entry — Isolated Neon Branch Migration Dry-Run (01–04)
- Date and time (with timezone): 2026-12-15T17:38:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-r631-isolated-migration-dry-run-01-04.md`
- Approved scope: Isolated Neon child branch dry-run (`01–04`), post-migration verification, rollback rehearsal (`04` → `Delta`), reapplication (`01–04`), and production rollout plan preparation. Zero production writes.
- Actual work completed: Created fresh Neon branch `dryrun-r631-migrations-01-04` (`br-restless-glade-bd7gf59l`, endpoint `ep-raspy-dawn-bd0mszh2.c-8.us-east-2.aws.neon.tech`) from `production` (`br-crimson-heart-bd1eo6we`); verified all `6` frozen SHA-256 checksums; ran `R631_01_PreMigration_Check.sql`; executed `20261214_01` → `04` with `ON_ERROR_STOP=1`; ran `R631_02_PostMigration_Check.sql`; rehearsed `Rollback_UsersTokenVersion` + `Rollback_Delta` -> baseline check -> reapplied `01` → `04` -> final post-check + auth SQL check.
- Verified Neon branch identifiers: Project `cool-waterfall-29086461`, Parent `br-crimson-heart-bd1eo6we` (`production`, untouched), Child `br-restless-glade-bd7gf59l` (`dryrun-r631-migrations-01-04`), Endpoint `ep-raspy-dawn-bd0mszh2.c-8.us-east-2.aws.neon.tech`.
- Files inspected and modified: Inspected `20261214_01..04`, `Rollback/*`, `R631_01_PreMigration_Check.sql`, `R631_02_PostMigration_Check.sql`; created `docs/implementation-prompts/neon-r631-isolated-migration-dry-run-01-04.md` and `docs/audit-reports/neon-r631-isolated-migration-dry-run-01-04-report.md`; updated `IMPLEMENTATION-ROADMAP.md`.
- Migration execution results & checksums: All `4` migrations passed (`63b4f04a...`, `cf013bbf...`, `1da1c431...`, `e71ae672...`); `SchemaVersions` has `4` rows.
- Pre-migration and post-migration validation: `44/3/91/149/47/0/89` → `46/3/98/156/50/0/92`; `users_total = 1` preserved (`TokenVersion = 1`, `non_deleted_admins = 1`).
- Authentication compatibility results: `SELECT ... TokenVersion FROM public.users` succeeded on migrated dry-run branch; `97/97` automated tests passing on `cycle_maintenance_test`.
- Rollback rehearsal results: `Rollback_04` → `Rollback_Delta` → `R631_01` → `Reapply 01..04` → `R631_02` all `PASSED`.
- Security considerations: Zero production writes; no credentials exposed; destructive `Rollback_Delta` limitation after live `ServiceHistory` writes documented.
- Blockers: None for dry-run; awaiting explicit operator approval for `production` execution.
- Technical decisions: Prepared Neon PITR snapshot + `pg_dump --format=custom` backup plan and least-privilege runtime role recommendation.
- Recommended next action: Operator reviews `docs/audit-reports/neon-r631-isolated-migration-dry-run-01-04-report.md` and issues explicit approval for `production` migrations `01–04`.
- Gate status: ISOLATED DRY-RUN PASSED (GO) — AWAITING EXPLICIT PRODUCTION MIGRATION APPROVAL

### Execution Entry — Neon R631 Production Migration Execution (01–04)
- Date and time (with timezone): 2026-12-15T17:50:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-r631-production-migration-execution-01-04.md`
- Approved scope: Controlled production execution of migrations `01–04` on Neon `production` (`br-crimson-heart-bd1eo6we`) after quiescence, recovery branch, `pg_dump`, and disposable restore gates passed.
- Actual work completed: Verified `production` (`br-crimson-heart-bd1eo6we`, `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`, `active_other_sessions=0`), ran `R631_01_PreMigration_Check.sql`, created Neon recovery branch `pre-r631-prod-20261215` (`br-shiny-darkness-bdm6s7a3`, `2026-12-15T12:15:06Z`), created and verified `/tmp/pre-r631-prod-20261215.dump` (`268629` bytes, `SHA256: bb67c6ec...`, `457` entries) via disposable PG16 restore (`44|1|4`), executed `20261214_01` → `04` with `ON_ERROR_STOP=1` and SHA-256 injection, ran `R631_02_PostMigration_Check.sql`, set `DevelopmentAuth__AllowAnonymousUserCreation=false` in `NeonProduction`, and ran `97/97` tests on `cycle_maintenance_test`.
- Verified branch identifiers: `production` (`br-crimson-heart-bd1eo6we`), `pre-r631-prod-20261215` (`br-shiny-darkness-bdm6s7a3`), `dryrun-r631-migrations-01-04` (`br-restless-glade-bd7gf59l`, retained unchanged).
- Files inspected/modified: Inspected `20261214_01..04`, `R631_01`, `R631_02`, `ResetPasswordEndpoint.cs`, `LoginRequest.cs`; modified `Cycle App/Cycle App/Properties/launchSettings.json`; created `docs/implementation-prompts/neon-r631-production-migration-execution-01-04-report.md`; updated `IMPLEMENTATION-ROADMAP.md`.
- Migration checksums & execution outcomes: All `4` passed (`63b4f04a...`, `cf013bbf...`, `1da1c431...`, `e71ae672...`).
- Validation & data preservation: `46` tables, `3` views, `98` FKs, `156` indexes, `50` triggers (`0` disabled), `92` functions, `4` `SchemaVersions` rows; Admin `1837d286-34b5-47ed-90fb-6c4ff7da2b63` preserved (`isactive=t`, `not_deleted=t`, `pw_md5` unchanged, `tokenversion=1`); `dotnet build` (`0` errors, `0` warnings), `dotnet test` (`97/97` passed).
- Security decisions: Disabled `DevelopmentAuth__AllowAnonymousUserCreation` in `NeonProduction`; preserved `AdminBootstrap` disabled and `DbConnectionFactory` guards.
- Blockers: None for migration; operator executes manual Admin password recovery via `NeonProduction`.
- Next action: Operator runs `dotnet run --launch-profile NeonProduction` and completes manual forgot-password -> reset-password -> login -> Swagger test.
- Gate status: PRODUCTION MIGRATIONS 01–04 COMPLETE — MANUAL ADMIN RECOVERY GO

### Execution Entry — Neon Production DNS & Database Connectivity Investigation
- Date and time (with timezone): 2026-12-15T18:35:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/neon-production-dns-connectivity-investigation-and-resolution.md`
- Objective and approved scope: Investigate `NpgsqlException: nodename nor servname provided, or not known` at `ForgotPasswordEndpoint.cs:line 69`, verify effective `NeonProduction` configuration, DNS/TCP/PostgreSQL connectivity, and live read-only Neon query execution. Zero schema/data changes.
- Actual exception and failure location: `Npgsql.NpgsqlException: nodename nor servname provided, or not known` (`SocketException` in `System.Net.Dns.GetHostEntryOrAddressesCore` -> `NpgsqlConnector.ConnectAsync`) at `ForgotPasswordEndpoint.cs:line 69` (`2026-12-15T12:41:55.001143Z`, Trace ID `00-f827bba3c2ac2e4fb1a680abfcc2118b-38c9f931e81c28e0-00`).
- Files and configuration sources inspected: `Program.cs`, `DbConnectionFactory.cs`, `launchSettings.json`, `appsettings.json`, `appsettings.Development.json`, `Cycle App.csproj`, `ForgotPasswordEndpoint.cs`, `.NET` User Secrets (`27104ea9-f1cb-4318-8b23-f374d8adf37f`), environment variables.
- Effective connection configuration (excluding secrets): Loaded from User Secrets via `CYCLE_USE_LOCAL_USER_SECRETS=true`; `Host='ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech'`, `Port=5432`, `Database='cycle-maintenance'`, `Username='cycle-maintenance_owner'`, `SSL Mode=Require`, `Channel Binding=Require` (zero whitespace/quotes/malformed characters).
- DNS diagnostic results: `nslookup` (`8.8.8.8`) and `dig` resolved `c-8.us-east-2.aws.neon.tech` (`3.142.41.151`, `3.142.138.241`, `77.112.129.102`); `dscacheutil` resolved IPv6 addresses (`2600:1f16:555:...`).
- TCP connectivity results: `nc -vz -G 5 ... 5432` timed out on IPv4, whereas `psql` and Npgsql in `NeonProduction` connected cleanly over TLS/IPv6+IPv4.
- PostgreSQL connection verification: `psql` (`RC: 0`) verified `cycle-maintenance`, `cycle-maintenance_owner`, `public`, `PostgreSQL 16.16`, `pg_is_in_recovery=f`, `schemaversions_count=4`, `Users.TokenVersion` (`integer NOT NULL DEFAULT 1`).
- Verified root cause: Transient macOS OS/network DNS lookup failure at `12:41:55Z` (not an application bug or malformed connection string); configuration and Neon endpoint are valid and currently reachable.
- Actual corrective changes: None required in application code or connection string; verified live `NeonProduction` read-only DB query (`GET /api/roles/public` -> `200 OK` from Neon `production`).
- Build and test results: `dotnet build` (`0` Error(s), `0` Warning(s)); `dotnet test --no-build` (`97/97` passed on `cycle_maintenance_test`); live `NeonProduction` (`GET /health` `200`, `GET /swagger/v1/swagger.json` `200`, `GET /api/roles/public` `200`).
- Security considerations: All security controls, `TokenVersion`, `AdminBootstrap=false`, `AllowAnonymousUserCreation=false`, and `DbConnectionFactory` guards preserved.
- Remaining blockers: None (connectivity restored; ready for manual Admin password reset/login).
- Technical decisions: Did not add retry hacks or hardcode Neon IP addresses.
- Recommended next action: Operator runs `dotnet run --launch-profile NeonProduction` and completes manual forgot-password -> reset-password -> login -> Swagger verification.
- Gate status: CONNECTIVITY VERIFIED — GO FOR MANUAL AUTHENTICATION VALIDATION

### Execution Entry — Phase 03.2A (User Lifecycle and Soft Deletion Correction)
- Date and time (with timezone): 2026-12-15T20:00:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/03.2A-user-lifecycle-and-soft-deletion-correction.md`
- Authorized scope: Local corrective implementation and isolated testing to separate reversible account deactivation (`IsActive = FALSE, DeletedAt = NULL`) from soft deletion (`IsActive = FALSE, DeletedAt = <timestamp>`), preserve Phase 03.2 security/historical data, check frontend compatibility, and prepare a read-only diagnostic + parameterized recovery proposal for the existing soft-deleted user. No production deployment, remote writes, data restoration, or Git commit/push.
- Outcome: PARTIAL (all Phase 03.2A lifecycle & activation-recovery tests pass; 3 pre-existing unrelated `AnonymousUserCreationTests` fail due to `CreateUserEndpoint.cs` having `Roles("Admin")` without `AllowAnonymous()`).
- Work performed:
  - Verified canonical Revision 6.3.1 schema (`Users` table, `idx_users_isactive WHERE DeletedAt IS NULL`, `idx_users_email_unique`, `idx_users_phone_unique`, `trg_prevent_user_hard_delete_trigger`) natively supports `IsActive = FALSE, DeletedAt = NULL` without a schema migration.
  - Completed `UpdateUserEndpoint.cs` (`PUT /api/users/{id}`): preserved `DeletedAt IS NULL` (no `DeletedAt` mutation on `PUT`), passed `isSoftDelete: false`, kept `activeStatusChanged = existingUser.IsActive != req.IsActive`, and removed the `else` wrapper so explicit `RoleIds`, `GroupIds`, and `ServiceCenterIds` edits apply consistently when `IsActive = false` while omitted (`null`) collections preserve existing relationships.
  - Hardened `PublicResendActivationEndpoint.cs` (`POST /api/auth/resend-activation`) and `AdminResendActivationEndpoint.cs` (`POST /api/users/{id}/resend-activation`) with `TokenVersion == 1` so administratively deactivated accounts (`IsActive = FALSE, TokenVersion >= 2`) cannot bypass deactivation via activation links.
  - Updated frontend `technicians-list.component.ts` (`loadStaff()`) to sync only active users (`u.isActive`) into `miscService.users` so inactive staff are not exposed as assignable technicians.
  - Updated `UserAndTechnicianLifecycleTests.cs` and `TokenVersionAndActivationRecoveryTests.cs` with Phase 03.2A regression coverage.
- Files inspected, reused, modified or created:
  - Backend modified: `Cycle App/Cycle App/Features/Users/Updateuser/UpdateUserEndpoint.cs`, `Cycle App/Cycle App/Features/Authentication/ResendActivation/PublicResendActivationEndpoint.cs`, `Cycle App/Cycle App/Features/Users/ResendActivation/AdminResendActivationEndpoint.cs`, `Cycle App/Cycle App.Tests/UserAndTechnicianLifecycleTests.cs`, `Cycle App/Cycle App.Tests/TokenVersionAndActivationRecoveryTests.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
  - Frontend modified: `src/app/pages/technicians/technicians-list.component.ts`.
- Database target and changes (or none): Isolated local PostgreSQL test database (`cycle_maintenance_test` on `127.0.0.1:5435`); zero schema changes, zero Neon/production writes.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore` (`0 Warning(s), 0 Error(s)`); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`94 passed, 3 failed [pre-existing AnonymousUserCreationTests], 0 skipped, 97 total`).
  - Frontend: `PATH="/usr/local/bin:$PATH" npm test -- --watch=false` (`13/13 files, 74/74 passed`); `PATH="/usr/local/bin:$PATH" npm run build` (`0 errors`, `dist/admin-cy` generated).
- Evidence/report paths: `docs/implementation-prompts/03.2A-user-lifecycle-and-soft-deletion-correction.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Distinguished pending-onboarding accounts from administratively deactivated accounts using `TokenVersion == 1` rather than requiring a schema column or migration; left pre-existing uncommitted `Program.cs`, `launchSettings.json`, and untracked `AnonymousUserCreationTests.cs` untouched.
- Unresolved risks or blockers: Pre-existing 3 `AnonymousUserCreationTests` failures (`Unauthorized` instead of `OK`/`Forbidden` because `CreateUserEndpoint.cs` requires Admin JWT); existing soft-deleted user record in Neon/dev DB remains untouched pending operator diagnostic and separate approval.
- Proposed next action: Operator reviews Phase 03.2A changes, decides on `AnonymousUserCreationTests.cs` disposition and optional deleted-user recovery SQL, and approves Git commit.

### Execution Entry — Phase 03.2B (User Lifecycle Frontend Integration)
- Date and time (with timezone): 2026-12-15T20:42:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/03.2B-user-lifecycle-frontend-integration.md`
- Authorized scope: Frontend user lifecycle integration and regression tests in `/Users/shyamsv/Desktop/cycle` against the Phase 03.2A backend contract, plus roadmap documentation. Zero backend code changes, zero schema migrations, zero production/remote writes, and no Git commits or pushes.
- Outcome: PARTIAL (all in-scope frontend implementation, TypeScript check, production build, and 79/79 Vitest unit tests pass; live interactive browser smoke test against a running backend and `IsPendingActivation` backend capability flag remain pending).
- Work performed:
  - Added `UserServiceCenterDto`, `UserResponse.serviceCenters`, and `UpdateUserRequest.serviceCenterIds` / `primaryServiceCenterId` in `src/app/models/api.models.ts`.
  - Added local `All` / `Active` / `Inactive` status filter (`p-selectbutton` + `filteredUsers` computed signal) in `src/app/pages/technicians/technicians-list.component.ts`, with explicit note that `Inactive` includes pending-activation accounts until the backend exposes a dedicated flag.
  - Added dedicated **Deactivate** (`PUT /api/users/{id}` with `isActive: false`) and **Reactivate** (`PUT /api/users/{id}` with `isActive: true`) actions and distinct confirmation `<p-dialog>` modals, separate from **Confirm Soft Deletion** (`DELETE /api/users/{id}`), preserving omitted `roleIds`/`groupIds`/`serviceCenterIds` on status-only mutations and guarding self-deactivation/self-deletion in the UI (`isSelfUser`).
  - Eliminated redundant `GET /api/tickets` calls after user create/update/deactivate/reactivate/delete (`refreshUsersOnly()` / local `syncActiveMiscUsers()`), and excluded inactive staff from `availableStaffCount` and `miscService.users`.
  - Added 5 regression tests in `src/app/pages/technicians/technicians-list.component.spec.ts`.
- Files inspected, reused, modified or created:
  - Frontend modified: `src/app/models/api.models.ts`, `src/app/pages/technicians/technicians-list.component.ts`, `src/app/pages/technicians/technicians-list.component.spec.ts`.
  - Docs modified: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): None (frontend Vitest suite uses mocked HTTP/services; zero Neon/local DB writes).
- Validation commands and actual results:
  - `PATH="/usr/local/bin:$PATH" npm test -- --watch=false`: `13/13` test files passed, `79/79` tests passed (`0` failed, `0` skipped).
  - `PATH="/usr/local/bin:$PATH" npx tsc --noEmit`: `0` errors.
  - `PATH="/usr/local/bin:$PATH" npm run build`: `0` errors (`dist/admin-cy`, `2.78 MB` initial total).
  - Prior Phase 03.2A backend run (no backend code modified in Phase 03.2B): `94/97` passed (`3` pre-existing `AnonymousUserCreationTests` failures).
- Evidence/report paths: `docs/implementation-prompts/03.2B-user-lifecycle-frontend-integration.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Did not invent a client-side `Pending Activation` badge because `GET /api/users` returns only `isActive: boolean` (and `TokenVersion` must not be exposed to the browser).
- Unresolved risks or blockers: `GET /api/users` lacks a safe `isPendingActivation` boolean (proposed minimal backend extension for approval); live interactive browser smoke test was not executed in this turn.
- Proposed next action: Operator approves optional `IsPendingActivation` field on `GetUserResponse` (or accepts current `Inactive` filter note) and approves Git commits for frontend/docs changes.

### Execution Entry — Phase 03.2C (User Activation State and Lifecycle Finalization)
- Date and time (with timezone): 2026-12-15T22:50:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/03.2C-user-activation-state-and-lifecycle-finalization.md`
- Authorized scope: Final closure of User & Technician Management lifecycle states (`Pending onboarding`, `Active`, `Administratively inactive`, `Soft-deleted`), backend `IsPendingActivation` contract, `PUT` bypass prevention, resolution of obsolete `AnonymousUserCreationTests`, frontend state/filter/action integration, full automated tests/builds, live isolated browser smoke test, and roadmap closure. Zero production writes, zero schema migrations, and no commits/pushes.
- Outcome: PASS (all acceptance criteria met: `98/98` backend tests passing, `80/80` frontend tests passing, `0` TS/build errors, and `8/8` live isolated browser smoke-test steps passing with `0` console/network errors).
- Work performed:
  - Audited all `TokenVersion` and `UserTokens` transitions; centralized `UserLifecycleHelper.IsPendingActivation(isActive, deletedAt, tokenVersion)` (`!isActive && !deletedAt.HasValue && tokenVersion == 1`).
  - Added server-computed `IsPendingActivation` to `GetUserResponse` and `GetUserEndpoint` without exposing `TokenVersion`.
  - Updated `ActivateAccountEndpoint` to increment `TokenVersion` (`1 -> 2`) on activation, and updated `UpdateUserEndpoint` to reject `PUT IsActive = true` on pending accounts with `409 Conflict`, increment `TokenVersion` only on `activeStatusChanged || (existingUser.IsActive && rolesChanged)`, and revoke unused tokens only on `activeStatusChanged && !req.IsActive`.
  - Reused `UserLifecycleHelper.IsPendingActivation` in `PublicResendActivationEndpoint` and `AdminResendActivationEndpoint`.
  - Updated 3 obsolete anonymous-creation tests in `AnonymousUserCreationTests.cs` to assert `401 Unauthorized` for unauthenticated requests, `403 Forbidden` for non-Admin requests, and `200 OK` for Admin-authorized creation; added `PendingOnboardingUser_ExposesIsPendingActivationWithoutTokenVersion_PreservesPendingAcrossEdits_AndBlocksPutBypass` in `UserAndTechnicianLifecycleTests.cs`.
  - Extended `UserResponse` (`isPendingActivation?: boolean`) in `src/app/models/api.models.ts`; updated `src/app/pages/technicians/technicians-list.component.ts` with `All` / `Active` / `Inactive` / `Pending Activation` filters, distinct badges, state-specific actions (`Deactivate` / `Reactivate` / `Resend Activation`), legacy-API compatibility mode, disabled `Active Staff Member` checkbox for pending users in Edit modal, and role-eligible `syncActiveMiscUsers()`; added 2 new tests in `technicians-list.component.spec.ts`.
  - Executed live browser smoke test at `http://localhost:4200` against isolated `Testing` backend (`http://127.0.0.1:5288`, `cycle_maintenance_test`, disposable `p032c_*` fixtures), then soft-deleted/revoked `p032c_*` fixtures and restored `public/config.json`.
- Files inspected, reused, modified or created:
  - Backend: `Cycle App/Cycle App/Features/Users/UserLifecycleHelper.cs`, `Cycle App/Cycle App/Features/Users/Getuser/GetUserResponse.cs`, `Cycle App/Cycle App/Features/Users/Getuser/GetUserEndpoint.cs`, `Cycle App/Cycle App/Features/Users/Updateuser/UpdateUserEndpoint.cs`, `Cycle App/Cycle App/Features/Users/ResendActivation/AdminResendActivationEndpoint.cs`, `Cycle App/Cycle App/Features/Authentication/ActivateAccount/ActivateAccountEndpoint.cs`, `Cycle App/Cycle App/Features/Authentication/ResendActivation/PublicResendActivationEndpoint.cs`, `Cycle App/Cycle App.Tests/AnonymousUserCreationTests.cs`, `Cycle App/Cycle App.Tests/UserAndTechnicianLifecycleTests.cs`.
  - Frontend: `src/app/models/api.models.ts`, `src/app/pages/technicians/technicians-list.component.ts`, `src/app/pages/technicians/technicians-list.component.spec.ts`.
  - Docs: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Isolated local PostgreSQL `cycle_maintenance_test` (`127.0.0.1:5435`); zero schema changes, zero Neon/production writes.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore` (`0 Warning(s), 0 Error(s)`); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`98 passed, 0 failed, 0 skipped`).
  - Frontend: `PATH="/usr/local/bin:$PATH" npm test -- --watch=false` (`13/13 files, 80/80 passed`); `PATH="/usr/local/bin:$PATH" npx tsc --noEmit` (`0 errors`); `PATH="/usr/local/bin:$PATH" npm run build` (`0 errors`, `dist/admin-cy` `2.78 MB`).
  - Live Browser Smoke Test (`http://localhost:4200` -> `http://127.0.0.1:5288`): `8/8` steps passed, `0` console errors, `0` failed requests; filters `0` API calls, deactivate/reactivate `2` API calls (`PUT` + `GET /api/users`), resend `1` API call (`POST 200`).
- Evidence/report paths: `docs/implementation-prompts/03.2C-user-activation-state-and-lifecycle-finalization.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Used `TokenVersion == 1` with `ActivateAccountEndpoint` `TokenVersion + 1` and `UpdateUserEndpoint` status/active-role-only increment so all 4 states are reliably distinguished with zero schema migration.
- Unresolved risks or blockers: None for User & Technician Management (existing production soft-deleted user record remains untouched for separate operator-approved recovery if needed).
- Proposed next action: Operator reviews diffs and approves separate backend and frontend Git commits.
- Closure cross-reference: Phases 03.2, 03.2A, 03.2B, and 03.2C User & Technician Management lifecycle requirements are now closed and verified end-to-end.

### Execution Entry — Phase 03.2 Final Closure & Git Checkpoint
- Date and time (with timezone): 2026-12-15T23:06:00+05:30
- Prompt filename / work package: Phase 03.2 Final Closure and Git Commit Approval (`03.2`, `03.2A`, `03.2B`, `03.2C`)
- Authorized scope: Inspect backend and frontend diffs, verify secret-free scope compliance, record final Phase 03.2 closure (including resolution of Phase 03.2A and 03.2B outstanding issues), and create approved local Git commits without pushing or modifying databases.
- Outcome: PASS (Phase 03.2 User & Technician Management closed; all 3 Phase 03.2A `AnonymousUserCreationTests` failures resolved via security-aligned Admin-only tests `98/98`; Phase 03.2B `IsPendingActivation` backend contract and live browser smoke test `8/8` completed).
- Work performed:
  - Verified clean diffs and zero credentials/temporary config in both `feature/phase-03-canonical-backend` and `resetpassword`.
  - Recorded final Phase 03.2 closure and committed verified Phase 03.2C changes locally in both repositories.
- Files inspected, reused, modified or created:
  - Backend committed files: `Cycle App/Cycle App/Features/Users/UserLifecycleHelper.cs`, `Cycle App/Cycle App/Features/Users/Getuser/GetUserResponse.cs`, `Cycle App/Cycle App/Features/Users/Getuser/GetUserEndpoint.cs`, `Cycle App/Cycle App/Features/Users/Updateuser/UpdateUserEndpoint.cs`, `Cycle App/Cycle App/Features/Users/ResendActivation/AdminResendActivationEndpoint.cs`, `Cycle App/Cycle App/Features/Authentication/ActivateAccount/ActivateAccountEndpoint.cs`, `Cycle App/Cycle App/Features/Authentication/ResendActivation/PublicResendActivationEndpoint.cs`, `Cycle App/Cycle App.Tests/AnonymousUserCreationTests.cs`, `Cycle App/Cycle App.Tests/UserAndTechnicianLifecycleTests.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
  - Frontend committed files: `src/app/models/api.models.ts`, `src/app/pages/technicians/technicians-list.component.ts`, `src/app/pages/technicians/technicians-list.component.spec.ts`.
- Database target and changes (or none): None during closure.
- Validation commands and actual results: Prior verified Phase 03.2C results: Backend `dotnet build` (`0` errors, `0` warnings), `dotnet test` (`98/98` passed); Frontend `npm test -- --watch=false` (`80/80` passed), `npx tsc --noEmit` (`0` errors), `npm run build` (`0` errors); Live browser smoke test (`8/8` passed).
- Evidence/report paths: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Left untracked prompt files (`03.2B-user-lifecycle-frontend-integration.md`, `03.2C-user-activation-state-and-lifecycle-finalization.md`) unstaged unless separately requested; no remote push executed.
- Unresolved risks or blockers: None for Phase 03.2.
- Proposed next action: Await operator instruction before resuming or starting subsequent phases.

### Execution Entry — Phase 09.1 (Comprehensive Page-Wise API and Dashboard Audit)
- Date and time (with timezone): 2026-12-15T23:25:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.1-comprehensive-page-wise-api-and-dashboard-audit.md`
- Authorized scope: Read-only audit of all frontend routes, pages, widgets, Angular services, backend FastEndpoints routes, Dapper SQL queries, and network call patterns; draft page-wise dashboard designs and API optimization proposals. Zero application source edits, zero database writes, zero commits/pushes.
- Outcome: PARTIAL (all static route/widget/endpoint/SQL audits, 7 audit deliverables, proposed dashboard designs, and optimization proposals completed; live browser byte/timing measurements on routes outside Phase 03.2C's `/admin/login`, `/technicians`, `/services/new` were not re-executed because port `5277` is bound to an external `NeonProduction` listener and Phase 09.1 prohibits config/fixture edits).
- Work performed:
  - Inventoried `32` registered route entries (`19` unique routed pages) in `/Users/shyamsv/Desktop/cycle/src/app/app.routes.ts` and `47` runtime backend endpoints (`45` FastEndpoints in `Features/` + `2` minimal endpoints).
  - Identified `10` unused backend endpoints already built for pagination/scoping/dashboard (`GET /api/dashboard/tickets`, `GET /api/customers`, `GET /api/customers/{id}`, `GET /api/tickets/assigned`, `GET /api/customers/{id}/service-history`, `GET /api/cycles/{id}/service-history`, etc.).
  - Documented major over-fetching patterns: `ServiceDashboardComponent` calling `GET /api/tickets` + `4` `misc/*` endpoints while duplicating `StatsWidget` cards; `ServicesListComponent` calling `7` GETs on init and repeating all `7` on every mutation; `CustomersListComponent` ignoring paginated `GET /api/customers`; `CustomerDetail`, `BicycleDetail`, `TechnicianDetail`, and `TechniciansList` downloading full `GET /api/tickets` (max 100 rows) for client-side filtering/counting.
  - Created all 7 audit deliverables under `docs/audit-reports/phase-09.1/`.
- Files inspected, reused, modified or created:
  - Created: `docs/audit-reports/phase-09.1/FRONTEND_PAGE_INVENTORY.md`, `PAGE_WISE_DATA_REQUIREMENTS.md`, `API_ENDPOINT_INVENTORY.md`, `FRONTEND_API_MAPPING.md`, `API_NETWORK_BASELINE.md`, `DASHBOARD_DESIGN_DRAFT.md`, `API_OPTIMIZATION_PROPOSAL.md`.
  - Modified: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): None (zero DB queries or writes).
- Validation commands and actual results: Read-only source inspections (`grep`, `read_file`, `git status -s`); zero source files modified in either repository.
- Evidence/report paths: `docs/audit-reports/phase-09.1/` (7 files) and `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Proposed `09.2` (design approval) → `09.3` (backend consolidation/pagination) → `09.4` (frontend integration) → `09.5` (measured verification) without overwriting existing roadmap phase IDs.
- Unresolved risks or blockers: Full per-route runtime byte/timing baseline across all authenticated routes requires an isolated local test server on a non-conflicting port with read-only browser capture.
- Proposed next action: Operator reviews Phase 09.1 deliverables and approves Phase 09.2 dashboard designs, metric definitions, and optimization scope.

### Execution Entry — Phase 09.2 (Dashboard and Page-Wise Data Requirements Specification)
- Date and time (with timezone): 2026-12-15T23:35:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.2-dashboard-and-page-wise-data-requirements-specification.md`
- Authorized scope: Documentation-only specification of page-wise dashboard designs, canonical metric dictionary (`Asia/Kolkata`), API contracts, frontend caching/request budgets, acceptance test plan, and Phase 09.3–09.5 sequence using all 10 approved decisions and Phase 09.1 evidence. Zero source edits, zero DB writes, zero commits/pushes.
- Outcome: PARTIAL (all 7 Phase 09.2 specification documents completed and reconciled against source; full per-route runtime byte/timing baseline capture remains deferred to pre-09.3 isolated test run because port `5277` is bound to external `NeonProduction`).
- Work performed:
  - Reconciled `32` route entries (`20` unique routed components), `47` FastEndpoints + `1` `/health` (`48` total routes), and all `9` seeded canonical `Statuses` (`dbcreation/cycle_maintenance_final_schema.sql:2737-2746`), identifying that `GetDashboardSummaryEndpoint` omitted `On Hold`, `Quality Check`, `Ready for Collection`, and `Delivered`.
  - Specified `Asia/Kolkata` date preset boundaries (`Today`, `Last 7 days`, `This month`, `Custom`), `OpenQueue` (`s.IsTerminal = FALSE`), `pageSize = 20` default, `GET /api/tickets` `PagedTicketsResponse` + scoped filters, `GET /api/cycles` pagination, `GET /api/users/workload`, and `MiscService` session caching/invalidation.
  - Created all 7 specification documents under `docs/audit-reports/phase-09.2/`.
- Files inspected, reused, modified or created:
  - Created: `docs/audit-reports/phase-09.2/APPROVED_REQUIREMENTS_AND_DECISION_REGISTER.md`, `DASHBOARD_AND_PAGE_DESIGN_SPECIFICATION.md`, `METRIC_DICTIONARY_AND_DATE_FILTERS.md`, `PAGE_WISE_DATA_AND_API_CONTRACTS.md`, `FRONTEND_INTEGRATION_AND_CACHE_PLAN.md`, `BASELINE_AND_ACCEPTANCE_TEST_PLAN.md`, `PHASE_09_IMPLEMENTATION_SEQUENCE.md`.
  - Modified: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): None (zero DB queries or writes).
- Validation commands and actual results: Read-only source/schema inspections; zero application source modifications in either repository.
- Evidence/report paths: `docs/audit-reports/phase-09.2/` (7 files) and `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Recommended keeping 4-card dashboard KPI strip as snapshot/lifetime while scoping Activity Chart to selected IST date preset; recommended coordinated wrapper migration for `GET /api/tickets` and `GET /api/cycles`.
- Unresolved risks or blockers: Isolated runtime byte/timing baseline for non-03.2C routes must be captured on a separate local port before Phase 09.3 code edits.
- Proposed next action: Operator reviews Phase 09.2 deliverables, confirms the 3 non-blocking contract details, and approves Phase 09.3 implementation.


### Execution Entry — Phase 09.3 (Backend API Consolidation and SQL Optimization)
- Date and time (with timezone): 2026-12-16T06:03:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.3-backend-api-consolidation-and-sql-optimization.md`
- Authorized scope: Capture pre-edit isolated runtime and SQL `EXPLAIN (ANALYZE, BUFFERS)` baseline; implement four approved backend endpoint extensions (`GET /api/dashboard/summary`, `GET /api/tickets`, `GET /api/cycles`, `GET /api/misc/customers`) and one new Admin-only workload endpoint (`GET /api/users/workload`); preserve full legacy compatibility and authorization/lifecycle guards; produce Phase 09.3 audit/comparison/handoff deliverables. Zero frontend edits, zero schema migrations, zero Neon production contact, zero commits/pushes.
- Outcome: PASS (all 5 backend endpoints implemented and verified; `103/103` backend tests and `80/80` frontend Vitest specs + `tsc` + `ng build` pass; pre-edit and post-edit API + SQL `EXPLAIN` comparisons completed on isolated `127.0.0.1:5288` + `cycle_maintenance_test` at `127.0.0.1:5435`). Note on 09.1/09.2 deferred baseline: isolated HTTP/API and PostgreSQL `EXPLAIN (ANALYZE, BUFFERS)` baselines were resolved and captured before edits; live browser capture on `127.0.0.1:4201` timed out after 60s on the interactive `execute_url` permission prompt, so browser-level transfer/decoded bytes per Angular route remain for Phase 09.5.
- Work performed:
  - Seeded disposable `p093` fixture set (`130` active tickets across all 9 canonical statuses, `3` soft-deleted tickets, zero-job/pending/inactive/deleted staff, multi-center assignments, and IST boundary timestamps) and captured pre-edit API + SQL `EXPLAIN (ANALYZE, BUFFERS)` baseline.
  - Extended `GetDashboardSummaryEndpoint` with `Asia/Kolkata` date presets (`today`, `7d` default, `month`, `custom` max 90 inclusive days), all 9 statuses reconciled (`OpenQueueTickets` via `s.IsTerminal = FALSE`, `OtherOpenTickets`, `UnexpectedStatusTickets`), zero-filled IST `Activity` series, and oldest-first `IntakeQueue` (max 10, PII masked for non-Admin), preserving legacy `AssignedTickets` semantics for Technician/Employee.
  - Extended `GetTicketsEndpoint` & `GetTicketsResponse` with `paged=true` opt-in (`PagedTicketsResponse`, default `pageSize=20`, max `100`), `customerId`/`cycleId`/`assigneeId` filters, `403` guard on cross-assignee queries by non-Admin, and `RepeatableRead` faceted `statusCounts` across all 9 canonical statuses, preserving legacy raw array without `paged=true`.
  - Extended `GetCyclesEndpoint`, `GetCyclesRequest`, & `GetCycleResponse` with `paged=true` opt-in (`PagedCyclesResponse`, default `pageSize=20`, max `100`, `RepeatableRead` snapshot), preserving legacy raw array without `paged=true`.
  - Extended `Features/Misc/GetCustomers/GetCustomersEndpoint` with opt-in bounded typeahead (`search` or `limit`, default `50`, max `100`), preserving full active array when no parameters are supplied.
  - Added Admin-only `GET /api/users/workload` (`GetUsersWorkloadEndpoint`) returning `[{ userId, activeJobs, completedJobs }]` via single grouped `LEFT JOIN` matching `GET /api/users` non-deleted population.
  - Added `Phase093ConsolidationAndSqlTests` (5 integration test suites) and captured post-edit API + SQL `EXPLAIN` comparisons.
- Files inspected, reused, modified or created:
  - Modified: `Cycle App/Cycle App/Features/DashBoards/GetSummary/GetDashboardSummaryEndpoint.cs`, `Cycle App/Cycle App/Features/Tickets/GetTickets/GetTicketsEndpoint.cs`, `Cycle App/Cycle App/Features/Tickets/GetTickets/GetTicketsResponse.cs`, `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCyclesEndpoint.cs`, `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCyclesRequest.cs`, `Cycle App/Cycle App/Features/Cycles/GetCycle/GetCycleResponse.cs`, `Cycle App/Cycle App/Features/Misc/GetCustomers/GetCustomersEndpoint.cs`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
  - Created: `Cycle App/Cycle App/Features/Users/GetWorkload/GetUsersWorkloadEndpoint.cs`, `Cycle App/Cycle App.Tests/Phase093ConsolidationAndSqlTests.cs`, `docs/audit-reports/phase-09.3/ISOLATED_NETWORK_AND_SQL_BASELINE.md`, `BACKEND_API_CONTRACTS_AND_COMPATIBILITY.md`, `BACKEND_IMPLEMENTATION_REPORT.md`, `SQL_PERFORMANCE_COMPARISON.md`, `BACKEND_TEST_AND_SECURITY_REPORT.md`, `PHASE_09_4_FRONTEND_HANDOFF.md`.
- Database target and changes (or none): Local `cycle_maintenance_test` (`127.0.0.1:5435`) only; zero schema migrations/DDL. Disposable `p093` unlocked tickets (`103`), cycles (`12`), customers (`7`), and users (`6`) soft-deleted; `30` completed (`IsLocked=TRUE`) `p093` tickets preserved by `trg_enforce_ticket_completion_lock`.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --verbosity minimal` (`0` errors, `0` warnings); `dotnet test "Cycle App.sln" --verbosity minimal` (`103/103` passed, `0` failed, `0` skipped, `30s`).
  - Frontend (unchanged): `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`80/80` passed across 13 files); `npx tsc --noEmit` (`0` errors); `npm run build` (`0` errors).
- Evidence/report paths: `docs/audit-reports/phase-09.3/` (6 files) and `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Preserved opt-in `paged=true` on `GET /api/tickets` and `GET /api/cycles`, and opt-in `search`/`limit` on `GET /api/misc/customers`, so existing frontend consumers continue working until Phase 09.4 migration; matched `GET /api/users/workload` to `GET /api/users` (`Users WHERE DeletedAt IS NULL`).
- Unresolved risks or blockers: None for Phase 09.3 backend scope.
- Proposed next action: Operator reviews Phase 09.3 deliverables and approves Phase 09.4 frontend integration and session caching.


### Execution Entry — Phase 09.3A (Backend Verification and Baseline Recovery)
- Date and time (with timezone): 2026-12-16T12:12:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.3A-backend-verification-and-baseline-recovery.md`
- Authorized scope: Reconcile Phase 09.3 dataset count drift, recover the missing pre-edit browser baseline using an isolated Git worktree of backend `b5aae4c` and frontend `186ef06` against a fresh disposable PostgreSQL instance (`127.0.0.1:5436`), run controlled apples-to-apples API comparisons, investigate the `225,018`-byte workload payload, audit `Phase093ConsolidationAndSqlTests.cs` coverage, verify config restoration, and run full backend/frontend regression suites. Zero application source edits, zero migrations, zero commits/pushes, zero Phase 09.4 work.
- Outcome: PASS (browser baseline recovered across all 12 routes/actions on `b5aae4c` + `186ef06`; controlled `5436` API comparison and contract assertions passed; `103/103` backend tests and `80/80` frontend Vitest specs + `tsc` + `ng build` passed; temporary worktree, `5436` DB, and frontend `config.json` cleaned up).
- Work performed:
  - Reconciled 09.3 dataset drift (`1,315` -> `1,382` tickets, `2,554` -> `2,711` users) to `dotnet test` inserting non-deleted rows into shared `cycle_maintenance_test` (`5435`) between pre/post runs.
  - Created fresh disposable PostgreSQL 16 on `127.0.0.1:5436` (`cycle_maintenance_final_schema.sql` + `20261214_01..04` + secondary center + controlled `150`-ticket / `55`-cycle / `28`-customer / `16`-user snapshot) and detached worktree `/tmp/p093a_backend_b5aae4c` (`b5aae4c`).
  - Captured live Chrome DevTools network baseline on `http://127.0.0.1:4201` (`186ef06` -> `5289` `b5aae4c`) across `/admin/login`, Sign In -> `/services`, `/`, `/services`, `/services/new` (+ customer select), `/customers`, `/customers/:id`, `/bicycles`, `/bicycles/:id`, `/technicians`, `/technicians/:id`, and `/service-history`.
  - Ran identical 5-run HTTP/API comparison and contract assertions for `b5aae4c` (`5289`) vs Phase 09.3 (`5288`) against `5436`.
  - Documented root cause of `225,018`-byte `/api/users/workload` payload (`2,711` rows in `5435` including `144` `UserType='Customer'` rows and accumulated `dotnet test` `Staff` rows; accuracy benefit vs payload size).
  - Mapped all approved Phase 09.3 acceptance criteria to `Phase093ConsolidationAndSqlTests.cs` and documented missing xUnit assertions/gaps.
  - Created all 4 deliverables under `docs/audit-reports/phase-09.3A/`.
- Files inspected, reused, modified or created:
  - Created: `docs/audit-reports/phase-09.3A/BASELINE_RECOVERY_REPORT.md`, `CONTROLLED_API_PERFORMANCE_COMPARISON.md`, `ACCEPTANCE_CRITERIA_TEST_MAPPING.md`, `PHASE_09_3_FINAL_CLOSURE_REPORT.md`.
  - Modified: `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Ephemeral disposable PostgreSQL 16 on `127.0.0.1:5436` created and destroyed after verification; `5435` used read-only for `dotnet test`; `5277` (`NeonProduction`) untouched.
- Validation commands and actual results:
  - Backend: `dotnet test "Cycle App.sln" --verbosity minimal` (`103/103` passed, `0` failed, `0` skipped, `34s`).
  - Frontend (unchanged): `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`80/80` passed across 13 files); `npx tsc --noEmit` (`0` errors); `npm run build` (`0` errors).
- Evidence/report paths: `docs/audit-reports/phase-09.3A/` (4 files), `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Preserved `Phase093ConsolidationAndSqlTests.cs` unchanged during 09.3A audit and documented optional xUnit gap closures for 09.5/pre-commit.
- Unresolved risks or blockers: None for Phase 09.3 closure.
- Proposed next action: Operator approves Phase 09.3 local commit and Phase 09.4 frontend optimization.


### Execution Entry — Phase 09.3 & 09.3A Final Closure & Git Checkpoint
- Date and time (with timezone): 2026-12-16T12:16:00+05:30
- Prompt filename / work package: `Phase 09.3 & 09.3A Local Git Commit Approval`
- Authorized scope: Verify clean diff and secret-free compliance, record final Phase 09.3 & 09.3A closure summary, and create the approved local Git commit on `feature/phase-03-canonical-backend` without pushing, migrating, or starting Phase 09.4.
- Outcome: PASS — Ready for Phase 09.4 (Frontend Optimization & Session Caching).
- Closure Summary:
  - **Recovered Browser Baseline (`b5aae4c` + `186ef06` on `5436`):** Captured across all 12 routes/actions (`/admin/login` 0 GETs, Sign In → `/services` 8 calls, `/` 6 calls / `98,997 B` tickets, `/services` 7 calls, `/services/new` 6 init + 1 on customer select, `/customers` 1, `/customers/:id` 3, `/bicycles` 2, `/bicycles/:id` 2, `/technicians` 4, `/technicians/:id` 2, `/service-history` 1).
  - **Controlled API Benchmark (`5436` identical 150-ticket snapshot):** `GET /api/tickets?paged=true` `19,841 B` (`-79.9%` vs legacy `98,697 B`, `6.76 ms`); `customerId`-scoped `6,202 B` (`-93.7%`); `cycleId`-scoped `3,231 B` (`-96.7%`); `GET /api/cycles?paged=true` `8,015 B` (`-63.4%` on 55 rows, `-98.2%` on >1k rows, `1.42 ms`); `GET /api/users/workload` `1,335 B` (`1.09 ms`).
  - **Regression Results:** Backend `dotnet test` **`103/103`** passed; Frontend Vitest **`80/80`** passed, `npx tsc --noEmit` `0` errors, `npm run build` `0` errors.
  - **Remaining Automated Test Coverage Gaps (for Phase 09.5):** Explicit xUnit assertions in `Phase093ConsolidationAndSqlTests.cs` for `customerId`/`cycleId`/`priorityId`/`serviceCenterId`/`search`/`sortBy` on `/api/tickets`, `isActive`/`search`/`customerId` on `/api/cycles`, `preset=month`, `%`/`_` escaping in `/api/misc/customers`, and `Cancelled`/deleted exclusions in `/api/users/workload`.
  - **Pre-Existing Frontend Issues (for Phase 09.4):** `NG0100: ExpressionChangedAfterItHasBeenCheckedError` logged on `/customers/:id`, `/bicycles/:id`, and `/technicians/:id`; `/services` lacks search/filter `<input>` controls in `main`.
  - **Staff vs Customer Account Population Concern:** `GET /api/users` and `GET /api/users/workload` query `Users WHERE DeletedAt IS NULL` without filtering `UserType = 'Staff'` (`144` `UserType = 'Customer'` rows present in `5435`, contributing to the `225,018`-byte / `2,711`-row workload payload); evaluate separately if customer identities should be excluded from `/technicians`.
  - **Phase 09.4 Readiness:** Approved and ready to proceed upon operator go-ahead.


### Execution Entry — Phase 09.4 (Frontend Optimization and Session Caching)
- Date and time (with timezone): 2026-12-16T12:50:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.4-frontend-optimization-and-session-caching.md`
- Authorized scope: Verify Phase 09.3 backend commit `640db4f` on `feature/phase-03-canonical-backend`; migrate all applicable Angular pages in `/Users/shyamsv/Desktop/cycle` (`resetpassword`, baseline `186ef06`) to Phase 09.3 APIs (`dashboard/summary`, `paged=true` tickets/cycles, bounded `misc/customers`, `users/workload`), implement identity-scoped `SessionCacheService` with mutation invalidation, fix `NG0100` detail-page errors, and verify desktop/mobile in isolated Chrome DevTools. Zero backend edits, zero migrations, zero NeonProduction access, zero commits/pushes, zero Phase 09.5 execution.
- Outcome: PARTIAL (all frontend migrations, `SessionCacheService`, `87/87` Vitest specs, `tsc`, `ng build`, `103/103` backend regression, and live Chrome DevTools request-count / desktop-mobile / Technician role-switch checks passed; `evaluate_script` timed out on a permission prompt so browser JS `PerformanceResourceTiming` byte/duration telemetry and 1 remaining `NG0100` in `_ServiceFormComponent` carry forward to Phase 09.5).
- Work performed:
  - Verified Phase 09.3 backend commit `640db4f` (`feat(phase-09.3): consolidate dashboard, paged tickets/cycles, bounded customer lookup, and staff workload APIs`) on `feature/phase-03-canonical-backend`.
  - Added typed models in `src/app/models/api.models.ts` and created `src/app/services/session-cache.service.ts` (identity/role/facility-scoped, `shareReplay(1)` coalescing, error eviction, stale in-flight rejection, LRU=25 bounded search, synchronous `AuthService.clearAuthState()` clearing).
  - Migrated `MiscService`, `DashboardService`, `TicketService`, `CycleService`, `CustomerService`, `UserService` with paged/bounded/workload methods and mutation invalidation matrix.
  - Migrated `ServiceDashboardComponent` (+ `ServiceActivityWidget`, `TodayScheduleWidget`, `ServiceTodayJobsWidget`) to 2 initial GETs, single 4-card KPI strip, IST date presets (`today`, `7d`, `month`, `custom` max 90 days), `ServicesListComponent` to lazy server pagination (`pageSize=20`) + debounced search + 9-status facet pills, `ServiceFormComponent` to debounced bounded customer typeahead + edit hydration, `CustomersListComponent` / `CustomerDetailComponent`, `BicyclesListComponent` / `BicycleDetailComponent`, and `TechniciansListComponent` / `TechnicianDetailComponent` (`GET /api/users/workload` + `assigneeId` scoped tickets), eliminating `NG0100` on all 3 detail pages.
  - Verified in isolated Chrome DevTools (`127.0.0.1:4201` -> `127.0.0.1:5288` -> fresh `127.0.0.1:5436` controlled 150-ticket snapshot) at `1440×900` and `390×844` (10 business pages reduced from `34` to `14` warm initial GETs), then restored `public/config.json` and cleaned up `5288`/`4201`/`5436`.
  - Created all 7 deliverables under `docs/audit-reports/phase-09.4/`.
- Files inspected, reused, modified or created:
  - Frontend modified (`18` files): `src/app/models/api.models.ts`, `src/app/common/services/auth.service.ts`, `src/app/services/{misc,dashboard,ticket,cycle,customer,user}.service.ts`, `src/app/pages/service-dashboard/{service-dashboard,service-activity,today-schedule,service-today-jobs}.component.ts`, `src/app/pages/services-mgmt/{services-list,service-form}.component.ts`, `src/app/pages/customers/{customers-list,customer-detail}.component.ts`, `src/app/pages/bicycles/{bicycles-list,bicycle-detail}.component.ts`, `src/app/pages/bicycles/bicycles-list.component.spec.ts`, `src/app/pages/technicians/{technicians-list,technician-detail}.component.ts`, `src/app/pages/technicians/technicians-list.component.spec.ts`.
  - Frontend created (`2` files): `src/app/services/session-cache.service.ts`, `src/app/services/phase094-optimization.spec.ts`.
  - Backend docs created (`7` files): `docs/audit-reports/phase-09.4/{PREFLIGHT_AND_CONSUMER_MIGRATION_MAP,FRONTEND_IMPLEMENTATION_REPORT,SESSION_CACHE_AND_INVALIDATION_REPORT,BROWSER_NETWORK_COMPARISON,DESKTOP_MOBILE_UI_VERIFICATION,FRONTEND_TEST_AND_REGRESSION_REPORT,PHASE_09_5_PERFORMANCE_HANDOFF}.md`.
  - Backend docs modified (`1` file): `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Database target and changes (or none): Ephemeral disposable PostgreSQL 16 on `127.0.0.1:5436` created and destroyed after browser verification; `5435` used for `dotnet test`; `5277` (`NeonProduction`) untouched.
- Validation commands and actual results:
  - Frontend: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`87/87` passed across 14 files); `npm run build` (`0` errors).
  - Backend (unchanged): `dotnet test "Cycle App.sln" --verbosity minimal` (`103/103` passed, `0` failed, `0` skipped, `29s`).
- Evidence/report paths: `docs/audit-reports/phase-09.4/` (7 files), `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Decisions and deviations: Preserved `StatsWidget` for demo `pages/dashboard/dashboard.ts` only; preserved legacy array methods on `TicketService`, `CycleService`, and `MiscService` until post-09.5 retirement; kept `GET /api/users` + `GET /api/users/workload` joined by `userId` without inferring `userType` from email/name.
- Unresolved risks or blockers: Browser `evaluate_script` permission timeout prevented JS `PerformanceResourceTiming` byte/duration capture (deferred to 09.5); `_ServiceFormComponent` `customerOptions` `NG0100` deferred to 09.5 polish.
- Proposed next action: Operator reviews Phase 09.4 changes/reports and approves local frontend commit + Phase 09.5 end-to-end performance certification.

### Execution Entry — Phase 09.4 Local Git Commit Approval (Frontend + Documentation)
- Date and time (with timezone): 2026-12-16T12:56:41+05:30
- Prompt filename / work package: `Phase 09.4 — Local Git Commit Approval`
- Authorized scope: Verify `640db4f` on `feature/phase-03-canonical-backend` and `186ef06` baseline on `resetpassword`; stage and commit approved Phase 09.4 frontend changes (`be1ea42`) and backend documentation/reports using explicit paths; record remaining Phase 09.5 verification requirements; preserve `PARTIAL` verdict; zero pushes, zero NeonProduction access, zero Phase 09.5 execution.
- Outcome: PARTIAL (local frontend commit `be1ea42` created on `resetpassword`; `PARTIAL` verdict preserved until Phase 09.5 final certification).
- Work performed:
  - Verified backend commit `640db4f` intact with zero unauthorized backend source changes.
  - Scanned complete frontend diff (`22` modified files + `2` new files) and verified zero credentials, tokens, temporary configs, disposable DB files, or build artifacts.
  - Created local frontend commit `be1ea42` (`feat(phase-09.4): integrate optimized APIs, server-side pagination, and session caching`) on `resetpassword` (`24` files).
  - Recorded all 10 remaining Phase 09.5 verification requirements:
    1. `ServiceFormComponent` `customerOptions` and `isLoadingCustomers` `NG0100` correction.
    2. Browser re-verification of `ServicesListComponent` signal fixes.
    3. Complete cold-cache and warm-cache request-count measurements.
    4. Full HAR or equivalent browser byte and timing measurements.
    5. Desktop, laptop, tablet, mobile and small-mobile verification across all applicable business pages.
    6. Mobile topbar overlap correction.
    7. Cache permission and service-centre scope isolation.
    8. Staff versus customer directory population review.
    9. All outstanding Phase 09.3A backend automated test gaps.
    10. Final mutation invalidation and regression verification.
- Files inspected, reused, modified or created:
  - Frontend committed (`24` files, `be1ea42`): `src/app/common/services/auth.service.ts`, `src/app/models/api.models.ts`, `src/app/pages/bicycles/{bicycle-detail,bicycles-list}.component.ts`, `src/app/pages/bicycles/bicycles-list.component.spec.ts`, `src/app/pages/customers/{customer-detail,customers-list}.component.ts`, `src/app/pages/service-dashboard/{service-activity,service-dashboard,service-today-jobs,today-schedule}.component.ts`, `src/app/pages/services-mgmt/{service-form,services-list}.component.ts`, `src/app/pages/technicians/{technician-detail,technicians-list}.component.ts`, `src/app/pages/technicians/technicians-list.component.spec.ts`, `src/app/services/{customer,cycle,dashboard,misc,ticket,user}.service.ts`, `src/app/services/phase094-optimization.spec.ts`, `src/app/services/session-cache.service.ts`.
  - Backend documentation committed (`9` files): `docs/implementation-prompts/09.4-frontend-optimization-and-session-caching.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`, and `docs/audit-reports/phase-09.4/{PREFLIGHT_AND_CONSUMER_MIGRATION_MAP,FRONTEND_IMPLEMENTATION_REPORT,SESSION_CACHE_AND_INVALIDATION_REPORT,BROWSER_NETWORK_COMPARISON,DESKTOP_MOBILE_UI_VERIFICATION,FRONTEND_TEST_AND_REGRESSION_REPORT,PHASE_09_5_PERFORMANCE_HANDOFF}.md`.
- Database target and changes (or none): None.
- Validation commands and actual results: `git diff` secret scan (`NO_SENSITIVE_MATCHES_IN_DIFF`); frontend commit `be1ea42` verified; backend documentation commit verified.
- Evidence/report paths: `docs/audit-reports/phase-09.4/` (7 files), `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Proposed next action: Await operator approval before starting Phase 09.5 end-to-end performance certification.

### Execution Entry — Phase 09.5 (End-to-End Performance Verification and Release Certification)
- Date and time (with timezone): 2026-12-16T15:08:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/09.5-end-to-end-performance-verification-and-release-certification.md`
- Authorized scope: Verify `640db4f`, `e41af8d`, and `be1ea42` commits; execute all 8 certification stages (`09.5A`–`09.5H`) including targeted Angular fixes (`ServiceFormComponent` `NG0100`, mobile topbar clearance), backend xUnit test closure (`Phase093ConsolidationAndSqlTests.cs`), `SessionCacheService` race-condition hardening, 10-iteration controlled CDP browser & SQL `EXPLAIN (ANALYZE, BUFFERS)` benchmarks, 5-viewport responsive matrix, read-only staff scalability assessment, and 9 audit reports. Zero production backend code edits, zero schema/contract changes, zero NeonProduction access, zero commits/pushes/deployments.
- Outcome: PASS (local certification passed across all 8 stages; production deployment remains separately gated).
- Work performed:
  - Verified preflight commits (`640db4f`, `e41af8d`, `be1ea42`) and isolated disposable PostgreSQL 16 on `127.0.0.1:5436` with frozen 09.3A snapshot (`150` tickets, `55` cycles, `28` customers, `16` users).
  - Fixed `ServiceFormComponent` `customerOptions`/`isLoadingCustomers` `NG0100` via `signal()` + `finalize()`, and fixed mobile topbar clearance in `AppLayout` (`calc(68px + ...)` -> `15px`/`19px` clearance).
  - Added 5 deterministic xUnit integration tests in `Phase093ConsolidationAndSqlTests.cs` (`108/108` passing); disclosed `GetCustomersEndpoint.cs` `%`/`_` unescaped `ILIKE` behavior without modifying production backend code.
  - Hardened `SessionCacheService` against same-key replacement races (`InFlightEntry.valid`, object-identity `finalize`, `permissionsKey` scope) and added 4 Vitest specs (`91/91` passing).
  - Executed 10-iteration Chrome Headless Shell (`152.0.7977.30`) CDP benchmark comparing Baseline (`b5aae4c` + `186ef06`) vs Candidate (`640db4f` + `resetpassword`): warm 10-route GETs reduced `32 -> 12` (-62.5%), wire bytes reduced `639,163 B -> 78,593 B` (-87.7%), login `8 -> 5` requests, `0` `NG0100` across all routes (down from `30` in baseline); `EXPLAIN (ANALYZE, BUFFERS)` `< 0.5 ms` on all queries.
  - Verified 5 viewports (`1440×900`, `1024×768`, `768×1024`, `390×844`, `360×800`) with `overflowX: false`, role matrix (`401`/`403`/scoping), completion lock (`409`), and 100/1,000/2,700-user staff scalability (`496,964 B` vs `28,820 B` staff-only).
  - Restored `/Users/shyamsv/Desktop/cycle/public/config.json` (SHA-256 `9c89e601e4f3e99a3e8b54f71b5ace0be7007b1a6853ec65b17882e9af14c118`) and cleaned up all temporary worktrees, daemons, and `5436` DBs.
- Source, test, and report files:
  - Frontend modified (`4` files, uncommitted): `src/app/pages/services-mgmt/service-form.component.ts`, `src/app/layout/component/app.layout.ts`, `src/app/services/session-cache.service.ts`, `src/app/services/phase094-optimization.spec.ts`.
  - Backend tests/docs (`1` test file + `9` reports + `11` evidence files + roadmap): `Cycle App/Cycle App.Tests/Phase093ConsolidationAndSqlTests.cs`, `docs/audit-reports/phase-09.5/` (`9` reports + `evidence/browser_benchmark_har.json` + `10` PNG screenshots), `docs/implementation-prompts/09.5-end-to-end-performance-verification-and-release-certification.md`, `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`.
- Validation commands and actual results: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`91/91` passed across 14 files); `npm run build` (`0` errors); `dotnet build "Cycle App.sln" --verbosity minimal` (`0` warnings, `0` errors); `dotnet test "Cycle App.sln" --verbosity minimal` (`108/108` passed, `0` failed, `0` skipped, `30s`).
- Decisions, deviations, and risks: Zero production backend edits; `GetCustomersEndpoint.cs` `%`/`_` escaping and `UserType` staff filtering/pagination documented for separate operator approval; legacy endpoints remain intact until post-09.5 retirement approval.
- Proposed next action: Await operator approval for local commits of Phase 09.5 fixes/tests/reports, and separately for production readiness or legacy retirement.

### Execution Entry — Phase 10 (Parts Inventory and Service Catalogue CRUD)
- Date and time (with timezone): 2026-12-16T17:30:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/10-parts-inventory-and-service-catalogue-crud.md`
- Authorized scope: Implement Admin-only CRUD for Parts (`public.Products`) and Service Catalogue (`public.Services`), plus authenticated staff two-field Misc lookups (`/api/misc/parts`, `/api/misc/services`), additive migration `20261216_01_R631_CatalogueAuditAndUniqueness.sql`, Angular `/catalogue/parts` & `/catalogue/services` pages, `SessionCacheService` integration, xUnit & Vitest regression suites, and isolated browser verification. Zero NeonProduction access, zero commits/pushes/deployments, preserve all pre-existing user changes.
- Verdict: GO (Phase 10 scope; whole-branch commit requires reconciling 2 pre-existing uncommitted user-edit test failures outside Phase 10: `TicketLifecycleTests.cs:375` and `admin-login.component.spec.ts:266`).
- Schema mapping and migration status: Reused canonical `public.Products` (`CostPrice -> purchaseCost`, `UnitPrice -> sellingPrice`) and `public.Services` (`BasePrice -> cost`) in `cycle_maintenance_final_schema.sql`; rehearsed additive migration `20261216_01_R631_CatalogueAuditAndUniqueness.sql` (adds `CreatedBy`/`UpdatedBy` and `uq_products_name_ci`/`uq_services_name_ci`) + rollback + reapply cleanly on disposable PG16 (`5436`), preserving all 5 seeded `Services` and 5 seeded `Products`.
- Work performed:
  - Backend: Created `CatalogueValidation.cs`, `Features/Parts/{CreatePart,GetParts,GetPart,UpdatePart,DeletePart}`, `Features/Services/{CreateService,GetServices,GetService,UpdateService,DeleteService}`, `Features/Misc/{GetParts,GetServices}`, and `Phase10CatalogueTests.cs` (`3/3` passing).
  - Frontend: Added Phase 10 DTOs in `api.models.ts`, `PartsService`, `ServicesCatalogueService`, `MiscService.getParts()`/`getServices()`, `PartsCatalogueComponent`, `ServicesCatalogueComponent`, `adminGuard` routes `/catalogue/parts` & `/catalogue/services` in `app.routes.ts`, Admin-only `Catalogue` menu in `app.topbar.ts`, `ServiceFormComponent` migration to `GET /api/misc/services` (`signal()` zero `NG0100`, no price exposure), and `phase10-catalogue.spec.ts` (`5/5` passing).
  - Browser verification: Verified Admin CRUD, Technician `adminGuard` block (`/services` redirect, `0` `/api/parts`|`/api/services` calls), `/api/misc/services` zero price leakage, `0` `NG0100`, `0` console errors, and `overflowX: false` at `1440×900`, `390×844`, and `360×800`.
- Validation commands and actual results:
  - Backend: `dotnet restore && dotnet build` (`0` warnings on Phase 10 files, `0` errors); `dotnet test "Cycle App.sln" --verbosity minimal` (`110/111` passed, `0` skipped; `3/3` Phase 10 passed; `1` pre-existing user-edit failure in `TicketLifecycleTests.cs:375`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `npm test -- --watch=false` (`95/96` passed; `5/5` Phase 10 passed; `1` pre-existing user-edit failure in `admin-login.component.spec.ts:266`); `npm run build` (`0` errors).
- Proposed next action: Await operator review and approval before any local commits, reconciliation of pre-existing ticket/login edits, or deployment.

### Execution Entry — Phase 10.1 (Catalogue Responsive UI and Regression Reconciliation)
- Date and time (with timezone): 2026-12-16T18:20:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/10.1-catalogue-responsive-ui-and-regression-reconciliation.md`
- Authorized scope: Implement responsive mobile cards (`< 768px`) with shared state/sort/paginator and desktop table (`>= 768px`) in `PartsCatalogueComponent` and `ServicesCatalogueComponent`; refine `app.topbar.ts` mobile spacing and `.p-toast` viewport containment; add exact-ID `IAsyncLifetime.DisposeAsync` cleanup in `Phase10CatalogueTests.cs`; diagnose & apply decision gates on `TicketLifecycleTests.cs:375`, `GetTicketById.cs:130` (`CS0108`), and `admin-login.component.spec.ts:266`; verify 6-viewport browser matrix (`320×568`–`1440×900`). Zero NeonProduction access, zero migrations/commits/pushes/deployments, all user edits preserved.
- Verdict:
  - Scoped Phase 10.1 Responsive UI, Fixture Isolation & Security: **GO** (with minor note: `320×568` rightmost topbar icon edge clips slightly while `overflowX` remains `false` and drawer holds all controls; `360px`–`1440px` have zero clipping).
  - Whole-Branch Merge Readiness: **NO-GO** until operator reconciles 2 pre-existing uncommitted user edits (`GetTicketById.cs` `Roles("Admin")` vs `TicketLifecycleTests.cs:375`, and `admin-login.component.ts` `'/'` vs `admin-login.component.spec.ts:266`) and approves `new` / contract cleanup for `GetTicketById.cs:130` (`CS0108`).
- Work performed:
  - Updated `parts-catalogue.component.ts` & `services-catalogue.component.ts` to single-active-layout `isMobile` (`768px`), mobile sort `<p-select>`, `44px` touch-target card actions, scrollable `90dvh` dialogs, empty-last-page clamping, and zero duplicate GETs on resize.
  - Updated `app.topbar.ts` (`@media (max-width: 480px)`) and `styles.scss` (`.p-toast` viewport wrapping/bounds).
  - Added `IAsyncLifetime.DisposeAsync` exact-ID cleanup in `Phase10CatalogueTests.cs` (`services: 5`, `products: 5` preserved after test run).
  - Inspected & preserved user-owned edits: `GetTicketById.cs` (`Roles("Admin")` + `CS0108` nested `Response` hiding `Endpoint<,>.Response`), `GetTicketsEndpoint.cs`, and `admin-login.component.ts` (`'/'` post-login target).
  - Executed 6-viewport Chrome Headless Shell (`152.0.7977.30`) CDP matrix (`docs/audit-reports/phase-10.1/evidence/`): `0` resize GETs, `overflowX: false` across all 6 viewports, `dialogFitsWidth: true`, `toastBounds.fitsWidth: true`, `0` `NG0100`, `0` console errors, Technician `adminGuard` & `/api/misc/services` isolation verified.
- Validation commands and actual results:
  - Backend: `dotnet restore && dotnet build` (`0` errors, `1` pre-existing CS0108 warning in user-edited `GetTicketById.cs:130`); `dotnet test "Cycle App.sln" --verbosity minimal` (`110/111` passed; `3/3` `Phase10CatalogueTests` passed; `1` pre-existing user-edit failure in `TicketLifecycleTests.cs:375`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `npm test -- --watch=false` (`96/97` passed; `6/6` `phase10-catalogue.spec.ts` passed; `1` pre-existing user-edit failure in `admin-login.component.spec.ts:266`); `npm run build` (`0` errors).
- Proposed next action: Operator decides on (1) `GetTicketById.cs` role policy (`Admin` vs `Admin,Employee,Technician`) + `CS0108` `new` keyword, and (2) `admin-login.component.ts` post-login redirect (`/` vs `/dashboard` & `/services`), before approving local commits.

### Execution Entry — Phase 10.2 Checkpoint (Local Reconciliation Complete; Paused at Approval Gate 1)
- Date and time (with timezone): 2026-12-16T18:45:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/10.2-catalogue-database-migration-and-final-verification.md`
- Authorized scope: Reconcile approved regressions (`TicketLifecycleTests.cs:375` with `GetTicketById.cs` `Roles("Admin")`, `CS0108` via `public new class Response`, `admin-login.component.ts` `Admin -> /dashboard` & `Employee/Technician -> /services`, `adminGuard` on `/services/:id/edit`), diagnose Swagger `500 DATABASE_ERROR` (`SQLSTATE 42703` missing `CreatedBy`/`UpdatedBy` on un-migrated Neon DB), verify all 12 catalogue endpoints + local suites + Swagger, and pause at Approval Gate 1 before any Neon read-only preflight or child branch creation.
- Status: PAUSED AT APPROVAL GATE 1 (local code, builds, and all regression suites 100% green).
- Validation commands and actual results:
  - Backend: `dotnet restore && dotnet build` (`0` warnings, `0` errors — `CS0108` eliminated); `dotnet test "Cycle App.sln" --verbosity minimal` (`111/111` passed, `0` failed, `0` skipped, `33s`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `npm test -- --watch=false` (`15` files, `97/97` passed); `npm run build` (`0` errors).
  - Swagger & Browser: `/swagger/v1/swagger.json` (`200 OK`, all 6 catalogue paths / 12 operations registered); `0` `NG0100`, `0` console errors, `0` forbidden non-Admin calls; `360×800`–`1440×900` topbar clean (`320×568` `overflowX: false`, rightmost edge note).
- Migration checksums (verified unchanged):
  - Forward: `1c2c657101019e909046ad7ee98b63170dfb32144b97ba12f7a75308806ab6e0` (`20261216_01_R631_CatalogueAuditAndUniqueness.sql`)
  - Rollback: `e62c86df3fde941271a18b93595bfe1c6c28b6ef454d7b5164531f94c166fc81` (`20261216_01_R631_Rollback_CatalogueAuditAndUniqueness.sql`)
- Proposed next action: Operator grants **Approval Gate 1** (read-only Neon preflight + isolated child branch creation/rehearsal) or provides local connection details if Neon CLI auth is not active.

### Execution Entry — Phase 10.2 Checkpoint (Neon Child Branch Rehearsal Complete; Paused at Approval Gate 2)
- Date and time (with timezone): 2026-12-16T21:00:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/10.2-catalogue-database-migration-and-final-verification.md`
- Authorized scope: Approval Gate 1 executed — read-only preflight on `production` (`br-crimson-heart-bd1eo6we`, `cycle-maintenance`), isolated child branch `p10-2-catalogue-rehearsal-20261216` (`br-autumn-credit-bddx3u4t`) creation, `apply -> verify -> rollback -> verify -> reapply -> verify` rehearsal, 12-endpoint + Swagger verification against migrated child branch, and child branch deletion.
- Status: PAUSED AT APPROVAL GATE 2 (readiness verified; production database untouched).
- Read-only production preflight findings: `SchemaVersions` has `20261214_01..04` (`4` rows); `Services=5`, `Products=5`, `TicketServices=0`, `TicketParts=0`, `dup_services=0`, `dup_products=0`; `CreatedBy`/`UpdatedBy` and `uq_services_name_ci`/`uq_products_name_ci` absent (confirming `SQLSTATE 42703` root cause of Swagger `500 DATABASE_ERROR`).
- Child branch rehearsal & 12-endpoint results (`br-autumn-credit-bddx3u4t`):
  - `apply -> verify -> rollback -> verify -> reapply -> verify`: all succeeded; final state `services=5`, `products=5`, `migrations=5`, `createdby`/`updatedby` present on both tables.
  - All 12 catalogue endpoints + Swagger verified on child branch: Parts (`201`, `200`, `200`, `200`, `200`, Tech `403`), Services (`201`, `200`, `200`, `200`, `200`, Tech `403`), Misc (`200` `['id','name']` for both), Swagger HTML & OpenAPI JSON (`200`/`200`).
  - Child branch `br-autumn-credit-bddx3u4t` deleted (`pending_state: storage_deleted`); port `5288` freed.
- Proposed next action: Operator grants **Approval Gate 2** to create pre-migration `pg_dump` backup, apply forward migration `20261216_01_R631_CatalogueAuditAndUniqueness.sql` once on `production` (`br-crimson-heart-bd1eo6we`), and run read-only postchecks.

### Execution Entry — Phase 10.2 Final Completion (Production Migration Executed & Verified; Phase 10 Complete)
- Date and time (with timezone): 2026-12-17T12:07:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/10.2-catalogue-database-migration-and-final-verification.md`
- Authorized scope: Approval Gate 2 executed — target/quiescence reverification, persistent `pg_dump` backup (`chmod 600`) + isolated `pg_restore` verification on `5436`, single forward migration `20261216_01_R631_CatalogueAuditAndUniqueness.sql` on Neon `production` (`br-crimson-heart-bd1eo6we`, `cycle-maintenance`), post-migration schema/FK/index/checksum verification, read-only production API + Swagger smoke checks, and final cleanup. Zero commits, pushes, or application deployments performed.
- Status: **COMPLETE** (Phase 10.2 and overall Phase 10 implementation complete).
- Backup & recovery verification:
  - Pre-migration backup: `~/.config/cycle-maintenance-local/backups/p102_prod_pre_20261216.dump` (`290,448` bytes, `-rw-------` `chmod 600`, SHA-256 `ae42cded97b4f3c02d35a1cc4b205680d12f7be1b4329733be02e7a66368825a`, `499` archive TOC entries).
  - Isolated restore verification (`5436` `p102_restore_verify`): `Services=5`, `Products=5`, `SchemaVersions=4`; temporary PG16 stopped and removed. Neon PITR retention `21,600s` (6 hours) confirmed.
- Production migration & postchecks (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `cycle-maintenance`):
  - Forward migration `20261216_01_R631_CatalogueAuditAndUniqueness.sql` (SHA-256 `1c2c657101019e909046ad7ee98b63170dfb32144b97ba12f7a75308806ab6e0`) committed once (`2026-12-17 06:33:48.51906+00`).
  - `SchemaVersions`: `5` rows (`20261214_01..04` + `20261216_01`); `Services=5`, `Products=5`; all 4 audit columns (`CreatedBy`, `UpdatedBy` on `Products` & `Services`) nullable `uuid` FKs `REFERENCES users(id) ON DELETE SET NULL`; unique indexes `uq_products_name_ci` & `uq_services_name_ci` verified.
- Read-only production smoke checks (`127.0.0.1:5288` -> `production`, zero synthetic writes):
  - `GET /swagger/index.html` (`200`), `GET /swagger/v1/swagger.json` (`200`).
  - `GET /api/services?page=1&pageSize=20` (`200`, `totalCount: 5`), `GET /api/parts?page=1&pageSize=20` (`200`, `totalCount: 5`).
  - `GET /api/misc/services` (`200`, `5` items, keys `['id','name']`), `GET /api/misc/parts` (`200`, `5` items, keys `['id','name']`).
- Verdicts:
  - Scoped Phase 10 / 10.2 Implementation: **GO**
  - Production Database Migration: **GO** (applied & verified)
  - Whole-Branch Local Merge Readiness: **GO** (`111/111` backend, `97/97` frontend, `0` warnings, `0` errors)
  - Production Application Deployment: **Separately gated** (local `dotnet build`/`ng build` verified; deployed app rollout requires explicit deployment approval)
- Proposed next action: Operator reviews final report, performs optional manual Swagger/Angular verification, and issues explicit approval for local Git commits or deployment.

### Execution Entry — Phase 11 (Database, Purchases, Suppliers, Inventory Valuation & Accounting Foundation)
- Date and time (with timezone): 2026-12-18T02:10:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/11-database-purchases-and-inventory-implementation.md` (Prompt 1 of 5)
- Authorized scope: Additive R6.3.1 schema migration (`20261218_01_R631_PurchasesSuppliersAndAccounting.sql` + rollback), Suppliers CRUD (`/api/suppliers`), Purchases draft/list/detail/post with full payment (`/api/purchases`, `/api/purchases/{id}/post`), Inventory WAC valuation & low-stock alerts (`/api/inventory`), minimal Chart of Accounts & balanced Journal Posting Engine, Angular Suppliers/Purchases/Inventory UI + `SessionCacheService` integration, and xUnit + Vitest suites on isolated local PostgreSQL 16. Zero production DB access, zero commits/pushes/deployments.
- Outcome: **PASS** (Local backend, frontend, migration rehearsal, and automated suites 100% green; live browser E2E against running SPA/API not run in this session — covered by `117/117` xUnit + `101/101` Vitest + `ng build`).
- Revised client requirements & five-phase sequence recorded:
  - Phase 11: Database, purchases and inventory (suppliers with name/phone/address only; manual purchase entry with inclusive/exclusive GST & custom rates; full payment Cash/UPI; manual selling price never overwritten; WAC per product/service center; unknown historical cost flagged & profit reporting blocked; negative stock forbidden; minimal CoA & balanced journal engine).
  - Phase 12: Workshop-only billing, full settlement with advances, Cash/UPI, no direct spare-parts sales.
  - Phase 13: Simple accounting UI backed by double-entry, Admin-only finance, GST confirmation.
  - Phase 14: Customer OTP portal.
  - Phase 15: Release verification & deployment readiness.
- Database target and changes:
  - Isolated disposable PG16 (`127.0.0.1:5435`, `cycle_maintenance_test`) rehearsed `apply -> rollback -> reapply` (`46 -> 53 -> 46 -> 53` base tables; `6` `SchemaVersions` rows).
  - Migration `20261218_01_R631_PurchasesSuppliersAndAccounting.sql` SHA-256: `e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a`.
  - Added `Suppliers`, `Purchases`, `PurchaseItems`, `PurchasePayments`, `Accounts` (`7` protected system accounts), `JournalEntries`, `JournalEntryLines`; extended `Products` (`PurchaseTaxRate`), `ServiceCenterInventory` (`AverageUnitCost`, `TotalInventoryValue`, `ValuationStatus`), `InventoryTransactions` (`UnitCost`, `TotalCost`, `PurchaseId`, `PurchaseItemId`); added immutability triggers on posted purchases, purchase items, and journals.
- Files created or modified:
  - Backend: `Data/Migrations/20261218_01_R631_PurchasesSuppliersAndAccounting.sql`, `Data/Migrations/Rollback/20261218_01_R631_Rollback_PurchasesSuppliersAndAccounting.sql`, `Services/PurchasesAndInventory/{PurchaseTaxCalculator,InventoryValuationService,JournalPostingService}.cs`, `Features/Suppliers/{GetSuppliers,GetSupplier,CreateSupplier,UpdateSupplier,DeleteSupplier}/*`, `Features/Purchases/{GetPurchases,GetPurchase,CreatePurchase,PostPurchase}/*`, `Features/Inventory/{GetInventory,GetInventoryDetail,UpdateInventoryThreshold}/*`, `Program.cs`, `Cycle App.Tests/Phase11PurchasesAndInventoryTests.cs`.
  - Frontend (`/Users/shyamsv/Desktop/cycle`): `src/app/models/api.models.ts`, `src/app/services/{supplier,purchase,inventory}.service.ts`, `src/app/pages/suppliers/suppliers-list.component.ts`, `src/app/pages/purchases/purchases-list.component.ts`, `src/app/pages/inventory/inventory-list.component.ts`, `src/app/app.routes.ts`, `src/app/layout/component/app.topbar.ts`, `src/app/services/phase11-purchases-inventory.spec.ts`.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore --verbosity minimal` (`0` warnings, `0` errors); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`117/117` passed: `111` baseline + `6` Phase 11, `0` failed, `0` skipped, `34s`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`16/16` files, `101/101` passed); `npm run build` (`PASS`, `5.619s`, `0` errors).
- Decisions and assumptions:
  - `TaxEligibility` defaults to `'Unknown'` (retains recorded tax snapshot and posts tax to `1310 Purchase Tax Tracking (Provisional)` without claiming ITC or inflating inventory cost until accountant confirmation).
  - Pre-existing `ServiceCenterInventory` rows with `QuantityOnHand > 0` are marked `ValuationStatus = 'Unknown'` rather than inventing zero costs.
  - Non-Admin staff (`Employee`/`Technician`) can view `/api/inventory` scoped to their assigned service centre with `AverageUnitCost`, `TotalInventoryValue`, and transaction cost fields redacted to `null`.
- Unresolved risks or blockers:
  - Live headless Chrome E2E smoke check against running SPA/API was not executed in this session.
  - Accountant confirmation of GST registration, ITC eligibility, and opening stock balances remains required before production financial reporting.
  - Production Neon migration `20261218_01_R631_PurchasesSuppliersAndAccounting.sql` remains separately gated.
- Proposed next action: Proceed to Phase 12 (Workshop-only billing, advance settlement, and `TicketParts` stock consumption integration using `IInventoryValuationService.ConsumeStockAsync`).

### Execution Entry — Phase 12 (Workshop Billing, Invoices, Advances & Settlements)
- Date and time (with timezone): 2026-12-18T13:33:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/12-billing-invoices-and-payments-implementation.md` (Prompt 2 of 5)
- Authorized scope: Additive R6.3.1 billing migration (`20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql` + rollback), `BillingTaxCalculator`, `BillingJournalService`, `WorkshopInvoicePdfBuilder` (A4 & 80mm thermal PDF), invoice draft/update/issue/settlement/advance/PDF endpoints, Angular `BillingService` & `PaymentsListComponent` (`/billing`, `/payments` redirect), and xUnit + Vitest suites on isolated local PostgreSQL 16. Zero production access, zero commits/pushes/deployments.
- Outcome: **PASS** (Database migration rehearsal, `120/120` xUnit, `104/104` Vitest, `tsc --noEmit`, and `ng build` all green; live browser verification **NOT RUN** due to missing local Chrome/Playwright binary and carried forward to Phase 15).
- Database target and changes:
  - Isolated disposable PG16 (`127.0.0.1:5435`, `cycle_maintenance_test`), `53 -> 54` base tables (`public.TicketAdvances` added), `13` protected system accounts (`1150`, `2200`, `2300`, `4100`, `4200`, `5100` added), `7` `SchemaVersions` rows.
  - Migration `20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql` SHA-256: `c109d396291acc87c5fc14a08a9c7d597c802e9e6f0a32f4206fb081a13dd7af` (verified Phase 11 migration SHA-256: `e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a`).
  - Updated `trg_enforce_invoice_immutability()` to allow Drafts (`DRF-*`) to receive official sequential numbers (`generate_service_center_invoice_number`) on issuance while keeping issued/locked invoices 100% immutable.
- Files created or modified:
  - Backend: `Data/Migrations/20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql`, `Data/Migrations/Rollback/20261218_02_R631_Rollback_WorkshopBillingInvoicesAndAdvances.sql`, `Services/Billing/{BillingTaxCalculator,BillingJournalService,WorkshopInvoicePdfBuilder}.cs`, `Features/Billing/{GetInvoices,GetInvoice,CreateInvoice,UpdateInvoice,IssueInvoice,PayInvoice,RecordTicketAdvance,GetTicketAdvances,GetInvoicePdf,GetInvoiceReceipt}/*`, `Program.cs`, `Cycle App.Tests/Phase12BillingInvoicesAndPaymentsTests.cs`.
  - Frontend (`/Users/shyamsv/Desktop/cycle`): `src/app/models/api.models.ts`, `src/app/services/billing.service.ts`, `src/app/pages/payments/payments-list.component.ts`, `src/app/app.routes.ts`, `src/app/layout/component/app.topbar.ts`, `src/app/services/phase12-billing.spec.ts`.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore --verbosity minimal` (`0` warnings, `0` errors); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`120/120` passed: `117` baseline + `3` Phase 12, `0` failed, `0` skipped, `43s`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`17/17` files, `104/104` passed); `npm run build` (`PASS`, `6.702s`, `0` errors).
  - Live Browser Check: **NOT RUN** (no local Chrome/Playwright binary available; carried forward to Phase 15).
- Unresolved risks or blockers:
  - Pending Phase 11 & Phase 12 live desktop/mobile browser verification (carried forward to Phase 15).
  - Pending client/accountant confirmations: GST registration/ITC eligibility, opening stock balances, FY invoice numbering format approval, formal invoice correction/refund policy, and WhatsApp messaging provider integration (Phase 14).
  - Production Neon migrations `20261218_01` and `20261218_02` remain separately gated.
- Proposed next action: Proceed to Phase 13 (Simple accounting UI backed by double-entry journals and GST tracking, consuming existing `JournalEntries`, `Accounts`, and `InvoiceItems` cost snapshots without reconstructing revenue from payments).

### Execution Entry — Phase 13 (Accounts, Finance, Expenses & GST Reporting)
- Date and time (with timezone): 2026-12-18T13:50:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/13-accounts-finance-and-gst-implementation.md` (Prompt 3 of 5)
- Authorized scope: Additive R6.3.1 accounts/expenses migration (`20261218_03_R631_AccountsExpensesAndReporting.sql` + rollback), `AccountsReportingService` (`REPEATABLE READ` snapshots), `ExpensePostingService` (atomic Cash/UPI paid expenses + idempotency + fault hook), `AccountsExportBuilder` (real OpenXML XLSX with formula-injection sanitization & `%PDF-1.4` reports), 18 Admin-only `/api/accounts/*` endpoints, Angular `AccountsService` & `AccountsDashboardComponent` (`/accounts`), and xUnit + Vitest suites on isolated local PostgreSQL 16. Zero production access, zero commits/pushes/deployments.
- Outcome: **PASS** (Local implementation, `54 -> 56 -> 54 -> 56` migration rehearsal, `123/123` xUnit, `106/106` Vitest, `tsc --noEmit`, and `ng build` all green; live browser verification **NOT RUN** due to missing local Chrome/Playwright binary and carried forward to Phase 15).
- Database target and changes:
  - Isolated disposable PG16 (`127.0.0.1:5435`, `cycle_maintenance_test`), `54 -> 56` base tables (`ExpenseCategories`, `Expenses`), `18` protected system accounts (`5200`, `5210`, `5220`, `5230`, `5290` added), `6` seeded `ExpenseCategories`, `8` `SchemaVersions` rows.
  - Migration `20261218_03_R631_AccountsExpensesAndReporting.sql` SHA-256: `f60cd5fe51ae68e0b3b063d0565e2ba831b723168b1bbeff2a49ef278c60930c`.
- Files created or modified:
  - Backend: `Data/Migrations/20261218_03_R631_AccountsExpensesAndReporting.sql`, `Data/Migrations/Rollback/20261218_03_R631_Rollback_AccountsExpensesAndReporting.sql`, `Services/Accounts/{AccountsDateFilterHelper,AccountsExportBuilder,ExpensePostingService,AccountsReportingService}.cs`, `Features/Accounts/{AccountsRequestHelper,AccountsCoreEndpoints,AccountsRegisterEndpoints,AccountsExpenseEndpoints,AccountsExportEndpoint}.cs`, `Program.cs`, `Cycle App.Tests/Phase13AccountsFinanceAndGstTests.cs`.
  - Frontend (`/Users/shyamsv/Desktop/cycle`): `src/app/models/api.models.ts`, `src/app/services/{accounts,purchase,billing}.service.ts`, `src/app/pages/accounts/accounts-dashboard.component.ts`, `src/app/app.routes.ts`, `src/app/layout/component/app.topbar.ts`, `src/app/services/phase13-accounts.spec.ts`.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore --verbosity minimal` (`0` warnings, `0` errors); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`123/123` passed: `120` baseline + `3` Phase 13, `0` failed, `0` skipped, `37s`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`18/18` files, `106/106` passed); `npm run build` (`PASS`, `6.960s`, `0` errors).
  - Live Browser Check: **NOT RUN** (no local Chrome/Playwright binary; install Playwright/Chromium in Phase 15).
- Decisions, policy gaps & unresolved risks:
  - Preserved Admin-only authorization on all finance, invoice, and ticket-detail endpoints; surfaced earlier staff-invoice / Manager-discount role discrepancy as a policy gap for Phase 15/client confirmation rather than broadening access silently.
  - Pending client/accountant confirmations: GST registration/ITC eligibility, opening stock/financial balances, FY invoice numbering format, formal invoice correction/refund policy, period locking, and OTP/WhatsApp provider credentials (Phase 14).
  - Production Neon migrations (`20261218_01..03`) remain separately gated.
- Verdicts:
  - Local Phase 13 Implementation: **GO**
  - Phase 14 Readiness: **GO** (Phase 14 must reuse `Invoices`/`Payments` via ownership-scoped customer DTOs without exposing ledger/cost/profit; OTP provider credentials remain pending)
  - Production Readiness: **NO-GO** (pending live browser verification in Phase 15, accountant confirmations, and gated Neon migrations).

### Execution Entry — Phase 14 (Customer Dashboard & Customer Portal)
- Date and time (with timezone): 2026-12-18T14:25:00+05:30
- Prompt filename / work package: `docs/implementation-prompts/14-client-dashboard-and-customer-portal-implementation.md` (Prompt 4 of 5)
- Authorized scope: Additive R6.3.1 customer portal migration (`20261218_04_R631_CustomerPortalAndOtp.sql` + rollback), provider-independent `CustomerOtpService` + `DisabledCustomerOtpSender` (fails closed without provider config), isolated customer JWT audience (`:customer`) + `token_scope=customer` + `CustomerProfiles.TokenVersion` revocation, 14 ownership-scoped `/api/client/*` endpoints (including A4 PDF download, appointments, feedback, notifications/reminders), Angular `/portal/login` & `/portal` (`customerGuard`, `authInterceptor` token isolation), and xUnit + Vitest suites on isolated local PostgreSQL 16. Zero production access, zero commits/pushes/deployments.
- Outcome: **PASS** (Local implementation, `56 -> 57 -> 56 -> 57` migration rehearsal, `125/125` xUnit, `109/109` Vitest, `tsc --noEmit`, and `ng build` all green; provider delivery and live browser verification **NOT RUN** / separately gated for Phase 15).
- Database target and changes:
  - Isolated disposable PG16 (`127.0.0.1:5435`, `cycle_maintenance_test`), `56 -> 57` base tables (`CustomerOtpChallenges`), `9` `SchemaVersions` rows.
  - Migration `20261218_04_R631_CustomerPortalAndOtp.sql` SHA-256: `80dc4bed772e7de0937bcd8e2214fd8d4bb8d6b3a8ff199d2c98220418997efd`.
- Files created or modified:
  - Backend: `Data/Migrations/20261218_04_R631_CustomerPortalAndOtp.sql`, `Data/Migrations/Rollback/20261218_04_R631_Rollback_CustomerPortalAndOtp.sql`, `Services/Authentication/{IJwtService,JwtService,TokenUserValidationService}.cs`, `Services/ClientPortal/CustomerOtpService.cs`, `Features/ClientPortal/{ClientAuthEndpoints,ClientDashboardAndProfileEndpoints,ClientServicesAndBillingEndpoints,ClientAppointmentsFeedbackNotificationsEndpoints}.cs`, `Program.cs`, `Cycle App.Tests/Phase14CustomerPortalTests.cs`.
  - Frontend (`/Users/shyamsv/Desktop/cycle`): `src/app/services/client-portal.service.ts`, `src/app/common/guards/customer.guard.ts`, `src/app/common/interceptors/auth.interceptor.ts`, `src/app/pages/portal/{portal-login,portal-dashboard}.component.ts`, `src/app/app.routes.ts`, `src/app/services/phase14-portal.spec.ts`.
- Validation commands and actual results:
  - Backend: `dotnet build "Cycle App.sln" --no-restore --verbosity minimal` (`0` warnings, `0` errors); `dotnet test "Cycle App.sln" --no-build --verbosity minimal` (`125/125` passed: `123` baseline + `2` Phase 14, `0` failed, `0` skipped, `38s`).
  - Frontend: `npx tsc --noEmit` (`0` errors); `NODE_OPTIONS="--localstorage-file=/tmp/vitest-localstorage" npm test -- --watch=false` (`19/19` files, `109/109` passed); `npm run build` (`PASS`, `5.678s`, `0` errors).
  - Live Browser & Real SMS/WhatsApp Provider: **NOT RUN** (no local Chrome/Playwright binary; no SMS/WhatsApp provider configured).
- Carried forward to Phase 15:
  - Live desktop/mobile browser verification (Phases 11–14) with Playwright/Chromium installation.
  - Unresolved Manager/technician invoice & discount role policy.
  - Client/accountant confirmations: GST registration/ITC eligibility, opening balances, FY invoice numbering, correction/refund policy, period locking, and SMS/WhatsApp OTP provider credentials.
- Verdicts:
  - Local Phase 14 Implementation: **GO**
  - Provider Delivery Readiness: **NO-GO (Separately Gated)** (`DisabledCustomerOtpSender` active until provider credentials configured)
  - Browser Readiness: **NOT RUN** (carried to Phase 15)
  - Phase 15 Readiness: **GO**
  - Production Readiness: **NO-GO** (pending Phase 15 E2E verification, provider configuration, financial confirmations, and gated Neon migrations).


---

### Execution Log — Phase 15: Complete Application Verification & Release Certification (2026-12-18)

- **Prompt:** `docs/implementation-prompts/15-complete-application-verification-and-release.md`
- **Status:** Completed (Local + Isolated Browser Verification & Release Runbook)
- **Database & Migration Rehearsal (Disposable PG16 `127.0.0.1:5435`, Production/Neon Untouched):**
  - Verified SHA-256 checksums for all 4 pending migrations:
    - `20261218_01_R631_PurchasesSuppliersAndAccounting.sql`: `e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a`
    - `20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql`: `c109d396291acc87c5fc14a08a9c7d597c802e9e6f0a32f4206fb081a13dd7af`
    - `20261218_03_R631_AccountsExpensesAndReporting.sql`: `f60cd5fe51ae68e0b3b063d0565e2ba831b723168b1bbeff2a49ef278c60930c`
    - `20261218_04_R631_CustomerPortalAndOtp.sql`: `80dc4bed772e7de0937bcd8e2214fd8d4bb8d6b3a8ff199d2c98220418997efd`
  - Executed full forward/rollback/reapply rehearsal (`46 -> 53 -> 54 -> 56 -> 57 -> 56 -> 54 -> 53 -> 46 -> 57`); final verified schema state: `57` base tables, `18` protected system accounts, `9` `SchemaVersions` rows.
- **Defects Found & Fixed During Phase 15:**
  - `Features/Purchases/GetPurchases/GetPurchasesEndpoint.cs` & `Features/Billing/GetInvoices/GetInvoicesEndpoint.cs`: Fixed PostgreSQL `42P08: could not determine data type of parameter` when optional `DateOnly?` (`FromDate`/`ToDate`) / nullable filter parameters were `NULL` by adding explicit `CAST(@Param AS ...)` SQL casts.
  - `Cycle App.Tests/Phase14CustomerPortalTests.cs`: Updated appointment slot test date to avoid repeated-run `409 Conflict` slot collisions on persistent local test databases.
- **Live Browser & E2E Verification (Playwright Chromium against isolated Angular SPA `127.0.0.1:4299` + .NET API `127.0.0.1:5299` + PG16):**
  - **Viewports Checked:** Desktop (`1440x900`), Tablet (`768x1024`), Mobile (`390x844`), Narrow (`320x568`) across `/dashboard`, `/services`, `/catalogue/parts`, `/catalogue/services`, `/suppliers`, `/purchases`, `/inventory`, `/billing`, `/accounts`, and `/portal/login`.
  - **Layout & Runtime:** `0` horizontal overflow failures, `0` uncaught `pageErrors`, `0` unexpected HTTP `5xx`/`404` errors after the `42P08` fix.
  - **Interactive & Export Flows:** `/accounts` tabs (`Trial Balance`, `Profit & Loss`, `Balance Sheet`, `Cash Flow`, `GST Summary`, `Expenses`), Excel (`.xlsx`) & PDF (`.pdf`) downloads verified; `/suppliers` modal dialog verified.
  - **RBAC & Customer Portal Isolation:** Technician login confirmed cost/valuation redaction on `/inventory` and `adminGuard` blocking on `/suppliers`, `/purchases`, `/billing`, `/accounts`; unauthenticated `/portal` redirected to `/portal/login`, and OTP request cleanly surfaced fail-closed `503 OTP_PROVIDER_UNAVAILABLE` (`DisabledCustomerOtpSender`).
  - **Cold vs Warm Dashboard Load:** Cold `1636ms` (`35` total requests, `6` API requests); Warm `944ms` (`31` total requests, `2` API requests).
- **Final Verification After Last Edit:**
  - Backend: `dotnet test "Cycle App.sln" --verbosity minimal` -> **125/125 passed** (`0` failed, `0` skipped, `37s`).
  - Frontend: `npx tsc --noEmit` (`0` errors), `npm test -- --watch=false` -> **19/19 files, 109/109 passed**, `npm run build` (`6.830s`, `0` errors).
- **Release Artifact Created:** `docs/release/15-production-migration-and-release-runbook.md` (not executed).
- **Verdicts:**
  - Local Code & Tests: **PASS**
  - Migration Checksums & Rehearsal: **PASS**
  - Browser Readiness (Desktop/Tablet/Mobile/320px): **PASS**
  - Financial Completeness: **CONDITIONAL** (pending accountant COA/GST sign-off & opening stock/WAC)
  - Provider Delivery Readiness: **BLOCKED (INTENTIONAL)** (`DisabledCustomerOtpSender` active until SMS/WhatsApp credentials are configured)
  - Production Migration Execution: **NOT EXECUTED**
  - Production Release Readiness: **HOLD FOR CLIENT/PROVIDER GATES** (no Phase 16/17 code phase required; only operational/client gates remain before executing the release runbook).


---

### Execution Log — Phase 16: Client Requirements Gap Closure & Integration (2026-12-18)

- **Prompt:** `docs/implementation-prompts/16-client-requirements-gap-closure-and-integration.md`
- **Repositories & Branches (Uncommitted, Zero Git Commits/Pushes):**
  - Backend: `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application` (`feature/phase-03-canonical-backend`, HEAD `e41af8d59d395ce7bde5a32b5d6eeccd596bb997`)
  - Frontend: `/Users/shyamsv/Desktop/cycle` (`resetpassword`, HEAD `be1ea4258d747d281da868eb39685208ed4b7ced`)
- **Database & Migration Rehearsal (Disposable PG16 `127.0.0.1:5435`, Production/Neon Untouched):**
  - Verified all 4 Phase 11–14 migration SHA-256 checksums match verbatim (`20261218_01..04`).
  - Rehearsed `46 -> 53 -> 54 -> 56 -> 57 -> 56 -> 54 -> 53 -> 46 -> 57` cleanly; final schema: `57` base tables, `18` protected accounts, `9` `schemaversions` rows. No new DDL migration required in Phase 16.
- **Confirmed Gaps Closed:**
  1. **Financial Report Frontend Coverage (Stage E):** Added `getLedger`, `getPurchaseRegister`, `getSalesRegister`, `getStockValuation`, `getProductProfitability`, `getCustomerDues`, and `getSupplierDues` in `src/app/services/accounts.service.ts` and wired all 6 missing report tabs (`General Ledger`, `Purchase Register`, `Sales Register`, `Stock Valuation`, `Product Profitability`, `Customer & Supplier Dues`) into `src/app/pages/accounts/accounts-dashboard.component.ts` + unit tests in `src/app/services/phase16-accounts-reports.spec.ts`.
  2. **In-Portal Status Notifications & Due-Date Reminders (Stage D):** Created `Services/ClientPortal/CustomerNotificationService.cs`, registered in `Program.cs`, and hooked into `UpdateTicketEndpoint.cs`, `CompleteTicketEndpoint.cs`, `CancelTicketEndpoint.cs`, and `ClientAppointmentsFeedbackNotificationsEndpoints.cs` (`GetClientNotificationsEndpoint`), generating deduplicated `Queued` `NotificationLogs` rows on committed status transitions and authorized `Cycles.NextServiceDueDate` without fabricating missing due dates or sending external messages.
  3. **OTP Failure Hardening (Stage D):** Updated `Services/ClientPortal/CustomerOtpService.cs` to supersede `CustomerOtpChallenges` immediately if `ICustomerOtpSender.SendOtpAsync` fails.
  4. **Stage A/E/D Automated Regressions:** Added `Cycle App.Tests/Phase16GapClosureTests.cs` covering optional `NULL` filters (`42P08`), failed OTP challenge invalidation, notification/reminder deduplication, and full Stage E financial fixture reconciliation (`10 @ 150` purchase -> `200` UPI advance -> `1150` invoice -> `950` Cash settlement -> `100` Cash expense -> `8 @ 150 = 1200` remaining stock + zero unbalanced journals).
- **Deliverables Created:**
  - `docs/implementation-prompts/16-client-requirements-traceability.md` (all `Q01–Q58` + `R01–R07`)
  - `docs/implementation-prompts/16-phase16-policy-decision-and-role-matrix.md` (role matrix, opening balance checklist, `PD-01..PD-07`)
  - Sanitized screenshots in `docs/audit-reports/phase-16/` (`accounts-desktop.png`, `billing-mobile.png`, `portal-desktop.png`)
  - Updated `docs/release/15-production-migration-and-release-runbook.md` migration paths.
- **Final Verification After Last Edit:**
  - Backend: `dotnet test "Cycle App.sln" --verbosity minimal` -> **129/129 passed** (`0` failed, `0` skipped, `44s`).
  - Frontend: `npx tsc --noEmit` (`0` errors), `npm test -- --watch=false` -> **20/20 files, 110/110 passed** (`3.62s`), `npm run build` (`0` errors).
  - Browser (Playwright Chromium on `1440x900`, `768x1024`, `390x844`, `320x568`): All 12 `/accounts` tabs, genuine XLSX (`PK`, `2842` bytes) & PDF (`%PDF-`, `2554` bytes) downloads, `0` overflow failures, `0` pageErrors, Technician cost redaction & RBAC, fail-closed `503` OTP, and authenticated `/portal` UI verified.
- **Separate Verdicts:**
  - Questionnaire Traceability (`58/58` + `R01–R07`): **PASS**
  - Scoped Implementation & Automated Regressions: **PASS** (`129/129` xUnit, `110/110` Vitest)
  - Invoice / Manager / Technician Policy (`PD-01`, `PD-02`): **POLICY BLOCKED** (restrictive `Admin`-only permissions preserved)
  - OTP Local Security: **PASS** (fail-closed `503` + test-fake/failure invalidation verified)
  - External OTP & Notification Delivery (`PD-07`): **PROVIDER BLOCKED / NOT RUN**
  - Report Frontend (All 12 Views + Exports): **PASS**
  - Opening Balances (`PD-06`): **POLICY BLOCKED / CONDITIONAL**
  - Browser Verification: **PASS**
  - Production Migration & Release: **NOT EXECUTED / HOLD FOR CLIENT & PROVIDER GATES**
- **Confirmation:** Zero production/Neon access, zero git commits, zero pushes, zero deployments, and zero real SMS/WhatsApp messages were sent.


---

### Execution Log — Phase 17: Final Policy Implementation, Integration & Release Readiness (2026-12-19)

- **Prompt:** `docs/implementation-prompts/17-final-policy-implementation-integration-and-release-readiness.md`
- **Repositories & Branches (Uncommitted, Zero Git Commits/Pushes):**
  - Backend: `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application` (`feature/phase-03-canonical-backend`, HEAD `e41af8d59d395ce7bde5a32b5d6eeccd596bb997`)
  - Frontend: `/Users/shyamsv/Desktop/cycle` (`resetpassword`, HEAD `be1ea4258d747d281da868eb39685208ed4b7ced`)
- **Migration & Checksums (Disposable PG16 `127.0.0.1:5435`, Production/Neon Untouched):**
  - Prior 4 migrations (`20261218_01..04`) checksum-verified.
  - Added `20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql` (SHA-256: `a8c793985dd5a9bfebde33df9c1e6a10bfafecea51111a8d187f9cf7c9405534`) + `Rollback/20261219_01_R631_Rollback_ManagerRoleDiscountApprovalAndDualOtp.sql`; rehearsed apply -> rollback -> reapply (`SchemaVersions` `9 -> 10 -> 9 -> 10`, `57` base tables, `18` protected accounts, `5` roles).
- **Implemented Scope (`P17-01`–`P17-08`):**
  - **`Manager` Role & Workshop Operations (`P17-03`):** `CurrentUserService`, `WorkshopScopeHelper`, scoped `DashBoards`, `Tickets`, `Customers`, `Cycles`, `Misc`, `ServiceHistory`, `Users/GetWorkload`, add-only `CreatePart`/`CreateService` with `ManagerAction` audit log, `Inventory` cost-redacted; `Accounts`, `Purchases`, `Suppliers`, `Users` admin, `Payments`, `Advances`, and `CancelTicket` remain `403`.
  - **Scoped Workshop Billing & Discount Security (`P17-01`, `P17-02`):** `BillingAuthorizationHelper` + `Create/Update/Issue/GetInvoice*` (`Admin`, `Manager` center-scoped, `Technician` assigned+center-scoped; `Employee` `403`). Server-side price/discount tamper rejection and `DiscountApprovedSnapshotHash` verification for Technician issuance of approved discounted drafts. Frontend `billingGuard`, `workshopManagerGuard`, `AuthService.hasBackendRole()`, `app.topbar.ts`, and `payments-list.component.ts` updated.
  - **Dual-Channel SMS & WhatsApp OTP (`P17-04`):** `CustomerOtpService` + `ClientAuthEndpoints` + `portal-login.component.ts` + `client-portal.service.ts` with shared cooldown/rate-limits, exception/timeout challenge supersession, and `DisabledCustomerOtpSender` fail-closed `503` default.
  - **Automatic 3-Day Service Reminders (`P17-05`):** `CustomerNotificationService` (`Asia/Kolkata`, `due - 3..0` with stale queued cleanup) + `ServiceReminderHostedService` (15m `PeriodicTimer` + PostgreSQL advisory lock).
  - **Deferred Policies (`P17-06`–`P17-08`):** Opening balances, invoice corrections/refunds, and period locking explicitly not implemented.
- **Final Verification After Last Edit:**
  - Backend: `dotnet test "Cycle App.sln" --verbosity minimal` -> **133/133 passed** (`0` failed, `0` skipped).
  - Frontend: `npx tsc --noEmit` (`0` errors), `npm test -- --watch=false` -> **21/21 files, 112/112 passed**, `npm run build` (`6.053s`, `0` errors).
  - Live Browser E2E (Playwright Chromium on `1440x900`, `768x1024`, `390x844`, `320x568`): Real SMS & WhatsApp OTP form logins via `OtpTestStartup` out-of-band file sink (real `verify-otp` JWTs, zero token injection), Manager/Technician/Admin RBAC, all 12 `/accounts` tabs + genuine XLSX (`PK`, `2851` bytes) & PDF (`%PDF-`, `2554` bytes) downloads, `0` overflow failures, `0` pageErrors, `0` unexpected HTTP errors. Screenshots retained in `docs/audit-reports/phase-17/`.
- **Verdicts:**
  - Local Code, Automated Regressions & Browser E2E: **PASS**
  - Migration Checksums & Disposable Rehearsal: **PASS**
  - External SMS/WhatsApp OTP & Reminder Delivery: **PROVIDER BLOCKED / NOT RUN**
  - Deferred Financial Policies (`P17-06`–`P17-08`), GST/ITC & Payment Authority: **DEFERRED / POLICY BLOCKED**
  - Production Migration & Release: **NOT EXECUTED / HOLD FOR PROVIDER & CLIENT GATES**
- **Confirmation:** Zero production/Neon access, zero real SMS/WhatsApp/email delivery, zero Git commits, zero pushes, and zero deployments.


---

### Execution Log — Phase 17.1: Database Schema Reconciliation & Pre-Migration Readiness (2026-12-19)

- **Prompt:** `docs/implementation-prompts/17.1-database-schema-reconciliation-and-endpoint-verification.md`
- **Incident Root Cause (`Trace ID: 00-16516d6a8914a75938efd49e20976dc2-609bcb7ed9f6b83e-00`):**
  - Confirmed `42P01` (`public.suppliers`, `public.purchases`) and `42703` (`servicecenterinventory.valuationstatus`, `invoices.bicyclesnapshot`, `cycles.nextserviceduedate`) occur when Phase 17 API runs against a `46`-table / `5`-`schemaversions` Phase 10.2 database.
  - Mapped exact source lines (`GetSuppliersEndpoint.cs:63,77`, `GetPurchasesEndpoint.cs:54,85`, `GetInventoryEndpoint.cs:89,128`, `GetInvoicesEndpoint.cs:80`, `CustomerNotificationService.cs:136,146`) to pending migrations `20261218_01..04` + `20261219_01`.
- **Rehearsal & Backup/Restore Verification (Disposable PG16 `127.0.0.1:5435`, Neon/Production Untouched):**
  - Verified SHA-256 checksums for all 5 baseline (`20261214_01..04`, `20261216_01`), 5 pending (`20261218_01..04`, `20261219_01`), and 5 rollback scripts.
  - Rehearsed `46/5 -> 53/6 -> 54/7 -> 56/8 -> 57/9 -> 57/10`, reverse rollback `57/10 -> 46/5`, reapply `57/10`, duplicate-migration halt, and `pg_dump`/`pg_restore` recovery (`289,370` bytes, SHA-256 `1aa00f19441c8e820022bf851cb1b8bcef135d3b39c0381cff45264ac4fd9316`).
- **Regressions & Local Smoke Verification:**
  - Backend: `dotnet build` (`0` warnings/errors) + `dotnet test "Cycle App.sln" --no-build --verbosity minimal` -> **133/133 passed** (`39 s`).
  - Frontend: `npx tsc --noEmit` (`0` errors), `npm test -- --watch=false` -> **21/21 files, 112/112 passed**, `npm run build` (`6.919 s`, `0` errors).
  - Local API smoke check: `/api/suppliers -> 200`, `/api/purchases -> 200`, `/api/inventory -> 200`, `/api/invoices -> 200`, `/api/client/auth/request-otp -> 503` (`DisabledCustomerOtpSender` active).
- **Deliverables Updated:**
  - Created `docs/implementation-prompts/17.1-database-schema-reconciliation-and-endpoint-verification-report.md`
  - Updated `docs/implementation-prompts/16-client-requirements-traceability.md` and `docs/release/15-production-migration-and-release-runbook.md`
- **Verdict & Mandatory Stop:**
  - **STOPPED AT SECTION 10 PRODUCTION APPROVAL GATE.** Local rehearsal & regressions **PASS**; Neon target identity (`project/branch/endpoint ID`), live pre-migration backup/restore, and production migration execution remain **NOT EXECUTED** pending explicit user authorization.
  - Zero production/Neon access, zero real messages, zero Git commits, zero pushes, and zero deployments.


---

### Execution Log — Phase 17.1 Stage B & Stage C: Neon Target & Backup/Restore Verification (2026-12-20)

- **Authorized Scope:** Read-only Neon target verification (Stage B) and secure pre-migration backup + isolated PG16 restoration verification (Stage C) only.
- **Verified Target Identity:**
  - Project: `cycle-maintenance-dev` (`cool-waterfall-29086461`, `aws-us-east-2`, PostgreSQL 16)
  - Branch: `production` (`br-crimson-heart-bd1eo6we`, `primary: true`, `default: true`)
  - Endpoint: `ep-dark-wildflower-bdnohf8y` (`ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`), matching `dotnet user-secrets` `DefaultConnection`.
- **Read-Only SQL Evidence Pack (`cycle-maintenance`, `cycle-maintenance_owner`, `PostgreSQL 16.16`):**
  - Confirmed `46` base tables, `5` `schemaversions` rows (`20261214_01..04`, `20261216_01`), `NULL` for all 11 pending Phase 11–14 tables, `present = f` for all 9 checked columns, `roles = 2` (`Admin`, `Technician`).
- **Backup & Restore Verification:**
  - Captured `~/.config/cycle-maintenance-local/backups/p171_prod_pre_20261220.dump` (`293,175` bytes, `505` TOC entries, `56s`, SHA-256 `c0798005d8120a0a5246de5cd6b822e0570eb4e404e1cfd0fe37b7d19f8d8342`, `chmod 600`).
  - Restored to disposable PG16 (`--exit-on-error`, `<1s`), then rehearsed all 5 pending migrations (`46/5 -> 57/10`, `18` protected accounts, `3` roles `Admin, Manager, Technician`, 100% business data preserved: `users=5`, `centers=1`, `customers=2`, `cycles=2`, `products=5`, `services=5`, `tickets=1`).
- **Status & Boundaries:**
  - Stage B (**PASS**) and Stage C (**PASS**).
  - **STOPPED AT PRODUCTION MIGRATION APPROVAL GATE.** Zero production DDL/DML, zero Git commits, zero pushes, zero deployments, and zero real SMS/WhatsApp/email messages.


---

### Execution Log — Phase 17.1 Stage H: Production Database Migration Executed (2026-12-20)

- **Authorized Target:** Neon `cycle-maintenance-dev` (`cool-waterfall-29086461`), branch `production` (`br-crimson-heart-bd1eo6we`), endpoint `ep-dark-wildflower-bdnohf8y`, database `cycle-maintenance`.
- **Quiescence & Fresh Recovery Backup:**
  - Verified `0` other active connections on `cycle-maintenance` (`46` tables, `5` `schemaversions`).
  - Captured `~/.config/cycle-maintenance-local/backups/p171_prod_fresh_20261220.dump` (`293,175` bytes, SHA-256 `68d1e0652650d02465aff35a8ee4548f4f4ede39137e130441db076f3b4fc377`) and verified clean isolated PG16 restoration (`--exit-on-error`, `46` tables).
- **Ordered Migration Checkpoints (`ON_ERROR_STOP=1`, `52s`):**
  - `20261218_01_R631_PurchasesSuppliersAndAccounting.sql` -> `53|6`
  - `20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql` -> `54|7`
  - `20261218_03_R631_AccountsExpensesAndReporting.sql` -> `56|8`
  - `20261218_04_R631_CustomerPortalAndOtp.sql` -> `57|9`
  - `20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql` -> `57|10`
- **Read-Only Post-Migration Verification (`BEGIN TRANSACTION READ ONLY`):**
  - Confirmed `57` base tables, `10` `schemaversions` rows (matching SHA-256 checksums), `18` protected system accounts, `3` roles (`Admin`, `Manager`, `Technician`), and 100% preserved business records (`users=5`, `servicecenters=1`, `customerprofiles=2`, `cycles=2`, `products=5`, `services=5`, `tickets=1`).
- **Status & Boundaries:**
  - Stage H Production Database Migration: **PASS** (read-only DB verification **PASS**; external HTTP endpoint probing **NOT EXECUTED** — no live API URL/token provided in session; user performing functional/UI testing).
  - Customer login rollout, SMS/WhatsApp OTP, and external notifications remain **POSTPONED**.
  - Zero Git commits, zero pushes, zero application deployments, and zero real SMS/WhatsApp/email messages.


---

### Execution Log — Phase 17.2: End-to-End Purchase, Inventory, Billing and Accounts Integration Verification (2026-12-20)

- **Actual Work Completed:**
  - Executed complete browser (headless Chromium) and API end-to-end verification across Parts Catalogue → Supplier → Purchase → Inventory → Service Ticket → Invoice → Payment → Accounts & Financial Reports in an isolated PostgreSQL 16 environment (`127.0.0.1:5436`, `cycle_maintenance_dev` & `cycle_maintenance_test`, `57` base tables, `10` `schemaversions`, `18` system accounts, `3` roles).
  - Verified Scenarios A–I, including weighted average cost (`(10 × 150 + 20 × 180) / 30 = ₹170`), stock deduction (`30 → 28`), COGS (`₹340`), gross profit (`₹160`), closing stock (`₹4,760`), output GST (`₹25`), A4 PDF (`invoice-MAIN-000001.pdf`) & 80mm thermal receipt (`receipt-MAIN-000001.pdf`), Cash/UPI/advance payments, all 12 Accounts report tabs + XLSX/PDF exports, duplicate/negative/over-stock rejections (`409`/`400`), and Admin/Manager/Technician RBAC.
- **Database Tables & Relationships Verified:**
  - Verified `142` FK constraints, `0` orphan rows (`purchaseitems`, `inventorytransactions`, `invoiceitems`), `0` unbalanced journals (`PurchasePost`, `InvoiceIssue`, `InvoiceCogs`, `InvoicePayment`), and single authoritative `Products` identity across modules.
- **Frontend & Backend Files Inspected / Changed:**
  - Inspected: `app.routes.ts`, `parts-catalogue.component.ts`, `parts.service.ts`, `api.models.ts`, `service-form.component.ts`, `payments-list.component.ts`, `CreatePartEndpoint.cs`, `CreateTicketValidator.cs`, `AccountsCoreEndpoints.cs`, `AccountsRegisterEndpoints.cs`.
  - Changed:
    - `Cycle App/Cycle App/Features/Parts/CreatePart/CreatePartEndpoint.cs` (added optional `GstRate` persistence to `Products.GstRate`, defaulting to `12m` when omitted)
    - `/Users/shyamsv/Desktop/cycle/src/app/models/api.models.ts` (added optional `gstRate?: number` on `CreatePartRequest`)
    - `/Users/shyamsv/Desktop/cycle/src/app/pages/catalogue/parts-catalogue.component.ts` (removed `[readonly]="true"` on `#part-selling-price`, sent `gstRate` when dirty, added `isAdmin()` UI guard on Edit/Deactivate/Reactivate)
    - `/Users/shyamsv/Desktop/cycle/src/app/pages/services-mgmt/service-form.component.ts` (removed `Validators.required` on hidden `contactEmail`)
- **Defects Identified:**
  1. `#part-selling-price` `[readonly]="true"` prevented setting retail markup (`₹250` on `₹150` cost). Fixed & verified.
  2. `service-form.component.ts` required hidden `contactEmail`, blocking ticket creation for customers without email. Fixed & verified.
  3. `CreatePartEndpoint.cs` / `PartsCatalogueComponent` did not persist `GstRate` (`5%` defaulted to `12.00`). Fixed & re-verified in Chromium + PostgreSQL (`100.00|180.00|5.00`).
- **Financial & Automated Test Results:**
  - Financial reconciliation: Purchases `₹5,100`, Sales excl. GST `₹500`, Output GST `₹25`, COGS `₹340`, Gross Profit `₹160`, Closing Stock `₹4,760`, Cash Received `₹525`, Trial Balance & Balance Sheet balanced (`Assets 185 = Liab 25 + Equity 160`).
  - Backend: `dotnet build` (`0` warnings/errors) + `dotnet test` **133/133 passed**.
  - Frontend: `npx tsc --noEmit` + `NODE_OPTIONS="--no-experimental-webstorage" npm test -- --watch=false` **21/21 files, 112/112 passed** + `npm run build` clean.
  - Browser & Viewports (`1440×900`, `768×1024`, `390×844`, `320×700`): `0` horizontal overflow, `0` HTTP 500s, `0` console errors.
- **Remaining Blockers & Readiness Verdict:**
  - **Report:** `docs/implementation-prompts/17.2-purchase-inventory-billing-accounts-integration-report.md`
  - **Verdict:** **PASS** (isolated end-to-end integration verified; customer login, SMS OTP, and WhatsApp integration remain postponed; Neon production untouched).
  - **Next Recommended Action:** Review the Phase 17.2 fixes and report, then authorize Git commit/deployment when ready for live user acceptance testing.


---

### Execution Log — Phase 17.3: Admin Parts, Purchase, Inventory and Service Consumption Audit (2026-12-20)

- **Actual Work Completed:**
  - Conducted a read-only end-to-end audit of Parts Catalogue, Suppliers, Purchases, Inventory, Service Tickets, TicketParts, Invoices, Payments, and Accounting Journals across the Angular frontend, .NET backend, and 57-table PostgreSQL 16 schema.
  - Authored 14 read-only PostgreSQL 16 verification queries in `docs/implementation-prompts/17.3-admin-inventory-lifecycle-verification.sql` and validated all 14 queries (`ON_ERROR_STOP=1`, exit code `0`) against a clean isolated PostgreSQL 16 instance with all 10 migrations applied.
  - Authored the complete audit report in `docs/implementation-prompts/17.3-admin-inventory-lifecycle-audit-report.md` covering the 15-step Admin workflow, stock deduction timing, reservation investigation, Shimano Brake Pad walkthrough, and feature verification matrix.
- **Files Inspected:**
  - Backend: `Features/Parts/CreatePart/CreatePartEndpoint.cs`, `Features/Billing/IssueInvoice/IssueInvoiceEndpoint.cs`, `Features/Inventory/GetInventoryDetail/GetInventoryDetailEndpoint.cs`, `dbcreation/new.sql`, `Data/Migrations/*.sql`.
  - Frontend: `src/app/pages/catalogue/parts-catalogue.component.ts`, `src/app/pages/services-mgmt/service-form.component.ts`, `src/app/pages/payments/payments-list.component.ts`, `src/app/app.routes.ts`.
- **SQL Validation Results:**
  - Initial validation caught `statuses.isclosed` (actual column is `statuses.isterminal`); corrected Query 07 and re-validated all 14 queries cleanly (`SQL_VALIDATION_EXIT=0`, `14` result sets).
- **Detected Gaps:**
  1. `public.ticketparts` table exists in the schema, but neither the Angular ticket UI nor ticket API endpoints read/write `TicketParts`; parts are attached at Invoice Draft creation (`/billing`) and deducted at `IssueInvoiceEndpoint`.
  2. `ServiceCenterInventory` has no `ReservedQuantity` column, so multiple active tickets or draft invoices can reference the same physical stock; over-consumption is blocked at `Issue` time (`400 BadRequest`).
- **Recommendations & Next Actions:**
  - **Deliverables:** `docs/implementation-prompts/17.3-admin-inventory-lifecycle-verification.sql` and `docs/implementation-prompts/17.3-admin-inventory-lifecycle-audit-report.md`.
  - **Safety:** Zero application code changes, zero production DB access, zero new migrations, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery.
  - **Next Recommended Action:** Manually execute `17.3-admin-inventory-lifecycle-verification.sql` in the Neon SQL Editor and review the audit findings before authorizing any optional `TicketParts`/reservation enhancements.


---

### Execution Log — Phase 17.4: Ticket Parts, Stock Reservation, Consumption and Automatic Invoice Integration (2026-12-20)

- **Actual Work Completed:**
  - Implemented all five confirmed Phase 17.4 decisions (`P17.4-01`..`P17.4-05`): atomic ticket-save stock reservation (`TicketParts` + `ServiceCenterInventory.ReservedQuantity`), assigned-technician idempotent usage confirmation (`POST /api/tickets/{ticketId}/parts/{ticketPartId}/confirm-use`), automatic invoice population (`CreateInvoiceEndpoint` `StockHandlingMode = 'TicketConsumption'`), automatic release of unused reservations on edit/completion/cancellation, and server + UI shortage blocking (`409 Conflict`).
  - Implemented WIP clearing accounting (`1250 Workshop Job Cost / WIP Clearing`) decoupling physical inventory deduction at `ConfirmPartUse` (`Dr 1250 / Cr 1200`) from COGS recognition (`Dr 5100 / Cr 1250`) via `InvoiceItemConsumptionLinks` without mutating immutable `InvoiceItems`.
  - Integrated Angular UI (`service-form.component.ts` Spare Parts & Stock Reservation + Technician Confirm Used, `inventory-list.component.ts` On Hand / Reserved / Available, `payments-list.component.ts` Authoritative Ticket Parts auto-population, `ticket.service.ts` cache invalidation).
- **Schema & Migration Rehearsal:**
  - Created `Data/Migrations/20261220_01_R631_TicketPartsReservationConsumption.sql` and `Rollback/20261220_01_R631_TicketPartsReservationConsumption_Rollback.sql`.
  - Rehearsed apply (`57|10|18` → `60|11|19`), duplicate-application halt guard (`HALTED_OK`), rollback (`57|10|18`), and reapply (`60|11|19`) on isolated PostgreSQL 16.
  - Validated all 9 read-only verification queries in `docs/implementation-prompts/17.4-ticket-parts-stock-reservation-verification.sql` (`ON_ERROR_STOP=1`, exit code `0`).
- **Verification Results:**
  - Backend: `dotnet build` (`0` errors) + `dotnet test` **136 / 136 passed** (including `Phase174TicketPartsReservationTests` H1 lifecycle, H2 real concurrent competing reservations, H3/H4 technician-only auth, early-issue reconciliation & mismatch conflict flagging).
  - Frontend: `npx tsc --noEmit` + `NODE_OPTIONS="--no-experimental-webstorage" npm test -- --watch=false` **22 / 22 files, 114 / 114 passed** + `npm run build` clean.
  - Playwright Browser E2E (`127.0.0.1:4298` -> `127.0.0.1:5298` -> PG16 `5436`): verified end-to-end reservation (`30|2|28`), technician confirmation (`28|0|28`), auto-populated invoice (`MAIN-000001`, `₹525.00`, `Paid`), `0` unbalanced journals, `0` mobile overflow (`390×844`), `0` HTTP `500`s, `0` console errors.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.4-ticket-parts-stock-reservation-consumption-and-invoice-integration-report.md`
  - SQL: `docs/implementation-prompts/17.4-ticket-parts-stock-reservation-verification.sql`
  - Runbook updated: `docs/release/15-production-migration-and-release-runbook.md`
  - **STOPPED AT PRODUCTION APPROVAL GATE.** Zero Neon production access, zero production migrations, zero Git commits, zero pushes, zero deployments, and zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.


---

### Execution Log — Phase 17.5: Product Codes (SKU), HSN/SAC, Optional Suppliers & Multi-Vendor Incoming Goods (2026-12-20)

- **Actual Work Completed:**
  - Implemented all seven confirmed Phase 17.5 requirements (`P17.5-01`–`P17.5-07`): mandatory manual `Sku` (case/whitespace-normalized uniqueness) and `HsnSacCode` (shared allowed) on `POST/PUT /api/parts` (`403` policy block for Manager pending confirmation), optional `SupplierId` (`NULL`) across `Purchases` and `AccountsRegisterEndpoints` (`LEFT JOIN` + `'Not specified'`), inline `+ New Product` creation from Incoming Goods reusing `POST /api/parts`, transactional multi-vendor incoming-goods batch endpoints (`POST /api/purchases/batch`, `POST /api/purchases/batch/post`) with deterministic `ProductId` locking and idempotency, WAC updates preserving catalogue `UnitPrice`, and per-line purchase GST defaults (`PurchaseTaxRate` / `GstRate`) with `0%` override support.
  - Integrated Angular UI in `parts-catalogue.component.ts`, `purchases-list.component.ts`, `service-form.component.ts`, `purchase.service.ts`, and `api.models.ts`.
- **Schema & Migration Rehearsal:**
  - Created `Data/Migrations/20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql` (SHA-256 `39b6121c344f3804ecee29b06f2b0029c89d229073ec573a8de0badbb7afab59`) and `Rollback/20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches_Rollback.sql`, preserving `20261220_01_R631_TicketPartsReservationConsumption.sql` (`33b847242faaee6a1a0ae358ea019546f9e0c0fd45e32f53cb237a5a481230af`) byte-for-byte.
  - Rehearsed apply (`60|12|19`), duplicate-application halt guard (`HALTED_OK`), rollback (`60|11|19`), and reapply (`60|12|19`) on isolated PostgreSQL 16.
  - Validated all 7 read-only verification queries in `docs/implementation-prompts/17.5-product-codes-hsn-multi-vendor-purchase-verification.sql` (`ON_ERROR_STOP=1`, exit code `0`).
- **Verification Results:**
  - Backend: `dotnet build "Cycle App.sln" --no-restore` (`0` warnings/errors) + `dotnet test "Cycle App.sln" --no-restore` **140 / 140 passed** (`Phase175MultiVendorPurchaseAndSkuTests`: 4/4 passed).
  - Frontend: `npx tsc --noEmit` + `npm run build` (`0` errors) + `NODE_OPTIONS="--no-experimental-webstorage" npm test -- --watch=false` **23 / 23 files, 117 / 117 passed**.
  - Playwright Chromium E2E (`http://localhost:4200` → isolated API `127.0.0.1:5288` → PG16 `5436`): verified `/admin/login`, `/catalogue/parts` SKU/HSN creation, `/purchases` inline `+ New Product` and multi-vendor group #2, `0` console errors, `0` HTTP `500`s, `0` horizontal overflow across `1440×900`, `768×1024`, `390×844`, and `320×640`.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.5-product-codes-hsn-multi-vendor-purchase-and-inventory-integration-report.md`
  - SQL: `docs/implementation-prompts/17.5-product-codes-hsn-multi-vendor-purchase-verification.sql`
  - Traceability / Policy / Runbook updated: `16-client-requirements-traceability.md`, `16-phase16-policy-decision-and-role-matrix.md`, `15-production-migration-and-release-runbook.md`.
  - **STOPPED BEFORE PRODUCTION.** Zero Neon production access, zero production migrations (`20261220_01` and `20261220_02` pending approval), zero Git commits, zero pushes, zero deployments, and zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.


---

### Execution Log — Phase 17.6: Combined Inventory, Purchase, Billing Verification & Production Migration Readiness (2026-12-20)

- **Actual Work Completed:**
  - Verified SHA-256 checksums for all 12 forward migrations (`20261214_01`–`20261220_02`) and both rollback scripts (`20261220_01_Rollback` `ebb365a9...`, `20261220_02_Rollback` `79155f28...`).
  - Rehearsed combined migration & backup/recovery on disposable PG16 (`5437`): `cycle_p176_base` (`57|10|18`) → custom `pg_dump` (`343,179` bytes, `SHA-256: 1a89923a...`) → `pg_restore` (`57|10|18`, `<1s`) → `20261220_01` (`60|11|19`) → `20261220_02` (`60|12|19`), duplicate-apply halt guards (`DUP_M01=HALTED_OK`, `DUP_M02=HALTED_OK`), rollback `02→01→base` (`57|10|18`), reapply (`60|12|19`), and incompatible normalized SKU collision abort (`INCOMPAT_DUP_ABORT=HALTED_OK`, `60|11|19`).
  - Identified and fixed a confirmed defect in `PostIncomingBatchEndpoint.cs` where sharing one batch `IdempotencyKey` across multiple `Purchases` rows violated `Purchases` unique `IdempotencyKey` constraint (`409`); scoped key per purchase (`{idempotencyKey}:{purchase.Id:N}`) with regression coverage in `Phase175MultiVendorPurchaseAndSkuTests.cs`.
  - Added `Phase176ConcurrencyTimingAndSecurityTests.cs` (10-pair SKU race, 10-round competing ticket reservation race, early-issue pending-cost + partial-use/release snapshot immutability, Manager/Technician RBAC/privacy).
  - Executed Stage D four-product (`SV009`–`SV012`), two-vendor (`Vendor A`, `Vendor B`, `50` units / `₹11,700`) Chromium E2E with actual Technician login (`1 + 1` confirm-use, `SV009` closing `23` @ `₹168.00` = `₹3,864.00`, total physical closing inventory `₹11,364.00`, `1250 WIP = 0.00`, `5100 COGS = 336.00`, `0` unbalanced journals, `0` console errors, `0` HTTP `500`s, `0` overflow across `1440×900`, `768×1024`, `390×844`, `320×640`).
  - Authored and validated (`ON_ERROR_STOP=1`) `docs/implementation-prompts/17.6-combined-inventory-purchase-billing-verification.sql` along with `17.4` and `17.5` SQL packs.
- **Verification Results:**
  - Backend: `dotnet build "Cycle App.sln"` (`0` warnings/errors) + `dotnet test "Cycle App.sln"` **144 / 144 passed**.
  - Frontend: `npx tsc --noEmit` + `npm run build` (`0` errors) + `NODE_OPTIONS="--no-experimental-webstorage" npm test -- --watch=false` **23 / 23 files, 117 / 117 passed**.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.6-combined-inventory-purchase-billing-verification-and-production-migration-readiness-report.md`
  - SQL: `docs/implementation-prompts/17.6-combined-inventory-purchase-billing-verification.sql`
  - Updated: `docs/release/15-production-migration-and-release-runbook.md`, `docs/implementation-prompts/16-client-requirements-traceability.md`, `docs/implementation-prompts/16-phase16-policy-decision-and-role-matrix.md`.
  - **STOPPED AT GATE 1 (LOCAL CERTIFICATION PASS / PRODUCTION NOT EXECUTED).** Zero Neon/production access, zero production migrations, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.
  - **Next Recommended Action:** Review pending decisions (`PD-17.6-01..03`) and authorize **Gate 2** (read-only Neon preflight using `17.6-combined-inventory-purchase-billing-verification.sql` Section A) when ready.


---

### Execution Log — Phase 17.6 Gate 2: Read-Only Neon Target Verification & Legacy Data Assessment (2026-12-20)

- **Actual Work Completed:**
  - Verified exact Neon target identity (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `ep-dark-wildflower-bdnohf8y` / `cycle-maintenance`, PG `16.16`) and executed read-only (`default_transaction_read_only=on`) schema, checksum, SKU/HSN, and transaction integrity assessment.
  - Confirmed `57` base tables, `10` `schemaversions` (10/10 SHA-256 matched), `18` system accounts, `3` roles (`Admin`, `Manager`, `Technician`), `0` normalized SKU collisions, `1` legacy product missing SKU (`Test Brake Pad`, `0` refs, HSN `8714`), `0` purchases/inventory/invoices/journals, and `1` active ticket (`Assigned`, `0` `TicketParts`).
  - Recorded confirmed policy `PD-17.6-01` (Admin-only product creation with manual SKU/HSN; Manager not permitted) and pending accountant approval `PD-17.6-02` (Account `1250`).
  - Added and executed `AnonymousSupplierAccounting_FailedBatchPostRollback_AndConcurrentBatchPostRace` in `Phase176ConcurrencyTimingAndSecurityTests.cs` on isolated PG16 (`5436`), verifying anonymous-supplier balanced journals (`400/400`), failed batch-post atomic rollback, and concurrent batch/single post duplicate prevention.
- **Verification Results:**
  - Full `.NET` suite (`dotnet test "Cycle App.sln"`): **145 / 145 passed**.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.6-gate-2-production-read-only-preflight-report.md`
  - Updated: `15-production-migration-and-release-runbook.md`, `16-phase16-policy-decision-and-role-matrix.md`, `16-client-requirements-traceability.md`.
  - **STOPPED AFTER GATE 2.** Zero production writes, zero production migrations, zero production backup/restore, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.
  - **Next Recommended Action:** Obtain accountant approval for `PD-17.6-02` (Account `1250`) and issue explicit Gate 3 authorization for fresh production `pg_dump` and isolated PG16 restore/rehearsal.


---

### Execution Log — Phase 17.6 Gate 3: Production Backup, Isolated Restoration & Migration Rehearsal (2026-12-20)

- **Actual Work Completed:**
  - Re-verified Neon production target identity (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `ep-dark-wildflower-bdnohf8y` / `cycle-maintenance`), schema counts (`57|10|18`), 10/10 `schemaversions` checksums, and business counts (`5|2|2|6|1|1|5`).
  - Created secure custom-format backup `~/.config/cycle-maintenance-local/backups/p176_prod_gate3_20261220.dump` (`358,267` bytes, `631` items, `65s`, `chmod 600`, SHA-256 `3631319e2e78616d5e2e10723c629981556ffd127256b43ab252a12247a915ac`).
  - Restored cleanly (`--exit-on-error --no-owner --no-acl`, `1s`) into disposable PG16 `cycle_gate3_clone` (`57|10|18`) and rehearsed `20261220_01` (`60|11|19`) → `20261220_02` (`60|12|19`), verifying business data preservation (`5|2|2|6|1|1|5`), `Test Brake Pad | <NULL> | 8714` compatibility, and `17.6-combined-inventory-purchase-billing-verification.sql` (`ON_ERROR_STOP=1`).
  - Kept `PD-17.6-02` (Account `1250`) **PENDING ACCOUNTANT APPROVAL**.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.6-gate-3-backup-restore-and-migration-rehearsal-report.md`
  - Updated: `docs/release/15-production-migration-and-release-runbook.md`
  - **STOPPED BEFORE PRODUCTION MIGRATION.** Zero production DDL/DML, zero production migrations, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.
  - **Next Recommended Action:** Obtain accountant approval for `PD-17.6-02` (Account `1250`), schedule maintenance window + writer quiescence + fresh backup, and issue explicit **Gate 4** approval for `20261220_01` and `20261220_02`.


---

### Final Decision Record — Phase 17.6 Gate 3 & Gate 4 Hold (2026-12-20)

- **`PD-17.6-01`:** Admin-only product creation and SKU/HSN assignment — **CONFIRMED**.
- **`PD-17.6-02`:** Account `1250 Workshop Job Cost / WIP Clearing` — **PENDING ACCOUNTANT APPROVAL**.
- **Gate 3 Technical Backup, Restoration & Migration Rehearsal:** **PASS**.
- **Gate 4 Production Migration:** **ON HOLD** (waiting for accountant approval of `PD-17.6-02` and explicit Gate 4 approval).
- **Preserved Pending Migrations:** `20261220_01_R631_TicketPartsReservationConsumption.sql` (`33b847242faaee6a1a0ae358ea019546f9e0c0fd45e32f53cb237a5a481230af`) and `20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql` (`39b6121c344f3804ecee29b06f2b0029c89d229073ec573a8de0badbb7afab59`).
- **Safety Boundaries:** Zero Neon/production access, zero migrations executed, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery. Customer login, SMS OTP, and WhatsApp integration remain postponed.


---

### Execution Log — Phase 17.6 Gate 4: Authorized Production Migration (2026-12-22)

- **Actual Work Completed:**
  - Confirmed maintenance window & writer quiescence (`0` active sessions in `pg_stat_activity`).
  - Captured fresh quiesced backup `~/.config/cycle-maintenance-local/backups/p176_prod_gate4_fresh_20261222.dump` (`358,267` bytes, `631` items, `66s`, SHA-256 `6aa748ef42e3d9f0077ba4ec8b60931e0a61392688d8577120c6cc8866ba0a94`), restored locally (`0s`), and rehearsed `20261220_01` → `20261220_02` (`57|10|18` → `60|11|19` → `60|12|19`).
  - Executed `20261220_01_R631_TicketPartsReservationConsumption.sql` (`33b84724...`, `11s`) → `60|11|19` and `20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql` (`39b6121c...`, `6s`) → `60|12|19` on Neon production (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `ep-dark-wildflower-bdnohf8y` / `cycle-maintenance`).
  - Verified 12/12 `schemaversions` checksums, Account `1250` (`Workshop Job Cost / WIP Clearing`), all new tables/indexes/columns, `5|2|2|6|1|1|5` business row preservation (`Test Brake Pad` preserved without fabricated SKU), and `17.6-combined-inventory-purchase-billing-verification.sql` (`ON_ERROR_STOP=1`).
- **Policy Decisions Recorded:** `PD-17.6-01` **CONFIRMED**; `PD-17.6-02` (Method A, Account `1250`) **APPROVED BY USER** *(independent accountant review has not been completed)*.
- **Deliverables & Gate Status:**
  - Report: `docs/implementation-prompts/17.6-gate-4-production-migration-execution-report.md`
  - Updated: `15-production-migration-and-release-runbook.md`, `16-phase16-policy-decision-and-role-matrix.md`, `16-client-requirements-traceability.md`.
  - **STOPPED AFTER GATE 4.** Zero unrelated writes, zero rollbacks, zero Git commits/pushes, zero application deployments, zero real SMS/WhatsApp/email delivery. Customer login and external OTP providers remain postponed.
  - **Next Recommended Action:** Authorize **Gate 5** (Phase 17.4–17.6 application cutover & read-only live verification) while keeping incompatible old backend writers stopped.


---

### Execution Log — Phase 17.6 Gate 5: Final Verification & Staff Roadmap Closure (2026-12-22)

- **Actual Work Completed:**
  - Verified latest `.NET 10` (`dotnet build` `0` warnings/errors, `dotnet test` **145 / 145 passed**) and Angular (`npx tsc --noEmit` `0` errors, Vitest **23 / 23 files, 117 / 117 passed**, `npm run build` clean) implementations on isolated disposable PG16 (`5436`).
  - Executed strictly read-only compatibility verification (`default_transaction_read_only=on`) against migrated Neon production (`cycle-maintenance`): `60` base tables, `12` `schemaversions`, `19` protected system accounts, `5|2|2|6|1|1|5` business records preserved, and `17.6-combined-inventory-purchase-billing-verification.sql` (`ON_ERROR_STOP=1`).
  - Assessed `Program.cs` (`DisabledCustomerOtpSender` fail-closed at line `53`; `ServiceReminderHostedService` unconditional at line `56`) and marked live loopback HTTP checks against Neon as **BLOCKED / NOT RUN** per Gate 5 safety rules.
  - Delivered `17.6-final-staff-application-manual-acceptance-checklist.md` (`U01`–`U26`, `Pending`) and `17.6-gate-5-final-application-verification-and-roadmap-closure-report.md`.
- **Roadmap Status:** **APPROVED STAFF APPLICATION DEVELOPMENT ROADMAP CLOSED (LOCAL CERTIFICATION PASS / HOSTED DEPLOYMENT & USER ACCEPTANCE PENDING).**
- **Safety Boundaries:** Zero production test transactions, zero additional migrations, zero Git commits/pushes/deployments, zero real SMS/WhatsApp/email delivery. Customer login, SMS OTP, and WhatsApp integration remain postponed.
- **Next Recommended Action:** User executes `17.6-final-staff-application-manual-acceptance-checklist.md` on isolated `cycle_maintenance_test`, then authorizes Phase 17.4–17.6 application deployment/cutover when ready.


---

### Execution Log — Purchase, Parts Catalogue, Inventory & Misc Parts Inline Simplification Verification (2026-12-22)

- **Actual Work Completed:**
  - Inspected and verified the inline product creation and purchase integration across `purchases-list.component.ts`, `purchase.service.ts`, `parts.service.ts`, `misc.service.ts`, `service-form.component.ts`, and backend `POST /api/parts`, `GET /api/misc/parts`, `POST /api/purchases`, `POST /api/purchases/{id}/post`.
  - Simplified `purchases-list.component.ts` inline `+ New Product` modal by adding **Received Qty (`#inline-prod-qty`)** alongside mandatory SKU, HSN, product name, purchase price, manual selling price, and Sales/Purchase GST, plus auto-appending a new line when `+ New Product` is clicked on an already-populated line.
  - Updated `purchase.service.ts` `invalidateAfterMutation` to also invalidate `parts:list` and `misc:parts` alongside `purchases:list`, `inventory:list`, `inventory:detail`, and `accounts:`.
  - Updated `phase175-incoming-goods.spec.ts` to assert `quantity` binding from the inline product modal.
- **Verification Results (Live Isolated UAT Stack `http://localhost:4288` → `5288` → `5436`):**
  - Frontend: `npx tsc --noEmit` (`0` errors), Vitest **23 / 23 files, 117 / 117 passed**, `npm run build` clean (`dist/admin-cy`).
  - Live Browser & DB E2E (`UAT80378`): Created `UAT Inline Gear` (`UAT80378`, HSN `8714`, Purchase `200`, Selling `350`, Qty `10`, Sales GST `12%`, Purchase GST `0%`) inline from `/purchases` and posted with optional supplier (`Not specified`). Verified automatic appearance in `/catalogue/parts`, `/inventory`, `/api/misc/parts` (no cost leakage), and `/services/new`; then purchased `UAT80378` again (`20` units @ `230`, `0%` GST) reusing the single `Products` record.
  - Persisted DB state: `1` `Products` row (`UAT80378`), `QuantityOnHand = 30`, `AverageUnitCost = 220.0000`, `TotalInventoryValue = 6600.00`, `2` `Purchases` rows, `2` `PurchasePayments` rows, `0` unbalanced journals, `0` console errors, `0` HTTP `500`s.
- **Safety Boundaries:** Zero Neon production access, zero production migrations, zero Git commits/pushes/deployments, zero real external message delivery. Isolated UAT environment (`4288` / `5288` / `5436`) remains running for manual testing.


---

### Execution Log — Complete Database Analysis, Realistic Seed Data Generation & Integrity Verification (2026-12-23)

- **Task Name:** Complete Database Analysis, Realistic Seed Data Generation and Integrity Verification.
- **Approved Scope:** Isolated local PostgreSQL 16 schema analysis, deterministic 6-month synthetic seed dataset generation (`dbcreation/test-data/`), idempotency/cleanup/API verification. Zero Neon/production access, zero schema/business-logic changes, zero commits/pushes/deployments, zero real external messages.
- **Actual Work Completed:**
  - Analysed all `60` public base tables, `3` views, `103` triggers, `97` functions, `161` FKs, and `19` system accounts on isolated PostgreSQL 16 (`Revision_6.3.1_Final_Schema.sql` + `20261214_01`–`20261220_02`).
  - Created complete `dbcreation/test-data/` suite (`00-README.md`, `01`–`04` analysis/matrix docs, `05-preflight-validation.sql`, `06`–`14` modular SQL scripts, `15-COMPLETE-TEST-DATA.sql`, `16-DATA-INTEGRITY-VERIFICATION.sql`, `17-TEST-DATA-CLEANUP.sql`, `18-EXPECTED-REPORT-RESULTS.md`, `19-FINAL-VERIFICATION-REPORT.md`).
  - Seeded & verified: `8` staff (`1` Admin, `2` Managers, `5` Technicians with Tech 5 = `0` jobs), `35` services, `60` products, `10` customers, `25` bicycles, `8` suppliers, `35` posted purchases (incl. `3` anonymous), `673` closing inventory units (`₹410,048.85`), `35` appointments, `150` tickets (`120` Completed/Locked, `24` Active, `6` Cancelled), `120` Paid invoices (`₹220,149.00` net sales, `₹81,610.05` COGS, `1250 WIP = ₹0.00`), `36` expenses (`₹613,500.00`), `30` feedback, `60` in-portal notifications, `40` audit logs.
- **Validation & API Results:**
  - `05-preflight-validation.sql`: **PASS** (`60|12|19`).
  - `16-DATA-INTEGRITY-VERIFICATION.sql`: **16 / 16 PASS (`0` violations)** on Run 1, Run 2 (idempotency), and post-cleanup re-apply (`17-TEST-DATA-CLEANUP.sql`).
  - `.NET 10` API against seeded DB: `200 OK` across `/api/customers` (`10`), `/api/cycles` (`25`), `/api/parts` (`60`), `/api/services` (`35`), `/api/suppliers` (`8`), `/api/purchases` (`35`), `/api/inventory` (`51`), `/api/tickets` (`150`), `/api/invoices` (`120`), `/api/users/workload` (`8`), `/api/accounts/dashboard`, `/api/accounts/trial-balance` (`isBalanced=True`), `/api/accounts/stock-valuation` (`410048.85`).
- **Verdict & Next Action:** **GO (LOCAL TEST DATA ONLY)** — do not run against Neon production. User may execute `05-preflight-validation.sql` + `15-COMPLETE-TEST-DATA.sql` + `16-DATA-INTEGRITY-VERIFICATION.sql` on any isolated local PostgreSQL 16 test database.


---

### Execution Log — Neon Production Demo Data Preparation, Backup & Rehearsal (2026-12-23)

- **Task Name:** Neon Production Demo Data Population (Preparation, Backup, Rehearsal & Approval Gate).
- **Confirmed Production Target:** `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech` (`cycle-maintenance`, PostgreSQL `16.16`, `60` base tables, `12` `SchemaVersions`, `19` protected system accounts).
- **Backup Created & Verified:** `/Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump` (`383,060` bytes, `SHA-256: 061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d`, `647` entries); restored cleanly into disposable local PostgreSQL 16 (`cycle_prod_rehearsal`).
- **Deliverables Created:** `dbcreation/test-data/20-PRODUCTION-PREFLIGHT.sql`, `21-PRODUCTION-DEMO-DATA.sql` (predictable `argon2id$` hashes replaced with `!DEMO_LOCKED_NON_LOGIN_ACCOUNT!`), `22-PRODUCTION-DEMO-VERIFICATION.sql`, `23-PRODUCTION-DEMO-CLEANUP.sql`, `24-PRODUCTION-DEMO-REPORT.md`.
- **Rehearsal Results:** `20-PRODUCTION-PREFLIGHT.sql` **PASS** (`0` collisions), `21-PRODUCTION-DEMO-DATA.sql` **PASS** (`0` errors), `22-PRODUCTION-DEMO-VERIFICATION.sql` **PASS** (existing `12` inventory units & all existing records preserved), `16-DATA-INTEGRITY-VERIFICATION.sql` **16 / 16 PASS (`0` violations)**, `23-PRODUCTION-DEMO-CLEANUP.sql` **PASS** on mutable rows (note: `19` `BEFORE DELETE` immutability triggers require `pg_restore` from backup for full post-demo removal).
- **Production Insertion Status:** **EXECUTED & VERIFIED (2026-12-23)** following explicit user approval.
  - **Pre-Demo Recovery Branch:** `pre-demo-20261223` (`br-falling-moon-bdapmzdu`, compute `ep-silent-bar-bd4uc6vb`, `2026-12-22T19:46:22Z`).
  - **Execution:** Single atomic transaction (`BEGIN; ... COMMIT;`, `ON_ERROR_STOP=1`, `63.1s`) running `20-PRODUCTION-PREFLIGHT.sql` → `21-PRODUCTION-DEMO-DATA.sql` (internal `BEGIN`/`COMMIT` stripped) → `22-PRODUCTION-DEMO-VERIFICATION.sql` → strict `16-DATA-INTEGRITY-VERIFICATION.sql` assertions.
  - **Post-Insertion Read-Only Verification:** `16 / 16 PASS (0 violations)`; Trial Balance balanced (`₹1,837,096.33` DR = CR, diff `₹0.00`); Inventory `₹419,164.35` (`₹410,048.85` demo + `₹9,115.50` / `12` units existing preserved); WIP `1250 = ₹0.00`; `ServiceCenterInvoiceSequences` (`MAIN`) = `120`; `150` demo tickets (`120` Completed, `24` Active, `6` Cancelled); `8` synthetic staff locked (`has_argon2 = f`), `5` existing staff untouched (`has_argon2 = t`).
  - **Deployed App Check:** Frontend `https://freewheeldashboard.netlify.app/` returned `200 OK`; Backend `https://c-api-7x7e.onrender.com` `POST /api/auth/login` with locked `seed.admin@example.com` returned `401 Unauthorized` (no unhandled `500`).
  - **Recovery Instructions:** Post-demo full removal requires restoring from Neon branch `pre-demo-20261223` (`br-falling-moon-bdapmzdu`) or `/Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump` (`SHA-256: 061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d`).
  - **Safety Boundaries:** Zero schema changes, zero migrations, zero cleanup/restore executed, zero Git commits/pushes/deployments, zero real external messages.


---

### Execution Log — Phase 18: Render Docker Deployment & Production Readiness (2026-12-23 IST)

- **Task Name:** Phase 18 — Render Docker Deployment and Production Readiness (Local Preparation Only).
- **Actual Work Completed:**
  - Upgraded `Cycle App/Dockerfile` to multi-stage Debian glibc `mcr.microsoft.com/dotnet/sdk:10.0` → `aspnet:10.0`, non-root `USER app`, full ICU, exec-form `ENTRYPOINT ["dotnet", "Cycle App.dll"]`, no hardcoded `ASPNETCORE_URLS`.
  - Hardened `Cycle App/.dockerignore` (excluded `Cycle App.Tests/`, `launchSettings.json`, dumps, backups, certs/keys, `.env*`, `secrets.json`, `TestResults/`, `coverage/`, markdown, examples).
  - Added `Cycle App/Cycle App/Configuration/RuntimeDeploymentExtensions.cs` (validated `PORT` `1..65535`, strict `Cors:AllowedOrigins` with no wildcards/HTTP/localhost fallback in Production, conditional `ForwardedHeaders` rejecting blanket proxy trust) and wired into `Program.cs` alongside `/health/live` (`200`) and `/health/ready` (bounded 3s `SELECT 1`, `200`/`503`).
  - Added `Cycle App/render.yaml.example`, `Cycle App/.env.local.example`, `/Users/shyamsv/Desktop/cycle/public/config.production.example.json`, `Cycle App/Cycle App.Tests/Phase18DeploymentReadinessTests.cs`, `docs/release/18-render-deployment-runbook.md`, and `docs/implementation-prompts/18-render-docker-deployment-and-production-readiness-report.md`.
- **Verification Results:**
  - Backend Release build: **0 warnings, 0 errors**. Backend xUnit (`127.0.0.1:5443/cycle_maintenance_test`, `60|12|19` + `TEST_SECONDARY` fixture): **159 / 159 PASS (`0` failed, `0` skipped, `48s`)**.
  - Host published-DLL rehearsal (macOS `arm64`, NOT Docker): `PORT=10000` (`0.57s`, `154.6 MB` RSS, `live=200`, `ready=200`, `SIGTERM=0`), `PORT=10080` (`0.36s`, `ready=200`, `SIGTERM=0`), invalid `PORT=abc` fail-closed (`-6`), DB outage `ready=503` / `live=200` → recovery `ready=200`.
  - Frontend: `npx tsc --noEmit` (`0` errors), Vitest **23 / 23 files, 117 / 117 PASS**, `npm run build` clean (`dist/admin-cy`; `4` pre-existing NG8107/NG8102 warnings).
- **Blockers & Verdicts:** Local Docker runtime **BLOCKED** (`docker`/`podman`/`colima` unavailable on host). Local implementation, DB/config, security, regression, and Git prep: **GO**. Render deployment, Neon production connectivity/migration, and frontend rollout: **NOT AUTHORIZED / PENDING**.
- **Safety Boundaries:** Zero Neon/remote DB access, zero real external messages, zero Git commits/pushes/branch switches, zero cloud/Render/frontend deployments. Temporary PG16 (`5443`) and scratch publish cleaned.
- **Next Recommended Action:** Run `docker build --platform linux/amd64` + container smoke check on a Docker-enabled host, review Phase 18 diff and pre-existing findings, and provide separate explicit approval before any Git push, Render setup, or frontend rollout.


---

### Execution Log — Phase 18: React Client Portal & Appointment Booking Integration (2026-12-25 IST)

- **Task Name:** Phase 18 — React Client Portal and Appointment Booking Integration (`freewheel-development/freewheel-frontend-demo`).
- **Source Applications Inspected (Read-Only):**
  - Angular Client Portal: `/Users/shyamsv/Desktop/cycle` (`resetpassword` @ `eff21af`, clean) — `client-portal.service.ts`, `portal-login.component.ts`, `portal-dashboard.component.ts`.
  - Angular Appointment App: `/Users/shyamsv/Desktop/bicycle-service` (`ssversion` @ `120ae07`, clean) — `appointment.ts`, `appointment.html`, `appointmentservice.ts`, `src/service-center-data.ts`.
  - `.NET 10` Backend: `/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application` — `ClientAuthEndpoints.cs`, `ClientAppointmentsFeedbackNotificationsEndpoints.cs`, `BookDemoEndpoint.cs`.
- **Target Application Modified:** `/Users/shyamsv/Downloads/rtyui/freewheel-development/freewheel-frontend-demo` (`main` @ `61ef621`, React `19.3.1`, Vite `8.3.6`, React Router `7.18.6`, Zustand `5.1.0`, vanilla CSS).
- **Files Created:**
  - `src/services/apiClient.js`, `src/services/clientPortalService.js`, `src/services/appointmentService.js`
  - `src/store/clientAuthStore.js` (Zustand + `sessionStorage`, JWT `exp` check, cache clear on logout/identity change)
  - `src/components/client/ProtectedClientRoute.jsx`
  - `src/data/bookingPackages.js` (17 canonical service packages `srv-01`–`srv-17` & 7 bike disciplines from `bicycle-service`)
  - `src/styles/client-portal.css` (strictly scoped `.fw-portal-*` / `.fw-appt-*` using existing `variables.css` tokens)
  - `src/pages/client/ClientLogin.jsx`, `src/pages/client/ClientDashboard.jsx`, `src/pages/Appointment.jsx`
- **Minimal Existing Files Modified (Zero Visual Change to Existing Pages):**
  - `.env.example` (added `VITE_API_BASE_URL`, `VITE_WORKSHOP_WHATSAPP_NUMBER`)
  - `src/App.jsx` (added lazy routes: `/appointment`, `/client/login`, `/client/dashboard`, `/client/bicycles`, `/client/services`, `/client/invoices`, `/client/appointments`)
  - `src/components/layout/navbar.jsx` (wired existing desktop & mobile `Account` buttons to `/client/dashboard` or `/client/login`)
  - `src/data/services.js` (changed `BOOKING_URL` from `"/contact"` to `"/appointment"`)
- **API Endpoints Reused (Zero Backend Changes):**
  - Client Auth: `POST /api/client/auth/request-otp`, `POST /api/client/auth/verify-otp`, `POST /api/client/auth/logout`
  - Client Portal: `GET /api/client/{dashboard,profile,bicycles,services,service-history,invoices,payments,appointments,notifications}`, `GET /api/client/invoices/{id}/pdf`, `POST /api/client/appointments`, `POST /api/client/feedback`
  - Guest Booking: `POST /api/demo-requests`
- **Verification Results:**
  - Production build: `npm run build` **PASS** (lazy-loaded chunks, zero errors).
  - Playwright E2E (isolated local mock API, zero real SMS/WhatsApp): **11 / 11 PASS** (protected route redirect, Navbar `Account` CTA, WhatsApp/SMS channel toggle, invalid OTP `400`, valid OTP login, reload session persistence, all `8` dashboard tabs, logout clearing session, `/services` `BOOK SERVICE` → `/appointment?service=...`, empty-submit validation, booking `500` preserving form data, booking confirmation with reference; zero unexpected console/page errors).
  - Visual Regression (desktop `1440×900`, tablet `768×1024`, mobile `390×844`): Existing `Home`/`Services`/`Navbar`/`Footer` preserved (`home_mobile`, `home_tablet`, `services_mobile` byte-identical); new pages match obsidian `#0b0b0b` / `#151515` + `#c8ff00` brand aesthetic; fixed initial scroll-to-top polish on mount for new routes.
- **Unresolved Dependencies / Findings:**
  1. `BookDemoEndpoint.cs` (`POST /api/demo-requests`) currently persists only `{ Name, PhoneNumber, Email, Address }`, ignoring `bikeType`, `bikeModel`, `serviceId`, `appointmentDate`, and `notes` (backend untouched per boundary).
  2. Backend CORS defaults to `http://localhost:4200`; local/prod React origins (e.g. `http://localhost:5173`, deployed React origin) must be added via `Cors__AllowedOrigins__0` when running against the real `.NET` API.
  3. Live SMS/WhatsApp OTP providers remain postponed (`DisabledCustomerOtpSender` returns `503` in production until approved).
  4. Customer-side profile edit and appointment cancel endpoints do not exist; those mutations are intentionally omitted.
- **Safety Boundaries:** Zero modifications to Angular `cycle`, `bicycle-service`, `.NET` backend, or database; zero production DB access; zero real SMS/WhatsApp; zero Git commits/pushes/deployments.
- **Next Recommended Action:** Owner decides whether to **(a)** approve backend extension of `POST /api/demo-requests` to persist bicycle/service/date/notes fields, **(b)** enable live OTP providers, and **(c)** configure `VITE_API_BASE_URL` and `Cors__AllowedOrigins` before committing/deploying.


---

### Execution Log — Phase 18.1: WhatsApp Cloud API, Inquiry Notifications & Client OTP (2026-12-25 IST)

- **Task Name:** Phase 18.1 — WhatsApp Cloud API, Inquiry Notifications and Client OTP Integration (Mocked Local Integration + Mandatory Stop Before Live Messaging).
- **Actual Work Completed:**
  - **`.NET 10` Backend:** Added `WhatsAppSettings.cs` (fail-closed validation, E.164 digits normalization, masking, `TestRecipientAllowlist`), `WhatsAppCloudApiClient.cs` (single shared `IHttpClientFactory` Meta Graph API `v23.0` transport, Bearer auth, single-attempt no-blind-retry, sanitized template params, `Accepted` != `Delivered` semantics, redacted structured logging, `400/401/403/429/5xx`/timeout handling), `WhatsAppCloudApiOtpSender.cs` (WhatsApp-only adapter preserving disabled SMS), and `Phase181WhatsAppCloudApiTests.cs`.
  - Wired `BookDemoEndpoint.cs` (`POST /api/demo-requests`, `InquiryPolicy` rate limit `10/15m`, persists 4 canonical fields BEFORE notification, server-configured recipient only, retains inquiry on provider failure, returns `"Your inquiry has been received. Our workshop will contact you."`), `BookDemoValidator.cs` (`Email` max length `254`), `Program.cs`, and safe disabled defaults in `appsettings.json`.
  - **React (`freewheel-development/freewheel-frontend-demo`):** Updated `Appointment.jsx` copy minimally (honest inquiry wording, `Reference Only` on bike/package/date sections, canonical 4-field `{ name, phoneNumber, email, address }` payload, no auto-popup `wa.me`) and `ClientLogin.jsx` SMS tooltip. Zero visual/CSS redesign.
  - **Docs:** Created `docs/release/18.1-meta-whatsapp-setup-guide.md` and `docs/implementation-prompts/18.1-whatsapp-cloud-api-report.md`.
- **Verification Results:**
  - Backend Release Build: **0 warnings, 0 errors**.
  - Backend xUnit (`127.0.0.1:5444/cycle_maintenance_test`, `60|12|19`): Run 1 `166/167` (`Phase181` test cleanup fixed); Run 2 `166/167` (**all `Phase181` tests passed**; `Phase14CustomerPortalTests` line 190 failed only on repeat-run slot/idempotency reuse against same DB — passed on Run 1 on fresh DB).
  - React Production Build: `npm run build` **PASS** (`827ms`); zero WhatsApp secrets in `dist/`.
  - Playwright Verification: `PLAYWRIGHT_181_PASS` (canonical 4-field payload, accurate inquiry copy, zero auto-popup `wa.me`).
- **Live Messaging Status:** **BLOCKED / NOT SENT** — stopped at Section 9 mandatory approval gate before sending any real Meta WhatsApp message.
- **Safety Boundaries:** Zero modifications to Angular `cycle`/`bicycle-service`, zero DB migrations, zero Neon/production DB access, zero real WhatsApp/SMS/email messages, zero Git commits/pushes/deployments.
- **Next Recommended Action:** Owner configures Meta test credentials/templates locally via `.NET User Secrets` (never in chat) per `docs/release/18.1-meta-whatsapp-setup-guide.md` and explicitly approves the 2-message live sandbox test (`1` workshop inquiry + `1` synthetic customer OTP).


---

### Historical Audit Record — Phase 1 Launch 01: Existing System Audit & Gap Analysis (2026-12-25 IST, Read-Only)

- **Provenance:** Appended during Launch 02 from Launch 01 strictly read-only offline source audit (not runtime verification).
- **Source State Audited:** React (`freewheel-development`): `main` @ `61ef621`; Angular SCMS (`cycle`): `resetpassword` @ `fc90d0c`; Angular Reference (`bicycle-service`): `ssversion` @ `120ae07`; `.NET 10` Backend (`Cycle-maintenance-Application`): `feature/phase-03-canonical-backend` @ `1108fac`.
- **Key Findings:** `POST /api/demo-requests` persisted 4 fields only; `Appointments.CustomerId` is `NOT NULL` with no `'Pending'` status; zero staff `/api/appointments` endpoints existed; SCMS `/appointments` routes were commented out and mock-backed (`CycleDataService`); `NotificationLogs` lacked `InApp` channel and read/unread state; React deferred routes were open; `services.js` had `image: null` slots.
- **Validation & Boundaries:** Offline source/schema inspection only. Zero files edited, zero builds/tests/DB connections/production access/messaging executed in Launch 01.

---

### Decision Register Record — Phase 1 Launch Decisions D01–D10 (2026-12-25 IST)

- **Reference:** `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md`
- **Approved (9):** `D01` separate `ServiceBookingRequests` table; `D02` exact preferred date/time (`Asia/Kolkata`); `D03` issues/complaints optional; `D04` email & address optional; `D05` existing 17 website packages with server-validated IDs & name snapshots; `D06` Admin & Manager booking permissions; `D08` hide deferred nav & redirect deferred direct routes to `/`; `D09` prepare photo slots & add approved client photos when supplied; `D10` phone call or manual WhatsApp confirmation by staff (no auto-confirm/OTP).
- **Pending (1):** **`D07` Staff notification mechanism — PENDING CLIENT DISCUSSION.** Explicitly supersedes earlier provisional 30-second polling suggestion; no polling, SignalR, external messaging, or notification table/API choice is approved yet.

---

### Execution Log — Phase 1 Launch 02: Public Website Scope & Design Preservation (2026-12-26 IST)

- **Task Name:** Launch 02 — Public Website Scope and Design Preservation (`freewheel-development/freewheel-frontend-demo`).
- **Approved Scope & Decisions Applied:** `D08` (route gating & navigation cleanup), `D09` (photo slot preparation), safe interim booking preview, hero/category CTA wiring. Zero backend/Angular/DB changes.
- **Files Created / Modified (React Only):**
  - Modified `src/App.jsx` (allowed `/`, `/services`, `/appointment`; redirected `/shop`, `/shop/*`, `/customization`, `/manufacturing`, `/client`, `/client/*`, `*` to `/` with `replace`; removed `<CartDrawer />` from Phase 1 tree without deleting source files).
  - Modified `src/components/layout/navbar.jsx` (desktop & mobile show `Home`, `Services`, `Book a Service` only; hid `Search`, `Account`, `Cart`, `Shop`, `Customization`, `Manufacturing`).
  - Modified `src/components/layout/Footer.jsx` (removed dead/deferred `/about`, `/contact`, `/shop`, `/customization`, `/manufacturing` links; kept `Home`, `Services`, `Book a Service` and `Coming Soon` labels).
  - Modified `src/components/home/Divisions.jsx` (preserved 4-panel visual design; only `SERVICE` links to `/services`; deferred panels non-navigating `COMING SOON`).
  - Modified `src/components/services/ServicesHero.jsx` (changed broken `/contact` button to `BOOK A SERVICE` linking to `/appointment`, reusing `.svc-btn--ghost`).
  - Modified `src/pages/Appointment.jsx` (accessible without login/OTP; added `Preferred Time (IST)` field preview; displays `"Online booking is being prepared. Please contact the workshop for assistance."`; submission disabled with zero API calls, zero fake success, zero `wa.me` popups).
  - Created `src/assets/services/README.md` (20-slot local photography manifest; safe blueprint fallbacks preserved pending real approved client photos).
- **Verification Results:**
  - Production build: `npm run build` **PASS** (`415ms`; zero deferred chunks emitted — only `index` + `Appointment`).
  - Playwright E2E & Safety: **PASS** (`9/9` deferred/unknown routes redirect to `/` even with active fake `sessionStorage` client token; zero deferred/broken links on `Home`/`Services`; `14` category CTAs + hero CTA verified; brake preselection `srv-04` verified; `/appointment` preview & refresh work without OTP; `0` popups, `0` console/page errors; only existing Google Fonts `Michroma` external requests).
  - Pre-existing Responsive Finding (not introduced by Launch 02, CSS untouched): `/services` has `2px` horizontal overflow on desktop (`1442/1440`) & tablet (`770/768`) and `13px` on mobile (`403/390`) in untouched `services.css`. Zero overflow on `/` and `/appointment` across all viewports.
  - Visual Screenshots Captured: baseline & after at `1440×900`, `768×1024`, `390×844` + mobile menu open under scratch `launch02_shots/`.
- **Gate Verdicts:** Public route scope **GO** | Navigation/CTA **GO** | Design preservation **GO** | Photo slot prep **GO** | Actual photo integration **PENDING (client assets)** | Local React build/testing **GO** | Booking integration **PENDING Launch 03/05** | Staff notification **PENDING (`D07`)** | Public production release **NO-GO**.
- **Safety Boundaries:** Zero edits to Angular `cycle`, `bicycle-service`, `.NET` backend, or DB schema; zero production/Neon access; zero real messages; zero Git commits/pushes/deployments.
- **Next Recommended Action:** Owner reviews Launch 02 report, supplies approved workshop/service photos (`D09`), and explicitly authorizes **Launch 03** (`ServiceBookingRequests` schema & API design) while continuing client discussion on `D07` (staff notification mechanism).

---

### Execution Log — Phase 1 Launch 03: Backend Booking & Database Integration (2026-12-26 IST)

- **Task Name:** Launch 03 — Backend Booking and Database Integration (`.NET 10` Backend & Disposable PostgreSQL 16).
- **Source State:** Backend (`Cycle-maintenance-Application`): `feature/phase-03-canonical-backend` @ `1108fac`. React (`freewheel-development`) and Angular (`cycle`, `bicycle-service`) strictly untouched.
- **Decisions Applied:** `D01`–`D06`, `D08`–`D15` recorded in `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md` (Section 7 dated amendment `2026-12-26 IST`). `D15` (`FWF-YYYYMMDD-XXXX` using `Asia/Kolkata` creation date) marked as proposed convention pending owner confirmation. **`D07` (staff notification mechanism) preserved as `PENDING CLIENT DISCUSSION`** — zero notification tables, polling, SignalR, or outbound messaging added.
- **Files Created / Modified:**
  - Created `Cycle App/Cycle App/Data/Migrations/20261226_01_R631_ServiceBookingRequests.sql` (`SHA-256: 3fe32a8044de049afac2ce6de5b1d9c1b3d63482e144da6e1515e5c541b6947c`) — additive `ServiceBookingDailyCounters`, `ServiceBookingRequests`, `ServiceBookingRequestStatusHistory`.
  - Created `Cycle App/Cycle App/Data/Migrations/20261226_01_R631_ServiceBookingRequests_Rollback.sql` (disposable local testing only).
  - Created `Cycle App/Cycle App/Features/ServiceBookings/ServiceBookingCatalog.cs` (17 packages `srv-01`–`srv-17`, 7 bicycle types, strict `YYYY-MM-DD`/`HH:mm[:ss]`, `Asia/Kolkata` via `TimeProvider`, SHA-256 fingerprint, `DeriveEffectiveStatus`).
  - Created `Cycle App/Cycle App/Features/ServiceBookings/ServiceBookingEndpoints.cs` (public `POST /api/service-bookings` w/ `InquiryPolicy` & `Idempotency-Key`; staff `Admin`/`Manager` `GET /api/service-bookings`, `GET /api/service-bookings/{id}`, `PATCH /api/service-bookings/{id}/status`, `POST /api/service-bookings/{id}/link` w/ center scoping, `RowVersion` concurrency, advisory lock, atomic daily counter `FWF-YYYYMMDD-0001..9999`).
  - Created `Cycle App/Cycle App.Tests/Launch03ServiceBookingTests.cs` (catalog validation + end-to-end persistence, idempotency, concurrency, RBAC, cross-center IDOR, confirm/cancel mandatory reason, linking, derived `In Progress` status, cancel blocked on active linked ticket).
  - Modified `Cycle App/Cycle App.Tests/Phase14CustomerPortalTests.cs` (isolated random appointment slot & unique `idempotencyKey` to eliminate repeat-run collision).
  - Created `docs/implementation-prompts/phase-1-website-launch/launch-03-api-contract-handoff.md` (API contract & Launch 04/05 handoff).
  - Modified `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md` (appended Section 7 `D11`–`D15`).
- **Isolated PostgreSQL 16 Rehearsal (`127.0.0.1:5445`):**
  - Baseline: `60|12|19` → `pg_dump -Fc`/`pg_restore` check: `60|12|19` → Apply: `63|13|19` → Duplicate guard: `PASS` (halted cleanly) → Rollback: `60|12|19` → Reapply: `63|13|19`.
  - Schema delta strictly additive; zero changes to `Appointments`, `DemoRequests`, `NotificationLogs`, inventory, or accounting tables.
- **Defects Resolved During Verification:**
  1. Replaced `IDbTransaction` with `NpgsqlTransaction` for `RollbackAsync` in `LinkServiceBookingEntitiesEndpoint`.
  2. Mapped PostgreSQL `TIME WITHOUT TIME ZONE` to `System.TimeOnly` (`"HH:mm:ss"`) in `ServiceBookingEndpoints.cs`.
  3. Scoped `QueryMultipleAsync` disposal before `WorkshopScopeHelper.UserHasServiceCenterAsync` in `GetServiceBookingByIdEndpoint` to eliminate `NpgsqlOperationInProgressException`.
  4. Fixed `Launch03ServiceBookingTests` synthetic seed (`CustomerProfiles` row for `403` check; `Tickets` required columns `ContactPhone`, `Description`, `CreatedBy` replacing non-existent `Issues`).
  5. Fixed `Phase14CustomerPortalTests` repeat-run appointment slot/idempotency collision.
- **Build & Regression Verification (`127.0.0.1:5446`, `63|13|19`):**
  - Release build (`Cycle App.Tests.csproj -c Release --no-restore`): **0 Warning(s), 0 Error(s)**.
  - Full xUnit Run 1: **169 / 169 PASS** (`47.3973s`, exit `0`).
  - Full xUnit Run 2 (consecutive repeat on same isolated DB): **169 / 169 PASS** (`45.8753s`, exit `0`).
  - Disposable PG16 cluster (`/tmp/pg16_l03_diag`) and temp logs stopped and removed (`CLEANUP_OK`).
- **Known Coverage / Deferred Items:** Dedicated isolated tests for `9999`/day counter overflow, `429` rate-limit exhaustion, and DB restart persistence were not separately automated beyond transaction/advisory-lock enforcement; `D07` notification mechanism remains pending client discussion; `D15` creation-date prefix convention pending owner confirmation; `D09` client photos pending; Launch 02 `/services` horizontal overflow (`2px` desktop/tablet, `13px` mobile) carried forward to Launch 05.
- **Gate Verdicts:** Additive migration design **GO** | Isolated PG16 rehearsal **GO** | Full guest persistence **GO** | Reference/idempotency **GO** | Staff list/detail/auth **GO** | Status/history/cancellation **GO** | Manual linking & effective ticket lifecycle **GO** | Existing contract compatibility **GO** | Full xUnit regressions **GO (169/169 ×2)** | Local backend readiness **GO** | React/Angular integration **PENDING Launch 04/05** | `D07` staff notification **PENDING CLIENT DISCUSSION** | Photography (`D09`) **PENDING CLIENT ASSETS** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero production/Neon access, zero real WhatsApp/SMS/email messages, zero React/Angular edits, zero notification tables/endpoints, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** for owner review of Launch 03 report and `D15` prefix confirmation before authorizing **Launch 04** (Angular SCMS booking queue & linking UI). Continue client discussion on `D07` before Launch 06.

---

### Execution Log — Phase 1 Launch 04: Angular SCMS Service Booking Management (2026-12-26 IST)

- **Task Name:** Launch 04 — Angular SCMS Service Booking Management (`/Users/shyamsv/Desktop/cycle`).
- **Source State:** Angular SCMS (`cycle`): `resetpassword` @ `fc90d0c` (Angular `21.2`, PrimeNG `21.1.9`, Tailwind `4.3.3`, Vitest `4.0.8`). `.NET 10` backend (`1108fac`), DB migrations, React (`freewheel-development`), and `bicycle-service` strictly untouched.
- **Decisions Recorded & Applied:** `D01`–`D06`, `D08`–`D20` including **`D15` clarification** (`FWF-YYYYMMDD-XXXX` uses IST creation date) and **`D16`–`D20`** in `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md` (Section 8 dated amendment `2026-12-26 IST`). **`D07` preserved as `PENDING CLIENT DISCUSSION`** (zero polling, SignalR, unread badges, or notification tables/APIs).
- **Files Created / Modified (Angular SCMS Only):**
  - Created `src/app/models/service-booking.models.ts` (typed DTOs matching Launch 03, `normalizeHistoryEntry` handling lowercase Dapper dynamic keys, IST calendar/time/timestamp formatters, `isValidUuid`, status severity mapping).
  - Created `src/app/services/service-booking.service.ts` (5-endpoint typed client via `AppConfigService.apiUrl` + `HttpParams`, bounded `pageSize=1` summary totals reusing active tab = `4` initial GETs, zero polling/localStorage PII/mutation auto-retry).
  - Created `src/app/pages/service-bookings/service-bookings-list.component.ts` (`Pending`-default queue, 6 summary cards with honest `—` / `Needs aggregate API` for derived `In Progress` & `Completed`, `<p-iconfield>` search, preferred date range, lazy server pagination).
  - Created `src/app/pages/service-bookings/service-booking-detail.component.ts` (dedicated page `/service-bookings/:id`, full contact/service/schedule cards, copy-phone action, normalized immutable history, manual Confirm/Cancel dialogs w/ mandatory nonblank `<= 500` reason & `expectedRowVersion` + `409` handling, explicit verified customer/bicycle/ticket/optional appointment linking, Admin-only deep links matching route guards).
  - Created `src/app/services/service-booking.service.spec.ts` (7 Vitest specs covering guards, paging/filter encoding, bounded summary counts, lowercase Dapper history normalization, mutations, IST formatting, UUID validation).
  - Modified `src/app/app.routes.ts` (added `/service-bookings` and `/service-bookings/:id` under `AppLayout` protected by `workshopManagerGuard`; commented mock `/appointments` left untouched).
  - Modified `src/app/layout/component/app.topbar.ts` (added **Service Bookings** under **Operations** for `Admin` and `Manager` via `canAccessWorkshopOperations()`, hidden from pure Technicians; desktop menubar, mobile drawer & search).
  - Modified `src/app/pages/customers/customers-list.component.ts`, `src/app/pages/bicycles/bicycles-list.component.ts`, `src/app/pages/services-mgmt/service-form.component.ts` (minimal optional `openCreate=1`, `customerId`, validated UUID `returnBookingId` return links with zero raw PII in URLs; existing flows 100% preserved).
- **Contract & Backend Gaps Identified (No Backend Edits Made):**
  1. `GET /api/service-bookings` filters on stored status only (`Pending` | `Confirmed` | `Cancelled`); global `In Progress` / `Completed` counts and filters require a separately approved backend aggregate endpoint.
  2. Zero staff `/api/appointments` creation endpoint exists; optional appointment linking accepts an existing valid UUID only.
  3. `GET /api/tickets/{id}` and SCMS `/customers/:id`, `/bicycles/:id` routes are Admin-only; Manager booking detail hides those deep links cleanly to avoid redirect/403 loops.
  4. `GET /api/service-bookings/{id}` returns Dapper dynamic `history` with lowercase keys (`eventtype`, `oldstatus`, `newstatus`, `actorrole`, `createdat`); normalized cleanly in Angular.
- **Isolated Verification Results:**
  - **Environment:** Disposable PG16 (`127.0.0.1:5447`, `cycle_maintenance_test`, `63|13|19` with all 13 `R631` migrations incl. `20261226_01_R631_ServiceBookingRequests.sql`), local `.NET 10` API (`127.0.0.1:5294`, `WhatsApp__Enabled=false`), local Angular static copy (`/tmp/l04_scms_serve` on `127.0.0.1:4294`; repo `public/config.json` untouched).
  - **Vitest (Note: Node `v26.15.0` requires `NODE_OPTIONS=--no-experimental-webstorage` for jsdom `localStorage`):** baseline `23/23` files (`117/117` tests) → final **`24/24` files (`124/124` tests, `4.65s`, exit `0`)**.
  - **Production Build:** `npm run build` **PASS** (exit `0`, zero errors, zero new warnings; pre-existing `NG8102`/`NG8107` warnings untouched).
  - **API E2E Script:** **PASS (`API_E2E_ALL_PASS`)** — seeded 4 bookings via `POST /api/service-bookings`, verified `401`/`403`/`404` RBAC/IDOR, `409` stale `RowVersion`, active-ticket cancel block (`409`), blank reason (`400`), `Confirmed -> In Progress` derivation, exact counts (`Pending=2`, `Confirmed=1`, `Cancelled=1`, `All=4`), and 5 lowercase `history` entries.
  - **Playwright Live Browser Verification (Chromium headless, 1440×900 / 768×1024 / 390×844):** **18/18 PASS**, **`4` GET requests** on initial overview load, **`0` `NG0100`**, **`0` console/page errors**, **`0` failed local API calls**, **`0px` horizontal overflow** on all 6 viewport checks. (Pre-existing PostHog telemetry contacted `us-assets.i.posthog.com` / `us.i.posthog.com`; zero Render/Neon/production API traffic.)
  - **Visual Defects Caught & Fixed During Verification:** (1) `<p-iconfield>` search icon padding, (2) `onLazyLoad` double-fetch race that cancelled initial summary counts request, (3) `whitespace-nowrap` on mobile reference badge.
  - **Screenshots Captured:** `scratch/launch04_shots/` (`list-desktop-1440.png`, `list-tablet-768.png`, `list-mobile-390.png`, `detail-linked-desktop-1440.png`, `detail-linked-tablet-768.png`, `detail-linked-mobile-390.png`).
  - **Note on Chrome DevTools MCP:** Timed out waiting for Chrome remote-debugging approval; executed full live browser verification via local Playwright headless Chromium (`chromium_headless_shell-1260`) instead.
- **Gate Verdicts:** Route/nav/security **GO** | Status count accuracy **CONDITIONAL GO** (exact stored counts `Pending`/`Confirmed`/`Cancelled`/`All`; `In Progress`/`Completed` honestly unavailable pending backend aggregate API) | Paginated list **GO** | Detail/history **GO** | Manual confirmation/cancellation **GO** | Existing customer/bicycle nav & linking **GO** | Existing ticket intake/link/effective status **GO** | Design preservation **GO** | Isolated real-backend integration **GO** | Angular regression/build **GO (124/124)** | Roadmap/decisions **GO** | Public React integration **PENDING Launch 05** | Staff notification (`D07`) **PENDING CLIENT DISCUSSION** | Photography (`D09`) **PENDING CLIENT ASSETS** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero `.NET`/migration/DB/React/`bicycle-service` edits, zero Neon/production access, zero real messages, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** for owner review before authorizing **Launch 05** (React booking form integration with `POST /api/service-bookings`). Decide whether to add an optional backend aggregate status-count endpoint and continue client discussion on `D07` before Launch 06.

---

### Execution Log — Phase 1 Launch 05: React Service Booking Integration (2026-12-26 IST)

- **Task Name:** Launch 05 — React Service Booking Integration (`/Users/shyamsv/Downloads/rtyui/freewheel-development/freewheel-frontend-demo`).
- **Source State:** React (`freewheel-development`): `main` @ `61ef621`. Angular SCMS (`cycle`, `resetpassword` @ `fc90d0c`), `bicycle-service`, `.NET 10` backend (`feature/phase-03-canonical-backend` @ `1108fac`), and DB migrations strictly untouched.
- **Approved Decisions Applied:** `D01`–`D20`. **`D07` (staff notification mechanism) remains `PENDING CLIENT DISCUSSION`** — zero notification APIs, polling, SignalR, unread indicators, or outbound WhatsApp/SMS/email implemented. `D09` approved workshop photos remain **pending client assets**.
- **Files Modified (React Only):**
  - Modified `src/components/services/services.css` (minimal targeted horizontal overflow fix: `min-width: 0` on `.svc-hero-copy`, `.svc-hero-media`, `.svc-catalogue-copy`, `.svc-catalogue-media`, `.svc-category-content`; `overflow-x: clip` scoped to `.svc-hero` for GSAP `x: 40` slide-in; `clamp(24px, 3.8vw, 56px)` + `overflow-wrap: break-word` on `.svc-catalogue-copy h2`; zero global `html`/`body` overflow masking or redesign).
  - Modified `src/services/apiClient.js` (parsed Launch 03 FastEndpoints `error.message`/`error.code`/`error.details` and preserved `Retry-After` header).
  - Modified `src/services/appointmentService.js` (wired anonymous `POST /api/service-bookings` with explicit `Idempotency-Key` header, strict 10-field DTO allowlist, CSPRNG `generateIdempotencyKey()`, `Asia/Kolkata` `getIstNowParts()`/`isFutureIstDateTime()`, `normalizeGuestPhone()`, strict `parseBookingReceipt()` validator; zero fallback to legacy `/api/demo-requests`).
  - Modified `src/pages/Appointment.jsx` (replaced interim disabled preview with functional guest booking flow, in-memory idempotency state machine `editing -> submitting -> success | rejected | uncertain | conflict`, `beforeunload` warning while in-flight/uncertain, copy-reference receipt showing real server `FWF-YYYYMMDD-XXXX` and `Status: Pending`, zero PII in browser storage/receipt/URL, zero auto-opened WhatsApp popup).
  - Modified `src/styles/client-portal.css` (added 5-line `.fw-portal-error-text` style rule).
- **Isolated 4-Tier Verification Stack:**
  - Disposable PG16 (`127.0.0.1:5448`, `cycle_maintenance_test`, `63|13|19` with all 13 `R631` migrations), local `.NET 10` API (`127.0.0.1:5295`, `WhatsApp__Enabled=false`, CORS allowing `http://127.0.0.1:4395` & `http://127.0.0.1:4295`), isolated React build (`/tmp/l05_react_dist` on `127.0.0.1:4395`), isolated Angular SCMS copy (`/tmp/l05_scms_serve` on `127.0.0.1:4295`).
  - Third-party hosts (`fonts.googleapis.com`, `us-assets.i.posthog.com`, `us.i.posthog.com`) blocked at Playwright network boundary.
- **Verification Results:**
  - **React Vite Build:** `npm run build` **PASS** (`350ms`); isolated E2E build **PASS** (`169ms`).
  - **Direct CORS Preflight:** `OPTIONS /api/service-bookings` → **`204`**, `Access-Control-Allow-Origin: http://127.0.0.1:4395`, `Access-Control-Allow-Headers: content-type,idempotency-key`.
  - **`/services` Horizontal Overflow:** baseline `390px` was **`+66px`** (`456/390`, `.svc-catalogue-copy h2`) → after fix **`0px` across all 4 tested viewports** (`1440: 0px`, `768: 0px`, `390: 0px`, `320: 0px`).
  - **Playwright Cross-Stack E2E:** all deferred routes redirect to `/` even with fake session token; `?service=brake` → `srv-04`; `17` packages; past IST rejected client-side; full submission **`201`** (`FWF-20261226-0001`); minimal submission **`201`** (`FWF-20261226-0002`); simulated dropped response after real server commit triggered `uncertain` recovery state and same-key retry returned **`200`** (`FWF-20261226-0003`, identical `Idempotency-Key`); zero booking PII in `localStorage`/`sessionStorage`; `0` calls to `/api/demo-requests`; Angular SCMS `/service-bookings` showed all 3 bookings (`Pending=3`).
  - **PostgreSQL Read-Only Verification:** `BOOKINGS=3 HISTORY=3 CUSTOMERS=0 CYCLES=0 TICKETS=0 APPTS=0`; `NULL` optional fields verified on `FWF-20261226-0002`; altered-payload same-key conflict test → `201` then **`409`**.
  - **Screenshots Captured:** `scratch/launch05_shots/` (`services-after-1440.png`, `services-after-390.png`, `react-receipt-1440.png`, `scms-after-react-bookings-1440.png`).
- **Known Limitations & Carried-Forward Items:** In-memory idempotency attempt state does not survive a full browser refresh (intentional to avoid persisting guest PII in browser storage); `D07` notification mechanism pending client discussion; Launch 04 derived `In Progress`/`Completed` aggregate count gap carried forward; Manager Admin-only deep-link restrictions unchanged; `D09` client photos pending; `9999`/day counter overflow, `429` exhaustion, and DB restart persistence carried to Launch 07.
- **Gate Verdicts:** Route/CTA/17-package mapping **GO** | Full guest booking & persistence **GO** | Exact IST time & optionality **GO** | Idempotency/recovery & pending receipt **GO** | Real SCMS visibility/auth **GO** | Local CORS/config compatibility **GO** | Services overflow & visual preservation **GO** | Local React build & cross-stack verification **GO** | Roadmap maintenance **GO** | Photo slots **GO** / actual photos **PENDING CLIENT ASSETS (`D09`)** | Staff notification (`D07`) **PENDING CLIENT DISCUSSION** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero `.NET`/Angular/`bicycle-service`/DB/migration edits, zero Neon/production access, zero real messages, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** before **Launch 06**. Obtain client decision on **`D07`** (staff notification mechanism) and owner approval before implementing Launch 06 notifications and manual WhatsApp/phone contact action.

---

### Execution Log — Phase 1 Launch 06: Booking Notifications & WhatsApp Confirmation (2026-12-27 IST)

- **Task Name:** Launch 06 — Post-Commit SignalR Notifications, Customer WhatsApp Handoff & Manual Staff Contact Actions.
- **Source State:** Backend (`Cycle-maintenance-Application`): `feature/phase-03-canonical-backend` @ `1108fac`; Angular SCMS (`cycle`): `resetpassword` @ `fc90d0c`; React (`freewheel-development`): `main` @ `61ef621`. Zero DB schema changes or migrations (`63|13|19`).
- **Decisions Recorded & Applied:** Appended **`D07` APPROVED amendment** (dated `2026-12-27 IST`) to `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md` (Section 9). Preserves `D01`–`D06` and `D08`–`D20` unchanged; former pending `D07` history retained.
- **Files Created / Modified:**
  - **Backend (`.NET 10`):** Created `Features/ServiceBookings/WorkshopNotificationsHub.cs` (`IServiceBookingLiveNotifier`, `SignalRServiceBookingLiveNotifier`, `WorkshopNotificationsHub` with mutually exclusive `center:{id}:mgmt` / `center:{id}:staff` groups & zero client-callable methods); edited `ServiceBookingEndpoints.cs` (post-commit notify strictly on new `201` branch); edited `Program.cs` (`AddSignalR`, `WorkshopStaffNotifications` policy, exact-path `access_token` extraction, `AllowCredentials()` on explicit origins, `MapHub("/hubs/workshop-notifications")`); created `Launch06SignalRNotificationTests.cs`.
  - **Angular SCMS (`@microsoft/signalr` added):** Created `src/app/services/workshop-notifications.service.ts` (live-only session memory cap `20`, dedupe `100`, sound default `false`, bounded reconnect) & `workshop-notifications.service.spec.ts`; edited `app.layout.ts` (auth-scoped lifecycle), `app.topbar.ts` (bell, session badge, connection dot, mute toggle, Clear, role-safe links), `service-booking-detail.component.ts` (manual `Call Customer` `tel:` & `WhatsApp Customer` `wa.me/` links).
  - **React Public Website:** Edited `src/services/appointmentService.js` (`getConfiguredWorkshopWhatsAppDigits`, `formatWhatsAppIstDateTime`, privacy-minimal `buildWorkshopWhatsAppUrl` omitting guest PII); edited `src/pages/Appointment.jsx` (single post-verified-receipt `window.open` attempt, explicit `Open WhatsApp` fallback link, safe unavailable notice when `VITE_WORKSHOP_WHATSAPP_NUMBER` unset).
- **Verification Results:**
  - **`.NET 10` Release Build & Full xUnit Suite (`127.0.0.1:5449`, `63|13|19`):** Build **`0 Warning(s), 0 Error(s)`**; **`171 / 171 PASS`** (`51s`, exit `0`), including `Launch06SignalRNotificationTests` (once on `201`, zero on `200`/`409`/`400`/`PATCH`, unauth `401`, customer `401/403`, Admin negotiate `200`, durable DB row when publish fails).
  - **Angular Vitest & Build:** **`25 / 25` files (`126 / 126` tests, `6.42s`, exit `0`)**; `npm run build` **PASS** (exit `0`, zero new warnings).
  - **React Builds:** default `npm run build` **PASS** (`428ms`); isolated E2E build w/ synthetic `VITE_WORKSHOP_WHATSAPP_NUMBER=919000009999` **PASS** (`259ms`).
  - **4-Tier Live Playwright E2E (4 simultaneous real SignalR SCMS browser contexts + React):** `reactSubmitStatus=201` (`FWF-20261227-0001`), `whatsAppAttemptedOnce=true`, business target verified, zero guest PII in WhatsApp URL, fallback href matches, `observedDeliveryWindowMs=1831`; **`Admin: 1 new`** (sees ref & `Open →` link), **`Manager MAIN: 1 new`**, **`Manager SECONDARY: 0 new`** (cross-center isolation), **`Technician: 1 new`** (generic only, no ref/link), manual `tel:+919840887766` & `wa.me/919840887766` verified, reload resets bell to **`0 new`**, **`0` JS/`NG0100` errors**. External hosts (`us-assets.i.posthog.com`, `us.i.posthog.com`, `fonts.googleapis.com`) blocked at network boundary.
  - **Screenshots Captured:** `scratch/launch06_shots/` (`react-whatsapp-receipt-1440.png`, `scms-bell-admin-1440.png`, `scms-detail-contact-1440.png`).
- **Accepted Limitations & Carried-Forward Items:** Live-only best-effort delivery (offline/closed tabs miss alerts; no outbox/replay), single-instance in-memory SignalR groups (scale-out requires backplane/sticky-session plan), popup blockers may require manual `Open WhatsApp` click, real WhatsApp send/call NOT tested/NOT authorized, `D09` client photos pending, Launch 04 `In Progress`/`Completed` aggregate count gap, and Launch 03 edge tests (`9999`/day counter overflow, `429` exhaustion, DB restart persistence) carried to Launch 07.
- **Gate Verdicts:** Post-commit ordering **GO** | Replay/duplicate prevention **GO** | SignalR transport/auth/isolation **GO** | Live bell/toast/sound UX **GO** | React WhatsApp handoff & fallback **GO (link only; real send NOT AUTHORIZED)** | Staff manual contact controls **GO (link only; real call/msg NOT AUTHORIZED)** | Contracts/schema/design/E2E **GO** | Roadmap & `D07` amendment **GO** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero DB migrations, zero Neon/production access, zero real messages/calls, zero Meta Cloud API activation, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** before **Launch 07** (end-to-end testing & client UAT). Obtain owner approval before proceeding.

---

### Execution Log — Phase 1 Launch 07: E2E Testing, Summary Endpoint & Client UAT Prep (2026-12-27 IST)

- **Task Name:** Launch 07 — Effective-Status Summary/Filter Enhancement, Edge & Recovery Verification, Client UAT Checklist & Release Readiness Package.
- **Source State:** Backend (`Cycle-maintenance-Application`): `feature/phase-03-canonical-backend` @ `1108fac`; Angular SCMS (`cycle`): `resetpassword` @ `fc90d0c`; React (`freewheel-development`): `main` @ `61ef621`. Zero DB migrations or schema changes (`63|13|19`).
- **Decisions Recorded:** Appended Section 10 dated amendment (`2026-12-27 IST`) to `docs/implementation-prompts/phase-1-website-launch/PHASE-1-LAUNCH-DECISIONS.md` (`GET /api/service-bookings/summary`, compatible `effectiveStatus` filter, continued fallback testing while `D09` photos pending).
- **Files Created / Modified:**
  - **Backend (`.NET 10`):** Edited `ServiceBookingCatalog.cs` (shared `EffectiveStatusSqlExpr`, `EffectiveStatuses`, `TryResolveEffectiveStatus`), `ServiceBookingEndpoints.cs` (`GET /api/service-bookings/summary`, `effectiveStatus` filter preserving legacy `status`, `400` on invalid/ambiguous combos); created `Launch07SummaryAndEdgeTests.cs`.
  - **Angular SCMS:** Edited `service-booking.models.ts`, `service-booking.service.ts` (`getSummary()`), `service-bookings-list.component.ts` (all 6 live mutually exclusive effective-status cards, zero `"Needs aggregate API"` placeholders, `effectiveStatus` filter pills), `service-booking.service.spec.ts`.
  - **Docs Created:** `docs/implementation-prompts/phase-1-website-launch/launch-07-client-uat-checklist.md` (`UAT-01`–`UAT-16`, blank client sign-off) & `launch-07-release-readiness-report.md` (Launch 08 handoff, redacted keys, rollback warnings).
- **Verification Results (`127.0.0.1:5450`, `63|13|19`):**
  - **`.NET 10` Release Build & Full xUnit (×2 consecutive runs):** Build **`0 Warning(s), 0 Error(s)`**; Run 1 **`173 / 173 PASS`** (`48.20s`, exit `0`), Run 2 **`173 / 173 PASS`** (`46.62s`, exit `0`).
  - **Daily Counter `9999` Exhaustion & Rollover:** `FWF-...-9999` created (`201`), `10000` rejected safely (`503`), replay of `9999` returned `200`, next IST day rolled over to `0001`.
  - **Real HTTP `429` Rate-Limit Exhaustion (`InquiryPolicy`):** `[201×10, 429]` verified live on `127.0.0.1:5297`.
  - **PG16 Restart Persistence:** Stopped & restarted disposable PG16 `5450`; `/health/ready` recovered to `200` and `/api/service-bookings/summary` matched identically (`total=88`: `52+16+10+4+6=88`).
  - **Angular Vitest & Build:** **`25 / 25` files (`127 / 127` tests, `5.52s`, exit `0`)**; `npm run build` **exit `0`**, zero new warnings.
  - **Playwright Live Summary Verification:** **`initialGetCount=2`** (`GET /summary` + `GET ?effectiveStatus=Pending`), clicking `In Progress`/`Completed` fires **1 list GET** only (summary reused), `0px` mobile overflow, `0` JS/`NG0100` errors. Screenshots: `scratch/launch07_shots/` (`scms-l07-summary-1440.png`, `scms-l07-summary-390.png`).
- **Gate Verdicts:** Summary/filter **GO** | Backend migration/edge/regression **GO (`173/173` ×2)** | 4-tier booking & PG16 restart **GO** | SignalR security **CONDITIONAL GO** (connect-time auth verified; mid-connection DB revocation re-check not implemented) | WhatsApp/call handoff **GO (link only)** | Visual/fallbacks **GO** (`D09` photos pending) | Client UAT **PENDING CLIENT SIGN-OFF** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero DB migrations, zero Neon/production access, zero real messages/calls, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** before **Launch 08**. Complete client UAT sign-off (`launch-07-client-uat-checklist.md`), supply approved workshop photos (`D09`) and `VITE_WORKSHOP_WHATSAPP_NUMBER`, and obtain explicit owner approval before Launch 08 production operations.

---

### Execution Log — Phase 1 Launch 07.1: Active SignalR Security Gap Closure & Final Regression (2026-12-27 IST)

- **Task Name:** Launch 07.1 — Active SignalR Authorization Remediation & Final Regression.
- **Source State:** Backend (`Cycle-maintenance-Application`): `feature/phase-03-canonical-backend` @ `1108fac`; Angular SCMS (`cycle`): `resetpassword` @ `fc90d0c` (unchanged); React (`freewheel-development`): `main` @ `61ef621` (unchanged). Zero DB migrations (`63|13|19`).
- **Files Created / Modified (Backend + Docs Only):**
  - Modified `Cycle App/Cycle App/Features/ServiceBookings/WorkshopNotificationsHub.cs` (added thread-safe in-process `WorkshopConnectionRegistry`, per-connection minimal metadata, batched dispatch-time canonical DB revalidation for `ServiceCenters.IsActive`/`Users.IsActive`/`DeletedAt`/`TokenVersion`/exact `SetEquals(dbRoles, jwtRoles)`/`UserServiceCenters`, `ExpiresAtUtc <= nowUtc` pruning, `Clients.Clients(ids)` mutually exclusive dispatch, fail-closed error handling, zero static group broadcasts).
  - Modified `Cycle App/Cycle App/Program.cs` (registered `WorkshopConnectionRegistry` singleton, set `CloseOnAuthenticationExpiration = true` on `MapHub("/hubs/workshop-notifications")`).
  - Created `Cycle App/Cycle App.Tests/Launch071ActiveSignalRSecurityTests.cs`.
  - Created `docs/implementation-prompts/phase-1-website-launch/launch-07.1-security-and-regression-report.md`; updated `launch-07-release-readiness-report.md` SignalR gate to **GO**.
- **Verification Results (`127.0.0.1:5451`, `63|13|19`):**
  - **`.NET 10` Release Build:** **`0 Warning(s), 0 Error(s)`** (`2.11s`).
  - **Full `.NET 10` xUnit Suite (×2 consecutive runs):** Run 1 **`174 / 174 PASS`**, Run 2 **`174 / 174 PASS`** (`RUN1_EXIT=0`, `RUN2_EXIT=0`).
  - **Live 7-Client Real WebSocket Proof (`@microsoft/signalr` on `127.0.0.1:5298`):** Before revocation `FWF-20261227-0001`: `admin=1, deact=1, revoke=1, demote=1, center=1, tech=1 (no ref/id), other=0`. After live PG16 revocation on SAME open connections `FWF-20261227-0002`: `admin=1, tech=1, deact=0, revoke=0, demote=0, center=0, other=0`. Replay `200` → `0` extra events. Revoked reconnect denied.
- **Gate Verdicts:** Active deactivation/`TokenVersion`/JWT expiry/role/center/multi-tab/fail-closed SignalR **GO** | Full `.NET` xUnit **GO (`174/174` ×2)** | Photography (`D09`) **PENDING CLIENT ASSETS** | Client UAT **PENDING CLIENT SIGN-OFF** | Manual WhatsApp/phone **GO (link only)** | Production release **NO-GO / NOT AUTHORIZED**.
- **Safety Boundaries:** Zero DB migrations, zero Neon/production access, zero real messages/calls, zero Git commits/pushes/deployments.
- **Next Recommended Action:** **STOP** before **Launch 08**. Complete client UAT sign-off, supply `D09` photos and `VITE_WORKSHOP_WHATSAPP_NUMBER`, and obtain explicit owner authorization before any Launch 08 production operations.


---

### Execution Log — Phase 1 Gate B/C/D: Service Booking Email Outbox (Resend HTTPS) & Consented WhatsApp Handoff (2026-12-31 IST)

- **Authoritative Backend Target:** `Cycle-maintenance-Application` (`origin: https://github.com/Anand2301/Cycle-maintenance-Application.git` @ `e97573c`). `CycleMaintenance.Phase1.Api` and its client delivery ZIP were **not modified**.
- **Additive Migration Created (Local Rehearsal Only — NOT Applied to Neon):**
  - Forward: `Cycle App/Cycle App/Data/Migrations/20261231_01_R631_ServiceBookingNotificationOutbox.sql` (`SHA-256: df1f6b6a9abdeea9ec0ba2ed28ccf15d1703d7622112ab445e7f17ef4e4c797d`)
  - Rollback: `Cycle App/Cycle App/Data/Migrations/20261231_01_R631_ServiceBookingNotificationOutbox_Rollback.sql`
  - Rehearsal (isolated PG16 `127.0.0.1:5456`): **`63|13|19` → forward `64|14|19` → rollback `63|13|19` → reapply `64|14|19`**.
- **Backend Files Created / Modified:**
  - `Features/ServiceBookings/ServiceBookingEmailSettings.cs` (`BookingEmailSettings` + `ResendBookingEmailTransport` using `https://api.resend.com/emails`, Bearer auth, `Idempotency-Key: service-booking-email/{OutboxId}`, `Retry-After`, sanitized error classification, zero PII/secret logging).
  - `Features/ServiceBookings/ServiceBookingEmailTemplateBuilder.cs` (HTML + plain-text email, `WebUtility.HtmlEncode`, `BicycleModel`, persisted `ServicePackageName` snapshot, Tamil/Unicode & multiline preservation, optional-field omission, SCMS link).
  - `Features/ServiceBookings/ServiceBookingEmailDispatcher.cs` (`ServiceBookingNotificationOutboxRepository` with `FOR UPDATE SKIP LOCKED` + lease recovery + `ProcessingToken` fencing + backoff `30s/2m/10m/30m`, and `ServiceBookingEmailDispatcher` `BackgroundService`).
  - `Features/ServiceBookings/ServiceBookingEndpoints.cs` (atomic outbox insert inside booking tx; zero changes to `{ bookingReference, status, message }` contract; existing SignalR dispatch preserved).
  - `Program.cs` (DI wiring & safe conditional validation; existing SMTP `EmailService` untouched).
  - `Cycle App/render.yaml.example` (placeholder `BookingEmail__*` env vars; zero real secrets/emails).
  - `Cycle App.Tests/ServiceBookingNotificationOutboxTests.cs`.
- **React Files Modified (`freewheel-development/freewheel-frontend-demo/`):**
  - `src/services/appointmentService.js` (extended `buildWorkshopWhatsAppUrl()` with consent-gated full vs privacy-minimal message, `BicycleModel`, Tamil/Unicode/multiline, single `encodeURIComponent`, validated `https://wa.me/` host).
  - `src/pages/Appointment.jsx` (optional unchecked WhatsApp PII consent checkbox, frozen consent snapshot, detached synchronous `about:blank` tab reservation with `opener = null` + cleanup on failure + manual fallback button).
- **Verification Results:**
  - **Backend Release Build:** `0 Warning(s), 0 Error(s)`.
  - **Targeted xUnit Suite (`ServiceBookingNotificationOutboxTests`, `Launch03ServiceBookingTests`, `Launch071ActiveSignalRSecurityTests` vs PG16 `64|14|19`):** **`7 / 7 PASS`** (`711 ms`).
  - **React Production Build (`npm run build`):** **PASS** (`478 ms`, `0` errors).
  - **React WhatsApp URL Logic Check:** **`REACT_WHATSAPP_UNIT_CHECKS=PASS`**.
- **Gate Verdicts:** Gate B Implementation **GO** | Gate C Local Verification **GO** *(targeted suite + rehearsal; full 178-test suite & browser E2E not run in this pass)* | Gate D Production Readiness **GO (Manual Runbook Prepared)** | Production Deployment **NOT EXECUTED**.
- **Safety Boundaries:** Zero Neon/production access, zero production migrations, zero real emails/WhatsApp sends, zero Git commits/pushes/deployments, `CycleMaintenance.Phase1.Api` untouched.


---

### Execution Log — Phase 1 Gate C.1: Mandatory Regression & Final Local Release Certification (2026-12-31 IST)

- **Migration SHA-256 Confirmed:** `20261231_01_R631_ServiceBookingNotificationOutbox.sql` = `df1f6b6a9abdeea9ec0ba2ed28ccf15d1703d7622112ab445e7f17ef4e4c797d` (**exact match**; PG16 baseline **`64 | 14 | 19`**).
- **Local Git Remotes Verified:** `feature/phase-03-canonical-backend` @ `e97573c` → `origin https://github.com/Anand2301/Cycle-maintenance-Application.git` *(exact Render-connected repo/fork cannot be confirmed without accessing Render production — manual deployment prerequisite)*.
- **Full Backend xUnit Suite (vs live PG16 `64|14|19`):** **`178 / 178 PASS`** (`48 s`, `0` failed, `0` skipped), Release build `0 Warning(s), 0 Error(s)`.
- **Angular SCMS Regression:** Vitest **`25 / 25` files, `127 / 127` tests PASS** (`7.04 s`) + production build **PASS** (`6.888 s`).
- **React Production Build:** **PASS** (`418 ms`). *(No `vitest`/`jest` test script exists in `package.json`; WhatsApp URL logic verified via Node check.)*
- **Live Atomic Booking, Latency & Privacy Measurement (`127.0.0.1:5321` vs PG16 `5458`):** `POST /api/service-bookings` → **`201` in `88.5 ms`**, replay → **`200` in `8.0 ms`**, conflict → **`409` in `6.4 ms`**, `DB_COUNTS=bookings=1|history=1|outbox=1|status=Pending`, **`PII_IN_API_LOG=0`**.
- **Mock Resend Transport:** Verified via `StubHandler` unit tests in `ServiceBookingNotificationOutboxTests` (`200` ID extraction, Bearer auth, `Idempotency-Key`, `429` + `Retry-After`, `422` permanent, HTML escaping, Tamil/Unicode, optional omission).
- **Not Executed / External Prerequisites:** Dedicated React automated test runner (`package.json` has none), full multi-app live Playwright browser E2E intercepting `wa.me` + local HTTP mock Resend daemon, Resend domain/sender verification & API key provisioning, and confirming exact Render-connected Git repo/fork.
- **Safety Boundaries:** Zero Neon/production access, zero production migrations, zero real emails/WhatsApp sends, zero Git commits/pushes/deployments, `CycleMaintenance.Phase1.Api` untouched.


---

### Execution Log — Final Launch Closure Smoke Test (2026-12-31 IST)

- **Focused Live Browser E2E (`http://127.0.0.1:4179/appointment` → `.NET 10` `5325` → PG16 `64|14|19`):**
  - `#appt-wa-consent` unchecked by default: **PASS**
  - Synthetic booking (`Karthik Test`, `9876543210`, `Trek Marlin 7`, `Rear brake squeak`) → `FWF-20261231-0001` (`Pending`), **1 booking / 1 history / 1 `Pending` outbox row**: **PASS**
  - Full consented WhatsApp fallback URL (`https://wa.me/918122562803?text=...`) verified with ref, name, model & notes: **PASS**
  - Detached new-tab reservation opened cleanly (no message sent): **PASS**
  - `1440×900` & `390×844` visual screenshots captured cleanly (`390×844` visual PASS; JS eval skipped due to prompt timeout): **PASS (Visual)**
- **Verdict:** **GO for Owner Manual Deployment** (Resend provisioning + Neon migration + Render repo confirm + Netlify env vars).
- **Safety Boundaries:** Zero production access, zero real emails/WhatsApp sends, zero commits/pushes/deployments, `CycleMaintenance.Phase1.Api` untouched. All temporary processes & PG16 cleaned up.


---

### Bug Fix Log — Production Service Booking Email Dapper Materialization (2026-12-31 IST)

- **Root Cause:** Positional record `ServiceBookingEmailRecord` declared `DateTimeOffset CreatedAt` and `TimeSpan PreferredTime`, while Npgsql 10 returns `DateTime` (UTC) for `TIMESTAMPTZ` and `TimeOnly` for `TIME WITHOUT TIME ZONE`. Dapper threw `InvalidOperationException` in `LoadBookingSnapshotAsync()` before Resend was contacted.
- **Fix Applied (`Cycle-maintenance-Application` only; `CycleMaintenance.Phase1.Api` untouched):**
  - `Features/ServiceBookings/ServiceBookingEmailTemplateBuilder.cs`: changed `CreatedAt` → `DateTime` (explicitly converted to UTC → IST) and `PreferredTime` → `TimeOnly`.
  - `Features/ServiceBookings/ServiceBookingEmailDispatcher.cs`: wrapped each claimed item in a per-notification `try/catch` that calls `RecordFailureAsync(...)` with sanitized exception type (zero PII logged) so unexpected exceptions cannot strand rows in `Processing`.
  - `Cycle App.Tests/ServiceBookingNotificationOutboxTests.cs`: added `Dispatcher_MaterializesPersistedBooking_FullAndNullable_AndDispatchesViaMockResend` covering real Dapper/Npgsql materialization (full Tamil/Unicode + nullable fields), mock Resend dispatch, `Sent` status, and zero duplicates on second poll.
- **Verification:** Release build **`0 Warning(s), 0 Error(s)`** | Full backend xUnit suite vs PG16 `64|14|19`: **`179 / 179 PASS`** (`50 s`).
- **Safety:** Zero schema changes/migrations, zero React/Angular changes, zero production DB access, zero commits/pushes/deployments, zero manual resets performed.
