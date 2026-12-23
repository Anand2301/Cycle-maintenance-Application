-- =============================================================================
-- 16-DATA-INTEGRITY-VERIFICATION.sql
-- Independent PASS / FAIL verification suite for Freewheel Factory test data.
-- =============================================================================

SELECT check_name,
       CASE WHEN violations = 0 THEN 'PASS' ELSE 'FAIL' END AS status,
       violations
FROM (
    SELECT '01_exactly_10_seeded_customers' AS check_name,
           ABS((SELECT COUNT(*) FROM public.CustomerProfiles WHERE CustomerCode LIKE 'CUST-SEED-%') - 10) AS violations
    UNION ALL
    SELECT '02_exactly_25_seeded_bicycles',
           ABS((SELECT COUNT(*) FROM public.Cycles WHERE SerialNumber LIKE 'FF-SN-%') - 25)
    UNION ALL
    SELECT '03_every_seeded_customer_owns_2_to_3_bicycles',
           (SELECT COUNT(*) FROM (
               SELECT cp.Id, COUNT(c.Id) AS bike_cnt
               FROM public.CustomerProfiles cp
               LEFT JOIN public.Cycles c ON c.CustomerId = cp.Id
               WHERE cp.CustomerCode LIKE 'CUST-SEED-%'
               GROUP BY cp.Id
               HAVING COUNT(c.Id) NOT BETWEEN 2 AND 3
           ) t)
    UNION ALL
    SELECT '04_every_seeded_bicycle_has_at_least_5_tickets',
           (SELECT COUNT(*) FROM (
               SELECT c.Id, COUNT(t.Id) AS tkt_cnt
               FROM public.Cycles c
               LEFT JOIN public.Tickets t ON t.CycleId = c.Id
               WHERE c.SerialNumber LIKE 'FF-SN-%'
               GROUP BY c.Id
               HAVING COUNT(t.Id) < 5
           ) t)
    UNION ALL
    SELECT '05_ticket_customer_matches_cycle_owner',
           (SELECT COUNT(*) FROM public.Tickets t
            JOIN public.Cycles c ON c.Id = t.CycleId
            WHERE t.CustomerId <> c.CustomerId)
    UNION ALL
    SELECT '06_completed_tickets_are_locked_with_service_history',
           (SELECT COUNT(*) FROM public.Tickets t
            JOIN public.Statuses s ON s.Id = t.StatusId
            LEFT JOIN public.ServiceHistory sh ON sh.TicketId = t.Id
            WHERE s.Name = 'Completed' AND (t.IsLocked = FALSE OR t.CompletedAt IS NULL OR sh.Id IS NULL))
    UNION ALL
    SELECT '07_no_negative_stock_or_over_reserved',
           (SELECT COUNT(*) FROM public.ServiceCenterInventory
            WHERE QuantityOnHand < 0 OR ReservedQuantity < 0 OR ReservedQuantity > QuantityOnHand)
    UNION ALL
    SELECT '08_inventory_qty_matches_ledger_sum',
           (SELECT COUNT(*) FROM (
               SELECT sci.ServiceCenterId, sci.ProductId, sci.QuantityOnHand,
                      COALESCE(SUM(it.QuantityChange), 0) AS ledger_sum
               FROM public.ServiceCenterInventory sci
               LEFT JOIN public.InventoryTransactions it
                 ON it.ServiceCenterId = sci.ServiceCenterId AND it.ProductId = sci.ProductId
               GROUP BY sci.ServiceCenterId, sci.ProductId, sci.QuantityOnHand
               HAVING sci.QuantityOnHand <> COALESCE(SUM(it.QuantityChange), 0)
           ) t)
    UNION ALL
    SELECT '09_inventory_valuation_matches_purchase_minus_cogs',
           CASE WHEN ABS(
               (SELECT COALESCE(SUM(TotalInventoryValue), 0) FROM public.ServiceCenterInventory) -
               ((SELECT COALESCE(SUM(InventoryCostAmount), 0) FROM public.PurchaseItems) -
                (SELECT COALESCE(SUM(TotalCostSnapshot), 0) FROM public.TicketPartUsageEvents))
           ) > 0.05 THEN 1 ELSE 0 END
    UNION ALL
    SELECT '10_invoice_totals_match_invoice_items',
           (SELECT COUNT(*) FROM (
               SELECT i.Id, i.GrandTotal, COALESCE(SUM(ii.TotalAmount), 0) AS items_total
               FROM public.Invoices i
               LEFT JOIN public.InvoiceItems ii ON ii.InvoiceId = i.Id
               GROUP BY i.Id, i.GrandTotal
               HAVING i.GrandTotal <> COALESCE(SUM(ii.TotalAmount), 0)
           ) t)
    UNION ALL
    SELECT '11_no_technician_authorized_discounts',
           (SELECT COUNT(*) FROM public.Invoices i
            JOIN public.UserRoles ur ON ur.UserId = i.DiscountApprovedByUserId
            JOIN public.Roles r ON r.Id = ur.RoleId
            WHERE i.DiscountAmount > 0 AND r.Name = 'Technician')
    UNION ALL
    SELECT '12_payments_match_paid_invoices',
           (SELECT COUNT(*) FROM (
               SELECT i.Id, i.PaidAmount, COALESCE(SUM(p.Amount), 0) AS pay_sum
               FROM public.Invoices i
               LEFT JOIN public.Payments p ON p.InvoiceId = i.Id AND p.PaymentStatus = 'Completed'
               GROUP BY i.Id, i.PaidAmount
               HAVING i.PaidAmount <> COALESCE(SUM(p.Amount), 0)
           ) t)
    UNION ALL
    SELECT '13_all_journal_entries_balanced',
           (SELECT COUNT(*) FROM (
               SELECT je.Id, je.TotalDebit, je.TotalCredit,
                      COALESCE(SUM(jel.DebitAmount), 0) AS sum_dr,
                      COALESCE(SUM(jel.CreditAmount), 0) AS sum_cr
               FROM public.JournalEntries je
               LEFT JOIN public.JournalEntryLines jel ON jel.JournalEntryId = je.Id
               GROUP BY je.Id, je.TotalDebit, je.TotalCredit
               HAVING je.TotalDebit <> je.TotalCredit
                   OR je.TotalDebit <> COALESCE(SUM(jel.DebitAmount), 0)
                   OR je.TotalCredit <> COALESCE(SUM(jel.CreditAmount), 0)
           ) t)
    UNION ALL
    SELECT '14_wip_account_1250_net_zero_after_matched_invoices',
           CASE WHEN (
               SELECT COALESCE(SUM(jel.DebitAmount) - SUM(jel.CreditAmount), 0)
               FROM public.JournalEntryLines jel
               JOIN public.Accounts a ON a.Id = jel.AccountId
               WHERE a.Code = '1250'
           ) <> 0.00 THEN 1 ELSE 0 END
    UNION ALL
    SELECT '15_tech5_has_zero_assigned_tickets',
           (SELECT COUNT(*) FROM public.Tickets t
            JOIN public.Users u ON u.Id = t.AssigneeId
            WHERE u.Email = 'seed.tech5@example.com')
    UNION ALL
    SELECT '16_no_duplicate_normalized_skus',
           (SELECT COUNT(*) FROM (
               SELECT LOWER(BTRIM(Sku)) FROM public.Products
               WHERE Sku IS NOT NULL AND BTRIM(Sku) <> ''
               GROUP BY LOWER(BTRIM(Sku)) HAVING COUNT(*) > 1
           ) t)
) checks
ORDER BY check_name;
