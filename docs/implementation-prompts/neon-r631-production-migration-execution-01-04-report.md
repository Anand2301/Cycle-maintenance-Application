# Neon R631 Production Migration Execution Report (01–04)

- **Date:** 2026-12-15
- **Project:** `cycle-maintenance-dev` (`cool-waterfall-29086461`, `aws-us-east-2`)
- **Production Branch:** `production` (`br-crimson-heart-bd1eo6we`)
- **Endpoint / Database / Role:** `ep-dark-wildflower-bdnohf8y.c-8.us-east-2.aws.neon.tech` / `cycle-maintenance` / `cycle-maintenance_owner` (`PostgreSQL 16.16`)
- **Rehearsal Branch Retained:** `dryrun-r631-migrations-01-04` (`br-restless-glade-bd7gf59l`)
- **Final Verdict for Manual Admin Recovery:** **`GO`**

---

## 1. Pre-Migration & Backup Evidence

- **Write Quiescence:** `active_other_sessions = 0`, local port `5277` free.
- **Pre-Migration Check (`R631_01_PreMigration_Check.sql`):** `44` tables, `3` views, `91` FKs, `149` indexes, `47` enabled triggers (`0` disabled), `89` functions, `has_schemaversions = f`, `has_servicehistory = f`, `users_count = 1`, `tickets_count = 0`.
- **Neon Recovery Branch:** `pre-r631-prod-20261215` (`br-shiny-darkness-bdm6s7a3`, created `2026-12-15T12:15:06Z` from `br-crimson-heart-bd1eo6we`).
- **Custom-Format `pg_dump`:** `/tmp/pre-r631-prod-20261215.dump` (`268629` bytes, `chmod 600`, `SHA256: bb67c6ec7c2e477c70fc3f9b83289c28c364a05871361c7a0f60320eb64cf851`, `pg_restore --list`: `457` entries).
- **Disposable Restore Rehearsal:** Verified on temporary local PG16 (`44` tables, `1` user, `4` roles).

---

## 2. Production Migration Execution (`01 → 02 → 03 → 04`)

| Order | Script | Status | Recorded `SchemaVersions` SHA-256 |
|---:|---|---|---|
| **1** | `20261214_01_R631_CreateSchemaVersions.sql` | **PASS** | `63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33` |
| **2** | `20261214_02_R631_TicketsCompletionAndLock.sql` | **PASS** | `cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130` |
| **3** | `20261214_03_R631_CreateServiceHistory.sql` | **PASS** | `1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4` |
| **4** | `20261214_04_R631_UsersTokenVersion.sql` | **PASS** | `e71ae6726f895b43a08b849e8cca96749513a5368cbf754302d11ce32c21d9df` |

---

## 3. Post-Migration Schema & Admin Preservation (`R631_02_PostMigration_Check.sql`)

- **Post-Migration Counts:** `46` tables, `3` views, `98` FKs, `156` indexes, `50` enabled triggers (`0` disabled), `92` functions, `4` matching `SchemaVersions` rows.
- **`Users.TokenVersion`:** `integer`, `NOT NULL`, `DEFAULT 1`, `chk_users_tokenversion_positive CHECK (tokenversion >= 1)`.
- **Existing Admin Preservation (`1837d286-34b5-47ed-90fb-6c4ff7da2b63`):** `admin_id_preserved = t`, `admin_active = t`, `admin_not_deleted = t`, `admin_password_hash_unchanged = t`, `admin_tokenversion = 1`.
- **Read-Only Auth SQL Verification:** `SELECT isactive, deletedat IS NULL, tokenversion FROM public.users` succeeded (`t | t | 1`). *(Live end-to-end password reset/JWT lifecycle against production was NOT executed automatically; it is ready for manual operator verification.)*

---

## 4. Build, Tests & Runtime Hardening State

- **Backend Build & Tests (`cycle_maintenance_test`):** `dotnet build` (`0` Error(s), `0` Warning(s)); `dotnet test --no-build` (**`97/97` passed**).
- **`launchSettings.json` (`NeonProduction`):** Set `"DevelopmentAuth__AllowAnonymousUserCreation": "false"` so normal operation requires Admin JWT on `POST /api/users`; `AdminBootstrap` remains disabled by default.

---

## 5. Manual Operator Admin Recovery Steps

1. **Start Backend:**
   ```bash
   cd "/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/Cycle App/Cycle App"
   dotnet run --launch-profile NeonProduction
   ```
2. **Request Password Reset (`POST http://localhost:5277/api/auth/forgot-password`):**
   Body: `{"email": "<existing-admin-email>"}`
3. **Complete Password Reset (`POST http://localhost:5277/api/auth/reset-password/{token}`):**
   Body: `{"newPassword": "<new-strong-password>"}`
   *(This increments `Users.TokenVersion` from `1` to `2` and invalidates any previously issued JWTs.)*
4. **Log In (`POST http://localhost:5277/api/auth/login`):**
   Body: `{"login": "<existing-admin-email>", "password": "<new-strong-password>"}`
5. **Authorize Swagger & Create Users:**
   Open `http://localhost:5277/swagger`, click **Authorize** (`Bearer <jwt>`), and call `POST /api/users` with an Admin JWT. To verify `TokenVersion` rejection, retain a pre-reset JWT (if any) and confirm it receives `401` after `reset-password` increments `TokenVersion`.
