-- =============================================================================
-- Migration: 006_create_service_catalogue.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Creates Admin-managed, database-backed public.servicecategories and
--    public.servicecatalogue tables with non-negative duration validation.
--    Per approved requirements, NO pricing columns or automatic pricing
--    calculations are included.
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql must be applied.
--    - public.users(id) must exist for fk_servicecatalogue_deactivatedby.
--
-- 3. PRECONDITIONS:
--    - 000_create_schemaversions.sql is applied.
--    - 006_create_service_catalogue.sql is not already applied.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - None. Creates two new empty tables; no existing records modified.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: DROP TABLE IF EXISTS public.servicecatalogue;
--      DROP TABLE IF EXISTS public.servicecategories;
--    - After Admin populates catalogue entries: dropping tables destroys
--      configured service categories and items. Explicit approval required.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - None for schema creation. Admin populates catalogue items after Phase 05.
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
    WHERE scriptname = '006_create_service_catalogue.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 006_create_service_catalogue.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 006_create_service_catalogue.sql has already been applied.';
        END IF;
    END IF;
END $$;

-- 4. DDL Statements
CREATE TABLE IF NOT EXISTS public.servicecategories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(120) NOT NULL,
    description TEXT NULL,
    sortorder INT NOT NULL DEFAULT 0,
    isactive BOOLEAN NOT NULL DEFAULT TRUE,
    createdat TIMESTAMPTZ NOT NULL DEFAULT now(),
    updatedat TIMESTAMPTZ NULL,
    CONSTRAINT uq_servicecategories_name UNIQUE (name)
);

CREATE TABLE IF NOT EXISTS public.servicecatalogue (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    categoryid UUID NOT NULL,
    name VARCHAR(150) NOT NULL,
    description TEXT NULL,
    estimateddurationminutes INT NULL,
    isactive BOOLEAN NOT NULL DEFAULT TRUE,
    createdat TIMESTAMPTZ NOT NULL DEFAULT now(),
    updatedat TIMESTAMPTZ NULL,
    deactivatedat TIMESTAMPTZ NULL,
    deactivatedby UUID NULL,
    CONSTRAINT fk_servicecatalogue_category
        FOREIGN KEY (categoryid) REFERENCES public.servicecategories(id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicecatalogue_deactivatedby
        FOREIGN KEY (deactivatedby) REFERENCES public.users(id) ON DELETE SET NULL,
    CONSTRAINT chk_servicecatalogue_duration_non_negative
        CHECK (estimateddurationminutes IS NULL OR estimateddurationminutes >= 0),
    CONSTRAINT uq_servicecatalogue_category_name UNIQUE (categoryid, name)
);

-- 5. Postconditions check
DO $$
BEGIN
    IF to_regclass('public.servicecategories') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.servicecategories was not created.';
    END IF;

    IF to_regclass('public.servicecatalogue') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.servicecatalogue was not created.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_servicecatalogue_duration_non_negative'
          AND conrelid = 'public.servicecatalogue'::regclass
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: duration check constraint missing on servicecatalogue.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '006_create_service_catalogue.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
