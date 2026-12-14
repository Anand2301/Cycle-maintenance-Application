-- =============================================================================
-- Migration: 20261214_04_R631_UsersTokenVersion.sql
-- Target Baseline: Revision 6.3.1 + 01/02/03 Delta Migrations
-- Revision: Phase 03.8 — Durable JWT Invalidation
-- =============================================================================
-- 1. PURPOSE:
--    Adds Users.TokenVersion (INTEGER NOT NULL DEFAULT 1) with a positive-value
--    CHECK constraint (chk_users_tokenversion_positive: TokenVersion >= 1) to
--    support durable, server-side JWT invalidation on password reset/change,
--    effective role changes (removal and restoration), and administrative
--    deactivation.
-- 2. DEPENDENCIES:
--    - 20261214_03_R631_CreateServiceHistory.sql recorded in public.SchemaVersions.
--    - Session MUST supply `migration.checksum` as the 64-char SHA-256 hex
--      digest computed from this exact SQL file.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_dep_checksum TEXT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_03_R631_CreateServiceHistory.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261214_03_R631_CreateServiceHistory.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_04_R631_UsersTokenVersion.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261214_04_R631_UsersTokenVersion.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261214_04_R631_UsersTokenVersion.sql is already applied.';
        END IF;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'users'
          AND column_name = 'tokenversion'
    ) THEN
        RAISE EXCEPTION 'Precondition failed: public.users.tokenversion already exists unexpectedly.';
    END IF;
END $$;

-- DDL
ALTER TABLE public.Users
    ADD COLUMN TokenVersion INTEGER NOT NULL DEFAULT 1;

ALTER TABLE public.Users
    ADD CONSTRAINT chk_users_tokenversion_positive CHECK (TokenVersion >= 1);

COMMENT ON COLUMN public.Users.TokenVersion IS
    'Monotonically incremented server-side JWT version. Embedded as ver claim and validated on every authenticated request.';

-- Postconditions
DO $$
DECLARE
    v_data_type TEXT;
    v_is_nullable TEXT;
    v_default TEXT;
BEGIN
    SELECT data_type, is_nullable, column_default
    INTO v_data_type, v_is_nullable, v_default
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'users'
      AND column_name = 'tokenversion';

    IF NOT FOUND OR v_data_type <> 'integer' OR v_is_nullable <> 'NO' OR v_default IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.users.tokenversion definition is invalid (%, %, %).',
            v_data_type, v_is_nullable, v_default;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.users'::regclass
          AND conname = 'chk_users_tokenversion_positive'
          AND contype = 'c'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: chk_users_tokenversion_positive constraint missing.';
    END IF;
END $$;

INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
VALUES (
    '20261214_04_R631_UsersTokenVersion.sql',
    lower(btrim(current_setting('migration.checksum'))),
    NOW(),
    CURRENT_USER,
    0,
    'Phase 03.8: Add Users.TokenVersion (INTEGER NOT NULL DEFAULT 1) and chk_users_tokenversion_positive.'
);

COMMIT;
