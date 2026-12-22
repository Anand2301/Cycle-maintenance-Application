-- =============================================================================
-- Migration: 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01..04 + 20261219_01 + 20261220_01
-- Revision: Phase 17.5 — Normalized SKU Uniqueness, Optional Supplier on Purchases, Batch Grouping & Snapshots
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
    WHERE scriptname = '20261220_01_R631_TicketPartsReservationConsumption.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261220_01_R631_TicketPartsReservationConsumption.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql.';
        END IF;
        RAISE EXCEPTION 'Duplicate application halted: 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql is already applied.';
    END IF;
END $$;

-- 1. Normalized case/whitespace-insensitive uniqueness for non-blank Product SKUs
--    Preserves legacy rows with NULL/blank Sku until Admin supplies actual codes.
CREATE UNIQUE INDEX IF NOT EXISTS uq_products_sku_normalized
    ON public.Products (LOWER(BTRIM(Sku)))
    WHERE Sku IS NOT NULL AND BTRIM(Sku) <> '';

CREATE INDEX IF NOT EXISTS idx_products_hsnsaccode
    ON public.Products (HsnSacCode);

-- 2. Make Purchases.SupplierId nullable (supplier optional) and add incoming batch correlation columns
ALTER TABLE public.Purchases
    ALTER COLUMN SupplierId DROP NOT NULL;

ALTER TABLE public.Purchases
    ADD COLUMN IF NOT EXISTS IncomingBatchId UUID NULL,
    ADD COLUMN IF NOT EXISTS IncomingGroupKey VARCHAR(100) NULL,
    ADD COLUMN IF NOT EXISTS BatchIdempotencyKey VARCHAR(100) NULL;

CREATE INDEX IF NOT EXISTS idx_purchases_incoming_batch
    ON public.Purchases (IncomingBatchId)
    WHERE IncomingBatchId IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS uq_purchases_batch_group_idempotency
    ON public.Purchases (ServiceCenterId, BatchIdempotencyKey, IncomingGroupKey)
    WHERE BatchIdempotencyKey IS NOT NULL AND IncomingGroupKey IS NOT NULL;

-- 3. Snapshot SKU and HSN on PurchaseItems at purchase creation/post
ALTER TABLE public.PurchaseItems
    ADD COLUMN IF NOT EXISTS SkuSnapshot VARCHAR(50) NULL,
    ADD COLUMN IF NOT EXISTS HsnSacCodeSnapshot VARCHAR(20) NULL;

-- 4. Record migration in public.SchemaVersions
INSERT INTO public.schemaversions (scriptname, checksum, appliedat)
VALUES (
    '20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql',
    current_setting('migration.checksum', true),
    NOW()
);

COMMIT;
