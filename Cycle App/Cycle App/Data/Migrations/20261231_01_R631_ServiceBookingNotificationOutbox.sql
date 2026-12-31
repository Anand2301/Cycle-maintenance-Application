-- =============================================================================
-- Migration: 20261231_01_R631_ServiceBookingNotificationOutbox.sql
-- Purpose:   Additive durable notification outbox for website service booking
--            workshop email notifications (Resend HTTPS transport + dispatcher).
--            Data-minimized: stores BookingRequestId reference only, no PII.
-- Safety:    Non-destructive, additive only. Requires:
--            20261226_01_R631_ServiceBookingRequests.sql
--            Run with ON_ERROR_STOP=1 and SET migration.checksum = '<sha256>';
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- 1. Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_dep_checksum TEXT;
    v_existing_checksum TEXT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261226_01_R631_ServiceBookingRequests.sql';

    IF v_dep_checksum IS NULL THEN
        RAISE EXCEPTION 'Precondition failed: dependency 20261226_01_R631_ServiceBookingRequests.sql is not applied.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261231_01_R631_ServiceBookingNotificationOutbox.sql';

    IF v_existing_checksum IS NOT NULL THEN
        RAISE EXCEPTION 'Precondition failed: migration 20261231_01_R631_ServiceBookingNotificationOutbox.sql is already recorded in schemaversions.';
    END IF;
END $$;

-- 2. Durable Notification Outbox Table (zero duplicated customer PII)
CREATE TABLE IF NOT EXISTS public.ServiceBookingNotificationOutbox (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    BookingRequestId UUID NOT NULL REFERENCES public.ServiceBookingRequests(Id) ON DELETE RESTRICT,
    NotificationType VARCHAR(60) NOT NULL CHECK (BTRIM(NotificationType) <> ''),
    Status VARCHAR(24) NOT NULL DEFAULT 'Pending'
        CHECK (Status IN ('Pending', 'Processing', 'RetryScheduled', 'Sent', 'Failed')),
    AttemptCount INT NOT NULL DEFAULT 0 CHECK (AttemptCount >= 0),
    NextRetryAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    SentAt TIMESTAMPTZ NULL,
    LastError VARCHAR(500) NULL,
    ProviderMessageId VARCHAR(160) NULL,
    ProcessingStartedAt TIMESTAMPTZ NULL,
    LeaseExpiresAt TIMESTAMPTZ NULL,
    ProcessingToken UUID NULL,
    CONSTRAINT uq_sb_outbox_booking_type UNIQUE (BookingRequestId, NotificationType),
    CONSTRAINT chk_sb_outbox_sent_ts CHECK (Status <> 'Sent' OR SentAt IS NOT NULL),
    CONSTRAINT chk_sb_outbox_lease_order CHECK (
        ProcessingStartedAt IS NULL OR LeaseExpiresAt IS NULL OR LeaseExpiresAt >= ProcessingStartedAt
    )
);

-- Partial index for fast dispatcher polling of Pending & RetryScheduled rows
CREATE INDEX IF NOT EXISTS idx_sb_outbox_due
    ON public.ServiceBookingNotificationOutbox (NextRetryAt ASC, CreatedAt ASC)
    WHERE Status IN ('Pending', 'RetryScheduled');

-- Partial index for recovering expired Processing leases after crash/restart
CREATE INDEX IF NOT EXISTS idx_sb_outbox_expired_lease
    ON public.ServiceBookingNotificationOutbox (LeaseExpiresAt ASC)
    WHERE Status = 'Processing';

-- Lookup index by booking
CREATE INDEX IF NOT EXISTS idx_sb_outbox_booking
    ON public.ServiceBookingNotificationOutbox (BookingRequestId);

-- 3. Postconditions & SchemaVersions entry
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.servicebookingnotificationoutbox') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: ServiceBookingNotificationOutbox table was not created.';
    END IF;

    INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems, notes)
    VALUES (
        '20261231_01_R631_ServiceBookingNotificationOutbox.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 1 Gate B: Additive ServiceBookingNotificationOutbox for durable workshop email dispatch via Resend HTTPS.'
    );
END $$;

COMMIT;
