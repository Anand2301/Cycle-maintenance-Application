-- =============================================================================
-- Read-Only Validation Script: 01_schema_and_constraints_check.sql
-- =============================================================================
-- Strictly READ-ONLY. No DDL, no DML, no writes.
-- Covers checks 1, 2, and 3:
--   1. Current table and column existence
--   2. Existing constraints and foreign keys
--   3. Existing indexes and duplicate index detection
-- =============================================================================

BEGIN READ ONLY;

-- 1. Current table existence in public schema
SELECT
    table_name,
    table_type
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- 1b. Current column inventory for core and target tables
SELECT
    table_name,
    ordinal_position,
    column_name,
    data_type,
    character_maximum_length,
    is_nullable,
    column_default
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN (
      'customers', 'cycles', 'tickets', 'ticketstatushistory',
      'servicehistory', 'servicecategories', 'servicecatalogue',
      'users', 'statuses', 'priorities', 'schemaversions'
  )
ORDER BY table_name, ordinal_position;

-- 2. Existing constraints and foreign keys (exact names and delete rules)
SELECT
    tc.table_name,
    tc.constraint_name,
    tc.constraint_type,
    pg_get_constraintdef(c.oid) AS constraint_definition
FROM information_schema.table_constraints tc
JOIN pg_constraint c
    ON c.conname = tc.constraint_name
   AND c.connamespace = 'public'::regnamespace
WHERE tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_type, tc.constraint_name;

-- 3a. Existing indexes in public schema
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'public'
ORDER BY tablename, indexname;

-- 3b. Duplicate / identical index definition detection (same table and key columns)
SELECT
    indrelid::regclass AS table_name,
    array_agg(indexrelid::regclass::text ORDER BY indexrelid::regclass::text) AS duplicate_indexes,
    indkey::text AS key_attnums,
    COALESCE(pg_get_expr(indpred, indrelid), '') AS predicate
FROM pg_index
WHERE indrelid IN (
    SELECT oid FROM pg_class WHERE relnamespace = 'public'::regnamespace AND relkind = 'r'
)
GROUP BY indrelid, indkey::text, COALESCE(pg_get_expr(indpred, indrelid), '')
HAVING COUNT(*) > 1;

COMMIT;
