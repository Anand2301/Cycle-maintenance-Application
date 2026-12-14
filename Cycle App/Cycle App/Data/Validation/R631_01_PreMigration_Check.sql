-- =============================================================================
-- Read-Only Pre-Migration Verification: R631_01_PreMigration_Check.sql
-- Target: cycle-maintenance-dev / dryrun-phase-02-2a / cycle-maintenance (public)
-- Revision: Phase 02.4.1 Corrected
-- =============================================================================
-- Strictly READ-ONLY. No DDL, no DML, no writes.
-- =============================================================================

BEGIN READ ONLY;

-- 1. Baseline object counts
-- Expected: 44 tables, 3 views, 91 FKs, 149 indexes, 47 triggers (0 disabled), 89 functions
SELECT
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'r') AS table_count,
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'v') AS view_count,
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace = 'public'::regnamespace AND contype = 'f') AS fk_count,
    (SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public') AS index_count,
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND NOT t.tgisinternal) AS trigger_count,
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND NOT t.tgisinternal AND t.tgenabled = 'D') AS disabled_trigger_count,
    (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public') AS function_count;

-- 2. Delta absence & Active Completed status check
SELECT
    to_regclass('public.schemaversions') IS NOT NULL AS has_schemaversions,
    to_regclass('public.servicehistory') IS NOT NULL AS has_servicehistory,
    (SELECT COUNT(*) FROM information_schema.columns
     WHERE table_schema = 'public' AND table_name = 'tickets'
       AND column_name IN ('finalamount', 'completedby', 'diagnosis', 'workperformed', 'completionnotes', 'islocked')
    ) AS existing_ticket_delta_columns,
    (SELECT COUNT(*) FROM public.statuses WHERE name = 'Completed' AND isactive = TRUE) AS active_completed_status_count;

-- 3. Operational row counts (expected: 0 operational rows on dryrun-phase-02-2a)
SELECT
    (SELECT COUNT(*) FROM public.users) AS users_count,
    (SELECT COUNT(*) FROM public.customerprofiles) AS customerprofiles_count,
    (SELECT COUNT(*) FROM public.cycles) AS cycles_count,
    (SELECT COUNT(*) FROM public.tickets) AS tickets_count,
    (SELECT COUNT(*) FROM public.appointments) AS appointments_count,
    (SELECT COUNT(*) FROM public.ticketstatushistory) AS ticketstatushistory_count;

COMMIT;
