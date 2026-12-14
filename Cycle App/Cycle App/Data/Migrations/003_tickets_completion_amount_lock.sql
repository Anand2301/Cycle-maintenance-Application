-- =============================================================================
-- Migration: 003_tickets_completion_amount_lock.sql
-- =============================================================================
-- 1. PURPOSE AND SCOPE:
--    Extends public.tickets with completion fields (finalamount, completedat,
--    completedby, diagnosis, workperformed, completionnotes), permanent lock
--    flag (islocked), and fk_tickets_createdby.
--    Locks the 6 verified existing Completed tickets (islocked = TRUE) via
--    actual status relationship (statuses.name = 'Completed') while preserving
--    all unavailable historical values as NULL.
--
-- 2. REQUIRED DEPENDENCIES:
--    - 000_create_schemaversions.sql must be applied.
--    - public.statuses and public.users must exist.
--
-- 3. PRECONDITIONS:
--    - 000_create_schemaversions.sql is applied.
--    - 003_tickets_completion_amount_lock.sql is not already applied.
--    - Zero orphaned tickets.createdby references against public.users(id).
--    - Exactly 1 status row with name = 'Completed' exists in public.statuses.
--    - Exactly 6 existing Completed tickets exist in public.tickets; if the
--      count differs from 6, abort safely.
--
-- 6. EXPECTED IMPACT ON EXISTING RECORDS:
--    - All 21 existing tickets receive default islocked = FALSE, then the 6
--      verified Completed tickets are updated to islocked = TRUE.
--    - Unavailable historical fields (finalamount, completedat, completedby,
--      diagnosis, workperformed, completionnotes) remain NULL on those 6 rows.
--    - No unrelated ticket fields (updatedat, updatedby, etc.) are modified.
--
-- 7. ROLLBACK CONSIDERATIONS:
--    - Before application writes begin: drop fk_tickets_createdby,
--      fk_tickets_completedby, chk_tickets_finalamount_non_negative, and
--      added columns.
--    - After application writes begin: dropping completion/amount columns
--      permanently destroys billing and service completion records.
--    - Explicit user approval is required before any rollback execution.
--
-- 8. MANUAL ADMIN ACTION REQUIRED:
--    - None prior to execution, provided Completed ticket count remains 6.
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
    v_orphan_createdby INT;
    v_completed_status_count INT;
    v_completed_ticket_count INT;
BEGIN
    IF v_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum session setting is required (SHA-256).';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.schemaversions WHERE scriptname = '000_create_schemaversions.sql') THEN
        RAISE EXCEPTION 'Dependency failed: 000_create_schemaversions.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '003_tickets_completion_amount_lock.sql';

    IF FOUND THEN
        IF v_existing_checksum <> v_checksum THEN
            RAISE EXCEPTION 'Checksum mismatch for 003_tickets_completion_amount_lock.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 003_tickets_completion_amount_lock.sql has already been applied.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_orphan_createdby
    FROM public.tickets t
    LEFT JOIN public.users u ON t.createdby = u.id
    WHERE t.createdby IS NOT NULL AND u.id IS NULL;

    IF v_orphan_createdby > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % tickets have orphaned createdby references.', v_orphan_createdby;
    END IF;

    SELECT COUNT(*) INTO v_completed_status_count
    FROM public.statuses
    WHERE name = 'Completed';

    IF v_completed_status_count <> 1 THEN
        RAISE EXCEPTION 'Precondition failed: expected exactly 1 Completed status row, found %.', v_completed_status_count;
    END IF;

    SELECT COUNT(*) INTO v_completed_ticket_count
    FROM public.tickets t
    INNER JOIN public.statuses s ON t.statusid = s.id
    WHERE s.name = 'Completed';

    IF v_completed_ticket_count <> 6 THEN
        RAISE EXCEPTION 'Precondition failed: expected exactly 6 existing Completed tickets, found %. Aborting safely.',
            v_completed_ticket_count;
    END IF;
END $$;

-- 4. DDL & DML Statements
ALTER TABLE public.tickets
    ADD COLUMN IF NOT EXISTS finalamount NUMERIC(12,2) NULL,
    ADD COLUMN IF NOT EXISTS completedat TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS completedby UUID NULL,
    ADD COLUMN IF NOT EXISTS diagnosis TEXT NULL,
    ADD COLUMN IF NOT EXISTS workperformed TEXT NULL,
    ADD COLUMN IF NOT EXISTS completionnotes TEXT NULL,
    ADD COLUMN IF NOT EXISTS islocked BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.tickets
    ADD CONSTRAINT chk_tickets_finalamount_non_negative
        CHECK (finalamount IS NULL OR finalamount >= 0),
    ADD CONSTRAINT fk_tickets_completedby
        FOREIGN KEY (completedby) REFERENCES public.users(id) ON DELETE SET NULL,
    ADD CONSTRAINT fk_tickets_createdby
        FOREIGN KEY (createdby) REFERENCES public.users(id) ON DELETE SET NULL;

-- Lock the 6 verified existing Completed tickets without fabricating any historical fields.
DO $$
DECLARE
    v_locked_rows INT;
BEGIN
    UPDATE public.tickets t
    SET islocked = TRUE
    FROM public.statuses s
    WHERE t.statusid = s.id
      AND s.name = 'Completed'
      AND t.islocked = FALSE;

    GET DIAGNOSTICS v_locked_rows = ROW_COUNT;

    IF v_locked_rows <> 6 THEN
        RAISE EXCEPTION 'Execution safeguard failed: expected to lock 6 Completed tickets, locked %.', v_locked_rows;
    END IF;
END $$;

-- 5. Postconditions check
DO $$
DECLARE
    v_locked_completed INT;
    v_locked_non_completed INT;
BEGIN
    SELECT COUNT(*) INTO v_locked_completed
    FROM public.tickets t
    INNER JOIN public.statuses s ON t.statusid = s.id
    WHERE s.name = 'Completed' AND t.islocked = TRUE;

    IF v_locked_completed <> 6 THEN
        RAISE EXCEPTION 'Postcondition failed: expected 6 locked Completed tickets, found %.', v_locked_completed;
    END IF;

    SELECT COUNT(*) INTO v_locked_non_completed
    FROM public.tickets t
    INNER JOIN public.statuses s ON t.statusid = s.id
    WHERE s.name <> 'Completed' AND t.islocked = TRUE;

    IF v_locked_non_completed > 0 THEN
        RAISE EXCEPTION 'Postcondition failed: % non-Completed tickets were unexpectedly locked.', v_locked_non_completed;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'fk_tickets_createdby'
          AND conrelid = 'public.tickets'::regclass
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: fk_tickets_createdby constraint missing.';
    END IF;
END $$;

INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems)
VALUES (
    '003_tickets_completion_amount_lock.sql',
    NULLIF(btrim(current_setting('migration.checksum', true)), ''),
    now(),
    current_user,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT
);

COMMIT;
