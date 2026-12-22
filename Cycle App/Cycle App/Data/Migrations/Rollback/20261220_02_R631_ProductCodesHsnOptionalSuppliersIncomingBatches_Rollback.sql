-- =============================================================================
-- Rollback: 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches_Rollback.sql
-- Purpose: Reverses 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql
--          on disposable pre-new-posting fixtures (fails safely if NULL SupplierId purchases exist).
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

ALTER TABLE public.PurchaseItems
    DROP COLUMN IF EXISTS HsnSacCodeSnapshot,
    DROP COLUMN IF EXISTS SkuSnapshot;

DROP INDEX IF EXISTS public.uq_purchases_batch_group_idempotency;
DROP INDEX IF EXISTS public.idx_purchases_incoming_batch;

ALTER TABLE public.Purchases
    DROP COLUMN IF EXISTS BatchIdempotencyKey,
    DROP COLUMN IF EXISTS IncomingGroupKey,
    DROP COLUMN IF EXISTS IncomingBatchId;

ALTER TABLE public.Purchases
    ALTER COLUMN SupplierId SET NOT NULL;

DROP INDEX IF EXISTS public.idx_products_hsnsaccode;
DROP INDEX IF EXISTS public.uq_products_sku_normalized;

DELETE FROM public.schemaversions
WHERE scriptname = '20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql';

COMMIT;
