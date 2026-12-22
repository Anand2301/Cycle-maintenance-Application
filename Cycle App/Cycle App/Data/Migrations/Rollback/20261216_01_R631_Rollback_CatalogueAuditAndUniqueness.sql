-- =============================================================================
-- Rollback: 20261216_01_R631_Rollback_CatalogueAuditAndUniqueness.sql
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP INDEX IF EXISTS public.uq_products_name_ci;
DROP INDEX IF EXISTS public.uq_services_name_ci;

ALTER TABLE public.Products
    DROP COLUMN IF EXISTS UpdatedBy,
    DROP COLUMN IF EXISTS CreatedBy;

ALTER TABLE public.Services
    DROP COLUMN IF EXISTS UpdatedBy,
    DROP COLUMN IF EXISTS CreatedBy;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261216_01_R631_CatalogueAuditAndUniqueness.sql';

COMMIT;
