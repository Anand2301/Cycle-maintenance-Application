-- =============================================================================
-- Migration: 001_customers_type_soft_deactivation.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Extends public.customers with customer classification (WalkIn / Appointment)
--    and soft-deactivation audit metadata (deactivatedat, deactivatedby).
--    Preserves all existing customer records and does NOT add unique constraints
--    on phonenumber or email (pending Admin duplicate review).
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql must be applied.
--    - public.users(id) must exist for fk_customers_deactivatedby.
--
-- 3. PRECONDITIONS:
--    - public.schemaversions exists and 000_create_schemaversions.sql is recorded.
--    - 001_customers_type_soft_deactivation.sql is not already applied (checksum verified).
--    - public.customers table exists.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - All 22 existing customer rows receive customertype = 'WalkIn',
--      deactivatedat = NULL, deactivatedby = NULL.
--    - Existing duplicate phone/email records are preserved untouched.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: DROP CONSTRAINT fk_customers_deactivatedby,
--      DROP CONSTRAINT chk_customers_customertype, DROP COLUMN customertype,
--      deactivatedat, deactivatedby.
--    - After application writes begin: dropping customertype or deactivation
--      metadata permanently destroys customer classification and audit data.
--    - Explicit user approval is required before any rollback execution.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - Review duplicate customer phone numbers and emails separately using
--      Data/Validation/02_data_integrity_and_review_checks.sql.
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

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: public.schemaversions does not exist. Apply 000 first.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '000_create_schemaversions.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 000_create_schemaversions.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '001_customers_type_soft_deactivation.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 001_customers_type_soft_deactivation.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 001_customers_type_soft_deactivation.sql has already been applied.';
        END IF;
    END IF;

    IF to_regclass('public.customers') IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: public.customers table does not exist.';
    END IF;
END $$;

-- 4. DDL Statements
ALTER TABLE public.customers
    ADD COLUMN IF NOT EXISTS customertype VARCHAR(30) NOT NULL DEFAULT 'WalkIn',
    ADD COLUMN IF NOT EXISTS deactivatedat TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS deactivatedby UUID NULL;

ALTER TABLE public.customers
    ADD CONSTRAINT chk_customers_customertype
        CHECK (customertype IN ('WalkIn', 'Appointment')),
    ADD CONSTRAINT fk_customers_deactivatedby
        FOREIGN KEY (deactivatedby) REFERENCES public.users(id) ON DELETE SET NULL;

-- 5. Postconditions check
DO $$
DECLARE
    v_invalid_count INT;
BEGIN
    SELECT COUNT(*) INTO v_invalid_count
    FROM public.customers
    WHERE customertype IS NULL
       OR customertype NOT IN ('WalkIn', 'Appointment');

    IF v_invalid_count > 0 THEN
        RAISE EXCEPTION 'Postcondition failed: % customer rows have invalid customertype.', v_invalid_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_customers_deactivatedby'
          AND conrelid = 'public.customers'::regclass
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: fk_customers_deactivatedby constraint missing.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '001_customers_type_soft_deactivation.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
