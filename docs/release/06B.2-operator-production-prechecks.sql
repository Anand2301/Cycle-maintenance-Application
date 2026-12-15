-- Phase 06B.2 — Operator-Controlled Read-Only Production Prechecks
-- Execute on Neon project: cycle-maintenance-dev, branch: production, database: cycle-maintenance
-- Run as an authorized read-only/admin inspection session inside BEGIN READ ONLY;
-- Outputs aggregate counts and integrity checks ONLY (zero PII, zero passwords, zero tokens).

BEGIN READ ONLY;
SET LOCAL statement_timeout = '25s';

-- 1. Connection & Read-Only Identity
SELECT
  current_database() AS database_name,
  current_user AS connected_role,
  current_setting('transaction_read_only') AS tx_read_only,
  pg_is_in_recovery() AS in_recovery,
  version() AS server_version;

-- 2. Operational Table Row Counts (Aggregate Only — Zero PII)
SELECT 'users_total' AS metric, COUNT(*)::bigint AS value FROM public.users
UNION ALL SELECT 'users_active', COUNT(*) FROM public.users WHERE isactive = TRUE AND deletedat IS NULL
UNION ALL SELECT 'users_deleted', COUNT(*) FROM public.users WHERE deletedat IS NOT NULL
UNION ALL SELECT 'users_pending_activation', COUNT(*) FROM public.users WHERE isactive = FALSE AND deletedat IS NULL
UNION ALL SELECT 'synthetic_e2e_users', COUNT(*) FROM public.users WHERE email LIKE 'e2e_%@cycle.local'
UNION ALL SELECT 'customerprofiles_total', COUNT(*) FROM public.customerprofiles
UNION ALL SELECT 'cycles_total', COUNT(*) FROM public.cycles
UNION ALL SELECT 'tickets_total', COUNT(*) FROM public.tickets
UNION ALL SELECT 'tickets_completed', COUNT(*) FROM public.tickets t JOIN public.statuses s ON s.id = t.statusid WHERE s.name = 'Completed'
UNION ALL SELECT 'ticketassignments_total', COUNT(*) FROM public.ticketassignments
UNION ALL SELECT 'usertokens_total', COUNT(*) FROM public.usertokens
ORDER BY metric;

-- 3. Pre-Migration Data Integrity Checks for 01–04
-- 3a. Completed tickets missing CompletedAt, FinalAmount, or CompletedBy (if any exist before 02)
SELECT
  COUNT(*) AS completed_tickets_needing_review
FROM public.tickets t
JOIN public.statuses s ON s.id = t.statusid
WHERE s.name = 'Completed'
  AND (t.completedat IS NULL OR t.assigneeid IS NULL);

-- 3b. Active Admin count (must be >= 1)
SELECT COUNT(*) AS active_admin_count
FROM public.users u
JOIN public.userroles ur ON ur.userid = u.id
JOIN public.roles r ON r.id = ur.roleid
WHERE r.name = 'Admin' AND r.isactive = TRUE AND u.isactive = TRUE AND u.deletedat IS NULL;

-- 3c. Confirm SchemaVersions absence or existing entries
SELECT to_regclass('public.schemaversions') IS NOT NULL AS schemaversions_exists;

COMMIT;
