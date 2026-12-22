-- =============================================================================
-- Phase 17.3 — Admin Inventory Lifecycle Verification Queries (Read-Only)
-- Target: PostgreSQL 16 / Neon SQL Editor (public schema, 57-table baseline)
-- Safety: Strictly SELECT / read-only CTEs only. No DDL, no DML, no views/functions.
--
-- Optional Filters:
--   Each query includes a `params` CTE at the top where you can replace NULL
--   with a specific UUID or text filter, e.g.:
--     '865d898e-bd64-4898-8f36-c1e57b719a83'::uuid  (product_id)
--     'Brake Pad'::text                               (product_name ILIKE match)
--     'MAIN'::text                                    (service_center_code)
-- =============================================================================


-- -----------------------------------------------------------------------------
-- Query 01 — Parts Catalogue
-- Expected output: One row per catalogue product with ID, name, purchase cost,
-- selling price, GST percentage, and active status.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name
)
SELECT
    p.id AS product_id,
    p.sku,
    p.name AS product_name,
    p.costprice AS purchase_cost,
    p.unitprice AS selling_price,
    p.gstrate AS sales_gst_percent,
    p.purchasetaxrate AS default_purchase_gst_percent,
    p.isactive AS is_active,
    p.createdat AS created_at,
    p.updatedat AS updated_at
FROM public.products p
CROSS JOIN params f
WHERE (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
ORDER BY p.name ASC, p.id ASC;


-- -----------------------------------------------------------------------------
-- Query 02 — Supplier Purchase History
-- Expected output: One row per purchase line item showing supplier, purchase
-- number/date/status, product name, quantity, entered unit cost, tax, and gross total.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    s.id AS supplier_id,
    s.name AS supplier_name,
    sc.code AS service_center_code,
    sc.name AS service_center_name,
    pur.id AS purchase_id,
    pur.purchasenumber AS purchase_number,
    pur.purchasedate AS purchase_date,
    pur.status AS purchase_status,
    pur.taxeligibility AS tax_eligibility,
    pi.productid AS product_id,
    pi.productnamesnapshot AS product_name,
    pi.quantity,
    pi.taxmode AS tax_mode,
    pi.enteredunitcost AS entered_unit_cost,
    pi.gstrate AS gst_percent,
    pi.baseamount AS base_amount,
    pi.taxamount AS tax_amount,
    pi.grossamount AS line_total_amount,
    pi.unitinventorycost AS inventory_unit_cost,
    pur.grandtotal AS purchase_grand_total,
    pur.paidamount AS purchase_paid_amount
FROM public.purchases pur
INNER JOIN public.suppliers s ON s.id = pur.supplierid
INNER JOIN public.servicecenters sc ON sc.id = pur.servicecenterid
INNER JOIN public.purchaseitems pi ON pi.purchaseid = pur.id
CROSS JOIN params f
WHERE (f.product_id IS NULL OR pi.productid = f.product_id)
  AND (f.product_name IS NULL OR pi.productnamesnapshot ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY pur.purchasedate DESC, pur.createdat DESC, pi.id ASC;


-- -----------------------------------------------------------------------------
-- Query 03 — Combined Parts and Inventory
-- Expected output: Every active/inactive catalogue product paired with its
-- service-centre inventory (including products never purchased: quantity = 0).
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    p.id AS product_id,
    p.name AS product_name,
    p.costprice AS catalogue_purchase_cost,
    p.unitprice AS selling_price,
    p.gstrate AS sales_gst_percent,
    p.isactive AS product_active,
    sc.id AS service_center_id,
    sc.code AS service_center_code,
    sc.name AS service_center_name,
    COALESCE(sci.quantityonhand, 0) AS available_quantity,
    sci.averageunitcost AS weighted_average_cost,
    COALESCE(sci.totalinventoryvalue, 0.00) AS inventory_valuation,
    COALESCE(sci.valuationstatus, 'NotStocked') AS valuation_status,
    COALESCE(sci.reorderthreshold, 0) AS low_stock_threshold,
    sci.lastrestockedat AS last_restocked_at
FROM public.products p
LEFT JOIN public.servicecenterinventory sci ON sci.productid = p.id
LEFT JOIN public.servicecenters sc ON sc.id = sci.servicecenterid
CROSS JOIN params f
WHERE (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code OR sci.id IS NULL)
ORDER BY p.name ASC, sc.code ASC NULLS LAST;


-- -----------------------------------------------------------------------------
-- Query 04 — Multiple Purchases of the Same Part
-- Expected output: Grouped by product and service centre showing first purchase,
-- second purchase, total posted received quantity, and actual weighted average cost.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
),
ranked_purchases AS (
    SELECT
        pi.productid,
        p.name AS product_name,
        pur.servicecenterid,
        sc.code AS service_center_code,
        sc.name AS service_center_name,
        pur.purchasenumber,
        pur.purchasedate,
        pur.postedat,
        pi.quantity,
        pi.unitinventorycost,
        pi.inventorycostamount,
        ROW_NUMBER() OVER (
            PARTITION BY pi.productid, pur.servicecenterid
            ORDER BY pur.purchasedate ASC, pur.postedat ASC NULLS LAST, pur.createdat ASC, pi.id ASC
        ) AS purchase_seq
    FROM public.purchaseitems pi
    INNER JOIN public.purchases pur ON pur.id = pi.purchaseid
    INNER JOIN public.products p ON p.id = pi.productid
    INNER JOIN public.servicecenters sc ON sc.id = pur.servicecenterid
    CROSS JOIN params f
    WHERE pur.status = 'Posted'
      AND (f.product_id IS NULL OR pi.productid = f.product_id)
      AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
      AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
)
SELECT
    rp.productid AS product_id,
    rp.product_name,
    rp.service_center_code,
    rp.service_center_name,
    COUNT(*) AS posted_purchase_lines,
    MAX(CASE WHEN rp.purchase_seq = 1 THEN rp.purchasenumber END) AS first_purchase_number,
    MAX(CASE WHEN rp.purchase_seq = 1 THEN rp.quantity END) AS first_purchase_qty,
    MAX(CASE WHEN rp.purchase_seq = 1 THEN rp.unitinventorycost END) AS first_purchase_unit_cost,
    MAX(CASE WHEN rp.purchase_seq = 2 THEN rp.purchasenumber END) AS second_purchase_number,
    MAX(CASE WHEN rp.purchase_seq = 2 THEN rp.quantity END) AS second_purchase_qty,
    MAX(CASE WHEN rp.purchase_seq = 2 THEN rp.unitinventorycost END) AS second_purchase_unit_cost,
    SUM(rp.quantity) AS total_received_qty,
    SUM(rp.inventorycostamount) AS total_received_cost,
    ROUND(SUM(rp.inventorycostamount) / NULLIF(SUM(rp.quantity), 0), 4) AS calculated_weighted_avg_cost,
    sci.averageunitcost AS current_inventory_wac,
    sci.quantityonhand AS current_stock_qty
FROM ranked_purchases rp
LEFT JOIN public.servicecenterinventory sci
    ON sci.productid = rp.productid AND sci.servicecenterid = rp.servicecenterid
GROUP BY
    rp.productid,
    rp.product_name,
    rp.service_center_code,
    rp.service_center_name,
    sci.averageunitcost,
    sci.quantityonhand
ORDER BY rp.product_name ASC, rp.service_center_code ASC;


-- -----------------------------------------------------------------------------
-- Query 05 — Complete Stock Movement History
-- Expected output: Chronological inventory ledger with stock added, stock
-- consumed, linked purchase/ticket/invoice references, and running balance.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    it.id AS transaction_id,
    p.id AS product_id,
    p.name AS product_name,
    sc.code AS service_center_code,
    sc.name AS service_center_name,
    it.createdat AS transaction_date,
    it.transactiontype AS transaction_type,
    CASE WHEN it.quantitychange > 0 THEN it.quantitychange ELSE 0 END AS stock_added,
    CASE WHEN it.quantitychange < 0 THEN ABS(it.quantitychange) ELSE 0 END AS stock_consumed,
    it.quantitychange AS net_quantity_change,
    it.quantityafter AS recorded_balance_after,
    SUM(it.quantitychange) OVER (
        PARTITION BY it.servicecenterid, it.productid
        ORDER BY it.createdat ASC, it.id ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS ledger_running_balance,
    it.unitcost AS unit_cost,
    it.totalcost AS total_cost,
    pur.purchasenumber AS associated_purchase_number,
    t.ticketnumber AS associated_ticket_number,
    inv.invoicenumber AS associated_invoice_number,
    it.referencenumber AS transaction_reference,
    it.notes
FROM public.inventorytransactions it
INNER JOIN public.products p ON p.id = it.productid
INNER JOIN public.servicecenters sc ON sc.id = it.servicecenterid
LEFT JOIN public.purchases pur ON pur.id = it.purchaseid
LEFT JOIN public.tickets t ON t.id = it.ticketid
LEFT JOIN public.invoiceitems ii ON ii.inventorytransactionid = it.id
LEFT JOIN public.invoices inv ON inv.id = ii.invoiceid
CROSS JOIN params f
WHERE (f.product_id IS NULL OR it.productid = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY p.name ASC, sc.code ASC, it.createdat ASC, it.id ASC;


-- -----------------------------------------------------------------------------
-- Query 06 — Service Tickets and Parts Used
-- Expected output: Shows parts recorded in TicketParts (if any) AND parts
-- attached to ticket invoices (InvoiceItems where ItemType = 'Part'), plus
-- whether inventory consumption has been recorded.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    'TicketParts' AS source_table,
    t.id AS ticket_id,
    t.ticketnumber AS ticket_number,
    st.name AS ticket_status,
    sc.code AS service_center_code,
    tp.productid AS product_id,
    tp.productname AS product_name,
    tp.quantity,
    tp.unitprice AS selling_price,
    (tp.inventorytransactionid IS NOT NULL) AS inventory_consumption_recorded,
    tp.inventorytransactionid AS inventory_transaction_id,
    NULL::varchar AS invoice_number,
    NULL::varchar AS invoice_status
FROM public.ticketparts tp
INNER JOIN public.tickets t ON t.id = tp.ticketid
INNER JOIN public.statuses st ON st.id = t.statusid
INNER JOIN public.servicecenters sc ON sc.id = t.servicecenterid
CROSS JOIN params f
WHERE (f.product_id IS NULL OR tp.productid = f.product_id)
  AND (f.product_name IS NULL OR tp.productname ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)

UNION ALL

SELECT
    'InvoiceItems' AS source_table,
    t.id AS ticket_id,
    t.ticketnumber AS ticket_number,
    st.name AS ticket_status,
    sc.code AS service_center_code,
    ii.productid AS product_id,
    COALESCE(p.name, ii.description) AS product_name,
    ii.quantity,
    ii.unitprice AS selling_price,
    (ii.inventorytransactionid IS NOT NULL) AS inventory_consumption_recorded,
    ii.inventorytransactionid AS inventory_transaction_id,
    inv.invoicenumber AS invoice_number,
    inv.invoicestatus AS invoice_status
FROM public.invoiceitems ii
INNER JOIN public.invoices inv ON inv.id = ii.invoiceid
INNER JOIN public.tickets t ON t.id = inv.ticketid
INNER JOIN public.statuses st ON st.id = t.statusid
INNER JOIN public.servicecenters sc ON sc.id = inv.servicecenterid
LEFT JOIN public.products p ON p.id = ii.productid
CROSS JOIN params f
WHERE ii.itemtype = 'Part'
  AND (f.product_id IS NULL OR ii.productid = f.product_id)
  AND (f.product_name IS NULL OR COALESCE(p.name, ii.description) ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY ticket_number DESC, source_table ASC;


-- -----------------------------------------------------------------------------
-- Query 07 — Pending Stock Consumption
-- Expected output: Parts selected on TicketParts or Draft Invoices that have
-- not yet been deducted (InventoryTransactionId IS NULL). Note: The current
-- schema has NO reservation table/column; all pending rows are unreserved.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    'UnreservedTicketPart' AS pending_type,
    t.ticketnumber AS ticket_number,
    st.name AS ticket_status,
    NULL::varchar AS invoice_number,
    NULL::varchar AS invoice_status,
    sc.code AS service_center_code,
    tp.productid AS product_id,
    tp.productname AS product_name,
    tp.quantity AS pending_quantity,
    COALESCE(sci.quantityonhand, 0) AS current_physical_stock,
    FALSE AS is_stock_reserved
FROM public.ticketparts tp
INNER JOIN public.tickets t ON t.id = tp.ticketid
INNER JOIN public.statuses st ON st.id = t.statusid
INNER JOIN public.servicecenters sc ON sc.id = t.servicecenterid
LEFT JOIN public.servicecenterinventory sci
    ON sci.servicecenterid = t.servicecenterid AND sci.productid = tp.productid
CROSS JOIN params f
WHERE tp.inventorytransactionid IS NULL
  AND st.isterminal = FALSE
  AND (f.product_id IS NULL OR tp.productid = f.product_id)
  AND (f.product_name IS NULL OR tp.productname ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)

UNION ALL

SELECT
    'UnreservedDraftInvoicePart' AS pending_type,
    t.ticketnumber AS ticket_number,
    st.name AS ticket_status,
    inv.invoicenumber AS invoice_number,
    inv.invoicestatus AS invoice_status,
    sc.code AS service_center_code,
    ii.productid AS product_id,
    COALESCE(p.name, ii.description) AS product_name,
    ii.quantity AS pending_quantity,
    COALESCE(sci.quantityonhand, 0) AS current_physical_stock,
    FALSE AS is_stock_reserved
FROM public.invoiceitems ii
INNER JOIN public.invoices inv ON inv.id = ii.invoiceid
INNER JOIN public.tickets t ON t.id = inv.ticketid
INNER JOIN public.statuses st ON st.id = t.statusid
INNER JOIN public.servicecenters sc ON sc.id = inv.servicecenterid
LEFT JOIN public.products p ON p.id = ii.productid
LEFT JOIN public.servicecenterinventory sci
    ON sci.servicecenterid = inv.servicecenterid AND sci.productid = ii.productid
CROSS JOIN params f
WHERE ii.itemtype = 'Part'
  AND ii.inventorytransactionid IS NULL
  AND inv.invoicestatus = 'Draft'
  AND (f.product_id IS NULL OR ii.productid = f.product_id)
  AND (f.product_name IS NULL OR COALESCE(p.name, ii.description) ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY ticket_number DESC, product_name ASC;


-- -----------------------------------------------------------------------------
-- Query 08 — Invoice and Inventory Deduction
-- Expected output: Issued/Paid part invoice lines linked to their ticket,
-- InventoryTransactions deduction reference, and recorded COGS snapshot.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    inv.id AS invoice_id,
    inv.invoicenumber AS invoice_number,
    inv.invoicestatus AS invoice_status,
    inv.paymentstatus AS payment_status,
    inv.issuedat AS issued_at,
    t.ticketnumber AS ticket_number,
    sc.code AS service_center_code,
    ii.productid AS product_id,
    COALESCE(p.name, ii.description) AS product_name,
    ii.quantity AS invoiced_quantity,
    ii.unitprice AS unit_selling_price,
    ii.taxablevalue AS revenue_excl_gst,
    (ii.cgstamount + ii.sgstamount + ii.igstamount) AS line_gst_amount,
    ii.totalamount AS line_total_incl_gst,
    it.id AS inventory_transaction_id,
    it.referencenumber AS stock_movement_reference,
    it.quantitychange AS stock_qty_change,
    ii.unitcostsnapshot AS unit_cogs_snapshot,
    ii.totalcostsnapshot AS recorded_cogs,
    ii.costvaluationstatus AS cost_valuation_status
FROM public.invoices inv
INNER JOIN public.invoiceitems ii ON ii.invoiceid = inv.id
INNER JOIN public.tickets t ON t.id = inv.ticketid
INNER JOIN public.servicecenters sc ON sc.id = inv.servicecenterid
LEFT JOIN public.products p ON p.id = ii.productid
LEFT JOIN public.inventorytransactions it ON it.id = ii.inventorytransactionid
CROSS JOIN params f
WHERE ii.itemtype = 'Part'
  AND inv.invoicestatus <> 'Draft'
  AND (f.product_id IS NULL OR ii.productid = f.product_id)
  AND (f.product_name IS NULL OR COALESCE(p.name, ii.description) ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY inv.issuedat DESC NULLS LAST, inv.invoicenumber DESC, ii.id ASC;


-- -----------------------------------------------------------------------------
-- Query 09 — Inventory Reconciliation
-- Expected output: Compares ledger sums (Received, ConsumedInTicket, Transfers,
-- Returns, Damaged, ManualAdjustment) against ServiceCenterInventory.QuantityOnHand.
-- Accounts for products with pre-ledger balances or Unknown valuation status.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
),
ledger_summary AS (
    SELECT
        it.servicecenterid,
        it.productid,
        SUM(CASE WHEN it.transactiontype = 'Received' THEN it.quantitychange ELSE 0 END) AS received_qty,
        SUM(CASE WHEN it.transactiontype = 'ConsumedInTicket' THEN ABS(it.quantitychange) ELSE 0 END) AS consumed_qty,
        SUM(CASE WHEN it.transactiontype IN ('InterCenterTransferIn', 'InterCenterTransferOut') THEN it.quantitychange ELSE 0 END) AS net_transfer_qty,
        SUM(CASE WHEN it.transactiontype = 'Return' THEN it.quantitychange ELSE 0 END) AS return_qty,
        SUM(CASE WHEN it.transactiontype = 'Damaged' THEN it.quantitychange ELSE 0 END) AS damaged_qty,
        SUM(CASE WHEN it.transactiontype = 'ManualAdjustment' THEN it.quantitychange ELSE 0 END) AS manual_adjustment_qty,
        SUM(it.quantitychange) AS net_ledger_qty,
        COUNT(*) AS movement_count
    FROM public.inventorytransactions it
    GROUP BY it.servicecenterid, it.productid
)
SELECT
    sc.code AS service_center_code,
    p.id AS product_id,
    p.name AS product_name,
    COALESCE(ls.received_qty, 0) AS received_qty,
    COALESCE(ls.consumed_qty, 0) AS consumed_qty,
    COALESCE(ls.net_transfer_qty, 0) AS net_transfer_qty,
    COALESCE(ls.return_qty, 0) AS return_qty,
    COALESCE(ls.damaged_qty, 0) AS damaged_qty,
    COALESCE(ls.manual_adjustment_qty, 0) AS manual_adjustment_qty,
    COALESCE(ls.net_ledger_qty, 0) AS net_ledger_qty,
    COALESCE(sci.quantityonhand, 0) AS current_inventory_qty,
    COALESCE(sci.quantityonhand, 0) - COALESCE(ls.net_ledger_qty, 0) AS implied_opening_or_variance_qty,
    COALESCE(sci.valuationstatus, 'NotStocked') AS valuation_status,
    CASE
        WHEN COALESCE(sci.quantityonhand, 0) = COALESCE(ls.net_ledger_qty, 0) THEN 'RECONCILED'
        WHEN COALESCE(ls.movement_count, 0) = 0 AND COALESCE(sci.quantityonhand, 0) > 0 THEN 'OPENING_OR_LEGACY_BALANCE'
        WHEN sci.valuationstatus = 'Unknown' THEN 'UNKNOWN_HISTORICAL_VALUATION'
        ELSE 'DISCREPANCY_INVESTIGATE'
    END AS reconciliation_status
FROM public.servicecenterinventory sci
INNER JOIN public.products p ON p.id = sci.productid
INNER JOIN public.servicecenters sc ON sc.id = sci.servicecenterid
LEFT JOIN ledger_summary ls ON ls.servicecenterid = sci.servicecenterid AND ls.productid = sci.productid
CROSS JOIN params f
WHERE (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY p.name ASC, sc.code ASC;


-- -----------------------------------------------------------------------------
-- Query 10 — Duplicate Stock Deduction
-- Expected output: Detects if the same invoice/ticket/product has multiple
-- ConsumedInTicket transactions when only one line expected, or multiple
-- transactions referencing the same InventoryTransactionId / line.
-- Legitimate distinct invoice lines each have their own InventoryTransactionId.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
),
consumption_counts AS (
    SELECT
        it.servicecenterid,
        it.ticketid,
        it.referencenumber AS invoice_number,
        it.productid,
        COUNT(*) AS tx_count,
        SUM(ABS(it.quantitychange)) AS total_tx_consumed_qty
    FROM public.inventorytransactions it
    WHERE it.transactiontype = 'ConsumedInTicket'
    GROUP BY it.servicecenterid, it.ticketid, it.referencenumber, it.productid
),
invoice_line_counts AS (
    SELECT
        inv.servicecenterid,
        inv.ticketid,
        inv.invoicenumber,
        ii.productid,
        COUNT(*) AS part_line_count,
        SUM(ii.quantity) AS total_invoiced_qty,
        COUNT(DISTINCT ii.inventorytransactionid) AS distinct_linked_tx_count
    FROM public.invoices inv
    INNER JOIN public.invoiceitems ii ON ii.invoiceid = inv.id
    WHERE ii.itemtype = 'Part'
      AND inv.invoicestatus <> 'Draft'
      AND inv.invoicestatus <> 'Cancelled'
    GROUP BY inv.servicecenterid, inv.ticketid, inv.invoicenumber, ii.productid
)
SELECT
    sc.code AS service_center_code,
    p.id AS product_id,
    p.name AS product_name,
    cc.invoice_number,
    t.ticketnumber AS ticket_number,
    COALESCE(ilc.part_line_count, 0) AS invoice_part_line_count,
    COALESCE(ilc.total_invoiced_qty, 0) AS total_invoiced_qty,
    cc.tx_count AS consumed_tx_count,
    cc.total_tx_consumed_qty,
    COALESCE(ilc.distinct_linked_tx_count, 0) AS distinct_linked_tx_count
FROM consumption_counts cc
INNER JOIN public.products p ON p.id = cc.productid
INNER JOIN public.servicecenters sc ON sc.id = cc.servicecenterid
LEFT JOIN public.tickets t ON t.id = cc.ticketid
LEFT JOIN invoice_line_counts ilc
    ON ilc.servicecenterid = cc.servicecenterid
   AND ilc.invoicenumber = cc.invoice_number
   AND ilc.productid = cc.productid
CROSS JOIN params f
WHERE (cc.tx_count > COALESCE(ilc.part_line_count, 0)
    OR cc.total_tx_consumed_qty <> COALESCE(ilc.total_invoiced_qty, 0))
  AND (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY cc.invoice_number DESC, p.name ASC;


-- -----------------------------------------------------------------------------
-- Query 11 — Insufficient Inventory and Over-allocation
-- Expected output: Identifies negative stock, invalid quantities, or unconsumed
-- Draft Invoice / TicketParts demand exceeding current ServiceCenterInventory.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
),
pending_demand AS (
    SELECT
        inv.servicecenterid,
        ii.productid,
        SUM(ii.quantity) AS unissued_draft_qty
    FROM public.invoiceitems ii
    INNER JOIN public.invoices inv ON inv.id = ii.invoiceid
    WHERE ii.itemtype = 'Part'
      AND ii.productid IS NOT NULL
      AND ii.inventorytransactionid IS NULL
      AND inv.invoicestatus = 'Draft'
    GROUP BY inv.servicecenterid, ii.productid
)
SELECT
    sc.code AS service_center_code,
    p.id AS product_id,
    p.name AS product_name,
    COALESCE(sci.quantityonhand, 0) AS physical_stock_qty,
    COALESCE(pd.unissued_draft_qty, 0) AS unissued_draft_demand_qty,
    COALESCE(sci.quantityonhand, 0) - COALESCE(pd.unissued_draft_qty, 0) AS projected_remaining_qty,
    CASE
        WHEN COALESCE(sci.quantityonhand, 0) < 0 THEN 'NEGATIVE_STOCK'
        WHEN COALESCE(pd.unissued_draft_qty, 0) > COALESCE(sci.quantityonhand, 0) THEN 'DRAFT_DEMAND_EXCEEDS_STOCK'
        ELSE 'OK'
    END AS risk_status
FROM public.products p
CROSS JOIN public.servicecenters sc
LEFT JOIN public.servicecenterinventory sci
    ON sci.productid = p.id AND sci.servicecenterid = sc.id
LEFT JOIN pending_demand pd
    ON pd.productid = p.id AND pd.servicecenterid = sc.id
CROSS JOIN params f
WHERE (COALESCE(sci.quantityonhand, 0) < 0
    OR COALESCE(pd.unissued_draft_qty, 0) > COALESCE(sci.quantityonhand, 0))
  AND (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
ORDER BY p.name ASC, sc.code ASC;


-- -----------------------------------------------------------------------------
-- Query 12 — Product Profitability
-- Expected output: Sold quantity, sales revenue excluding GST, recorded COGS,
-- and gross profit per product. Never invents COGS for Unknown valuation rows.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
)
SELECT
    p.id AS product_id,
    p.name AS product_name,
    SUM(ii.quantity) AS sold_quantity,
    SUM(ii.taxablevalue) AS sales_revenue_excl_gst,
    SUM(CASE WHEN ii.costvaluationstatus = 'Known' THEN COALESCE(ii.totalcostsnapshot, 0) ELSE 0 END) AS recorded_cogs_known,
    BOOL_OR(ii.costvaluationstatus = 'Unknown') AS has_unknown_cost_lines,
    CASE
        WHEN BOOL_OR(ii.costvaluationstatus = 'Unknown') THEN NULL
        ELSE SUM(ii.taxablevalue) - SUM(COALESCE(ii.totalcostsnapshot, 0))
    END AS gross_profit
FROM public.invoiceitems ii
INNER JOIN public.invoices inv ON inv.id = ii.invoiceid
INNER JOIN public.products p ON p.id = ii.productid
INNER JOIN public.servicecenters sc ON sc.id = inv.servicecenterid
CROSS JOIN params f
WHERE ii.itemtype = 'Part'
  AND inv.invoicestatus IN ('Issued', 'PartiallyPaid', 'Paid')
  AND (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
  AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
GROUP BY p.id, p.name
ORDER BY sales_revenue_excl_gst DESC, p.name ASC;


-- -----------------------------------------------------------------------------
-- Query 13 — Complete Product Lifecycle (Pre-aggregated CTEs — Zero Fan-Out)
-- Expected output: Consolidated single-row-per-product lifecycle summary with
-- supplier purchases, consumed qty, current stock, WAC, valuation, revenue,
-- COGS, and gross profit without join-multiplication double counting.
-- -----------------------------------------------------------------------------
WITH params AS (
    SELECT
        NULL::uuid AS product_id,
        NULL::text AS product_name,
        NULL::text AS service_center_code
),
purchase_agg AS (
    SELECT
        pi.productid,
        COUNT(DISTINCT pur.id) AS posted_purchase_count,
        STRING_AGG(DISTINCT s.name, ', ' ORDER BY s.name) AS suppliers,
        SUM(pi.quantity) AS total_qty_purchased,
        SUM(pi.inventorycostamount) AS total_purchase_inventory_cost
    FROM public.purchaseitems pi
    INNER JOIN public.purchases pur ON pur.id = pi.purchaseid
    INNER JOIN public.suppliers s ON s.id = pur.supplierid
    INNER JOIN public.servicecenters sc ON sc.id = pur.servicecenterid
    CROSS JOIN params f
    WHERE pur.status = 'Posted'
      AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
    GROUP BY pi.productid
),
movement_agg AS (
    SELECT
        it.productid,
        SUM(CASE WHEN it.transactiontype = 'ConsumedInTicket' THEN ABS(it.quantitychange) ELSE 0 END) AS total_qty_consumed
    FROM public.inventorytransactions it
    INNER JOIN public.servicecenters sc ON sc.id = it.servicecenterid
    CROSS JOIN params f
    WHERE (f.service_center_code IS NULL OR sc.code = f.service_center_code)
    GROUP BY it.productid
),
inventory_agg AS (
    SELECT
        sci.productid,
        SUM(sci.quantityonhand) AS current_stock_qty,
        CASE
            WHEN SUM(sci.quantityonhand) > 0 THEN ROUND(SUM(sci.totalinventoryvalue) / SUM(sci.quantityonhand), 4)
            ELSE MAX(sci.averageunitcost)
        END AS weighted_average_cost,
        SUM(sci.totalinventoryvalue) AS inventory_valuation
    FROM public.servicecenterinventory sci
    INNER JOIN public.servicecenters sc ON sc.id = sci.servicecenterid
    CROSS JOIN params f
    WHERE (f.service_center_code IS NULL OR sc.code = f.service_center_code)
    GROUP BY sci.productid
),
sales_agg AS (
    SELECT
        ii.productid,
        SUM(ii.quantity) AS total_qty_sold,
        SUM(ii.taxablevalue) AS total_sales_revenue_excl_gst,
        SUM(CASE WHEN ii.costvaluationstatus = 'Known' THEN COALESCE(ii.totalcostsnapshot, 0) ELSE 0 END) AS total_cogs,
        BOOL_OR(ii.costvaluationstatus = 'Unknown') AS has_unknown_cogs
    FROM public.invoiceitems ii
    INNER JOIN public.invoices inv ON inv.id = ii.invoiceid
    INNER JOIN public.servicecenters sc ON sc.id = inv.servicecenterid
    CROSS JOIN params f
    WHERE ii.itemtype = 'Part'
      AND inv.invoicestatus IN ('Issued', 'PartiallyPaid', 'Paid')
      AND (f.service_center_code IS NULL OR sc.code = f.service_center_code)
    GROUP BY ii.productid
)
SELECT
    p.id AS product_id,
    p.name AS product_name,
    COALESCE(pa.suppliers, '—') AS suppliers,
    COALESCE(pa.posted_purchase_count, 0) AS posted_purchase_count,
    COALESCE(pa.total_qty_purchased, 0) AS total_qty_purchased,
    COALESCE(ma.total_qty_consumed, 0) AS total_qty_consumed,
    0 AS quantity_reserved,
    COALESCE(ia.current_stock_qty, 0) AS current_stock_qty,
    ia.weighted_average_cost,
    p.unitprice AS selling_price,
    COALESCE(ia.inventory_valuation, 0.00) AS inventory_valuation,
    COALESCE(sa.total_sales_revenue_excl_gst, 0.00) AS total_sales_revenue_excl_gst,
    CASE WHEN COALESCE(sa.has_unknown_cogs, FALSE) THEN NULL ELSE COALESCE(sa.total_cogs, 0.00) END AS cost_of_goods_sold,
    CASE
        WHEN COALESCE(sa.has_unknown_cogs, FALSE) THEN NULL
        ELSE COALESCE(sa.total_sales_revenue_excl_gst, 0.00) - COALESCE(sa.total_cogs, 0.00)
    END AS gross_profit
FROM public.products p
LEFT JOIN purchase_agg pa ON pa.productid = p.id
LEFT JOIN movement_agg ma ON ma.productid = p.id
LEFT JOIN inventory_agg ia ON ia.productid = p.id
LEFT JOIN sales_agg sa ON sa.productid = p.id
CROSS JOIN params f
WHERE (f.product_id IS NULL OR p.id = f.product_id)
  AND (f.product_name IS NULL OR p.name ILIKE '%' || f.product_name || '%')
ORDER BY p.name ASC;


-- -----------------------------------------------------------------------------
-- Query 14 — Admin Activity History
-- Expected output: Staff activity across purchases, invoices, stock movements,
-- and AuditLogs without exposing password hashes, tokens, or unrelated PII.
-- -----------------------------------------------------------------------------
SELECT
    'PurchaseCreatedOrPosted' AS activity_category,
    pur.purchasenumber AS reference_code,
    pur.status AS event_status,
    COALESCE(pur.postedat, pur.createdat) AS event_timestamp,
    COALESCE(u_post.firstname || ' ' || COALESCE(u_post.lastname, ''), u_create.firstname || ' ' || COALESCE(u_create.lastname, '')) AS staff_name,
    COALESCE(u_post.email, u_create.email) AS staff_email
FROM public.purchases pur
LEFT JOIN public.users u_create ON u_create.id = pur.createdby
LEFT JOIN public.users u_post ON u_post.id = pur.postedby

UNION ALL

SELECT
    'InvoiceCreatedOrIssued' AS activity_category,
    inv.invoicenumber AS reference_code,
    inv.invoicestatus AS event_status,
    COALESCE(inv.issuedat, inv.createdat) AS event_timestamp,
    u.firstname || ' ' || COALESCE(u.lastname, '') AS staff_name,
    u.email AS staff_email
FROM public.invoices inv
LEFT JOIN public.users u ON u.id = COALESCE(inv.updatedby, inv.createdby)

UNION ALL

SELECT
    'InventoryMovement' AS activity_category,
    COALESCE(it.referencenumber, it.id::text) AS reference_code,
    it.transactiontype AS event_status,
    it.createdat AS event_timestamp,
    u.firstname || ' ' || COALESCE(u.lastname, '') AS staff_name,
    u.email AS staff_email
FROM public.inventorytransactions it
LEFT JOIN public.users u ON u.id = it.createdbyuserid

UNION ALL

SELECT
    'AuditLog:' || al.tablename AS activity_category,
    al.recordid::text AS reference_code,
    al.action AS event_status,
    al.timestamp AS event_timestamp,
    u.firstname || ' ' || COALESCE(u.lastname, '') AS staff_name,
    u.email AS staff_email
FROM public.auditlogs al
LEFT JOIN public.users u ON u.id = al.changedbyuserid
ORDER BY event_timestamp DESC NULLS LAST
LIMIT 100;
