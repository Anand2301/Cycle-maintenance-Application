-- =============================================================================
-- Migration: 20261218_03_R631_AccountsExpensesAndReporting.sql
-- Target Baseline: Revision 6.3.1 + 20261214_01..04 + 20261216_01 + 20261218_01..02
-- Revision: Phase 13 — Accounts, Manual Expenses & Financial Reporting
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
    WHERE scriptname = '20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql';

    IF NOT FOUND OR v_dep_checksum !~ '^[0-9a-fA-F]{64}$' THEN
        RAISE EXCEPTION 'Dependency failed: 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql is missing or has invalid checksum.';
    END IF;

    SELECT checksum INTO v_existing_checksum
    FROM public.schemaversions
    WHERE scriptname = '20261218_03_R631_AccountsExpensesAndReporting.sql';

    IF FOUND THEN
        IF lower(v_existing_checksum) <> lower(v_checksum) THEN
            RAISE EXCEPTION 'Checksum mismatch for 20261218_03_R631_AccountsExpensesAndReporting.sql (expected %, got %).',
                v_existing_checksum, v_checksum;
        ELSE
            RAISE EXCEPTION 'Migration 20261218_03_R631_AccountsExpensesAndReporting.sql is already applied.';
        END IF;
    END IF;
END $$;

-- 1. Seed protected operating expense accounts
INSERT INTO public.Accounts (Code, Name, AccountType, NormalBalance, IsSystemAccount, IsActive)
VALUES
    ('5200', 'Workshop Operating Expenses', 'Expense', 'Debit', TRUE, TRUE),
    ('5210', 'Rent & Utilities', 'Expense', 'Debit', TRUE, TRUE),
    ('5220', 'Staff & Technician Wages', 'Expense', 'Debit', TRUE, TRUE),
    ('5230', 'Tools & Consumables', 'Expense', 'Debit', TRUE, TRUE),
    ('5290', 'Other Operating Expenses', 'Expense', 'Debit', TRUE, TRUE)
ON CONFLICT (Code) DO NOTHING;

-- 2. ExpenseCategories
CREATE TABLE IF NOT EXISTS public.ExpenseCategories (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Code VARCHAR(30) NOT NULL UNIQUE,
    Name VARCHAR(100) NOT NULL UNIQUE,
    AccountId UUID NOT NULL REFERENCES public.Accounts(Id) ON DELETE RESTRICT,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

INSERT INTO public.ExpenseCategories (Code, Name, AccountId, IsActive)
SELECT v.code, v.name, a.Id, TRUE
FROM (VALUES
    ('RENT', 'Rent', '5210'),
    ('UTILITIES', 'Utilities & Electricity', '5210'),
    ('WAGES', 'Staff & Technician Wages', '5220'),
    ('TOOLS', 'Tools & Consumables', '5230'),
    ('GENERAL', 'General Workshop Expense', '5200'),
    ('OTHER', 'Other Operating Expense', '5290')
) AS v(code, name, acc_code)
INNER JOIN public.Accounts a ON a.Code = v.acc_code
ON CONFLICT (Code) DO NOTHING;

-- 3. Expenses (paid Cash or UPI, immutable once posted)
CREATE TABLE IF NOT EXISTS public.Expenses (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ServiceCenterId UUID NOT NULL REFERENCES public.ServiceCenters(Id) ON DELETE RESTRICT,
    ExpenseNumber VARCHAR(50) NOT NULL UNIQUE,
    ExpenseDate DATE NOT NULL,
    CategoryId UUID NOT NULL REFERENCES public.ExpenseCategories(Id) ON DELETE RESTRICT,
    Description TEXT NOT NULL,
    Amount NUMERIC(14, 2) NOT NULL CHECK (Amount > 0),
    PaymentMethod VARCHAR(30) NOT NULL CHECK (PaymentMethod IN ('Cash', 'UPI')),
    PaymentReference VARCHAR(100) NULL,
    Status VARCHAR(20) NOT NULL DEFAULT 'Posted' CHECK (Status IN ('Posted')),
    JournalEntryId UUID NULL REFERENCES public.JournalEntries(Id) ON DELETE RESTRICT,
    IdempotencyKey VARCHAR(100) NULL,
    CreatedBy UUID NOT NULL REFERENCES public.Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX uq_expenses_idempotency
    ON public.Expenses (ServiceCenterId, IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;

CREATE INDEX idx_expenses_center_date
    ON public.Expenses (ServiceCenterId, ExpenseDate DESC, CreatedAt DESC);

CREATE INDEX idx_journalentries_entrydate
    ON public.JournalEntries (EntryDate, ServiceCenterId);

CREATE OR REPLACE FUNCTION public.trg_prevent_expense_tamper()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'Posted expenses are immutable and cannot be updated or deleted.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_expense_tamper_trigger
BEFORE UPDATE OR DELETE ON public.Expenses
FOR EACH ROW EXECUTE FUNCTION public.trg_prevent_expense_tamper();

-- 4. Postconditions & SchemaVersions tracking
DO $$
DECLARE
    v_checksum TEXT := NULLIF(btrim(current_setting('migration.checksum', true)), '');
BEGIN
    IF to_regclass('public.expensecategories') IS NULL
       OR to_regclass('public.expenses') IS NULL THEN
        RAISE EXCEPTION 'Postcondition failed: Phase 13 expense tables were not created.';
    END IF;

    INSERT INTO public.SchemaVersions (ScriptName, Checksum, AppliedAt, AppliedBy, ExecutionTimeMs, Notes)
    VALUES (
        '20261218_03_R631_AccountsExpensesAndReporting.sql',
        lower(v_checksum),
        NOW(),
        CURRENT_USER,
        0,
        'Phase 13: ExpenseCategories, Expenses, operating expense accounts, and reporting date index.'
    );
END $$;

COMMIT;
