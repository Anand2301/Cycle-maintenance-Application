# Neon R631 Production Migration Execution — 01–04

## 1. Explicit approval and scope

By submitting this prompt I approve the controlled execution of the four previously rehearsed migrations against the existing Neon production database, only after every preflight and backup gate below passes. This approval does not authorize unrelated schema changes, user deletion, password changes, or additional migrations.

Use the existing Antigravity workspace and Git branch. Read `implementation-prompts/IMPLEMENTATION-ROADMAP.md`, the approved API specification, migration readiness report and `neon-r631-isolated-migration-dry-run-01-04-report.md` before work. Save this prompt under the existing `implementation-prompts/` directory.

## 2. Verify target and baseline

- Project: `cycle-maintenance-dev` (`cool-waterfall-29086461`), region `aws-us-east-2`.
- Production branch: `production`, `br-crimson-heart-bd1eo6we`.
- Database: `cycle-maintenance`, schema `public`.
- Rehearsal branch: `dryrun-r631-migrations-01-04`, `br-restless-glade-bd7gf59l` (retain unchanged).
- Independently verify endpoint-to-branch mapping using Neon metadata and database identity using SQL. Do not rely on hostname similarity. Never print credentials or connection strings.
- Run `R631_01_PreMigration_Check.sql` read-only. Compare schema, migration tracking, constraints, operational row counts and Admin preservation checks against the rehearsal baseline: 44 tables, 3 views, 91 FKs, 149 indexes, 47 enabled triggers, 89 functions, one user, one non-deleted Admin, zero tickets.
- Stop on unexplained drift, partial migrations, conflicting objects, unexpected data changes, missing privileges or inability to verify the target. Rehearse again if the baseline materially differs.

## 3. Maintenance and recovery gates

Confirm an authorized maintenance window and stop application traffic, background jobs and concurrent writers before capturing the final baseline and backups. Keep writers stopped until validation succeeds. If quiescence cannot be verified, stop.

Create and verify a pre-migration Neon recovery branch/snapshot at a recorded timestamp and recovery point; confirm restore availability and retention. Create a securely stored custom-format `pg_dump` of the production database using compatible PostgreSQL tools and a verified direct connection. Check command exit status, nonempty archive, SHA-256 and `pg_restore --list`; rehearse restoration to a separate disposable target and verify critical schema and data. Do not restore over production. Protect backup contents and credentials; do not commit backups. Record recovery branch ID, timestamp, archive path and checksum without secrets. Stop if any recovery gate fails.

## 4. Approved migration sequence

Locate existing approved files and independently calculate SHA-256. Require exact matches:

| Migration | SHA-256 |
|---|---|
| `20261214_01_R631_CreateSchemaVersions.sql` | `63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33` |
| `20261214_02_R631_TicketsCompletionAndLock.sql` | `cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130` |
| `20261214_03_R631_CreateServiceHistory.sql` | `1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4` |
| `20261214_04_R631_UsersTokenVersion.sql` | `e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df` |

Execute strictly 01 → 02 → 03 → 04 using the same verified execution mechanism as the successful isolated rehearsal. Use `ON_ERROR_STOP=1`, inject the exact `migration.checksum` in the required transaction scope, preserve script transaction boundaries, and verify each committed migration and tracking record before continuing. Reconfirm target before writes. Do not edit scripts or bypass guards. Stop on any failure; do not blindly rerun or automatically execute destructive rollback. Record committed versus uncommitted state and retain maintenance mode pending recovery decision.

## 5. Post-migration verification

Run `R631_02_PostMigration_Check.sql`. Expected schema: 46 tables, 3 views, 98 FKs, 156 indexes, 50 enabled triggers (zero disabled), 92 functions, four matching SchemaVersions records. Verify all expected definitions, ticket completion and locking fields, ServiceHistory constraints and indexes, and `Users.TokenVersion INTEGER NOT NULL DEFAULT 1` with `chk_users_tokenversion_positive CHECK (TokenVersion >= 1)`.

Compare pre/post data counts and integrity fingerprints where feasible without exposing PII or password hashes. Verify the existing Admin ID, role, active/deleted state and password hash are unchanged (report booleans only), and all pre-existing users have TokenVersion 1. Verify no unexpected schema or data changes. Stop on failed validation.

## 6. Backend and authentication

Run build and automated tests against the isolated local testing database only; expect 97/97 or explain changes. Verify actual authentication SQL compatibility read-only on production. The dry-run report showed a successful SELECT, not a complete live password reset/JWT lifecycle; do not claim end-to-end production validation yet.

Keep JWT validation and database safety guards intact. Keep AdminBootstrap disabled and remove/disable anonymous user creation opt-ins for normal operation; do not alter endpoint code or unrelated configuration without approval. Preserve the existing NeonProduction profile and local-only Swagger controls. Verify production target before restarting the backend. Resume traffic only after schema and integrity checks pass and maintenance release is authorized.

Provide manual instructions for the operator to start `dotnet run --launch-profile NeonProduction`, request forgot password for the existing Admin, reset with a fresh token, log in, authorize Swagger and create users with the Admin JWT. Confirm actual endpoint routes and DTOs from source. Do not send real emails, reset production passwords, create production users or expose JWTs automatically. Explain how the operator can verify TokenVersion increments and prior JWT rejection, without logging secrets.

## 7. Failure and recovery

Keep traffic stopped on failure. Identify exact committed migrations and data state. Present recovery options and obtain separate approval for destructive rollback or restore. Before new writes, the rehearsed rollback order is 04 rollback then Delta rollback, subject to actual committed state and script preconditions. Once live ServiceHistory or other new data exists, prefer a reviewed roll-forward or recovery branch/PITR plan that accounts for writes since backup. Never delete the production branch or overwrite production blindly. Verify recovery before reopening traffic.

## 8. Mandatory master roadmap maintenance

Append a dated execution log to `implementation-prompts/IMPLEMENTATION-ROADMAP.md` preserving the baseline and previous entries. Include approved scope, actual work, files inspected/modified, verified branch identifiers, maintenance and backup evidence, migration checksums and execution outcomes, validation, data preservation, security decisions, blockers and next action. Verify the saved update and report its path. If writes are prohibited, return the proposed entry instead.

## 9. Final report

Save `implementation-prompts/neon-r631-production-migration-execution-01-04-report.md`. Report target verification, backup/restore evidence, each migration status, tracking checksums, pre/post schema and data checks, Admin preservation, build/tests, maintenance state, manual authentication steps, remaining blockers and roadmap path. Clearly distinguish executed checks from planned checks. Provide a final GO/NO-GO for manual Admin recovery. No automatic Git commit/push, no unrelated migrations, no credential disclosure.
