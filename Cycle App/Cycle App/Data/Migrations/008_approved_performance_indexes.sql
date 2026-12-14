-- =============================================================================
-- Migration: 008_approved_performance_indexes.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Creates ONLY the 10 approved performance indexes from Phase 02 Section 15.9:
--      1. ix_cycles_customerid
--      2. ix_tickets_customerid
--      3. ix_tickets_cycleid_createdat
--      4. ix_tickets_statusid
--      5. ix_tickets_assigneeid_createdat
--      6. ix_tickets_createdat
--      7. ix_ticketstatushistory_ticketid_changedat
--      8. ix_servicehistory_cycleid_servicedate
--      9. ix_servicehistory_customerid_servicedate
--     10. ix_customers_phonenumber
--    Defers ix_audithistory_entity until audit logging is implemented, and
--    omits redundant servicecatalogue(categoryid) index (covered by
--    uq_servicecatalogue_category_name).
--
-- 2. REQUIRED DEPENDENCIES:
--    - 001, 002a, 003, 004, and 005 must be applied.
--
-- 3. PRECONDITIONS:
--    - 004_create_ticketstatushistory.sql and 005_extend_servicehistory_snapshots.sql
--      (and their upstream dependencies 001, 002a, 003) are applied.
--    - 008_approved_performance_indexes.sql is not already applied.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - None. Read-only query performance improvement; no row data modified.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Safe to drop any of the 10 ix_* indexes via DROP INDEX IF EXISTS.
--    - Explicit user approval is required before any rollback execution.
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

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '004_create_ticketstatushistory.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 004_create_ticketstatushistory.sql is not applied.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '005_extend_servicehistory_snapshots.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 005_extend_servicehistory_snapshots.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '008_approved_performance_indexes.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 008_approved_performance_indexes.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 008_approved_performance_indexes.sql has already been applied.';
        END IF;
    END IF;
END $$;

-- 4. DDL Statements (10 approved indexes only)
CREATE INDEX IF NOT EXISTS ix_cycles_customerid
    ON public.cycles (customerid);

CREATE INDEX IF NOT EXISTS ix_tickets_customerid
    ON public.tickets (customerid);

CREATE INDEX IF NOT EXISTS ix_tickets_cycleid_createdat
    ON public.tickets (cycleid, createdat DESC);

CREATE INDEX IF NOT EXISTS ix_tickets_statusid
    ON public.tickets (statusid);

CREATE INDEX IF NOT EXISTS ix_tickets_assigneeid_createdat
    ON public.tickets (assigneeid, createdat DESC);

CREATE INDEX IF NOT EXISTS ix_tickets_createdat
    ON public.tickets (createdat DESC);

CREATE INDEX IF NOT EXISTS ix_ticketstatushistory_ticketid_changedat
    ON public.ticketstatushistory (ticketid, changedat DESC);

CREATE INDEX IF NOT EXISTS ix_servicehistory_cycleid_servicedate
    ON public.servicehistory (cycleid, servicedate DESC);

CREATE INDEX IF NOT EXISTS ix_servicehistory_customerid_servicedate
    ON public.servicehistory (customerid, servicedate DESC);

CREATE INDEX IF NOT EXISTS ix_customers_phonenumber
    ON public.customers (phonenumber);

-- 5. Postconditions check
DO $$
DECLARE
    v_missing_count INT;
BEGIN
    SELECT COUNT(*) INTO v_missing_count
    FROM (
        VALUES
            ('ix_cycles_customerid'),
            ('ix_tickets_customerid'),
            ('ix_tickets_cycleid_createdat'),
            ('ix_tickets_statusid'),
            ('ix_tickets_assigneeid_createdat'),
            ('ix_tickets_createdat'),
            ('ix_ticketstatushistory_ticketid_changedat'),
            ('ix_servicehistory_cycleid_servicedate'),
            ('ix_servicehistory_customerid_servicedate'),
            ('ix_customers_phonenumber')
    ) AS expected(idx_name)
    LEFT JOIN pg_indexes pgi
        ON pgi.schemaname = 'public'
       AND pgi.indexname = expected.idx_name
    WHERE pgi.indexname IS NULL;

    IF v_missing_count > 0 THEN
        RAISE EXCEPTION 'Postcondition failed: % approved indexes are missing from pg_indexes.', v_missing_count;
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '008_approved_performance_indexes.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
