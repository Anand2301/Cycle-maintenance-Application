-- =============================================================================
-- 20-PRODUCTION-PREFLIGHT.sql
-- Read-only preflight validation before inserting demo data into Neon production
-- Verifies schema version, reference data, and zero collisions with existing rows
-- =============================================================================

DO $$
DECLARE
    v_tbl_count INT;
    v_mig_count INT;
    v_acc_count INT;
    v_sc_count INT;
    v_role_count INT;
    v_conflict_count INT;
BEGIN
    -- 1. Schema & Migration baseline
    SELECT COUNT(*) INTO v_tbl_count
    FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    IF v_tbl_count <> 60 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 60 public base tables, found %', v_tbl_count;
    END IF;

    SELECT COUNT(*) INTO v_mig_count FROM public.SchemaVersions;
    IF v_mig_count <> 12 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 12 SchemaVersions entries, found %', v_mig_count;
    END IF;

    SELECT COUNT(*) INTO v_acc_count FROM public.Accounts WHERE IsSystemAccount = TRUE;
    IF v_acc_count <> 19 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 19 protected system accounts, found %', v_acc_count;
    END IF;

    -- 2. Required reference data
    SELECT COUNT(*) INTO v_sc_count FROM public.ServiceCenters WHERE Code = 'MAIN' AND IsActive = TRUE;
    IF v_sc_count <> 1 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Active MAIN service center not found';
    END IF;

    SELECT COUNT(*) INTO v_role_count FROM public.Roles WHERE Name IN ('Admin', 'Manager', 'Technician');
    IF v_role_count <> 3 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 3 core roles (Admin, Manager, Technician), found %', v_role_count;
    END IF;

    -- 3. Collision checks against existing production records
    SELECT COUNT(*) INTO v_conflict_count FROM public.Users WHERE Email LIKE 'seed.%@example.com';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed staff emails already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.CustomerProfiles WHERE CustomerCode LIKE 'CUST-SEED-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed customers already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.Cycles WHERE SerialNumber LIKE 'FF-SN-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed bicycle serial numbers already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.Products WHERE Sku LIKE 'FF-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed product SKUs already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed ticket numbers already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.Invoices WHERE InvoiceNumber LIKE 'MAIN-SEED-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed invoice numbers already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.Purchases WHERE PurchaseNumber LIKE 'PUR-SEED-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed purchase numbers already exist (% rows)', v_conflict_count;
    END IF;

    SELECT COUNT(*) INTO v_conflict_count FROM public.JournalEntries WHERE EntryNumber LIKE 'JE-SEED-%';
    IF v_conflict_count > 0 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Seed journal entry numbers already exist (% rows)', v_conflict_count;
    END IF;

    RAISE NOTICE 'PRODUCTION PREFLIGHT PASS: 60 tables, 12 migrations, 19 system accounts, MAIN center, 3 roles, 0 collisions.';
END $$;

-- Snapshot of existing production counts prior to demo insertion
SELECT 'Users' AS entity, COUNT(*) AS existing_count FROM public.Users
UNION ALL SELECT 'CustomerProfiles', COUNT(*) FROM public.CustomerProfiles
UNION ALL SELECT 'Cycles', COUNT(*) FROM public.Cycles
UNION ALL SELECT 'Services', COUNT(*) FROM public.Services
UNION ALL SELECT 'Products', COUNT(*) FROM public.Products
UNION ALL SELECT 'Suppliers', COUNT(*) FROM public.Suppliers
UNION ALL SELECT 'Purchases', COUNT(*) FROM public.Purchases
UNION ALL SELECT 'ServiceCenterInventory', COUNT(*) FROM public.ServiceCenterInventory
UNION ALL SELECT 'InventoryTransactions', COUNT(*) FROM public.InventoryTransactions
UNION ALL SELECT 'Appointments', COUNT(*) FROM public.Appointments
UNION ALL SELECT 'Tickets', COUNT(*) FROM public.Tickets
UNION ALL SELECT 'Invoices', COUNT(*) FROM public.Invoices
UNION ALL SELECT 'Payments', COUNT(*) FROM public.Payments
UNION ALL SELECT 'Expenses', COUNT(*) FROM public.Expenses
UNION ALL SELECT 'JournalEntries', COUNT(*) FROM public.JournalEntries
UNION ALL SELECT 'NotificationLogs', COUNT(*) FROM public.NotificationLogs
UNION ALL SELECT 'TicketFeedback', COUNT(*) FROM public.TicketFeedback
UNION ALL SELECT 'AuditLogs', COUNT(*) FROM public.AuditLogs
ORDER BY entity;
