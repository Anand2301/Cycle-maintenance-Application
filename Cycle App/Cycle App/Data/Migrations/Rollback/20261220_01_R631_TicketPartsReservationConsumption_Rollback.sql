-- =============================================================================
-- Rollback: 20261220_01_R631_TicketPartsReservationConsumption_Rollback.sql
-- Purpose: Reverses 20261220_01_R631_TicketPartsReservationConsumption.sql cleanly
--          when no post-migration TicketPartUsageEvents / TicketPartReservationEvents exist.
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP TABLE IF EXISTS public.InvoiceItemConsumptionLinks;
DROP TABLE IF EXISTS public.TicketPartReservationEvents;
DROP TABLE IF EXISTS public.TicketPartUsageEvents;

ALTER TABLE public.InvoiceItems
    DROP CONSTRAINT IF EXISTS chk_invoiceitems_pending_nonneg,
    DROP COLUMN IF EXISTS PendingConsumptionQuantity;

ALTER TABLE public.Invoices
    DROP CONSTRAINT IF EXISTS chk_invoices_stock_handling_mode,
    DROP COLUMN IF EXISTS ReconciliationConflictNote,
    DROP COLUMN IF EXISTS HasReconciliationConflict,
    DROP COLUMN IF EXISTS HasPendingPartConsumption,
    DROP COLUMN IF EXISTS StockHandlingMode;

DROP INDEX IF EXISTS idx_ticketparts_center_product;

ALTER TABLE public.TicketParts
    DROP CONSTRAINT IF EXISTS chk_ticketparts_qty_partition,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_linestatus,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_gstrate_range,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_released_nonneg,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_consumed_nonneg,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_reserved_nonneg,
    DROP COLUMN IF EXISTS UpdatedByUserId,
    DROP COLUMN IF EXISTS CreatedByUserId,
    DROP COLUMN IF EXISTS UpdatedAt,
    DROP COLUMN IF EXISTS LineStatus,
    DROP COLUMN IF EXISTS GstRate,
    DROP COLUMN IF EXISTS ReleasedQuantity,
    DROP COLUMN IF EXISTS ConsumedQuantity,
    DROP COLUMN IF EXISTS ReservedQuantity,
    DROP COLUMN IF EXISTS ServiceCenterId;

ALTER TABLE public.ServiceCenterInventory
    DROP CONSTRAINT IF EXISTS chk_sci_reserved_le_onhand,
    DROP CONSTRAINT IF EXISTS chk_sci_reserved_nonneg,
    DROP COLUMN IF EXISTS ReservedQuantity;

DELETE FROM public.Accounts WHERE Code = '1250' AND IsSystemAccount = TRUE;

DELETE FROM public.schemaversions
WHERE scriptname = '20261220_01_R631_TicketPartsReservationConsumption.sql';

COMMIT;
