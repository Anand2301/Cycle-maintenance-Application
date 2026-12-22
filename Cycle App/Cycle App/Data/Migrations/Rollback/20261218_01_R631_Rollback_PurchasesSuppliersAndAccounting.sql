-- =============================================================================
-- Rollback: 20261218_01_R631_Rollback_PurchasesSuppliersAndAccounting.sql
-- Target: Reverses 20261218_01_R631_PurchasesSuppliersAndAccounting.sql
-- WARNING: Only for disposable/non-populated rollback rehearsal!
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP TRIGGER IF EXISTS trg_prevent_journal_lines_tamper_trigger ON public.JournalEntryLines;
DROP TRIGGER IF EXISTS trg_prevent_journal_entries_tamper_trigger ON public.JournalEntries;
DROP FUNCTION IF EXISTS public.trg_prevent_journal_tamper();

DROP TRIGGER IF EXISTS trg_prevent_posted_purchase_items_tamper_trigger ON public.PurchaseItems;
DROP FUNCTION IF EXISTS public.trg_prevent_posted_purchase_items_tamper();

DROP TRIGGER IF EXISTS trg_prevent_posted_purchase_tamper_trigger ON public.Purchases;
DROP FUNCTION IF EXISTS public.trg_prevent_posted_purchase_tamper();

DROP INDEX IF EXISTS public.uq_invtrans_purchase_item;
ALTER TABLE public.InventoryTransactions
    DROP COLUMN IF EXISTS PurchaseItemId,
    DROP COLUMN IF EXISTS PurchaseId,
    DROP COLUMN IF EXISTS TotalCost,
    DROP COLUMN IF EXISTS UnitCost;

DROP TABLE IF EXISTS public.PurchasePayments;
DROP TABLE IF EXISTS public.PurchaseItems;
DROP TABLE IF EXISTS public.Purchases;
DROP TABLE IF EXISTS public.JournalEntryLines;
DROP TABLE IF EXISTS public.JournalEntries;
DROP TABLE IF EXISTS public.Accounts;

ALTER TABLE public.ServiceCenterInventory
    DROP COLUMN IF EXISTS ValuationStatus,
    DROP COLUMN IF EXISTS TotalInventoryValue,
    DROP COLUMN IF EXISTS AverageUnitCost;

ALTER TABLE public.Products
    DROP COLUMN IF EXISTS PurchaseTaxRate;

DROP INDEX IF EXISTS public.idx_suppliers_isactive;
DROP INDEX IF EXISTS public.uq_suppliers_name_ci;
DROP TABLE IF EXISTS public.Suppliers;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261218_01_R631_PurchasesSuppliersAndAccounting.sql';

COMMIT;
