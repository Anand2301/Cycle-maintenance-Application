-- =============================================================================
-- Migration: 20261216_01_R631_CatalogueAuditAndUniqueness.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 Delta Migrations
-- Revision: Phase 10 — Parts Inventory (Products) & Service Catalogue (Services)
-- =============================================================================
-- 1. PURPOSE:
--    - Adds CreatedBy / UpdatedBy audit actor columns (UUID NULL REFERENCES Users(Id))
--      to public.Services and public.Products.
--    - Adds DB-level case-insensitive trimmed uniqueness indexes
--      (uq_services_name_ci, uq_products_name_ci) across active and inactive rows
--      so concurrent creates/updates cannot insert duplicate names.
-- 2. DEPENDENCIES:
--    - 20261214_04_R631_UsersTokenVersion.sql recorded in public.SchemaVersions.
--    - Session MUST supply `migration.checksum` as the 64-char SHA-256 hex digest.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_dep_checksum TEXT;
    v_dup_services INT;
    v_dup_products INT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_04_R631_UsersTokenVersion.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261214_04_R631_UsersTokenVersion.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261216_01_R631_CatalogueAuditAndUniqueness.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261216_01_R631_CatalogueAuditAndUniqueness.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261216_01_R631_CatalogueAuditAndUniqueness.sql is already applied.';
        END IF;
    END IF;

    SELECT COUNT(*) INTO v_dup_services
    FROM (
        SELECT LOWER(BTRIM(Name))
        FROM public.Services
        GROUP BY LOWER(BTRIM(Name))
        HAVING COUNT(*) > 1
    ) d;

    IF v_dup_services > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % case-insensitive duplicate name group(s) found in public.Services.', v_dup_services;
    END IF;

    SELECT COUNT(*) INTO v_dup_products
    FROM (
        SELECT LOWER(BTRIM(Name))
        FROM public.Products
        GROUP BY LOWER(BTRIM(Name))
        HAVING COUNT(*) > 1
    ) d;

    IF v_dup_products > 0 THEN
        RAISE EXCEPTION 'Precondition failed: % case-insensitive duplicate name group(s) found in public.Products.', v_dup_products;
    END IF;
END $$;

-- Additive DDL
ALTER TABLE public.Services
    ADD COLUMN CreatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN UpdatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL;

ALTER TABLE public.Products
    ADD COLUMN CreatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN UpdatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL;

CREATE UNIQUE INDEX uq_services_name_ci
    ON public.Services (LOWER(BTRIM(Name)));

CREATE UNIQUE INDEX uq_products_name_ci
    ON public.Products (LOWER(BTRIM(Name)));

-- Postconditions & SchemaVersions tracking
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.uq_services_name_ci') IS NULL OR to_regclass('public.uq_products_name_ci') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: catalogue unique indexes were not created.';
    END IF;

    INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
    VALUES (
        '20261216_01_R631_CatalogueAuditAndUniqueness.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 10: Add CreatedBy/UpdatedBy and case-insensitive unique name indexes to Services and Products.'
    );
END $$;

COMMIT;
