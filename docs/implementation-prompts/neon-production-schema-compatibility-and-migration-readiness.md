# Neon Production Schema Compatibility and Authentication Error Resolution

## Objective
Investigate `SQLSTATE 42703: column "tokenversion" does not exist` in `ResetPasswordEndpoint.cs:line 188` against Neon `production` (`cycle-maintenance`), audit backend-vs-Neon schema compatibility, prepare the exact migration readiness plan (`20261214_01` → `04`), validate authentication tests against `cycle_maintenance_test`, and stop for explicit approval before executing any Neon migrations.
