-- =============================================================================
-- Migration: 20261220_01_R631_TicketPartsReservationConsumption.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01..04 + 20261219_01
-- Revision: Phase 17.4 — Ticket Parts Reservation, Technician Consumption, WIP Clearing & Invoice Links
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
    WHERE scriptname = '20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261220_01_R631_TicketPartsReservationConsumption.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261220_01_R631_TicketPartsReservationConsumption.sql.';
        END IF;
        RAISE EXCEPTION 'Duplicate application halted: 20261220_01_R631_TicketPartsReservationConsumption.sql is already applied.';
    END IF;
END $$;

-- 1. Seed protected Job Cost / WIP Clearing system account (1250)
INSERT INTO public.Accounts (Code, Name, AccountType, NormalBalance, IsSystemAccount, IsActive)
VALUES ('1250', 'Workshop Job Cost / WIP Clearing', 'Asset', 'Debit', TRUE, TRUE)
ON CONFLICT (Code) DO NOTHING;

-- 2. Extend public.ServiceCenterInventory with ReservedQuantity + invariants
ALTER TABLE public.ServiceCenterInventory
    ADD COLUMN IF NOT EXISTS ReservedQuantity INT NOT NULL DEFAULT 0;

ALTER TABLE public.ServiceCenterInventory
    DROP CONSTRAINT IF EXISTS chk_sci_reserved_nonneg,
    DROP CONSTRAINT IF EXISTS chk_sci_reserved_le_onhand;

ALTER TABLE public.ServiceCenterInventory
    ADD CONSTRAINT chk_sci_reserved_nonneg CHECK (ReservedQuantity >= 0),
    ADD CONSTRAINT chk_sci_reserved_le_onhand CHECK (ReservedQuantity <= QuantityOnHand);

-- 3. Extend public.TicketParts for authoritative planned/reserved/consumed/released state
ALTER TABLE public.TicketParts
    ADD COLUMN IF NOT EXISTS ServiceCenterId UUID NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    ADD COLUMN IF NOT EXISTS ReservedQuantity INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS ConsumedQuantity INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS ReleasedQuantity INT NOT NULL DEFAULT 0,
    ADD COLUMN IF NOT EXISTS GstRate NUMERIC(5, 2) NOT NULL DEFAULT 0.00,
    ADD COLUMN IF NOT EXISTS LineStatus VARCHAR(30) NOT NULL DEFAULT 'Planned',
    ADD COLUMN IF NOT EXISTS UpdatedAt TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS CreatedByUserId UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN IF NOT EXISTS UpdatedByUserId UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL;

ALTER TABLE public.TicketParts
    DROP CONSTRAINT IF EXISTS chk_ticketparts_reserved_nonneg,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_consumed_nonneg,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_released_nonneg,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_gstrate_range,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_linestatus,
    DROP CONSTRAINT IF EXISTS chk_ticketparts_qty_partition;

ALTER TABLE public.TicketParts
    ADD CONSTRAINT chk_ticketparts_reserved_nonneg CHECK (ReservedQuantity >= 0),
    ADD CONSTRAINT chk_ticketparts_consumed_nonneg CHECK (ConsumedQuantity >= 0),
    ADD CONSTRAINT chk_ticketparts_released_nonneg CHECK (ReleasedQuantity >= 0),
    ADD CONSTRAINT chk_ticketparts_gstrate_range CHECK (GstRate >= 0 AND GstRate <= 100),
    ADD CONSTRAINT chk_ticketparts_linestatus CHECK (LineStatus IN ('Planned', 'Reserved', 'PartiallyUsed', 'Used', 'Released', 'Cancelled')),
    ADD CONSTRAINT chk_ticketparts_qty_partition CHECK (ReservedQuantity + ConsumedQuantity <= Quantity);

CREATE INDEX IF NOT EXISTS idx_ticketparts_center_product ON public.TicketParts (ServiceCenterId, ProductId);

-- 4. Immutable Technician Consumption Events
CREATE TABLE IF NOT EXISTS public.TicketPartUsageEvents (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketPartId UUID NOT NULL REFERENCES public.TicketParts(Id) ON DELETE RESTRICT,
    TicketId UUID NOT NULL REFERENCES public.Tickets(Id) ON DELETE RESTRICT,
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    ProductId UUID NOT NULL REFERENCES public.Products(Id) ON DELETE RESTRICT,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    InventoryTransactionId UUID NOT NULL UNIQUE REFERENCES public.InventoryTransactions(Id) ON DELETE RESTRICT,
    UnitCostSnapshot NUMERIC(12, 4) NULL,
    TotalCostSnapshot NUMERIC(12, 2) NULL,
    CostValuationStatus VARCHAR(20) NOT NULL DEFAULT 'Unknown' CHECK (CostValuationStatus IN ('Known', 'Unknown')),
    WipJournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    ConfirmedByUserId UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    ConfirmedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    IdempotencyKey VARCHAR(100) NOT NULL,
    RequestHash VARCHAR(64) NOT NULL,
    CONSTRAINT uq_ticketpart_usage_idempotency UNIQUE (TicketPartId, IdempotencyKey)
);

CREATE INDEX IF NOT EXISTS idx_tp_usage_ticket ON public.TicketPartUsageEvents (TicketId, ConfirmedAt DESC);
CREATE INDEX IF NOT EXISTS idx_tp_usage_center_prod ON public.TicketPartUsageEvents (ServiceCenterId, ProductId);

-- 5. Immutable Reservation & Release Audit Events
CREATE TABLE IF NOT EXISTS public.TicketPartReservationEvents (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketPartId UUID NOT NULL REFERENCES public.TicketParts(Id) ON DELETE RESTRICT,
    TicketId UUID NOT NULL REFERENCES public.Tickets(Id) ON DELETE RESTRICT,
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    ProductId UUID NOT NULL REFERENCES public.Products(Id) ON DELETE RESTRICT,
    EventType VARCHAR(30) NOT NULL CHECK (EventType IN ('Reserved', 'AdjustedUp', 'ReleasedManual', 'ReleasedOnCancel', 'ReleasedOnComplete')),
    QuantityDelta INT NOT NULL,
    ReservedAfter INT NOT NULL CHECK (ReservedAfter >= 0),
    ActorUserId UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    Notes TEXT NULL
);

CREATE INDEX IF NOT EXISTS idx_tp_res_events_ticket ON public.TicketPartReservationEvents (TicketId, CreatedAt DESC);
CREATE INDEX IF NOT EXISTS idx_tp_res_events_line ON public.TicketPartReservationEvents (TicketPartId, CreatedAt DESC);

-- 6. Extend public.Invoices & public.InvoiceItems for TicketConsumption provenance + InvoiceItemConsumptionLinks
ALTER TABLE public.Invoices
    ADD COLUMN IF NOT EXISTS StockHandlingMode VARCHAR(30) NOT NULL DEFAULT 'LegacyInvoiceDeduction',
    ADD COLUMN IF NOT EXISTS HasPendingPartConsumption BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS HasReconciliationConflict BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN IF NOT EXISTS ReconciliationConflictNote TEXT NULL;

ALTER TABLE public.Invoices
    DROP CONSTRAINT IF EXISTS chk_invoices_stock_handling_mode;

ALTER TABLE public.Invoices
    ADD CONSTRAINT chk_invoices_stock_handling_mode CHECK (StockHandlingMode IN ('LegacyInvoiceDeduction', 'TicketConsumption'));

ALTER TABLE public.InvoiceItems
    ADD COLUMN IF NOT EXISTS PendingConsumptionQuantity INT NOT NULL DEFAULT 0;

ALTER TABLE public.InvoiceItems
    DROP CONSTRAINT IF EXISTS chk_invoiceitems_pending_nonneg;

ALTER TABLE public.InvoiceItems
    ADD CONSTRAINT chk_invoiceitems_pending_nonneg CHECK (PendingConsumptionQuantity >= 0);

CREATE TABLE IF NOT EXISTS public.InvoiceItemConsumptionLinks (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    InvoiceId UUID NOT NULL REFERENCES public.Invoices(Id) ON DELETE RESTRICT,
    InvoiceItemId UUID NOT NULL REFERENCES public.InvoiceItems(Id) ON DELETE RESTRICT,
    TicketPartUsageEventId UUID NOT NULL UNIQUE REFERENCES public.TicketPartUsageEvents(Id) ON DELETE RESTRICT,
    MatchedQuantity INT NOT NULL CHECK (MatchedQuantity > 0),
    UnitCostSnapshot NUMERIC(12, 4) NULL,
    MatchedCostAmount NUMERIC(12, 2) NULL,
    CostValuationStatus VARCHAR(20) NOT NULL DEFAULT 'Unknown' CHECK (CostValuationStatus IN ('Known', 'Unknown')),
    CogsJournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    RecognizedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_inv_item_cons_links_invoice ON public.InvoiceItemConsumptionLinks (InvoiceId);
CREATE INDEX IF NOT EXISTS idx_inv_item_cons_links_item ON public.InvoiceItemConsumptionLinks (InvoiceItemId);

-- 7. Update trg_enforce_ticket_lineitems_lock to allow reservation/consumption state updates on TicketParts
--    while still blocking line additions, deletions, or price/quantity/product tampering.
CREATE OR REPLACE FUNCTION public.trg_enforce_ticket_lineitems_lock()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_ticket_id UUID;
    v_status_name VARCHAR(50);
    v_has_issued_invoice BOOLEAN;
BEGIN
    v_ticket_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.TicketId ELSE NEW.TicketId END;
    SELECT s.Name INTO v_status_name
    FROM public.Tickets t
    JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.Id = v_ticket_id;

    IF v_status_name IN ('Completed', 'Cancelled') THEN
        RAISE EXCEPTION 'Ticket line items cannot be modified for tickets with status %.', v_status_name;
    END IF;

    SELECT EXISTS (
        SELECT 1 FROM public.Invoices
        WHERE TicketId = v_ticket_id AND InvoiceStatus NOT IN ('Draft', 'Cancelled')
    ) INTO v_has_issued_invoice;

    IF v_has_issued_invoice THEN
        IF TG_TABLE_NAME = 'ticketparts'
           AND TG_OP = 'UPDATE'
           AND NEW.ProductId = OLD.ProductId
           AND NEW.Quantity = OLD.Quantity
           AND NEW.UnitPrice = OLD.UnitPrice THEN
            RETURN NEW;
        END IF;
        RAISE EXCEPTION 'Ticket line items cannot be modified because an issued invoice already exists for ticket %.', v_ticket_id;
    END IF;

    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$function$;

-- 8. Record migration in public.SchemaVersions
INSERT INTO public.schemaversions (scriptname, checksum, appliedat)
VALUES (
    '20261220_01_R631_TicketPartsReservationConsumption.sql',
    current_setting('migration.checksum', true),
    NOW()
);

COMMIT;
