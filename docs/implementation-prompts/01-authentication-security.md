# PHASE 01 — SECURITY & AUTHENTICATION FOUNDATION: IMPLEMENTATION PLAN

You have completed Phase 00 — Schema and API Verification.

Use the Phase 00 verification report as the authoritative description of the current backend implementation and database.

## Objective

Prepare a detailed, file-by-file implementation plan for resolving all P0 security and authentication issues before implementing new business features.

## Scope

1. Secure database, SMTP and JWT configuration.
2. Correct JWT role claim generation and retrieval.
3. Resolve the existing Admin / Employee / Technician role mapping.
4. Remove or disable anonymous JWT generation and development test endpoints.
5. Review and correct authentication requirements on all endpoints.
6. Implement appropriate Admin and Technician authorization.
7. Prevent technicians from accessing or modifying tickets not assigned to them.
8. Fix nullable email handling during JWT generation.
9. Review account activation and user creation security.
10. Define security and regression tests.

## Strict rules

- Do not modify any source files.
- Do not modify PostgreSQL schema or data.
- Do not execute migrations.
- Do not generate or replace credentials.
- Do not expose secrets in the report.
- Do not change existing business logic outside this scope.
- Inspect actual source files before proposing changes.
- Preserve existing working authentication and password-reset functionality.

## Required output

1. Security issue inventory.
2. Exact affected file paths.
3. Current behavior versus required behavior.
4. Proposed changes for each file.
5. Recommended role mapping and its impact on existing users.
6. Endpoint-by-endpoint authorization matrix.
7. Configuration and credential-rotation plan.
8. Test cases for authentication, authorization and regression.
9. Implementation order and dependencies.
10. Risks and rollback considerations.

Classify each proposed change as P0 or P1.

STOP after producing the implementation plan. Do not make any changes until explicitly approved.
