-- =============================================================================
-- Migration: 20261226_01_R631_ServiceBookingRequests.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..20261220_02 (60 tables / 12 migrations)
-- Revision: Phase 1 Launch 03 — Additive Website Guest Service Booking Intake (D01-D06, D11-D15)
-- NOTE: Preserves DemoRequests, Appointments, NotificationLogs and all existing constraints unchanged.
--       Zero notification tables/columns added (D07 remains PENDING CLIENT DISCUSSION).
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
    WHERE scriptname = '20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql is missing or invalid.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261226_01_R631_ServiceBookingRequests.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261226_01_R631_ServiceBookingRequests.sql.';
        END IF;
        RAISE EXCEPTION 'Duplicate application halted: 20261226_01_R631_ServiceBookingRequests.sql is already applied.';
    END IF;
END $$;

-- 1. Atomic daily reference counter (D15: FWF-YYYYMMDD-0001..9999, Asia/Kolkata creation date)
CREATE TABLE IF NOT EXISTS public.ServiceBookingDailyCounters (
    CounterDate DATE PRIMARY KEY,
    LastNumber INT NOT NULL CHECK (LastNumber BETWEEN 0 AND 9999),
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Additive website guest service booking requests table (D01-D06, D11-D15)
CREATE TABLE IF NOT EXISTS public.ServiceBookingRequests (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    BookingReference VARCHAR(17) NOT NULL UNIQUE,
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    Source VARCHAR(30) NOT NULL DEFAULT 'Website' CHECK (Source IN ('Website')),
    Name VARCHAR(200) NOT NULL CHECK (BTRIM(Name) <> ''),
    PhoneNumber VARCHAR(20) NOT NULL CHECK (PhoneNumber ~ '^\+[1-9][0-9]{6,14}$'),
    Email VARCHAR(254) NULL,
    Address VARCHAR(1000) NULL,
    BicycleType VARCHAR(60) NOT NULL CHECK (BTRIM(BicycleType) <> ''),
    BicycleModel VARCHAR(160) NULL,
    ServicePackageCode VARCHAR(20) NOT NULL CHECK (ServicePackageCode ~ '^srv-(0[1-9]|1[0-7])$'),
    ServicePackageName VARCHAR(160) NOT NULL CHECK (BTRIM(ServicePackageName) <> ''),
    PreferredDate DATE NOT NULL,
    PreferredTime TIME WITHOUT TIME ZONE NOT NULL,
    IssueNotes VARCHAR(1000) NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Pending' CHECK (Status IN ('Pending', 'Confirmed', 'Cancelled')),
    ConfirmedDate DATE NULL,
    ConfirmedTime TIME WITHOUT TIME ZONE NULL,
    ConfirmedBy UUID NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    ConfirmedAt TIMESTAMPTZ NULL,
    CancelledBy UUID NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CancelledAt TIMESTAMPTZ NULL,
    CancellationReason VARCHAR(500) NULL,
    LinkedCustomerId UUID NULL REFERENCES public.CustomerProfiles(Id) ON DELETE RESTRICT,
    LinkedCycleId UUID NULL REFERENCES public.Cycles(Id) ON DELETE RESTRICT,
    LinkedAppointmentId UUID NULL UNIQUE REFERENCES public.Appointments(Id) ON DELETE RESTRICT,
    LinkedTicketId UUID NULL UNIQUE REFERENCES public.Tickets(Id) ON DELETE RESTRICT,
    IdempotencyKey VARCHAR(100) NOT NULL CHECK (BTRIM(IdempotencyKey) <> ''),
    RequestFingerprint CHAR(64) NOT NULL,
    RowVersion INT NOT NULL DEFAULT 1 CHECK (RowVersion >= 1),
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_sbr_reference_format CHECK (BookingReference ~ '^FWF-[0-9]{8}-[0-9]{4}$'),
    CONSTRAINT chk_sbr_confirmed_pair CHECK ((ConfirmedDate IS NULL) = (ConfirmedTime IS NULL)),
    CONSTRAINT chk_sbr_confirm_meta CHECK (
        Status <> 'Confirmed' OR (ConfirmedBy IS NOT NULL AND ConfirmedAt IS NOT NULL)
    ),
    CONSTRAINT chk_sbr_cancel_reason CHECK (
        Status <> 'Cancelled' OR (
            CancellationReason IS NOT NULL AND BTRIM(CancellationReason) <> '' AND
            CancelledBy IS NOT NULL AND CancelledAt IS NOT NULL
        )
    ),
    CONSTRAINT uq_sbr_center_idempotency UNIQUE (ServiceCenterId, IdempotencyKey)
);

CREATE INDEX IF NOT EXISTS idx_sbr_queue
    ON public.ServiceBookingRequests (ServiceCenterId, Status, CreatedAt DESC, Id DESC);

CREATE INDEX IF NOT EXISTS idx_sbr_phone
    ON public.ServiceBookingRequests (PhoneNumber);

CREATE INDEX IF NOT EXISTS idx_sbr_preferred_date
    ON public.ServiceBookingRequests (ServiceCenterId, PreferredDate);

CREATE INDEX IF NOT EXISTS idx_sbr_linked_customer
    ON public.ServiceBookingRequests (LinkedCustomerId)
    WHERE LinkedCustomerId IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_sbr_linked_cycle
    ON public.ServiceBookingRequests (LinkedCycleId)
    WHERE LinkedCycleId IS NOT NULL;

-- Prevent hard deletion of booking intake records (audit preservation)
CREATE OR REPLACE FUNCTION public.trg_prevent_sbr_hard_delete()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'ServiceBookingRequests cannot be physically deleted. Use Cancelled status with a mandatory reason instead.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_sbr_hard_delete_trigger
BEFORE DELETE ON public.ServiceBookingRequests
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_sbr_hard_delete();

-- 3. Immutable booking status & linkage history table
CREATE TABLE IF NOT EXISTS public.ServiceBookingRequestStatusHistory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    BookingRequestId UUID NOT NULL REFERENCES public.ServiceBookingRequests(Id) ON DELETE RESTRICT,
    EventType VARCHAR(40) NOT NULL CHECK (
        EventType IN ('Created', 'Confirmed', 'Cancelled', 'LinkedCustomer', 'LinkedCycle', 'LinkedAppointment', 'LinkedTicket')
    ),
    OldStatus VARCHAR(20) NULL,
    NewStatus VARCHAR(20) NULL,
    Reason VARCHAR(500) NULL,
    Details TEXT NULL,
    ActorUserId UUID NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    ActorRole VARCHAR(40) NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sbr_history_booking
    ON public.ServiceBookingRequestStatusHistory (BookingRequestId, CreatedAt ASC, Id ASC);

CREATE OR REPLACE FUNCTION public.trg_prevent_sbr_history_tamper()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'ServiceBookingRequestStatusHistory records are immutable and cannot be updated or deleted.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_sbr_history_tamper_trigger
BEFORE UPDATE OR DELETE ON public.ServiceBookingRequestStatusHistory
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_sbr_history_tamper();

-- 4. Postconditions & SchemaVersions entry
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.servicebookingrequests') IS NULL OR
       to_regclass('public.servicebookingdailycounters') IS NULL OR
       to_regclass('public.servicebookingrequeststatushistory') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: one or more ServiceBookingRequests objects were not created.';
    END IF;

    INSERT INTO public.schemaversions (scriptname, checksum, appliedat, appliedby, executiontimems, notes)
    VALUES (
        '20261226_01_R631_ServiceBookingRequests.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 1 Launch 03: Additive ServiceBookingRequests, daily reference counters, and immutable history (D01-D06, D11-D15).'
    );
END $$;

COMMIT;
