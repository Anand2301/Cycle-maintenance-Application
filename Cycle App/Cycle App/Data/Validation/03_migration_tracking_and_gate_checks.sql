-- =============================================================================
-- Read-Only Validation Script: 03_migration_tracking_and_gate_checks.sql
-- =============================================================================
-- Strictly READ-ONLY. No DDL, no DML, no writes.
-- Covers checks 12 and 13:
--  12. Migration tracking table (schemaversions) state
--  13. Migration preconditions and postconditions readiness summary
-- =============================================================================

BEGIN READ ONLY;

-- 12. Migration tracking table existence & applied migrations
SELECT to_regclass('public.schemaversions') IS NOT NULL AS schemaversions_exists;

-- Run only when schemaversions exists:
-- SELECT id, scriptname, checksum, appliedat, appliedby, executiontimems
-- FROM public.schemaversions
-- ORDER BY id;

-- 13. Pre-execution gate summary across canonical sequence 000..008
SELECT
    (SELECT COUNT(*) FROM public.cycles WHERE customerid IS NULL) AS gate_002a_null_customerid_cycles,
    (SELECT COUNT(*) FROM public.cycles cy LEFT JOIN public.customers c ON cy.customerid = c.id WHERE c.id IS NULL) AS gate_002a_orphan_customer_cycles,
    (SELECT COUNT(*) FROM public.cycles WHERE serialnumber IS NULL OR btrim(serialnumber) = '') AS gate_002b_null_serial_cycles,
    (SELECT COUNT(*) FROM public.tickets t LEFT JOIN public.users u ON t.createdby = u.id WHERE t.createdby IS NOT NULL AND u.id IS NULL) AS gate_003_orphan_createdby_tickets,
    (SELECT COUNT(*) FROM public.statuses WHERE name = 'Completed') AS gate_003_completed_status_rows,
    (SELECT COUNT(*) FROM public.tickets t INNER JOIN public.statuses s ON t.statusid = s.id WHERE s.name = 'Completed') AS gate_003_completed_ticket_count,
    (SELECT COUNT(*) FROM (SELECT ticketid FROM public.servicehistory WHERE ticketid IS NOT NULL GROUP BY ticketid HAVING COUNT(*) > 1) d) AS gate_005_dup_servicehistory_tickets;

-- 13b. Approved index presence check (postcondition for 008)
SELECT
    expected.idx_name,
    pgi.indexname IS NOT NULL AS is_present
FROM (
    VALUES
        ('ix_cycles_customerid'),
        ('ix_tickets_customerid'),
        ('ix_tickets_cycleid_createdat'),
        ('ix_tickets_statusid'),
        ('ix_tickets_assigneeid_createdat'),
        ('ix_tickets_createdat'),
        ('ix_ticketstatushistory_ticketid_changedat'),
        ('ix_servicehistory_cycleid_servicedate'),
        ('ix_servicehistory_customerid_servicedate'),
        ('ix_customers_phonenumber')
) AS expected(idx_name)
LEFT JOIN pg_indexes pgi
    ON pgi.schemaname = 'public'
   AND pgi.indexname = expected.idx_name
ORDER BY expected.idx_name;

COMMIT;
