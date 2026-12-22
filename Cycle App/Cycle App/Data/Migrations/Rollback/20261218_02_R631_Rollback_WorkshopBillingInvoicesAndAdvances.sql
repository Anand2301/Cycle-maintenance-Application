-- =============================================================================
-- Rollback: 20261218_02_R631_Rollback_WorkshopBillingInvoicesAndAdvances.sql
-- Target: Reverses 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql
-- WARNING: Only for disposable/non-populated rollback rehearsal!
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP INDEX IF EXISTS public.uq_payments_idempotency;
ALTER TABLE public.Payments
    DROP COLUMN IF EXISTS IdempotencyKey,
    DROP COLUMN IF EXISTS JournalEntryId,
    DROP COLUMN IF EXISTS ServiceCenterId;

DROP TRIGGER IF EXISTS trg_prevent_ticket_advance_tamper_trigger ON public.TicketAdvances;
DROP FUNCTION IF EXISTS public.trg_prevent_ticket_advance_tamper();
DROP TABLE IF EXISTS public.TicketAdvances;

DROP INDEX IF EXISTS public.uq_invoiceitems_invtrans;
ALTER TABLE public.InvoiceItems
    DROP COLUMN IF EXISTS CostValuationStatus,
    DROP COLUMN IF EXISTS TotalCostSnapshot,
    DROP COLUMN IF EXISTS UnitCostSnapshot,
    DROP COLUMN IF EXISTS InventoryTransactionId,
    DROP COLUMN IF EXISTS TicketPartId,
    DROP COLUMN IF EXISTS ServiceId,
    DROP COLUMN IF EXISTS ProductId;

DROP INDEX IF EXISTS public.uq_invoices_issue_idempotency;
DROP INDEX IF EXISTS public.uq_invoices_active_ticket;
ALTER TABLE public.Invoices
    DROP COLUMN IF EXISTS IdempotencyKey,
    DROP COLUMN IF EXISTS UpdatedBy,
    DROP COLUMN IF EXISTS CreatedBy,
    DROP COLUMN IF EXISTS HasUnknownCost,
    DROP COLUMN IF EXISTS CogsJournalEntryId,
    DROP COLUMN IF EXISTS JournalEntryId,
    DROP COLUMN IF EXISTS AdvanceAppliedAmount,
    DROP COLUMN IF EXISTS TaxMode,
    DROP COLUMN IF EXISTS BicycleSnapshot;

DELETE FROM public.Accounts
WHERE Code IN ('1150', '2200', '2300', '4100', '4200', '5100')
  AND IsSystemAccount = TRUE;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql';

COMMIT;
