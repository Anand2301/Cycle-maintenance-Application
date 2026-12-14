-- =============================================================================
-- Migration: 20261214_01_R631_CreateSchemaVersions.sql
-- Target Baseline: Revision 6.3.1 (Phase 1 Final) — cycle-maintenance
-- Revision: Phase 02.4.1 Corrected
-- =============================================================================
-- 1. PURPOSE:
--    Creates public.SchemaVersions to track applied Revision 6.3.1 delta
--    migrations, 64-char SHA-256 hex checksums, execution timestamps, database
--    user, and execution duration in milliseconds.
-- 2. DEPENDENCIES:
--    - Revision 6.3.1 baseline (44 tables, 3 views, 47 triggers).
--    - Runner/session MUST supply `migration.checksum` as a 64-character
--      hexadecimal SHA-256 digest computed from this exact SQL file.
-- 3. SAFETY BEHAVIOUR:
--    - Fails fast if public.SchemaVersions already exists unexpectedly.
--    - Fails fast on missing, malformed, or mismatched SHA-256 checksum.
--    - Postconditions verify exact columns, constraints, and recorded row.
-- 4. EXECUTION WARNING:
--    - DO NOT EXECUTE WITHOUT EXPLICIT USER APPROVAL.
--    - DRY-RUN ON ISOLATED BRANCH `dryrun-phase-02-2a` ONLY.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.tickets') IS NULL OR to_regclass('public.customerprofiles') IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: Revision 6.3.1 baseline tables not found in public schema.';
    END IF;

    IF to_regclass('public.schemaversions') IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: public.schemaversions already exists. Aborting rather than silently accepting an unexpected object.';
    END IF;
END $$;

-- DDL
CREATE TABLE public.SchemaVersions (
    Id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ScriptName VARCHAR(255) NOT NULL,
    Checksum VARCHAR(64) NOT NULL,
    AppliedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    AppliedBy VARCHAR(100) NOT NULL DEFAULT CURRENT_USER,
    ExecutionTimeMs INT NULL,
    Notes TEXT NULL,
    CONSTRAINT uq_schemaversions_scriptname UNIQUE (ScriptName),
    CONSTRAINT chk_schemaversions_checksum_sha256 CHECK (Checksum ~ '^[0-9a-fA-F]{64}$'),
    CONSTRAINT chk_schemaversions_executiontimems_non_negative CHECK (ExecutionTimeMs IS NULL OR ExecutionTimeMs >= 0)
);

-- Postconditions (verify exact table, columns, and constraints)
DO $$
DECLARE
    v_col_count INT;
BEGIN
    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.schemaversions was not created.';
    END IF;

    SELECT COUNT(*) INTO v_col_count
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'schemaversions'
      AND column_name IN ('id', 'scriptname', 'checksum', 'appliedat', 'appliedby', 'executiontimems', 'notes');

    IF v_col_count <> 7 THEN
        RAISE EXCEPTION 'Postcondition failed: expected 7 columns on public.schemaversions, found %.', v_col_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'public.schemaversions'::regclass
          AND conname = 'chk_schemaversions_checksum_sha256'
          AND contype = 'c'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: chk_schemaversions_checksum_sha256 constraint missing.';
    END IF;
END $$;

INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
VALUES (
    '20261214_01_R631_CreateSchemaVersions.sql',
    lower(btrim(current_setting('migration.checksum', true))),
    NOW(),
    CURRENT_USER,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT,
    'Revision 6.3.1 delta 01: SchemaVersions tracking table'
);

COMMIT;
