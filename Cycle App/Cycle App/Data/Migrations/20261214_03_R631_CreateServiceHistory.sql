-- =============================================================================
-- Migration: 20261214_03_R631_CreateServiceHistory.sql
-- Target Baseline: Revision 6.3.1 (Phase 1 Final) — cycle-maintenance
-- Revision: Phase 02.4.2 Final
-- =============================================================================
-- 1. PURPOSE:
--    Creates public.ServiceHistory to store permanent, immutable completion
--    snapshots for completed & locked service tickets.
--    - All FKs use ON DELETE RESTRICT.
--    - Snapshot column lengths match canonical source tables (CustomerProfiles
--      Name VARCHAR(200), PhoneNumber VARCHAR(20); Cycles Brand VARCHAR(100),
--      Model VARCHAR(150), SerialNumber VARCHAR(100); Users FirstName+LastName
--      up to 201 chars -> VARCHAR(255)).
--    - BEFORE INSERT trigger validates Completed + IsLocked, ServiceDate = CompletedAt,
--      CustomerId, CycleId, FinalAmount, CompletedBy, TechnicianId, and
--      ticket-derived text fields (ServiceDescription, Diagnosis, WorkPerformed,
--      CompletionNotes).
--    - BEFORE UPDATE OR DELETE trigger enforces permanent immutability.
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
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_02_R631_TicketsCompletionAndLock.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261214_02_R631_TicketsCompletionAndLock.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_03_R631_CreateServiceHistory.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261214_03_R631_CreateServiceHistory.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261214_03_R631_CreateServiceHistory.sql is already applied.';
        END IF;
    END IF;

    IF to_regclass('public.servicehistory') IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: public.servicehistory already exists unexpectedly.';
    END IF;

    IF to_regprocedure('public.trg_validate_service_history_insert()') IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: function public.trg_validate_service_history_insert() already exists unexpectedly.';
    END IF;

    IF to_regprocedure('public.trg_prevent_service_history_tamper()') IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: function public.trg_prevent_service_history_tamper() already exists unexpectedly.';
    END IF;
END $$;

-- DDL: Create ServiceHistory snapshot table
CREATE TABLE public.ServiceHistory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL,
    CycleId UUID NOT NULL,
    CustomerId UUID NOT NULL,
    TechnicianId UUID NULL,
    CompletedBy UUID NOT NULL,
    StatusId UUID NOT NULL,
    FinalAmount NUMERIC(12, 2) NOT NULL,
    ServiceDescription TEXT NULL,
    Diagnosis TEXT NULL,
    WorkPerformed TEXT NULL,
    CompletionNotes TEXT NULL,
    ServiceNotes TEXT NULL,
    ServiceDate TIMESTAMPTZ NOT NULL,
    NextServiceDate TIMESTAMPTZ NULL,
    -- Immutable point-in-time snapshot fields
    CustomerName VARCHAR(200) NOT NULL,
    CustomerPhone VARCHAR(20) NOT NULL,
    CycleBrand VARCHAR(100) NULL,
    CycleModel VARCHAR(150) NOT NULL,
    CycleSerialNumber VARCHAR(100) NULL,
    TechnicianName VARCHAR(255) NULL,
    CompletedByName VARCHAR(255) NOT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT fk_servicehistory_tickets
        FOREIGN KEY (TicketId) REFERENCES public.Tickets(Id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicehistory_cycles
        FOREIGN KEY (CycleId) REFERENCES public.Cycles(Id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicehistory_customerprofiles
        FOREIGN KEY (CustomerId) REFERENCES public.CustomerProfiles(Id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicehistory_technician
        FOREIGN KEY (TechnicianId) REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicehistory_completedby
        FOREIGN KEY (CompletedBy) REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CONSTRAINT fk_servicehistory_statuses
        FOREIGN KEY (StatusId) REFERENCES public.Statuses(Id) ON DELETE RESTRICT,
    CONSTRAINT chk_servicehistory_finalamount_non_negative
        CHECK (
            FinalAmount NOT IN ('NaN'::NUMERIC, 'Infinity'::NUMERIC, '-Infinity'::NUMERIC)
            AND FinalAmount >= 0
        ),
    CONSTRAINT chk_servicehistory_snapshot_non_empty
        CHECK (
            char_length(btrim(CustomerName)) > 0 AND
            char_length(btrim(CustomerPhone)) > 0 AND
            char_length(btrim(CycleModel)) > 0 AND
            char_length(btrim(CompletedByName)) > 0
        )
);

-- Duplicate completion prevention + lookup indexes
CREATE UNIQUE INDEX ux_servicehistory_ticketid
    ON public.ServiceHistory (TicketId);

CREATE INDEX ix_servicehistory_cycleid_servicedate
    ON public.ServiceHistory (CycleId, ServiceDate DESC);

CREATE INDEX ix_servicehistory_customerid_servicedate
    ON public.ServiceHistory (CustomerId, ServiceDate DESC);

CREATE INDEX ix_servicehistory_technicianid_servicedate
    ON public.ServiceHistory (TechnicianId, ServiceDate DESC)
    WHERE TechnicianId IS NOT NULL;

-- Database-level INSERT validation
CREATE FUNCTION public.trg_validate_service_history_insert()
RETURNS TRIGGER AS $$
DECLARE
    v_completed_status_id UUID;
    v_completed_count INT;
    v_ticket RECORD;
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

    SELECT Id, CustomerId, CycleId, StatusId, IsLocked, FinalAmount, CompletedAt, CompletedBy, AssigneeId,
           Description, Diagnosis, WorkPerformed, CompletionNotes
    INTO v_ticket
    FROM public.Tickets
    WHERE Id = NEW.TicketId;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'ServiceHistory requires an existing Ticket (%).', NEW.TicketId;
    END IF;

    IF v_ticket.StatusId IS DISTINCT FROM v_completed_status_id OR v_ticket.IsLocked IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'ServiceHistory can only be created for Completed and permanently locked tickets (Ticket %).', NEW.TicketId;
    END IF;

    IF NEW.StatusId IS DISTINCT FROM v_completed_status_id THEN
        RAISE EXCEPTION 'ServiceHistory StatusId must match Completed status for Ticket %.', NEW.TicketId;
    END IF;

    IF NEW.CustomerId IS DISTINCT FROM v_ticket.CustomerId THEN
        RAISE EXCEPTION 'ServiceHistory CustomerId does not match Ticket % CustomerId.', NEW.TicketId;
    END IF;

    IF NEW.CycleId IS DISTINCT FROM v_ticket.CycleId THEN
        RAISE EXCEPTION 'ServiceHistory CycleId does not match Ticket % CycleId.', NEW.TicketId;
    END IF;

    IF NEW.FinalAmount IS DISTINCT FROM v_ticket.FinalAmount THEN
        RAISE EXCEPTION 'ServiceHistory FinalAmount (%) does not match Ticket % FinalAmount (%).',
            NEW.FinalAmount, NEW.TicketId, v_ticket.FinalAmount;
    END IF;

    IF NEW.ServiceDate IS DISTINCT FROM v_ticket.CompletedAt THEN
        RAISE EXCEPTION 'ServiceHistory ServiceDate (%) must match Ticket % CompletedAt (%).',
            NEW.ServiceDate, NEW.TicketId, v_ticket.CompletedAt;
    END IF;

    IF NEW.CompletedBy IS DISTINCT FROM v_ticket.CompletedBy THEN
        RAISE EXCEPTION 'ServiceHistory CompletedBy does not match Ticket % CompletedBy.', NEW.TicketId;
    END IF;

    IF NEW.TechnicianId IS DISTINCT FROM v_ticket.AssigneeId THEN
        RAISE EXCEPTION 'ServiceHistory TechnicianId does not match Ticket % AssigneeId.', NEW.TicketId;
    END IF;

    IF NEW.ServiceDescription IS DISTINCT FROM v_ticket.Description THEN
        RAISE EXCEPTION 'ServiceHistory ServiceDescription does not match Ticket % Description.', NEW.TicketId;
    END IF;

    IF NEW.Diagnosis IS DISTINCT FROM v_ticket.Diagnosis THEN
        RAISE EXCEPTION 'ServiceHistory Diagnosis does not match Ticket % Diagnosis.', NEW.TicketId;
    END IF;

    IF NEW.WorkPerformed IS DISTINCT FROM v_ticket.WorkPerformed THEN
        RAISE EXCEPTION 'ServiceHistory WorkPerformed does not match Ticket % WorkPerformed.', NEW.TicketId;
    END IF;

    IF NEW.CompletionNotes IS DISTINCT FROM v_ticket.CompletionNotes THEN
        RAISE EXCEPTION 'ServiceHistory CompletionNotes does not match Ticket % CompletionNotes.', NEW.TicketId;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_validate_service_history_insert_trigger
    BEFORE INSERT ON public.ServiceHistory
    FOR EACH ROW
    EXECUTE FUNCTION public.trg_validate_service_history_insert();

-- Immutability trigger
CREATE FUNCTION public.trg_prevent_service_history_tamper()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'ServiceHistory snapshot records are permanently immutable and cannot be updated or deleted.';
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_prevent_service_history_tamper_trigger
    BEFORE UPDATE OR DELETE ON public.ServiceHistory
    FOR EACH ROW
    EXECUTE FUNCTION public.trg_prevent_service_history_tamper();

-- Postconditions
DO $$
DECLARE
    v_restrict_fk_count INT;
    v_idx_count INT;
    v_trig_count INT;
BEGIN
    IF to_regclass('public.servicehistory') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: public.servicehistory was not created.';
    END IF;

    SELECT COUNT(*) INTO v_restrict_fk_count
    FROM pg_constraint
    WHERE conrelid = 'public.servicehistory'::regclass
      AND contype = 'f'
      AND confdeltype = 'r';

    IF v_restrict_fk_count <> 6 THEN
        RAISE EXCEPTION 'Postcondition failed: expected 6 ON DELETE RESTRICT FKs on ServiceHistory, found %.', v_restrict_fk_count;
    END IF;

    SELECT COUNT(*) INTO v_idx_count
    FROM pg_indexes
    WHERE schemaname = 'public'
      AND tablename = 'servicehistory'
      AND indexname IN (
          'ux_servicehistory_ticketid',
          'ix_servicehistory_cycleid_servicedate',
          'ix_servicehistory_customerid_servicedate',
          'ix_servicehistory_technicianid_servicedate'
      );

    IF v_idx_count <> 4 THEN
        RAISE EXCEPTION 'Postcondition failed: expected 4 ServiceHistory indexes, found %.', v_idx_count;
    END IF;

    SELECT COUNT(*) INTO v_trig_count
    FROM pg_trigger
    WHERE tgrelid = 'public.servicehistory'::regclass
      AND tgname IN ('trg_validate_service_history_insert_trigger', 'trg_prevent_service_history_tamper_trigger')
      AND tgenabled = 'O';

    IF v_trig_count <> 2 THEN
        RAISE EXCEPTION 'Postcondition failed: expected 2 enabled triggers on ServiceHistory, found %.', v_trig_count;
    END IF;
END $$;

INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
VALUES (
    '20261214_03_R631_CreateServiceHistory.sql',
    lower(btrim(current_setting('migration.checksum', true))),
    NOW(),
    CURRENT_USER,
    NULLIF(btrim(current_setting('migration.execution_ms', true)), '')::INT,
    'Revision 6.3.1 delta 03: ServiceHistory immutable snapshot table, NaN guard, RESTRICT FKs, INSERT/tamper triggers'
);

COMMIT;
