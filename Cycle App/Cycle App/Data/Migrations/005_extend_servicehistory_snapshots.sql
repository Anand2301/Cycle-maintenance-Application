-- =============================================================================
-- Migration: 005_extend_servicehistory_snapshots.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Extends public.servicehistory with immutable completion snapshot columns
--    (customername, customerphone, cyclebrand, cyclemodel, cycleserialnumber,
--    technicianname, finalamount, diagnosis, workperformed, completionnotes),
--    adds customerid with ON DELETE RESTRICT, preserves existing FKs, and
--    creates ux_servicehistory_ticketid to prevent duplicate completion records.
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql and 003_tickets_completion_amount_lock.sql.
--    - public.customers, public.cycles, public.statuses, public.users,
--      and public.tickets must exist.
--
-- 3. PRECONDITIONS:
--    - 003_tickets_completion_amount_lock.sql is applied.
--    - 005_extend_servicehistory_snapshots.sql is not already applied.
--    - No duplicate non-null ticketid rows exist in public.servicehistory.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - public.servicehistory currently holds 0 rows; zero data migration or
--      conflict risk.
--    - Preserves existing FKs: fk_servicehistory_cycles, fk_servicehistory_status,
--      fk_servicehistory_technician (ON DELETE SET NULL), fk_servicehistory_tickets
--      (ON DELETE SET NULL).
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: drop ux_servicehistory_ticketid,
--      fk_servicehistory_customers, chk_servicehistory_finalamount_non_negative,
--      and added columns.
--    - After application writes begin: dropping snapshot columns permanently
--      destroys immutable historical service records. Explicit approval required.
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
    v_dup_ticket_count INT;
BEGIN
    IF v_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum session setting is required (SHA-256).';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '003_tickets_completion_amount_lock.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 003_tickets_completion_amount_lock.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '005_extend_servicehistory_snapshots.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 005_extend_servicehistory_snapshots.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 005_extend_servicehistory_snapshots.sql has already been applied.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_dup_ticket_count
    FROM (
        SELECT ticketid
        FROM public.servicehistory
        WHERE ticketid IS NOT NULL
        GROUP BY ticketid
        HAVING COUNT(*) > 1
    ) dup;

    IF v_dup_ticket_count > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % duplicate ticketid groups found in servicehistory.', v_dup_ticket_count;
    END IF;
END $$;

-- 4. DDL Statements
ALTER TABLE public.servicehistory
    ADD COLUMN IF NOT EXISTS customerid UUID NULL,
    ADD COLUMN IF NOT EXISTS finalamount NUMERIC(12,2) NULL,
    ADD COLUMN IF NOT EXISTS diagnosis TEXT NULL,
    ADD COLUMN IF NOT EXISTS workperformed TEXT NULL,
    ADD COLUMN IF NOT EXISTS completionnotes TEXT NULL,
    ADD COLUMN IF NOT EXISTS customername VARCHAR(200) NULL,
    ADD COLUMN IF NOT EXISTS customerphone VARCHAR(20) NULL,
    ADD COLUMN IF NOT EXISTS cyclebrand VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS cyclemodel VARCHAR(150) NULL,
    ADD COLUMN IF NOT EXISTS cycleserialnumber VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS technicianname VARCHAR(200) NULL;

ALTER TABLE public.servicehistory
    ADD CONSTRAINT chk_servicehistory_finalamount_non_negative
        CHECK (finalamount IS NULL OR finalamount >= 0),
    ADD CONSTRAINT fk_servicehistory_customers
        FOREIGN KEY (customerid) REFERENCES public.customers(id) ON DELETE RESTRICT;

CREATE UNIQUE INDEX IF NOT EXISTS ux_servicehistory_ticketid
    ON public.servicehistory (ticketid)
    WHERE ticketid IS NOT NULL;

-- 5. Postconditions check
DO $$
DECLARE
    v_del_type CHAR;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_indexes
        WHERE schemaname = 'public'
          AND tablename = 'servicehistory'
          AND indexname = 'ux_servicehistory_ticketid'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: ux_servicehistory_ticketid index missing.';
    END IF;

    SELECT confdeltype INTO v_del_type
    FROM pg_constraint
    WHERE conname = 'fk_servicehistory_customers'
      AND conrelid = 'public.servicehistory'::regclass;

    IF v_del_type <> 'r' THEN
        RAISE EXCEPTION 'Postcondition failed: fk_servicehistory_customers ON DELETE action is not RESTRICT.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '005_extend_servicehistory_snapshots.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
