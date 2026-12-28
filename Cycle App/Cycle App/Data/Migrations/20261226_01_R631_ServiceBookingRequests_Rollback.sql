-- =============================================================================
-- Companion Rollback: 20261226_01_R631_ServiceBookingRequests_Rollback.sql
-- WARNING: DESTRUCTIVE TO BOOKING REQUEST DATA!
--          Use ONLY on disposable local rehearsal databases or under explicit
--          owner approval after verified pre-rollback backup.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP TABLE IF EXISTS public.ServiceBookingRequestStatusHistory;
DROP FUNCTION IF EXISTS public.trg_prevent_sbr_history_tamper();

DROP TABLE IF EXISTS public.ServiceBookingRequests;
DROP FUNCTION IF EXISTS public.trg_prevent_sbr_hard_delete();

DROP TABLE IF EXISTS public.ServiceBookingDailyCounters;

DELETE FROM public.schemaversions
WHERE scriptname = '20261226_01_R631_ServiceBookingRequests.sql';

COMMIT;
