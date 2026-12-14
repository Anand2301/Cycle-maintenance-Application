-- =============================================================================
-- Migration: 002a_cycles_nullable_brand_specs_ownership.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Stage A of the approved bicycle schema evolution:
--    - Adds nullable brand VARCHAR(100) NULL (no automatic 'Unknown' backfill).
--    - Adds 7 optional specification columns (type, color, framenumber,
--      framesize, wheelsize, material, purchasedate).
--    - Adds soft-deactivation metadata (deactivatedat, deactivatedby).
--    - Sets cycles.customerid NOT NULL and updates fk_cycles_customers from
--      ON DELETE SET NULL to ON DELETE RESTRICT.
--    - Preserves existing ux_cycles_serialnumber partial unique index.
--    - Keeps cycles.brand and cycles.serialnumber NULL-tolerant until verified
--      backfill and API readiness (002b).
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql and 001_customers_type_soft_deactivation.sql.
--    - Verified existing FK name: fk_cycles_customers.
--
-- 3. PRECONDITIONS:
--    - 001_customers_type_soft_deactivation.sql is applied.
--    - 002a_cycles_nullable_brand_specs_ownership.sql is not already applied.
--    - Zero rows in public.cycles have customerid IS NULL.
--    - Zero orphaned customerid values in public.cycles.
--    - Verified FK fk_cycles_customers exists on public.cycles.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - All 19 existing cycle rows remain intact with brand = NULL and all
--      optional spec / deactivation columns = NULL.
--    - Deleting a customer who owns cycles is now blocked (ON DELETE RESTRICT).
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: restore fk_cycles_customers to
--      ON DELETE SET NULL, ALTER COLUMN customerid DROP NOT NULL, and drop
--      added columns and fk_cycles_deactivatedby.
--    - After application writes begin: dropping brand/spec columns destroys
--      newly entered bicycle data. Explicit user approval required.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - None prior to 002a or subsequent migrations 003..008.
--    - Existing 19 bicycle records retain brand = NULL (no placeholder or
--      'Unknown' backfill). Admin brand verification is NOT a prerequisite.
--    - Phase 03 backend API will require Brand for newly created bicycles.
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
    v_null_customer_count INT;
    v_orphan_customer_count INT;
BEGIN
    IF v_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum session setting is required (SHA-256).';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '001_customers_type_soft_deactivation.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 001_customers_type_soft_deactivation.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '002a_cycles_nullable_brand_specs_ownership.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 002a_cycles_nullable_brand_specs_ownership.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 002a_cycles_nullable_brand_specs_ownership.sql has already been applied.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_null_customer_count
    FROM public.cycles
    WHERE customerid IS NULL;

    IF v_null_customer_count > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % cycle rows have NULL customerid.', v_null_customer_count;
    END IF;

    SELECT COUNT(*) INTO v_orphan_customer_count
    FROM public.cycles cy
    LEFT JOIN public.customers c ON cy.customerid = c.id
    WHERE c.id IS NULL;

    IF v_orphan_customer_count > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % cycle rows reference missing customers.', v_orphan_customer_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_cycles_customers'
          AND conrelid = 'public.cycles'::regclass
    ) THEN
        RAISE EXCEPTION 'Precondition failed: expected constraint fk_cycles_customers not found on public.cycles.';
    END IF;
END $$;

-- 4. DDL Statements
ALTER TABLE public.cycles
    ADD COLUMN IF NOT EXISTS brand VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS type VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS color VARCHAR(50) NULL,
    ADD COLUMN IF NOT EXISTS framenumber VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS framesize VARCHAR(50) NULL,
    ADD COLUMN IF NOT EXISTS wheelsize VARCHAR(50) NULL,
    ADD COLUMN IF NOT EXISTS material VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS purchasedate DATE NULL,
    ADD COLUMN IF NOT EXISTS deactivatedat TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS deactivatedby UUID NULL;

ALTER TABLE public.cycles
    ALTER COLUMN customerid SET NOT NULL;

ALTER TABLE public.cycles
    DROP CONSTRAINT fk_cycles_customers,
    ADD CONSTRAINT fk_cycles_customers
        FOREIGN KEY (customerid) REFERENCES public.customers(id) ON DELETE RESTRICT,
    ADD CONSTRAINT fk_cycles_deactivatedby
        FOREIGN KEY (deactivatedby) REFERENCES public.users(id) ON DELETE SET NULL;

-- 5. Postconditions check
DO $$
DECLARE
    v_is_nullable TEXT;
    v_del_type CHAR;
BEGIN
    SELECT is_nullable INTO v_is_nullable
    FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'cycles' AND column_name = 'customerid';

    IF v_is_nullable <> 'NO' THEN
        RAISE EXCEPTION 'Postcondition failed: cycles.customerid is still nullable.';
    END IF;

    SELECT is_nullable INTO v_is_nullable
    FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'cycles' AND column_name = 'brand';

    IF v_is_nullable <> 'YES' THEN
        RAISE EXCEPTION 'Postcondition failed: cycles.brand must remain nullable in 002a.';
    END IF;

    SELECT confdeltype INTO v_del_type
    FROM pg_constraint
    WHERE conname = 'fk_cycles_customers' AND conrelid = 'public.cycles'::regclass;

    IF v_del_type <> 'r' THEN
        RAISE EXCEPTION 'Postcondition failed: fk_cycles_customers ON DELETE action is not RESTRICT (got %).', v_del_type;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes
        WHERE schemaname = 'public' AND tablename = 'cycles' AND indexname = 'ux_cycles_serialnumber'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: existing ux_cycles_serialnumber index is missing.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '002a_cycles_nullable_brand_specs_ownership.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
