# Isolated Neon Branch Migration Dry-Run (01–04) Report

- **Date:** 2026-12-15
- **Project:** `cycle-maintenance-dev` (`cool-waterfall-29086461`, `aws-us-east-2`)
- **Parent Branch:** `production` (`br-crimson-heart-bd1eo6we`) — **UNTOUCHED (ZERO WRITES)**
- **Isolated Dry-Run Branch:** `dryrun-r631-migrations-01-04` (`br-restless-glade-bd7gf59l`)
- **Isolated Endpoint:** `ep-raspy-dawn-bd0mszh2.c-8.us-east-2.aws.neon.tech` (`PostgreSQL 16.16`, `cycle-maintenance`, `cycle-maintenance_owner`)
- **Final Production Migration Readiness Verdict:** **`GO`** (pending explicit operator approval for production execution)

---

## 1. Pre-Migration Verification (`R631_01_PreMigration_Check.sql`)

- **Baseline Counts:** `44` tables, `3` views, `91` FKs, `149` indexes, `47` enabled triggers (`0` disabled), `89` functions.
- **Data Counts:** `users_total = 1`, `non_deleted_admins = 1`, `tickets_total = 0`, `customerprofiles = 0`, `cycles = 0`, `appointments = 0`, `ticketstatushistory = 0`.
- **Frozen Checksums:** All `6` R631 migration/rollback SHA-256 checksums verified before execution.

---

## 2. Forward Migration Execution (`01 → 02 → 03 → 04`)

| Order | Script | Status | Recorded `SchemaVersions` SHA-256 |
|---:|---|---|---|
| **1** | `20261214_01_R631_CreateSchemaVersions.sql` | **PASS** | `63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33` |
| **2** | `20261214_02_R631_TicketsCompletionAndLock.sql` | **PASS** | `cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130` |
| **3** | `20261214_03_R631_CreateServiceHistory.sql` | **PASS** | `1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4` |
| **4** | `20261214_04_R631_UsersTokenVersion.sql` | **PASS** | `e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df` |

---

## 3. Post-Migration & Preservation Verification (`R631_02_PostMigration_Check.sql`)

- **Post-Migration Counts:** `46` tables, `3` views, `98` FKs, `156` indexes, `50` enabled triggers (`0` disabled), `92` functions.
- **`Users.TokenVersion`:** `integer`, `NOT NULL`, `DEFAULT 1`, `chk_users_tokenversion_positive CHECK (tokenversion >= 1)`.
- **Preservation:** `users_total = 1`, `min_tv = 1`, `max_tv = 1`, `non_deleted_admins = 1`.
- **Auth SQL Compatibility:** Verified `SELECT Id, Email, FirstName, PasswordHash, IsActive, DeletedAt, TokenVersion FROM public.users` executes cleanly; backend suite `97/97` passing on `cycle_maintenance_test`.

---

## 4. Rollback Rehearsal & Reapplication

1. `20261214_04_R631_Rollback_UsersTokenVersion.sql` → **PASS**
2. `20261214_R631_Rollback_Delta.sql` → **PASS**
3. `R631_01_PreMigration_Check.sql` (baseline restored) → **PASS**
4. Reapplied `01 → 02 → 03 → 04` + `R631_02_PostMigration_Check.sql` → **PASS**
- **Rollback Limitation:** Once live traffic creates `ServiceHistory` records, `20261214_R631_Rollback_Delta.sql` is destructive (drops `ServiceHistory` and completion columns); prefer roll-forward or Neon PITR branch restore after live writes.

---

## 5. Production Backup, Execution & Recovery Plan (Prepared, Not Executed)

1. **Backup & Integrity Verification:**
   - Create Neon pre-migration branch snapshot (`neonctl branches create --project-id cool-waterfall-29086461 --parent br-crimson-heart-bd1eo6we --name pre-r631-prod-20261215`).
   - Run custom-format backup: `pg_dump "$PROD_DSN" --format=custom --no-owner --no-acl -f pre-r631-prod.dump` and verify via `pg_restore --list pre-r631-prod.dump`.
2. **Maintenance Window:** Stop/scale down backend instances (avoid concurrent writes during DDL).
3. **Production Execution:** Run `R631_01_PreMigration_Check.sql`, apply `01 → 02 → 03 → 04` with `ON_ERROR_STOP=1` and `SET LOCAL migration.checksum`, then run `R631_02_PostMigration_Check.sql`.
4. **Admin Recovery & Least-Privilege Runtime:** Existing Admin uses `/forgot-password` → `/reset-password` (increments `TokenVersion` from `1` to `2`, invalidates prior JWTs) → `/admin/login`. Recommend switching runtime `DefaultConnection` from `cycle-maintenance_owner` to a least-privilege runtime role (`SELECT/INSERT/UPDATE/DELETE` only, zero DDL).
