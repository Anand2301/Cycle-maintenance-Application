-- =============================================================================
-- Migration: 002b_cycles_enforce_not_null.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Phase 02.2A Revised Scope:
--    Evaluates and enforces NOT NULL on public.cycles.serialnumber ONLY,
--    independently of cycles.brand.
--    - Per approved Phase 02.2A decision, public.cycles.brand MUST REMAIN
--      NULLABLE until a separately reviewed migration is approved.
--    - Do NOT enforce brand NOT NULL here or via any CHECK/workaround.
--    - Execute serialnumber NOT NULL ONLY after:
--        (a) Zero NULL/empty serialnumber rows exist in public.cycles, AND
--        (b) Backend Cycle API validation (CreateCycleRequest.cs and
--            CreateCycleValidator.cs) requires non-empty SerialNumber.
--    - Current Status: DEFERRED (CreateCycleRequest.SerialNumber is still
--      string? and CreateCycleValidator allows null/empty values).
--
-- 2. REQUIRED DEPENDENCIES:
--    - 002a_cycles_nullable_brand_specs_ownership.sql must be applied.
--    - Phase 03 Cycle API validation requiring SerialNumber must be deployed.
--
-- 3. PRECONDITIONS:
--    - 002a_cycles_nullable_brand_specs_ownership.sql is applied.
--    - 002b_cycles_enforce_not_null.sql is not already applied.
--    - Zero rows in public.cycles have serialnumber IS NULL or empty/whitespace.
--    - Existing ux_cycles_serialnumber partial unique index is intact.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - No row data changes; enforces schema-level NOT NULL constraint on
--      cycles.serialnumber only. cycles.brand remains NULL-tolerant.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - ALTER TABLE public.cycles ALTER COLUMN serialnumber DROP NOT NULL;
--    - Explicit user approval is required before any rollback execution.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - None for brand (brand remains nullable).
--    - Confirm Phase 03 Cycle API deployment requiring SerialNumber before
--      executing this migration.
--
-- 9. EXPLICIT EXECUTION WARNING:
--    - DO NOT EXECUTE THIS SCRIPT WITHOUT EXPLICIT USER APPROVAL.
--    - DEFERRED PENDING PHASE 03 CYCLE API SERIALNUMBER VALIDATION.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_app_migrations'));

-- 3. Preconditions check
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_null_serial_count INT;
BEGIN
    IF v_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum session setting is required (SHA-256).';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '002a_cycles_nullable_brand_specs_ownership.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 002a_cycles_nullable_brand_specs_ownership.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '002b_cycles_enforce_not_null.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 002b_cycles_enforce_not_null.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 002b_cycles_enforce_not_null.sql has already been applied.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_null_serial_count
    FROM public.cycles
    WHERE serialnumber IS NULL OR btrim(serialnumber) = '';

    IF v_null_serial_count > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % cycle rows still have NULL or empty serialnumber.', v_null_serial_count;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes
        WHERE schemaname = 'public' AND tablename = 'cycles' AND indexname = 'ux_cycles_serialnumber'
    ) THEN
        RAISE EXCEPTION 'Precondition failed: existing ux_cycles_serialnumber index is missing.';
    END IF;
END $$;

-- 4. DDL Statements (serialnumber ONLY; brand remains NULLABLE)
ALTER TABLE public.cycles
    ALTER COLUMN serialnumber SET NOT NULL;

-- 5. Postconditions check
DO $$
DECLARE
    v_brand_nullable TEXT;
    v_serial_nullable TEXT;
BEGIN
    SELECT is_nullable INTO v_brand_nullable
    FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'cycles' AND column_name = 'brand';

    SELECT is_nullable INTO v_serial_nullable
    FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'cycles' AND column_name = 'serialnumber';

    IF v_brand_nullable <> 'YES' THEN
        RAISE EXCEPTION 'Postcondition failed: cycles.brand must remain nullable (got %).', v_brand_nullable;
    END IF;

    IF v_serial_nullable <> 'NO' THEN
        RAISE EXCEPTION 'Postcondition failed: cycles.serialnumber is still nullable (%).', v_serial_nullable;
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '002b_cycles_enforce_not_null.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
