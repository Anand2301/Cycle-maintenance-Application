-- =============================================================================
-- 05-preflight-validation.sql
-- Read-only pre-seed schema & reference-data verification.
-- Must pass before executing 06..14 or 15-COMPLETE-TEST-DATA.sql.
-- =============================================================================

DO $$
DECLARE
    v_tables INT;
    v_versions INT;
    v_accounts INT;
    v_center_count INT;
    v_role_count INT;
    v_status_count INT;
    v_priority_count INT;
    v_exp_cat_count INT;
BEGIN
    SELECT COUNT(*) INTO v_tables
    FROM information_schema.tables
    WHERE table_schema = 'public' AND table_type = 'BASE TABLE';

    IF v_tables < 60 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected at least 60 public base tables, found %.', v_tables;
    END IF;

    SELECT COUNT(*) INTO v_versions FROM public.schemaversions;
    IF v_versions < 12 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 12 SchemaVersions rows (through 20261220_02), found %.', v_versions;
    END IF;

    SELECT COUNT(*) INTO v_accounts FROM public.Accounts WHERE IsSystemAccount = TRUE;
    IF v_accounts < 19 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 19 protected system accounts (including 1250), found %.', v_accounts;
    END IF;

    SELECT COUNT(*) INTO v_center_count FROM public.ServiceCenters WHERE Code = 'MAIN' AND IsActive = TRUE;
    IF v_center_count <> 1 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected active MAIN service centre, found %.', v_center_count;
    END IF;

    SELECT COUNT(*) INTO v_role_count FROM public.Roles WHERE Name IN ('Admin', 'Manager', 'Technician') AND IsActive = TRUE;
    IF v_role_count <> 3 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected Admin, Manager, Technician active roles, found %.', v_role_count;
    END IF;

    SELECT COUNT(*) INTO v_status_count FROM public.Statuses WHERE IsActive = TRUE;
    IF v_status_count < 9 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 9 active ticket statuses, found %.', v_status_count;
    END IF;

    SELECT COUNT(*) INTO v_priority_count FROM public.Priorities WHERE IsActive = TRUE;
    IF v_priority_count < 4 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 4 active priorities, found %.', v_priority_count;
    END IF;

    SELECT COUNT(*) INTO v_exp_cat_count FROM public.ExpenseCategories WHERE IsActive = TRUE;
    IF v_exp_cat_count < 6 THEN
        RAISE EXCEPTION 'PREFLIGHT FAIL: Expected 6 active expense categories, found %.', v_exp_cat_count;
    END IF;

    RAISE NOTICE 'PREFLIGHT PASS: tables=%, versions=%, system_accounts=%, main_center=%, roles=%',
        v_tables, v_versions, v_accounts, v_center_count, v_role_count;
END $$;
