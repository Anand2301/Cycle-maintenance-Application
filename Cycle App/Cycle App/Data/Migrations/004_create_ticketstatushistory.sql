-- =============================================================================
-- Migration: 004_create_ticketstatushistory.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Creates public.ticketstatushistory to record genuine, immutable ticket
--    status transitions from implementation onwards.
--    Per approved decision (Section 3.3), the table is created EMPTY:
--    no artificial historical transitions or 21 baseline rows are seeded.
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql and 003_tickets_completion_amount_lock.sql.
--    - public.tickets, public.statuses, and public.users must exist.
--
-- 3. PRECONDITIONS:
--    - 003_tickets_completion_amount_lock.sql is applied.
--    - 004_create_ticketstatushistory.sql is not already applied.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - None. New table created empty (0 rows).
--    - Restrictive deletion behavior (ON DELETE RESTRICT) prevents silent
--      audit-trail destruction if a ticket or status were ever deleted.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: DROP TABLE IF EXISTS public.ticketstatushistory;
--    - After application writes begin: dropping this table permanently destroys
--      ticket status transition audit history. Explicit user approval required.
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

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '003_tickets_completion_amount_lock.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 003_tickets_completion_amount_lock.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '004_create_ticketstatushistory.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 004_create_ticketstatushistory.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 004_create_ticketstatushistory.sql has already been applied.';
        END IF;
    END IF;
END $$;

-- 4. DDL Statements
CREATE TABLE IF NOT EXISTS public.ticketstatushistory (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ticketid UUID NOT NULL,
    fromstatusid UUID NULL,
    tostatusid UUID NOT NULL,
    changedby UUID NULL,
    notes TEXT NULL,
    changedat TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT fk_ticketstatushistory_tickets
        FOREIGN KEY (ticketid) REFERENCES public.tickets(id) ON DELETE RESTRICT,
    CONSTRAINT fk_ticketstatushistory_fromstatus
        FOREIGN KEY (fromstatusid) REFERENCES public.statuses(id) ON DELETE RESTRICT,
    CONSTRAINT fk_ticketstatushistory_tostatus
        FOREIGN KEY (tostatusid) REFERENCES public.statuses(id) ON DELETE RESTRICT,
    CONSTRAINT fk_ticketstatushistory_changedby
        FOREIGN KEY (changedby) REFERENCES public.users(id) ON DELETE SET NULL
);

-- 5. Postconditions check
DO $$
DECLARE
    v_row_count INT;
    v_del_type CHAR;
BEGIN
    IF to_regclass('public.ticketstatushistory') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.ticketstatushistory was not created.';
    END IF;

    SELECT COUNT(*) INTO v_row_count FROM public.ticketstatushistory;
    IF v_row_count <> 0 THEN
        RAISE EXCEPTION 'Postcondition failed: ticketstatushistory must be initially empty, found % rows.', v_row_count;
    END IF;

    SELECT confdeltype INTO v_del_type
    FROM pg_constraint
    WHERE conname = 'fk_ticketstatushistory_tickets'
      AND conrelid = 'public.ticketstatushistory'::regclass;

    IF v_del_type <> 'r' THEN
        RAISE EXCEPTION 'Postcondition failed: fk_ticketstatushistory_tickets ON DELETE action is not RESTRICT.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '004_create_ticketstatushistory.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
