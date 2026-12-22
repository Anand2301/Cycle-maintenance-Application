-- =============================================================================
-- Phase 17.4 — Ticket Parts, Stock Reservation, Consumption & Invoice Verification (Read-Only)
-- Target: PostgreSQL 16 / Neon SQL Editor (60-table Phase 17.4 schema)
-- Safety: Strictly SELECT / read-only CTEs. No DDL, no DML, no views/functions.
-- =============================================================================

-- Query 01 — Product & Center Physical / Reserved / Available Quantities + WAC/Valuation (Admin-only)
WITH params AS (SELECT NULL::uuid AS product_id, NULL::text AS service_center_code)
SELECT
    sc.code AS service_center_code,
    p.id AS product_id,
    p.name AS product_name,
    COALESCE(sci.quantityonhand, 0) AS physical_qty,
    COALESCE(sci.reservedquantity, 0) AS reserved_qty,
    GREATEST(0, COALESCE(sci.quantityonhand, 0) - COALESCE(sci.reservedquantity, 0)) AS available_qty,
    sci.averageunitcost AS weighted_average_cost,
    COALESCE(sci.totalinventoryvalue, 0.00) AS physical_valuation,
    COALESCE(sci.valuationstatus, 'NoStock') AS valuation_status
FROM public.products p
CROSS JOIN public.servicecenters sc
LEFT JOIN public.servicecenterinventory sci ON sci.productid = p.id AND sci.servicecenterid = sc.id
CROSS JOIN params f
WHERE (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY p.name, sc.code;

-- Query 02 — Ticket Line Planned, Used, Remaining Reserved & Released Quantities
WITH params AS (SELECT NULL::uuid AS ticket_id, NULL::uuid AS product_id, NULL::text AS service_center_code)
SELECT
    t.ticketnumber,
    st.name AS ticket_status,
    sc.code AS service_center_code,
    tp.id AS ticket_part_id,
    tp.productid,
    tp.productname,
    tp.quantity AS planned_qty,
    tp.reservedquantity AS remaining_reserved_qty,
    tp.consumedquantity AS confirmed_used_qty,
    tp.releasedquantity AS released_qty,
    tp.linestatus,
    tp.unitprice,
    tp.gstrate
FROM public.ticketparts tp
INNER JOIN public.tickets t ON t.id = tp.ticketid
INNER JOIN public.statuses st ON st.id = t.statusid
INNER JOIN public.servicecenters sc ON sc.id = COALESCE(tp.servicecenterid, t.servicecenterid)
CROSS JOIN params f
WHERE (f.ticket_id IS NULL OR tp.ticketid = f.ticket_id)
  AND (f.product_id IS NULL OR tp.productid = f.product_id)
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY t.createdat DESC, tp.createdat ASC;

-- Query 03 — Reservation/Release Events vs Physical Inventory Movements (Separated)
WITH params AS (SELECT NULL::uuid AS ticket_id, NULL::uuid AS product_id)
SELECT
    'ReservationEvent' AS stream,
    re.createdat AS event_at,
    re.ticketid,
    re.productid,
    re.eventtype AS event_kind,
    re.quantitydelta AS qty_delta,
    re.reservedafter AS balance_after,
    re.notes
FROM public.ticketpartreservationevents re
CROSS JOIN params f
WHERE (f.ticket_id IS NULL OR re.ticketid = f.ticket_id)
  AND (f.product_id IS NULL OR re.productid = f.product_id)
UNION ALL
SELECT
    'PhysicalMovement' AS stream,
    it.createdat AS event_at,
    it.ticketid,
    it.productid,
    it.transactiontype AS event_kind,
    it.quantitychange AS qty_delta,
    it.quantityafter AS balance_after,
    it.notes
FROM public.inventorytransactions it
CROSS JOIN params f
WHERE (f.ticket_id IS NULL OR it.ticketid = f.ticket_id)
  AND (f.product_id IS NULL OR it.productid = f.product_id)
ORDER BY event_at DESC;

-- Query 04 — Product & Center Physical Stock Reconciliation
WITH ledger AS (
    SELECT servicecenterid, productid, SUM(quantitychange) AS net_ledger_qty, COUNT(*) AS tx_count
    FROM public.inventorytransactions
    GROUP BY servicecenterid, productid
)
SELECT
    sc.code AS service_center_code,
    p.id AS product_id,
    p.name AS product_name,
    COALESCE(l.net_ledger_qty, 0) AS net_ledger_qty,
    sci.quantityonhand AS physical_qty,
    sci.quantityonhand - COALESCE(l.net_ledger_qty, 0) AS variance_qty,
    sci.valuationstatus
FROM public.servicecenterinventory sci
INNER JOIN public.servicecenters sc ON sc.id = sci.servicecenterid
INNER JOIN public.products p ON p.id = sci.productid
LEFT JOIN ledger l ON l.servicecenterid = sci.servicecenterid AND l.productid = sci.productid
ORDER BY p.name, sc.code;

-- Query 05 — Reservation Sums vs Aggregate & Anomaly Detectors
WITH tp_agg AS (
    SELECT COALESCE(tp.servicecenterid, t.servicecenterid) AS servicecenterid, tp.productid,
           SUM(tp.reservedquantity) AS sum_line_reserved
    FROM public.ticketparts tp
    INNER JOIN public.tickets t ON t.id = tp.ticketid
    GROUP BY COALESCE(tp.servicecenterid, t.servicecenterid), tp.productid
)
SELECT
    sc.code AS service_center_code,
    p.name AS product_name,
    sci.quantityonhand,
    sci.reservedquantity AS aggregate_reserved,
    COALESCE(ta.sum_line_reserved, 0) AS sum_ticket_reserved,
    (sci.reservedquantity <> COALESCE(ta.sum_line_reserved, 0)) AS reservation_mismatch,
    (sci.reservedquantity > sci.quantityonhand OR sci.quantityonhand < 0 OR sci.reservedquantity < 0) AS invariant_violation
FROM public.servicecenterinventory sci
INNER JOIN public.servicecenters sc ON sc.id = sci.servicecenterid
INNER JOIN public.products p ON p.id = sci.productid
LEFT JOIN tp_agg ta ON ta.servicecenterid = sci.servicecenterid AND ta.productid = sci.productid
WHERE sci.reservedquantity <> COALESCE(ta.sum_line_reserved, 0)
   OR sci.reservedquantity > sci.quantityonhand
   OR sci.quantityonhand < 0
   OR sci.reservedquantity < 0;

-- Query 06 — Usage Event -> Movement -> WIP Journal -> Invoice Link Reconciliation
SELECT
    ue.id AS usage_event_id,
    ue.ticketid,
    ue.productid,
    ue.quantity AS used_qty,
    ue.inventorytransactionid,
    ue.unitcostsnapshot,
    ue.totalcostsnapshot,
    ue.wipjournalentryid,
    COALESCE(SUM(l.matchedquantity), 0) AS invoiced_matched_qty,
    COALESCE(SUM(l.matchedcostamount), 0.00) AS invoiced_matched_cost
FROM public.ticketpartusageevents ue
LEFT JOIN public.invoiceitemconsumptionlinks l ON l.ticketpartusageeventid = ue.id
GROUP BY ue.id, ue.ticketid, ue.productid, ue.quantity, ue.inventorytransactionid,
         ue.unitcostsnapshot, ue.totalcostsnapshot, ue.wipjournalentryid
ORDER BY ue.confirmedat DESC;

-- Query 07 — Unbilled WIP Clearing, Early-Invoice Pending Cost & Reconciliation Conflicts
WITH link_agg AS (
    SELECT invoiceitemid, SUM(matchedquantity) AS matched_qty, SUM(COALESCE(matchedcostamount, 0)) AS matched_cost
    FROM public.invoiceitemconsumptionlinks
    GROUP BY invoiceitemid
)
SELECT
    i.id AS invoice_id,
    i.invoicenumber,
    i.invoicestatus,
    i.stockhandlingmode,
    i.haspendingpartconsumption,
    i.hasreconciliationconflict,
    i.reconciliationconflictnote,
    COALESCE(SUM(CASE WHEN ii.itemtype = 'Part' THEN ii.quantity - COALESCE(la.matched_qty, 0) ELSE 0 END), 0) AS pending_part_qty,
    COALESCE(SUM(COALESCE(ii.totalcostsnapshot, la.matched_cost, 0)), 0.00) AS recognized_cogs
FROM public.invoices i
LEFT JOIN public.invoiceitems ii ON ii.invoiceid = i.id
LEFT JOIN link_agg la ON la.invoiceitemid = ii.id
GROUP BY i.id, i.invoicenumber, i.invoicestatus, i.stockhandlingmode,
         i.haspendingpartconsumption, i.hasreconciliationconflict, i.reconciliationconflictnote
ORDER BY i.createdat DESC;

-- Query 08 — Staff Activity Audit (Admin/Manager/Technician, No Credentials/PII)
SELECT
    'PartUsageConfirmed' AS action_type,
    ue.ticketid::text AS target_id,
    ue.quantity::text AS detail,
    ue.confirmedat AS action_at,
    u.firstname || ' ' || COALESCE(u.lastname, '') AS actor_name,
    u.email AS actor_email
FROM public.ticketpartusageevents ue
LEFT JOIN public.users u ON u.id = ue.confirmedbyuserid
UNION ALL
SELECT
    'Reservation_' || re.eventtype AS action_type,
    re.ticketid::text AS target_id,
    re.quantitydelta::text AS detail,
    re.createdat AS action_at,
    u.firstname || ' ' || COALESCE(u.lastname, '') AS actor_name,
    u.email AS actor_email
FROM public.ticketpartreservationevents re
LEFT JOIN public.users u ON u.id = re.actoruserid
ORDER BY action_at DESC
LIMIT 100;

-- Query 09 — SchemaVersions Tracking & Pre-Release Legacy Draft Assessment
SELECT scriptname, checksum, appliedat
FROM public.schemaversions
ORDER BY appliedat ASC, scriptname ASC;
