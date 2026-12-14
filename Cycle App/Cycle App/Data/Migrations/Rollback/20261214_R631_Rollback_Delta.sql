-- =============================================================================
-- Rollback Script: 20261214_R631_Rollback_Delta.sql
-- Target: Revision 6.3.1 Delta (20261214_01..03)
-- Revision: Phase 02.4.2 Final
-- =============================================================================

BEGIN;

-- Acquire migration advisory lock & lock target tables in ACCESS EXCLUSIVE MODE
-- to prevent concurrent application writes between safety checks and destructive DDL.
SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));
LOCK TABLE public.Tickets IN ACCESS EXCLUSIVE MODE;

DO $$
BEGIN
    IF to_regclass('public.servicehistory') IS NOT NULL THEN
        EXECUTE 'LOCK TABLE public.ServiceHistory IN ACCESS EXCLUSIVE MODE';
    END IF;
END $$;

-- Safety checks: refuse rollback if operational data, unrelated migrations, or checksum mismatches exist
DO $$
DECLARE
    v_service_history_rows INT := 0;
    v_ticket_completion_rows INT := 0;
    v_has_islocked BOOLEAN := FALSE;
    v_has_finalamount BOOLEAN := FALSE;
    v_has_completedby BOOLEAN := FALSE;
    v_has_diagnosis BOOLEAN := FALSE;
    v_has_workperformed BOOLEAN := FALSE;
    v_has_completionnotes BOOLEAN := FALSE;
    v_other_migrations INT := 0;
    v_exp_01 TEXT := NULLIF(btrim(current_setting('migration.expected_01_checksum', true)), '');
    v_exp_02 TEXT := NULLIF(btrim(current_setting('migration.expected_02_checksum', true)), '');
    v_exp_03 TEXT := NULLIF(btrim(current_setting('migration.expected_03_checksum', true)), '');
    v_rec_checksum TEXT;
BEGIN
    IF to_regclass('public.servicehistory') IS NOT NULL THEN
        SELECT COUNT(*) INTO v_service_history_rows FROM public.servicehistory;
        IF v_service_history_rows > 0 THEN
            RAISE EXCEPTION 'Rollback refused: public.servicehistory contains % operational records.', v_service_history_rows;
        END IF;
    END IF;

    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='islocked') INTO v_has_islocked;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='finalamount') INTO v_has_finalamount;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='completedby') INTO v_has_completedby;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='diagnosis') INTO v_has_diagnosis;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='workperformed') INTO v_has_workperformed;
    SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='completionnotes') INTO v_has_completionnotes;

    IF v_has_islocked THEN
        EXECUTE 'SELECT COUNT(*) FROM public.tickets WHERE islocked = TRUE' INTO v_ticket_completion_rows;
        IF v_ticket_completion_rows > 0 THEN
            RAISE EXCEPTION 'Rollback refused: % tickets are already permanently locked (IsLocked = TRUE).', v_ticket_completion_rows;
        END IF;
    END IF;

    IF v_has_finalamount THEN
        EXECUTE 'SELECT COUNT(*) FROM public.tickets WHERE finalamount IS NOT NULL' INTO v_ticket_completion_rows;
        IF v_ticket_completion_rows > 0 THEN
            RAISE EXCEPTION 'Rollback refused: % tickets contain FinalAmount data.', v_ticket_completion_rows;
        END IF;
    END IF;

    IF v_has_completedby THEN
        EXECUTE 'SELECT COUNT(*) FROM public.tickets WHERE completedby IS NOT NULL' INTO v_ticket_completion_rows;
        IF v_ticket_completion_rows > 0 THEN
            RAISE EXCEPTION 'Rollback refused: % tickets contain CompletedBy data.', v_ticket_completion_rows;
        END IF;
    END IF;

    IF v_has_diagnosis OR v_has_workperformed OR v_has_completionnotes THEN
        EXECUTE format(
            'SELECT COUNT(*) FROM public.tickets WHERE %s',
            array_to_string(
                ARRAY[
                    CASE WHEN v_has_diagnosis THEN 'diagnosis IS NOT NULL' END,
                    CASE WHEN v_has_workperformed THEN 'workperformed IS NOT NULL' END,
                    CASE WHEN v_has_completionnotes THEN 'completionnotes IS NOT NULL' END
                ]::TEXT[],
                ' OR '
            )
        ) INTO v_ticket_completion_rows;
        IF v_ticket_completion_rows > 0 THEN
            RAISE EXCEPTION 'Rollback refused: % tickets contain Diagnosis/WorkPerformed/CompletionNotes data.', v_ticket_completion_rows;
        END IF;
    END IF;

    IF to_regclass('public.schemaversions') IS NOT NULL THEN
        SELECT COUNT(*) INTO v_other_migrations
        FROM public.schemaversions
        WHERE scriptname NOT IN (
            '20261214_01_R631_CreateSchemaVersions.sql',
            '20261214_02_R631_TicketsCompletionAndLock.sql',
            '20261214_03_R631_CreateServiceHistory.sql'
        );

        IF v_other_migrations > 0 THEN
            RAISE EXCEPTION 'Rollback refused: public.schemaversions contains % unrelated migration records.', v_other_migrations;
        END IF;

        IF v_exp_01 IS NOT NULL THEN
            SELECT checksum INTO v_rec_checksum FROM public.schemaversions WHERE scriptname = '20261214_01_R631_CreateSchemaVersions.sql';
            IF FOUND AND lower(v_rec_checksum) <> lower(v_exp_01) THEN
                RAISE EXCEPTION 'Rollback refused: checksum mismatch for 20261214_01_R631_CreateSchemaVersions.sql.';
            END IF;
        END IF;

        IF v_exp_02 IS NOT NULL THEN
            SELECT checksum INTO v_rec_checksum FROM public.schemaversions WHERE scriptname = '20261214_02_R631_TicketsCompletionAndLock.sql';
            IF FOUND AND lower(v_rec_checksum) <> lower(v_exp_02) THEN
                RAISE EXCEPTION 'Rollback refused: checksum mismatch for 20261214_02_R631_TicketsCompletionAndLock.sql.';
            END IF;
        END IF;

        IF v_exp_03 IS NOT NULL THEN
            SELECT checksum INTO v_rec_checksum FROM public.schemaversions WHERE scriptname = '20261214_03_R631_CreateServiceHistory.sql';
            IF FOUND AND lower(v_rec_checksum) <> lower(v_exp_03) THEN
                RAISE EXCEPTION 'Rollback refused: checksum mismatch for 20261214_03_R631_CreateServiceHistory.sql.';
            END IF;
        END IF;
    END IF;
END $$;

-- Rollback 03: ServiceHistory
DO $$
BEGIN
    IF to_regclass('public.servicehistory') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS trg_prevent_service_history_tamper_trigger ON public.ServiceHistory;
        DROP TRIGGER IF EXISTS trg_validate_service_history_insert_trigger ON public.ServiceHistory;
        DROP TABLE public.ServiceHistory;
    END IF;
END $$;
DROP FUNCTION IF EXISTS public.trg_prevent_service_history_tamper();
DROP FUNCTION IF EXISTS public.trg_validate_service_history_insert();

-- Rollback 02: Tickets completion & lock ONLY
DROP TRIGGER IF EXISTS trg_enforce_ticket_completion_lock_trigger ON public.Tickets;
DROP FUNCTION IF EXISTS public.trg_enforce_ticket_completion_lock();
ALTER TABLE public.Tickets
    DROP CONSTRAINT IF EXISTS fk_tickets_completedby,
    DROP CONSTRAINT IF EXISTS chk_tickets_finalamount_non_negative,
    DROP COLUMN IF EXISTS FinalAmount,
    DROP COLUMN IF EXISTS CompletedBy,
    DROP COLUMN IF EXISTS Diagnosis,
    DROP COLUMN IF EXISTS WorkPerformed,
    DROP COLUMN IF EXISTS CompletionNotes,
    DROP COLUMN IF EXISTS IsLocked;

-- Rollback 01: SchemaVersions
DROP TABLE IF EXISTS public.SchemaVersions;

-- Post-rollback verification: confirm Revision 6.3.1 baseline intact
DO $$
DECLARE
    v_table_count INT;
    v_trigger_count INT;
BEGIN
    SELECT COUNT(*) INTO v_table_count
    FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relkind = 'r';

    SELECT COUNT(*) INTO v_trigger_count
    FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND NOT t.tgisinternal;

    IF v_table_count <> 44 OR v_trigger_count <> 47 THEN
        RAISE EXCEPTION 'Rollback postcondition failed: expected 44 tables & 47 triggers, found % tables & % triggers.',
            v_table_count, v_trigger_count;
    END IF;
END $$;

COMMIT;
