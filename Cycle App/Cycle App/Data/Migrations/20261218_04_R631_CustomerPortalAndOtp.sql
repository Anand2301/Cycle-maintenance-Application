-- =============================================================================
-- Migration: 20261218_04_R631_CustomerPortalAndOtp.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01..03
-- Revision: Phase 14 — Customer Portal, OTP Authentication & Reminders
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_dep_checksum TEXT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_03_R631_AccountsExpensesAndReporting.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261218_03_R631_AccountsExpensesAndReporting.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_04_R631_CustomerPortalAndOtp.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261218_04_R631_CustomerPortalAndOtp.sql.';
        ELSE
            RAISE EXCEPTION 'Migration 20261218_04_R631_CustomerPortalAndOtp.sql is already applied.';
        END IF;
    END IF;
END $$;

-- 1. CustomerProfiles session revocation & notification consent
ALTER TABLE public.CustomerProfiles
    ADD COLUMN TokenVersion INT NOT NULL DEFAULT 1 CHECK (TokenVersion >= 1),
    ADD COLUMN NotificationOptIn BOOLEAN NOT NULL DEFAULT TRUE;

-- 2. Cycles configured service reminder due date
ALTER TABLE public.Cycles
    ADD COLUMN NextServiceDueDate DATE NULL;

-- 3. CustomerOtpChallenges
CREATE TABLE IF NOT EXISTS public.CustomerOtpChallenges (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    NormalizedPhone VARCHAR(20) NOT NULL,
    CustomerId UUID NULL REFERENCES public.CustomerProfiles(Id) ON DELETE CASCADE,
    CodeHash VARCHAR(128) NOT NULL,
    ExpiresAt TIMESTAMPTZ NOT NULL,
    AttemptCount INT NOT NULL DEFAULT 0 CHECK (AttemptCount >= 0),
    MaxAttempts INT NOT NULL DEFAULT 5 CHECK (MaxAttempts > 0),
    ConsumedAt TIMESTAMPTZ NULL,
    SupersededAt TIMESTAMPTZ NULL,
    RequestIp VARCHAR(64) NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_otpchallenges_phone_active
    ON public.CustomerOtpChallenges (NormalizedPhone, CreatedAt DESC)
    WHERE ConsumedAt IS NULL AND SupersededAt IS NULL;

-- 4. NotificationLogs & Appointments idempotency
ALTER TABLE public.NotificationLogs
    ADD COLUMN IdempotencyKey VARCHAR(100) NULL;

CREATE UNIQUE INDEX uq_notificationlogs_idempotency
    ON public.NotificationLogs (CustomerId, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

ALTER TABLE public.Appointments
    ADD COLUMN IdempotencyKey VARCHAR(100) NULL;

CREATE UNIQUE INDEX uq_appointments_client_idempotency
    ON public.Appointments (CustomerId, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

-- 5. Postconditions & SchemaVersions tracking
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.customerotpchallenges') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: CustomerOtpChallenges table was not created.';
    END IF;

    INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
    VALUES (
        '20261218_04_R631_CustomerPortalAndOtp.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 14: CustomerOtpChallenges, CustomerProfiles.TokenVersion, Cycles.NextServiceDueDate, and portal idempotency.'
    );
END $$;

COMMIT;
