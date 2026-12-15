# Canonical Database Migrations & Validation Guide

## 1. Canonical Baseline

- **Authoritative Schema:** `dbcreation/Revision_6.3.1_Final_Schema.sql`
  - **SHA-256:** `e1192d5769d2ddb4e0cf50d6617f3e2d33556d6c062e51929cec30f62da23892`
  - **Duplicate Verified:** `dbcreation/cycle_maintenance_revision_6_3_1.sql` has the identical SHA-256 (`e1192d5769d2ddb4e0cf50d6617f3e2d33556d6c062e51929cec30f62da23892`).
- **Baseline Object Counts:** `44` base tables, `3` views, `91` foreign keys, `149` indexes, `47` enabled triggers (`0` disabled), `89` functions, `pgcrypto 1.3`, `plpgsql 1.0`.

---

## 2. Canonical Migration Execution Order (Frozen)

All four migrations must be applied in strict order against a Revision 6.3.1 baseline with `ON_ERROR_STOP=1`:

| Order | Script | Purpose | Frozen SHA-256 |
|---:|---|---|---|
| **1** | `20261214_01_R631_CreateSchemaVersions.sql` | Creates `public.SchemaVersions` migration ledger | `63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33` |
| **2** | `20261214_02_R631_TicketsCompletionAndLock.sql` | Adds ticket completion fields (`FinalAmount`, `CompletedBy`, `Diagnosis`, `WorkPerformed`, `CompletionNotes`, `IsLocked`) and permanent completion-lock triggers | `cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130` |
| **3** | `20261214_03_R631_CreateServiceHistory.sql` | Creates immutable `public.ServiceHistory` snapshot table and supporting indexes/triggers | `1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4` |
| **4** | `20261214_04_R631_UsersTokenVersion.sql` | Adds `Users.TokenVersion` (`INTEGER NOT NULL DEFAULT 1`) and `chk_users_tokenversion_positive` (`tokenversion >= 1`) | `e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df` |

- **Post-04 Expected Counts:** `46` base tables, `3` views, `98` foreign keys, `275` total constraints, `156` indexes, `50` enabled triggers, `0` disabled triggers, `92` functions.

---

## 3. Prerequisites & Runners

- **Database Engine:** PostgreSQL 16 (`pgcrypto` + `plpgsql` extensions).
- **Roles:** Execute DDL with the provisioning/owner role (`cycle_pg_admin` locally); run the .NET application with a least-privilege runtime role (`cycle_app_runtime` / `cycle_app_test_runtime` — zero DDL privileges).
- **Checksum Injection:** Migrations `01–03` require `app.migration_checksum` to be injected in the same transaction (handled automatically by `run-r631-neon-dryrun.sh`). Migration `04` records its checksum directly.
- **Runners:**
  - `Data/Migrations/run-r631-neon-dryrun.sh` — isolated Neon dry-run runner for `01–03`.
  - `Data/Migrations/apply-r631-04-local-tokenversion.sh` — disposable-DB test + local dev/test runner for `04`.

---

## 4. Validation Scripts (`Data/Validation/`)

- `R631_01_PreMigration_Check.sql` — verifies canonical Revision 6.3.1 baseline before DDL.
- `R631_02_PostMigration_Check.sql` — verifies post-delta schema counts, constraints, triggers, and `SchemaVersions` ledger.
- `verify-r631-neon-readonly.sh` — read-only verification harness for Neon `cycle_audit_reader`.

---

## 5. Rollback Scripts & Limitations

| Script | Frozen SHA-256 |
|---|---|
| `Rollback/20261214_R631_Rollback_Delta.sql` | `3ef9e1c00e3c75e585473d338169a9fde62d8574e6dfcb44ade31ce4a82df838` |
| `Rollback/20261214_04_R631_Rollback_UsersTokenVersion.sql` | `7ab01d5a8eaefddef9a7a1b08a8e2e34650bfe73f46f77955f601f24ba099a47` |

> **WARNING:** `20261214_R631_Rollback_Delta.sql` drops `ServiceHistory` and ticket completion columns. On any live environment with post-cutover data, **prefer roll-forward or point-in-time branch/snapshot restore** over destructive down-migrations.

---

## 6. Historical Legacy Scripts (DO NOT EXECUTE)

The following scripts in `Data/Migrations/` and `Data/Validation/` belong to an earlier incompatible schema design and **MUST NEVER be executed against Revision 6.3.1**:
- `000_create_schemaversions.sql` through `008_approved_performance_indexes.sql`
- `20261129_AddUserTokensPasswordResetIndexes.sql`
- `Data/Validation/01_schema_and_constraints_check.sql`, `02_data_integrity_and_review_checks.sql`, `03_migration_tracking_and_gate_checks.sql`
