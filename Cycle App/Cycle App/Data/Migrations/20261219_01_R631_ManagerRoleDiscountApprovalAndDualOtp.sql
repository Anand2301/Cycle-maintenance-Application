-- =============================================================================
-- Migration: 20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01..04
-- Revision: Phase 17 — Manager Role, Invoice Discount Approval Provenance & Dual-Channel OTP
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
    WHERE scriptname = '20261218_04_R631_CustomerPortalAndOtp.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261218_04_R631_CustomerPortalAndOtp.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql.';
        ELSE
            RAISE EXCEPTION 'Migration 20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql is already applied.';
        END IF;
    END IF;
END $$;

-- 1. Seed Manager role idempotently
INSERT INTO public.Roles (Id, Name, Description, IsActive)
VALUES (
    '9a7c4e20-6b2d-4c88-9b34-120000000017',
    'Manager',
    'Workshop Manager: operational workshop, scoped billing, discounts, and add-only catalogue; no Accounts or system admin.',
    TRUE
)
ON CONFLICT (Name) DO NOTHING;

-- 2. Invoice discount approval provenance (immutable once issued)
ALTER TABLE public.Invoices
    ADD COLUMN IF NOT EXISTS DiscountApprovedByUserId UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS DiscountApprovedAt TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS DiscountApprovedSnapshotHash VARCHAR(64) NULL;

-- 3. Dual-channel OTP tracking on CustomerOtpChallenges
ALTER TABLE public.CustomerOtpChallenges
    ADD COLUMN IF NOT EXISTS Channel VARCHAR(20) NOT NULL DEFAULT 'SMS'
        CHECK (Channel IN ('SMS', 'WhatsApp'));

-- 4. Record schema version
INSERT INTO public.schemaversions (scriptname, checksum, appliedby, notes)
VALUES (
    '20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql',
    lower(btrim(current_setting('migration.checksum', true))),
    current_user,
    'Phase 17: Manager role seed, invoice discount approval provenance, and SMS/WhatsApp OTP channel.'
);

COMMIT;
