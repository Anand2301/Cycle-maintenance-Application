# Approved Execution — Isolated Neon Branch Migration Dry-Run (01–04)

## Objective
Create a fresh isolated Neon branch `dryrun-r631-migrations-01-04` from `production` (`br-crimson-heart-bd1eo6we`), run `R631_01_PreMigration_Check.sql`, execute migrations `20261214_01` → `04` with `ON_ERROR_STOP=1` and SHA-256 checksum injection, run `R631_02_PostMigration_Check.sql`, rehearse rollback (`04` → `Delta`) and reapplication (`01` → `04`), verify authentication SQL compatibility, and prepare the production backup/migration/recovery plan. Production writes and production migrations remain strictly NOT approved.
