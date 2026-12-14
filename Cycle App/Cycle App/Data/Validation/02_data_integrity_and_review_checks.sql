-- =============================================================================
-- Read-Only Validation Script: 02_data_integrity_and_review_checks.sql
-- =============================================================================
-- Strictly READ-ONLY. No DDL, no DML, no writes.
-- Covers checks 4 through 11:
--   4. Null bicycle brand records (safe when brand column exists)
--   5. Null or empty serial numbers
--   6. Existing Completed ticket count
--   7. Existing Completed ticket IDs
--   8. Existing customer duplicate phone numbers (non-PII group summary)
--   9. Existing customer duplicate non-null email addresses (non-PII group summary)
--  10. Orphaned customer, bicycle, ticket, status, and user references
--  11. Existing service history records
-- =============================================================================

BEGIN READ ONLY;

-- 4. Bicycle brand readiness (run after 002a adds brand column; safe metadata check first)
SELECT
    EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_schema = 'public' AND table_name = 'cycles' AND column_name = 'brand'
    ) AS brand_column_exists;

-- Non-PII export query for Admin bicycle brand mapping (run once brand column exists, or omit brand before 002a):
SELECT
    id AS cycle_id,
    model,
    serialnumber,
    isactive,
    createdat
FROM public.cycles
ORDER BY createdat, id;

-- 5. Null or empty serial numbers
SELECT
    COUNT(*) AS null_or_empty_serialnumber_count
FROM public.cycles
WHERE serialnumber IS NULL OR btrim(serialnumber) = '';

SELECT
    id AS cycle_id,
    model,
    serialnumber
FROM public.cycles
WHERE serialnumber IS NULL OR btrim(serialnumber) = '';

-- 6. Existing Completed ticket count (must equal 6 before executing 003)
SELECT
    s.name AS status_name,
    COUNT(t.id) AS ticket_count
FROM public.statuses s
LEFT JOIN public.tickets t ON t.statusid = s.id
GROUP BY s.name
ORDER BY s.name;

-- 7. Existing Completed ticket IDs (non-PII metadata only)
SELECT
    t.id AS ticket_id,
    s.name AS status_name,
    t.assigneeid,
    t.createdby,
    t.updatedby,
    t.createdat,
    t.updatedat
FROM public.tickets t
INNER JOIN public.statuses s ON t.statusid = s.id
WHERE s.name = 'Completed'
ORDER BY t.createdat, t.id;

-- 8. Existing customer duplicate phone numbers (non-PII: exposes customer IDs & counts, not phone numbers)
SELECT
    COUNT(*) AS duplicate_phone_group_count,
    COALESCE(SUM(cnt - 1), 0) AS extra_duplicate_rows
FROM (
    SELECT LOWER(btrim(phonenumber)) AS norm_phone, COUNT(*) AS cnt
    FROM public.customers
    GROUP BY LOWER(btrim(phonenumber))
    HAVING COUNT(*) > 1
) d;

SELECT
    array_agg(id ORDER BY createdat, id) AS customer_ids,
    COUNT(*) AS occurrence_count,
    MIN(createdat) AS earliest_createdat,
    MAX(createdat) AS latest_createdat
FROM public.customers
GROUP BY LOWER(btrim(phonenumber))
HAVING COUNT(*) > 1;

-- 9. Existing customer duplicate non-null email addresses (non-PII: exposes customer IDs & counts, not emails)
SELECT
    COUNT(*) AS duplicate_email_group_count,
    COALESCE(SUM(cnt - 1), 0) AS extra_duplicate_rows
FROM (
    SELECT LOWER(btrim(email)) AS norm_email, COUNT(*) AS cnt
    FROM public.customers
    WHERE email IS NOT NULL AND btrim(email) <> ''
    GROUP BY LOWER(btrim(email))
    HAVING COUNT(*) > 1
) d;

SELECT
    array_agg(id ORDER BY createdat, id) AS customer_ids,
    COUNT(*) AS occurrence_count,
    MIN(createdat) AS earliest_createdat,
    MAX(createdat) AS latest_createdat
FROM public.customers
WHERE email IS NOT NULL AND btrim(email) <> ''
GROUP BY LOWER(btrim(email))
HAVING COUNT(*) > 1;

-- 10. Orphaned customer, bicycle, ticket, status, and user references
SELECT 'cycles_null_customerid' AS check_name, COUNT(*) AS issue_count
FROM public.cycles WHERE customerid IS NULL
UNION ALL
SELECT 'cycles_orphan_customerid', COUNT(*)
FROM public.cycles cy LEFT JOIN public.customers c ON cy.customerid = c.id WHERE cy.customerid IS NOT NULL AND c.id IS NULL
UNION ALL
SELECT 'tickets_orphan_customerid', COUNT(*)
FROM public.tickets t LEFT JOIN public.customers c ON t.customerid = c.id WHERE c.id IS NULL
UNION ALL
SELECT 'tickets_orphan_cycleid', COUNT(*)
FROM public.tickets t LEFT JOIN public.cycles cy ON t.cycleid = cy.id WHERE cy.id IS NULL
UNION ALL
SELECT 'tickets_orphan_statusid', COUNT(*)
FROM public.tickets t LEFT JOIN public.statuses s ON t.statusid = s.id WHERE s.id IS NULL
UNION ALL
SELECT 'tickets_orphan_priorityid', COUNT(*)
FROM public.tickets t LEFT JOIN public.priorities p ON t.priorityid = p.id WHERE p.id IS NULL
UNION ALL
SELECT 'tickets_orphan_assigneeid', COUNT(*)
FROM public.tickets t LEFT JOIN public.users u ON t.assigneeid = u.id WHERE t.assigneeid IS NOT NULL AND u.id IS NULL
UNION ALL
SELECT 'tickets_orphan_createdby', COUNT(*)
FROM public.tickets t LEFT JOIN public.users u ON t.createdby = u.id WHERE t.createdby IS NOT NULL AND u.id IS NULL
UNION ALL
SELECT 'tickets_orphan_updatedby', COUNT(*)
FROM public.tickets t LEFT JOIN public.users u ON t.updatedby = u.id WHERE t.updatedby IS NOT NULL AND u.id IS NULL;

-- 11. Existing service history records
SELECT
    COUNT(*) AS existing_servicehistory_count,
    COUNT(*) FILTER (WHERE ticketid IS NOT NULL) AS non_null_ticketid_count
FROM public.servicehistory;

COMMIT;
