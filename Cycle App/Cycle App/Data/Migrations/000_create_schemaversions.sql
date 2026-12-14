-- =============================================================================
-- Migration: 000_create_schemaversions.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Creates the public.schemaversions migration tracking table to record
--    applied SQL migrations, their SHA-256 checksums, execution timestamps,
--    database user, and execution duration in milliseconds.
--
-- 2. REQUIRED DEPENDENCIES:
--    - None (first migration in canonical sequence 000..008).
--    - Requires Neon PostgreSQL direct connection (not PgBouncer pooler)
--      and a Neon branch / point-in-time snapshot taken beforehand.
--
-- 3. PRECONDITIONS:
--    - Target schema is public.
--    - Execution must supply a non-empty SHA-256 checksum via session setting
--      `migration.checksum` (e.g., SET LOCAL migration.checksum = '<sha256>';).
--    - If public.schemaversions already exists and '000_create_schemaversions.sql'
--      is already recorded, abort on duplicate or checksum mismatch.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - None. Creates a new tracking table only; no existing business tables
--      or rows are modified.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Dropping public.schemaversions removes migration audit history.
--    - Never drop schemaversions after subsequent migrations have been applied.
--    - Explicit user approval is required before any rollback execution.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - Create a Neon branch / snapshot before running.
--    - Compute SHA-256 of this script and supply via `migration.checksum`.
--
-- 9. EXPLICIT EXECUTION WARNING:
--    - DO NOT EXECUTE THIS SCRIPT WITHOUT EXPLICIT USER APPROVAL.
--    - PREPARED FOR PHASE 02.1 ONLY — NO EXECUTION AUTHORISED.
-- =============================================================================

BEGIN;

-- Acquire transaction-level advisory lock to prevent concurrent migration runners.
SELECT pg_advisory_xact_lock(hashtext('cycle_app_migrations'));

-- 3. Preconditions check
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
BEGIN
    IF v_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum session setting is required (SHA-256).';
    END IF;

    IF to_regclass('public.schemaversions') IS NOT NULL THEN
        SELECT checksum
        INTO v_existing_checksum
        FROM public.schemaversions
        WHERE scriptname = '000_create_schemaversions.sql';

        IF FOUND THEN
            IF v_existing_checksum <> v_checksum THEN
                RAISE EXCEPTION 'Checksum mismatch for 000_create_schemaversions.sql (expected %, got %).',
                    v_existing_checksum, v_checksum;
            ELSE
                RAISE EXCEPTION 'Migration 000_create_schemaversions.sql has already been applied.';
            END IF;
        END IF;
    END IF;
END $$;

-- 4. DDL Statements
CREATE TABLE IF NOT EXISTS public.schemaversions (
    id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    scriptname VARCHAR(255) NOT NULL,
    checksum VARCHAR(64) NOT NULL,
    appliedat TIMESTAMPTZ NOT NULL DEFAULT now(),
    appliedby VARCHAR(100) NOT NULL DEFAULT current_user,
    executiontimems INT NULL,
    CONSTRAINT uq_schemaversions_scriptname UNIQUE (scriptname),
    CONSTRAINT chk_schemaversions_checksum_non_empty CHECK (char_length(btrim(checksum)) > 0),
    CONSTRAINT chk_schemaversions_executiontimems_non_negative CHECK (executiontimems IS NULL OR executiontimems >= 0)
);

-- 5. Postconditions check
DO $$
BEGIN
    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.schemaversions was not created.';
    END IF;
END $$;

-- Record migration completion only after DDL and postconditions succeed
INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '000_create_schemaversions.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
