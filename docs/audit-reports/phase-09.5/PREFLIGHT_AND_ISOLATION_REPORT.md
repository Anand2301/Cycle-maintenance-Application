# Phase 09.5 — Preflight and Isolation Report

## 1. Repository & Commit Gate Verification
| Repository | Branch | Verified Commit(s) | Status |
|---|---|---|---|
| Backend (`/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application`) | `feature/phase-03-canonical-backend` | `640db4f` (Phase 09.3 implementation), `e41af8d` (Phase 09.4 docs) | Intact; zero production backend code edits in 09.5 |
| Frontend (`/Users/shyamsv/Desktop/cycle`) | `resetpassword` | `be1ea42` (Phase 09.4 implementation, parent `186ef06`) | Scoped 09.5B/09.5D fixes applied cleanly; uncommitted |

## 2. Isolation & Disposable Database Setup
- **NeonProduction (`5277`):** Untouched throughout all 8 stages.
- **Disposable PostgreSQL 16 (`127.0.0.1:5436`):** Initialized at `/tmp/p095_pg16` with `cycle_maintenance_final_schema.sql` + delta migrations `20261214_01..04` + `seed-test-secondary-service-center.sql`.
  - `cycle_maintenance_bench`: Frozen 09.3A snapshot (`150` non-deleted tickets across 9 statuses, `55` non-deleted cycles, `28` non-deleted customers, `16` non-deleted users + soft-deleted/inactive/pending/zero-job/multi-centre fixtures).
  - `cycle_maintenance_mut`: Cloned from `cycle_maintenance_bench` for 09.5F mutation/lock verification.
  - `cycle_maintenance_scale`: Cloned and expanded to `100` / `1,000` / `2,700` users for 09.5G scalability assessment.
  - `cycle_maintenance_test`: Swapped cleanly per stage to satisfy `Testing` environment `DbConnectionFactory` guard (`Database=cycle_maintenance_test`).
- **Config Hygiene:** `/Users/shyamsv/Desktop/cycle/public/config.json` backed up (SHA-256 `9c89e601e4f3e99a3e8b54f71b5ace0be7007b1a6853ec65b17882e9af14c118`), temporarily pointed to `{"AuthUrl":"/"}` for `4201`/`4202` proxy testing, and restored byte-for-byte with verified matching SHA-256.
- **Cleanup:** All temporary worktrees (`/tmp/p095_base_backend`, `/tmp/p095_base_frontend`), daemons (`5288`, `5289`, `4201`, `4202`, `9225`), and `/tmp/p095_pg16` stopped and removed (`ALL_DISPOSABLE_PORTS_CLEAN`).
