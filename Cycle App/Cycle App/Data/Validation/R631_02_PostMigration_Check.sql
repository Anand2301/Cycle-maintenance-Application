-- =============================================================================
-- Read-Only Post-Migration Verification: R631_02_PostMigration_Check.sql
-- Target: cycle-maintenance-dev / dryrun-phase-02-2a / cycle-maintenance (public)
-- Revision: Phase 02.4.1 Corrected
-- =============================================================================
-- Strictly READ-ONLY. No DDL, no DML, no writes.
-- =============================================================================

BEGIN READ ONLY;

-- 1. Post-migration object counts
-- Expected: 46 tables (+2), 3 views (0), 98 FKs (+7), 156 indexes (+7),
--           50 triggers (+3), 0 disabled, 92 functions (+3)
SELECT
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'r') AS table_count,
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND c.relkind = 'v') AS view_count,
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace = 'public'::regnamespace AND contype = 'f') AS fk_count,
    (SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public') AS index_count,
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND NOT t.tgisinternal) AS trigger_count,
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'public' AND NOT t.tgisinternal AND t.tgenabled = 'D') AS disabled_trigger_count,
    (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public') AS function_count;

-- 2. SchemaVersions recorded rows & 64-char SHA-256 checksums
SELECT id, scriptname, checksum, char_length(checksum) AS checksum_len, appliedat, appliedby, executiontimems, notes
FROM public.schemaversions
ORDER BY id;

-- 3. New Tickets completion & lock columns + RESTRICT FK
SELECT column_name, data_type, numeric_precision, numeric_scale, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'tickets'
  AND column_name IN ('finalamount', 'completedby', 'diagnosis', 'workperformed', 'completionnotes', 'islocked')
ORDER BY column_name;

SELECT conname, contype, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conrelid = 'public.tickets'::regclass
  AND conname IN ('chk_tickets_finalamount_non_negative', 'fk_tickets_completedby')
ORDER BY conname;

-- 4. ServiceHistory columns & ON DELETE RESTRICT FKs
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'servicehistory'
ORDER BY ordinal_position;

SELECT conname, contype, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE connamespace = 'public'::regnamespace
  AND conrelid = 'public.servicehistory'::regclass
ORDER BY contype, conname;

-- 5. New indexes & triggers (with timing/events)
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('schemaversions', 'servicehistory')
ORDER BY tablename, indexname;

SELECT c.relname AS table_name, t.tgname AS trigger_name, t.tgenabled, pg_get_triggerdef(t.oid) AS trigger_def
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public'
  AND NOT t.tgisinternal
  AND t.tgname IN (
      'trg_enforce_ticket_completion_lock_trigger',
      'trg_validate_service_history_insert_trigger',
      'trg_prevent_service_history_tamper_trigger'
  )
ORDER BY c.relname, t.tgname;

-- 6. Operational data preservation check
SELECT
    (SELECT COUNT(*) FROM public.users) AS users_count,
    (SELECT COUNT(*) FROM public.customerprofiles) AS customerprofiles_count,
    (SELECT COUNT(*) FROM public.cycles) AS cycles_count,
    (SELECT COUNT(*) FROM public.tickets) AS tickets_count,
    (SELECT COUNT(*) FROM public.servicehistory) AS servicehistory_count;

COMMIT;
