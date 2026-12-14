-- =============================================================================
-- Rollback: 20261214_04_R631_Rollback_UsersTokenVersion.sql
-- Target: Reverts 20261214_04_R631_UsersTokenVersion.sql only
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DO $$
DECLARE
    v_expected_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_recorded_checksum TEXT;
BEGIN
    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Rollback aborted: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_recorded_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_04_R631_UsersTokenVersion.sql';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Rollback aborted: 20261214_04_R631_UsersTokenVersion.sql is not recorded in public.SchemaVersions.';
    END IF;

    IF v_expected_checksum IS NOT NULL AND lower(v_recorded_checksum) <> lower(v_expected_checksum) THEN
        RAISE EXCEPTION 'Rollback aborted: recorded checksum % does not match expected %.',
            v_recorded_checksum, v_expected_checksum;
    END IF;
END $$;

ALTER TABLE public.Users
    DROP CONSTRAINT IF EXISTS chk_users_tokenversion_positive;

ALTER TABLE public.Users
    DROP COLUMN IF EXISTS TokenVersion;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261214_04_R631_UsersTokenVersion.sql';

DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'users'
          AND column_name = 'tokenversion'
    ) THEN
        RAISE EXCEPTION 'Rollback postcondition failed: public.users.tokenversion still exists.';
    END IF;
END $$;

COMMIT;
