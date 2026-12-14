-- =============================================================================
-- Migration: 007_users_soft_deactivation.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Adds soft-deactivation audit metadata (deactivatedat, deactivatedby) to
--    public.users. Preserves existing Admin and Employee roles without
--    renaming or introducing a separate Technician database role.
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql must be applied.
--    - public.users(id) must exist.
--
-- 3. PRECONDITIONS:
--    - 000_create_schemaversions.sql is applied.
--    - 007_users_soft_deactivation.sql is not already applied.
--    - public.users table exists.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - All 5 existing user rows receive deactivatedat = NULL,
--      deactivatedby = NULL.
--    - Existing roles ('Admin', 'Employee') remain untouched.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: drop fk_users_deactivatedby and
--      columns deactivatedat, deactivatedby.
--    - After application writes begin: dropping columns destroys user
--      deactivation audit metadata. Explicit user approval required.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - None.
--
-- 9. EXPLICIT EXECUTION WARNING:
--    - DO NOT EXECUTE THIS SCRIPT WITHOUT EXPLICIT USER APPROVAL.
--    - PREPARED FOR PHASE 02.1 ONLY — NO EXECUTION AUTHORISED.
-- =============================================================================

BEGIN;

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

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '000_create_schemaversions.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 000_create_schemaversions.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '007_users_soft_deactivation.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 007_users_soft_deactivation.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 007_users_soft_deactivation.sql has already been applied.';
        END IF;
    END IF;

    IF to_regclass('public.users') IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: public.users table does not exist.';
    END IF;
END $$;

-- 4. DDL Statements
ALTER TABLE public.users
    ADD COLUMN IF NOT EXISTS deactivatedat TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS deactivatedby UUID NULL;

ALTER TABLE public.users
    ADD CONSTRAINT fk_users_deactivatedby
        FOREIGN KEY (deactivatedby) REFERENCES public.users(id) ON DELETE SET NULL;

-- 5. Postconditions check
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'deactivatedat'
    ) OR NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'users' AND column_name = 'deactivatedby'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: deactivatedat/deactivatedby columns missing on public.users.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_users_deactivatedby'
          AND conrelid = 'public.users'::regclass
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: fk_users_deactivatedby constraint missing.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '007_users_soft_deactivation.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
