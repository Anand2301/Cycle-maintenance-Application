-- =============================================================================
-- Phase 17.5 — Product Codes (SKU), HSN/SAC, Optional Suppliers & Multi-Vendor
-- Incoming Goods Read-Only Verification Queries (PostgreSQL 16 / Neon SQL Editor)
-- =============================================================================
-- SAFETY: Read-only SELECT / WITH CTE queries only. No DDL or DML.
-- =============================================================================

-- Query 01: Parts Catalogue SKU & HSN/SAC Completeness Audit
SELECT
    p.Id AS product_id,
    p.Name AS product_name,
    p.Sku AS sku,
    p.HsnSacCode AS hsn_sac_code,
    p.CostPrice AS reference_purchase_cost,
    p.UnitPrice AS selling_price,
    p.GstRate AS sales_gst_rate,
    p.PurchaseTaxRate AS default_purchase_gst_rate,
    p.IsActive AS is_active,
    (p.Sku IS NULL OR BTRIM(p.Sku) = '' OR p.HsnSacCode IS NULL OR BTRIM(p.HsnSacCode) = '') AS has_incomplete_identifiers
FROM public.Products p
ORDER BY has_incomplete_identifiers DESC, LOWER(p.Name) ASC;

-- Query 02: Normalized SKU Duplicate Check (Should return 0 rows)
SELECT
    LOWER(BTRIM(p.Sku)) AS normalized_sku,
    COUNT(*) AS duplicate_count,
    STRING_AGG(p.Name, ', ' ORDER BY p.CreatedAt ASC) AS product_names
FROM public.Products p
WHERE p.Sku IS NOT NULL AND BTRIM(p.Sku) <> ''
GROUP BY LOWER(BTRIM(p.Sku))
HAVING COUNT(*) > 1;

-- Query 03: Shared HSN/SAC Code Summary Across Distinct Products
SELECT
    p.HsnSacCode AS hsn_sac_code,
    COUNT(*) AS product_count,
    STRING_AGG(COALESCE(p.Sku, '(no-sku)') || ' - ' || p.Name, '; ' ORDER BY LOWER(p.Name)) AS products
FROM public.Products p
GROUP BY p.HsnSacCode
ORDER BY product_count DESC, p.HsnSacCode ASC;

-- Query 04: Purchases Including Optional-Supplier Receipts & SKU/HSN Snapshots
SELECT
    p.Id AS purchase_id,
    p.PurchaseNumber AS purchase_number,
    p.PurchaseDate AS purchase_date,
    p.Status AS purchase_status,
    p.IncomingBatchId AS incoming_batch_id,
    p.IncomingGroupKey AS incoming_group_key,
    p.SupplierId AS supplier_id,
    COALESCE(s.Name, 'Not specified') AS supplier_name,
    sc.Name AS service_center_name,
    pi.ProductId AS product_id,
    pi.ProductNameSnapshot AS product_name,
    pi.SkuSnapshot AS sku_snapshot,
    pi.HsnSacCodeSnapshot AS hsn_sac_snapshot,
    pi.Quantity AS quantity,
    pi.TaxMode AS tax_mode,
    pi.EnteredUnitCost AS entered_unit_cost,
    pi.GstRate AS line_gst_rate,
    pi.BaseAmount AS base_amount,
    pi.TaxAmount AS tax_amount,
    pi.GrossAmount AS gross_amount,
    pi.InventoryCostAmount AS inventory_cost_amount,
    pi.UnitInventoryCost AS unit_inventory_cost
FROM public.Purchases p
LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
INNER JOIN public.ServiceCenters sc ON sc.Id = p.ServiceCenterId
INNER JOIN public.PurchaseItems pi ON pi.PurchaseId = p.Id
ORDER BY p.PurchaseDate DESC, p.CreatedAt DESC, pi.Id ASC;

-- Query 05: Multi-Vendor Incoming Batch Summary
SELECT
    p.IncomingBatchId AS incoming_batch_id,
    COUNT(*) AS vendor_document_count,
    COUNT(*) FILTER (WHERE p.SupplierId IS NULL) AS optional_supplier_docs,
    SUM(p.SubTotalBase) AS batch_base_total,
    SUM(p.TotalTaxAmount) AS batch_tax_total,
    SUM(p.GrandTotal) AS batch_grand_total,
    STRING_AGG(
        p.PurchaseNumber || ' (' || COALESCE(s.Name, 'Not specified') || ', ' || p.Status || ')',
        ' | ' ORDER BY p.CreatedAt ASC
    ) AS documents
FROM public.Purchases p
LEFT JOIN public.Suppliers s ON s.Id = p.SupplierId
WHERE p.IncomingBatchId IS NOT NULL
GROUP BY p.IncomingBatchId
ORDER BY MAX(p.CreatedAt) DESC;

-- Query 06: Weighted Average Cost (WAC) vs Catalogue Selling Price Verification
WITH posted_receipts AS (
    SELECT
        p.ServiceCenterId,
        pi.ProductId,
        COUNT(DISTINCT p.Id) AS receipt_count,
        SUM(pi.Quantity) AS total_purchased_qty,
        SUM(pi.InventoryCostAmount) AS total_inventory_cost
    FROM public.PurchaseItems pi
    INNER JOIN public.Purchases p ON p.Id = pi.PurchaseId
    WHERE p.Status = 'Posted'
    GROUP BY p.ServiceCenterId, pi.ProductId
)
SELECT
    sc.Name AS service_center_name,
    pr.Sku AS sku,
    pr.Name AS product_name,
    pr.UnitPrice AS catalogue_selling_price,
    COALESCE(r.receipt_count, 0) AS posted_receipts,
    COALESCE(r.total_purchased_qty, 0) AS total_purchased_qty,
    COALESCE(r.total_inventory_cost, 0) AS total_purchased_inventory_cost,
    sci.QuantityOnHand AS current_on_hand,
    sci.ReservedQuantity AS current_reserved,
    sci.AverageUnitCost AS current_wac,
    sci.TotalInventoryValue AS current_inventory_value,
    sci.ValuationStatus AS valuation_status
FROM public.ServiceCenterInventory sci
INNER JOIN public.ServiceCenters sc ON sc.Id = sci.ServiceCenterId
INNER JOIN public.Products pr ON pr.Id = sci.ProductId
LEFT JOIN posted_receipts r ON r.ServiceCenterId = sci.ServiceCenterId AND r.ProductId = sci.ProductId
ORDER BY LOWER(sc.Name), LOWER(pr.Name);

-- Query 07: Posted Purchase Journal Balance Verification (Should return 0 unbalanced rows)
SELECT
    je.Id AS journal_entry_id,
    je.EntryNumber AS entry_number,
    je.SourceType AS source_type,
    je.SourceId AS source_id,
    SUM(jel.DebitAmount) AS total_debits,
    SUM(jel.CreditAmount) AS total_credits,
    SUM(jel.DebitAmount) - SUM(jel.CreditAmount) AS imbalance
FROM public.JournalEntries je
INNER JOIN public.JournalEntryLines jel ON jel.JournalEntryId = je.Id
GROUP BY je.Id, je.EntryNumber, je.SourceType, je.SourceId
HAVING SUM(jel.DebitAmount) <> SUM(jel.CreditAmount);
