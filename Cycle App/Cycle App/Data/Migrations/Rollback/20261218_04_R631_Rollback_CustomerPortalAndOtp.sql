-- =============================================================================
-- Rollback: 20261218_04_R631_Rollback_CustomerPortalAndOtp.sql
-- Target: Reverses 20261218_04_R631_CustomerPortalAndOtp.sql
-- WARNING: Only for disposable/non-populated rollback rehearsal!
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP INDEX IF EXISTS public.uq_appointments_client_idempotency;
ALTER TABLE public.Appointments DROP COLUMN IF EXISTS IdempotencyKey;

DROP INDEX IF EXISTS public.uq_notificationlogs_idempotency;
ALTER TABLE public.NotificationLogs DROP COLUMN IF EXISTS IdempotencyKey;

DROP INDEX IF EXISTS public.idx_otpchallenges_phone_active;
DROP TABLE IF EXISTS public.CustomerOtpChallenges;

ALTER TABLE public.Cycles DROP COLUMN IF EXISTS NextServiceDueDate;

ALTER TABLE public.CustomerProfiles
    DROP COLUMN IF EXISTS NotificationOptIn,
    DROP COLUMN IF EXISTS TokenVersion;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261218_04_R631_CustomerPortalAndOtp.sql';

COMMIT;
