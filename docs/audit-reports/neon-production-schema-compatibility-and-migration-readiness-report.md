# Neon Production Schema Compatibility & Migration Readiness Report

- **Date:** 2026-12-15
- **Target:** Neon project `cycle-maintenance-dev` (`cool-waterfall-29086461`), branch `production` (`br-crimson-heart-bd1eo6we`), endpoint `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech`, database `cycle-maintenance`, schema `public`, `PostgreSQL 16.16`.
- **Execution Gate:** **READ-ONLY PREPARATION ONLY — ZERO MIGRATIONS EXECUTED ON NEON PRODUCTION.**

---

## 1. Exact Root Cause of `TokenVersion` Error (`SQLSTATE 42703`)

- `ResetPasswordEndpoint.cs:line 181` executes `UPDATE Users SET PasswordHash = @PasswordHash, TokenVersion = TokenVersion + 1, UpdatedAt = @NowUtc ...` inside `BeginTransactionAsync`.
- Neon `production` is still at **Canonical Revision 6.3.1** (`13` columns on `Users`, `45` columns on `Tickets`, `schemaversions = false`, `servicehistory = false`), so `Users.TokenVersion` does not exist yet.
- **Transaction Rollback & Token Usability:** Because the `UPDATE Users` fails at line 188 *before* `UPDATE UserTokens SET UsedAt = @NowUtc` (line 213) and the `using var transaction` rolls back on exception, **the password reset token was NOT marked used (`UsedAt IS NULL`) and remains usable** until its `ExpiresAt`.

---

## 2. All Affected Components (`Users.TokenVersion`)

| Component | Usage | Impact on Revision 6.3.1 | Severity |
|---|---|---|---|
| `LoginEndpoint.cs` | `SELECT ... TokenVersion FROM Users` | `42703` on login | **Critical** |
| `TokenUserValidationService.cs` | `SELECT IsActive, DeletedAt, TokenVersion FROM Users` | `42703` on every authenticated JWT request | **Critical** |
| `ResetPasswordEndpoint.cs` | `TokenVersion = TokenVersion + 1` | `42703` on password reset | **Critical** |
| `UpdateUserEndpoint.cs` | Conditional `TokenVersion + 1` | `42703` on user update | **High** |
| `UserLifecycleHelper.cs` (`DeleteUserEndpoint`) | `TokenVersion = TokenVersion + 1` | `42703` on user soft-deactivation | **High** |

---

## 3. Complete Backend-vs-Neon Compatibility Matrix

| Area | Missing DB Objects on Neon `production` | Required Migration | Severity |
|---|---|---|---|
| **Migration Ledger** | `public.SchemaVersions` table | `20261214_01_R631_CreateSchemaVersions.sql` | **Critical** |
| **Authentication / Users** | `Users.TokenVersion` (`INTEGER NOT NULL DEFAULT 1`, `chk_users_tokenversion_positive`) | `20261214_04_R631_UsersTokenVersion.sql` | **Critical** |
| **Ticket Completion & Lock** | `Tickets` columns: `FinalAmount`, `CompletedBy`, `Diagnosis`, `WorkPerformed`, `CompletionNotes`, `IsLocked` + lock triggers/constraints | `20261214_02_R631_TicketsCompletionAndLock.sql` | **Critical** |
| **Service History** | `public.ServiceHistory` table + immutability triggers/indexes | `20261214_03_R631_CreateServiceHistory.sql` | **Critical** |
| **Roles / Customers / Bicycles** | All Revision 6.3.1 tables (`Roles`, `CustomerProfiles`, `Cycles`) match backend | None | **Compatible** |

---

## 4. Production Data Compatibility & Migration Readiness Plan

- **Live Production Counts (Read-Only):** `users_total = 1`, `tickets_completed = 0`, `tickets_total = 0`.
  - Zero completed tickets exist (`0`), so `20261214_02` has zero historical completed-ticket backfill conflicts.
  - The `1` existing user will safely receive `TokenVersion = 1` via `NOT NULL DEFAULT 1`.
- **Exact Migration Execution Order (Frozen SHA-256):**
  1. `20261214_01_R631_CreateSchemaVersions.sql` (`63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33`)
  2. `20261214_02_R631_TicketsCompletionAndLock.sql` (`cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130`)
  3. `20261214_03_R631_CreateServiceHistory.sql` (`1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4`)
  4. `20261214_04_R631_UsersTokenVersion.sql` (`e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df`)
- **Backup, Dry-Run & Rollback Plan:**
  1. Create a fresh isolated Neon branch from `production` (`staging-r631-rehearsal`), run `R631_01_PreMigration_Check.sql`, apply `01–04` with `ON_ERROR_STOP=1` and `app.migration_checksum` injection for `01–03`, and verify `R631_02_PostMigration_Check.sql` (`46` tables, `3` views, `98` FKs, `156` indexes, `50` enabled triggers, `92` functions, `4` `SchemaVersions` rows).
  2. Before `production` execution: create a Neon PITR branch snapshot (`pre-r631-prod-YYYYMMDD`) + `pg_dump --format=custom`.
  3. **Existing JWT Impact:** Pre-rollout JWTs lacking `ver` are rejected (`401`) by `TokenUserValidationService` after Migration `04`; users must log in again.
  4. **Rollback:** Pre-traffic failure uses Neon branch snapshot restore or `20261214_04_R631_Rollback_UsersTokenVersion.sql` + `20261214_R631_Rollback_Delta.sql`; after live `ServiceHistory` writes, prefer roll-forward or PITR restore.
