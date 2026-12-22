-- =============================================================================
-- Migration: 20261218_01_R631_PurchasesSuppliersAndAccounting.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01
-- Revision: Phase 11 — Database, Purchases, Suppliers, Inventory Valuation & Accounting
-- =============================================================================
-- 1. PURPOSE:
--    - Creates public.Suppliers (name, phone, address, IsActive, audit fields, CI unique name).
--    - Extends public.Products with optional PurchaseTaxRate (independent of sales GstRate).
--    - Extends public.ServiceCenterInventory with AverageUnitCost, TotalInventoryValue,
--      and ValuationStatus ('NoStock', 'Known', 'Unknown'). Existing rows with stock > 0
--      are explicitly marked 'Unknown' rather than inventing zero costs.
--    - Extends public.InventoryTransactions with UnitCost, TotalCost, PurchaseId, PurchaseItemId
--      and partial unique idempotency index on PurchaseItemId.
--    - Creates public.Purchases, public.PurchaseItems, public.PurchasePayments with
--      immutability triggers after posting.
--    - Creates minimal Chart of Accounts (public.Accounts) with protected system accounts,
--      public.JournalEntries, and public.JournalEntryLines with balanced-entry & immutability
--      enforcement.
-- 2. DEPENDENCIES:
--    - 20261216_01_R631_CatalogueAuditAndUniqueness.sql recorded in public.SchemaVersions.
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
BEGIN
    IF v_checksum IS NULL OR v_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Precondition failed: migration.checksum must be a valid 64-character SHA-256 hex string.';
    END IF;

    IF to_regclass('public.schemaversions') IS NULL THEN
        RAISE EXCEPTION 'Dependency failed: public.schemaversions does not exist.';
    END IF;

    SELECT checksum INTO v_dep_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261216_01_R631_CatalogueAuditAndUniqueness.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261216_01_R631_CatalogueAuditAndUniqueness.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_01_R631_PurchasesSuppliersAndAccounting.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261218_01_R631_PurchasesSuppliersAndAccounting.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261218_01_R631_PurchasesSuppliersAndAccounting.sql is already applied.';
        END IF;
    END IF;
END $$;

-- 1. Suppliers
CREATE TABLE IF NOT EXISTS public.Suppliers (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(150) NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    Address TEXT NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    CreatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    UpdatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL
);

CREATE UNIQUE INDEX uq_suppliers_name_ci
    ON public.Suppliers (LOWER(BTRIM(Name)));

CREATE INDEX idx_suppliers_isactive
    ON public.Suppliers (IsActive);

-- 2. Extend Products with independent PurchaseTaxRate
ALTER TABLE public.Products
    ADD COLUMN PurchaseTaxRate NUMERIC(5, 2) NULL
        CHECK (PurchaseTaxRate IS NULL OR (PurchaseTaxRate >= 0 AND PurchaseTaxRate <= 100));

-- 3. Extend ServiceCenterInventory with WAC valuation fields
ALTER TABLE public.ServiceCenterInventory
    ADD COLUMN AverageUnitCost NUMERIC(14, 4) NULL
        CHECK (AverageUnitCost IS NULL OR AverageUnitCost >= 0),
    ADD COLUMN TotalInventoryValue NUMERIC(14, 2) NULL
        CHECK (TotalInventoryValue IS NULL OR TotalInventoryValue >= 0),
    ADD COLUMN ValuationStatus VARCHAR(30) NOT NULL DEFAULT 'NoStock'
        CHECK (ValuationStatus IN ('NoStock', 'Known', 'Unknown'));

-- Preserve existing stock integrity: any pre-existing positive stock lacks verified purchase cost
UPDATE public.ServiceCenterInventory
SET ValuationStatus = CASE WHEN QuantityOnHand > 0 THEN 'Unknown' ELSE 'NoStock' END;

-- 4. Accounts & Journal Posting Engine
CREATE TABLE IF NOT EXISTS public.Accounts (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Code VARCHAR(30) NOT NULL UNIQUE,
    Name VARCHAR(150) NOT NULL,
    AccountType VARCHAR(30) NOT NULL CHECK (AccountType IN ('Asset', 'Liability', 'Equity', 'Income', 'Expense')),
    NormalBalance VARCHAR(10) NOT NULL CHECK (NormalBalance IN ('Debit', 'Credit')),
    IsSystemAccount BOOLEAN NOT NULL DEFAULT FALSE,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.Accounts (Code, Name, AccountType, NormalBalance, IsSystemAccount, IsActive)
VALUES
    ('1100', 'Cash on Hand', 'Asset', 'Debit', TRUE, TRUE),
    ('1110', 'UPI Clearing', 'Asset', 'Debit', TRUE, TRUE),
    ('1200', 'Inventory Asset', 'Asset', 'Debit', TRUE, TRUE),
    ('1300', 'Purchase Tax Recoverable (ITC)', 'Asset', 'Debit', TRUE, TRUE),
    ('1310', 'Purchase Tax Tracking (Provisional)', 'Asset', 'Debit', TRUE, TRUE),
    ('2100', 'Supplier Payable Clearing', 'Liability', 'Credit', TRUE, TRUE),
    ('3100', 'Opening Balance Equity', 'Equity', 'Credit', TRUE, TRUE)
ON CONFLICT (Code) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.JournalEntries (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    EntryNumber VARCHAR(50) NOT NULL UNIQUE,
    EntryDate DATE NOT NULL,
    SourceType VARCHAR(50) NOT NULL,
    SourceId UUID NOT NULL,
    Description TEXT NOT NULL,
    TotalDebit NUMERIC(14, 2) NOT NULL CHECK (TotalDebit > 0),
    TotalCredit NUMERIC(14, 2) NOT NULL CHECK (TotalCredit > 0),
    Status VARCHAR(20) NOT NULL DEFAULT 'Posted' CHECK (Status IN ('Posted')),
    CreatedBy UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_journalentries_balanced CHECK (TotalDebit = TotalCredit),
    CONSTRAINT uq_journalentries_source UNIQUE (SourceType, SourceId)
);

CREATE INDEX idx_journalentries_center_date
    ON public.JournalEntries (ServiceCenterId, EntryDate DESC);

CREATE TABLE IF NOT EXISTS public.JournalEntryLines (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    JournalEntryId UUID NOT NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    LineNumber INT NOT NULL CHECK (LineNumber > 0),
    AccountId UUID NOT NULL REFERENCES public.Accounts(Id) ON DELETE RESTRICT,
    DebitAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (DebitAmount >= 0),
    CreditAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (CreditAmount >= 0),
    Description TEXT NULL,
    CONSTRAINT chk_journallines_one_side CHECK ((DebitAmount > 0 AND CreditAmount = 0) OR (CreditAmount > 0 AND DebitAmount = 0)),
    UNIQUE (JournalEntryId, LineNumber)
);

CREATE INDEX idx_journalentrylines_account
    ON public.JournalEntryLines (AccountId);

-- 5. Purchases, PurchaseItems, PurchasePayments
CREATE TABLE IF NOT EXISTS public.Purchases (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    SupplierId UUID NOT NULL REFERENCES public.Suppliers(Id) ON DELETE RESTRICT,
    PurchaseNumber VARCHAR(50) NOT NULL UNIQUE,
    SupplierReference VARCHAR(100) NULL,
    PurchaseDate DATE NOT NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Draft' CHECK (Status IN ('Draft', 'Posted')),
    TaxEligibility VARCHAR(30) NOT NULL DEFAULT 'Unknown' CHECK (TaxEligibility IN ('Unknown', 'Eligible', 'Ineligible')),
    SubTotalBase NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (SubTotalBase >= 0),
    TotalTaxAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (TotalTaxAmount >= 0),
    RecoverableTaxAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (RecoverableTaxAmount >= 0),
    NonRecoverableTaxAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (NonRecoverableTaxAmount >= 0),
    GrandTotal NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (GrandTotal >= 0),
    PaymentMethod VARCHAR(30) NULL CHECK (PaymentMethod IS NULL OR PaymentMethod IN ('Cash', 'UPI')),
    PaymentReference VARCHAR(100) NULL,
    PaidAmount NUMERIC(14, 2) NOT NULL DEFAULT 0.00 CHECK (PaidAmount >= 0),
    Notes TEXT NULL,
    PostedAt TIMESTAMPTZ NULL,
    PostedBy UUID NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    JournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    IdempotencyKey VARCHAR(100) NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    CreatedBy UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    UpdatedBy UUID NULL REFERENCES public.Users(Id) ON DELETE SET NULL,
    CONSTRAINT chk_purchases_totals CHECK (GrandTotal = SubTotalBase + TotalTaxAmount),
    CONSTRAINT chk_purchases_tax_split CHECK (
        (TaxEligibility = 'Unknown' AND RecoverableTaxAmount = 0 AND NonRecoverableTaxAmount = 0) OR
        (TotalTaxAmount = RecoverableTaxAmount + NonRecoverableTaxAmount)
    ),
    CONSTRAINT chk_purchases_posted_paid CHECK (
        (Status = 'Draft') OR
        (Status = 'Posted' AND PaymentMethod IS NOT NULL AND PaidAmount = GrandTotal AND PostedAt IS NOT NULL AND PostedBy IS NOT NULL)
    )
);

CREATE UNIQUE INDEX uq_purchases_idempotency
    ON public.Purchases (IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

CREATE INDEX idx_purchases_center_date
    ON public.Purchases (ServiceCenterId, PurchaseDate DESC, CreatedAt DESC);

CREATE INDEX idx_purchases_supplier
    ON public.Purchases (SupplierId);

CREATE TABLE IF NOT EXISTS public.PurchaseItems (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    PurchaseId UUID NOT NULL REFERENCES public.Purchases(Id) ON DELETE CASCADE,
    ProductId UUID NOT NULL REFERENCES public.Products(Id) ON DELETE RESTRICT,
    ProductNameSnapshot VARCHAR(150) NOT NULL,
    Quantity INT NOT NULL CHECK (Quantity > 0),
    TaxMode VARCHAR(20) NOT NULL CHECK (TaxMode IN ('Exclusive', 'Inclusive')),
    EnteredUnitCost NUMERIC(14, 2) NOT NULL CHECK (EnteredUnitCost >= 0),
    GstRate NUMERIC(5, 2) NOT NULL CHECK (GstRate >= 0 AND GstRate <= 100),
    BaseAmount NUMERIC(14, 2) NOT NULL CHECK (BaseAmount >= 0),
    TaxAmount NUMERIC(14, 2) NOT NULL CHECK (TaxAmount >= 0),
    GrossAmount NUMERIC(14, 2) NOT NULL CHECK (GrossAmount >= 0),
    InventoryCostAmount NUMERIC(14, 2) NOT NULL CHECK (InventoryCostAmount >= 0),
    UnitInventoryCost NUMERIC(14, 4) NOT NULL CHECK (UnitInventoryCost >= 0),
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT chk_purchaseitems_gross_calc CHECK (GrossAmount = BaseAmount + TaxAmount)
);

CREATE INDEX idx_purchaseitems_purchase
    ON public.PurchaseItems (PurchaseId);

CREATE INDEX idx_purchaseitems_product
    ON public.PurchaseItems (ProductId);

CREATE TABLE IF NOT EXISTS public.PurchasePayments (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    PurchaseId UUID NOT NULL UNIQUE REFERENCES public.Purchases(Id) ON DELETE RESTRICT,
    PaymentMethod VARCHAR(30) NOT NULL CHECK (PaymentMethod IN ('Cash', 'UPI')),
    Amount NUMERIC(14, 2) NOT NULL CHECK (Amount > 0),
    PaymentReference VARCHAR(100) NULL,
    PaidAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    RecordedByUserId UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. Extend InventoryTransactions with cost and purchase linkage
ALTER TABLE public.InventoryTransactions
    ADD COLUMN UnitCost NUMERIC(14, 4) NULL CHECK (UnitCost IS NULL OR UnitCost >= 0),
    ADD COLUMN TotalCost NUMERIC(14, 2) NULL CHECK (TotalCost IS NULL OR TotalCost >= 0),
    ADD COLUMN PurchaseId UUID NULL REFERENCES public.Purchases(Id) ON DELETE RESTRICT,
    ADD COLUMN PurchaseItemId UUID NULL REFERENCES public.PurchaseItems(Id) ON DELETE RESTRICT;

CREATE UNIQUE INDEX uq_invtrans_purchase_item
    ON public.InventoryTransactions (PurchaseItemId)
    WHERE PurchaseItemId IS NOT NULL;

-- 7. Immutability Triggers
CREATE OR REPLACE FUNCTION public.trg_prevent_posted_purchase_tamper()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.Status = 'Posted' THEN
        RAISE EXCEPTION 'Posted purchases are immutable and cannot be modified or deleted.';
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_posted_purchase_tamper_trigger
BEFORE UPDATE OR DELETE ON public.Purchases
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_posted_purchase_tamper();

CREATE OR REPLACE FUNCTION public.trg_prevent_posted_purchase_items_tamper()
RETURNS TRIGGER AS $$
DECLARE
    v_purchase_id UUID;
    v_status VARCHAR(20);
BEGIN
    v_purchase_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.PurchaseId ELSE NEW.PurchaseId END;
    SELECT Status INTO v_status FROM public.Purchases WHERE Id = v_purchase_id;
    IF v_status = 'Posted' THEN
        RAISE EXCEPTION 'Items on a posted purchase are immutable and cannot be modified or deleted.';
    END IF;
    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_posted_purchase_items_tamper_trigger
BEFORE INSERT OR UPDATE OR DELETE ON public.PurchaseItems
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_posted_purchase_items_tamper();

CREATE OR REPLACE FUNCTION public.trg_prevent_journal_tamper()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'Posted journal entries and lines are immutable and cannot be updated or deleted.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_journal_entries_tamper_trigger
BEFORE UPDATE OR DELETE ON public.JournalEntries
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_journal_tamper();

CREATE OR REPLACE TRIGGER trg_prevent_journal_lines_tamper_trigger
BEFORE UPDATE OR DELETE ON public.JournalEntryLines
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_journal_tamper();

-- 8. Postconditions & SchemaVersions tracking
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.suppliers') IS NULL
       OR to_regclass('public.purchases') IS NULL
       OR to_regclass('public.purchaseitems') IS NULL
       OR to_regclass('public.purchasepayments') IS NULL
       OR to_regclass('public.accounts') IS NULL
       OR to_regclass('public.journalentries') IS NULL
       OR to_regclass('public.journalentrylines') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: one or more Phase 11 tables were not created.';
    END IF;

    INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
    VALUES (
        '20261218_01_R631_PurchasesSuppliersAndAccounting.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 11: Suppliers, Purchases, PurchaseItems, PurchasePayments, WAC inventory valuation, Accounts & JournalEntries.'
    );
END $$;

COMMIT;
