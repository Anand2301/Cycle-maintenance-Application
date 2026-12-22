-- =============================================================================
-- Migration: 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01
-- Revision: Phase 12 — Workshop Billing, Invoices, Advances & Settlements
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

-- Preconditions
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
    v_existing_checksum TEXT;
    v_dep_checksum TEXT;
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_01_R631_PurchasesSuppliersAndAccounting.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261218_01_R631_PurchasesSuppliersAndAccounting.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql is already applied.';
        END IF;
    END IF;
END $$;

-- 1. Seed additional protected system accounts for Workshop Billing & COGS
INSERT INTO public.Accounts (Code, Name, AccountType, NormalBalance, IsSystemAccount, IsActive)
VALUES
    ('1150', 'Customer Receivable / Clearing', 'Asset', 'Debit', TRUE, TRUE),
    ('2200', 'Customer Advance Liability', 'Liability', 'Credit', TRUE, TRUE),
    ('2300', 'Output Tax Tracking (Provisional)', 'Liability', 'Credit', TRUE, TRUE),
    ('4100', 'Workshop Service Revenue', 'Income', 'Credit', TRUE, TRUE),
    ('4200', 'Workshop Parts Revenue', 'Income', 'Credit', TRUE, TRUE),
    ('5100', 'Cost of Goods Sold (COGS)', 'Expense', 'Debit', TRUE, TRUE)
ON CONFLICT (Code) DO NOTHING;

-- 2. Extend public.Invoices for Phase 12 snapshots, advances, cost provenance & idempotency
ALTER TABLE public.Invoices
    ADD COLUMN BicycleSnapshot TEXT NULL,
    ADD COLUMN TaxMode VARCHAR(20) NOT NULL DEFAULT 'Exclusive'
        CHECK (TaxMode IN ('Exclusive', 'Inclusive')),
    ADD COLUMN AdvanceAppliedAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00
        CHECK (AdvanceAppliedAmount >= 0),
    ADD COLUMN JournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    ADD COLUMN CogsJournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    ADD COLUMN HasUnknownCost BOOLEAN NOT NULL DEFAULT FALSE,
    ADD COLUMN CreatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN UpdatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    ADD COLUMN IdempotencyKey VARCHAR(100) NULL;

-- One active (non-cancelled) original invoice per ticket
CREATE UNIQUE INDEX uq_invoices_active_ticket
    ON public.Invoices (TicketId)
    WHERE InvoiceStatus <> 'Cancelled';

CREATE UNIQUE INDEX uq_invoices_issue_idempotency
    ON public.Invoices (Id, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

-- 3. Extend public.InvoiceItems for product/service/stock provenance
ALTER TABLE public.InvoiceItems
    ADD COLUMN ProductId UUID NULL REFERENCES public.Products(Id) ON DELETE RESTRICT,
    ADD COLUMN ServiceId UUID NULL REFERENCES public.Services(Id) ON DELETE RESTRICT,
    ADD COLUMN TicketPartId UUID NULL REFERENCES public.TicketParts(Id) ON DELETE RESTRICT,
    ADD COLUMN InventoryTransactionId UUID NULL REFERENCES public.InventoryTransactions(Id) ON DELETE RESTRICT,
    ADD COLUMN UnitCostSnapshot NUMERIC(14, 4) NULL
        CHECK (UnitCostSnapshot IS NULL OR UnitCostSnapshot >= 0),
    ADD COLUMN TotalCostSnapshot NUMERIC(14, 2) NULL
        CHECK (TotalCostSnapshot IS NULL OR TotalCostSnapshot >= 0),
    ADD COLUMN CostValuationStatus VARCHAR(30) NULL
        CHECK (CostValuationStatus IS NULL OR CostValuationStatus IN ('NoStock', 'Known', 'Unknown'));

CREATE UNIQUE INDEX uq_invoiceitems_invtrans
    ON public.InvoiceItems (InventoryTransactionId)
    WHERE InventoryTransactionId IS NOT NULL;

-- 4. Create public.TicketAdvances
CREATE TABLE IF NOT EXISTS public.TicketAdvances (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES public.Tickets(Id) ON DELETE RESTRICT,
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    CustomerId UUID NOT NULL REFERENCES public.CustomerProfiles(Id) ON DELETE RESTRICT,
    PaymentMethod VARCHAR(30) NOT NULL CHECK (PaymentMethod IN ('Cash', 'UPI')),
    Amount NUMERIC(12, 2) NOT NULL CHECK (Amount > 0),
    AppliedAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (AppliedAmount >= 0 AND AppliedAmount <= Amount),
    PaymentReference VARCHAR(100) NULL,
    Notes TEXT NULL,
    ReceivedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    RecordedByUserId UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    JournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    IdempotencyKey VARCHAR(100) NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_ticketadvances_ticket
    ON public.TicketAdvances (TicketId, ReceivedAt ASC);

CREATE UNIQUE INDEX uq_ticketadvances_idempotency
    ON public.TicketAdvances (TicketId, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

CREATE OR REPLACE FUNCTION public.trg_prevent_ticket_advance_tamper()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'Ticket advance receipts are immutable and cannot be deleted.';
    END IF;
    IF OLD.Amount IS DISTINCT FROM NEW.Amount
       OR OLD.TicketId IS DISTINCT FROM NEW.TicketId
       OR OLD.PaymentMethod IS DISTINCT FROM NEW.PaymentMethod THEN
        RAISE EXCEPTION 'Ticket advance amount, ticket, and payment method are immutable.';
    END IF;
    IF NEW.AppliedAmount < OLD.AppliedAmount THEN
        RAISE EXCEPTION 'Ticket advance applied amount cannot be reduced.';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_ticket_advance_tamper_trigger
BEFORE UPDATE OR DELETE ON public.TicketAdvances
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_ticket_advance_tamper();

-- 5. Extend public.Payments with ServiceCenterId, JournalEntryId, and IdempotencyKey
ALTER TABLE public.Payments
    ADD COLUMN ServiceCenterId UUID NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    ADD COLUMN JournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    ADD COLUMN IdempotencyKey VARCHAR(100) NULL;

CREATE UNIQUE INDEX uq_payments_idempotency
    ON public.Payments (InvoiceId, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

-- 5b. Allow Draft invoices to transition from temporary DRF-* number to official sequential number on issuance
CREATE OR REPLACE FUNCTION public.trg_enforce_invoice_immutability()
RETURNS TRIGGER AS $$
DECLARE
    v_actor UUID;
    v_is_admin BOOLEAN;
    v_items_taxable NUMERIC(12, 2);
    v_items_tax NUMERIC(12, 2);
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        IF OLD.InvoiceNumber IS DISTINCT FROM NEW.InvoiceNumber AND (OLD.IsLocked = TRUE OR OLD.InvoiceStatus <> 'Draft') THEN
            RAISE EXCEPTION 'InvoiceNumber is immutable once assigned.';
        END IF;
        IF (OLD.ServiceCenterId IS DISTINCT FROM NEW.ServiceCenterId) OR (OLD.TicketId IS DISTINCT FROM NEW.TicketId) THEN
            RAISE EXCEPTION 'ServiceCenterId and TicketId cannot be changed on an invoice.';
        END IF;
        IF OLD.InvoiceStatus = 'Draft' AND NEW.InvoiceStatus = 'Issued' THEN
            NEW.IssuedAt := COALESCE(NEW.IssuedAt, NOW());
            NEW.IsLocked := TRUE;
            IF EXISTS (SELECT 1 FROM InvoiceItems WHERE InvoiceId = NEW.Id) THEN
                SELECT COALESCE(SUM(TaxableValue), 0), COALESCE(SUM(CgstAmount + SgstAmount + IgstAmount), 0)
                INTO v_items_taxable, v_items_tax
                FROM InvoiceItems WHERE InvoiceId = NEW.Id;
                IF (NEW.TaxableAmount <> v_items_taxable) OR (NEW.TotalTaxAmount <> v_items_tax) THEN
                    RAISE EXCEPTION 'Invoice totals do not match itemized lines. Items taxable: %, tax: %; Invoice taxable: %, tax: %',
                        v_items_taxable, v_items_tax, NEW.TaxableAmount, NEW.TotalTaxAmount;
                END IF;
            END IF;
        END IF;
        IF OLD.InvoiceStatus <> 'Draft' AND NEW.InvoiceStatus = 'Draft' THEN
            RAISE EXCEPTION 'An issued invoice cannot be reverted to Draft.';
        END IF;
        IF OLD.InvoiceStatus = 'Cancelled' AND NEW.InvoiceStatus <> 'Cancelled' THEN
            RAISE EXCEPTION 'A cancelled invoice cannot be reopened.';
        END IF;
        IF OLD.IsLocked = TRUE OR OLD.InvoiceStatus IN ('Issued', 'PartiallyPaid', 'Paid', 'Cancelled', 'Refunded') THEN
            IF (NEW.CustomerName IS DISTINCT FROM OLD.CustomerName) OR
               (NEW.CustomerPhone IS DISTINCT FROM OLD.CustomerPhone) OR
               (NEW.CustomerEmail IS DISTINCT FROM OLD.CustomerEmail) OR
               (NEW.CustomerAddress IS DISTINCT FROM OLD.CustomerAddress) OR
               (NEW.CustomerGstin IS DISTINCT FROM OLD.CustomerGstin) OR
               (NEW.ServiceCenterName IS DISTINCT FROM OLD.ServiceCenterName) OR
               (NEW.ServiceCenterAddress IS DISTINCT FROM OLD.ServiceCenterAddress) OR
               (NEW.ServiceCenterPhone IS DISTINCT FROM OLD.ServiceCenterPhone) OR
               (NEW.ServiceCenterGstin IS DISTINCT FROM OLD.ServiceCenterGstin) OR
               (NEW.ServiceCenterStateCode IS DISTINCT FROM OLD.ServiceCenterStateCode) OR
               (NEW.SubTotal IS DISTINCT FROM OLD.SubTotal) OR
               (NEW.DiscountAmount IS DISTINCT FROM OLD.DiscountAmount) OR
               (NEW.TaxableAmount IS DISTINCT FROM OLD.TaxableAmount) OR
               (NEW.CgstAmount IS DISTINCT FROM OLD.CgstAmount) OR
               (NEW.SgstAmount IS DISTINCT FROM OLD.SgstAmount) OR
               (NEW.IgstAmount IS DISTINCT FROM OLD.IgstAmount) OR
               (NEW.TotalTaxAmount IS DISTINCT FROM OLD.TotalTaxAmount) OR
               (NEW.GrandTotal IS DISTINCT FROM OLD.GrandTotal) THEN
                RAISE EXCEPTION 'Issued invoices are legally immutable. Snapshots and totals cannot be modified.';
            END IF;
            IF NEW.InvoiceStatus = 'Cancelled' AND OLD.InvoiceStatus <> 'Cancelled' THEN
                v_actor := NULLIF(current_setting('app.current_user_id', true), '')::UUID;
                IF v_actor IS NULL THEN
                    RAISE EXCEPTION 'An authenticated administrator actor is required to cancel an issued invoice via transaction-local context (app.current_user_id).';
                END IF;
                SELECT EXISTS (
                    SELECT 1 FROM Users u
                    INNER JOIN UserRoles ur ON ur.UserId = u.Id
                    INNER JOIN Roles r ON r.Id = ur.RoleId
                    WHERE u.Id = v_actor AND u.IsActive = TRUE AND u.DeletedAt IS NULL AND r.Name = 'Admin' AND r.IsActive = TRUE
                ) INTO v_is_admin;
                IF NOT v_is_admin THEN
                    RAISE EXCEPTION 'Only active administrators can cancel issued invoices.';
                END IF;
                IF NEW.CancellationReason IS NULL OR TRIM(NEW.CancellationReason) = '' THEN
                    RAISE EXCEPTION 'A cancellation reason is mandatory when cancelling an issued invoice.';
                END IF;
                NEW.CancelledAt := COALESCE(NEW.CancelledAt, NOW());
                NEW.CancelledByUserId := v_actor;
            END IF;
        END IF;
        NEW.UpdatedAt := NOW();
        RETURN NEW;
    ELSIF (TG_OP = 'DELETE') THEN
        IF OLD.IsLocked = TRUE OR OLD.InvoiceStatus <> 'Draft' THEN
            RAISE EXCEPTION 'Issued or locked invoices cannot be deleted. Use formal invoice cancellation instead.';
        END IF;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- 6. Postconditions & SchemaVersions tracking
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.ticketadvances') IS NULL
       OR to_regclass('public.uq_invoices_active_ticket') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: Phase 12 objects were not created.';
    END IF;

    INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
    VALUES (
        '20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 12: Workshop billing, invoice snapshots, ticket advances, payment idempotency, COGS & revenue accounts.'
    );
END $$;

COMMIT;
