-- =============================================================================
-- Migration: 20261214_02_R631_TicketsCompletionAndLock.sql
-- Target Baseline: Revision 6.3.1 (Phase 1 Final) — cycle-maintenance
-- Revision: Phase 02.4.2 Final
-- =============================================================================
-- 1. PURPOSE:
--    Adds completion and permanent-lock columns to public.Tickets:
--      - FinalAmount (NUMERIC(12,2) NULL, finite and >= 0; 0.00 is valid, NaN/Inf rejected)
--      - CompletedBy (UUID NULL, FK -> public.Users(Id) ON DELETE RESTRICT)
--      - Diagnosis (TEXT NULL, optional)
--      - WorkPerformed (TEXT NULL, optional)
--      - CompletionNotes (TEXT NULL, optional)
--      - IsLocked (BOOLEAN NOT NULL DEFAULT FALSE)
--    Adds BEFORE INSERT OR UPDATE trigger trg_enforce_ticket_completion_lock_trigger
--    enforcing bidirectional completion/lock integrity, required AssigneeId,
--    FinalAmount, CompletedAt, CompletedBy, and permanent immutability.
-- 2. EXECUTION WARNING:
--    - DO NOT EXECUTE WITHOUT EXPLICIT USER APPROVAL.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_dep_checksum TEXT;
    v_completed_status_count INT;
    v_unexpected_cols INT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_01_R631_CreateSchemaVersions.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261214_01_R631_CreateSchemaVersions.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_02_R631_TicketsCompletionAndLock.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261214_02_R631_TicketsCompletionAndLock.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261214_02_R631_TicketsCompletionAndLock.sql is already applied.';
        END IF;
    END IF;

    IF to_regprocedure('public.trg_enforce_ticket_completion_lock()') IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: function public.trg_enforce_ticket_completion_lock() already exists unexpectedly.';
    END IF;

    SELECT COUNT(*) INTO v_completed_status_count
    FROM public.statuses
    WHERE name = 'Completed' AND isactive = TRUE;

    IF v_completed_status_count <> 1 THEN
        RAISE EXCEPTION 'Precondition failed: expected exactly 1 active Completed status in public.statuses, found %.', v_completed_status_count;
    END IF;

    SELECT COUNT(*) INTO v_unexpected_cols
    FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'tickets'
      AND column_name IN ('finalamount', 'completedby', 'diagnosis', 'workperformed', 'completionnotes', 'islocked');

    IF v_unexpected_cols > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % target completion/lock columns already exist unexpectedly on public.tickets.', v_unexpected_cols;
    END IF;
END $$;

-- DDL: Add completion and lock columns
ALTER TABLE public.Tickets
    ADD COLUMN FinalAmount NUMERIC(12, 2) NULL,
    ADD COLUMN CompletedBy UUID NULL,
    ADD COLUMN Diagnosis TEXT NULL,
    ADD COLUMN WorkPerformed TEXT NULL,
    ADD COLUMN CompletionNotes TEXT NULL,
    ADD COLUMN IsLocked BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.Tickets
    ADD CONSTRAINT chk_tickets_finalamount_non_negative
        CHECK (
            FinalAmount IS NULL OR (
                FinalAmount NOT IN ('NaN'::NUMERIC, 'Infinity'::NUMERIC, '-Infinity'::NUMERIC)
                AND FinalAmount >= 0
            )
        ),
    ADD CONSTRAINT fk_tickets_completedby
        FOREIGN KEY (CompletedBy) REFERENCES public.Users(Id) ON DELETE RESTRICT;

-- Database-level permanent completion & lock enforcement (INSERT and UPDATE)
CREATE FUNCTION public.trg_enforce_ticket_completion_lock()
RETURNS TRIGGER AS $$
DECLARE
    v_completed_status_id UUID;
    v_completed_count INT;
BEGIN
    SELECT COUNT(*) INTO v_completed_count
    FROM public.Statuses
    WHERE Name = 'Completed' AND IsActive = TRUE;

    IF v_completed_count <> 1 THEN
        RAISE EXCEPTION 'Configuration error: expected exactly 1 active Completed status row, found %.', v_completed_count;
    END IF;

    SELECT Id INTO STRICT v_completed_status_id
    FROM public.Statuses
    WHERE Name = 'Completed' AND IsActive = TRUE;

    IF NEW.FinalAmount IS NOT NULL THEN
        IF NEW.FinalAmount IN ('NaN'::NUMERIC, 'Infinity'::NUMERIC, '-Infinity'::NUMERIC) OR NEW.FinalAmount < 0 THEN
            RAISE EXCEPTION 'FinalAmount must be a finite non-negative numeric value.';
        END IF;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF OLD.IsLocked = TRUE THEN
            RAISE EXCEPTION 'Ticket % is permanently locked after completion and cannot be modified, unlocked, or reopened.', OLD.Id;
        END IF;

        IF OLD.StatusId = v_completed_status_id THEN
            RAISE EXCEPTION 'Completed ticket % cannot be reopened or modified.', OLD.Id;
        END IF;
    END IF;

    -- Bidirectional integrity: Completed <-> IsLocked, plus required completion fields
    IF NEW.IsLocked = TRUE AND NEW.StatusId IS DISTINCT FROM v_completed_status_id THEN
        RAISE EXCEPTION 'Ticket % cannot be locked unless its status is Completed.', NEW.Id;
    END IF;

    IF NEW.StatusId = v_completed_status_id AND NEW.IsLocked IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'Ticket % with Completed status must be permanently locked (IsLocked = TRUE).', NEW.Id;
    END IF;

    IF NEW.StatusId = v_completed_status_id OR NEW.IsLocked = TRUE THEN
        IF NEW.AssigneeId IS NULL THEN
            RAISE EXCEPTION 'Completed ticket % requires an assigned technician (AssigneeId).', NEW.Id;
        END IF;

        IF NEW.FinalAmount IS NULL THEN
            RAISE EXCEPTION 'Completed ticket % requires a finite non-negative FinalAmount (0.00 is valid).', NEW.Id;
        END IF;

        IF NEW.CompletedAt IS NULL THEN
            RAISE EXCEPTION 'Completed ticket % requires a CompletedAt timestamp.', NEW.Id;
        END IF;

        IF NEW.CompletedBy IS NULL THEN
            RAISE EXCEPTION 'Completed ticket % requires CompletedBy (completing employee).', NEW.Id;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_enforce_ticket_completion_lock_trigger
    BEFORE INSERT OR UPDATE ON public.Tickets
    FOR EACH ROW
    EXECUTE FUNCTION public.trg_enforce_ticket_completion_lock();

-- Postconditions
DO $$
DECLARE
    v_del_type CHAR;
    v_trig_def TEXT;
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'tickets' AND column_name = 'finalamount'
          AND data_type = 'numeric' AND numeric_precision = 12 AND numeric_scale = 2 AND is_nullable = 'YES'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: tickets.finalamount definition mismatch.';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'tickets' AND column_name = 'islocked'
          AND data_type = 'boolean' AND is_nullable = 'NO'
    ) THEN
        RAISE EXCEPTION 'Postcondition failed: tickets.islocked definition mismatch.';
    END IF;

    SELECT confdeltype INTO v_del_type
    FROM pg_constraint
    WHERE conrelid = 'public.tickets'::regclass AND conname = 'fk_tickets_completedby';

    IF v_del_type <> 'r' THEN
        RAISE EXCEPTION 'Postcondition failed: fk_tickets_completedby must be ON DELETE RESTRICT (got %).', v_del_type;
    END IF;

    SELECT pg_get_triggerdef(oid) INTO v_trig_def
    FROM pg_trigger
    WHERE tgrelid = 'public.tickets'::regclass
      AND tgname = 'trg_enforce_ticket_completion_lock_trigger'
      AND tgenabled = 'O';

    IF v_trig_def IS NULL OR v_trig_def NOT ILIKE '%BEFORE INSERT OR UPDATE%' THEN
        RAISE EXCEPTION 'Postcondition failed: trg_enforce_ticket_completion_lock_trigger missing or not BEFORE INSERT OR UPDATE.';
    END IF;
END $$;

INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
VALUES (
    '20261214_02_R631_TicketsCompletionAndLock.sql',
    lower(btrim(current_setting('migration.checksum', true))),
    NOW(),
    CURRENT_USER,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT,
    'Revision 6.3.1 delta 02: Tickets completion fields, NaN guard, FK RESTRICT, and INSERT/UPDATE lock trigger'
);

COMMIT;
