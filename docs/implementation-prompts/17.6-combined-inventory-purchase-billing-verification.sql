-- =============================================================================
-- Phase 17.6 — Combined Inventory, Purchase, Billing & Production Readiness
-- Read-Only Verification SQL Pack (PostgreSQL 16 / Neon SQL Editor)
-- =============================================================================
-- SAFETY: Read-only SELECT / WITH CTE queries only. No DDL or DML.
-- SECTION A: Baseline-compatible (57-table / 10-SchemaVersions preflight).
-- SECTION B: Final-schema verification (60-table / 12-SchemaVersions).
-- =============================================================================

-- =============================================================================
-- SECTION A: BASELINE-COMPATIBLE PREFLIGHT (57 TABLES / 10 SCHEMAVERSIONS)
-- =============================================================================

-- A01: Migration Tracking & Protected System Accounts Count
SELECT
    (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE') AS base_table_count,
    (SELECT COUNT(*) FROM public.schemaversions) AS schema_version_count,
    (SELECT COUNT(*) FROM public.Accounts WHERE IsSystemAccount = TRUE) AS system_account_count;

SELECT scriptname, checksum, appliedat
FROM public.schemaversions
ORDER BY appliedat ASC, scriptname ASC;

-- A02: Legacy Products SKU & HSN/SAC Readiness Assessment (Actionable Admin Remediation)
SELECT
    p.Id AS product_id,
    p.Name AS product_name,
    p.Sku AS current_sku,
    p.HsnSacCode AS current_hsn,
    p.IsActive AS is_active,
    (p.Sku IS NULL OR BTRIM(p.Sku) = '') AS missing_sku,
    (p.HsnSacCode IS NULL OR BTRIM(p.HsnSacCode) = '') AS missing_hsn,
    COALESCE(SUM(sci.QuantityOnHand), 0) AS total_stock_on_hand
FROM public.Products p
LEFT JOIN public.ServiceCenterInventory sci ON sci.ProductId = p.Id
GROUP BY p.Id, p.Name, p.Sku, p.HsnSacCode, p.IsActive
HAVING (p.Sku IS NULL OR BTRIM(p.Sku) = '' OR p.HsnSacCode IS NULL OR BTRIM(p.HsnSacCode) = '')
ORDER BY total_stock_on_hand DESC, LOWER(p.Name) ASC;

-- A03: Normalized SKU Collision Detector (Blocks uq_products_sku_normalized if > 0 rows)
SELECT
    LOWER(BTRIM(p.Sku)) AS normalized_sku,
    COUNT(*) AS collision_count,
    STRING_AGG(p.Id::text || ' (' || p.Name || ')', '; ' ORDER BY p.CreatedAt ASC) AS colliding_products
FROM public.Products p
WHERE p.Sku IS NOT NULL AND BTRIM(p.Sku) <> ''
GROUP BY LOWER(BTRIM(p.Sku))
HAVING COUNT(*) > 1;

-- A04: Open Active Tickets & Draft Invoices Cutover Preflight
SELECT
    (SELECT COUNT(*) FROM public.Tickets t INNER JOIN public.Statuses s ON s.Id = t.StatusId WHERE s.IsTerminal = FALSE) AS open_active_tickets,
    (SELECT COUNT(*) FROM public.Invoices WHERE InvoiceStatus = 'Draft') AS draft_invoices,
    (SELECT COUNT(*) FROM public.Invoices WHERE InvoiceStatus = 'Issued') AS issued_invoices;

-- =============================================================================
-- SECTION B: FINAL-SCHEMA VERIFICATION (60 TABLES / 12 SCHEMAVERSIONS)
-- =============================================================================

-- B01: Verify Phase 17.4 & 17.5 Objects, Protected Account 1250 & Nullable SupplierId
SELECT
    EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'ticketpartusageevents') AS has_usage_events,
    EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'ticketpartreservationevents') AS has_reservation_events,
    EXISTS (SELECT 1 FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'invoiceitemconsumptionlinks') AS has_consumption_links,
    EXISTS (SELECT 1 FROM public.Accounts WHERE Code = '1250' AND IsSystemAccount = TRUE) AS has_account_1250,
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'purchases' AND column_name = 'supplierid') AS purchases_supplierid_nullable,
    EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'public' AND indexname = 'uq_products_sku_normalized') AS has_uq_sku_normalized;

-- B02: Multi-Vendor Incoming Batch & Optional Supplier Audit
SELECT
    p.Id AS purchase_id,
    p.PurchaseNumber AS purchase_number,
    p.IncomingBatchId AS incoming_batch_id,
    p.IncomingGroupKey AS incoming_group_key,
    p.Status AS status,
    COALESCE(s.Name, 'Not specified') AS supplier_name,
    p.SubTotalBase AS base_amount,
    p.TotalTaxAmount AS tax_amount,
    p.GrandTotal AS grand_total
FROM public.Purchases p
LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
ORDER BY p.CreatedAt DESC, p.Id ASC;

-- B03: Inventory Physical, Reserved, Available & WAC Reconciliation
SELECT
    sc.Name AS service_center,
    pr.Sku AS sku,
    pr.Name AS product_name,
    pr.UnitPrice AS retail_selling_price,
    sci.QuantityOnHand AS physical_qty,
    sci.ReservedQuantity AS reserved_qty,
    (sci.QuantityOnHand - sci.ReservedQuantity) AS available_qty,
    sci.AverageUnitCost AS wac,
    sci.TotalInventoryValue AS valuation,
    sci.ValuationStatus AS valuation_status
FROM public.ServiceCenterInventory sci
INNER JOIN public.ServiceCenters sc ON sc.Id = sci.ServiceCenterId
INNER JOIN public.Products pr ON pr.Id = sci.ProductId
WHERE sci.QuantityOnHand < 0 OR sci.ReservedQuantity < 0 OR sci.ReservedQuantity > sci.QuantityOnHand OR TRUE
ORDER BY LOWER(sc.Name), LOWER(pr.Name);

-- B04: Ticket Reservation vs Usage vs Invoice Consumption Links Reconciliation
WITH usage_agg AS (
    SELECT TicketPartId, SUM(Quantity) AS used_qty, SUM(COALESCE(TotalCostSnapshot, 0)) AS used_cost
    FROM public.TicketPartUsageEvents
    GROUP BY TicketPartId
),
link_agg AS (
    SELECT tpue.TicketPartId, SUM(iicl.MatchedQuantity) AS linked_qty, SUM(COALESCE(iicl.MatchedCostAmount, 0)) AS linked_cost
    FROM public.InvoiceItemConsumptionLinks iicl
    INNER JOIN public.TicketPartUsageEvents tpue ON tpue.Id = iicl.TicketPartUsageEventId
    GROUP BY tpue.TicketPartId
)
SELECT
    t.TicketNumber AS ticket_number,
    st.Name AS ticket_status,
    pr.Sku AS sku,
    tp.Quantity AS requested_qty,
    tp.ReservedQuantity AS reserved_qty,
    tp.ConsumedQuantity AS consumed_qty,
    tp.ReleasedQuantity AS released_qty,
    COALESCE(u.used_qty, 0) AS usage_event_qty,
    COALESCE(u.used_cost, 0) AS usage_event_cost,
    COALESCE(l.linked_qty, 0) AS invoice_linked_qty,
    COALESCE(l.linked_cost, 0) AS invoice_linked_cost
FROM public.TicketParts tp
INNER JOIN public.Tickets t ON t.Id = tp.TicketId
INNER JOIN public.Statuses st ON st.Id = t.StatusId
INNER JOIN public.Products pr ON pr.Id = tp.ProductId
LEFT JOIN usage_agg u ON u.TicketPartId = tp.Id
LEFT JOIN link_agg l ON l.TicketPartId = tp.Id
ORDER BY t.CreatedAt DESC, tp.Id ASC;

-- B05: Double-Entry Journal Balance & Account 1250 WIP Clearing Net Balance (Expect 0 unbalanced journals)
SELECT
    je.Id AS journal_entry_id,
    je.EntryNumber AS entry_number,
    je.SourceType AS source_type,
    SUM(jel.DebitAmount) AS total_debits,
    SUM(jel.CreditAmount) AS total_credits
FROM public.JournalEntries je
INNER JOIN public.JournalEntryLines jel ON jel.JournalEntryId = je.Id
GROUP BY je.Id, je.EntryNumber, je.SourceType
HAVING SUM(jel.DebitAmount) <> SUM(jel.CreditAmount);

SELECT
    a.Code AS account_code,
    a.Name AS account_name,
    COALESCE(SUM(jel.DebitAmount), 0) AS total_debits,
    COALESCE(SUM(jel.CreditAmount), 0) AS total_credits,
    COALESCE(SUM(jel.DebitAmount) - SUM(jel.CreditAmount), 0) AS net_balance
FROM public.Accounts a
LEFT JOIN public.JournalEntryLines jel ON jel.AccountId = a.Id
WHERE a.Code IN ('1200', '1250', '5100')
GROUP BY a.Code, a.Name
ORDER BY a.Code ASC;
