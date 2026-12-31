-- =============================================================================
-- Companion Rollback: 20261231_01_R631_ServiceBookingNotificationOutbox_Rollback.sql
-- WARNING: DESTRUCTIVE TO PENDING/HISTORICAL BOOKING EMAIL OUTBOX RECORDS!
--          Use ONLY on disposable local rehearsal databases or under explicit
--          owner approval after verified pre-rollback backup.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP TABLE IF EXISTS public.ServiceBookingNotificationOutbox;

DELETE FROM public.schemaversions
WHERE scriptname = '20261231_01_R631_ServiceBookingNotificationOutbox.sql';

COMMIT;
