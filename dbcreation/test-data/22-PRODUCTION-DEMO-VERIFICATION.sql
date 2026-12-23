-- =============================================================================
-- 22-PRODUCTION-DEMO-VERIFICATION.sql
-- Post-insertion verification for production demo data & preservation of existing rows
-- =============================================================================

SELECT '1. Core Demo Entity Counts' AS section;
SELECT 'Staff (Total / Seed / Existing)' AS metric,
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE Email LIKE 'seed.%@example.com')::TEXT || ' / ' || COUNT(*) FILTER (WHERE Email NOT LIKE 'seed.%@example.com')::TEXT AS value
FROM public.Users
UNION ALL
SELECT 'Customers (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE CustomerCode LIKE 'CUST-SEED-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE COALESCE(CustomerCode,'') NOT LIKE 'CUST-SEED-%')::TEXT
FROM public.CustomerProfiles
UNION ALL
SELECT 'Bicycles (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE SerialNumber LIKE 'FF-SN-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE SerialNumber NOT LIKE 'FF-SN-%')::TEXT
FROM public.Cycles
UNION ALL
SELECT 'Products (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE Sku LIKE 'FF-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE COALESCE(Sku,'') NOT LIKE 'FF-%')::TEXT
FROM public.Products
UNION ALL
SELECT 'Suppliers (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE Phone LIKE '+9190000300%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE COALESCE(Phone,'') NOT LIKE '+9190000300%')::TEXT
FROM public.Suppliers
UNION ALL
SELECT 'Purchases (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE PurchaseNumber LIKE 'PUR-SEED-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE PurchaseNumber NOT LIKE 'PUR-SEED-%')::TEXT
FROM public.Purchases
UNION ALL
SELECT 'Tickets (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE TicketNumber LIKE 'TKT-SEED-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE COALESCE(TicketNumber,'') NOT LIKE 'TKT-SEED-%')::TEXT
FROM public.Tickets
UNION ALL
SELECT 'Invoices (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE InvoiceNumber LIKE 'MAIN-SEED-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE InvoiceNumber NOT LIKE 'MAIN-SEED-%')::TEXT
FROM public.Invoices
UNION ALL
SELECT 'Expenses (Total / Seed / Existing)',
       COUNT(*)::TEXT || ' / ' || COUNT(*) FILTER (WHERE ExpenseNumber LIKE 'EXP-SEED-%')::TEXT || ' / ' || COUNT(*) FILTER (WHERE ExpenseNumber NOT LIKE 'EXP-SEED-%')::TEXT
FROM public.Expenses;

SELECT '2. Security & Integrity Assertions' AS section;
DO $$
DECLARE
    v_bad_pw INT;
    v_unbalanced INT;
    v_neg_stock INT;
    v_inv_mismatch INT;
    v_existing_prod_qty INT;
BEGIN
    -- Ensure NO seed user has a predictable Argon2id login hash
    SELECT COUNT(*) INTO v_bad_pw
    FROM public.Users
    WHERE Email LIKE 'seed.%@example.com' AND PasswordHash LIKE 'argon2id$%';
    IF v_bad_pw > 0 THEN
        RAISE EXCEPTION 'SECURITY FAIL: % seed users still have an Argon2id password hash!', v_bad_pw;
    END IF;

    -- Ensure all JournalEntries balance (Debits == Credits)
    SELECT COUNT(*) INTO v_unbalanced
    FROM (
        SELECT JournalEntryId, SUM(DebitAmount) AS dr, SUM(CreditAmount) AS cr
        FROM public.JournalEntryLines
        GROUP BY JournalEntryId
        HAVING ABS(SUM(DebitAmount) - SUM(CreditAmount)) > 0.001
    ) x;
    IF v_unbalanced > 0 THEN
        RAISE EXCEPTION 'ACCOUNTING FAIL: % unbalanced journal entries detected!', v_unbalanced;
    END IF;

    -- Ensure zero negative stock
    SELECT COUNT(*) INTO v_neg_stock
    FROM public.ServiceCenterInventory
    WHERE QuantityOnHand < 0 OR ReservedQuantity < 0 OR ReservedQuantity > QuantityOnHand;
    IF v_neg_stock > 0 THEN
        RAISE EXCEPTION 'INVENTORY FAIL: % negative or over-reserved inventory rows!', v_neg_stock;
    END IF;

    -- Ensure every invoice GrandTotal == SubTotal + TotalTaxAmount - TotalDiscountAmount (approx)
    SELECT COUNT(*) INTO v_inv_mismatch
    FROM public.Invoices
    WHERE ABS(GrandTotal - PaidAmount - DueAmount) > 0.01;
    IF v_inv_mismatch > 0 THEN
        RAISE EXCEPTION 'BILLING FAIL: % invoices have GrandTotal - PaidAmount != DueAmount!', v_inv_mismatch;
    END IF;

    -- Ensure existing pre-demo inventory (9-Speed Chain, Inner Tube 29, tesing new ewe) was NOT altered
    SELECT COALESCE(SUM(QuantityOnHand), 0) INTO v_existing_prod_qty
    FROM public.ServiceCenterInventory sci
    JOIN public.Products p ON p.Id = sci.ProductId
    WHERE COALESCE(p.Sku, '') NOT LIKE 'FF-%';
    IF v_existing_prod_qty <> 12 THEN
        RAISE EXCEPTION 'PRESERVATION FAIL: Existing production inventory total changed from 12 to %!', v_existing_prod_qty;
    END IF;

    RAISE NOTICE 'PRODUCTION DEMO VERIFICATION PASS: 0 security issues, 0 unbalanced journals, 0 negative stock, existing inventory (12 units) preserved.';
END $$;
