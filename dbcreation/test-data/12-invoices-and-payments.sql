-- =============================================================================
-- 12-invoices-and-payments.sql: 120 Invoices, Items, Consumption Links, Payments & Journals
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
    v_acc_cash UUID; v_acc_upi UUID; v_acc_ar UUID;
    v_acc_svc_rev UUID; v_acc_part_rev UUID; v_acc_out_tax UUID;
    v_acc_cogs UUID; v_acc_wip UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';
    SELECT Id INTO STRICT v_acc_cash FROM public.Accounts WHERE Code = '1100';
    SELECT Id INTO STRICT v_acc_upi FROM public.Accounts WHERE Code = '1110';
    SELECT Id INTO STRICT v_acc_ar FROM public.Accounts WHERE Code = '1150';
    SELECT Id INTO STRICT v_acc_svc_rev FROM public.Accounts WHERE Code = '4100';
    SELECT Id INTO STRICT v_acc_part_rev FROM public.Accounts WHERE Code = '4200';
    SELECT Id INTO STRICT v_acc_out_tax FROM public.Accounts WHERE Code = '2300';
    SELECT Id INTO STRICT v_acc_cogs FROM public.Accounts WHERE Code = '5100';
    SELECT Id INTO STRICT v_acc_wip FROM public.Accounts WHERE Code = '1250';


    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4311fe55-4879-5ccc-9ad8-2e116ebbedda', v_main_center, 'JE-INV-MAIN-SEED-0001', '2026-07-10'::date, 'InvoiceIssue', '90f4528f-5a48-5762-bd9a-ecc21dd05706', 'Invoice MAIN-SEED-0001', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9a8fb464-b9b0-52ab-8020-258c8e6ae4f4', '4311fe55-4879-5ccc-9ad8-2e116ebbedda', 1, v_acc_ar, 789.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c713f00f-c17d-5422-a325-a4049f4d4da6', '4311fe55-4879-5ccc-9ad8-2e116ebbedda', 2, v_acc_svc_rev, 0.00, 669.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('25860629-c644-5dec-aab5-a0d834a4875b', '4311fe55-4879-5ccc-9ad8-2e116ebbedda', 3, v_acc_out_tax, 0.00, 120.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0f5f0cfd-24ce-5328-8bea-4fe3b20c704c', v_main_center, 'JE-PAY-MAIN-SEED-0001', '2026-07-10'::date, 'CustomerPayment', '55e398db-bf81-5c86-9d5b-16f4f9e93f4b', 'Payment MAIN-SEED-0001', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2b0a8214-483a-58f9-8a16-1e068cd56ca5', '0f5f0cfd-24ce-5328-8bea-4fe3b20c704c', 1, v_acc_cash, 789.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('670b10be-a01e-5841-a80b-401385ed9e38', '0f5f0cfd-24ce-5328-8bea-4fe3b20c704c', 2, v_acc_ar, 0.00, 789.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '90f4528f-5a48-5762-bd9a-ecc21dd05706') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '90f4528f-5a48-5762-bd9a-ecc21dd05706', '9180abd2-114a-5d95-abd4-7c8e097a057a', v_main_center, 'MAIN-SEED-0001', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 669.00, 0.00, 669.00,
        60.21, 60.21, 0.00, 120.42, 789.42, 0.00, 789.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '4311fe55-4879-5ccc-9ad8-2e116ebbedda', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '85bae418-0bfb-554c-b3ae-5d9b56b2e1cd', '90f4528f-5a48-5762-bd9a-ecc21dd05706', 'Service', 'Basic Tune-Up', '998729', 1, 349.00, 0.00, 349.00,
        18.00, 31.41, 31.41, 0.00, 411.82,
        NULL, 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0506d00c-67d7-5a32-baae-772a6990c4e2', '90f4528f-5a48-5762-bd9a-ecc21dd05706', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-10T13:15:00+05:30'::timestamptz
    WHERE Id = '90f4528f-5a48-5762-bd9a-ecc21dd05706' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '55e398db-bf81-5c86-9d5b-16f4f9e93f4b', '90f4528f-5a48-5762-bd9a-ecc21dd05706', 'Cash', 'TXN-MAIN-SEED-0001', 789.42, 'Completed', '2026-07-10T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '0f5f0cfd-24ce-5328-8bea-4fe3b20c704c', '2026-07-10T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 789.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '90f4528f-5a48-5762-bd9a-ecc21dd05706' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e56ab3ed-9902-5ca8-a786-e3727db8c9b1', v_main_center, 'JE-INV-MAIN-SEED-0002', '2026-08-11'::date, 'InvoiceIssue', 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', 'Invoice MAIN-SEED-0002', 1230.94, 1230.94, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('20c34b45-634a-5ee4-8e7c-dcdf37f1d0ce', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 1, v_acc_ar, 1028.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8f6c6ee5-9d1c-5cf8-bfa1-323e6a0a7e9d', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 2, v_acc_svc_rev, 0.00, 549.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9f4ebf42-fa2c-5e51-bb0b-b8a56ecf997d', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 3, v_acc_part_rev, 0.00, 340.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48e827b9-d048-52da-9c3e-9e88f6df8b5b', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 4, v_acc_out_tax, 0.00, 139.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('65a315b1-e69d-5cf3-b913-ef077ee70ac5', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 5, v_acc_cogs, 202.32, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('acbbfdfe-e9a1-556c-b6c7-8528727a70d6', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 6, v_acc_wip, 0.00, 202.32, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('50d0e6b6-3893-566f-8f73-4b6eaa279e35', v_main_center, 'JE-PAY-MAIN-SEED-0002', '2026-08-11'::date, 'CustomerPayment', '76fb9b61-8905-5bad-b88a-ebc68bdb1347', 'Payment MAIN-SEED-0002', 1028.62, 1028.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2c386586-2710-5667-bef7-4337dde224ac', '50d0e6b6-3893-566f-8f73-4b6eaa279e35', 1, v_acc_upi, 1028.62, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97202429-a4ad-595b-9d2c-d97c7f14c5b1', '50d0e6b6-3893-566f-8f73-4b6eaa279e35', 2, v_acc_ar, 0.00, 1028.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', 'aece1d1a-b3a8-5538-a228-faf439efd86b', v_main_center, 'MAIN-SEED-0002', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 889.00, 0.00, 889.00,
        69.81, 69.81, 0.00, 139.62, 1028.62, 0.00, 1028.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '05598d47-c2a1-5afc-a95f-bca032d49410', 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', 'Service', 'General Bicycle Service', '998729', 1, 549.00, 0.00, 549.00,
        18.00, 49.41, 49.41, 0.00, 647.82,
        NULL, '97045b1d-ff9f-58ec-b273-4c8aa549828d', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '367ed161-e860-5368-b374-aaad53b82835', 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', 'Part', 'Single-Speed Heavy Duty Chain', '8714', 1, 340.00, 0.00, 340.00,
        12.00, 20.40, 20.40, 0.00, 380.80,
        '42451a74-1791-56ae-86d0-182750052a3c', NULL, '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b',
        'dac2f7e4-3a0a-5672-8641-fc007367017b', 202.3230, 202.32,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '9e0d82ba-2654-55dc-b455-e68feec9b5cc', 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', '367ed161-e860-5368-b374-aaad53b82835', '8d45668b-3ac7-5acb-ba95-0262312372cb', 1, 202.3230, 202.32, 'Known', 'e56ab3ed-9902-5ca8-a786-e3727db8c9b1', '2026-08-11T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-11T14:15:00+05:30'::timestamptz
    WHERE Id = 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '76fb9b61-8905-5bad-b88a-ebc68bdb1347', 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe', 'UPI', 'TXN-MAIN-SEED-0002', 1028.62, 'Completed', '2026-08-11T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '50d0e6b6-3893-566f-8f73-4b6eaa279e35', '2026-08-11T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1028.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'e5bac749-c8e8-51f7-93d8-a68f5e304dbe' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('274784dc-184d-54a8-9f5e-62a886ca575f', v_main_center, 'JE-INV-MAIN-SEED-0003', '2026-09-12'::date, 'InvoiceIssue', '617df1ca-21b7-53bb-be82-444dba27278b', 'Invoice MAIN-SEED-0003', 4205.42, 4205.42, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6ec967a3-c4e2-513c-9530-9b7c92d95527', '274784dc-184d-54a8-9f5e-62a886ca575f', 1, v_acc_ar, 2905.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('359c88e0-ee85-5d58-b768-494047eceba6', '274784dc-184d-54a8-9f5e-62a886ca575f', 2, v_acc_svc_rev, 0.00, 469.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('22b76c98-0f33-5f85-9735-d9a0f135ca2c', '274784dc-184d-54a8-9f5e-62a886ca575f', 3, v_acc_part_rev, 0.00, 2100.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('45c80fda-e447-50c9-bf3e-1852c714e361', '274784dc-184d-54a8-9f5e-62a886ca575f', 4, v_acc_out_tax, 0.00, 336.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d04892ff-ba81-5bb5-95ef-02d9cfe194d2', '274784dc-184d-54a8-9f5e-62a886ca575f', 5, v_acc_cogs, 1300.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8238777f-c121-5933-8deb-03c557e28260', '274784dc-184d-54a8-9f5e-62a886ca575f', 6, v_acc_wip, 0.00, 1300.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('141bc796-7183-554c-802d-e233e045ddd8', v_main_center, 'JE-PAY-MAIN-SEED-0003', '2026-09-12'::date, 'CustomerPayment', 'b4e287f4-ad1d-5ce8-9489-52cc1b5df24e', 'Payment MAIN-SEED-0003', 2905.42, 2905.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f2429b37-6533-5c07-8efa-518104cc0031', '141bc796-7183-554c-802d-e233e045ddd8', 1, v_acc_cash, 2905.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b9ba87c9-567d-5ecf-9566-b8047e7190d9', '141bc796-7183-554c-802d-e233e045ddd8', 2, v_acc_ar, 0.00, 2905.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '617df1ca-21b7-53bb-be82-444dba27278b') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '617df1ca-21b7-53bb-be82-444dba27278b', '25af821e-b8da-5421-afa9-1388b5636505', v_main_center, 'MAIN-SEED-0003', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2569.00, 0.00, 2569.00,
        168.21, 168.21, 0.00, 336.42, 2905.42, 0.00, 2905.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '274784dc-184d-54a8-9f5e-62a886ca575f', '274784dc-184d-54a8-9f5e-62a886ca575f',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '37c466fb-a141-5b43-a709-d8cdf4348d3d', '617df1ca-21b7-53bb-be82-444dba27278b', 'Service', 'Mechanical Brake Adjustment', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '4a101f91-beee-5d84-9646-12b6d2fa398c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e60b3814-246f-5e54-854d-3a5dab163c02', '617df1ca-21b7-53bb-be82-444dba27278b', 'Service', 'Chain Cleaning & Lubrication', '998729', 1, 249.00, 0.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ffda7fc3-82d8-59e8-b342-cc21b454bee7', '617df1ca-21b7-53bb-be82-444dba27278b', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, 'ea986bdd-91b6-50ab-8a91-4397c7c0d328',
        '74017d03-f7f4-5eda-82a5-270967e7dc09', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '85db2bee-8043-50ca-b857-018c7d8e5e41', '617df1ca-21b7-53bb-be82-444dba27278b', 'ffda7fc3-82d8-59e8-b342-cc21b454bee7', '04974e1f-d351-5797-b29c-16bc33619e51', 1, 1300.0000, 1300.00, 'Known', '274784dc-184d-54a8-9f5e-62a886ca575f', '2026-09-12T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-12T15:15:00+05:30'::timestamptz
    WHERE Id = '617df1ca-21b7-53bb-be82-444dba27278b' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'b4e287f4-ad1d-5ce8-9489-52cc1b5df24e', '617df1ca-21b7-53bb-be82-444dba27278b', 'Cash', 'TXN-MAIN-SEED-0003', 2905.42, 'Completed', '2026-09-12T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '141bc796-7183-554c-802d-e233e045ddd8', '2026-09-12T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2905.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '617df1ca-21b7-53bb-be82-444dba27278b' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3a90b3a7-d557-56f1-a30f-822a4e6c4acd', v_main_center, 'JE-INV-MAIN-SEED-0004', '2026-10-14'::date, 'InvoiceIssue', '568e24e8-5a0f-556a-b86e-f60650aac2cc', 'Invoice MAIN-SEED-0004', 1708.97, 1708.97, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7ab54dbd-2290-5f4b-8a24-f6f97d454471', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 1, v_acc_ar, 1220.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bfb09b1c-c533-59ab-b535-3acb72c0e7ac', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 2, v_acc_svc_rev, 0.00, 180.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9d198102-7de0-57fa-a0f6-c6952a251195', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 3, v_acc_part_rev, 0.00, 900.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a996ae43-6ddf-5025-a914-9e897ae22662', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 4, v_acc_out_tax, 0.00, 140.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b97c7438-311f-5bae-828d-fbe1890b1c73', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 5, v_acc_cogs, 488.57, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b80f0bea-dc90-5059-9826-030504b2337d', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', 6, v_acc_wip, 0.00, 488.57, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d432c2eb-22cd-59c8-a53b-266ac032a40d', v_main_center, 'JE-PAY-MAIN-SEED-0004', '2026-10-14'::date, 'CustomerPayment', '08fea3ef-0167-54b4-8164-941c9625f26e', 'Payment MAIN-SEED-0004', 1220.40, 1220.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('40f5740b-9b11-5644-b979-eb3c18770a32', 'd432c2eb-22cd-59c8-a53b-266ac032a40d', 1, v_acc_upi, 1220.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('58eff8f8-d9d1-5c42-b041-13905dba1638', 'd432c2eb-22cd-59c8-a53b-266ac032a40d', 2, v_acc_ar, 0.00, 1220.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '568e24e8-5a0f-556a-b86e-f60650aac2cc') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '568e24e8-5a0f-556a-b86e-f60650aac2cc', '34482879-1b7b-5462-bf41-63506f83a3fc', v_main_center, 'MAIN-SEED-0004', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1080.00, 0.00, 1080.00,
        70.20, 70.20, 0.00, 140.40, 1220.40, 0.00, 1220.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bca3814b-ffd8-5205-9027-1d2f36c2efb6', '568e24e8-5a0f-556a-b86e-f60650aac2cc', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9b200d18-c7f8-511c-be1a-5e0ea4863817', '568e24e8-5a0f-556a-b86e-f60650aac2cc', 'Part', 'Sintered Metallic Disc Brake Pads', '8714', 1, 650.00, 0.00, 650.00,
        12.00, 39.00, 39.00, 0.00, 728.00,
        'cbe07411-9b63-5e84-951a-b9e52fe9eb94', NULL, '9c92422a-8729-5ab9-9d28-8b6e74147343',
        '69cc2b37-7b37-58e5-b76f-143c58989b15', 357.4287, 357.43,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b3da9c56-c9eb-57cb-8cc3-83b339c76a7a', '568e24e8-5a0f-556a-b86e-f60650aac2cc', '9b200d18-c7f8-511c-be1a-5e0ea4863817', '531ebe93-2ebe-51b7-969a-735dc91f163b', 1, 357.4287, 357.43, 'Known', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '48710ec2-c964-5e3e-acf8-e07e7a08d796', '568e24e8-5a0f-556a-b86e-f60650aac2cc', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, '8cd568ba-c335-5e20-8757-12014116e767',
        '57169402-d11f-52fc-ab04-e3ac595a4f93', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '5558b8eb-fa73-5287-8e6e-ba8bc55979a4', '568e24e8-5a0f-556a-b86e-f60650aac2cc', '48710ec2-c964-5e3e-acf8-e07e7a08d796', 'aad9b353-e9cc-5e26-92c9-3b0c39b661b3', 1, 131.1360, 131.14, 'Known', '3a90b3a7-d557-56f1-a30f-822a4e6c4acd', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-14T16:15:00+05:30'::timestamptz
    WHERE Id = '568e24e8-5a0f-556a-b86e-f60650aac2cc' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '08fea3ef-0167-54b4-8164-941c9625f26e', '568e24e8-5a0f-556a-b86e-f60650aac2cc', 'UPI', 'TXN-MAIN-SEED-0004', 1220.40, 'Completed', '2026-10-14T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'd432c2eb-22cd-59c8-a53b-266ac032a40d', '2026-10-14T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1220.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '568e24e8-5a0f-556a-b86e-f60650aac2cc' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f4fced0d-14b5-5235-9a9d-3470a08861c6', v_main_center, 'JE-INV-MAIN-SEED-0005', '2026-12-17'::date, 'InvoiceIssue', '9486df71-a180-511a-9c27-fce893d87e8f', 'Invoice MAIN-SEED-0005', 794.83, 794.83, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b1a9f803-b899-592c-9956-0c948b358a44', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 1, v_acc_ar, 637.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d500c6fc-d2a1-5cc4-9b54-34d2f7e74f48', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 2, v_acc_svc_rev, 0.00, 280.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('89fb862f-e6fe-54e0-8ed9-e6fd5a7bdc14', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 3, v_acc_part_rev, 0.00, 260.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a544b80c-fad3-56ba-b119-f9755174d3ac', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 4, v_acc_out_tax, 0.00, 97.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eb9f5a4f-04a0-56bb-b069-61ade581c930', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 5, v_acc_cogs, 157.63, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('235d850f-a13e-5fad-b632-8930b2e97260', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 6, v_acc_wip, 0.00, 157.63, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('838364a6-ec37-5aae-bf0c-0e7e1accf26d', v_main_center, 'JE-PAY-MAIN-SEED-0005', '2026-12-17'::date, 'CustomerPayment', '8e369299-767d-5039-80ae-fcd477cbc9b1', 'Payment MAIN-SEED-0005', 637.20, 637.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b1d7564d-ee52-554f-b411-c409958f60cf', '838364a6-ec37-5aae-bf0c-0e7e1accf26d', 1, v_acc_cash, 637.20, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('07ac1460-86c8-5564-93f2-d2321eab34bb', '838364a6-ec37-5aae-bf0c-0e7e1accf26d', 2, v_acc_ar, 0.00, 637.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '9486df71-a180-511a-9c27-fce893d87e8f') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '9486df71-a180-511a-9c27-fce893d87e8f', '4ddf9322-6dcc-55d5-8122-5230df84e035', v_main_center, 'MAIN-SEED-0005', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 540.00, 0.00, 540.00,
        48.60, 48.60, 0.00, 97.20, 637.20, 0.00, 637.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'f4fced0d-14b5-5235-9a9d-3470a08861c6', 'f4fced0d-14b5-5235-9a9d-3470a08861c6',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b3e84861-b871-5db3-86d8-45f0e3afdd37', '9486df71-a180-511a-9c27-fce893d87e8f', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd69adc75-55f8-5fd7-8cfd-4b5d965c0f84', '9486df71-a180-511a-9c27-fce893d87e8f', 'Part', 'Inner Tube 26x1.95-2.125 Schrader', '4013', 1, 260.00, 0.00, 260.00,
        18.00, 23.40, 23.40, 0.00, 306.80,
        '72b874cd-b074-5bf9-849d-4514244df569', NULL, '4d8edf0f-3999-5f7d-be6f-791cf6b475af',
        '66048699-addf-5e88-9d38-b99587e4762e', 157.6263, 157.63,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '49d042ff-447e-518c-9795-e099e04cdc77', '9486df71-a180-511a-9c27-fce893d87e8f', 'd69adc75-55f8-5fd7-8cfd-4b5d965c0f84', '8235bcff-967c-5aba-9ce6-df7755c706b2', 1, 157.6263, 157.63, 'Known', 'f4fced0d-14b5-5235-9a9d-3470a08861c6', '2026-12-17T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-17T18:15:00+05:30'::timestamptz
    WHERE Id = '9486df71-a180-511a-9c27-fce893d87e8f' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8e369299-767d-5039-80ae-fcd477cbc9b1', '9486df71-a180-511a-9c27-fce893d87e8f', 'Cash', 'TXN-MAIN-SEED-0005', 637.20, 'Completed', '2026-12-17T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '838364a6-ec37-5aae-bf0c-0e7e1accf26d', '2026-12-17T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 637.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '9486df71-a180-511a-9c27-fce893d87e8f' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', v_main_center, 'JE-INV-MAIN-SEED-0006', '2026-07-11'::date, 'InvoiceIssue', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'Invoice MAIN-SEED-0006', 10289.33, 10289.33, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('54ea3860-bd50-5e89-bc81-5876fe8f1c77', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 1, v_acc_ar, 6989.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('135e93ab-51f6-530e-80df-c1a2d38d6b13', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 2, v_acc_svc_rev, 0.00, 699.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bbe4036e-3812-56ba-8ec1-db5204ac1448', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 3, v_acc_part_rev, 0.00, 5400.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('305f106c-4bb9-5a32-a5cd-94d405746ec1', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 4, v_acc_out_tax, 0.00, 890.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('94f62d58-4ad0-5688-a2fc-0535523b86f5', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 5, v_acc_cogs, 3299.51, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fab5bdec-215c-5d55-abc6-1ff1571b5e94', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', 6, v_acc_wip, 0.00, 3299.51, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('27601ae9-97d3-57c7-ac90-e02b2fc7e57b', v_main_center, 'JE-PAY-MAIN-SEED-0006', '2026-07-11'::date, 'CustomerPayment', 'c383e34b-c307-5498-a559-6dc7c17e8e34', 'Payment MAIN-SEED-0006', 6989.82, 6989.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c1588e7f-40c0-50ca-8847-fdd68047f251', '27601ae9-97d3-57c7-ac90-e02b2fc7e57b', 1, v_acc_upi, 6989.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0c49347e-3bcd-562e-bd71-0885bdbe385b', '27601ae9-97d3-57c7-ac90-e02b2fc7e57b', 2, v_acc_ar, 0.00, 6989.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '200d60ed-7aa1-5da0-8325-33b53330fb55') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '200d60ed-7aa1-5da0-8325-33b53330fb55', '13775e99-96c3-51f5-b9d8-48042a5dd905', v_main_center, 'MAIN-SEED-0006', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 6149.00, 50.00, 6099.00,
        445.41, 445.41, 0.00, 890.82, 6989.82, 0.00, 6989.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0006',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '06879cf0-b810-583b-8f76-a7630fdca2ad', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'Service', 'Gear Tuning & Derailleur Indexing', '998729', 1, 299.00, 50.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'de6168f5-d9be-53c1-8bac-cf9749fe1613', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b6a822ed-dac6-54fb-876d-b1eecb463013', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'Part', 'Road Endurance Tyre 700x28c', '4011', 1, 1950.00, 0.00, 1950.00,
        18.00, 175.50, 175.50, 0.00, 2301.00,
        '96a89fab-96d1-56dd-a779-1772b0601268', NULL, 'dc4a45ec-422e-5610-9acd-bb696dedf3e9',
        '5d7db60c-3a44-5517-87ea-69cc8c87c631', 1120.7625, 1120.76,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '7b2a94ba-381c-5577-b5b7-01ff979776bf', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'b6a822ed-dac6-54fb-876d-b1eecb463013', '41519858-8991-5d09-a085-98ff56cba1e8', 1, 1120.7625, 1120.76, 'Known', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'fa9ed07a-6c1c-554c-9b23-ddaf12d4a2e3', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, '6990e09a-09a6-5109-918b-22f4a2ede6b8',
        'c2c0f2e9-6d4d-507e-8d6f-555ee5199baa', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '44885ab0-3809-5c90-b698-995381d6d77e', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'fa9ed07a-6c1c-554c-9b23-ddaf12d4a2e3', '171ba102-2328-5c40-b73a-44a9a04615f0', 1, 2178.7500, 2178.75, 'Known', '9f1bc6b3-1a0b-5e3f-965a-24d960ffc586', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-11T13:15:00+05:30'::timestamptz
    WHERE Id = '200d60ed-7aa1-5da0-8325-33b53330fb55' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c383e34b-c307-5498-a559-6dc7c17e8e34', '200d60ed-7aa1-5da0-8325-33b53330fb55', 'UPI', 'TXN-MAIN-SEED-0006', 6989.82, 'Completed', '2026-07-11T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '27601ae9-97d3-57c7-ac90-e02b2fc7e57b', '2026-07-11T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 6989.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '200d60ed-7aa1-5da0-8325-33b53330fb55' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', v_main_center, 'JE-INV-MAIN-SEED-0007', '2026-08-12'::date, 'InvoiceIssue', 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'Invoice MAIN-SEED-0007', 3279.69, 3279.69, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0bc5bb8d-2b38-5a0f-a2ca-99b01badca35', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 1, v_acc_ar, 2324.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ff43402e-54c1-58ca-9a1c-b521adcfc817', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 2, v_acc_svc_rev, 0.00, 320.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cfafb24f-c559-5c1d-ac32-259b9489a69e', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 3, v_acc_part_rev, 0.00, 1650.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ef781060-5c8d-5f4a-818d-19ed91d4b8ba', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 4, v_acc_out_tax, 0.00, 354.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe583b86-152b-5d06-aa0a-bdb1df69a116', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 5, v_acc_cogs, 955.09, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('95e712f0-9e26-50c6-8264-131ffb8fc1c6', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', 6, v_acc_wip, 0.00, 955.09, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('74855519-e5ee-583a-89b4-edbc0e922369', v_main_center, 'JE-PAY-MAIN-SEED-0007', '2026-08-12'::date, 'CustomerPayment', '53ef979d-4b75-5f3c-88f9-3a7a5fd06f86', 'Payment MAIN-SEED-0007', 2324.60, 2324.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('81fd6d66-1f6f-56bf-8138-752839d7841c', '74855519-e5ee-583a-89b4-edbc0e922369', 1, v_acc_cash, 2324.60, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2eeac01e-654e-59f1-905f-06d6f8687a35', '74855519-e5ee-583a-89b4-edbc0e922369', 2, v_acc_ar, 0.00, 2324.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'b941b376-5f2b-54c7-92a5-af8693f880ef', v_main_center, 'MAIN-SEED-0007', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1970.00, 0.00, 1970.00,
        177.30, 177.30, 0.00, 354.60, 2324.60, 0.00, 2324.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6b7d8341-30e8-5db7-863a-4e86ebd51cd4', 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c78b6a28-cdac-5d2e-b70f-5b49c3192227', 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'Part', 'Hybrid Puncture-Guard Tyre 700x38c', '4011', 1, 1650.00, 0.00, 1650.00,
        18.00, 148.50, 148.50, 0.00, 1947.00,
        'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', NULL, '18ced675-0961-5bdf-a8a1-11472fc72247',
        'bf37f225-2cc6-596f-bee1-164ead9254e3', 955.0850, 955.09,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '69f93a4c-2b50-59f7-bd5d-70dba9d1c922', 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'c78b6a28-cdac-5d2e-b70f-5b49c3192227', '01c3f93a-62b1-5506-8267-0268ee242d03', 1, 955.0850, 955.09, 'Known', '99bdbb9f-8fc6-5652-9daa-c2e88a7f370e', '2026-08-12T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-12T14:15:00+05:30'::timestamptz
    WHERE Id = 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '53ef979d-4b75-5f3c-88f9-3a7a5fd06f86', 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4', 'Cash', 'TXN-MAIN-SEED-0007', 2324.60, 'Completed', '2026-08-12T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '74855519-e5ee-583a-89b4-edbc0e922369', '2026-08-12T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2324.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'b64a6283-757a-5c6b-bb1b-55d8c34bbcc4' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0da1e465-6412-514b-9e4d-2a72cc4051cf', v_main_center, 'JE-INV-MAIN-SEED-0008', '2026-09-13'::date, 'InvoiceIssue', 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7', 'Invoice MAIN-SEED-0008', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6511c89c-2e89-57cf-8f9a-02f3da76a023', '0da1e465-6412-514b-9e4d-2a72cc4051cf', 1, v_acc_ar, 885.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('908c6c64-c86e-51de-903e-98b793a46bc2', '0da1e465-6412-514b-9e4d-2a72cc4051cf', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48d38117-6b54-5160-8171-afe5feeb356e', '0da1e465-6412-514b-9e4d-2a72cc4051cf', 3, v_acc_out_tax, 0.00, 135.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2c9864f7-8763-5f61-9df3-f8962f033255', v_main_center, 'JE-PAY-MAIN-SEED-0008', '2026-09-13'::date, 'CustomerPayment', '3e36ee6d-41e4-599b-83e9-c41c5def873c', 'Payment MAIN-SEED-0008', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e73818e1-f90b-599e-bcb2-10e601ac683c', '2c9864f7-8763-5f61-9df3-f8962f033255', 1, v_acc_upi, 885.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56420be1-4fdb-5f62-b2d3-b804a43c32ce', '2c9864f7-8763-5f61-9df3-f8962f033255', 2, v_acc_ar, 0.00, 885.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', v_main_center, 'MAIN-SEED-0008', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 750.00, 0.00, 750.00,
        67.50, 67.50, 0.00, 135.00, 885.00, 0.00, 885.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '0da1e465-6412-514b-9e4d-2a72cc4051cf', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd0cfd8da-2bef-5e50-92e7-ba1f68910bb1', 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7', 'Service', 'Gear Cable & Housing Replacement', '998729', 1, 300.00, 0.00, 300.00,
        18.00, 27.00, 27.00, 0.00, 354.00,
        NULL, 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '45a26eaa-4417-58fd-a6d4-4dc0f913098e', 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-13T15:15:00+05:30'::timestamptz
    WHERE Id = 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '3e36ee6d-41e4-599b-83e9-c41c5def873c', 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7', 'UPI', 'TXN-MAIN-SEED-0008', 885.00, 'Completed', '2026-09-13T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2c9864f7-8763-5f61-9df3-f8962f033255', '2026-09-13T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 885.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'db0d24ea-de4b-5b7f-aa03-243dc25e8fd7' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('514bf8cd-6eef-520b-9de1-3c4abd8668d1', v_main_center, 'JE-INV-MAIN-SEED-0009', '2026-11-16'::date, 'InvoiceIssue', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'Invoice MAIN-SEED-0009', 5613.82, 5613.82, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9782af52-66b3-5173-aaea-1ba6e917ba03', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 1, v_acc_ar, 3963.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d007f641-b961-5267-a95d-f43bfbc512f0', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 2, v_acc_svc_rev, 0.00, 749.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0fb4247d-2991-5d07-a594-e787a242aaab', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 3, v_acc_part_rev, 0.00, 2750.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('efb135b8-0f6d-5ae8-847a-326e00a7c590', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 4, v_acc_out_tax, 0.00, 464.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('77f0a4c7-ece1-5e3f-8c27-d1f7343a093f', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 5, v_acc_cogs, 1650.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b81ce547-1b4b-5a3d-91bd-3de58f646569', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', 6, v_acc_wip, 0.00, 1650.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('31b4019a-8b3e-5680-b36e-fd7f92c13037', v_main_center, 'JE-PAY-MAIN-SEED-0009', '2026-11-16'::date, 'CustomerPayment', '18b39b8b-51e6-5a80-aca8-a6f974b47c91', 'Payment MAIN-SEED-0009', 3963.82, 3963.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4138f9c1-9900-5499-b167-75e8fe04cb9a', '31b4019a-8b3e-5680-b36e-fd7f92c13037', 1, v_acc_cash, 3963.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6cdfd22f-6ee4-5438-9d69-7140da83fe84', '31b4019a-8b3e-5680-b36e-fd7f92c13037', 2, v_acc_ar, 0.00, 3963.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', v_main_center, 'MAIN-SEED-0009', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3499.00, 0.00, 3499.00,
        232.41, 232.41, 0.00, 464.82, 3963.82, 0.00, 3963.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '514bf8cd-6eef-520b-9de1-3c4abd8668d1', '514bf8cd-6eef-520b-9de1-3c4abd8668d1',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b57bdd7c-a4b7-5a13-8e90-7c3bd5fd0bb6', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'Service', 'Chain & Cassette Replacement', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, 'bc551533-9f67-53a6-9172-b1132be93062', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2bd09785-4f27-50ba-96cf-1d63293fb9f4', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f35c9f24-4aee-5ea2-9c11-6f1edc62c891', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'Part', 'Clipless SPD MTB Pedals (Pair)', '8714', 1, 2750.00, 0.00, 2750.00,
        12.00, 165.00, 165.00, 0.00, 3080.00,
        'b5febd91-02c0-5383-ac21-18fa03423b50', NULL, 'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb',
        '2d23a80c-ec0d-5c8a-8ff8-1d9dd60f3287', 1650.0000, 1650.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b108dc19-dfe0-5c03-b885-b264d6909f1e', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'f35c9f24-4aee-5ea2-9c11-6f1edc62c891', '26c8304f-5aee-593a-8c25-18d230d60e64', 1, 1650.0000, 1650.00, 'Known', '514bf8cd-6eef-520b-9de1-3c4abd8668d1', '2026-11-16T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-16T17:15:00+05:30'::timestamptz
    WHERE Id = '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '18b39b8b-51e6-5a80-aca8-a6f974b47c91', '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b', 'Cash', 'TXN-MAIN-SEED-0009', 3963.82, 'Completed', '2026-11-16T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '31b4019a-8b3e-5680-b36e-fd7f92c13037', '2026-11-16T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3963.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '08f80d65-6aba-51c7-8ad6-caedfb2c4d8b' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('49f348c7-cac6-5698-9b32-ff27161d7792', v_main_center, 'JE-INV-MAIN-SEED-0010', '2026-12-18'::date, 'InvoiceIssue', 'ef652180-c6cf-55ee-81aa-118eb8a86cbd', 'Invoice MAIN-SEED-0010', 1904.00, 1904.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2dfe45df-5b5a-5023-82b0-420aea193e2f', '49f348c7-cac6-5698-9b32-ff27161d7792', 1, v_acc_ar, 1424.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b91cf1c-0691-53a5-bfdb-478149c88178', '49f348c7-cac6-5698-9b32-ff27161d7792', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('145407ed-7943-59d4-95a4-ee94e0cc5a17', '49f348c7-cac6-5698-9b32-ff27161d7792', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4aa6853-f3a7-53f3-bf31-8c5f96900bac', '49f348c7-cac6-5698-9b32-ff27161d7792', 4, v_acc_out_tax, 0.00, 174.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6d0f76d6-e24e-513a-b1d6-956fbc05167c', '49f348c7-cac6-5698-9b32-ff27161d7792', 5, v_acc_cogs, 480.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('88e45496-7e7a-5f87-bb93-afc599d9c750', '49f348c7-cac6-5698-9b32-ff27161d7792', 6, v_acc_wip, 0.00, 480.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('065a15ac-2325-510c-869e-9d1188b24e7d', v_main_center, 'JE-PAY-MAIN-SEED-0010', '2026-12-18'::date, 'CustomerPayment', '4d4747fd-2618-5037-ae67-55adaaa9e235', 'Payment MAIN-SEED-0010', 1424.00, 1424.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('010ed6d0-133d-514c-8995-6023d5c7be4f', '065a15ac-2325-510c-869e-9d1188b24e7d', 1, v_acc_upi, 1424.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d7eceacf-5708-5f0d-bd42-43cd6eb5e5c6', '065a15ac-2325-510c-869e-9d1188b24e7d', 2, v_acc_ar, 0.00, 1424.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ef652180-c6cf-55ee-81aa-118eb8a86cbd') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ef652180-c6cf-55ee-81aa-118eb8a86cbd', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', v_main_center, 'MAIN-SEED-0010', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1250.00, 0.00, 1250.00,
        87.00, 87.00, 0.00, 174.00, 1424.00, 0.00, 1424.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '49f348c7-cac6-5698-9b32-ff27161d7792', '49f348c7-cac6-5698-9b32-ff27161d7792',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '33f20278-147a-5f32-b77a-69a73a735846', 'ef652180-c6cf-55ee-81aa-118eb8a86cbd', 'Service', 'Wheel Hub Overhaul (Per Wheel)', '998729', 1, 400.00, 0.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '6a408db9-5a6b-5498-8070-a49666b6d1aa', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '49db6e0a-60dc-53ed-b3d1-3b1819459f8a', 'ef652180-c6cf-55ee-81aa-118eb8a86cbd', 'Part', '160mm 6-Bolt Stainless Brake Rotor', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '841811d0-cc80-57d7-9519-170f22a77438', NULL, 'b510e51e-ca15-54cb-97e9-bfcea1e0c182',
        '02624b67-dc94-5d69-95cb-3de72edda2a9', 480.0000, 480.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '96e6399a-3666-5bc4-8e03-108d79737de3', 'ef652180-c6cf-55ee-81aa-118eb8a86cbd', '49db6e0a-60dc-53ed-b3d1-3b1819459f8a', '554c40b5-d4a9-583d-8357-316b854905fd', 1, 480.0000, 480.00, 'Known', '49f348c7-cac6-5698-9b32-ff27161d7792', '2026-12-18T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-18T18:15:00+05:30'::timestamptz
    WHERE Id = 'ef652180-c6cf-55ee-81aa-118eb8a86cbd' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '4d4747fd-2618-5037-ae67-55adaaa9e235', 'ef652180-c6cf-55ee-81aa-118eb8a86cbd', 'UPI', 'TXN-MAIN-SEED-0010', 1424.00, 'Completed', '2026-12-18T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '065a15ac-2325-510c-869e-9d1188b24e7d', '2026-12-18T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1424.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ef652180-c6cf-55ee-81aa-118eb8a86cbd' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4ed8e240-2686-5a0c-bf92-efb3c99ac43e', v_main_center, 'JE-INV-MAIN-SEED-0011', '2026-07-12'::date, 'InvoiceIssue', 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2', 'Invoice MAIN-SEED-0011', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d890a032-97ad-5206-a304-14b6a54baaad', '4ed8e240-2686-5a0c-bf92-efb3c99ac43e', 1, v_acc_ar, 708.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2ed084d1-bd33-55a8-b74e-00b7b0080112', '4ed8e240-2686-5a0c-bf92-efb3c99ac43e', 2, v_acc_svc_rev, 0.00, 600.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ea50a96f-02dc-53b7-9ebb-c8b7c540f26b', '4ed8e240-2686-5a0c-bf92-efb3c99ac43e', 3, v_acc_out_tax, 0.00, 108.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5a1fb26d-8102-5b11-9e24-d5be1dc7014e', v_main_center, 'JE-PAY-MAIN-SEED-0011', '2026-07-12'::date, 'CustomerPayment', '7e572180-208e-5a9d-a989-f908530ad945', 'Payment MAIN-SEED-0011', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('abf8ae29-d260-5f94-b7b7-167b96c1caf9', '5a1fb26d-8102-5b11-9e24-d5be1dc7014e', 1, v_acc_cash, 708.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1daa54d2-e5c1-5479-9991-eacf241b29ab', '5a1fb26d-8102-5b11-9e24-d5be1dc7014e', 2, v_acc_ar, 0.00, 708.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2', '7c665bcf-5442-5664-b2b9-a622ca147c9b', v_main_center, 'MAIN-SEED-0011', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 600.00, 0.00, 600.00,
        54.00, 54.00, 0.00, 108.00, 708.00, 0.00, 708.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '4ed8e240-2686-5a0c-bf92-efb3c99ac43e', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'aa71d91e-f627-5420-8587-4f242a3463f2', 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2', 'Service', 'Spoke Replacement & Re-Tension', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '66ee74e0-79e6-5414-b15b-0b18e38acd56', 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2', 'Service', 'Air Fork Pressure & Rebound Setup', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '507c147f-5706-5c43-a271-5dc5e61c93e4', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-12T13:15:00+05:30'::timestamptz
    WHERE Id = 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '7e572180-208e-5a9d-a989-f908530ad945', 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2', 'Cash', 'TXN-MAIN-SEED-0011', 708.00, 'Completed', '2026-07-12T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5a1fb26d-8102-5b11-9e24-d5be1dc7014e', '2026-07-12T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 708.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c18e0276-a65a-5bb8-8470-84e5fdc5f9a2' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', v_main_center, 'JE-INV-MAIN-SEED-0012', '2026-08-13'::date, 'InvoiceIssue', '21228915-9f0f-5092-a1bc-94186805fbe1', 'Invoice MAIN-SEED-0012', 3446.20, 3446.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4460ede7-a954-59bd-8e7a-3d07b9070f41', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 1, v_acc_ar, 2466.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('66e773d7-acb6-5bef-9c8a-a1665ffae528', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ed2167e1-60ed-571e-8bad-118e209dd52f', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 3, v_acc_part_rev, 0.00, 1690.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f10f8d5-923a-5b31-bf5b-8209a630b0d1', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 4, v_acc_out_tax, 0.00, 376.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('80119104-1660-5d79-82bf-45f074298a6b', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 5, v_acc_cogs, 980.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3509b37d-1a5a-58d7-8e2e-01c2ee828d33', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', 6, v_acc_wip, 0.00, 980.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b4970176-2554-5db9-ad45-25172abdcb31', v_main_center, 'JE-PAY-MAIN-SEED-0012', '2026-08-13'::date, 'CustomerPayment', '28f3835c-0c29-5433-8ac0-ffca317ae312', 'Payment MAIN-SEED-0012', 2466.20, 2466.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('694132e2-b79b-502f-97c4-661bf215ec5a', 'b4970176-2554-5db9-ad45-25172abdcb31', 1, v_acc_upi, 2466.20, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f71a6f57-cd8f-5091-bdf1-860bc1d48fdc', 'b4970176-2554-5db9-ad45-25172abdcb31', 2, v_acc_ar, 0.00, 2466.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '21228915-9f0f-5092-a1bc-94186805fbe1') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '21228915-9f0f-5092-a1bc-94186805fbe1', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', v_main_center, 'MAIN-SEED-0012', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2140.00, 50.00, 2090.00,
        188.10, 188.10, 0.00, 376.20, 2466.20, 0.00, 2466.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0012',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e94d5618-1ca3-56bf-9fa5-a4f34843350c', '21228915-9f0f-5092-a1bc-94186805fbe1', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 50.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '86212295-11b0-5f14-a600-d90a2d5ccaa1', '21228915-9f0f-5092-a1bc-94186805fbe1', 'Part', 'Workshop Tubeless Sealant 1 Litre', '3824', 1, 1690.00, 0.00, 1690.00,
        18.00, 152.10, 152.10, 0.00, 1994.20,
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', NULL, 'fb650da1-722f-5d17-b09f-7ea5799d54fc',
        'eec11d39-7f56-5a50-b2c4-7f559d7ea6c1', 980.0000, 980.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b6c3d864-718f-54a0-93d0-0bf0d29639c9', '21228915-9f0f-5092-a1bc-94186805fbe1', '86212295-11b0-5f14-a600-d90a2d5ccaa1', '2e545ea7-5c4e-59cf-aa86-a61241500f79', 1, 980.0000, 980.00, 'Known', '40e448f2-f8be-5ddc-81ee-4b1d1162c2d3', '2026-08-13T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-13T14:15:00+05:30'::timestamptz
    WHERE Id = '21228915-9f0f-5092-a1bc-94186805fbe1' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '28f3835c-0c29-5433-8ac0-ffca317ae312', '21228915-9f0f-5092-a1bc-94186805fbe1', 'UPI', 'TXN-MAIN-SEED-0012', 2466.20, 'Completed', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b4970176-2554-5db9-ad45-25172abdcb31', '2026-08-13T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2466.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '21228915-9f0f-5092-a1bc-94186805fbe1' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', v_main_center, 'JE-INV-MAIN-SEED-0013', '2026-10-16'::date, 'InvoiceIssue', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'Invoice MAIN-SEED-0013', 3891.67, 3891.67, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c9aee67f-e048-5ad3-acb6-71935307d234', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 1, v_acc_ar, 2703.80, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('45515fde-2b23-50c1-92e8-33e0137ba6f0', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 2, v_acc_svc_rev, 0.00, 450.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('69976799-f03e-513d-b246-385906017345', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 3, v_acc_part_rev, 0.00, 1940.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('87267308-7960-5ed2-baaa-6d6251c1def9', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 4, v_acc_out_tax, 0.00, 313.80, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('da61baac-3eea-54ad-b7c7-f30a61d18c72', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 5, v_acc_cogs, 1187.87, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a12be9c0-6b79-542b-a2f6-3d2ab31ed83c', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 6, v_acc_wip, 0.00, 1187.87, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('95e69da9-b91d-50bd-9f28-014362c61b76', v_main_center, 'JE-PAY-MAIN-SEED-0013', '2026-10-16'::date, 'CustomerPayment', '7e022461-3634-5051-aae6-70648ffa9ad3', 'Payment MAIN-SEED-0013', 2703.80, 2703.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a5a79618-5416-54f8-8448-c4cc0f6d2050', '95e69da9-b91d-50bd-9f28-014362c61b76', 1, v_acc_cash, 2703.80, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c9164f9e-1a1b-59e1-81ef-187b91be0829', '95e69da9-b91d-50bd-9f28-014362c61b76', 2, v_acc_ar, 0.00, 2703.80, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '7017680e-6bdd-5a92-b804-f7f3a18661f2') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '7017680e-6bdd-5a92-b804-f7f3a18661f2', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', v_main_center, 'MAIN-SEED-0013', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2390.00, 0.00, 2390.00,
        156.90, 156.90, 0.00, 313.80, 2703.80, 0.00, 2703.80,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f8e5cd76-0d08-5dc1-a034-4fa231217eeb', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0dc562bd-11d1-5de9-b3da-36b50e4cdaf3', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'Part', '9-Speed Cassette 11-34T', '8714', 1, 1490.00, 0.00, 1490.00,
        12.00, 89.40, 89.40, 0.00, 1668.80,
        '49b3d96f-d118-5dc3-846a-1ee5a84562b7', NULL, 'fb2b84cd-5212-5914-8522-2baa6108477e',
        'c4a3d9f1-1f80-5e4b-9f81-fb9a307c0b14', 925.6000, 925.60,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '0ec18265-e0ee-5003-a9bb-75e0a41649e1', '7017680e-6bdd-5a92-b804-f7f3a18661f2', '0dc562bd-11d1-5de9-b3da-36b50e4cdaf3', '319534a0-8bbb-5360-8197-5cffed1cdbea', 1, 925.6000, 925.60, 'Known', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f612d5e5-5dc7-5731-9d43-d2b3c4cb8453', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'Part', 'Road Caliper Cartridge Pads (Pair)', '8714', 1, 450.00, 0.00, 450.00,
        12.00, 27.00, 27.00, 0.00, 504.00,
        '8caa126d-744d-543b-9d02-ad4e98cb7911', NULL, 'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6',
        'aa569b2b-0c0e-59e6-8323-b3d7bc7692da', 262.2720, 262.27,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b4762d36-a29f-58df-a3cd-0259e80dca1f', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'f612d5e5-5dc7-5731-9d43-d2b3c4cb8453', '8a78628a-cccb-5a0b-850c-591847c5e6de', 1, 262.2720, 262.27, 'Known', 'a0f5d5e0-424b-5754-bce4-7fa0bcdfc6a3', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-16T16:15:00+05:30'::timestamptz
    WHERE Id = '7017680e-6bdd-5a92-b804-f7f3a18661f2' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '7e022461-3634-5051-aae6-70648ffa9ad3', '7017680e-6bdd-5a92-b804-f7f3a18661f2', 'Cash', 'TXN-MAIN-SEED-0013', 2703.80, 'Completed', '2026-10-16T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '95e69da9-b91d-50bd-9f28-014362c61b76', '2026-10-16T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2703.80, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '7017680e-6bdd-5a92-b804-f7f3a18661f2' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ac5ae10a-2099-5907-8892-8a298b00e9c3', v_main_center, 'JE-INV-MAIN-SEED-0014', '2026-11-17'::date, 'InvoiceIssue', 'c89b6c72-c42f-5c28-8052-83918ca4f331', 'Invoice MAIN-SEED-0014', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7ba6ca51-ade6-56f4-a445-86b019ced168', 'ac5ae10a-2099-5907-8892-8a298b00e9c3', 1, v_acc_ar, 1534.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f5e34a3a-b5da-5ec1-9b97-005e0bf49bc3', 'ac5ae10a-2099-5907-8892-8a298b00e9c3', 2, v_acc_svc_rev, 0.00, 1300.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('157f840b-43d7-5abc-ac31-83c6342d1b77', 'ac5ae10a-2099-5907-8892-8a298b00e9c3', 3, v_acc_out_tax, 0.00, 234.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6d61e57f-c17c-576b-a469-b42fb12ab423', v_main_center, 'JE-PAY-MAIN-SEED-0014', '2026-11-17'::date, 'CustomerPayment', '5c8c7b31-6b24-58e2-b324-3b49c0b8c6aa', 'Payment MAIN-SEED-0014', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f671d4af-1086-5e47-9a80-adf6a135a6f8', '6d61e57f-c17c-576b-a469-b42fb12ab423', 1, v_acc_upi, 1534.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('52f18ccb-f646-597e-a562-3b13e8f694fd', '6d61e57f-c17c-576b-a469-b42fb12ab423', 2, v_acc_ar, 0.00, 1534.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c89b6c72-c42f-5c28-8052-83918ca4f331') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c89b6c72-c42f-5c28-8052-83918ca4f331', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', v_main_center, 'MAIN-SEED-0014', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1300.00, 0.00, 1300.00,
        117.00, 117.00, 0.00, 234.00, 1534.00, 0.00, 1534.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'ac5ae10a-2099-5907-8892-8a298b00e9c3', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'adee65f3-f764-56a8-935a-3524a363d2ed', 'c89b6c72-c42f-5c28-8052-83918ca4f331', 'Service', 'Bottom Bracket Replacement', '998729', 1, 550.00, 0.00, 550.00,
        18.00, 49.50, 49.50, 0.00, 649.00,
        NULL, '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '86c9cb3f-08d4-50ae-b300-d55bff9edf01', 'c89b6c72-c42f-5c28-8052-83918ca4f331', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-17T17:15:00+05:30'::timestamptz
    WHERE Id = 'c89b6c72-c42f-5c28-8052-83918ca4f331' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5c8c7b31-6b24-58e2-b324-3b49c0b8c6aa', 'c89b6c72-c42f-5c28-8052-83918ca4f331', 'UPI', 'TXN-MAIN-SEED-0014', 1534.00, 'Completed', '2026-11-17T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '6d61e57f-c17c-576b-a469-b42fb12ab423', '2026-11-17T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1534.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c89b6c72-c42f-5c28-8052-83918ca4f331' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', v_main_center, 'JE-INV-MAIN-SEED-0015', '2026-12-19'::date, 'InvoiceIssue', 'ca513063-0219-5f86-9e68-b01268343aa5', 'Invoice MAIN-SEED-0015', 634.47, 634.47, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9c5718ae-c512-55a3-809b-cc094e95d25f', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 1, v_acc_ar, 586.32, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c7b6804e-8898-5ca1-b004-3cde3171ead0', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 2, v_acc_svc_rev, 0.00, 399.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e22519bd-b306-5362-b6bc-697d1d5b74d6', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 3, v_acc_part_rev, 0.00, 110.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a91a090a-c41b-5b21-a6b3-ae465236d1d6', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 4, v_acc_out_tax, 0.00, 77.32, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c8e45597-ac15-53cc-ab7d-e45d1aa0119d', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 5, v_acc_cogs, 48.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('09e0a34e-c2db-5558-9317-ae11a4504e7f', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', 6, v_acc_wip, 0.00, 48.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6b3cb466-756e-59f5-9d66-a1d7a1d801a6', v_main_center, 'JE-PAY-MAIN-SEED-0015', '2026-12-19'::date, 'CustomerPayment', 'dd2d4fcd-fb83-57dc-a51e-aec05da4f546', 'Payment MAIN-SEED-0015', 586.32, 586.32, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('24fe3e0d-4b1d-5e2b-a218-c8e74114f89b', '6b3cb466-756e-59f5-9d66-a1d7a1d801a6', 1, v_acc_cash, 586.32, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('24892e33-cfae-5131-a807-dcd938ce5d98', '6b3cb466-756e-59f5-9d66-a1d7a1d801a6', 2, v_acc_ar, 0.00, 586.32, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ca513063-0219-5f86-9e68-b01268343aa5') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ca513063-0219-5f86-9e68-b01268343aa5', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', v_main_center, 'MAIN-SEED-0015', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 509.00, 0.00, 509.00,
        38.66, 38.66, 0.00, 77.32, 586.32, 0.00, 586.32,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'df52f1bb-5bce-512b-82b1-7099bfdb6bdd', 'ca513063-0219-5f86-9e68-b01268343aa5', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '638f5fb4-a5f4-5e5a-b06f-660caa497558', 'ca513063-0219-5f86-9e68-b01268343aa5', 'Part', 'Stainless Brake Inner Cable', '8714', 1, 110.00, 0.00, 110.00,
        5.00, 2.75, 2.75, 0.00, 115.50,
        '016241b2-5c37-54f1-8573-28aa81d90b2a', NULL, '80783829-f8ba-59e1-9389-b12ea252ebe6',
        '5779bb21-b958-57a1-87a9-8799907e6154', 48.1500, 48.15,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '8285275b-3663-542c-b504-eed4666010b9', 'ca513063-0219-5f86-9e68-b01268343aa5', '638f5fb4-a5f4-5e5a-b06f-660caa497558', '2e1afd77-afbc-53c1-8fc4-16b3691b98f6', 1, 48.1500, 48.15, 'Known', '1b1482a1-c3d0-5dfb-bd82-56c30925d1eb', '2026-12-19T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-19T18:15:00+05:30'::timestamptz
    WHERE Id = 'ca513063-0219-5f86-9e68-b01268343aa5' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'dd2d4fcd-fb83-57dc-a51e-aec05da4f546', 'ca513063-0219-5f86-9e68-b01268343aa5', 'Cash', 'TXN-MAIN-SEED-0015', 586.32, 'Completed', '2026-12-19T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '6b3cb466-756e-59f5-9d66-a1d7a1d801a6', '2026-12-19T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 586.32, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ca513063-0219-5f86-9e68-b01268343aa5' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', v_main_center, 'JE-INV-MAIN-SEED-0016', '2026-07-13'::date, 'InvoiceIssue', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'Invoice MAIN-SEED-0016', 6222.52, 6222.52, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5530cab8-8a4f-5d42-bc78-19e7a8477108', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 1, v_acc_ar, 4587.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('91972a31-0655-568e-9240-67220ebfb515', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 2, v_acc_svc_rev, 0.00, 1200.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('11d4aac5-b18a-5caf-b5b6-4161c2e3b7ca', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 3, v_acc_part_rev, 0.00, 2700.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8735c177-3137-57f4-8956-c7a54694ca77', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 4, v_acc_out_tax, 0.00, 687.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('61e667c8-f38e-5ef9-a15a-f698e5c11f25', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 5, v_acc_cogs, 1635.52, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('772dee63-174f-53cc-a9e1-50549fecc27c', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', 6, v_acc_wip, 0.00, 1635.52, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e3d0de82-33b2-5f15-afc0-a6820513fdc2', v_main_center, 'JE-PAY-MAIN-SEED-0016', '2026-07-13'::date, 'CustomerPayment', '01fd27af-a7ae-5a6c-9092-62f8a3278b9c', 'Payment MAIN-SEED-0016', 4587.00, 4587.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a334cdb7-58bc-5e32-9728-c8d02d678f45', 'e3d0de82-33b2-5f15-afc0-a6820513fdc2', 1, v_acc_upi, 4587.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('110c3b5a-02df-5f0e-ae70-48bfc33810b8', 'e3d0de82-33b2-5f15-afc0-a6820513fdc2', 2, v_acc_ar, 0.00, 4587.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '7913aecf-155c-5c08-8166-8f887b7cbf5a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '7913aecf-155c-5c08-8166-8f887b7cbf5a', '46547b7b-aa85-5262-b029-f42e0014610b', v_main_center, 'MAIN-SEED-0016', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3900.00, 0.00, 3900.00,
        343.50, 343.50, 0.00, 687.00, 4587.00, 0.00, 4587.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '71639a7a-6c43-5e65-9607-4a5a0790a84f', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'Service', 'Front Suspension Lower Leg Service', '998729', 1, 950.00, 0.00, 950.00,
        18.00, 85.50, 85.50, 0.00, 1121.00,
        NULL, 'b0dbe750-93c1-534c-9d09-abc9dcc33338', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ff20857e-1040-57e5-a0fc-c19dae61c0ae', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b2cd72c4-98e8-5769-af81-baae08d920d8', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, '2171e876-058a-5877-a687-a70d50e1f726',
        'b7d73742-af34-5b5f-a5c0-44958da7fae3', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '39f3f5e3-39f0-5a86-ac99-be6d5d6c424b', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'b2cd72c4-98e8-5769-af81-baae08d920d8', 'a2a68da5-ce58-5e76-8e23-f79ab9a76570', 1, 131.1360, 131.14, 'Known', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'efa9bbe8-a15e-5d43-ae58-a039cb262de4', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'Part', 'MTB Trail Tyre 29x2.25 Folding', '4011', 1, 2450.00, 0.00, 2450.00,
        18.00, 220.50, 220.50, 0.00, 2891.00,
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', NULL, 'cb4a92ef-ca8f-58f9-afe1-0224bb95f910',
        '61d1217a-5672-5a05-ba2c-891cddc34db9', 1504.3750, 1504.38,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e2075ce2-e099-5894-abe8-f3d3e13b0b15', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'efa9bbe8-a15e-5d43-ae58-a039cb262de4', '9aaf336e-2d99-5386-a73a-8ec242815026', 1, 1504.3750, 1504.38, 'Known', '6c1cc4d6-8594-5ce6-a5e8-c5cfcc661558', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-13T13:15:00+05:30'::timestamptz
    WHERE Id = '7913aecf-155c-5c08-8166-8f887b7cbf5a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '01fd27af-a7ae-5a6c-9092-62f8a3278b9c', '7913aecf-155c-5c08-8166-8f887b7cbf5a', 'UPI', 'TXN-MAIN-SEED-0016', 4587.00, 'Completed', '2026-07-13T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'e3d0de82-33b2-5f15-afc0-a6820513fdc2', '2026-07-13T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4587.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '7913aecf-155c-5c08-8166-8f887b7cbf5a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('18ab3c91-4930-5535-87a7-48810fae67f7', v_main_center, 'JE-INV-MAIN-SEED-0017', '2026-09-15'::date, 'InvoiceIssue', 'c62d0bd8-7f46-599b-bf00-98bff86bdedc', 'Invoice MAIN-SEED-0017', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bcd24fc0-ed4b-542f-8b36-bdaa5902f1c4', '18ab3c91-4930-5535-87a7-48810fae67f7', 1, v_acc_ar, 1413.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('688fd5cd-4a58-553a-a615-f023b4ff0a81', '18ab3c91-4930-5535-87a7-48810fae67f7', 2, v_acc_svc_rev, 0.00, 1198.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('55f45437-6afc-5474-8a76-89b3c2257051', '18ab3c91-4930-5535-87a7-48810fae67f7', 3, v_acc_out_tax, 0.00, 215.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('835881b0-f275-5f4d-9e03-8653290bbd42', v_main_center, 'JE-PAY-MAIN-SEED-0017', '2026-09-15'::date, 'CustomerPayment', '8dad926a-815c-5a79-b716-272f125b6ac6', 'Payment MAIN-SEED-0017', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b73130b-ecca-5ed6-aa49-d45f0f501df5', '835881b0-f275-5f4d-9e03-8653290bbd42', 1, v_acc_cash, 1413.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d1822258-bbf8-57c8-a7bc-2458853ddca3', '835881b0-f275-5f4d-9e03-8653290bbd42', 2, v_acc_ar, 0.00, 1413.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c62d0bd8-7f46-599b-bf00-98bff86bdedc') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c62d0bd8-7f46-599b-bf00-98bff86bdedc', 'f131e73d-4c31-50f1-830c-54a710f654fd', v_main_center, 'MAIN-SEED-0017', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1198.00, 0.00, 1198.00,
        107.82, 107.82, 0.00, 215.64, 1413.64, 0.00, 1413.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '18ab3c91-4930-5535-87a7-48810fae67f7', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cd662d0c-c581-59eb-b609-b8a7e507ceb2', 'c62d0bd8-7f46-599b-bf00-98bff86bdedc', 'Service', 'New Bicycle Assembly & Pre-Delivery', '998729', 1, 899.00, 0.00, 899.00,
        18.00, 80.91, 80.91, 0.00, 1060.82,
        NULL, '27a1cbb9-cf3d-5565-a19a-f75d7386e186', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cc5e1a85-3cae-5aca-b53d-26ffb1c70dd9', 'c62d0bd8-7f46-599b-bf00-98bff86bdedc', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-15T15:15:00+05:30'::timestamptz
    WHERE Id = 'c62d0bd8-7f46-599b-bf00-98bff86bdedc' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8dad926a-815c-5a79-b716-272f125b6ac6', 'c62d0bd8-7f46-599b-bf00-98bff86bdedc', 'Cash', 'TXN-MAIN-SEED-0017', 1413.64, 'Completed', '2026-09-15T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '835881b0-f275-5f4d-9e03-8653290bbd42', '2026-09-15T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1413.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c62d0bd8-7f46-599b-bf00-98bff86bdedc' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ff7c7eda-6991-5803-8818-48060134559e', v_main_center, 'JE-INV-MAIN-SEED-0018', '2026-10-17'::date, 'InvoiceIssue', '45c6107b-a0df-5305-a198-5bf885b2868c', 'Invoice MAIN-SEED-0018', 11407.77, 11407.77, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3099fde8-139d-5f37-9576-4521b6392c15', 'ff7c7eda-6991-5803-8818-48060134559e', 1, v_acc_ar, 8310.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6986b484-5a19-5d53-a805-1e675480b41d', 'ff7c7eda-6991-5803-8818-48060134559e', 2, v_acc_svc_rev, 0.00, 2449.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ceeebbb1-fabe-5f5d-a6d2-558c773c4227', 'ff7c7eda-6991-5803-8818-48060134559e', 3, v_acc_part_rev, 0.00, 4840.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('783d4bb5-3f00-5d62-9686-e8f56c0c1631', 'ff7c7eda-6991-5803-8818-48060134559e', 4, v_acc_out_tax, 0.00, 1021.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dc6572b8-acf1-53f1-a606-96ccde3f4e2d', 'ff7c7eda-6991-5803-8818-48060134559e', 5, v_acc_cogs, 3097.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3c648ec0-2130-5c9a-841f-4ac5d02283ad', 'ff7c7eda-6991-5803-8818-48060134559e', 6, v_acc_wip, 0.00, 3097.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7ae85d70-d152-5ac6-a257-e05bfb40fa0f', v_main_center, 'JE-PAY-MAIN-SEED-0018', '2026-10-17'::date, 'CustomerPayment', '8a1f7ca8-6b61-5c1b-a609-c8db0ffbb12e', 'Payment MAIN-SEED-0018', 8310.62, 8310.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('956ce4c5-9e40-5333-be32-65b26358a7d2', '7ae85d70-d152-5ac6-a257-e05bfb40fa0f', 1, v_acc_upi, 8310.62, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97863828-1c0b-5517-b0db-be2e394af01b', '7ae85d70-d152-5ac6-a257-e05bfb40fa0f', 2, v_acc_ar, 0.00, 8310.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '45c6107b-a0df-5305-a198-5bf885b2868c') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '45c6107b-a0df-5305-a198-5bf885b2868c', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', v_main_center, 'MAIN-SEED-0018', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 7339.00, 50.00, 7289.00,
        510.81, 510.81, 0.00, 1021.62, 8310.62, 0.00, 8310.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'ff7c7eda-6991-5803-8818-48060134559e', 'ff7c7eda-6991-5803-8818-48060134559e',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0018',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '417d29b5-b60c-522d-ae5d-3667a8e35ab6', '45c6107b-a0df-5305-a198-5bf885b2868c', 'Service', 'Custom Frame-Up Build', '998729', 1, 2499.00, 50.00, 2449.00,
        18.00, 220.41, 220.41, 0.00, 2889.82,
        NULL, '1f55c815-a1d9-5132-8305-64ba190ab9a1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '063aeb1d-4ad4-5993-89bb-7514b7a30a8c', '45c6107b-a0df-5305-a198-5bf885b2868c', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, 'a28610f7-587b-5741-9350-580bded62680',
        '0d8f9cad-eab9-58d6-84f2-bf88ec820360', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'fe286eb4-b7a2-5883-9551-378dc2720d78', '45c6107b-a0df-5305-a198-5bf885b2868c', '063aeb1d-4ad4-5993-89bb-7514b7a30a8c', 'dbff7077-6d25-5ac0-bc27-258e3d8174da', 1, 2178.7500, 2178.75, 'Known', 'ff7c7eda-6991-5803-8818-48060134559e', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2ff54430-e040-5833-8ea3-74f033d7555c', '45c6107b-a0df-5305-a198-5bf885b2868c', 'Part', 'Hollowtech II Threaded Bottom Bracket', '8714', 1, 1390.00, 0.00, 1390.00,
        12.00, 83.40, 83.40, 0.00, 1556.80,
        'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', NULL, 'eebd2ab3-087f-5dac-93de-20d0e091838b',
        '65e74403-1c76-5f71-a581-8d0794555f4d', 918.4000, 918.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b5f33831-df78-569c-8de7-d6b036c361bc', '45c6107b-a0df-5305-a198-5bf885b2868c', '2ff54430-e040-5833-8ea3-74f033d7555c', '3ad3062f-8099-5400-8ccd-29f763ca727e', 1, 918.4000, 918.40, 'Known', 'ff7c7eda-6991-5803-8818-48060134559e', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-17T16:15:00+05:30'::timestamptz
    WHERE Id = '45c6107b-a0df-5305-a198-5bf885b2868c' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8a1f7ca8-6b61-5c1b-a609-c8db0ffbb12e', '45c6107b-a0df-5305-a198-5bf885b2868c', 'UPI', 'TXN-MAIN-SEED-0018', 8310.62, 'Completed', '2026-10-17T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '7ae85d70-d152-5ac6-a257-e05bfb40fa0f', '2026-10-17T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 8310.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '45c6107b-a0df-5305-a198-5bf885b2868c' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', v_main_center, 'JE-INV-MAIN-SEED-0019', '2026-11-18'::date, 'InvoiceIssue', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'Invoice MAIN-SEED-0019', 2071.24, 2071.24, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('056c698e-c02c-50e6-ba1e-d7c8b34a2027', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 1, v_acc_ar, 1791.24, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('295346b2-fa20-5719-896f-6eddd8fa4ce3', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 2, v_acc_svc_rev, 0.00, 998.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f93bdb10-3fe8-5a47-97c3-bcc963e4ec28', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 3, v_acc_part_rev, 0.00, 520.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f513a0e4-4c30-59c9-b3f0-7e0fb1ade44d', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 4, v_acc_out_tax, 0.00, 273.24, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b68c779a-d272-5b68-8667-7db37d0e80cf', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 5, v_acc_cogs, 280.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c71c6720-b715-5a8e-8384-1d215b959917', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 6, v_acc_wip, 0.00, 280.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7eda3aa8-131b-580f-b5cd-55ad10321dff', v_main_center, 'JE-PAY-MAIN-SEED-0019', '2026-11-18'::date, 'CustomerPayment', '015e4e85-9e4c-50c9-80ac-bc2107cdbda8', 'Payment MAIN-SEED-0019', 1791.24, 1791.24, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6e69039-0af3-57db-afff-a49a1bb2168d', '7eda3aa8-131b-580f-b5cd-55ad10321dff', 1, v_acc_cash, 1791.24, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7eb77aed-2d02-5760-b234-4e225f53e758', '7eda3aa8-131b-580f-b5cd-55ad10321dff', 2, v_acc_ar, 0.00, 1791.24, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '6db7d94a-989e-5ccb-9acb-114f9e97c6c5') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', v_main_center, 'MAIN-SEED-0019', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1518.00, 0.00, 1518.00,
        136.62, 136.62, 0.00, 273.24, 1791.24, 0.00, 1791.24,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bc134284-7aab-55c9-a616-a8b0e0a468f9', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'Service', 'Pre-Ride Safety Inspection', '998729', 1, 199.00, 0.00, 199.00,
        18.00, 17.91, 17.91, 0.00, 234.82,
        NULL, '9939a502-7d3a-59ac-9201-29c13d2e58c7', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c556a2fa-1009-5fef-a57f-2822af1328d9', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'Service', 'Travel Bike Box Packing', '998729', 1, 799.00, 0.00, 799.00,
        18.00, 71.91, 71.91, 0.00, 942.82,
        NULL, '3e211f14-7808-51b6-b132-4542cb63976b', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'be0cc730-4b42-5ca2-b0de-29f61654f4f2', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'Part', 'Integrated Headset Bearing 41.8mm', '8482', 1, 520.00, 0.00, 520.00,
        18.00, 46.80, 46.80, 0.00, 613.60,
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', NULL, 'cdf3e95d-9deb-5da6-91b9-9b10b03e8141',
        '5330539b-22b9-5b94-aa38-43376496fd7c', 280.0000, 280.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'fa2ffee9-e914-5a00-9259-bf5fe9e3c1ed', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'be0cc730-4b42-5ca2-b0de-29f61654f4f2', 'd2458d6c-408d-5b1b-8462-950d593f12eb', 1, 280.0000, 280.00, 'Known', 'f8e06e4d-09b0-520e-a14b-a8acbd4cf6b7', '2026-11-18T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-18T17:15:00+05:30'::timestamptz
    WHERE Id = '6db7d94a-989e-5ccb-9acb-114f9e97c6c5' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '015e4e85-9e4c-50c9-80ac-bc2107cdbda8', '6db7d94a-989e-5ccb-9acb-114f9e97c6c5', 'Cash', 'TXN-MAIN-SEED-0019', 1791.24, 'Completed', '2026-11-18T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '7eda3aa8-131b-580f-b5cd-55ad10321dff', '2026-11-18T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1791.24, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '6db7d94a-989e-5ccb-9acb-114f9e97c6c5' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', v_main_center, 'JE-INV-MAIN-SEED-0020', '2026-12-20'::date, 'InvoiceIssue', 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', 'Invoice MAIN-SEED-0020', 2297.00, 2297.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4160124c-604d-55e9-b95a-6aa8aa69a50a', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 1, v_acc_ar, 1837.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('53ee9d5e-8c95-5a61-a1e8-550dd3a7489f', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fbbb6c3d-b839-5f0c-a44a-b441382cb474', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3ed429f5-5447-5b17-8f02-ffb22c98a111', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 4, v_acc_out_tax, 0.00, 237.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8c97ffc9-6089-5367-8a40-041b7fd87e28', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 5, v_acc_cogs, 460.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d5188acf-6cc2-5306-9595-5ad6e4765293', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 6, v_acc_wip, 0.00, 460.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9f9e761c-755f-598b-aa4d-e0e033b5cf0c', v_main_center, 'JE-PAY-MAIN-SEED-0020', '2026-12-20'::date, 'CustomerPayment', '2c45cfa4-1db9-5c3a-acb5-7709cbefc381', 'Payment MAIN-SEED-0020', 1837.00, 1837.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('369431ea-c015-5b87-8519-f917c2e86def', '9f9e761c-755f-598b-aa4d-e0e033b5cf0c', 1, v_acc_upi, 1837.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5c0fc1fe-731c-5cbf-9644-e41fe7daf6b6', '9f9e761c-755f-598b-aa4d-e0e033b5cf0c', 2, v_acc_ar, 0.00, 1837.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', '18705891-8700-53a5-8b29-04a954a5b63e', v_main_center, 'MAIN-SEED-0020', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1600.00, 0.00, 1600.00,
        118.50, 118.50, 0.00, 237.00, 1837.00, 0.00, 1837.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd1a0d517-5ceb-56d7-badf-adc26e2582b3', 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '80baae9e-aa01-57d0-9e3a-94de625272d0', 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', 'Part', 'Alloy Platform Flat Pedals (Pair)', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '0e68cf8c-a92e-55d8-b988-bf59058edef2', NULL, '79e10e56-0ff0-5759-a175-3781198a7807',
        '5b9fdc7a-2226-5aa8-9b36-f5f3945f0c82', 460.0000, 460.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '70973239-8852-5b7b-9632-4aed5357fe31', 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', '80baae9e-aa01-57d0-9e3a-94de625272d0', '0eeb1e0b-68ad-524e-b938-0f8c3182d260', 1, 460.0000, 460.00, 'Known', 'b8ec0d45-aec3-5ab9-a07f-8f2630dd583d', '2026-12-20T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-20T18:15:00+05:30'::timestamptz
    WHERE Id = 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '2c45cfa4-1db9-5c3a-acb5-7709cbefc381', 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe', 'UPI', 'TXN-MAIN-SEED-0020', 1837.00, 'Completed', '2026-12-20T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '9f9e761c-755f-598b-aa4d-e0e033b5cf0c', '2026-12-20T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1837.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'dccf871c-7bbd-5d1b-83c6-3ea26e636dbe' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6d0114db-6b2f-562c-92cc-402f2c1aa3ee', v_main_center, 'JE-INV-MAIN-SEED-0021', '2026-08-15'::date, 'InvoiceIssue', '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', 'Invoice MAIN-SEED-0021', 1056.00, 1056.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ba890bf-2f79-565c-b064-6dfee25117ef', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 1, v_acc_ar, 826.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cebcf541-6205-5aec-811a-251666b75496', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 2, v_acc_svc_rev, 0.00, 250.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56917b41-734d-521d-a745-05f1666f49a1', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 3, v_acc_part_rev, 0.00, 450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('71fa65d1-dc1b-529c-9844-bb686bb2876b', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 4, v_acc_out_tax, 0.00, 126.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d5c6a618-913f-52d7-bf8e-24e5875b891f', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 5, v_acc_cogs, 230.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7aaa438c-f25d-5b17-bd15-dc6bf114573c', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', 6, v_acc_wip, 0.00, 230.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8f7a9baf-6c3b-5e45-98b5-00970f7bac12', v_main_center, 'JE-PAY-MAIN-SEED-0021', '2026-08-15'::date, 'CustomerPayment', '46a20eff-43b0-5804-8665-14df85114bcd', 'Payment MAIN-SEED-0021', 826.00, 826.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7d969a41-6b52-5d16-b433-72eded0c7787', '8f7a9baf-6c3b-5e45-98b5-00970f7bac12', 1, v_acc_cash, 826.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3170c1e4-eb1e-5f7b-a752-dc4c1d93a4c2', '8f7a9baf-6c3b-5e45-98b5-00970f7bac12', 2, v_acc_ar, 0.00, 826.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', 'cac47380-f016-5fad-bca4-01f448305d41', v_main_center, 'MAIN-SEED-0021', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 700.00, 0.00, 700.00,
        63.00, 63.00, 0.00, 126.00, 826.00, 0.00, 826.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd1d4bdd9-b970-5073-85cc-a7b97ca93684', '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '87c8fbc7-567e-5366-9e41-17a9c776c448', '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', 'Part', 'Wet Weather Ceramic Chain Lube 120ml', '2710', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        '95293448-aa67-53bc-9d84-6bb4a162197d', NULL, '824a05e3-5c4e-5c98-954b-42997444384a',
        'cadcf341-a5d8-5736-9d50-6e29ebe7df4c', 230.0000, 230.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '71ad8b1b-0044-5d2b-b9bb-69f079a776d5', '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', '87c8fbc7-567e-5366-9e41-17a9c776c448', '54b01542-c3cd-553b-91eb-305a79890812', 1, 230.0000, 230.00, 'Known', '6d0114db-6b2f-562c-92cc-402f2c1aa3ee', '2026-08-15T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-15T14:15:00+05:30'::timestamptz
    WHERE Id = '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '46a20eff-43b0-5804-8665-14df85114bcd', '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f', 'Cash', 'TXN-MAIN-SEED-0021', 826.00, 'Completed', '2026-08-15T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '8f7a9baf-6c3b-5e45-98b5-00970f7bac12', '2026-08-15T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 826.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '5e1ab2f4-96c7-5a4f-b3e5-7a72b57c2a6f' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0e2c358a-d3be-536d-8647-1005465ce433', v_main_center, 'JE-INV-MAIN-SEED-0022', '2026-09-16'::date, 'InvoiceIssue', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'Invoice MAIN-SEED-0022', 1543.60, 1543.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f053fdd7-0c41-5f04-a636-b2f2c2b385e4', '0e2c358a-d3be-536d-8647-1005465ce433', 1, v_acc_ar, 1203.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cd8ca2f-e7b7-58ea-a3a7-1eeecfed7c1c', '0e2c358a-d3be-536d-8647-1005465ce433', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5d2954d2-99c1-5a5d-b8bd-b6acb52f10cf', '0e2c358a-d3be-536d-8647-1005465ce433', 3, v_acc_part_rev, 0.00, 620.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e90f4145-1563-5b8f-9185-a0f4dd5e3832', '0e2c358a-d3be-536d-8647-1005465ce433', 4, v_acc_out_tax, 0.00, 183.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('79b5e3e3-1f3d-5bad-90f1-dc77a9ce80d3', '0e2c358a-d3be-536d-8647-1005465ce433', 5, v_acc_cogs, 340.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e93e546f-1b9b-5476-91df-c759bb97fc82', '0e2c358a-d3be-536d-8647-1005465ce433', 6, v_acc_wip, 0.00, 340.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b5993521-21a7-5481-984d-bf7bb60dca8d', v_main_center, 'JE-PAY-MAIN-SEED-0022', '2026-09-16'::date, 'CustomerPayment', 'd43830f0-208a-5601-a508-06c305cd42b6', 'Payment MAIN-SEED-0022', 1203.60, 1203.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b5f5fa3d-eb9d-53be-9953-d5d79f0c1d34', 'b5993521-21a7-5481-984d-bf7bb60dca8d', 1, v_acc_upi, 1203.60, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('757cc841-c80c-54cf-9f81-9f44434089a9', 'b5993521-21a7-5481-984d-bf7bb60dca8d', 2, v_acc_ar, 0.00, 1203.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', '63538219-01f4-5e03-b29d-7d259807c830', v_main_center, 'MAIN-SEED-0022', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1020.00, 0.00, 1020.00,
        91.80, 91.80, 0.00, 183.60, 1203.60, 0.00, 1203.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '0e2c358a-d3be-536d-8647-1005465ce433', '0e2c358a-d3be-536d-8647-1005465ce433',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '651dc2fd-ba8e-5de3-bc4d-fb6b8d0e7812', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'Service', 'Pedal & Cleat Servicing', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6c0e2d18-cd2a-5fe4-85e9-fb1dd7c4ecb5', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'a506f163-cef9-52e2-8982-8eee2eef6607', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'Part', 'Tubeless Tyre Sealant 250ml', '3824', 1, 620.00, 0.00, 620.00,
        18.00, 55.80, 55.80, 0.00, 731.60,
        '282a52e2-2d32-5886-bd83-06cb00cb701d', NULL, '3c35e541-ef24-58ab-9734-dd798fb27d88',
        '0b2351d5-0c36-5928-94df-3c72f6148a7d', 340.0000, 340.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'cd31ea89-3e51-5bdb-a899-808e83825f01', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'a506f163-cef9-52e2-8982-8eee2eef6607', '0123ed37-aa24-5a8c-9219-876d6b6ee19b', 1, 340.0000, 340.00, 'Known', '0e2c358a-d3be-536d-8647-1005465ce433', '2026-09-16T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-16T15:15:00+05:30'::timestamptz
    WHERE Id = '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd43830f0-208a-5601-a508-06c305cd42b6', '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1', 'UPI', 'TXN-MAIN-SEED-0022', 1203.60, 'Completed', '2026-09-16T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b5993521-21a7-5481-984d-bf7bb60dca8d', '2026-09-16T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1203.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '1e2d1aae-0d8d-550d-b3d5-d1003ced03c1' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7ce20eb4-8585-5d0a-b494-3c108203fc81', v_main_center, 'JE-INV-MAIN-SEED-0023', '2026-10-18'::date, 'InvoiceIssue', '1f959ca7-399a-5ed0-9343-55cff4935bcd', 'Invoice MAIN-SEED-0023', 6195.22, 6195.22, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f566b6e-a97b-5378-b6a2-b97fc1e97560', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 1, v_acc_ar, 4104.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('45b602cd-5b55-5566-9dd4-6cfd4e1f02cc', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 2, v_acc_svc_rev, 0.00, 299.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('27ee3717-9d1a-505c-ad05-9204883fc8c6', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 3, v_acc_part_rev, 0.00, 3350.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('791e4bf7-c1d0-5a92-a45f-754b3fa396d2', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 4, v_acc_out_tax, 0.00, 455.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('17ab26f3-e28c-57d2-889a-5ec3bfb586f8', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 5, v_acc_cogs, 2090.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7cba6e70-55a4-505e-ac37-5a3de8fcd884', '7ce20eb4-8585-5d0a-b494-3c108203fc81', 6, v_acc_wip, 0.00, 2090.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5d630749-bf15-5730-a67a-bbf5ab27eec1', v_main_center, 'JE-PAY-MAIN-SEED-0023', '2026-10-18'::date, 'CustomerPayment', '0d253d47-961a-5756-b16c-b52b240f1ec6', 'Payment MAIN-SEED-0023', 4104.82, 4104.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3a343815-393f-5664-8c28-52e863fe0262', '5d630749-bf15-5730-a67a-bbf5ab27eec1', 1, v_acc_cash, 4104.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0c007e48-b2cd-5c92-9127-898d8c1f74e3', '5d630749-bf15-5730-a67a-bbf5ab27eec1', 2, v_acc_ar, 0.00, 4104.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '1f959ca7-399a-5ed0-9343-55cff4935bcd') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '1f959ca7-399a-5ed0-9343-55cff4935bcd', '5cb6c28c-5472-5687-a3b2-bf01a79db757', v_main_center, 'MAIN-SEED-0023', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3649.00, 0.00, 3649.00,
        227.91, 227.91, 0.00, 455.82, 4104.82, 0.00, 4104.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7ce20eb4-8585-5d0a-b494-3c108203fc81', '7ce20eb4-8585-5d0a-b494-3c108203fc81',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bfe6af9c-389d-586f-8f04-0aa08cd484c8', '1f959ca7-399a-5ed0-9343-55cff4935bcd', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '64c9425e-3ed4-5c85-8846-6f561c51f419', '1f959ca7-399a-5ed0-9343-55cff4935bcd', 'Part', '10-Speed Bicycle Chain with Master Link', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', NULL, 'fb4d48db-9813-5379-aac5-d993a728d94e',
        '6fa62488-04a5-5d3f-ba71-45fb901b0a88', 790.4000, 790.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '1199a2cf-e59d-57f4-bf4a-01ee70dd8fc3', '1f959ca7-399a-5ed0-9343-55cff4935bcd', '64c9425e-3ed4-5c85-8846-6f561c51f419', 'd1269497-7080-5c9f-b45d-e1eb20ab1af7', 1, 790.4000, 790.40, 'Known', '7ce20eb4-8585-5d0a-b494-3c108203fc81', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '16f6aac8-ea24-5a13-ad6f-4a6af4113460', '1f959ca7-399a-5ed0-9343-55cff4935bcd', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a',
        '63e16513-c640-5772-bca7-28897e146084', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e3aa07e0-196c-5b64-b508-13e6cad3d9b6', '1f959ca7-399a-5ed0-9343-55cff4935bcd', '16f6aac8-ea24-5a13-ad6f-4a6af4113460', '907c101a-7d58-5ff2-ba58-f1615dcdf4b7', 1, 1300.0000, 1300.00, 'Known', '7ce20eb4-8585-5d0a-b494-3c108203fc81', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-18T16:15:00+05:30'::timestamptz
    WHERE Id = '1f959ca7-399a-5ed0-9343-55cff4935bcd' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '0d253d47-961a-5756-b16c-b52b240f1ec6', '1f959ca7-399a-5ed0-9343-55cff4935bcd', 'Cash', 'TXN-MAIN-SEED-0023', 4104.82, 'Completed', '2026-10-18T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5d630749-bf15-5730-a67a-bbf5ab27eec1', '2026-10-18T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4104.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '1f959ca7-399a-5ed0-9343-55cff4935bcd' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('680d46c6-37e7-5448-b8e5-d6a2f83983a0', v_main_center, 'JE-INV-MAIN-SEED-0024', '2026-11-19'::date, 'InvoiceIssue', '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32', 'Invoice MAIN-SEED-0024', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2440e0ce-e4bd-572c-aeda-53392f8155b0', '680d46c6-37e7-5448-b8e5-d6a2f83983a0', 1, v_acc_ar, 1038.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('852a7f8f-592f-5336-b2b6-d2d5484eefe0', '680d46c6-37e7-5448-b8e5-d6a2f83983a0', 2, v_acc_svc_rev, 0.00, 880.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('96d2b2c5-3623-5bcb-bdc2-eb7080ab07f7', '680d46c6-37e7-5448-b8e5-d6a2f83983a0', 3, v_acc_out_tax, 0.00, 158.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('58412089-a2ed-5939-a21a-d7060cfeee60', v_main_center, 'JE-PAY-MAIN-SEED-0024', '2026-11-19'::date, 'CustomerPayment', 'de21332b-90ff-5331-a529-5e25481a1d20', 'Payment MAIN-SEED-0024', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('23180f15-0985-56a0-9305-15f29546bd75', '58412089-a2ed-5939-a21a-d7060cfeee60', 1, v_acc_upi, 1038.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4fb4da56-9b3c-574b-b3d9-064c8987ee88', '58412089-a2ed-5939-a21a-d7060cfeee60', 2, v_acc_ar, 0.00, 1038.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32', 'ef49dafe-288a-5497-b926-6bafc076e122', v_main_center, 'MAIN-SEED-0024', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 930.00, 50.00, 880.00,
        79.20, 79.20, 0.00, 158.40, 1038.40, 0.00, 1038.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '680d46c6-37e7-5448-b8e5-d6a2f83983a0', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0024',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3a197ef4-4606-539d-b099-2ead6f4f73d2', '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32', 'Service', 'E-Bike Firmware & Sensor Check', '998729', 1, 650.00, 50.00, 600.00,
        18.00, 54.00, 54.00, 0.00, 708.00,
        NULL, 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3c5c0398-910c-5af9-9f61-19ae0f0756d6', '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-19T17:15:00+05:30'::timestamptz
    WHERE Id = '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'de21332b-90ff-5331-a529-5e25481a1d20', '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32', 'UPI', 'TXN-MAIN-SEED-0024', 1038.40, 'Completed', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '58412089-a2ed-5939-a21a-d7060cfeee60', '2026-11-19T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1038.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0fb0caba-383c-5f11-8cd0-c55c7ebb1f32' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', v_main_center, 'JE-INV-MAIN-SEED-0025', '2026-07-10'::date, 'InvoiceIssue', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Invoice MAIN-SEED-0025', 2020.12, 2020.12, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('59359893-1df5-556f-9ac0-e4a6cdc9f8e4', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 1, v_acc_ar, 1600.22, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ee42388a-12a8-5770-99f9-9b8aa69aa0c7', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 2, v_acc_svc_rev, 0.00, 669.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4e65137b-1cef-5bfb-8b8d-c42bb6aa017c', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 3, v_acc_part_rev, 0.00, 710.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7dfc273b-143b-5de0-9864-afc0cc84b5de', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 4, v_acc_out_tax, 0.00, 221.22, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36366b21-7f0c-544e-80be-47736804509b', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 5, v_acc_cogs, 419.90, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a7a34a97-b01b-5fce-89bc-7fb5c57bd218', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', 6, v_acc_wip, 0.00, 419.90, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('994ecf2c-5379-5743-af99-e18724e51c32', v_main_center, 'JE-PAY-MAIN-SEED-0025', '2026-07-10'::date, 'CustomerPayment', 'ba28b611-8058-5a02-b341-4e10c3761c64', 'Payment MAIN-SEED-0025', 1600.22, 1600.22, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e437fdd0-ee58-591a-aa15-fdb776f423e1', '994ecf2c-5379-5743-af99-e18724e51c32', 1, v_acc_cash, 1600.22, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f12aac6-04e6-55ab-9db5-e14ab4217378', '994ecf2c-5379-5743-af99-e18724e51c32', 2, v_acc_ar, 0.00, 1600.22, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', v_main_center, 'MAIN-SEED-0025', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1379.00, 0.00, 1379.00,
        110.61, 110.61, 0.00, 221.22, 1600.22, 0.00, 1600.22,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '483b8851-c09c-5990-bea7-4239b4cbdff0', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Service', 'Basic Tune-Up', '998729', 1, 349.00, 0.00, 349.00,
        18.00, 31.41, 31.41, 0.00, 411.82,
        NULL, 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '942916ff-5d11-5761-9d51-2f79efef3d0a', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c340a3a6-68fd-5d77-b4e9-9a87f2fe4180', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Part', 'Road Caliper Cartridge Pads (Pair)', '8714', 1, 450.00, 0.00, 450.00,
        12.00, 27.00, 27.00, 0.00, 504.00,
        '8caa126d-744d-543b-9d02-ad4e98cb7911', NULL, '4f23faa8-b72e-5225-8d95-2630719f4176',
        'f00817e3-65b2-5cd9-9d0d-bab0281f997c', 262.2720, 262.27,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '00da5ea9-8645-5b6c-b2ff-177a738765a8', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'c340a3a6-68fd-5d77-b4e9-9a87f2fe4180', 'bf089707-9e81-59b8-bc4e-9e835cec9177', 1, 262.2720, 262.27, 'Known', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', '2026-07-10T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6b56c554-0101-5d21-a330-5dcf12053442', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Part', 'Inner Tube 26x1.95-2.125 Schrader', '4013', 1, 260.00, 0.00, 260.00,
        18.00, 23.40, 23.40, 0.00, 306.80,
        '72b874cd-b074-5bf9-849d-4514244df569', NULL, 'beea886c-d444-5b23-976e-7c13ab10f2db',
        '08e55881-242d-5b6e-8349-3e990fde2344', 157.6263, 157.63,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3b822e8e-69c1-5ec7-b9cb-5167b8b2cbc3', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', '6b56c554-0101-5d21-a330-5dcf12053442', '2e4b799c-d82d-5bfb-91fc-b2cd29fc995f', 1, 157.6263, 157.63, 'Known', '76ac5ecc-3e8b-57a8-a1e5-fd119dc61bd6', '2026-07-10T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-10T13:15:00+05:30'::timestamptz
    WHERE Id = 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'ba28b611-8058-5a02-b341-4e10c3761c64', 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa', 'Cash', 'TXN-MAIN-SEED-0025', 1600.22, 'Completed', '2026-07-10T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '994ecf2c-5379-5743-af99-e18724e51c32', '2026-07-10T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1600.22, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'bfc6078e-6c37-51c9-8a41-c5e76c4915fa' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3f54f491-d0b6-573f-9f6a-1b0474e014a2', v_main_center, 'JE-INV-MAIN-SEED-0026', '2026-08-11'::date, 'InvoiceIssue', 'feb3d11b-32f1-5772-9478-3bd74f45df48', 'Invoice MAIN-SEED-0026', 937.82, 937.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d756c24a-c330-5d81-8772-378bfc139cb6', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 1, v_acc_ar, 849.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f74649e-911b-52b4-84a6-afd966f7f776', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 2, v_acc_svc_rev, 0.00, 549.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c6759b2-0ca1-5abf-b15d-ec220b8fe9fb', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 3, v_acc_part_rev, 0.00, 180.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f1c9bdaf-8e89-5be6-b72b-7cd2f61e3fe9', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 4, v_acc_out_tax, 0.00, 120.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e5722872-e530-5c4e-b81a-a2110680c39a', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 5, v_acc_cogs, 88.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('74fd94c8-2673-5c1f-806e-01956afb5661', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', 6, v_acc_wip, 0.00, 88.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1ba13a9c-8cbd-53e6-981b-8bb8d9056534', v_main_center, 'JE-PAY-MAIN-SEED-0026', '2026-08-11'::date, 'CustomerPayment', 'e61b0478-d968-529a-b2a0-309fd9998ed8', 'Payment MAIN-SEED-0026', 849.42, 849.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f35538c9-9e6e-51f1-b524-71548af111cd', '1ba13a9c-8cbd-53e6-981b-8bb8d9056534', 1, v_acc_upi, 849.42, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14be7c5a-6aaa-56ed-9f05-c06c5270d7b0', '1ba13a9c-8cbd-53e6-981b-8bb8d9056534', 2, v_acc_ar, 0.00, 849.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'feb3d11b-32f1-5772-9478-3bd74f45df48') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'feb3d11b-32f1-5772-9478-3bd74f45df48', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', v_main_center, 'MAIN-SEED-0026', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 729.00, 0.00, 729.00,
        60.21, 60.21, 0.00, 120.42, 849.42, 0.00, 849.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '3f54f491-d0b6-573f-9f6a-1b0474e014a2', '3f54f491-d0b6-573f-9f6a-1b0474e014a2',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c3b3219f-0c99-5820-b095-4b500e8fe3a0', 'feb3d11b-32f1-5772-9478-3bd74f45df48', 'Service', 'General Bicycle Service', '998729', 1, 549.00, 0.00, 549.00,
        18.00, 49.41, 49.41, 0.00, 647.82,
        NULL, '97045b1d-ff9f-58ec-b273-4c8aa549828d', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9a4a4966-2693-5327-8333-12db50c28815', 'feb3d11b-32f1-5772-9478-3bd74f45df48', 'Part', 'Brake Outer Housing (2m Roll)', '8714', 1, 180.00, 0.00, 180.00,
        12.00, 10.80, 10.80, 0.00, 201.60,
        '6f87c3a3-0b24-5f64-9a94-b376278a53ed', NULL, '7b675c2f-93fb-5ff4-a945-e25592cac59f',
        '6d9f40cc-cdc2-5e07-9bea-6808a04f9d43', 88.4000, 88.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'a92ecb80-10a0-578e-aeec-4e2118cfa974', 'feb3d11b-32f1-5772-9478-3bd74f45df48', '9a4a4966-2693-5327-8333-12db50c28815', 'c0a7dbc7-ce39-5fdd-912b-b7a7676d9a14', 1, 88.4000, 88.40, 'Known', '3f54f491-d0b6-573f-9f6a-1b0474e014a2', '2026-08-11T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-11T14:15:00+05:30'::timestamptz
    WHERE Id = 'feb3d11b-32f1-5772-9478-3bd74f45df48' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e61b0478-d968-529a-b2a0-309fd9998ed8', 'feb3d11b-32f1-5772-9478-3bd74f45df48', 'UPI', 'TXN-MAIN-SEED-0026', 849.42, 'Completed', '2026-08-11T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '1ba13a9c-8cbd-53e6-981b-8bb8d9056534', '2026-08-11T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 849.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'feb3d11b-32f1-5772-9478-3bd74f45df48' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4e081121-0cb1-5ad5-9163-8c980a4dc1fb', v_main_center, 'JE-INV-MAIN-SEED-0027', '2026-09-12'::date, 'InvoiceIssue', '90889cbd-c8a7-57a7-8ec7-7c7dfa700201', 'Invoice MAIN-SEED-0027', 553.42, 553.42, 'Posted', 'be465642-17c7-5ab1-97a0-9edace362435', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ae3bf0a-0943-559f-ac3b-37af089ab997', '4e081121-0cb1-5ad5-9163-8c980a4dc1fb', 1, v_acc_ar, 553.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d62a87c0-c2a1-54f7-b503-ed434d3d8756', '4e081121-0cb1-5ad5-9163-8c980a4dc1fb', 2, v_acc_svc_rev, 0.00, 469.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0cfb05e2-1bdf-5bc3-89e2-0aff4037a538', '4e081121-0cb1-5ad5-9163-8c980a4dc1fb', 3, v_acc_out_tax, 0.00, 84.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('76d88d37-919a-57d7-86b2-3f12ca6d0db8', v_main_center, 'JE-PAY-MAIN-SEED-0027', '2026-09-12'::date, 'CustomerPayment', '65775713-de83-56fc-9376-013bc3ce27ca', 'Payment MAIN-SEED-0027', 553.42, 553.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('406e3aef-0dc6-5651-b6bd-e9688e525878', '76d88d37-919a-57d7-86b2-3f12ca6d0db8', 1, v_acc_cash, 553.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36249817-3989-59b2-856c-55feab673cb4', '76d88d37-919a-57d7-86b2-3f12ca6d0db8', 2, v_acc_ar, 0.00, 553.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '90889cbd-c8a7-57a7-8ec7-7c7dfa700201') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '90889cbd-c8a7-57a7-8ec7-7c7dfa700201', 'a551fc71-eef8-57cb-b831-9622815c6708', v_main_center, 'MAIN-SEED-0027', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 469.00, 0.00, 469.00,
        42.21, 42.21, 0.00, 84.42, 553.42, 0.00, 553.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '4e081121-0cb1-5ad5-9163-8c980a4dc1fb', NULL,
        FALSE, 'be465642-17c7-5ab1-97a0-9edace362435', '2026-09-12T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '46f05af6-fef3-5dfc-aa7f-9537477e86ce', '90889cbd-c8a7-57a7-8ec7-7c7dfa700201', 'Service', 'Mechanical Brake Adjustment', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '4a101f91-beee-5d84-9646-12b6d2fa398c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '52cff51f-0ca9-5457-afdc-d01abba1abad', '90889cbd-c8a7-57a7-8ec7-7c7dfa700201', 'Service', 'Chain Cleaning & Lubrication', '998729', 1, 249.00, 0.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-12T15:15:00+05:30'::timestamptz
    WHERE Id = '90889cbd-c8a7-57a7-8ec7-7c7dfa700201' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '65775713-de83-56fc-9376-013bc3ce27ca', '90889cbd-c8a7-57a7-8ec7-7c7dfa700201', 'Cash', 'TXN-MAIN-SEED-0027', 553.42, 'Completed', '2026-09-12T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '76d88d37-919a-57d7-86b2-3f12ca6d0db8', '2026-09-12T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 553.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '90889cbd-c8a7-57a7-8ec7-7c7dfa700201' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d1538cc3-8c5a-50cd-adf2-d10b7c91551a', v_main_center, 'JE-INV-MAIN-SEED-0028', '2026-10-14'::date, 'InvoiceIssue', '4a900983-8e67-57b2-b457-a209cbecde8d', 'Invoice MAIN-SEED-0028', 6473.53, 6473.53, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6944d47c-f96a-5b7c-b947-6d79989dcf80', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 1, v_acc_ar, 4279.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('751dfb56-5306-5eb5-a063-d842f13f4ee9', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 2, v_acc_svc_rev, 0.00, 180.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ea87f5f-a1a0-52be-bc99-26d4965cc963', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 3, v_acc_part_rev, 0.00, 3500.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('10eee362-4b1d-50b5-baa8-2a46d49b1539', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 4, v_acc_out_tax, 0.00, 599.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('babebd55-4ff8-5515-8682-19eb4991f176', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 5, v_acc_cogs, 2194.13, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d8b5b8af-dd10-5b30-ab40-e14ad1934d4a', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 6, v_acc_wip, 0.00, 2194.13, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2ad98be2-9b00-577a-ab4e-443a46dd9c40', v_main_center, 'JE-PAY-MAIN-SEED-0028', '2026-10-14'::date, 'CustomerPayment', '3b43c76f-2644-5b3d-b3ee-44601f5a2149', 'Payment MAIN-SEED-0028', 4279.40, 4279.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3632c4b-8569-5582-93e2-7591b4d42c37', '2ad98be2-9b00-577a-ab4e-443a46dd9c40', 1, v_acc_upi, 4279.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b91db1cb-a1d4-5596-b710-06118bc83f5d', '2ad98be2-9b00-577a-ab4e-443a46dd9c40', 2, v_acc_ar, 0.00, 4279.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '4a900983-8e67-57b2-b457-a209cbecde8d') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '4a900983-8e67-57b2-b457-a209cbecde8d', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', v_main_center, 'MAIN-SEED-0028', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3680.00, 0.00, 3680.00,
        299.70, 299.70, 0.00, 599.40, 4279.40, 0.00, 4279.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ac8e999f-153f-5e70-83e2-9bb2c967b6c0', '4a900983-8e67-57b2-b457-a209cbecde8d', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1e7ab4e3-58be-56d6-8d25-eae998020191', '4a900983-8e67-57b2-b457-a209cbecde8d', 'Part', 'MTB Trail Tyre 29x2.25 Folding', '4011', 1, 2450.00, 0.00, 2450.00,
        18.00, 220.50, 220.50, 0.00, 2891.00,
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', NULL, 'd448a31d-cf8c-5656-9ccb-71e952fe62aa',
        'df32553a-d087-5722-9abf-dacb1eaad350', 1504.3750, 1504.38,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e1edb97e-7a83-54ca-858c-b5f8996b39e8', '4a900983-8e67-57b2-b457-a209cbecde8d', '1e7ab4e3-58be-56d6-8d25-eae998020191', '31b674d3-af67-56d6-ae89-8c8fc87f4ade', 1, 1504.3750, 1504.38, 'Known', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'fc8013eb-bf05-5cc6-80f2-8f3d6aa70b4c', '4a900983-8e67-57b2-b457-a209cbecde8d', 'Part', '3x9 Front Derailleur Top-Swing', '8714', 1, 1050.00, 0.00, 1050.00,
        12.00, 63.00, 63.00, 0.00, 1176.00,
        '35e193a9-67bd-5144-b0dd-cb67f56965c9', NULL, '1f903b4d-fa6e-5c43-a496-a36c3887ae22',
        'c818b08d-3846-55fd-ba53-be732b3e55a1', 689.7500, 689.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'c8b79251-10b1-5903-a788-0afab7cea037', '4a900983-8e67-57b2-b457-a209cbecde8d', 'fc8013eb-bf05-5cc6-80f2-8f3d6aa70b4c', '79a89034-324c-5b53-9bdd-04163fc6190e', 1, 689.7500, 689.75, 'Known', 'd1538cc3-8c5a-50cd-adf2-d10b7c91551a', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-14T16:15:00+05:30'::timestamptz
    WHERE Id = '4a900983-8e67-57b2-b457-a209cbecde8d' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '3b43c76f-2644-5b3d-b3ee-44601f5a2149', '4a900983-8e67-57b2-b457-a209cbecde8d', 'UPI', 'TXN-MAIN-SEED-0028', 4279.40, 'Completed', '2026-10-14T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2ad98be2-9b00-577a-ab4e-443a46dd9c40', '2026-10-14T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4279.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '4a900983-8e67-57b2-b457-a209cbecde8d' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3ce878e1-5709-5986-b67b-f37977ddc5d8', v_main_center, 'JE-INV-MAIN-SEED-0029', '2026-12-17'::date, 'InvoiceIssue', '344a6446-3e3d-5750-a1d5-6f5b21312623', 'Invoice MAIN-SEED-0029', 685.00, 685.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c053b6dc-a4c4-5243-ade2-91a05bc89735', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 1, v_acc_ar, 590.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b8792bd4-adeb-5810-ba25-249ef98eb1f6', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 2, v_acc_svc_rev, 0.00, 280.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cc169379-753f-5cff-b203-17980b0bf66e', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 3, v_acc_part_rev, 0.00, 220.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f10c1c9a-5426-5554-93cc-06bce5ea1eb1', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 4, v_acc_out_tax, 0.00, 90.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36dd699b-9cc7-578b-80d8-090a4ab274e2', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 5, v_acc_cogs, 95.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eda42c67-1749-5c9a-b6f8-bb9750d3aaa2', '3ce878e1-5709-5986-b67b-f37977ddc5d8', 6, v_acc_wip, 0.00, 95.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('dc411c71-6e02-5ac6-b8d3-d5ba760ea846', v_main_center, 'JE-PAY-MAIN-SEED-0029', '2026-12-17'::date, 'CustomerPayment', '56b9d41c-f9e2-5d21-953d-dadff59ff722', 'Payment MAIN-SEED-0029', 590.00, 590.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cabc45f2-68e1-5f14-845c-06119a1e624b', 'dc411c71-6e02-5ac6-b8d3-d5ba760ea846', 1, v_acc_cash, 590.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ef6eaf26-5dc1-5efd-8f08-d26218daaab7', 'dc411c71-6e02-5ac6-b8d3-d5ba760ea846', 2, v_acc_ar, 0.00, 590.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '344a6446-3e3d-5750-a1d5-6f5b21312623') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '344a6446-3e3d-5750-a1d5-6f5b21312623', 'a30699c9-3043-5c27-bdab-96ee01d7e771', v_main_center, 'MAIN-SEED-0029', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 500.00, 0.00, 500.00,
        45.00, 45.00, 0.00, 90.00, 590.00, 0.00, 590.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '3ce878e1-5709-5986-b67b-f37977ddc5d8', '3ce878e1-5709-5986-b67b-f37977ddc5d8',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4d4daa3f-5b84-5477-bec9-39ca585728e1', '344a6446-3e3d-5750-a1d5-6f5b21312623', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2fb2e4c9-42d7-5572-b337-c82ecdd9b020', '344a6446-3e3d-5750-a1d5-6f5b21312623', 'Part', 'Sealed Cartridge Hub Bearing 6000-2RS', '8482', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        'ac13cda2-ade5-5591-bac4-7e80c79e4252', NULL, 'd9c23645-84dd-5769-997a-57a7281003e0',
        '63855f59-403d-5ef9-b751-38e80c05c86a', 95.0000, 95.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b5a7f211-8424-58a0-96e7-1793642a41e5', '344a6446-3e3d-5750-a1d5-6f5b21312623', '2fb2e4c9-42d7-5572-b337-c82ecdd9b020', 'b138ac39-7434-509a-a8ea-185dac14a142', 1, 95.0000, 95.00, 'Known', '3ce878e1-5709-5986-b67b-f37977ddc5d8', '2026-12-17T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-17T18:15:00+05:30'::timestamptz
    WHERE Id = '344a6446-3e3d-5750-a1d5-6f5b21312623' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '56b9d41c-f9e2-5d21-953d-dadff59ff722', '344a6446-3e3d-5750-a1d5-6f5b21312623', 'Cash', 'TXN-MAIN-SEED-0029', 590.00, 'Completed', '2026-12-17T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'dc411c71-6e02-5ac6-b8d3-d5ba760ea846', '2026-12-17T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 590.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '344a6446-3e3d-5750-a1d5-6f5b21312623' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7d752487-7a07-5717-aa37-9fe3f51e7590', v_main_center, 'JE-INV-MAIN-SEED-0030', '2026-07-11'::date, 'InvoiceIssue', 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb', 'Invoice MAIN-SEED-0030', 824.82, 824.82, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a7bb0364-5cac-57c6-b23a-a8537bbebb3e', '7d752487-7a07-5717-aa37-9fe3f51e7590', 1, v_acc_ar, 824.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('25e0e414-768b-538f-b04d-923773492793', '7d752487-7a07-5717-aa37-9fe3f51e7590', 2, v_acc_svc_rev, 0.00, 699.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e57c65df-4c7a-501d-b019-1378d467460d', '7d752487-7a07-5717-aa37-9fe3f51e7590', 3, v_acc_out_tax, 0.00, 125.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e5676d90-f445-5650-ad7b-2dba7ec8cafa', v_main_center, 'JE-PAY-MAIN-SEED-0030', '2026-07-11'::date, 'CustomerPayment', 'c934fb8f-40da-525f-8275-826b98e9dce4', 'Payment MAIN-SEED-0030', 824.82, 824.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0310f0dd-2e5b-5415-9642-e334c680adbc', 'e5676d90-f445-5650-ad7b-2dba7ec8cafa', 1, v_acc_upi, 824.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b6bf8a71-7157-5562-a5cb-6595ff0a47a5', 'e5676d90-f445-5650-ad7b-2dba7ec8cafa', 2, v_acc_ar, 0.00, 824.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ecbfbded-b187-5c16-aa66-95ff0bd69bbb', '4b978519-590e-5560-88ca-01a0a1b45b82', v_main_center, 'MAIN-SEED-0030', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 749.00, 50.00, 699.00,
        62.91, 62.91, 0.00, 125.82, 824.82, 0.00, 824.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7d752487-7a07-5717-aa37-9fe3f51e7590', NULL,
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0030',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd85f26b6-501f-59f0-a5bb-9688404cbc27', 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb', 'Service', 'Gear Tuning & Derailleur Indexing', '998729', 1, 299.00, 50.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '666bce5c-c4c2-5814-abae-bc46ac134ecd', 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-11T13:15:00+05:30'::timestamptz
    WHERE Id = 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c934fb8f-40da-525f-8275-826b98e9dce4', 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb', 'UPI', 'TXN-MAIN-SEED-0030', 824.82, 'Completed', '2026-07-11T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'e5676d90-f445-5650-ad7b-2dba7ec8cafa', '2026-07-11T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 824.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ecbfbded-b187-5c16-aa66-95ff0bd69bbb' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c51ac3af-c206-5c54-91d8-2745fad5fcfa', v_main_center, 'JE-INV-MAIN-SEED-0031', '2026-08-12'::date, 'InvoiceIssue', 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', 'Invoice MAIN-SEED-0031', 1166.40, 1166.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e5922859-261d-596f-9cde-3a51ae749048', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 1, v_acc_ar, 926.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d592a538-7347-59e3-b3f8-17a2a8b6fb2a', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 2, v_acc_svc_rev, 0.00, 320.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('131715eb-2278-5402-8c84-cbebe10eb7c3', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 3, v_acc_part_rev, 0.00, 490.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36f3b62a-3e1b-5c78-8671-08293fec3ad4', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 4, v_acc_out_tax, 0.00, 116.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c9b642e6-1204-5daf-a579-7ca1fa91dabb', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 5, v_acc_cogs, 240.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b43a472-9aeb-55a5-891a-83f19562c5c3', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 6, v_acc_wip, 0.00, 240.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4bd2404b-52b0-56c2-ac07-5f83670ce498', v_main_center, 'JE-PAY-MAIN-SEED-0031', '2026-08-12'::date, 'CustomerPayment', '5670df1f-92b8-525d-ba9a-6e86fac2e925', 'Payment MAIN-SEED-0031', 926.40, 926.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8f7d625c-522b-5d3a-98d7-a2dace222f21', '4bd2404b-52b0-56c2-ac07-5f83670ce498', 1, v_acc_cash, 926.40, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f8d312f-8452-506e-8a35-01f59e478931', '4bd2404b-52b0-56c2-ac07-5f83670ce498', 2, v_acc_ar, 0.00, 926.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', '8547e117-92b5-5b19-8ad4-1e043cc94017', v_main_center, 'MAIN-SEED-0031', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 810.00, 0.00, 810.00,
        58.20, 58.20, 0.00, 116.40, 926.40, 0.00, 926.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c2d61e46-d7c8-5f28-9f21-c651215f0134', 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9f0ee764-e9f7-5209-a625-97f21d09beba', 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', 'Part', 'Lock-On MTB Handlebar Grips', '8714', 1, 490.00, 0.00, 490.00,
        12.00, 29.40, 29.40, 0.00, 548.80,
        'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', NULL, '75da2d52-b602-5d8e-85af-993bd06c0cc9',
        'dfb31397-7c0c-5ba4-80c7-ff767d3415bc', 240.0000, 240.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'c0dcf69a-6caa-56ea-b3bd-849aaad797fa', 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', '9f0ee764-e9f7-5209-a625-97f21d09beba', '92958a5c-2f1c-54a1-9864-a1b0d8f65252', 1, 240.0000, 240.00, 'Known', 'c51ac3af-c206-5c54-91d8-2745fad5fcfa', '2026-08-12T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-12T14:15:00+05:30'::timestamptz
    WHERE Id = 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5670df1f-92b8-525d-ba9a-6e86fac2e925', 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7', 'Cash', 'TXN-MAIN-SEED-0031', 926.40, 'Completed', '2026-08-12T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4bd2404b-52b0-56c2-ac07-5f83670ce498', '2026-08-12T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 926.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd8d6b36e-4545-51e0-9cd4-ff9a574348e7' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a2d31d16-ce19-5f3e-b849-868dd202b461', v_main_center, 'JE-INV-MAIN-SEED-0032', '2026-09-13'::date, 'InvoiceIssue', '0d410460-600a-5b12-bab4-f56a33fa7704', 'Invoice MAIN-SEED-0032', 3005.00, 3005.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('60f94939-fa43-53d5-93c5-92b5b8c52c2e', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 1, v_acc_ar, 2285.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cce2e720-8f81-560a-8ca5-c7e479fbb1d0', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6cb7f439-1a50-5b1b-91f4-e25c339fadd5', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 3, v_acc_part_rev, 0.00, 1250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d005d520-21f1-5ac2-a4a4-b0a239c38e84', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 4, v_acc_out_tax, 0.00, 285.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('07a4d43b-7893-5cc5-bd5a-a2a34c5a2faf', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 5, v_acc_cogs, 720.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f99f8513-ee10-54e5-9ae3-03c720797598', 'a2d31d16-ce19-5f3e-b849-868dd202b461', 6, v_acc_wip, 0.00, 720.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('aa64af55-01d6-5693-8987-ffcdae2ad648', v_main_center, 'JE-PAY-MAIN-SEED-0032', '2026-09-13'::date, 'CustomerPayment', '2670df1c-5146-578d-bc18-3d22a17663be', 'Payment MAIN-SEED-0032', 2285.00, 2285.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cca0a1b3-b886-5dc7-a0e5-473a70790b11', 'aa64af55-01d6-5693-8987-ffcdae2ad648', 1, v_acc_upi, 2285.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('52cd9d65-f70c-58b4-a4ff-6ea16f0f8b3f', 'aa64af55-01d6-5693-8987-ffcdae2ad648', 2, v_acc_ar, 0.00, 2285.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0d410460-600a-5b12-bab4-f56a33fa7704') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0d410460-600a-5b12-bab4-f56a33fa7704', '50f123d4-7be7-5351-983a-ab6dd7033500', v_main_center, 'MAIN-SEED-0032', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2000.00, 0.00, 2000.00,
        142.50, 142.50, 0.00, 285.00, 2285.00, 0.00, 2285.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a2d31d16-ce19-5f3e-b849-868dd202b461', 'a2d31d16-ce19-5f3e-b849-868dd202b461',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '99e2648f-f90d-53f6-a459-8a9fa7128405', '0d410460-600a-5b12-bab4-f56a33fa7704', 'Service', 'Gear Cable & Housing Replacement', '998729', 1, 300.00, 0.00, 300.00,
        18.00, 27.00, 27.00, 0.00, 354.00,
        NULL, 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '93f7d70e-e019-5d3b-a46b-d31a545e2e02', '0d410460-600a-5b12-bab4-f56a33fa7704', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3661320c-35da-5ea9-b453-d6e1e4bc246f', '0d410460-600a-5b12-bab4-f56a33fa7704', 'Part', '180mm Centerlock Brake Rotor', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', NULL, '364796d2-41e6-54be-a4b3-e711d8f59c33',
        'cb4417b0-ddd3-593d-8f7c-5e4d51c0c743', 720.0000, 720.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b39a7505-945f-5df6-8514-017acf9fac09', '0d410460-600a-5b12-bab4-f56a33fa7704', '3661320c-35da-5ea9-b453-d6e1e4bc246f', 'bf256c22-86a1-59af-88df-7be7b74d4079', 1, 720.0000, 720.00, 'Known', 'a2d31d16-ce19-5f3e-b849-868dd202b461', '2026-09-13T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-13T15:15:00+05:30'::timestamptz
    WHERE Id = '0d410460-600a-5b12-bab4-f56a33fa7704' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '2670df1c-5146-578d-bc18-3d22a17663be', '0d410460-600a-5b12-bab4-f56a33fa7704', 'UPI', 'TXN-MAIN-SEED-0032', 2285.00, 'Completed', '2026-09-13T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'aa64af55-01d6-5693-8987-ffcdae2ad648', '2026-09-13T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2285.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0d410460-600a-5b12-bab4-f56a33fa7704' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5d810631-02f7-5d93-a34b-7eda74b73c0f', v_main_center, 'JE-INV-MAIN-SEED-0033', '2026-11-16'::date, 'InvoiceIssue', '9f850286-2ec1-501b-8473-ab4123913db8', 'Invoice MAIN-SEED-0033', 883.82, 883.82, 'Posted', 'be465642-17c7-5ab1-97a0-9edace362435', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bb58b379-541e-596f-b398-81369efc3602', '5d810631-02f7-5d93-a34b-7eda74b73c0f', 1, v_acc_ar, 883.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3e62d8c-b512-5313-a68c-8160e075df87', '5d810631-02f7-5d93-a34b-7eda74b73c0f', 2, v_acc_svc_rev, 0.00, 749.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9fad34f1-3325-5e0e-a325-0f3813e94d13', '5d810631-02f7-5d93-a34b-7eda74b73c0f', 3, v_acc_out_tax, 0.00, 134.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5774890a-518c-55a3-903a-c6f6f8fe05f0', v_main_center, 'JE-PAY-MAIN-SEED-0033', '2026-11-16'::date, 'CustomerPayment', 'ef868efd-b6d0-57e3-ae67-3bcb693f163b', 'Payment MAIN-SEED-0033', 883.82, 883.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('66328c11-cc41-54a1-830e-39f47cdd8774', '5774890a-518c-55a3-903a-c6f6f8fe05f0', 1, v_acc_cash, 883.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3eefbef2-46fd-5893-a80b-32952fba15b4', '5774890a-518c-55a3-903a-c6f6f8fe05f0', 2, v_acc_ar, 0.00, 883.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '9f850286-2ec1-501b-8473-ab4123913db8') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '9f850286-2ec1-501b-8473-ab4123913db8', '5695fbc7-2388-575e-aca8-781b547ec4db', v_main_center, 'MAIN-SEED-0033', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 749.00, 0.00, 749.00,
        67.41, 67.41, 0.00, 134.82, 883.82, 0.00, 883.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '5d810631-02f7-5d93-a34b-7eda74b73c0f', NULL,
        FALSE, 'be465642-17c7-5ab1-97a0-9edace362435', '2026-11-16T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'be4b224f-5c75-59a8-b3b7-0715d3868285', '9f850286-2ec1-501b-8473-ab4123913db8', 'Service', 'Chain & Cassette Replacement', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, 'bc551533-9f67-53a6-9172-b1132be93062', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7e11fe46-e5f8-5e6f-af82-c19386c02b5d', '9f850286-2ec1-501b-8473-ab4123913db8', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-16T17:15:00+05:30'::timestamptz
    WHERE Id = '9f850286-2ec1-501b-8473-ab4123913db8' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'ef868efd-b6d0-57e3-ae67-3bcb693f163b', '9f850286-2ec1-501b-8473-ab4123913db8', 'Cash', 'TXN-MAIN-SEED-0033', 883.82, 'Completed', '2026-11-16T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5774890a-518c-55a3-903a-c6f6f8fe05f0', '2026-11-16T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 883.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '9f850286-2ec1-501b-8473-ab4123913db8' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cc6ad634-011e-525f-8137-bcec05c735cd', v_main_center, 'JE-INV-MAIN-SEED-0034', '2026-12-18'::date, 'InvoiceIssue', 'b5b14274-fab5-5d5f-8325-d29334ea7dbf', 'Invoice MAIN-SEED-0034', 1055.12, 1055.12, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('aff85339-ae1f-5a63-95f9-b28120e2291e', 'cc6ad634-011e-525f-8137-bcec05c735cd', 1, v_acc_ar, 852.80, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f93406c8-aa80-554d-837a-58dcfc865cd6', 'cc6ad634-011e-525f-8137-bcec05c735cd', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8054cd81-9489-5447-b092-8789d51bf6df', 'cc6ad634-011e-525f-8137-bcec05c735cd', 3, v_acc_part_rev, 0.00, 340.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d8b819a1-59c7-5c00-aac2-824ed1375582', 'cc6ad634-011e-525f-8137-bcec05c735cd', 4, v_acc_out_tax, 0.00, 112.80, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dd38795f-6a86-53d8-b35f-9781e60496e3', 'cc6ad634-011e-525f-8137-bcec05c735cd', 5, v_acc_cogs, 202.32, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ebc7e263-eb43-58d7-88da-160bcf9e463b', 'cc6ad634-011e-525f-8137-bcec05c735cd', 6, v_acc_wip, 0.00, 202.32, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4da70bac-3474-59a6-a2d8-3d4c27971998', v_main_center, 'JE-PAY-MAIN-SEED-0034', '2026-12-18'::date, 'CustomerPayment', '53112485-c1da-52c6-860d-10b697871490', 'Payment MAIN-SEED-0034', 852.80, 852.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('012a24d3-835f-57df-b4ae-8fd29fcf519f', '4da70bac-3474-59a6-a2d8-3d4c27971998', 1, v_acc_upi, 852.80, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e0906a72-0c1d-506c-adfd-05661af615b4', '4da70bac-3474-59a6-a2d8-3d4c27971998', 2, v_acc_ar, 0.00, 852.80, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'b5b14274-fab5-5d5f-8325-d29334ea7dbf') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'b5b14274-fab5-5d5f-8325-d29334ea7dbf', '273f7981-d12d-5875-aaac-16267f153e9b', v_main_center, 'MAIN-SEED-0034', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 740.00, 0.00, 740.00,
        56.40, 56.40, 0.00, 112.80, 852.80, 0.00, 852.80,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'cc6ad634-011e-525f-8137-bcec05c735cd', 'cc6ad634-011e-525f-8137-bcec05c735cd',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9accd6f3-4f9f-58be-98c4-41aa0ac01d5b', 'b5b14274-fab5-5d5f-8325-d29334ea7dbf', 'Service', 'Wheel Hub Overhaul (Per Wheel)', '998729', 1, 400.00, 0.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '6a408db9-5a6b-5498-8070-a49666b6d1aa', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '779f3696-5044-5c37-9c0b-fba264bf55f0', 'b5b14274-fab5-5d5f-8325-d29334ea7dbf', 'Part', 'Single-Speed Heavy Duty Chain', '8714', 1, 340.00, 0.00, 340.00,
        12.00, 20.40, 20.40, 0.00, 380.80,
        '42451a74-1791-56ae-86d0-182750052a3c', NULL, '7fb7d473-70bd-5e1a-ba13-6be207490a0c',
        'dc76e7e5-0f98-57a6-9eef-4ccf60c53310', 202.3230, 202.32,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'bc6aac39-4458-558f-9c68-4388c0d1a682', 'b5b14274-fab5-5d5f-8325-d29334ea7dbf', '779f3696-5044-5c37-9c0b-fba264bf55f0', '052ed730-cdcf-5e06-bdf8-19d5b1b80e0d', 1, 202.3230, 202.32, 'Known', 'cc6ad634-011e-525f-8137-bcec05c735cd', '2026-12-18T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-18T18:15:00+05:30'::timestamptz
    WHERE Id = 'b5b14274-fab5-5d5f-8325-d29334ea7dbf' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '53112485-c1da-52c6-860d-10b697871490', 'b5b14274-fab5-5d5f-8325-d29334ea7dbf', 'UPI', 'TXN-MAIN-SEED-0034', 852.80, 'Completed', '2026-12-18T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4da70bac-3474-59a6-a2d8-3d4c27971998', '2026-12-18T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 852.80, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'b5b14274-fab5-5d5f-8325-d29334ea7dbf' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c310ed63-7245-5b85-b917-206b1b23483a', v_main_center, 'JE-INV-MAIN-SEED-0035', '2026-07-12'::date, 'InvoiceIssue', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Invoice MAIN-SEED-0035', 4523.65, 4523.65, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b5c70901-d74d-5e32-8b64-3d2ab2a146e9', 'c310ed63-7245-5b85-b917-206b1b23483a', 1, v_acc_ar, 3175.50, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5672f886-be48-55a3-92e6-ce82d3751614', 'c310ed63-7245-5b85-b917-206b1b23483a', 2, v_acc_svc_rev, 0.00, 600.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8b76b275-e641-5607-88ca-dfc27183e84a', 'c310ed63-7245-5b85-b917-206b1b23483a', 3, v_acc_part_rev, 0.00, 2210.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('095f40b8-68df-5885-a899-7e37b2daf8f5', 'c310ed63-7245-5b85-b917-206b1b23483a', 4, v_acc_out_tax, 0.00, 365.50, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('76b0dbf1-c52d-5f35-82c3-ae774671f788', 'c310ed63-7245-5b85-b917-206b1b23483a', 5, v_acc_cogs, 1348.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('41ed0b46-d6f3-558b-ba1a-06fac9dcd231', 'c310ed63-7245-5b85-b917-206b1b23483a', 6, v_acc_wip, 0.00, 1348.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4cf738f5-f2a1-56cc-90e1-23683730dddd', v_main_center, 'JE-PAY-MAIN-SEED-0035', '2026-07-12'::date, 'CustomerPayment', 'c4d83b39-75cd-5d1d-99ba-a60c619fa883', 'Payment MAIN-SEED-0035', 3175.50, 3175.50, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cda25195-e3e7-5cb7-9c26-e584735272aa', '4cf738f5-f2a1-56cc-90e1-23683730dddd', 1, v_acc_cash, 3175.50, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14689b0c-c720-57b0-b9e1-9444fa52101f', '4cf738f5-f2a1-56cc-90e1-23683730dddd', 2, v_acc_ar, 0.00, 3175.50, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ae6146c1-4c73-5b21-bc70-7c8741f601fa') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', v_main_center, 'MAIN-SEED-0035', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2810.00, 0.00, 2810.00,
        182.75, 182.75, 0.00, 365.50, 3175.50, 0.00, 3175.50,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c310ed63-7245-5b85-b917-206b1b23483a', 'c310ed63-7245-5b85-b917-206b1b23483a',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e30d5553-43ef-5967-840e-c7ec5d216257', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Service', 'Spoke Replacement & Re-Tension', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '88b379fe-da86-59d7-8914-b735102db320', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Service', 'Air Fork Pressure & Rebound Setup', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '507c147f-5706-5c43-a271-5dc5e61c93e4', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9cd96292-ac70-51e1-a82c-b99a839dff14', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, 'aac8d956-23f0-57b1-bf5d-f4bde9593d7a',
        '67cfe720-bd75-5402-abfd-86c1cf252048', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '7c4c5281-edf3-5750-b1bc-2a5b51a1516e', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', '9cd96292-ac70-51e1-a82c-b99a839dff14', 'ca5ac4dc-906a-5693-9ab2-882891d67415', 1, 1300.0000, 1300.00, 'Known', 'c310ed63-7245-5b85-b917-206b1b23483a', '2026-07-12T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ee8f9f6e-877a-5e23-8006-6975eb560c7a', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Part', 'Stainless Brake Inner Cable', '8714', 1, 110.00, 0.00, 110.00,
        5.00, 2.75, 2.75, 0.00, 115.50,
        '016241b2-5c37-54f1-8573-28aa81d90b2a', NULL, '406054c7-a20e-565a-bd86-90e432a7679d',
        'd5ef60b5-a745-573d-a934-4036adc5c650', 48.1500, 48.15,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'a4f80fa2-b3d6-56f3-8d89-9b4a96ee1757', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'ee8f9f6e-877a-5e23-8006-6975eb560c7a', '54708e59-b453-583c-8e07-5c2109d9a70f', 1, 48.1500, 48.15, 'Known', 'c310ed63-7245-5b85-b917-206b1b23483a', '2026-07-12T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-12T13:15:00+05:30'::timestamptz
    WHERE Id = 'ae6146c1-4c73-5b21-bc70-7c8741f601fa' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c4d83b39-75cd-5d1d-99ba-a60c619fa883', 'ae6146c1-4c73-5b21-bc70-7c8741f601fa', 'Cash', 'TXN-MAIN-SEED-0035', 3175.50, 'Completed', '2026-07-12T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4cf738f5-f2a1-56cc-90e1-23683730dddd', '2026-07-12T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3175.50, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ae6146c1-4c73-5b21-bc70-7c8741f601fa' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', v_main_center, 'JE-INV-MAIN-SEED-0036', '2026-08-13'::date, 'InvoiceIssue', 'b3059115-14b9-5e9d-b696-4055d3ed2834', 'Invoice MAIN-SEED-0036', 1557.43, 1557.43, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c56e1d6-6811-5c81-9380-5a127d653e9a', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 1, v_acc_ar, 1200.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('253f3923-0faf-547f-a433-eeb9a112a2fa', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b7f0a44e-5642-5c8d-b24b-b3e951a37332', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 3, v_acc_part_rev, 0.00, 650.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e6408c5f-1fcd-5238-89be-0fcae9c8c8be', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 4, v_acc_out_tax, 0.00, 150.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75d6473e-8768-5999-bad1-a186a8605324', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 5, v_acc_cogs, 357.43, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e0370a02-cf49-5af2-8c04-0b10079c6ee7', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', 6, v_acc_wip, 0.00, 357.43, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('35c9baca-30c0-5bcd-808e-3147344fd7cc', v_main_center, 'JE-PAY-MAIN-SEED-0036', '2026-08-13'::date, 'CustomerPayment', '1932e7c1-41fb-5972-b142-a058e18fb7a1', 'Payment MAIN-SEED-0036', 1200.00, 1200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3e0dd582-a0c2-508f-b96e-6dcd70e56062', '35c9baca-30c0-5bcd-808e-3147344fd7cc', 1, v_acc_upi, 1200.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0677e93b-ec5a-5baf-b024-35c1b5572682', '35c9baca-30c0-5bcd-808e-3147344fd7cc', 2, v_acc_ar, 0.00, 1200.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'b3059115-14b9-5e9d-b696-4055d3ed2834') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'b3059115-14b9-5e9d-b696-4055d3ed2834', '88284d9e-f35c-5ff6-96ee-93501625c1b8', v_main_center, 'MAIN-SEED-0036', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1100.00, 50.00, 1050.00,
        75.00, 75.00, 0.00, 150.00, 1200.00, 0.00, 1200.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0036',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8f1b62c3-f13a-5ae3-bbed-f023b60e8c52', 'b3059115-14b9-5e9d-b696-4055d3ed2834', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 50.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd85b939d-9b74-5506-a95b-8a220f0a8beb', 'b3059115-14b9-5e9d-b696-4055d3ed2834', 'Part', 'Sintered Metallic Disc Brake Pads', '8714', 1, 650.00, 0.00, 650.00,
        12.00, 39.00, 39.00, 0.00, 728.00,
        'cbe07411-9b63-5e84-951a-b9e52fe9eb94', NULL, '717c4f44-a65f-5343-8dc7-227a7df8ab81',
        '477a1419-6d32-562c-b4c9-8680efb45d66', 357.4287, 357.43,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3845b72a-8625-5548-ad8a-1ca664cc445e', 'b3059115-14b9-5e9d-b696-4055d3ed2834', 'd85b939d-9b74-5506-a95b-8a220f0a8beb', '1ac56c34-ac38-522b-9a48-821a67ec47fe', 1, 357.4287, 357.43, 'Known', '1684ae4d-d4c2-5d0b-8c02-7e0f30e6d79b', '2026-08-13T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-13T14:15:00+05:30'::timestamptz
    WHERE Id = 'b3059115-14b9-5e9d-b696-4055d3ed2834' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '1932e7c1-41fb-5972-b142-a058e18fb7a1', 'b3059115-14b9-5e9d-b696-4055d3ed2834', 'UPI', 'TXN-MAIN-SEED-0036', 1200.00, 'Completed', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '35c9baca-30c0-5bcd-808e-3147344fd7cc', '2026-08-13T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1200.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'b3059115-14b9-5e9d-b696-4055d3ed2834' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('504b4aef-f79b-51c4-9d7c-baeb4fc06db6', v_main_center, 'JE-INV-MAIN-SEED-0037', '2026-10-16'::date, 'InvoiceIssue', '162ed622-900a-5674-8db2-8d5615703996', 'Invoice MAIN-SEED-0037', 3830.97, 3830.97, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bf1ead7f-41fe-5b9d-83dd-18969c4b21dd', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 1, v_acc_ar, 2596.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('22af2b34-239c-54fd-98c2-5d7431cc3489', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 2, v_acc_svc_rev, 0.00, 450.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b0e5c32-8dc3-5b14-9477-929641c98cc6', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 3, v_acc_part_rev, 0.00, 1750.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56cbba9e-dd09-5443-b35e-c2b598c2eb41', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 4, v_acc_out_tax, 0.00, 396.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6df999f9-12d6-582b-89c6-6a4b5e6ee235', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 5, v_acc_cogs, 1234.97, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e0146622-1aa5-51dc-9558-690b5dac938c', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', 6, v_acc_wip, 0.00, 1234.97, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5b421d58-89e5-5051-beb7-6be0b8ef3963', v_main_center, 'JE-PAY-MAIN-SEED-0037', '2026-10-16'::date, 'CustomerPayment', '05952b32-9624-5d96-847f-64ca66255ccb', 'Payment MAIN-SEED-0037', 2596.00, 2596.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2eff1789-3bf2-5751-b932-7eba032c5b0b', '5b421d58-89e5-5051-beb7-6be0b8ef3963', 1, v_acc_cash, 2596.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a8d409cd-42e2-5f0e-bbf7-505b31144ad3', '5b421d58-89e5-5051-beb7-6be0b8ef3963', 2, v_acc_ar, 0.00, 2596.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '162ed622-900a-5674-8db2-8d5615703996') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '162ed622-900a-5674-8db2-8d5615703996', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', v_main_center, 'MAIN-SEED-0037', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2200.00, 0.00, 2200.00,
        198.00, 198.00, 0.00, 396.00, 2596.00, 0.00, 2596.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e5561242-47b6-54ea-8e18-4f27b45033ad', '162ed622-900a-5674-8db2-8d5615703996', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3e51d07b-d433-5b5a-aad4-ebfd81d4bd0d', '162ed622-900a-5674-8db2-8d5615703996', 'Part', 'Inner Tube 26x1.95-2.125 Schrader', '4013', 1, 260.00, 0.00, 260.00,
        18.00, 23.40, 23.40, 0.00, 306.80,
        '72b874cd-b074-5bf9-849d-4514244df569', NULL, '07c75280-386a-5a2a-bac7-15602439dbd0',
        '84d90c7e-39dd-5bf8-a0ae-b5342894d7b6', 157.6263, 157.63,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '638b0ada-fab4-587f-a9c5-38ce7a782c00', '162ed622-900a-5674-8db2-8d5615703996', '3e51d07b-d433-5b5a-aad4-ebfd81d4bd0d', '7b183528-8783-5112-9991-09fbb53b2ebf', 1, 157.6263, 157.63, 'Known', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7c75d0ac-7af1-5c8d-b6db-5716e9c8eca5', '162ed622-900a-5674-8db2-8d5615703996', 'Part', 'MTB Tyre 27.5x2.20 Wire Bead', '4011', 1, 1490.00, 0.00, 1490.00,
        18.00, 134.10, 134.10, 0.00, 1758.20,
        '10baa4b3-114a-5446-9848-11c0276f3e55', NULL, '651f0859-c4de-504e-a3ba-05e41a0af135',
        'ff63c73e-a72a-5c8a-9b6f-cc267dc7ded6', 1077.3400, 1077.34,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '4bce6520-d0fe-5a48-8d29-fb3c8ab93ddc', '162ed622-900a-5674-8db2-8d5615703996', '7c75d0ac-7af1-5c8d-b6db-5716e9c8eca5', '35808b43-6448-5e18-b5fe-2f3ba6c35358', 1, 1077.3400, 1077.34, 'Known', '504b4aef-f79b-51c4-9d7c-baeb4fc06db6', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-16T16:15:00+05:30'::timestamptz
    WHERE Id = '162ed622-900a-5674-8db2-8d5615703996' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '05952b32-9624-5d96-847f-64ca66255ccb', '162ed622-900a-5674-8db2-8d5615703996', 'Cash', 'TXN-MAIN-SEED-0037', 2596.00, 'Completed', '2026-10-16T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5b421d58-89e5-5051-beb7-6be0b8ef3963', '2026-10-16T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2596.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '162ed622-900a-5674-8db2-8d5615703996' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('accb6405-e01b-56fc-bf44-7e84ce494e71', v_main_center, 'JE-INV-MAIN-SEED-0038', '2026-11-17'::date, 'InvoiceIssue', '947d1c21-3458-545d-9cbf-a37424c5021d', 'Invoice MAIN-SEED-0038', 4955.76, 4955.76, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f7d03f16-9381-5331-8083-95eb818d2709', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 1, v_acc_ar, 3835.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('98bdaa88-5fd2-583d-85d5-82d705100a9a', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 2, v_acc_svc_rev, 0.00, 1300.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('67d56319-9188-5aae-9aec-cd7aa5a5ecb7', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 3, v_acc_part_rev, 0.00, 1950.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('833f24a0-adbf-5d9a-86c3-c5b46b6358b9', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 4, v_acc_out_tax, 0.00, 585.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6de68b5f-e149-5692-9676-3f80f9d4c8c8', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 5, v_acc_cogs, 1120.76, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f1e142d9-a5e5-5052-afc0-7276f7d3f5cd', 'accb6405-e01b-56fc-bf44-7e84ce494e71', 6, v_acc_wip, 0.00, 1120.76, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5d370c20-e0b2-5217-92d0-5ccc61e12284', v_main_center, 'JE-PAY-MAIN-SEED-0038', '2026-11-17'::date, 'CustomerPayment', '2e0bdf56-9cb0-5af8-a1c2-15ab320f85a0', 'Payment MAIN-SEED-0038', 3835.00, 3835.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7526629a-ad42-5bbf-8f21-1f3a32434651', '5d370c20-e0b2-5217-92d0-5ccc61e12284', 1, v_acc_upi, 3835.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('802aeefe-a982-5c52-9a98-7bff6dcb883d', '5d370c20-e0b2-5217-92d0-5ccc61e12284', 2, v_acc_ar, 0.00, 3835.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '947d1c21-3458-545d-9cbf-a37424c5021d') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '947d1c21-3458-545d-9cbf-a37424c5021d', '12b14058-4813-5b05-b318-5f6282ac2ebd', v_main_center, 'MAIN-SEED-0038', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3250.00, 0.00, 3250.00,
        292.50, 292.50, 0.00, 585.00, 3835.00, 0.00, 3835.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'accb6405-e01b-56fc-bf44-7e84ce494e71', 'accb6405-e01b-56fc-bf44-7e84ce494e71',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6208ace7-d9d9-5d51-ac6e-4b354ef6f717', '947d1c21-3458-545d-9cbf-a37424c5021d', 'Service', 'Bottom Bracket Replacement', '998729', 1, 550.00, 0.00, 550.00,
        18.00, 49.50, 49.50, 0.00, 649.00,
        NULL, '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '52f821bb-e97f-5f11-9d95-4ce0ea974701', '947d1c21-3458-545d-9cbf-a37424c5021d', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '60b29faa-c3f9-591c-953f-77265f9ddb40', '947d1c21-3458-545d-9cbf-a37424c5021d', 'Part', 'Road Endurance Tyre 700x28c', '4011', 1, 1950.00, 0.00, 1950.00,
        18.00, 175.50, 175.50, 0.00, 2301.00,
        '96a89fab-96d1-56dd-a779-1772b0601268', NULL, 'd9256450-0f0a-516b-981e-30b6f2ee178d',
        '1190de3d-cc86-5e75-95c5-3535ceff8c47', 1120.7625, 1120.76,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e6d351f2-518e-5300-968f-e10cbd97e94a', '947d1c21-3458-545d-9cbf-a37424c5021d', '60b29faa-c3f9-591c-953f-77265f9ddb40', '45f8746c-a4c8-578f-ac24-2153352a741a', 1, 1120.7625, 1120.76, 'Known', 'accb6405-e01b-56fc-bf44-7e84ce494e71', '2026-11-17T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-17T17:15:00+05:30'::timestamptz
    WHERE Id = '947d1c21-3458-545d-9cbf-a37424c5021d' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '2e0bdf56-9cb0-5af8-a1c2-15ab320f85a0', '947d1c21-3458-545d-9cbf-a37424c5021d', 'UPI', 'TXN-MAIN-SEED-0038', 3835.00, 'Completed', '2026-11-17T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5d370c20-e0b2-5217-92d0-5ccc61e12284', '2026-11-17T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3835.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '947d1c21-3458-545d-9cbf-a37424c5021d' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('445cdc01-66ed-50de-a6c2-c55cdca5b04b', v_main_center, 'JE-INV-MAIN-SEED-0039', '2026-12-19'::date, 'InvoiceIssue', '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', 'Invoice MAIN-SEED-0039', 3372.91, 3372.91, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3f5a245f-3e38-539c-9da9-779d70dd485d', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 1, v_acc_ar, 2417.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c68d2760-a7a2-5528-9ee2-0dd08b5cf9ef', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 2, v_acc_svc_rev, 0.00, 399.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7eb8ff46-0e44-5f20-9209-4265e8acc571', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 3, v_acc_part_rev, 0.00, 1650.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ae7b771a-b50b-5800-b8b8-81ab85c2aec5', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 4, v_acc_out_tax, 0.00, 368.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e8a7b936-1767-5e40-a737-70865478ed24', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 5, v_acc_cogs, 955.09, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c55cdef3-9b3f-5689-af60-dbc27b71e52f', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', 6, v_acc_wip, 0.00, 955.09, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c8005ba2-ed66-5d59-a4ce-43b1e0b30415', v_main_center, 'JE-PAY-MAIN-SEED-0039', '2026-12-19'::date, 'CustomerPayment', '8eae6338-0fd1-59fd-8d57-137c4636b058', 'Payment MAIN-SEED-0039', 2417.82, 2417.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ec67004b-d604-5036-81c6-860da07ef1ea', 'c8005ba2-ed66-5d59-a4ce-43b1e0b30415', 1, v_acc_cash, 2417.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('255e29a7-e922-579d-b91c-3d8cde01bf20', 'c8005ba2-ed66-5d59-a4ce-43b1e0b30415', 2, v_acc_ar, 0.00, 2417.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', '7daf5b52-dd60-5886-b5e7-68f2524a6935', v_main_center, 'MAIN-SEED-0039', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2049.00, 0.00, 2049.00,
        184.41, 184.41, 0.00, 368.82, 2417.82, 0.00, 2417.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '445cdc01-66ed-50de-a6c2-c55cdca5b04b', '445cdc01-66ed-50de-a6c2-c55cdca5b04b',
        FALSE, '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'aedd4a3c-791c-5956-86b3-3625fb3fb3b1', '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bd26ff91-c6fd-54df-aa0c-35db50e0e9f6', '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', 'Part', 'Hybrid Puncture-Guard Tyre 700x38c', '4011', 1, 1650.00, 0.00, 1650.00,
        18.00, 148.50, 148.50, 0.00, 1947.00,
        'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', NULL, 'dc6bc9f1-a146-51e1-a9db-dec6003720b8',
        '7c7947ac-613c-5db0-b87a-f03de8c76ee1', 955.0850, 955.09,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '57edd9b2-4622-5bff-b07e-337092ca091a', '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', 'bd26ff91-c6fd-54df-aa0c-35db50e0e9f6', 'aed0093c-52e0-5c1f-a0bc-8d39f6e04d1d', 1, 955.0850, 955.09, 'Known', '445cdc01-66ed-50de-a6c2-c55cdca5b04b', '2026-12-19T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-19T18:15:00+05:30'::timestamptz
    WHERE Id = '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8eae6338-0fd1-59fd-8d57-137c4636b058', '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7', 'Cash', 'TXN-MAIN-SEED-0039', 2417.82, 'Completed', '2026-12-19T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c8005ba2-ed66-5d59-a4ce-43b1e0b30415', '2026-12-19T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2417.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '04c7aa1d-8c8a-5f5e-b35d-8dd5601d41e7' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5c02787c-5240-5b9c-aacc-d8978ec8e3a0', v_main_center, 'JE-INV-MAIN-SEED-0040', '2026-07-13'::date, 'InvoiceIssue', 'a1b13049-0335-51ca-be6f-b81787127956', 'Invoice MAIN-SEED-0040', 1416.00, 1416.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6f2cb118-fd5e-5728-9ac1-a50263cd2d77', '5c02787c-5240-5b9c-aacc-d8978ec8e3a0', 1, v_acc_ar, 1416.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ed3841f-59f5-5e04-9525-8f247b97b065', '5c02787c-5240-5b9c-aacc-d8978ec8e3a0', 2, v_acc_svc_rev, 0.00, 1200.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6852e3e7-d1cf-5e67-b3ff-066b995bbe44', '5c02787c-5240-5b9c-aacc-d8978ec8e3a0', 3, v_acc_out_tax, 0.00, 216.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4fccf6c7-21ff-58c9-b090-96a9e2a5deb7', v_main_center, 'JE-PAY-MAIN-SEED-0040', '2026-07-13'::date, 'CustomerPayment', 'cc691bdf-60e3-54ef-92d6-b9288e82a29f', 'Payment MAIN-SEED-0040', 1416.00, 1416.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('68442790-f59a-5375-928a-b75a98e479c1', '4fccf6c7-21ff-58c9-b090-96a9e2a5deb7', 1, v_acc_upi, 1416.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('552af43f-0f05-5a74-8b44-1d2221743f13', '4fccf6c7-21ff-58c9-b090-96a9e2a5deb7', 2, v_acc_ar, 0.00, 1416.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'a1b13049-0335-51ca-be6f-b81787127956') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'a1b13049-0335-51ca-be6f-b81787127956', 'f880cd36-2913-548b-9393-a4d1e5abb792', v_main_center, 'MAIN-SEED-0040', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1200.00, 0.00, 1200.00,
        108.00, 108.00, 0.00, 216.00, 1416.00, 0.00, 1416.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '5c02787c-5240-5b9c-aacc-d8978ec8e3a0', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f0ffd88d-13cd-5794-9762-1f7ea0f03dc4', 'a1b13049-0335-51ca-be6f-b81787127956', 'Service', 'Front Suspension Lower Leg Service', '998729', 1, 950.00, 0.00, 950.00,
        18.00, 85.50, 85.50, 0.00, 1121.00,
        NULL, 'b0dbe750-93c1-534c-9d09-abc9dcc33338', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '12828bae-c988-51ff-a460-75c285f633a8', 'a1b13049-0335-51ca-be6f-b81787127956', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-13T13:15:00+05:30'::timestamptz
    WHERE Id = 'a1b13049-0335-51ca-be6f-b81787127956' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'cc691bdf-60e3-54ef-92d6-b9288e82a29f', 'a1b13049-0335-51ca-be6f-b81787127956', 'UPI', 'TXN-MAIN-SEED-0040', 1416.00, 'Completed', '2026-07-13T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4fccf6c7-21ff-58c9-b090-96a9e2a5deb7', '2026-07-13T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1416.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'a1b13049-0335-51ca-be6f-b81787127956' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c568d2b1-3992-5364-b70c-4b02668dca53', v_main_center, 'JE-INV-MAIN-SEED-0041', '2026-09-15'::date, 'InvoiceIssue', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'Invoice MAIN-SEED-0041', 6143.64, 6143.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('730be309-4f2e-5116-89c0-2367016109fd', 'c568d2b1-3992-5364-b70c-4b02668dca53', 1, v_acc_ar, 4493.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2822d8c3-4476-50de-b6a8-70394095f4d9', 'c568d2b1-3992-5364-b70c-4b02668dca53', 2, v_acc_svc_rev, 0.00, 1198.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4877ae18-e2bb-538b-82b4-aed3e39ea6b8', 'c568d2b1-3992-5364-b70c-4b02668dca53', 3, v_acc_part_rev, 0.00, 2750.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e2bead56-5127-5c44-8473-156c4bb530b4', 'c568d2b1-3992-5364-b70c-4b02668dca53', 4, v_acc_out_tax, 0.00, 545.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4154b13-8fb9-5675-bc75-54758ed0ba7d', 'c568d2b1-3992-5364-b70c-4b02668dca53', 5, v_acc_cogs, 1650.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('812089d4-749c-571a-9124-17f740ff81d2', 'c568d2b1-3992-5364-b70c-4b02668dca53', 6, v_acc_wip, 0.00, 1650.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('87da9665-88f1-5e38-a341-226cde313c8b', v_main_center, 'JE-PAY-MAIN-SEED-0041', '2026-09-15'::date, 'CustomerPayment', 'be30f825-17ce-58bd-8edd-13ab2e1b4115', 'Payment MAIN-SEED-0041', 4493.64, 4493.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3ba88824-492c-56dd-9dac-702fd372b64b', '87da9665-88f1-5e38-a341-226cde313c8b', 1, v_acc_cash, 4493.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('331187cd-dd07-5053-9d43-d14af4b2d71c', '87da9665-88f1-5e38-a341-226cde313c8b', 2, v_acc_ar, 0.00, 4493.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ab941da8-401a-598e-9d45-d1a6fef3dc49') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', v_main_center, 'MAIN-SEED-0041', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3948.00, 0.00, 3948.00,
        272.82, 272.82, 0.00, 545.64, 4493.64, 0.00, 4493.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c568d2b1-3992-5364-b70c-4b02668dca53', 'c568d2b1-3992-5364-b70c-4b02668dca53',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ac7550db-0aca-530a-a42e-ff5fd336d084', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'Service', 'New Bicycle Assembly & Pre-Delivery', '998729', 1, 899.00, 0.00, 899.00,
        18.00, 80.91, 80.91, 0.00, 1060.82,
        NULL, '27a1cbb9-cf3d-5565-a19a-f75d7386e186', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '428a0544-4831-5915-bc72-f820d1fe5d5b', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '34b22e7e-6b52-57d3-ad82-ea21903f9e90', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'Part', 'Clipless SPD MTB Pedals (Pair)', '8714', 1, 2750.00, 0.00, 2750.00,
        12.00, 165.00, 165.00, 0.00, 3080.00,
        'b5febd91-02c0-5383-ac21-18fa03423b50', NULL, 'ea080676-3dca-541a-99d0-13b3dc7bbd93',
        'd0bf171e-d970-5c89-93a1-3c4f64327cc1', 1650.0000, 1650.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '7f026bfa-dca1-5fd1-a00e-3930077d2432', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', '34b22e7e-6b52-57d3-ad82-ea21903f9e90', '160c9ebd-161d-5a12-9e69-d763ef15fe3e', 1, 1650.0000, 1650.00, 'Known', 'c568d2b1-3992-5364-b70c-4b02668dca53', '2026-09-15T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-15T15:15:00+05:30'::timestamptz
    WHERE Id = 'ab941da8-401a-598e-9d45-d1a6fef3dc49' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'be30f825-17ce-58bd-8edd-13ab2e1b4115', 'ab941da8-401a-598e-9d45-d1a6fef3dc49', 'Cash', 'TXN-MAIN-SEED-0041', 4493.64, 'Completed', '2026-09-15T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '87da9665-88f1-5e38-a341-226cde313c8b', '2026-09-15T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4493.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ab941da8-401a-598e-9d45-d1a6fef3dc49' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a2247bd3-c7a5-59a1-a8e1-3625b0701241', v_main_center, 'JE-INV-MAIN-SEED-0042', '2026-10-17'::date, 'InvoiceIssue', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', 'Invoice MAIN-SEED-0042', 5393.42, 5393.42, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('46768c92-04bd-5693-898a-fde74d68e651', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 1, v_acc_ar, 4573.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f631fee-a927-56a2-8891-8d2a417087ff', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 2, v_acc_svc_rev, 0.00, 2449.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('819b71ec-efcc-595b-9172-0cfe1c8c088f', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 3, v_acc_part_rev, 0.00, 1470.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9d08d393-6caf-5f17-bfcc-cbdf87b6dc4b', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 4, v_acc_out_tax, 0.00, 654.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('777ac4c7-1049-5dde-9ffc-605e7bf72e5f', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 5, v_acc_cogs, 820.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('15acedaf-f980-55bc-8bcf-779199acd43d', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 6, v_acc_wip, 0.00, 820.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c04b2cb3-b5df-5f4f-b7de-3caab7d38725', v_main_center, 'JE-PAY-MAIN-SEED-0042', '2026-10-17'::date, 'CustomerPayment', '8a4af76a-34c7-5bf3-ab69-7395d4778540', 'Payment MAIN-SEED-0042', 4573.42, 4573.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8abfdebe-b189-5746-a099-8fda57b97ab5', 'c04b2cb3-b5df-5f4f-b7de-3caab7d38725', 1, v_acc_upi, 4573.42, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('68473132-d2a9-5575-948c-700d5d3d74a0', 'c04b2cb3-b5df-5f4f-b7de-3caab7d38725', 2, v_acc_ar, 0.00, 4573.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', '752b93f2-02df-5518-8399-030bf7c9dab5', v_main_center, 'MAIN-SEED-0042', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3969.00, 50.00, 3919.00,
        327.21, 327.21, 0.00, 654.42, 4573.42, 0.00, 4573.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0042',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '255f77c4-8718-5b01-8ca3-07557429a77a', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', 'Service', 'Custom Frame-Up Build', '998729', 1, 2499.00, 50.00, 2449.00,
        18.00, 220.41, 220.41, 0.00, 2889.82,
        NULL, '1f55c815-a1d9-5132-8305-64ba190ab9a1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '29f4d300-1bec-51c1-970d-e9f2d56ac6de', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', 'Part', '160mm 6-Bolt Stainless Brake Rotor', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '841811d0-cc80-57d7-9519-170f22a77438', NULL, '12b313e1-aeb7-5571-8084-1a5dacd37e3d',
        'c780f3e3-a058-573a-85fd-f6f3d916d781', 480.0000, 480.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'bdfda854-41b0-5df1-bb21-8f4cc2a62a86', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', '29f4d300-1bec-51c1-970d-e9f2d56ac6de', 'd9998ac8-3906-5e11-82b4-3f508b055a15', 1, 480.0000, 480.00, 'Known', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '19a979e5-8bce-5ecc-96e5-3df7d9caccef', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', 'Part', 'Tubeless Tyre Sealant 250ml', '3824', 1, 620.00, 0.00, 620.00,
        18.00, 55.80, 55.80, 0.00, 731.60,
        '282a52e2-2d32-5886-bd83-06cb00cb701d', NULL, '34f47a07-e549-5b11-8a80-f2c14d11484b',
        'e7762666-228f-59c9-9142-94dcbaeafff5', 340.0000, 340.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '48bcc975-2f4a-5981-8f25-d73b9a26cb26', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', '19a979e5-8bce-5ecc-96e5-3df7d9caccef', '25708e2f-082e-5ddb-a658-d98906092d42', 1, 340.0000, 340.00, 'Known', 'a2247bd3-c7a5-59a1-a8e1-3625b0701241', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-17T16:15:00+05:30'::timestamptz
    WHERE Id = '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8a4af76a-34c7-5bf3-ab69-7395d4778540', '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0', 'UPI', 'TXN-MAIN-SEED-0042', 4573.42, 'Completed', '2026-10-17T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c04b2cb3-b5df-5f4f-b7de-3caab7d38725', '2026-10-17T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4573.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '8c4b309f-a4ab-51e1-b22b-bb36aebb3df0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d063d4c3-1b38-54d2-8bea-50f027391e1e', v_main_center, 'JE-INV-MAIN-SEED-0043', '2026-11-18'::date, 'InvoiceIssue', '68936f72-c823-5ebb-baa3-761fcce4cd26', 'Invoice MAIN-SEED-0043', 1177.64, 1177.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e4a7721e-a597-5b18-a304-9054f73f284c', 'd063d4c3-1b38-54d2-8bea-50f027391e1e', 1, v_acc_ar, 1177.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14b0cf6b-052f-5a6f-b020-b63df385b1ca', 'd063d4c3-1b38-54d2-8bea-50f027391e1e', 2, v_acc_svc_rev, 0.00, 998.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('265e3f31-6a5e-5d9b-a6bc-0fd3e025a618', 'd063d4c3-1b38-54d2-8bea-50f027391e1e', 3, v_acc_out_tax, 0.00, 179.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0531b2bf-7c0d-5f5c-998d-6de0cc50dae9', v_main_center, 'JE-PAY-MAIN-SEED-0043', '2026-11-18'::date, 'CustomerPayment', 'f8f4651e-97a8-54ba-8556-0b1a32fafb2c', 'Payment MAIN-SEED-0043', 1177.64, 1177.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e6aedf58-86d9-5daa-8e3d-34bca2a4816e', '0531b2bf-7c0d-5f5c-998d-6de0cc50dae9', 1, v_acc_cash, 1177.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ae5f49f9-16a5-5a37-aaba-a94f7181cf12', '0531b2bf-7c0d-5f5c-998d-6de0cc50dae9', 2, v_acc_ar, 0.00, 1177.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '68936f72-c823-5ebb-baa3-761fcce4cd26') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '68936f72-c823-5ebb-baa3-761fcce4cd26', '10a05fc9-74cd-543c-b0a6-d6862ffef23b', v_main_center, 'MAIN-SEED-0043', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 998.00, 0.00, 998.00,
        89.82, 89.82, 0.00, 179.64, 1177.64, 0.00, 1177.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'd063d4c3-1b38-54d2-8bea-50f027391e1e', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd38f9ef4-c14d-53f9-b2d5-0c92d61776d7', '68936f72-c823-5ebb-baa3-761fcce4cd26', 'Service', 'Pre-Ride Safety Inspection', '998729', 1, 199.00, 0.00, 199.00,
        18.00, 17.91, 17.91, 0.00, 234.82,
        NULL, '9939a502-7d3a-59ac-9201-29c13d2e58c7', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c981d460-7ce4-5118-b766-b84fd6e28eba', '68936f72-c823-5ebb-baa3-761fcce4cd26', 'Service', 'Travel Bike Box Packing', '998729', 1, 799.00, 0.00, 799.00,
        18.00, 71.91, 71.91, 0.00, 942.82,
        NULL, '3e211f14-7808-51b6-b132-4542cb63976b', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-18T17:15:00+05:30'::timestamptz
    WHERE Id = '68936f72-c823-5ebb-baa3-761fcce4cd26' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'f8f4651e-97a8-54ba-8556-0b1a32fafb2c', '68936f72-c823-5ebb-baa3-761fcce4cd26', 'Cash', 'TXN-MAIN-SEED-0043', 1177.64, 'Completed', '2026-11-18T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '0531b2bf-7c0d-5f5c-998d-6de0cc50dae9', '2026-11-18T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1177.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '68936f72-c823-5ebb-baa3-761fcce4cd26' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('957d205a-b4fd-58fb-8af1-46c64eccce6c', v_main_center, 'JE-INV-MAIN-SEED-0044', '2026-12-20'::date, 'InvoiceIssue', 'b195773c-32b6-50d2-937e-62ce31a122ac', 'Invoice MAIN-SEED-0044', 3859.20, 3859.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('230a6803-f5a4-5080-bef8-23777d2828d4', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 1, v_acc_ar, 2879.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('91a674c3-99aa-55e7-a18f-f807d2312cdb', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e805f67c-9f58-54b2-9038-4e588a741e4d', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 3, v_acc_part_rev, 0.00, 1690.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5e842709-5595-59ce-8495-714260e1ae1a', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 4, v_acc_out_tax, 0.00, 439.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a452de66-a286-5778-a23b-080a0156f6ed', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 5, v_acc_cogs, 980.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a722e1b2-d233-54f3-a567-eb7648b10070', '957d205a-b4fd-58fb-8af1-46c64eccce6c', 6, v_acc_wip, 0.00, 980.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bacc0476-0aba-54cc-9918-5c6be2a8a4f4', v_main_center, 'JE-PAY-MAIN-SEED-0044', '2026-12-20'::date, 'CustomerPayment', '2998b06d-0262-506c-a6b0-baf05fee655e', 'Payment MAIN-SEED-0044', 2879.20, 2879.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('974e053d-c214-5122-99d6-9dc8d2300923', 'bacc0476-0aba-54cc-9918-5c6be2a8a4f4', 1, v_acc_upi, 2879.20, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('237389a0-da79-5483-9b59-ae01627a03da', 'bacc0476-0aba-54cc-9918-5c6be2a8a4f4', 2, v_acc_ar, 0.00, 2879.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'b195773c-32b6-50d2-937e-62ce31a122ac') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'b195773c-32b6-50d2-937e-62ce31a122ac', '085fc486-fd42-56c7-ac52-9c093ff97b20', v_main_center, 'MAIN-SEED-0044', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2440.00, 0.00, 2440.00,
        219.60, 219.60, 0.00, 439.20, 2879.20, 0.00, 2879.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '957d205a-b4fd-58fb-8af1-46c64eccce6c', '957d205a-b4fd-58fb-8af1-46c64eccce6c',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b7c9fd60-29b3-58d2-b29e-280837156695', 'b195773c-32b6-50d2-937e-62ce31a122ac', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f917ee3e-1bde-5ea3-b025-f7bea87fbf00', 'b195773c-32b6-50d2-937e-62ce31a122ac', 'Part', 'Workshop Tubeless Sealant 1 Litre', '3824', 1, 1690.00, 0.00, 1690.00,
        18.00, 152.10, 152.10, 0.00, 1994.20,
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', NULL, 'cba60100-b92a-5ee5-bf75-a0b8adefc4d4',
        'c832f78f-abf1-51e2-8087-dfc92a74e840', 980.0000, 980.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '2d8d4ebb-b76c-5e3e-a48e-8753bd392449', 'b195773c-32b6-50d2-937e-62ce31a122ac', 'f917ee3e-1bde-5ea3-b025-f7bea87fbf00', '449aa6a4-300f-56e1-94c9-a3c636b18a9d', 1, 980.0000, 980.00, 'Known', '957d205a-b4fd-58fb-8af1-46c64eccce6c', '2026-12-20T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-20T18:15:00+05:30'::timestamptz
    WHERE Id = 'b195773c-32b6-50d2-937e-62ce31a122ac' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '2998b06d-0262-506c-a6b0-baf05fee655e', 'b195773c-32b6-50d2-937e-62ce31a122ac', 'UPI', 'TXN-MAIN-SEED-0044', 2879.20, 'Completed', '2026-12-20T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'bacc0476-0aba-54cc-9918-5c6be2a8a4f4', '2026-12-20T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2879.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'b195773c-32b6-50d2-937e-62ce31a122ac' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', v_main_center, 'JE-INV-MAIN-SEED-0045', '2026-08-15'::date, 'InvoiceIssue', '1ff5456a-cc93-5030-9a03-805dc0ee98c0', 'Invoice MAIN-SEED-0045', 2889.40, 2889.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('82ed1fbd-201c-5ed0-8ea1-e6aadcbd6168', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 1, v_acc_ar, 1963.80, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3ec05a39-d50f-58f7-964a-b99a72ed71d5', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 2, v_acc_svc_rev, 0.00, 250.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b1b2a96d-d19c-5742-86b6-cabd80095faa', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 3, v_acc_part_rev, 0.00, 1490.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('490091bd-62c3-5511-a1f5-aa3100070d17', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 4, v_acc_out_tax, 0.00, 223.80, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ab38363e-da5b-5a51-965c-71cb46dbdb43', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 5, v_acc_cogs, 925.60, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('970df869-d914-5d27-9087-1af319105b32', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', 6, v_acc_wip, 0.00, 925.60, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ede43789-f023-529e-b428-b547113c6cd5', v_main_center, 'JE-PAY-MAIN-SEED-0045', '2026-08-15'::date, 'CustomerPayment', '75d9a207-35e4-5493-8990-9c8a17ac6903', 'Payment MAIN-SEED-0045', 1963.80, 1963.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f202f5d0-cc62-5ef1-95d4-34427e6839f0', 'ede43789-f023-529e-b428-b547113c6cd5', 1, v_acc_cash, 1963.80, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8f95e9ca-5bf5-51d8-9199-d6c375729629', 'ede43789-f023-529e-b428-b547113c6cd5', 2, v_acc_ar, 0.00, 1963.80, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '1ff5456a-cc93-5030-9a03-805dc0ee98c0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '1ff5456a-cc93-5030-9a03-805dc0ee98c0', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', v_main_center, 'MAIN-SEED-0045', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1740.00, 0.00, 1740.00,
        111.90, 111.90, 0.00, 223.80, 1963.80, 0.00, 1963.80,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4',
        FALSE, '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '86c63754-d5f4-551d-81a7-3a75ee7d22a3', '1ff5456a-cc93-5030-9a03-805dc0ee98c0', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '706ab8da-d6f8-5b6f-86e8-c31592e4c53c', '1ff5456a-cc93-5030-9a03-805dc0ee98c0', 'Part', '9-Speed Cassette 11-34T', '8714', 1, 1490.00, 0.00, 1490.00,
        12.00, 89.40, 89.40, 0.00, 1668.80,
        '49b3d96f-d118-5dc3-846a-1ee5a84562b7', NULL, 'b014ec33-9fe3-59d7-ba17-aa08586654c9',
        '13d0d35a-33fb-5242-91ba-9ec66623ec62', 925.6000, 925.60,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'c5ee912b-90a0-5530-b092-9363f4e0d3b5', '1ff5456a-cc93-5030-9a03-805dc0ee98c0', '706ab8da-d6f8-5b6f-86e8-c31592e4c53c', '62e4bb3f-4ec4-5f4b-a5ed-493f1016236b', 1, 925.6000, 925.60, 'Known', '2c8d835e-8af1-5875-bd94-e91f1eb0b5b4', '2026-08-15T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-15T14:15:00+05:30'::timestamptz
    WHERE Id = '1ff5456a-cc93-5030-9a03-805dc0ee98c0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '75d9a207-35e4-5493-8990-9c8a17ac6903', '1ff5456a-cc93-5030-9a03-805dc0ee98c0', 'Cash', 'TXN-MAIN-SEED-0045', 1963.80, 'Completed', '2026-08-15T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'ede43789-f023-529e-b428-b547113c6cd5', '2026-08-15T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1963.80, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '1ff5456a-cc93-5030-9a03-805dc0ee98c0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('02ccdad5-36d6-5cf4-82fb-7ef9db3bbf9c', v_main_center, 'JE-INV-MAIN-SEED-0046', '2026-09-16'::date, 'InvoiceIssue', 'ccc984b3-2410-53bb-9b4f-127adce80541', 'Invoice MAIN-SEED-0046', 472.00, 472.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ad494ea8-2495-57ec-bf40-cc7e02d24826', '02ccdad5-36d6-5cf4-82fb-7ef9db3bbf9c', 1, v_acc_ar, 472.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f9edfbab-b240-5d72-b637-c23243d9cfdb', '02ccdad5-36d6-5cf4-82fb-7ef9db3bbf9c', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75500d1c-8772-56d4-af9a-c3e9ba3e13fe', '02ccdad5-36d6-5cf4-82fb-7ef9db3bbf9c', 3, v_acc_out_tax, 0.00, 72.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('60b83960-1bfb-59f9-a203-856538970e5d', v_main_center, 'JE-PAY-MAIN-SEED-0046', '2026-09-16'::date, 'CustomerPayment', '6804d4df-a206-5bea-adc3-5ab2a4658b34', 'Payment MAIN-SEED-0046', 472.00, 472.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d47914e7-efcc-58b8-865c-f866dd35c3f6', '60b83960-1bfb-59f9-a203-856538970e5d', 1, v_acc_upi, 472.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2b0806f4-78c7-5e15-ac67-487422b8c53f', '60b83960-1bfb-59f9-a203-856538970e5d', 2, v_acc_ar, 0.00, 472.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ccc984b3-2410-53bb-9b4f-127adce80541') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ccc984b3-2410-53bb-9b4f-127adce80541', '60f089bf-4de2-5f6e-a41e-cad0a6085329', v_main_center, 'MAIN-SEED-0046', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 400.00, 0.00, 400.00,
        36.00, 36.00, 0.00, 72.00, 472.00, 0.00, 472.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '02ccdad5-36d6-5cf4-82fb-7ef9db3bbf9c', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '287e19de-11c6-5e1b-a285-7f4380c2c6dc', 'ccc984b3-2410-53bb-9b4f-127adce80541', 'Service', 'Pedal & Cleat Servicing', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b7008d9a-36dd-5e62-a575-a11205d74770', 'ccc984b3-2410-53bb-9b4f-127adce80541', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-16T15:15:00+05:30'::timestamptz
    WHERE Id = 'ccc984b3-2410-53bb-9b4f-127adce80541' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6804d4df-a206-5bea-adc3-5ab2a4658b34', 'ccc984b3-2410-53bb-9b4f-127adce80541', 'UPI', 'TXN-MAIN-SEED-0046', 472.00, 'Completed', '2026-09-16T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '60b83960-1bfb-59f9-a203-856538970e5d', '2026-09-16T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 472.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ccc984b3-2410-53bb-9b4f-127adce80541' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d941392a-c6be-53b7-a332-b3088126c852', v_main_center, 'JE-INV-MAIN-SEED-0047', '2026-10-18'::date, 'InvoiceIssue', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'Invoice MAIN-SEED-0047', 1029.86, 1029.86, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e87d0fdc-8133-5687-b4fa-4f0122289dd5', 'd941392a-c6be-53b7-a332-b3088126c852', 1, v_acc_ar, 810.52, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('87209fd0-812b-5e4c-a260-3ece0657de8e', 'd941392a-c6be-53b7-a332-b3088126c852', 2, v_acc_svc_rev, 0.00, 299.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fcbd720d-d1b5-5772-9bb3-b733961e327a', 'd941392a-c6be-53b7-a332-b3088126c852', 3, v_acc_part_rev, 0.00, 400.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bf244f2c-07d7-539f-8993-c302d0e6e6e4', 'd941392a-c6be-53b7-a332-b3088126c852', 4, v_acc_out_tax, 0.00, 111.52, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0144cfc1-786f-5974-ab84-0a36104fd4d0', 'd941392a-c6be-53b7-a332-b3088126c852', 5, v_acc_cogs, 219.34, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4e430b2f-2644-5b9b-848f-28fb7411820f', 'd941392a-c6be-53b7-a332-b3088126c852', 6, v_acc_wip, 0.00, 219.34, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4566d435-0c84-5719-8f05-0fd93f854555', v_main_center, 'JE-PAY-MAIN-SEED-0047', '2026-10-18'::date, 'CustomerPayment', '0d66e61e-a56a-541e-82fd-499b99859c80', 'Payment MAIN-SEED-0047', 810.52, 810.52, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b3dcdc55-f80a-5d3a-b1b9-b32d6a03d747', '4566d435-0c84-5719-8f05-0fd93f854555', 1, v_acc_cash, 810.52, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b637376b-d8bb-5946-8706-7b16119cfd8f', '4566d435-0c84-5719-8f05-0fd93f854555', 2, v_acc_ar, 0.00, 810.52, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '087d9437-5fb3-5b28-bb47-90d1cd15e1f4') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', v_main_center, 'MAIN-SEED-0047', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 699.00, 0.00, 699.00,
        55.76, 55.76, 0.00, 111.52, 810.52, 0.00, 810.52,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'd941392a-c6be-53b7-a332-b3088126c852', 'd941392a-c6be-53b7-a332-b3088126c852',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9c367aa8-a0b1-5e49-a6b7-69d65ea1e501', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6385864d-2bb7-5b4d-b1b6-b1919544fbdb', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'Part', 'Stainless Brake Inner Cable', '8714', 1, 110.00, 0.00, 110.00,
        5.00, 2.75, 2.75, 0.00, 115.50,
        '016241b2-5c37-54f1-8573-28aa81d90b2a', NULL, 'ac9cb6bc-395e-5372-8c23-ab30480c6ebb',
        'd974c903-a6ee-585b-b6fb-36e279e9e1f5', 48.1500, 48.15,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3ecf4d1f-0764-52e5-b701-44431599f2c1', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', '6385864d-2bb7-5b4d-b1b6-b1919544fbdb', 'fdc462d7-f1e7-5920-ac20-7207ae820a94', 1, 48.1500, 48.15, 'Known', 'd941392a-c6be-53b7-a332-b3088126c852', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '836109f3-bd7c-586e-8d09-8cb02883fc75', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'Part', 'Inner Tube 27.5x2.1-2.35 Presta', '4013', 1, 290.00, 0.00, 290.00,
        18.00, 26.10, 26.10, 0.00, 342.20,
        'c05d0962-740f-5c43-909f-4373da9e3b5f', NULL, '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd',
        '4b7544f4-8da0-5bc0-af53-1eabb765e68c', 171.1875, 171.19,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'bcaea6d9-897c-55ca-9041-34284a0d3bc0', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', '836109f3-bd7c-586e-8d09-8cb02883fc75', 'b9a240ca-f008-5bd5-8561-09b19327615a', 1, 171.1875, 171.19, 'Known', 'd941392a-c6be-53b7-a332-b3088126c852', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-18T16:15:00+05:30'::timestamptz
    WHERE Id = '087d9437-5fb3-5b28-bb47-90d1cd15e1f4' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '0d66e61e-a56a-541e-82fd-499b99859c80', '087d9437-5fb3-5b28-bb47-90d1cd15e1f4', 'Cash', 'TXN-MAIN-SEED-0047', 810.52, 'Completed', '2026-10-18T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4566d435-0c84-5719-8f05-0fd93f854555', '2026-10-18T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 810.52, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '087d9437-5fb3-5b28-bb47-90d1cd15e1f4' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a2c643bf-efeb-593c-9e1d-30ec909a7060', v_main_center, 'JE-INV-MAIN-SEED-0048', '2026-11-19'::date, 'InvoiceIssue', 'e36114bd-eb86-5278-bc43-30d42b0cec96', 'Invoice MAIN-SEED-0048', 1449.54, 1449.54, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2fb1c421-6a62-5443-b263-d395f96c6c0d', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 1, v_acc_ar, 1318.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a1e63605-1293-593f-a9e1-3cf754615edb', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 2, v_acc_svc_rev, 0.00, 880.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f747758-7e3a-54cf-88b5-d78d04a58c00', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 3, v_acc_part_rev, 0.00, 250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('281a40bf-e46f-531b-b05f-99336ff3bbcf', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 4, v_acc_out_tax, 0.00, 188.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('28d341f7-d09a-53f3-b536-4bbfb6e1cf9a', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 5, v_acc_cogs, 131.14, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('12cc9f03-79ec-5d72-ab2c-1367edd0f909', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 6, v_acc_wip, 0.00, 131.14, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ec076082-c3b6-5b0a-a709-957a0e3fbe90', v_main_center, 'JE-PAY-MAIN-SEED-0048', '2026-11-19'::date, 'CustomerPayment', '1bf5b7d9-6c8b-5a94-b21c-6468e77c13e0', 'Payment MAIN-SEED-0048', 1318.40, 1318.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('073e4fb3-fafe-5129-91c2-fd1f9a96ad2a', 'ec076082-c3b6-5b0a-a709-957a0e3fbe90', 1, v_acc_upi, 1318.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('06ce1b42-ac62-5147-bfeb-464f14f94a59', 'ec076082-c3b6-5b0a-a709-957a0e3fbe90', 2, v_acc_ar, 0.00, 1318.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'e36114bd-eb86-5278-bc43-30d42b0cec96') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'e36114bd-eb86-5278-bc43-30d42b0cec96', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', v_main_center, 'MAIN-SEED-0048', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1180.00, 50.00, 1130.00,
        94.20, 94.20, 0.00, 188.40, 1318.40, 0.00, 1318.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a2c643bf-efeb-593c-9e1d-30ec909a7060', 'a2c643bf-efeb-593c-9e1d-30ec909a7060',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0048',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f0543762-1427-5c80-9b39-1a738c54095b', 'e36114bd-eb86-5278-bc43-30d42b0cec96', 'Service', 'E-Bike Firmware & Sensor Check', '998729', 1, 650.00, 50.00, 600.00,
        18.00, 54.00, 54.00, 0.00, 708.00,
        NULL, 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1f31a4b0-47ce-5c3d-a951-4be417762228', 'e36114bd-eb86-5278-bc43-30d42b0cec96', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6958a5fe-c532-53db-9d1a-be9bb147c7e6', 'e36114bd-eb86-5278-bc43-30d42b0cec96', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, 'daaea3cd-c934-5902-8b96-861011dc558f',
        'bf772eab-1ba8-5a00-b709-01e4f2638076', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '1194a3a2-432d-5303-aecd-3f214d2a7e4f', 'e36114bd-eb86-5278-bc43-30d42b0cec96', '6958a5fe-c532-53db-9d1a-be9bb147c7e6', '1077b5da-69cf-5fc9-82ac-b5ef2bd25a04', 1, 131.1360, 131.14, 'Known', 'a2c643bf-efeb-593c-9e1d-30ec909a7060', '2026-11-19T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-19T17:15:00+05:30'::timestamptz
    WHERE Id = 'e36114bd-eb86-5278-bc43-30d42b0cec96' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '1bf5b7d9-6c8b-5a94-b21c-6468e77c13e0', 'e36114bd-eb86-5278-bc43-30d42b0cec96', 'UPI', 'TXN-MAIN-SEED-0048', 1318.40, 'Completed', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'ec076082-c3b6-5b0a-a709-957a0e3fbe90', '2026-11-19T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1318.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'e36114bd-eb86-5278-bc43-30d42b0cec96' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('056709ed-28c9-50d8-8ebd-9ec8594269ce', v_main_center, 'JE-INV-MAIN-SEED-0049', '2026-07-10'::date, 'InvoiceIssue', 'f2611b7b-6288-5cd1-b600-a3e345fc47eb', 'Invoice MAIN-SEED-0049', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d56d5832-4c4e-5ae7-a61e-356fc374243a', '056709ed-28c9-50d8-8ebd-9ec8594269ce', 1, v_acc_ar, 789.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e6be2b7a-7eac-5ffc-b3f0-bdc3dc2b9cc0', '056709ed-28c9-50d8-8ebd-9ec8594269ce', 2, v_acc_svc_rev, 0.00, 669.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b3aeaa36-1d0c-54a9-9721-8c014ed9583e', '056709ed-28c9-50d8-8ebd-9ec8594269ce', 3, v_acc_out_tax, 0.00, 120.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2fb27cda-f9ae-5399-862f-19cb1a361dbf', v_main_center, 'JE-PAY-MAIN-SEED-0049', '2026-07-10'::date, 'CustomerPayment', 'a61d1410-4e45-5b7d-9265-493e2c01cfad', 'Payment MAIN-SEED-0049', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2fc5a7b9-8b1d-5b82-9d5c-afa8a6c692ae', '2fb27cda-f9ae-5399-862f-19cb1a361dbf', 1, v_acc_cash, 789.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ebc78f48-f5e8-5a51-9cdf-3cef9e6246e2', '2fb27cda-f9ae-5399-862f-19cb1a361dbf', 2, v_acc_ar, 0.00, 789.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'f2611b7b-6288-5cd1-b600-a3e345fc47eb') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'f2611b7b-6288-5cd1-b600-a3e345fc47eb', 'a2b9510b-f557-5503-9065-fbdb52c26821', v_main_center, 'MAIN-SEED-0049', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 669.00, 0.00, 669.00,
        60.21, 60.21, 0.00, 120.42, 789.42, 0.00, 789.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '056709ed-28c9-50d8-8ebd-9ec8594269ce', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '38390967-a9ef-5857-9b90-a056124cde96', 'f2611b7b-6288-5cd1-b600-a3e345fc47eb', 'Service', 'Basic Tune-Up', '998729', 1, 349.00, 0.00, 349.00,
        18.00, 31.41, 31.41, 0.00, 411.82,
        NULL, 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '69296a15-252e-5e49-aef2-18247d3fad8c', 'f2611b7b-6288-5cd1-b600-a3e345fc47eb', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-10T13:15:00+05:30'::timestamptz
    WHERE Id = 'f2611b7b-6288-5cd1-b600-a3e345fc47eb' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a61d1410-4e45-5b7d-9265-493e2c01cfad', 'f2611b7b-6288-5cd1-b600-a3e345fc47eb', 'Cash', 'TXN-MAIN-SEED-0049', 789.42, 'Completed', '2026-07-10T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2fb27cda-f9ae-5399-862f-19cb1a361dbf', '2026-07-10T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 789.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'f2611b7b-6288-5cd1-b600-a3e345fc47eb' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('84af6861-41fb-50e3-80ff-ae78527264e7', v_main_center, 'JE-INV-MAIN-SEED-0050', '2026-08-11'::date, 'InvoiceIssue', 'c73d936e-282a-50dd-82a4-77b00253a1b0', 'Invoice MAIN-SEED-0050', 6690.57, 6690.57, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14c977f8-ac2b-55c8-919e-614abf281808', '84af6861-41fb-50e3-80ff-ae78527264e7', 1, v_acc_ar, 4511.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fbea4236-d163-53d7-af59-6ce9324e8abf', '84af6861-41fb-50e3-80ff-ae78527264e7', 2, v_acc_svc_rev, 0.00, 549.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('27fce4ab-cfd8-5bf1-89dd-518aa208da8d', '84af6861-41fb-50e3-80ff-ae78527264e7', 3, v_acc_part_rev, 0.00, 3450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4c9d36c2-92d2-5884-9841-4c3e50aa5820', '84af6861-41fb-50e3-80ff-ae78527264e7', 4, v_acc_out_tax, 0.00, 512.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fde8e00e-b188-5220-8c6c-c1fcbfd7c656', '84af6861-41fb-50e3-80ff-ae78527264e7', 5, v_acc_cogs, 2178.75, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6e4b0bfe-0cad-5ed1-8e31-3ec64a68c867', '84af6861-41fb-50e3-80ff-ae78527264e7', 6, v_acc_wip, 0.00, 2178.75, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f369eaf2-7a87-586f-a648-2695063696c9', v_main_center, 'JE-PAY-MAIN-SEED-0050', '2026-08-11'::date, 'CustomerPayment', '327525ef-c36d-5057-9f8e-22ff97d6602d', 'Payment MAIN-SEED-0050', 4511.82, 4511.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('286bc48a-a3cd-57f3-a2aa-790c072a95c4', 'f369eaf2-7a87-586f-a648-2695063696c9', 1, v_acc_upi, 4511.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57713b51-a774-5ddc-b000-77752e37b700', 'f369eaf2-7a87-586f-a648-2695063696c9', 2, v_acc_ar, 0.00, 4511.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c73d936e-282a-50dd-82a4-77b00253a1b0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c73d936e-282a-50dd-82a4-77b00253a1b0', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', v_main_center, 'MAIN-SEED-0050', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3999.00, 0.00, 3999.00,
        256.41, 256.41, 0.00, 512.82, 4511.82, 0.00, 4511.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '84af6861-41fb-50e3-80ff-ae78527264e7', '84af6861-41fb-50e3-80ff-ae78527264e7',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7aacece1-b3e1-5e1b-8695-a05ae0ccca7a', 'c73d936e-282a-50dd-82a4-77b00253a1b0', 'Service', 'General Bicycle Service', '998729', 1, 549.00, 0.00, 549.00,
        18.00, 49.41, 49.41, 0.00, 647.82,
        NULL, '97045b1d-ff9f-58ec-b273-4c8aa549828d', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f8312a98-fac4-5ad4-b2c7-aab8ef2696ba', 'c73d936e-282a-50dd-82a4-77b00253a1b0', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, 'adda5b2e-85f5-5413-ace6-f2a053bc6fc1',
        'e33fa749-430a-5776-a4ec-3e79c805d2ec', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '247fc9d8-81ac-596b-bc3a-bb6c91b6834c', 'c73d936e-282a-50dd-82a4-77b00253a1b0', 'f8312a98-fac4-5ad4-b2c7-aab8ef2696ba', '0e46342a-256c-53b9-9aa7-1394dd4f731d', 1, 2178.7500, 2178.75, 'Known', '84af6861-41fb-50e3-80ff-ae78527264e7', '2026-08-11T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-11T14:15:00+05:30'::timestamptz
    WHERE Id = 'c73d936e-282a-50dd-82a4-77b00253a1b0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '327525ef-c36d-5057-9f8e-22ff97d6602d', 'c73d936e-282a-50dd-82a4-77b00253a1b0', 'UPI', 'TXN-MAIN-SEED-0050', 4511.82, 'Completed', '2026-08-11T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'f369eaf2-7a87-586f-a648-2695063696c9', '2026-08-11T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4511.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c73d936e-282a-50dd-82a4-77b00253a1b0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('974f6300-d305-5321-9e0a-b0cfbccf5f8c', v_main_center, 'JE-INV-MAIN-SEED-0051', '2026-09-12'::date, 'InvoiceIssue', '204f2d55-156b-5839-ac11-0605740409e9', 'Invoice MAIN-SEED-0051', 1447.02, 1447.02, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14f570cf-91d7-5d7a-bcc1-e5a14d74d959', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 1, v_acc_ar, 1167.02, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f8e2e427-f464-5853-92d0-d010684fd9a6', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 2, v_acc_svc_rev, 0.00, 469.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d43153c6-a43b-57fb-b33b-e11a40964dae', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 3, v_acc_part_rev, 0.00, 520.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e98dd05e-0015-5e91-865d-6998848c24e6', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 4, v_acc_out_tax, 0.00, 178.02, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('89c6b7be-cd65-546c-9abb-67d202fc0661', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 5, v_acc_cogs, 280.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5e0958a3-87af-5b3c-beb9-22a532621a58', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', 6, v_acc_wip, 0.00, 280.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8a33502e-1e50-55aa-a365-327478771d0e', v_main_center, 'JE-PAY-MAIN-SEED-0051', '2026-09-12'::date, 'CustomerPayment', 'e79b2028-88bb-5eda-9c4c-fb10f8e37c4f', 'Payment MAIN-SEED-0051', 1167.02, 1167.02, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('91c46ffd-6b20-5f51-aefc-64e1a46f025a', '8a33502e-1e50-55aa-a365-327478771d0e', 1, v_acc_cash, 1167.02, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('21d63b08-e766-5d07-b0ad-6b0b6c61730a', '8a33502e-1e50-55aa-a365-327478771d0e', 2, v_acc_ar, 0.00, 1167.02, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '204f2d55-156b-5839-ac11-0605740409e9') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '204f2d55-156b-5839-ac11-0605740409e9', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', v_main_center, 'MAIN-SEED-0051', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 989.00, 0.00, 989.00,
        89.01, 89.01, 0.00, 178.02, 1167.02, 0.00, 1167.02,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '974f6300-d305-5321-9e0a-b0cfbccf5f8c', '974f6300-d305-5321-9e0a-b0cfbccf5f8c',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e1dc60c8-b5c5-5fca-bd3f-b417b830e406', '204f2d55-156b-5839-ac11-0605740409e9', 'Service', 'Mechanical Brake Adjustment', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '4a101f91-beee-5d84-9646-12b6d2fa398c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e6519d26-e488-5943-a83e-a2951835fd9c', '204f2d55-156b-5839-ac11-0605740409e9', 'Service', 'Chain Cleaning & Lubrication', '998729', 1, 249.00, 0.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ec5cbd79-83d2-5167-b12a-cf0ce29ff4f4', '204f2d55-156b-5839-ac11-0605740409e9', 'Part', 'Integrated Headset Bearing 41.8mm', '8482', 1, 520.00, 0.00, 520.00,
        18.00, 46.80, 46.80, 0.00, 613.60,
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', NULL, '5aeefc2b-71c5-5826-b223-a79c932a7161',
        '2ef950b1-4d74-5afc-bb29-724a36bf56bf', 280.0000, 280.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '6512aa45-a062-5abd-b37e-dca5bc857c3c', '204f2d55-156b-5839-ac11-0605740409e9', 'ec5cbd79-83d2-5167-b12a-cf0ce29ff4f4', '6dab69ea-4ec9-524c-92b4-3baa2bffed27', 1, 280.0000, 280.00, 'Known', '974f6300-d305-5321-9e0a-b0cfbccf5f8c', '2026-09-12T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-12T15:15:00+05:30'::timestamptz
    WHERE Id = '204f2d55-156b-5839-ac11-0605740409e9' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e79b2028-88bb-5eda-9c4c-fb10f8e37c4f', '204f2d55-156b-5839-ac11-0605740409e9', 'Cash', 'TXN-MAIN-SEED-0051', 1167.02, 'Completed', '2026-09-12T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '8a33502e-1e50-55aa-a365-327478771d0e', '2026-09-12T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1167.02, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '204f2d55-156b-5839-ac11-0605740409e9' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b425282b-5837-5eb9-a2c6-2da08c68d8d7', v_main_center, 'JE-INV-MAIN-SEED-0052', '2026-10-14'::date, 'InvoiceIssue', 'ea593968-a538-5102-8328-7f36b522adc0', 'Invoice MAIN-SEED-0052', 3744.40, 3744.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cdbf837b-46ca-511f-b19f-700634c1fb2b', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 1, v_acc_ar, 2564.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ef29ef72-3929-57d4-b0b6-3ee4fd922ec7', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 2, v_acc_svc_rev, 0.00, 180.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50cd7c46-0e35-516c-9d9f-85b134de035d', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 3, v_acc_part_rev, 0.00, 2100.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8390ecab-53d1-5401-8624-7af51f79bc97', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 4, v_acc_out_tax, 0.00, 284.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d4c7e2c8-316d-5f48-bbae-e5192ed3e9a5', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 5, v_acc_cogs, 1180.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c7353c9a-fc95-54d0-8be7-024e0ae1e3e4', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 6, v_acc_wip, 0.00, 1180.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e9102783-5be0-596e-989f-e6a8289c1a62', v_main_center, 'JE-PAY-MAIN-SEED-0052', '2026-10-14'::date, 'CustomerPayment', 'c9fe828c-0b7e-59e8-9728-731f631d95b0', 'Payment MAIN-SEED-0052', 2564.40, 2564.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('31ebdc7b-0fad-5812-a05f-88945d977d20', 'e9102783-5be0-596e-989f-e6a8289c1a62', 1, v_acc_upi, 2564.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56cd9077-f66d-5128-9b51-3748e961b303', 'e9102783-5be0-596e-989f-e6a8289c1a62', 2, v_acc_ar, 0.00, 2564.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ea593968-a538-5102-8328-7f36b522adc0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ea593968-a538-5102-8328-7f36b522adc0', 'b306de4e-6d00-5233-906d-b7102781bf13', v_main_center, 'MAIN-SEED-0052', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2280.00, 0.00, 2280.00,
        142.20, 142.20, 0.00, 284.40, 2564.40, 0.00, 2564.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'aca02d33-c129-5acb-9cd5-b09717033df0', 'ea593968-a538-5102-8328-7f36b522adc0', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3fe5ed90-2880-5cdd-bba2-8fdf6e82571f', 'ea593968-a538-5102-8328-7f36b522adc0', 'Part', 'Alloy Platform Flat Pedals (Pair)', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '0e68cf8c-a92e-55d8-b988-bf59058edef2', NULL, 'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb',
        'a09342aa-13ff-5cd9-bed3-fdb82423892b', 460.0000, 460.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '2bc05c3f-19ee-5933-b8eb-658268ef8385', 'ea593968-a538-5102-8328-7f36b522adc0', '3fe5ed90-2880-5cdd-bba2-8fdf6e82571f', '7de26f4e-f124-5115-86ac-4ec3fd6830f8', 1, 460.0000, 460.00, 'Known', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8a519e01-c588-5fde-ac95-efa0376b758b', 'ea593968-a538-5102-8328-7f36b522adc0', 'Part', '180mm Centerlock Brake Rotor', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', NULL, 'f437ffa3-95cb-5841-9e76-925e4723d083',
        'd70b9d8f-9b13-58eb-857c-7af95e58d2e7', 720.0000, 720.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '1e3efce4-65d2-524f-8849-3f128032a42c', 'ea593968-a538-5102-8328-7f36b522adc0', '8a519e01-c588-5fde-ac95-efa0376b758b', '7f0a8e7d-d08e-599b-83e1-b4b1e3ddb1aa', 1, 720.0000, 720.00, 'Known', 'b425282b-5837-5eb9-a2c6-2da08c68d8d7', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-14T16:15:00+05:30'::timestamptz
    WHERE Id = 'ea593968-a538-5102-8328-7f36b522adc0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c9fe828c-0b7e-59e8-9728-731f631d95b0', 'ea593968-a538-5102-8328-7f36b522adc0', 'UPI', 'TXN-MAIN-SEED-0052', 2564.40, 'Completed', '2026-10-14T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'e9102783-5be0-596e-989f-e6a8289c1a62', '2026-10-14T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2564.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ea593968-a538-5102-8328-7f36b522adc0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5c08387f-b9c9-5c15-9d1b-60099139d4b4', v_main_center, 'JE-INV-MAIN-SEED-0053', '2026-12-17'::date, 'InvoiceIssue', 'be72064a-c1b4-578b-b5b9-fc446d9b2de4', 'Invoice MAIN-SEED-0053', 1091.40, 1091.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b863d11d-d18f-55d3-9770-2df4eb9ee16e', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 1, v_acc_ar, 861.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('de85ec96-0c6b-526a-9871-684fa56096e5', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 2, v_acc_svc_rev, 0.00, 280.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f711111-7fe3-562c-892a-de0daedcf9b8', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 3, v_acc_part_rev, 0.00, 450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e42fe312-93cd-5a6d-88b5-b9183e4cced7', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 4, v_acc_out_tax, 0.00, 131.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('89040b7c-37f3-539d-b7b7-66467c60afef', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 5, v_acc_cogs, 230.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('67f83d7a-9795-5b6a-b053-465f6c4667e8', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', 6, v_acc_wip, 0.00, 230.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8fcebb65-624e-5268-9909-c756178bd799', v_main_center, 'JE-PAY-MAIN-SEED-0053', '2026-12-17'::date, 'CustomerPayment', '124fb533-38a5-57bc-b23e-b5ccdc7a40bf', 'Payment MAIN-SEED-0053', 861.40, 861.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('316e29fe-94be-51c7-bb9a-1a658e5cb151', '8fcebb65-624e-5268-9909-c756178bd799', 1, v_acc_cash, 861.40, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eaa32fd7-b8f4-5799-ba7e-77b1bced20dd', '8fcebb65-624e-5268-9909-c756178bd799', 2, v_acc_ar, 0.00, 861.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'be72064a-c1b4-578b-b5b9-fc446d9b2de4') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'be72064a-c1b4-578b-b5b9-fc446d9b2de4', '24f71e42-3db3-579c-b209-95c3134fea51', v_main_center, 'MAIN-SEED-0053', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 730.00, 0.00, 730.00,
        65.70, 65.70, 0.00, 131.40, 861.40, 0.00, 861.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '5c08387f-b9c9-5c15-9d1b-60099139d4b4', '5c08387f-b9c9-5c15-9d1b-60099139d4b4',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'fcc571bd-031b-500c-b9a0-b11e27019bf4', 'be72064a-c1b4-578b-b5b9-fc446d9b2de4', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9e3cf1c9-0e1a-5df1-9b6f-00d4c787a45d', 'be72064a-c1b4-578b-b5b9-fc446d9b2de4', 'Part', 'Wet Weather Ceramic Chain Lube 120ml', '2710', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        '95293448-aa67-53bc-9d84-6bb4a162197d', NULL, '020aa92d-a9a7-5ca8-a78b-3cbcb39df676',
        '9bdd3e58-a80c-5a8d-b44d-ac366055494d', 230.0000, 230.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '7b696a35-bfdd-5a5d-b398-090d1415bde3', 'be72064a-c1b4-578b-b5b9-fc446d9b2de4', '9e3cf1c9-0e1a-5df1-9b6f-00d4c787a45d', 'ba3959d5-e7e4-59d0-8b86-403df0f76009', 1, 230.0000, 230.00, 'Known', '5c08387f-b9c9-5c15-9d1b-60099139d4b4', '2026-12-17T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-17T18:15:00+05:30'::timestamptz
    WHERE Id = 'be72064a-c1b4-578b-b5b9-fc446d9b2de4' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '124fb533-38a5-57bc-b23e-b5ccdc7a40bf', 'be72064a-c1b4-578b-b5b9-fc446d9b2de4', 'Cash', 'TXN-MAIN-SEED-0053', 861.40, 'Completed', '2026-12-17T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '8fcebb65-624e-5268-9909-c756178bd799', '2026-12-17T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 861.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'be72064a-c1b4-578b-b5b9-fc446d9b2de4' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('57f46e8b-2352-5bcf-89cf-6fccdefe0325', v_main_center, 'JE-INV-MAIN-SEED-0054', '2026-07-11'::date, 'InvoiceIssue', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'Invoice MAIN-SEED-0054', 2479.54, 2479.54, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ed80a76e-85fa-5eaf-b53c-4a933f5c316b', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 1, v_acc_ar, 1937.22, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1359f327-f1ff-5bb3-9538-826eb7b03da2', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 2, v_acc_svc_rev, 0.00, 699.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('548009d4-ec50-5fd8-8df6-5d63af41ce06', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 3, v_acc_part_rev, 0.00, 960.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('45202511-3974-5e2e-951e-56b35f4b0544', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 4, v_acc_out_tax, 0.00, 278.22, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('28908d69-b293-5b43-ae09-024e2ce1d273', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 5, v_acc_cogs, 542.32, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('87fcf248-31e0-5225-af93-dede7a65bb10', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', 6, v_acc_wip, 0.00, 542.32, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('628c30ad-4693-5a07-8b18-2778705c0793', v_main_center, 'JE-PAY-MAIN-SEED-0054', '2026-07-11'::date, 'CustomerPayment', 'a8744656-17f0-51a1-84d2-ef173495f887', 'Payment MAIN-SEED-0054', 1937.22, 1937.22, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fb745493-1f2b-5a80-a1cb-e54be7146ff3', '628c30ad-4693-5a07-8b18-2778705c0793', 1, v_acc_upi, 1937.22, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cd2cb7da-cd8a-5894-9a88-e4d5fa31de74', '628c30ad-4693-5a07-8b18-2778705c0793', 2, v_acc_ar, 0.00, 1937.22, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '3d92686a-a027-5853-b96c-b9ea150a9d61') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '3d92686a-a027-5853-b96c-b9ea150a9d61', '4232e966-5baf-5c08-85dc-0f683d675b20', v_main_center, 'MAIN-SEED-0054', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1709.00, 50.00, 1659.00,
        139.11, 139.11, 0.00, 278.22, 1937.22, 0.00, 1937.22,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '57f46e8b-2352-5bcf-89cf-6fccdefe0325', '57f46e8b-2352-5bcf-89cf-6fccdefe0325',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0054',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2f96b78a-8494-58f7-8a28-eb74a5ff201d', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'Service', 'Gear Tuning & Derailleur Indexing', '998729', 1, 299.00, 50.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1494d496-1e91-5788-820d-a071d70e6883', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd69fead1-dabd-517a-9f38-4bc008522808', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'Part', 'Tubeless Tyre Sealant 250ml', '3824', 1, 620.00, 0.00, 620.00,
        18.00, 55.80, 55.80, 0.00, 731.60,
        '282a52e2-2d32-5886-bd83-06cb00cb701d', NULL, '99e22b50-0752-5189-9475-a2568491dd7c',
        'ec1b38a4-d03b-5db6-b39d-e7320c79b13c', 340.0000, 340.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e8fe79ba-0c15-561e-8b57-6d1d1934a53b', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'd69fead1-dabd-517a-9f38-4bc008522808', 'eedf91d2-00e2-5b32-87cc-ebfce156e19e', 1, 340.0000, 340.00, 'Known', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '31c3f36f-e991-5b9e-b717-0f3a149f0847', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'Part', 'Single-Speed Heavy Duty Chain', '8714', 1, 340.00, 0.00, 340.00,
        12.00, 20.40, 20.40, 0.00, 380.80,
        '42451a74-1791-56ae-86d0-182750052a3c', NULL, 'd48412fe-a1ef-57c1-b813-a331bc7e6dfc',
        '2ff20291-c759-52d7-a90c-dee087f8b23a', 202.3230, 202.32,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'c120593f-9c45-59b4-8add-f373b43f9440', '3d92686a-a027-5853-b96c-b9ea150a9d61', '31c3f36f-e991-5b9e-b717-0f3a149f0847', '498b1b73-0dc8-50bc-b8f0-a33d5b60dd23', 1, 202.3230, 202.32, 'Known', '57f46e8b-2352-5bcf-89cf-6fccdefe0325', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-11T13:15:00+05:30'::timestamptz
    WHERE Id = '3d92686a-a027-5853-b96c-b9ea150a9d61' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a8744656-17f0-51a1-84d2-ef173495f887', '3d92686a-a027-5853-b96c-b9ea150a9d61', 'UPI', 'TXN-MAIN-SEED-0054', 1937.22, 'Completed', '2026-07-11T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '628c30ad-4693-5a07-8b18-2778705c0793', '2026-07-11T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1937.22, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '3d92686a-a027-5853-b96c-b9ea150a9d61' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('976be52b-13bc-5cba-80ff-8036d4f7b628', v_main_center, 'JE-INV-MAIN-SEED-0055', '2026-08-12'::date, 'InvoiceIssue', '5526dde3-b00a-52a6-b5e1-e112a762ceb0', 'Invoice MAIN-SEED-0055', 2568.00, 2568.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e1ba8cba-a624-55be-bf84-a7824b6f4cfe', '976be52b-13bc-5cba-80ff-8036d4f7b628', 1, v_acc_ar, 1777.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fb1a71fa-d846-5bef-b8c3-08a2014d26dd', '976be52b-13bc-5cba-80ff-8036d4f7b628', 2, v_acc_svc_rev, 0.00, 320.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('241436b8-9161-5300-b27d-d04747100965', '976be52b-13bc-5cba-80ff-8036d4f7b628', 3, v_acc_part_rev, 0.00, 1250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0f17bcbf-1782-5faa-82d3-d28e13d869c7', '976be52b-13bc-5cba-80ff-8036d4f7b628', 4, v_acc_out_tax, 0.00, 207.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a81038b9-97ab-53c7-8729-f55325837589', '976be52b-13bc-5cba-80ff-8036d4f7b628', 5, v_acc_cogs, 790.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3d875440-6280-5aec-8d7e-91bb23e2090e', '976be52b-13bc-5cba-80ff-8036d4f7b628', 6, v_acc_wip, 0.00, 790.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d950a9e0-99fa-5a82-a684-78ce5dee0ef2', v_main_center, 'JE-PAY-MAIN-SEED-0055', '2026-08-12'::date, 'CustomerPayment', '6975ceda-cbc2-5c59-b596-01aafdbbb76d', 'Payment MAIN-SEED-0055', 1777.60, 1777.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c4b6e1f-66fe-5b37-8982-be6c91070332', 'd950a9e0-99fa-5a82-a684-78ce5dee0ef2', 1, v_acc_cash, 1777.60, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe751bfa-f88d-58f0-ace6-f6fd0c1cc3b8', 'd950a9e0-99fa-5a82-a684-78ce5dee0ef2', 2, v_acc_ar, 0.00, 1777.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '5526dde3-b00a-52a6-b5e1-e112a762ceb0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '5526dde3-b00a-52a6-b5e1-e112a762ceb0', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', v_main_center, 'MAIN-SEED-0055', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1570.00, 0.00, 1570.00,
        103.80, 103.80, 0.00, 207.60, 1777.60, 0.00, 1777.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '976be52b-13bc-5cba-80ff-8036d4f7b628', '976be52b-13bc-5cba-80ff-8036d4f7b628',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '570b7ebb-62ea-5fb8-95c1-c9961771863a', '5526dde3-b00a-52a6-b5e1-e112a762ceb0', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9d6c8c8d-2405-514f-b49d-b4edba28df31', '5526dde3-b00a-52a6-b5e1-e112a762ceb0', 'Part', '10-Speed Bicycle Chain with Master Link', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', NULL, '3172ee26-b97a-5eb0-88d5-c52bc8223d35',
        '8f7b71b2-a1e8-51d5-a878-fe8ece30e489', 790.4000, 790.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '25dec86d-b4b8-54bd-a72a-301e12c54c9e', '5526dde3-b00a-52a6-b5e1-e112a762ceb0', '9d6c8c8d-2405-514f-b49d-b4edba28df31', '09efeafc-3ad9-5e99-b3ba-4171456d067b', 1, 790.4000, 790.40, 'Known', '976be52b-13bc-5cba-80ff-8036d4f7b628', '2026-08-12T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-12T14:15:00+05:30'::timestamptz
    WHERE Id = '5526dde3-b00a-52a6-b5e1-e112a762ceb0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6975ceda-cbc2-5c59-b596-01aafdbbb76d', '5526dde3-b00a-52a6-b5e1-e112a762ceb0', 'Cash', 'TXN-MAIN-SEED-0055', 1777.60, 'Completed', '2026-08-12T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'd950a9e0-99fa-5a82-a684-78ce5dee0ef2', '2026-08-12T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1777.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '5526dde3-b00a-52a6-b5e1-e112a762ceb0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6e93e4aa-41e9-5c54-8a58-6755c7b31d4c', v_main_center, 'JE-INV-MAIN-SEED-0056', '2026-09-13'::date, 'InvoiceIssue', '456e2bd5-462b-5aa5-bd57-874c04e4b20c', 'Invoice MAIN-SEED-0056', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9e726aae-263a-5eff-9ea8-a8774675ce05', '6e93e4aa-41e9-5c54-8a58-6755c7b31d4c', 1, v_acc_ar, 885.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('74ffcdaf-e12c-53bc-a506-ebf5c49651e2', '6e93e4aa-41e9-5c54-8a58-6755c7b31d4c', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('181bfa63-d5cf-5225-ab9d-c956826607c9', '6e93e4aa-41e9-5c54-8a58-6755c7b31d4c', 3, v_acc_out_tax, 0.00, 135.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('db4d2704-c355-553a-b549-dd81281fbd91', v_main_center, 'JE-PAY-MAIN-SEED-0056', '2026-09-13'::date, 'CustomerPayment', 'd0979ef1-c348-5aa2-8776-1462c9963bb8', 'Payment MAIN-SEED-0056', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bc746296-609f-568f-8bd6-7d83986c7e62', 'db4d2704-c355-553a-b549-dd81281fbd91', 1, v_acc_upi, 885.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('00a1245c-805c-5228-821d-afd76fbc9382', 'db4d2704-c355-553a-b549-dd81281fbd91', 2, v_acc_ar, 0.00, 885.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '456e2bd5-462b-5aa5-bd57-874c04e4b20c') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '456e2bd5-462b-5aa5-bd57-874c04e4b20c', '4264c870-d9d8-57d4-9deb-22273fbb8e13', v_main_center, 'MAIN-SEED-0056', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 750.00, 0.00, 750.00,
        67.50, 67.50, 0.00, 135.00, 885.00, 0.00, 885.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '6e93e4aa-41e9-5c54-8a58-6755c7b31d4c', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f81a6359-9a00-5625-8421-0b877c1fc87a', '456e2bd5-462b-5aa5-bd57-874c04e4b20c', 'Service', 'Gear Cable & Housing Replacement', '998729', 1, 300.00, 0.00, 300.00,
        18.00, 27.00, 27.00, 0.00, 354.00,
        NULL, 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4bdef963-2818-51a3-9364-f6de707964dd', '456e2bd5-462b-5aa5-bd57-874c04e4b20c', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-13T15:15:00+05:30'::timestamptz
    WHERE Id = '456e2bd5-462b-5aa5-bd57-874c04e4b20c' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd0979ef1-c348-5aa2-8776-1462c9963bb8', '456e2bd5-462b-5aa5-bd57-874c04e4b20c', 'UPI', 'TXN-MAIN-SEED-0056', 885.00, 'Completed', '2026-09-13T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'db4d2704-c355-553a-b549-dd81281fbd91', '2026-09-13T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 885.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '456e2bd5-462b-5aa5-bd57-874c04e4b20c' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e662f078-e171-5e94-8baa-48626cb933cd', v_main_center, 'JE-INV-MAIN-SEED-0057', '2026-11-16'::date, 'InvoiceIssue', '7e626e54-971b-51fa-98e5-b005f4776d5e', 'Invoice MAIN-SEED-0057', 1650.09, 1650.09, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bce14880-ac6c-57fc-bdad-5027d406a530', 'e662f078-e171-5e94-8baa-48626cb933cd', 1, v_acc_ar, 1387.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b2fb5bcc-6db7-5b18-88fb-ff35561cee10', 'e662f078-e171-5e94-8baa-48626cb933cd', 2, v_acc_svc_rev, 0.00, 749.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4b013898-fdf6-563c-b127-cba2a30f4af0', 'e662f078-e171-5e94-8baa-48626cb933cd', 3, v_acc_part_rev, 0.00, 450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d90ecd3e-fe14-5f15-8241-6f1c442b206b', 'e662f078-e171-5e94-8baa-48626cb933cd', 4, v_acc_out_tax, 0.00, 188.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ca3b650-977d-54f7-8390-a4b652917d97', 'e662f078-e171-5e94-8baa-48626cb933cd', 5, v_acc_cogs, 262.27, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a346320b-aa88-5798-8b53-ed16cf022ee8', 'e662f078-e171-5e94-8baa-48626cb933cd', 6, v_acc_wip, 0.00, 262.27, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0207e09d-a074-5fe9-8ff5-ceb6637dcaa0', v_main_center, 'JE-PAY-MAIN-SEED-0057', '2026-11-16'::date, 'CustomerPayment', '01c99d3a-4ebb-5107-8c21-d202addc588b', 'Payment MAIN-SEED-0057', 1387.82, 1387.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e0ead303-8ca5-5040-8c9b-6fec23a22e77', '0207e09d-a074-5fe9-8ff5-ceb6637dcaa0', 1, v_acc_cash, 1387.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97474467-98d1-50de-9a83-694d6dc557d0', '0207e09d-a074-5fe9-8ff5-ceb6637dcaa0', 2, v_acc_ar, 0.00, 1387.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '7e626e54-971b-51fa-98e5-b005f4776d5e') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '7e626e54-971b-51fa-98e5-b005f4776d5e', '7dce4a41-91de-572d-bb26-92b205a0c404', v_main_center, 'MAIN-SEED-0057', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1199.00, 0.00, 1199.00,
        94.41, 94.41, 0.00, 188.82, 1387.82, 0.00, 1387.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'e662f078-e171-5e94-8baa-48626cb933cd', 'e662f078-e171-5e94-8baa-48626cb933cd',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '084bccfc-853e-5a58-8524-f397d781985a', '7e626e54-971b-51fa-98e5-b005f4776d5e', 'Service', 'Chain & Cassette Replacement', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, 'bc551533-9f67-53a6-9172-b1132be93062', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'af1a4655-0793-5b51-b35d-5f1a24cb5d8f', '7e626e54-971b-51fa-98e5-b005f4776d5e', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2b3dd579-12ee-50d9-ae65-796a6b12a4e0', '7e626e54-971b-51fa-98e5-b005f4776d5e', 'Part', 'Road Caliper Cartridge Pads (Pair)', '8714', 1, 450.00, 0.00, 450.00,
        12.00, 27.00, 27.00, 0.00, 504.00,
        '8caa126d-744d-543b-9d02-ad4e98cb7911', NULL, '40186863-6067-585e-bb33-1d91f28688a0',
        '53f5070f-c7cc-571a-9331-e54f940f31f2', 262.2720, 262.27,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '13313674-64ee-5c80-a150-03ceac1dbcfb', '7e626e54-971b-51fa-98e5-b005f4776d5e', '2b3dd579-12ee-50d9-ae65-796a6b12a4e0', '15b82046-f402-550a-8749-285f0df67a87', 1, 262.2720, 262.27, 'Known', 'e662f078-e171-5e94-8baa-48626cb933cd', '2026-11-16T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-16T17:15:00+05:30'::timestamptz
    WHERE Id = '7e626e54-971b-51fa-98e5-b005f4776d5e' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '01c99d3a-4ebb-5107-8c21-d202addc588b', '7e626e54-971b-51fa-98e5-b005f4776d5e', 'Cash', 'TXN-MAIN-SEED-0057', 1387.82, 'Completed', '2026-11-16T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '0207e09d-a074-5fe9-8ff5-ceb6637dcaa0', '2026-11-16T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1387.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '7e626e54-971b-51fa-98e5-b005f4776d5e' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', v_main_center, 'JE-INV-MAIN-SEED-0058', '2026-12-18'::date, 'InvoiceIssue', 'dea905db-71d1-554f-bb4c-645d3e937192', 'Invoice MAIN-SEED-0058', 762.00, 762.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a70b72d-1f08-5fc6-9dd9-75248dea055a', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 1, v_acc_ar, 673.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eb95db9c-a94b-5e32-b753-18d548666666', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4fddf47e-f485-585e-bd43-fcd640172a1d', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 3, v_acc_part_rev, 0.00, 180.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8d0491ea-a7e6-57fc-82be-e94a5189b13a', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 4, v_acc_out_tax, 0.00, 93.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe86e513-58c6-5f44-b5dd-16fa56f40ea1', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 5, v_acc_cogs, 88.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fae2091a-08d5-52c8-a159-ec1295b83f2d', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 6, v_acc_wip, 0.00, 88.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7c3e0a09-bc3f-5bf8-a0a4-1ce4defe5156', v_main_center, 'JE-PAY-MAIN-SEED-0058', '2026-12-18'::date, 'CustomerPayment', '0a66c3ef-f298-54e8-b33e-569a727e1956', 'Payment MAIN-SEED-0058', 673.60, 673.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f43a1687-fb78-59cb-98eb-5c8bd4145f79', '7c3e0a09-bc3f-5bf8-a0a4-1ce4defe5156', 1, v_acc_upi, 673.60, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('54b715dc-49a3-5bbd-aae4-87e29e4d2350', '7c3e0a09-bc3f-5bf8-a0a4-1ce4defe5156', 2, v_acc_ar, 0.00, 673.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'dea905db-71d1-554f-bb4c-645d3e937192') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'dea905db-71d1-554f-bb4c-645d3e937192', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', v_main_center, 'MAIN-SEED-0058', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 580.00, 0.00, 580.00,
        46.80, 46.80, 0.00, 93.60, 673.60, 0.00, 673.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3d5fb0f0-aa17-5e4e-8e85-282de671f78e', 'dea905db-71d1-554f-bb4c-645d3e937192', 'Service', 'Wheel Hub Overhaul (Per Wheel)', '998729', 1, 400.00, 0.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '6a408db9-5a6b-5498-8070-a49666b6d1aa', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c760f974-1e56-5f72-93cb-47a0888419e1', 'dea905db-71d1-554f-bb4c-645d3e937192', 'Part', 'Brake Outer Housing (2m Roll)', '8714', 1, 180.00, 0.00, 180.00,
        12.00, 10.80, 10.80, 0.00, 201.60,
        '6f87c3a3-0b24-5f64-9a94-b376278a53ed', NULL, 'fabf8f96-add5-568a-b23a-5951478a8ca8',
        '1665b810-650c-5638-8262-4e2f900b95b1', 88.4000, 88.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '76e5b873-a5e6-5eb6-ac0e-d57c88b8b7c6', 'dea905db-71d1-554f-bb4c-645d3e937192', 'c760f974-1e56-5f72-93cb-47a0888419e1', 'aef2151f-6e85-5fbf-b8b2-db38b39f41dd', 1, 88.4000, 88.40, 'Known', 'b32700f4-e1c6-5fee-a3f3-0f5d757c7d4b', '2026-12-18T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-18T18:15:00+05:30'::timestamptz
    WHERE Id = 'dea905db-71d1-554f-bb4c-645d3e937192' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '0a66c3ef-f298-54e8-b33e-569a727e1956', 'dea905db-71d1-554f-bb4c-645d3e937192', 'UPI', 'TXN-MAIN-SEED-0058', 673.60, 'Completed', '2026-12-18T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '7c3e0a09-bc3f-5bf8-a0a4-1ce4defe5156', '2026-12-18T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 673.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'dea905db-71d1-554f-bb4c-645d3e937192' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b0ebeb0f-f910-5358-97b8-b4404607a2cb', v_main_center, 'JE-INV-MAIN-SEED-0059', '2026-07-12'::date, 'InvoiceIssue', 'c463cc98-2d84-5391-8f9c-6e6996088bb9', 'Invoice MAIN-SEED-0059', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('729c4ba3-c151-5278-8b44-5ec187b52bc1', 'b0ebeb0f-f910-5358-97b8-b4404607a2cb', 1, v_acc_ar, 708.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('aa97dff8-1bbe-5a2f-93f5-155cc3c29e8f', 'b0ebeb0f-f910-5358-97b8-b4404607a2cb', 2, v_acc_svc_rev, 0.00, 600.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('389731e5-6c2e-5da8-97c4-90ab313e6ee5', 'b0ebeb0f-f910-5358-97b8-b4404607a2cb', 3, v_acc_out_tax, 0.00, 108.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('23bc0621-4d40-5f0b-a33a-e83223415ada', v_main_center, 'JE-PAY-MAIN-SEED-0059', '2026-07-12'::date, 'CustomerPayment', '5a1a9855-356d-5973-8a0a-3b4666b6e79d', 'Payment MAIN-SEED-0059', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9a0f8675-946e-5dcd-889c-8a565d8cda61', '23bc0621-4d40-5f0b-a33a-e83223415ada', 1, v_acc_cash, 708.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('430037c0-85c0-526f-b288-b251a8c1128e', '23bc0621-4d40-5f0b-a33a-e83223415ada', 2, v_acc_ar, 0.00, 708.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c463cc98-2d84-5391-8f9c-6e6996088bb9') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c463cc98-2d84-5391-8f9c-6e6996088bb9', '20b0464a-0101-522e-a2e7-4620fe814eac', v_main_center, 'MAIN-SEED-0059', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 600.00, 0.00, 600.00,
        54.00, 54.00, 0.00, 108.00, 708.00, 0.00, 708.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b0ebeb0f-f910-5358-97b8-b4404607a2cb', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'feb6311a-a52e-579e-bf56-3b343b3045a0', 'c463cc98-2d84-5391-8f9c-6e6996088bb9', 'Service', 'Spoke Replacement & Re-Tension', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '92a3f7c8-9565-5a8e-9bc0-9f6bdca6905a', 'c463cc98-2d84-5391-8f9c-6e6996088bb9', 'Service', 'Air Fork Pressure & Rebound Setup', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '507c147f-5706-5c43-a271-5dc5e61c93e4', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-12T13:15:00+05:30'::timestamptz
    WHERE Id = 'c463cc98-2d84-5391-8f9c-6e6996088bb9' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5a1a9855-356d-5973-8a0a-3b4666b6e79d', 'c463cc98-2d84-5391-8f9c-6e6996088bb9', 'Cash', 'TXN-MAIN-SEED-0059', 708.00, 'Completed', '2026-07-12T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '23bc0621-4d40-5f0b-a33a-e83223415ada', '2026-07-12T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 708.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c463cc98-2d84-5391-8f9c-6e6996088bb9' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', v_main_center, 'JE-INV-MAIN-SEED-0060', '2026-08-13'::date, 'InvoiceIssue', '440d999b-12d6-591f-b765-96e003e7281a', 'Invoice MAIN-SEED-0060', 4867.38, 4867.38, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e369c01c-d22f-5435-a799-fee02984fcc8', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 1, v_acc_ar, 3363.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c8b8cfa5-0fe4-57b9-89b5-7542d6f182e8', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('51a3a0fe-613c-516b-b778-eb224903d5ef', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 3, v_acc_part_rev, 0.00, 2450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3f097d67-9f2e-5b2f-b4c5-7678b4ad7f00', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 4, v_acc_out_tax, 0.00, 513.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cf87993d-195f-5ea3-9c54-2931a54e45ef', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 5, v_acc_cogs, 1504.38, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cf21faf8-c451-5a55-b06d-0c6eec19c69b', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', 6, v_acc_wip, 0.00, 1504.38, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cd355dde-b4a3-5426-8ad5-09ac810d9d71', v_main_center, 'JE-PAY-MAIN-SEED-0060', '2026-08-13'::date, 'CustomerPayment', '95b53aba-8253-564a-a529-6442c3ac44a7', 'Payment MAIN-SEED-0060', 3363.00, 3363.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fc97322a-d5bb-586c-b34c-03e8b0e0b609', 'cd355dde-b4a3-5426-8ad5-09ac810d9d71', 1, v_acc_upi, 3363.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f6106a3-2395-5cab-806a-08282de6be01', 'cd355dde-b4a3-5426-8ad5-09ac810d9d71', 2, v_acc_ar, 0.00, 3363.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '440d999b-12d6-591f-b765-96e003e7281a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '440d999b-12d6-591f-b765-96e003e7281a', '93e809ab-5568-5b0b-af0c-b20930a4aaba', v_main_center, 'MAIN-SEED-0060', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2900.00, 50.00, 2850.00,
        256.50, 256.50, 0.00, 513.00, 3363.00, 0.00, 3363.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0060',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '332eb6f3-af10-584a-b2d1-39aaff221fd0', '440d999b-12d6-591f-b765-96e003e7281a', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 50.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '89f25a94-82de-5b63-9213-b62179e60653', '440d999b-12d6-591f-b765-96e003e7281a', 'Part', 'MTB Trail Tyre 29x2.25 Folding', '4011', 1, 2450.00, 0.00, 2450.00,
        18.00, 220.50, 220.50, 0.00, 2891.00,
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', NULL, '4293bc4d-9968-5353-9d12-77971212792c',
        '4f5c6033-50bf-5e86-b1d7-1fca6c1d8878', 1504.3750, 1504.38,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3ada0244-ea14-5c02-bff2-9c746adc685e', '440d999b-12d6-591f-b765-96e003e7281a', '89f25a94-82de-5b63-9213-b62179e60653', '45fac0d6-2d57-5afb-9549-f0576b1a4c27', 1, 1504.3750, 1504.38, 'Known', '0bc1e04a-50cb-5374-bb27-ee6a4d9f4a19', '2026-08-13T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-13T14:15:00+05:30'::timestamptz
    WHERE Id = '440d999b-12d6-591f-b765-96e003e7281a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '95b53aba-8253-564a-a529-6442c3ac44a7', '440d999b-12d6-591f-b765-96e003e7281a', 'UPI', 'TXN-MAIN-SEED-0060', 3363.00, 'Completed', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'cd355dde-b4a3-5426-8ad5-09ac810d9d71', '2026-08-13T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3363.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '440d999b-12d6-591f-b765-96e003e7281a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('95b97fbf-1795-5be8-93f7-00daf3479fe9', v_main_center, 'JE-INV-MAIN-SEED-0061', '2026-10-16'::date, 'InvoiceIssue', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'Invoice MAIN-SEED-0061', 5615.60, 5615.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('55a76def-6e2f-5a6f-8a0c-0937658dd906', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 1, v_acc_ar, 3870.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('14c0e87d-fc05-52b2-af1c-80362f9c9c36', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 2, v_acc_svc_rev, 0.00, 450.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fed63491-938e-5a47-87f4-5f39237bdbee', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 3, v_acc_part_rev, 0.00, 2970.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bf6ed8d1-3220-534f-af0c-149c6a6f3ebe', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 4, v_acc_out_tax, 0.00, 450.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9e9d43f8-e343-50a4-b810-471281f0cc99', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 5, v_acc_cogs, 1745.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6e9ef10-5443-5589-998e-295583663dc0', '95b97fbf-1795-5be8-93f7-00daf3479fe9', 6, v_acc_wip, 0.00, 1745.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4d494730-bbfe-52a9-a085-cedf282dff59', v_main_center, 'JE-PAY-MAIN-SEED-0061', '2026-10-16'::date, 'CustomerPayment', '678c7b44-5359-5668-88bd-e77d14c19ded', 'Payment MAIN-SEED-0061', 3870.60, 3870.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6e4c69c9-edd7-525f-a5ec-a10d77797581', '4d494730-bbfe-52a9-a085-cedf282dff59', 1, v_acc_cash, 3870.60, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f637e2c-a2c0-5fa9-bf5c-d180e64a9b20', '4d494730-bbfe-52a9-a085-cedf282dff59', 2, v_acc_ar, 0.00, 3870.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '66237f9c-772c-5b43-a72f-bf57cb322fc5') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', v_main_center, 'MAIN-SEED-0061', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3420.00, 0.00, 3420.00,
        225.30, 225.30, 0.00, 450.60, 3870.60, 0.00, 3870.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '95b97fbf-1795-5be8-93f7-00daf3479fe9', '95b97fbf-1795-5be8-93f7-00daf3479fe9',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd74f85f7-bd98-5bc5-b939-dc8a9d7b41d5', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd889b465-9e68-5134-8a12-f08f27968adf', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'Part', 'Sealed Cartridge Hub Bearing 6000-2RS', '8482', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        'ac13cda2-ade5-5591-bac4-7e80c79e4252', NULL, 'a634dcf8-cb97-5595-871e-099141b8eed9',
        'de2ec3cb-c5d5-5872-b048-af21d7eeb786', 95.0000, 95.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '34abc349-0923-5125-9324-476cd79ba5d7', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'd889b465-9e68-5134-8a12-f08f27968adf', '6f4643f4-5bcb-5058-9f7c-6917baf14e32', 1, 95.0000, 95.00, 'Known', '95b97fbf-1795-5be8-93f7-00daf3479fe9', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '72e9da57-4b4c-591a-bbe6-95ddf4467f63', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'Part', 'Clipless SPD MTB Pedals (Pair)', '8714', 1, 2750.00, 0.00, 2750.00,
        12.00, 165.00, 165.00, 0.00, 3080.00,
        'b5febd91-02c0-5383-ac21-18fa03423b50', NULL, '6b6e0786-d2eb-569e-9070-1c22ac839369',
        '48478b65-3b5d-5925-b0f7-3dbc1d60586d', 1650.0000, 1650.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'fb45a30b-52bd-585d-bbd7-c9233940f535', '66237f9c-772c-5b43-a72f-bf57cb322fc5', '72e9da57-4b4c-591a-bbe6-95ddf4467f63', 'a8426375-6278-511e-b7f9-a9af30cef7d4', 1, 1650.0000, 1650.00, 'Known', '95b97fbf-1795-5be8-93f7-00daf3479fe9', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-16T16:15:00+05:30'::timestamptz
    WHERE Id = '66237f9c-772c-5b43-a72f-bf57cb322fc5' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '678c7b44-5359-5668-88bd-e77d14c19ded', '66237f9c-772c-5b43-a72f-bf57cb322fc5', 'Cash', 'TXN-MAIN-SEED-0061', 3870.60, 'Completed', '2026-10-16T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4d494730-bbfe-52a9-a085-cedf282dff59', '2026-10-16T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3870.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '66237f9c-772c-5b43-a72f-bf57cb322fc5' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('45d9d9a8-2271-5448-99f5-d797c215c234', v_main_center, 'JE-INV-MAIN-SEED-0062', '2026-11-17'::date, 'InvoiceIssue', '63444ad1-ceec-5fb6-97f4-2758b8daaa87', 'Invoice MAIN-SEED-0062', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('41dc585c-114d-50b3-8552-c7484adb7ef4', '45d9d9a8-2271-5448-99f5-d797c215c234', 1, v_acc_ar, 1534.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4ffc3894-c909-5aa4-9101-bfd90a855e3e', '45d9d9a8-2271-5448-99f5-d797c215c234', 2, v_acc_svc_rev, 0.00, 1300.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cffdf397-21fb-5d14-9fc3-8c16f81c1748', '45d9d9a8-2271-5448-99f5-d797c215c234', 3, v_acc_out_tax, 0.00, 234.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('eb9088d6-0913-5328-ad43-c1a339ceb57c', v_main_center, 'JE-PAY-MAIN-SEED-0062', '2026-11-17'::date, 'CustomerPayment', '69c01f41-353c-5cdc-8b8e-b78bea1fd070', 'Payment MAIN-SEED-0062', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4567f2e3-33f7-5214-b53f-d1c4d8014cae', 'eb9088d6-0913-5328-ad43-c1a339ceb57c', 1, v_acc_upi, 1534.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0a48b236-d246-5156-bda4-ca77f11106a6', 'eb9088d6-0913-5328-ad43-c1a339ceb57c', 2, v_acc_ar, 0.00, 1534.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '63444ad1-ceec-5fb6-97f4-2758b8daaa87') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '63444ad1-ceec-5fb6-97f4-2758b8daaa87', '7c716b55-5b3a-57b3-9103-25880e7ad444', v_main_center, 'MAIN-SEED-0062', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1300.00, 0.00, 1300.00,
        117.00, 117.00, 0.00, 234.00, 1534.00, 0.00, 1534.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '45d9d9a8-2271-5448-99f5-d797c215c234', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '95254e00-e63d-5ce1-a699-2ab9dbc0e906', '63444ad1-ceec-5fb6-97f4-2758b8daaa87', 'Service', 'Bottom Bracket Replacement', '998729', 1, 550.00, 0.00, 550.00,
        18.00, 49.50, 49.50, 0.00, 649.00,
        NULL, '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ed505a47-a05f-56b7-9d80-2e9057247d91', '63444ad1-ceec-5fb6-97f4-2758b8daaa87', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-17T17:15:00+05:30'::timestamptz
    WHERE Id = '63444ad1-ceec-5fb6-97f4-2758b8daaa87' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '69c01f41-353c-5cdc-8b8e-b78bea1fd070', '63444ad1-ceec-5fb6-97f4-2758b8daaa87', 'UPI', 'TXN-MAIN-SEED-0062', 1534.00, 'Completed', '2026-11-17T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'eb9088d6-0913-5328-ad43-c1a339ceb57c', '2026-11-17T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1534.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '63444ad1-ceec-5fb6-97f4-2758b8daaa87' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('33029103-b376-58f4-868b-46ae83eacc87', v_main_center, 'JE-INV-MAIN-SEED-0063', '2026-12-19'::date, 'InvoiceIssue', 'e097fecc-c4e9-5026-aad4-23cefea4cd91', 'Invoice MAIN-SEED-0063', 1259.62, 1259.62, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d16afeca-a7a1-57ac-bc89-5bb9e800061f', '33029103-b376-58f4-868b-46ae83eacc87', 1, v_acc_ar, 1019.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f167c602-566b-5a63-9f97-0e36f8403b81', '33029103-b376-58f4-868b-46ae83eacc87', 2, v_acc_svc_rev, 0.00, 399.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b7055ef0-7b74-5d49-87ce-fdca327dcb8f', '33029103-b376-58f4-868b-46ae83eacc87', 3, v_acc_part_rev, 0.00, 490.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b87810d-6c1c-55aa-92ba-c9f99d605588', '33029103-b376-58f4-868b-46ae83eacc87', 4, v_acc_out_tax, 0.00, 130.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36a4eeba-8f41-5b45-8b1e-ca557bd7bc80', '33029103-b376-58f4-868b-46ae83eacc87', 5, v_acc_cogs, 240.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48e9d3e0-537d-59ce-a941-98b6ae3120cc', '33029103-b376-58f4-868b-46ae83eacc87', 6, v_acc_wip, 0.00, 240.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2592149b-8717-5886-8e2a-b516b16b673c', v_main_center, 'JE-PAY-MAIN-SEED-0063', '2026-12-19'::date, 'CustomerPayment', '48bc8984-98b7-5df1-809f-636b34e02a07', 'Payment MAIN-SEED-0063', 1019.62, 1019.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('284dfcb7-c760-522e-bf4d-fbb34f2be8f3', '2592149b-8717-5886-8e2a-b516b16b673c', 1, v_acc_cash, 1019.62, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f1d62221-4632-5237-94f8-fb471c2cb3ed', '2592149b-8717-5886-8e2a-b516b16b673c', 2, v_acc_ar, 0.00, 1019.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'e097fecc-c4e9-5026-aad4-23cefea4cd91') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'e097fecc-c4e9-5026-aad4-23cefea4cd91', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', v_main_center, 'MAIN-SEED-0063', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 889.00, 0.00, 889.00,
        65.31, 65.31, 0.00, 130.62, 1019.62, 0.00, 1019.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '33029103-b376-58f4-868b-46ae83eacc87', '33029103-b376-58f4-868b-46ae83eacc87',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8ec4880c-6954-54a9-adc7-01e6651f6a3b', 'e097fecc-c4e9-5026-aad4-23cefea4cd91', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4f490ddc-b8e1-51af-8e15-ee08dcb59784', 'e097fecc-c4e9-5026-aad4-23cefea4cd91', 'Part', 'Lock-On MTB Handlebar Grips', '8714', 1, 490.00, 0.00, 490.00,
        12.00, 29.40, 29.40, 0.00, 548.80,
        'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', NULL, '41187fd9-6fd3-563b-af74-5edd7c59020b',
        '8179f3ce-d077-589b-ad7f-68d759b6fa62', 240.0000, 240.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'd5f2f384-4f1f-5aa5-b9cf-f547cdfa9c9f', 'e097fecc-c4e9-5026-aad4-23cefea4cd91', '4f490ddc-b8e1-51af-8e15-ee08dcb59784', '264d414c-e547-51a8-a106-83d27caa5733', 1, 240.0000, 240.00, 'Known', '33029103-b376-58f4-868b-46ae83eacc87', '2026-12-19T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-19T18:15:00+05:30'::timestamptz
    WHERE Id = 'e097fecc-c4e9-5026-aad4-23cefea4cd91' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '48bc8984-98b7-5df1-809f-636b34e02a07', 'e097fecc-c4e9-5026-aad4-23cefea4cd91', 'Cash', 'TXN-MAIN-SEED-0063', 1019.62, 'Completed', '2026-12-19T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2592149b-8717-5886-8e2a-b516b16b673c', '2026-12-19T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1019.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'e097fecc-c4e9-5026-aad4-23cefea4cd91' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', v_main_center, 'JE-INV-MAIN-SEED-0064', '2026-07-13'::date, 'InvoiceIssue', '9c830228-9715-57dc-bba2-c01667570040', 'Invoice MAIN-SEED-0064', 6510.20, 6510.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('68e4578a-a629-59e5-b4de-85817c5f52a7', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 1, v_acc_ar, 4810.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('efb777b8-5dd1-5ed0-8ef7-a0021fa81b62', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 2, v_acc_svc_rev, 0.00, 1200.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ffeebd4a-d5b5-5d78-bc35-194563e6c386', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 3, v_acc_part_rev, 0.00, 2940.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('024c2a6d-f453-524d-9cf3-394091aa6e40', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 4, v_acc_out_tax, 0.00, 670.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3d9c3f79-2050-5930-b540-b6b25f24ec32', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 5, v_acc_cogs, 1700.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3aa7632-9cfa-5da2-9f47-b43972a27627', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 6, v_acc_wip, 0.00, 1700.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d44c2204-411e-5677-8ae6-d64fe5d7a2f2', v_main_center, 'JE-PAY-MAIN-SEED-0064', '2026-07-13'::date, 'CustomerPayment', 'eb879843-136c-5e79-a353-6eb1208bf95a', 'Payment MAIN-SEED-0064', 4810.20, 4810.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a3b0a1bc-3041-5ad2-ac88-ebddeef8b2d7', 'd44c2204-411e-5677-8ae6-d64fe5d7a2f2', 1, v_acc_upi, 4810.20, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('71069c9e-d734-53fc-89bb-dd37f4eabb6e', 'd44c2204-411e-5677-8ae6-d64fe5d7a2f2', 2, v_acc_ar, 0.00, 4810.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '9c830228-9715-57dc-bba2-c01667570040') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '9c830228-9715-57dc-bba2-c01667570040', '2f3ecac0-d888-5343-bd7d-540ad659c705', v_main_center, 'MAIN-SEED-0064', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 4140.00, 0.00, 4140.00,
        335.10, 335.10, 0.00, 670.20, 4810.20, 0.00, 4810.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f692ea14-198f-5e56-987c-4f7c81cd69a4', '9c830228-9715-57dc-bba2-c01667570040', 'Service', 'Front Suspension Lower Leg Service', '998729', 1, 950.00, 0.00, 950.00,
        18.00, 85.50, 85.50, 0.00, 1121.00,
        NULL, 'b0dbe750-93c1-534c-9d09-abc9dcc33338', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e16ed527-ed2c-51e0-9de0-af880400b7be', '9c830228-9715-57dc-bba2-c01667570040', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e24a4c8f-ea78-5e37-96f3-16abe0c6c13b', '9c830228-9715-57dc-bba2-c01667570040', 'Part', '180mm Centerlock Brake Rotor', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', NULL, '9ff22a9e-f987-542d-8052-e06d35d1b985',
        '1dcd66d7-996f-56e3-b0e4-66a09eda4749', 720.0000, 720.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'ec320066-612b-5078-8744-f90b6f277645', '9c830228-9715-57dc-bba2-c01667570040', 'e24a4c8f-ea78-5e37-96f3-16abe0c6c13b', 'cf718a5d-23e4-5303-9dc8-2e3122bb7550', 1, 720.0000, 720.00, 'Known', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '36e39dc5-43c2-596f-8f43-ae781b0e3831', '9c830228-9715-57dc-bba2-c01667570040', 'Part', 'Workshop Tubeless Sealant 1 Litre', '3824', 1, 1690.00, 0.00, 1690.00,
        18.00, 152.10, 152.10, 0.00, 1994.20,
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', NULL, 'be188576-9ff1-5b61-9727-bdb6d2b59446',
        'd0a2eb21-be27-57ab-ab73-341bc2172db5', 980.0000, 980.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'a250b06a-c037-5c10-a3ab-32795bd2d900', '9c830228-9715-57dc-bba2-c01667570040', '36e39dc5-43c2-596f-8f43-ae781b0e3831', '97b527d8-da9e-5cba-b0d2-b3849ecd699f', 1, 980.0000, 980.00, 'Known', 'fdba5f9d-83b0-5b60-9a15-e51bfdc5e51a', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-13T13:15:00+05:30'::timestamptz
    WHERE Id = '9c830228-9715-57dc-bba2-c01667570040' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'eb879843-136c-5e79-a353-6eb1208bf95a', '9c830228-9715-57dc-bba2-c01667570040', 'UPI', 'TXN-MAIN-SEED-0064', 4810.20, 'Completed', '2026-07-13T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'd44c2204-411e-5677-8ae6-d64fe5d7a2f2', '2026-07-13T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4810.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '9c830228-9715-57dc-bba2-c01667570040' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6822b084-9152-57aa-8419-9efd95f77ad4', v_main_center, 'JE-INV-MAIN-SEED-0065', '2026-09-15'::date, 'InvoiceIssue', 'd4fc9066-0b29-542d-a249-353d078bb16b', 'Invoice MAIN-SEED-0065', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('94f8c45b-d386-5e21-be9e-1cd1952ee19e', '6822b084-9152-57aa-8419-9efd95f77ad4', 1, v_acc_ar, 1413.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c5c685f0-45fe-51b3-bfcf-1956737fb679', '6822b084-9152-57aa-8419-9efd95f77ad4', 2, v_acc_svc_rev, 0.00, 1198.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('425d67d6-9315-56b1-9209-fc5e85aa81fb', '6822b084-9152-57aa-8419-9efd95f77ad4', 3, v_acc_out_tax, 0.00, 215.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e09e1d73-4b6d-5a0a-b060-a6695b75d75a', v_main_center, 'JE-PAY-MAIN-SEED-0065', '2026-09-15'::date, 'CustomerPayment', '6675cef5-d31a-59f7-a6a0-f45d8ca55198', 'Payment MAIN-SEED-0065', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dbe8dc6a-3058-5635-a4eb-729ea12e3659', 'e09e1d73-4b6d-5a0a-b060-a6695b75d75a', 1, v_acc_cash, 1413.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e1ebd4f6-5be8-5cd4-8796-5d6b8d523d2f', 'e09e1d73-4b6d-5a0a-b060-a6695b75d75a', 2, v_acc_ar, 0.00, 1413.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd4fc9066-0b29-542d-a249-353d078bb16b') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd4fc9066-0b29-542d-a249-353d078bb16b', '8078c4a9-3263-52fd-ac5e-735b57552692', v_main_center, 'MAIN-SEED-0065', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1198.00, 0.00, 1198.00,
        107.82, 107.82, 0.00, 215.64, 1413.64, 0.00, 1413.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '6822b084-9152-57aa-8419-9efd95f77ad4', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9081e856-e031-51e0-95e0-3030f8783d51', 'd4fc9066-0b29-542d-a249-353d078bb16b', 'Service', 'New Bicycle Assembly & Pre-Delivery', '998729', 1, 899.00, 0.00, 899.00,
        18.00, 80.91, 80.91, 0.00, 1060.82,
        NULL, '27a1cbb9-cf3d-5565-a19a-f75d7386e186', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '355dcebf-1f72-50ce-b266-c2a724a26edb', 'd4fc9066-0b29-542d-a249-353d078bb16b', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-15T15:15:00+05:30'::timestamptz
    WHERE Id = 'd4fc9066-0b29-542d-a249-353d078bb16b' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6675cef5-d31a-59f7-a6a0-f45d8ca55198', 'd4fc9066-0b29-542d-a249-353d078bb16b', 'Cash', 'TXN-MAIN-SEED-0065', 1413.64, 'Completed', '2026-09-15T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'e09e1d73-4b6d-5a0a-b060-a6695b75d75a', '2026-09-15T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1413.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd4fc9066-0b29-542d-a249-353d078bb16b' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3fec2103-2626-5f9f-b4bd-ea95322f80c0', v_main_center, 'JE-INV-MAIN-SEED-0066', '2026-10-17'::date, 'InvoiceIssue', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'Invoice MAIN-SEED-0066', 3755.54, 3755.54, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('de32506f-135c-5e6e-a39e-ee09715ebdcd', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 1, v_acc_ar, 3459.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('adeaeb4b-1520-5393-b460-4bbf25ab357e', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 2, v_acc_svc_rev, 0.00, 2449.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('42add935-f7c7-51ba-b02a-2aeb9439d587', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 3, v_acc_part_rev, 0.00, 520.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c3b563d5-8809-50a6-953e-29b9f6ee8ea0', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 4, v_acc_out_tax, 0.00, 490.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2f4e34fa-8888-5d6c-8b52-e299fdda98e7', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 5, v_acc_cogs, 295.92, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ef35d680-6bd0-52ad-96ba-6117d4c42ee9', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', 6, v_acc_wip, 0.00, 295.92, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('48a60273-6147-5b0f-9e9a-3aed91675acf', v_main_center, 'JE-PAY-MAIN-SEED-0066', '2026-10-17'::date, 'CustomerPayment', 'a9a5fa6e-a4c5-5731-a289-052a5f934244', 'Payment MAIN-SEED-0066', 3459.62, 3459.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d4110c24-dbcd-5492-8ae6-e9169cdd525b', '48a60273-6147-5b0f-9e9a-3aed91675acf', 1, v_acc_upi, 3459.62, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dbc0f93a-5464-5a57-81ae-35eba0123d89', '48a60273-6147-5b0f-9e9a-3aed91675acf', 2, v_acc_ar, 0.00, 3459.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '8dcf7e78-658e-5c4a-ab82-084c824a4476') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', v_main_center, 'MAIN-SEED-0066', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3019.00, 50.00, 2969.00,
        245.31, 245.31, 0.00, 490.62, 3459.62, 0.00, 3459.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '3fec2103-2626-5f9f-b4bd-ea95322f80c0', '3fec2103-2626-5f9f-b4bd-ea95322f80c0',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0066',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e9caf42f-1aa0-5106-be65-608c374b1594', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'Service', 'Custom Frame-Up Build', '998729', 1, 2499.00, 50.00, 2449.00,
        18.00, 220.41, 220.41, 0.00, 2889.82,
        NULL, '1f55c815-a1d9-5132-8305-64ba190ab9a1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bbf8171b-47af-53d5-8c93-48da9261c7d2', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'Part', 'Single-Speed Heavy Duty Chain', '8714', 1, 340.00, 0.00, 340.00,
        12.00, 20.40, 20.40, 0.00, 380.80,
        '42451a74-1791-56ae-86d0-182750052a3c', NULL, '02c6832b-a852-5e07-a5c9-309cc0708b14',
        'd8b431a0-0425-5ad8-8a70-ad4e7059c53e', 202.3230, 202.32,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '990f307c-4ce4-5d3c-b814-ec443c71e72e', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'bbf8171b-47af-53d5-8c93-48da9261c7d2', 'f4e9250b-c545-56ef-ac5f-a7ca2d17f741', 1, 202.3230, 202.32, 'Known', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'dae651cc-4abb-5930-8ad5-a0a83565e72f', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'Part', 'V-Brake Rubber Pads (Pair)', '8714', 1, 180.00, 0.00, 180.00,
        5.00, 4.50, 4.50, 0.00, 189.00,
        '3a0bf342-311b-521c-a237-f3474de4fc29', NULL, '329507f0-a75c-55b1-8d5c-99521a31a715',
        'b82709c9-2998-5ea9-a2de-7b75f13e5fda', 93.6000, 93.60,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'de33a716-2ca2-5476-bc7e-76619ae5c626', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'dae651cc-4abb-5930-8ad5-a0a83565e72f', 'd9b28ac2-0d12-5633-aa62-695f03206c4c', 1, 93.6000, 93.60, 'Known', '3fec2103-2626-5f9f-b4bd-ea95322f80c0', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-17T16:15:00+05:30'::timestamptz
    WHERE Id = '8dcf7e78-658e-5c4a-ab82-084c824a4476' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a9a5fa6e-a4c5-5731-a289-052a5f934244', '8dcf7e78-658e-5c4a-ab82-084c824a4476', 'UPI', 'TXN-MAIN-SEED-0066', 3459.62, 'Completed', '2026-10-17T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '48a60273-6147-5b0f-9e9a-3aed91675acf', '2026-10-17T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3459.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '8dcf7e78-658e-5c4a-ab82-084c824a4476' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('050fd689-4457-554f-9543-80344690ada7', v_main_center, 'JE-INV-MAIN-SEED-0067', '2026-11-18'::date, 'InvoiceIssue', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'Invoice MAIN-SEED-0067', 4829.64, 4829.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('82dcf071-d628-5d37-aec0-648d4674877f', '050fd689-4457-554f-9543-80344690ada7', 1, v_acc_ar, 3529.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3af4df6e-7909-5fe2-b981-77dcb6767456', '050fd689-4457-554f-9543-80344690ada7', 2, v_acc_svc_rev, 0.00, 998.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('986c01df-0270-5bad-9225-66826eba0b1f', '050fd689-4457-554f-9543-80344690ada7', 3, v_acc_part_rev, 0.00, 2100.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dbf5172c-1f0f-5aa1-8b12-6e106a890c2c', '050fd689-4457-554f-9543-80344690ada7', 4, v_acc_out_tax, 0.00, 431.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e84a8133-65ab-5694-9d67-a11bd1d1fbec', '050fd689-4457-554f-9543-80344690ada7', 5, v_acc_cogs, 1300.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('24abab6f-5e1a-5f9d-bd88-6c736151bd1a', '050fd689-4457-554f-9543-80344690ada7', 6, v_acc_wip, 0.00, 1300.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3aa3fc4a-9cab-52cf-afec-461507099154', v_main_center, 'JE-PAY-MAIN-SEED-0067', '2026-11-18'::date, 'CustomerPayment', '5e679a85-9ed5-5843-ba46-598c8097edd1', 'Payment MAIN-SEED-0067', 3529.64, 3529.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ada608fc-ab13-52dd-8522-e2cda7c2d5ec', '3aa3fc4a-9cab-52cf-afec-461507099154', 1, v_acc_cash, 3529.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ec9c937-4b95-58fa-8c6d-2439d3fc0d78', '3aa3fc4a-9cab-52cf-afec-461507099154', 2, v_acc_ar, 0.00, 3529.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '130fa85d-0b30-53f2-9f5b-47a2ea5848a5') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', '8e9925e0-cc60-5074-8846-7797b92c18f1', v_main_center, 'MAIN-SEED-0067', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3098.00, 0.00, 3098.00,
        215.82, 215.82, 0.00, 431.64, 3529.64, 0.00, 3529.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '050fd689-4457-554f-9543-80344690ada7', '050fd689-4457-554f-9543-80344690ada7',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4a2d86b4-d196-5453-919a-5795c4c4a32c', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'Service', 'Pre-Ride Safety Inspection', '998729', 1, 199.00, 0.00, 199.00,
        18.00, 17.91, 17.91, 0.00, 234.82,
        NULL, '9939a502-7d3a-59ac-9201-29c13d2e58c7', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '77997ad6-e267-5e6e-8ee4-417c59736a6b', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'Service', 'Travel Bike Box Packing', '998729', 1, 799.00, 0.00, 799.00,
        18.00, 71.91, 71.91, 0.00, 942.82,
        NULL, '3e211f14-7808-51b6-b132-4542cb63976b', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f0fa0998-a110-5a1c-b7db-3c806aa5ba60', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, '85ddfd38-096b-52bb-9565-169188450a98',
        '44a95200-d2b9-52eb-9a4c-700e888530bf', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '2725c1f8-9fd2-5d27-bbe9-ae597630fe10', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'f0fa0998-a110-5a1c-b7db-3c806aa5ba60', 'b6fea1c8-9b37-5cd5-8782-b41557fa6b6a', 1, 1300.0000, 1300.00, 'Known', '050fd689-4457-554f-9543-80344690ada7', '2026-11-18T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-18T17:15:00+05:30'::timestamptz
    WHERE Id = '130fa85d-0b30-53f2-9f5b-47a2ea5848a5' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5e679a85-9ed5-5843-ba46-598c8097edd1', '130fa85d-0b30-53f2-9f5b-47a2ea5848a5', 'Cash', 'TXN-MAIN-SEED-0067', 3529.64, 'Completed', '2026-11-18T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '3aa3fc4a-9cab-52cf-afec-461507099154', '2026-11-18T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3529.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '130fa85d-0b30-53f2-9f5b-47a2ea5848a5' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('23176675-fc4b-5875-8326-6f2f32f0c7a1', v_main_center, 'JE-INV-MAIN-SEED-0068', '2026-12-20'::date, 'InvoiceIssue', 'e169741b-a7fc-5937-a639-112450399e91', 'Invoice MAIN-SEED-0068', 1970.43, 1970.43, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0cf66e57-bab1-52ae-b412-798a57f240ea', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 1, v_acc_ar, 1613.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b2224bb1-ec92-512c-9bb6-b60cb1be1887', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('64628dec-0a66-5dcb-aa41-e94352a831c9', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 3, v_acc_part_rev, 0.00, 650.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e6da1de1-2c02-5d40-b835-d19f74e742e1', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 4, v_acc_out_tax, 0.00, 213.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0c433cd0-29dd-5c59-97b8-77ad6d75ac58', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 5, v_acc_cogs, 357.43, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8668bb34-1329-50da-ab5a-150d95e4e13a', '23176675-fc4b-5875-8326-6f2f32f0c7a1', 6, v_acc_wip, 0.00, 357.43, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('af24b193-9093-5ae1-ab88-6498300655b9', v_main_center, 'JE-PAY-MAIN-SEED-0068', '2026-12-20'::date, 'CustomerPayment', '5e2e524b-5c03-53ca-9f18-e0b52d35e0e5', 'Payment MAIN-SEED-0068', 1613.00, 1613.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('18108f2c-08ad-52df-9870-bcbac830257f', 'af24b193-9093-5ae1-ab88-6498300655b9', 1, v_acc_upi, 1613.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dd520017-813b-59de-a1a2-6bc3d4290059', 'af24b193-9093-5ae1-ab88-6498300655b9', 2, v_acc_ar, 0.00, 1613.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'e169741b-a7fc-5937-a639-112450399e91') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'e169741b-a7fc-5937-a639-112450399e91', '981fa616-4812-5117-83bb-a2c0511ec5e1', v_main_center, 'MAIN-SEED-0068', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1400.00, 0.00, 1400.00,
        106.50, 106.50, 0.00, 213.00, 1613.00, 0.00, 1613.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '23176675-fc4b-5875-8326-6f2f32f0c7a1', '23176675-fc4b-5875-8326-6f2f32f0c7a1',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f585bf9d-f15e-503c-822c-0aa90d91b219', 'e169741b-a7fc-5937-a639-112450399e91', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b49ab6ae-db38-59c0-b3eb-21b054cb9d40', 'e169741b-a7fc-5937-a639-112450399e91', 'Part', 'Sintered Metallic Disc Brake Pads', '8714', 1, 650.00, 0.00, 650.00,
        12.00, 39.00, 39.00, 0.00, 728.00,
        'cbe07411-9b63-5e84-951a-b9e52fe9eb94', NULL, '39faa011-fb8b-5177-8f3a-6d44c7ed47f6',
        'fe773a5e-52d4-5432-8b05-9dd8aff76da2', 357.4287, 357.43,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e8e1af2b-831d-5820-9a64-beb74720d508', 'e169741b-a7fc-5937-a639-112450399e91', 'b49ab6ae-db38-59c0-b3eb-21b054cb9d40', '42ab4fb4-0d70-5ecd-b15d-97c37133a35c', 1, 357.4287, 357.43, 'Known', '23176675-fc4b-5875-8326-6f2f32f0c7a1', '2026-12-20T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-20T18:15:00+05:30'::timestamptz
    WHERE Id = 'e169741b-a7fc-5937-a639-112450399e91' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5e2e524b-5c03-53ca-9f18-e0b52d35e0e5', 'e169741b-a7fc-5937-a639-112450399e91', 'UPI', 'TXN-MAIN-SEED-0068', 1613.00, 'Completed', '2026-12-20T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'af24b193-9093-5ae1-ab88-6498300655b9', '2026-12-20T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1613.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'e169741b-a7fc-5937-a639-112450399e91' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('71a89a7e-ea5f-549e-a6d9-1b0d0008b135', v_main_center, 'JE-INV-MAIN-SEED-0069', '2026-08-15'::date, 'InvoiceIssue', '35035ab0-7864-5052-a2e9-d084545adae3', 'Invoice MAIN-SEED-0069', 759.43, 759.43, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('33408880-95b8-5ebf-99cf-19cfc55a1fdd', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 1, v_acc_ar, 601.80, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d711751d-f231-5649-80e1-19be82a63246', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 2, v_acc_svc_rev, 0.00, 250.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7ed30e7d-1381-5e2a-b1fc-b9fee129f60d', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 3, v_acc_part_rev, 0.00, 260.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e0b6d03-91aa-5dbc-893e-67cd52632249', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 4, v_acc_out_tax, 0.00, 91.80, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eb08e66b-fb8f-5f8a-a58d-2e7fc3bafc7c', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 5, v_acc_cogs, 157.63, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48091552-b927-5831-bd6f-ee5f0e53ac17', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', 6, v_acc_wip, 0.00, 157.63, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2a859cbe-dc2c-594e-97e1-36486b4557cb', v_main_center, 'JE-PAY-MAIN-SEED-0069', '2026-08-15'::date, 'CustomerPayment', 'a9b29c3f-c134-53ec-ac43-66b8e4af79ad', 'Payment MAIN-SEED-0069', 601.80, 601.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c00a291b-bb1d-5e33-8965-be025dd91220', '2a859cbe-dc2c-594e-97e1-36486b4557cb', 1, v_acc_cash, 601.80, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('495df0bf-1c5f-560c-b8a5-8d3680fb99b3', '2a859cbe-dc2c-594e-97e1-36486b4557cb', 2, v_acc_ar, 0.00, 601.80, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '35035ab0-7864-5052-a2e9-d084545adae3') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '35035ab0-7864-5052-a2e9-d084545adae3', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', v_main_center, 'MAIN-SEED-0069', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 510.00, 0.00, 510.00,
        45.90, 45.90, 0.00, 91.80, 601.80, 0.00, 601.80,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'a2227524-0aee-5bc6-984f-be41299a7788', '35035ab0-7864-5052-a2e9-d084545adae3', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c5b8d7e3-7a3e-5373-8330-6ca2854d007b', '35035ab0-7864-5052-a2e9-d084545adae3', 'Part', 'Inner Tube 26x1.95-2.125 Schrader', '4013', 1, 260.00, 0.00, 260.00,
        18.00, 23.40, 23.40, 0.00, 306.80,
        '72b874cd-b074-5bf9-849d-4514244df569', NULL, '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f',
        '41ad5f39-f6f8-52e3-b25c-9969a4582933', 157.6263, 157.63,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3868c3b5-ba5a-5fa0-b943-410ef7ae2bc9', '35035ab0-7864-5052-a2e9-d084545adae3', 'c5b8d7e3-7a3e-5373-8330-6ca2854d007b', 'a378fe02-99cc-5c5f-bcd9-1be6966e2c5a', 1, 157.6263, 157.63, 'Known', '71a89a7e-ea5f-549e-a6d9-1b0d0008b135', '2026-08-15T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-15T14:15:00+05:30'::timestamptz
    WHERE Id = '35035ab0-7864-5052-a2e9-d084545adae3' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a9b29c3f-c134-53ec-ac43-66b8e4af79ad', '35035ab0-7864-5052-a2e9-d084545adae3', 'Cash', 'TXN-MAIN-SEED-0069', 601.80, 'Completed', '2026-08-15T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2a859cbe-dc2c-594e-97e1-36486b4557cb', '2026-08-15T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 601.80, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '35035ab0-7864-5052-a2e9-d084545adae3' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b163b476-d043-5d72-a6ff-eb52eee80d67', v_main_center, 'JE-INV-MAIN-SEED-0070', '2026-09-16'::date, 'InvoiceIssue', 'b793ef04-ab37-5a56-a655-45f954ee67c9', 'Invoice MAIN-SEED-0070', 3893.76, 3893.76, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('93e4d591-c663-5146-b777-42d0d8d834b2', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 1, v_acc_ar, 2773.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ddf88a7d-df6c-5c0a-93eb-cca772be6ad3', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('284ea12c-cd43-5b3a-9f2a-346eaa2610ae', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 3, v_acc_part_rev, 0.00, 1950.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f3a5f856-4326-548c-8628-bc6032cec9c9', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 4, v_acc_out_tax, 0.00, 423.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6ccf3333-be47-5249-a715-8ecec0b657bf', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 5, v_acc_cogs, 1120.76, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('837a71f0-ec44-5755-b116-185d97504445', 'b163b476-d043-5d72-a6ff-eb52eee80d67', 6, v_acc_wip, 0.00, 1120.76, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f36a7eeb-0499-534f-a495-f8a810cca02f', v_main_center, 'JE-PAY-MAIN-SEED-0070', '2026-09-16'::date, 'CustomerPayment', 'ce87f9fb-b8d4-5a11-bbe1-6b2574260d35', 'Payment MAIN-SEED-0070', 2773.00, 2773.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8c2c0c2e-7c14-512c-89a0-ba92724626a8', 'f36a7eeb-0499-534f-a495-f8a810cca02f', 1, v_acc_upi, 2773.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3cea1151-b904-5168-ad66-bbf68057be7a', 'f36a7eeb-0499-534f-a495-f8a810cca02f', 2, v_acc_ar, 0.00, 2773.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'b793ef04-ab37-5a56-a655-45f954ee67c9') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'b793ef04-ab37-5a56-a655-45f954ee67c9', 'db9293f6-b32b-5b65-a939-350fbe188231', v_main_center, 'MAIN-SEED-0070', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2350.00, 0.00, 2350.00,
        211.50, 211.50, 0.00, 423.00, 2773.00, 0.00, 2773.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b163b476-d043-5d72-a6ff-eb52eee80d67', 'b163b476-d043-5d72-a6ff-eb52eee80d67',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8499d2b5-ef73-50bc-8fee-28d1e795ee8f', 'b793ef04-ab37-5a56-a655-45f954ee67c9', 'Service', 'Pedal & Cleat Servicing', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3f63ab92-bbec-5682-9e72-6b2571874474', 'b793ef04-ab37-5a56-a655-45f954ee67c9', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4102d16c-b25c-5169-a982-30c7c5fc9ff9', 'b793ef04-ab37-5a56-a655-45f954ee67c9', 'Part', 'Road Endurance Tyre 700x28c', '4011', 1, 1950.00, 0.00, 1950.00,
        18.00, 175.50, 175.50, 0.00, 2301.00,
        '96a89fab-96d1-56dd-a779-1772b0601268', NULL, '8eaf4c5f-750c-51f5-97b0-74eec0105c96',
        'a60aee03-7b54-51ea-805d-058b58811537', 1120.7625, 1120.76,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '77ace776-a175-5ddb-80a1-7390691a432d', 'b793ef04-ab37-5a56-a655-45f954ee67c9', '4102d16c-b25c-5169-a982-30c7c5fc9ff9', '19dcce8c-f0d4-5be6-93bd-16b636f57f15', 1, 1120.7625, 1120.76, 'Known', 'b163b476-d043-5d72-a6ff-eb52eee80d67', '2026-09-16T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-16T15:15:00+05:30'::timestamptz
    WHERE Id = 'b793ef04-ab37-5a56-a655-45f954ee67c9' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'ce87f9fb-b8d4-5a11-bbe1-6b2574260d35', 'b793ef04-ab37-5a56-a655-45f954ee67c9', 'UPI', 'TXN-MAIN-SEED-0070', 2773.00, 'Completed', '2026-09-16T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'f36a7eeb-0499-534f-a495-f8a810cca02f', '2026-09-16T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2773.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'b793ef04-ab37-5a56-a655-45f954ee67c9' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c7eb2f75-9656-5355-a300-4099b3a24865', v_main_center, 'JE-INV-MAIN-SEED-0071', '2026-10-18'::date, 'InvoiceIssue', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'Invoice MAIN-SEED-0071', 4148.51, 4148.51, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cad8f20a-1ef1-5704-90fa-33d22b42fa86', 'c7eb2f75-9656-5355-a300-4099b3a24865', 1, v_acc_ar, 2913.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ff47d15f-6cea-58b6-a9e7-f2144420b406', 'c7eb2f75-9656-5355-a300-4099b3a24865', 2, v_acc_svc_rev, 0.00, 299.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f69f4f53-2632-53b5-8387-9db662963002', 'c7eb2f75-9656-5355-a300-4099b3a24865', 3, v_acc_part_rev, 0.00, 2170.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2cc16bad-2455-5b58-9e47-fa0b6eda4ef1', 'c7eb2f75-9656-5355-a300-4099b3a24865', 4, v_acc_out_tax, 0.00, 444.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dafac12b-4f7a-5a03-9ee8-add65e73f73d', 'c7eb2f75-9656-5355-a300-4099b3a24865', 5, v_acc_cogs, 1235.09, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2d78380c-b14b-5ab0-8cb4-ed9c9814f116', 'c7eb2f75-9656-5355-a300-4099b3a24865', 6, v_acc_wip, 0.00, 1235.09, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2ab18a69-d32e-5184-a596-b0c09b999459', v_main_center, 'JE-PAY-MAIN-SEED-0071', '2026-10-18'::date, 'CustomerPayment', '8802abfb-f06b-5d27-a4ff-ab3fe5bcd198', 'Payment MAIN-SEED-0071', 2913.42, 2913.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('36c27d3c-42af-5847-84b2-e53dd6ba98ae', '2ab18a69-d32e-5184-a596-b0c09b999459', 1, v_acc_cash, 2913.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('243ba3ce-bc30-5761-8815-cd5590c5fc9f', '2ab18a69-d32e-5184-a596-b0c09b999459', 2, v_acc_ar, 0.00, 2913.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', v_main_center, 'MAIN-SEED-0071', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2469.00, 0.00, 2469.00,
        222.21, 222.21, 0.00, 444.42, 2913.42, 0.00, 2913.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c7eb2f75-9656-5355-a300-4099b3a24865', 'c7eb2f75-9656-5355-a300-4099b3a24865',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7ce830ea-5e8c-591b-9c54-94f6b6d8e9cd', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6726563d-97e9-5667-896a-a5bfd1f6cdb6', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'Part', 'Hybrid Puncture-Guard Tyre 700x38c', '4011', 1, 1650.00, 0.00, 1650.00,
        18.00, 148.50, 148.50, 0.00, 1947.00,
        'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', NULL, '5ad75b27-7ad1-54b5-8ef5-e2edbe491000',
        '5c6a8764-722a-58cb-b513-d6d631e28303', 955.0850, 955.09,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '333dd641-5cd0-5f91-970d-e504d725f445', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', '6726563d-97e9-5667-896a-a5bfd1f6cdb6', 'ce240eaf-8426-5f36-ae5d-0df5e3e31846', 1, 955.0850, 955.09, 'Known', 'c7eb2f75-9656-5355-a300-4099b3a24865', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'a1b2ed7a-7b21-5d2e-ada3-b6d0dca22945', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'Part', 'Integrated Headset Bearing 41.8mm', '8482', 1, 520.00, 0.00, 520.00,
        18.00, 46.80, 46.80, 0.00, 613.60,
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', NULL, '71fd6e47-283b-5f1b-9176-3016f85704bf',
        '83a80b7e-893e-5e9a-944d-cf0fd0a8b960', 280.0000, 280.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e1c1d852-de25-50ce-bb4f-a928c7b12fd5', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'a1b2ed7a-7b21-5d2e-ada3-b6d0dca22945', 'f162e24f-90f8-5b91-910d-ef5b223e7733', 1, 280.0000, 280.00, 'Known', 'c7eb2f75-9656-5355-a300-4099b3a24865', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-18T16:15:00+05:30'::timestamptz
    WHERE Id = 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8802abfb-f06b-5d27-a4ff-ab3fe5bcd198', 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe', 'Cash', 'TXN-MAIN-SEED-0071', 2913.42, 'Completed', '2026-10-18T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2ab18a69-d32e-5184-a596-b0c09b999459', '2026-10-18T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2913.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c6e0d822-67a2-54ba-8c05-0e17662cb2fe' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d3384aab-4aeb-5527-bb1c-fd22938d68c7', v_main_center, 'JE-INV-MAIN-SEED-0072', '2026-11-19'::date, 'InvoiceIssue', '451b458c-b616-58b2-ba00-8a8619eba904', 'Invoice MAIN-SEED-0072', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c1dd2244-f2dc-528d-8baa-99de3f7c6502', 'd3384aab-4aeb-5527-bb1c-fd22938d68c7', 1, v_acc_ar, 1038.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4ba17eb3-64b4-5e42-805f-bd68de70bdeb', 'd3384aab-4aeb-5527-bb1c-fd22938d68c7', 2, v_acc_svc_rev, 0.00, 880.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9bf3ae46-07cb-5d2d-92d3-31848aabc0c7', 'd3384aab-4aeb-5527-bb1c-fd22938d68c7', 3, v_acc_out_tax, 0.00, 158.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ba32421e-5378-5678-a631-1b8837781d85', v_main_center, 'JE-PAY-MAIN-SEED-0072', '2026-11-19'::date, 'CustomerPayment', '7786a8c4-1724-5f31-91db-5706599f682b', 'Payment MAIN-SEED-0072', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('da6aeb20-d97e-5182-a30b-c87631ecb923', 'ba32421e-5378-5678-a631-1b8837781d85', 1, v_acc_upi, 1038.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('141bf99c-6347-551f-86ed-b220c6f7c5ce', 'ba32421e-5378-5678-a631-1b8837781d85', 2, v_acc_ar, 0.00, 1038.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '451b458c-b616-58b2-ba00-8a8619eba904') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '451b458c-b616-58b2-ba00-8a8619eba904', '2b53e1c7-c512-5873-a85d-e7406a5a9b35', v_main_center, 'MAIN-SEED-0072', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 930.00, 50.00, 880.00,
        79.20, 79.20, 0.00, 158.40, 1038.40, 0.00, 1038.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'd3384aab-4aeb-5527-bb1c-fd22938d68c7', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0072',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd9861950-e5ac-5120-a2bd-092ccd136db1', '451b458c-b616-58b2-ba00-8a8619eba904', 'Service', 'E-Bike Firmware & Sensor Check', '998729', 1, 650.00, 50.00, 600.00,
        18.00, 54.00, 54.00, 0.00, 708.00,
        NULL, 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '642335b1-eb8b-56ae-bcd1-ee257833fabe', '451b458c-b616-58b2-ba00-8a8619eba904', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-19T17:15:00+05:30'::timestamptz
    WHERE Id = '451b458c-b616-58b2-ba00-8a8619eba904' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '7786a8c4-1724-5f31-91db-5706599f682b', '451b458c-b616-58b2-ba00-8a8619eba904', 'UPI', 'TXN-MAIN-SEED-0072', 1038.40, 'Completed', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'ba32421e-5378-5678-a631-1b8837781d85', '2026-11-19T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1038.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '451b458c-b616-58b2-ba00-8a8619eba904' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a5a460b4-0df3-502b-825a-f220c6940f0a', v_main_center, 'JE-INV-MAIN-SEED-0073', '2026-07-10'::date, 'InvoiceIssue', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Invoice MAIN-SEED-0073', 6280.42, 6280.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f58d93e-b4b1-5a88-9bcb-d9693aa3a27d', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 1, v_acc_ar, 4400.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f96e161c-b3f2-573c-afc3-9176ad416c74', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 2, v_acc_svc_rev, 0.00, 669.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4dd6e5b-5df4-5675-8410-7cb5f318e4ab', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 3, v_acc_part_rev, 0.00, 3200.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('908223c3-dfba-5247-bb43-a6d07cf2ed11', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 4, v_acc_out_tax, 0.00, 531.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2e9190b1-5e52-56ef-a58d-eb045896d84c', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 5, v_acc_cogs, 1880.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ea51dd19-fb8a-5fbc-bc09-b8de26288afe', 'a5a460b4-0df3-502b-825a-f220c6940f0a', 6, v_acc_wip, 0.00, 1880.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('16df6b91-6f44-5a90-9ad6-35c6b8de63c0', v_main_center, 'JE-PAY-MAIN-SEED-0073', '2026-07-10'::date, 'CustomerPayment', 'dbde6d7e-f089-50a8-82b6-0fad84030328', 'Payment MAIN-SEED-0073', 4400.42, 4400.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5e6e9e53-784c-52b9-bfaa-b0a3e7338f1f', '16df6b91-6f44-5a90-9ad6-35c6b8de63c0', 1, v_acc_cash, 4400.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b0993cd-a5b9-58eb-928c-936da7b24d9f', '16df6b91-6f44-5a90-9ad6-35c6b8de63c0', 2, v_acc_ar, 0.00, 4400.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', '16139a29-dec1-5986-9d35-fe3a4726fc70', v_main_center, 'MAIN-SEED-0073', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3869.00, 0.00, 3869.00,
        265.71, 265.71, 0.00, 531.42, 4400.42, 0.00, 4400.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a5a460b4-0df3-502b-825a-f220c6940f0a', 'a5a460b4-0df3-502b-825a-f220c6940f0a',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '37a97a37-9582-5a2b-9e4f-1c33ce954d9b', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Service', 'Basic Tune-Up', '998729', 1, 349.00, 0.00, 349.00,
        18.00, 31.41, 31.41, 0.00, 411.82,
        NULL, 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bbb85d43-e693-55dd-898c-1ed6c86bf689', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'fdc22047-b64e-51d1-a8bb-c3fa5898b4d6', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Part', 'Clipless SPD MTB Pedals (Pair)', '8714', 1, 2750.00, 0.00, 2750.00,
        12.00, 165.00, 165.00, 0.00, 3080.00,
        'b5febd91-02c0-5383-ac21-18fa03423b50', NULL, '5c14ad2a-af02-5301-bab5-c2447edea65f',
        'd07fa3ca-2f0c-5a52-9833-1298be826778', 1650.0000, 1650.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '56e80177-8b97-5f54-a56f-85108448893a', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'fdc22047-b64e-51d1-a8bb-c3fa5898b4d6', '886477f3-22e9-5e8e-86a9-faa91edd2f46', 1, 1650.0000, 1650.00, 'Known', 'a5a460b4-0df3-502b-825a-f220c6940f0a', '2026-07-10T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'efdd6178-5a29-5940-862a-9528954993dc', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Part', 'Wet Weather Ceramic Chain Lube 120ml', '2710', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        '95293448-aa67-53bc-9d84-6bb4a162197d', NULL, '1a5ab3ea-755a-558e-bb04-86ccca9b910e',
        'b545ab21-ca16-5d70-84a6-522c3699c215', 230.0000, 230.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b9ede2cc-d9c8-553e-8ba4-a8a6e93a1126', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'efdd6178-5a29-5940-862a-9528954993dc', '18ada33d-5766-576d-99eb-86356a356a2c', 1, 230.0000, 230.00, 'Known', 'a5a460b4-0df3-502b-825a-f220c6940f0a', '2026-07-10T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-10T13:15:00+05:30'::timestamptz
    WHERE Id = '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'dbde6d7e-f089-50a8-82b6-0fad84030328', '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4', 'Cash', 'TXN-MAIN-SEED-0073', 4400.42, 'Completed', '2026-07-10T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '16df6b91-6f44-5a90-9ad6-35c6b8de63c0', '2026-07-10T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4400.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '4b3ffaa8-ef50-5e61-be8e-9b71cc3a3cf4' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b6cf9242-411c-5b72-85e3-c95ebf10aad1', v_main_center, 'JE-INV-MAIN-SEED-0074', '2026-08-11'::date, 'InvoiceIssue', '4c1719ad-d9c5-5a88-ab42-471fbd748263', 'Invoice MAIN-SEED-0074', 2079.82, 2079.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fd32fac3-1e6c-5344-bd07-d7209f7c7d0b', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 1, v_acc_ar, 1599.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75bb835e-23be-5255-8c0b-fb94bb632ab9', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 2, v_acc_svc_rev, 0.00, 549.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('31b8c8d9-81e1-5d82-86dd-abf6b8a6c843', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('af6784cd-1a19-53d9-a6b4-fab16d5c17c8', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 4, v_acc_out_tax, 0.00, 200.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('39fba33e-91fa-5978-8dfd-543a2df65e5a', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 5, v_acc_cogs, 480.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bd6ac7fb-0c72-5dd6-8e03-7e689d917ffd', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 6, v_acc_wip, 0.00, 480.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('06fd717b-d522-59a1-9948-d54b212a987d', v_main_center, 'JE-PAY-MAIN-SEED-0074', '2026-08-11'::date, 'CustomerPayment', 'e8fa7757-ff06-5232-9300-982c51d4fcd7', 'Payment MAIN-SEED-0074', 1599.82, 1599.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ed939acd-cb98-58e2-9c32-faa0a2cd936a', '06fd717b-d522-59a1-9948-d54b212a987d', 1, v_acc_upi, 1599.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('61034ccd-19bd-5821-a8fa-34e5a36e1c9c', '06fd717b-d522-59a1-9948-d54b212a987d', 2, v_acc_ar, 0.00, 1599.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '4c1719ad-d9c5-5a88-ab42-471fbd748263') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '4c1719ad-d9c5-5a88-ab42-471fbd748263', 'e6ce7c9d-0e54-5288-9935-81051a000727', v_main_center, 'MAIN-SEED-0074', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1399.00, 0.00, 1399.00,
        100.41, 100.41, 0.00, 200.82, 1599.82, 0.00, 1599.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '627e8d6b-5deb-5f6e-9fb9-e4c560ecd848', '4c1719ad-d9c5-5a88-ab42-471fbd748263', 'Service', 'General Bicycle Service', '998729', 1, 549.00, 0.00, 549.00,
        18.00, 49.41, 49.41, 0.00, 647.82,
        NULL, '97045b1d-ff9f-58ec-b273-4c8aa549828d', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1fd0d369-8e87-59f2-84d0-245fbd4e4fc7', '4c1719ad-d9c5-5a88-ab42-471fbd748263', 'Part', '160mm 6-Bolt Stainless Brake Rotor', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '841811d0-cc80-57d7-9519-170f22a77438', NULL, 'cd166e65-fa94-59ff-b100-87b7299d2fc7',
        'ba027794-e82c-5994-ad09-b71951e0ef78', 480.0000, 480.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '4997d463-b925-5c7e-b176-935259a0fea3', '4c1719ad-d9c5-5a88-ab42-471fbd748263', '1fd0d369-8e87-59f2-84d0-245fbd4e4fc7', '96fae40c-86b7-5701-8bcb-8768faad793e', 1, 480.0000, 480.00, 'Known', 'b6cf9242-411c-5b72-85e3-c95ebf10aad1', '2026-08-11T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-11T14:15:00+05:30'::timestamptz
    WHERE Id = '4c1719ad-d9c5-5a88-ab42-471fbd748263' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e8fa7757-ff06-5232-9300-982c51d4fcd7', '4c1719ad-d9c5-5a88-ab42-471fbd748263', 'UPI', 'TXN-MAIN-SEED-0074', 1599.82, 'Completed', '2026-08-11T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '06fd717b-d522-59a1-9948-d54b212a987d', '2026-08-11T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1599.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '4c1719ad-d9c5-5a88-ab42-471fbd748263' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c2354bd6-0250-5fa5-a46d-a8b7c79a4ab0', v_main_center, 'JE-INV-MAIN-SEED-0075', '2026-09-12'::date, 'InvoiceIssue', '9085342f-0838-5d25-bd3d-077b3ce22e6a', 'Invoice MAIN-SEED-0075', 553.42, 553.42, 'Posted', 'be465642-17c7-5ab1-97a0-9edace362435', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5d02cd8c-dc4d-5c39-a266-d5c0c2aabab7', 'c2354bd6-0250-5fa5-a46d-a8b7c79a4ab0', 1, v_acc_ar, 553.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b08caeb-fd4f-5176-8491-ec5e71ed9b14', 'c2354bd6-0250-5fa5-a46d-a8b7c79a4ab0', 2, v_acc_svc_rev, 0.00, 469.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('99353f40-2327-5c50-8489-ee4ba62a5c74', 'c2354bd6-0250-5fa5-a46d-a8b7c79a4ab0', 3, v_acc_out_tax, 0.00, 84.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5e2e7000-df7a-5368-a0b2-6018b6bdb155', v_main_center, 'JE-PAY-MAIN-SEED-0075', '2026-09-12'::date, 'CustomerPayment', '8f38117e-585f-59e7-afa0-5ecbcf7799b7', 'Payment MAIN-SEED-0075', 553.42, 553.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9ea188fb-225a-583d-94a3-709f5774484a', '5e2e7000-df7a-5368-a0b2-6018b6bdb155', 1, v_acc_cash, 553.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('617b1056-36cc-5b59-b6d6-efdb8e3a7163', '5e2e7000-df7a-5368-a0b2-6018b6bdb155', 2, v_acc_ar, 0.00, 553.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '9085342f-0838-5d25-bd3d-077b3ce22e6a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '9085342f-0838-5d25-bd3d-077b3ce22e6a', '0c960311-28af-5909-bd72-a944ede61652', v_main_center, 'MAIN-SEED-0075', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 469.00, 0.00, 469.00,
        42.21, 42.21, 0.00, 84.42, 553.42, 0.00, 553.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c2354bd6-0250-5fa5-a46d-a8b7c79a4ab0', NULL,
        FALSE, 'be465642-17c7-5ab1-97a0-9edace362435', '2026-09-12T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '304c82ba-ed3a-5383-bbb8-70069edb29c0', '9085342f-0838-5d25-bd3d-077b3ce22e6a', 'Service', 'Mechanical Brake Adjustment', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '4a101f91-beee-5d84-9646-12b6d2fa398c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '39a968c1-6bb3-5aaf-a6ff-f43ddf25d970', '9085342f-0838-5d25-bd3d-077b3ce22e6a', 'Service', 'Chain Cleaning & Lubrication', '998729', 1, 249.00, 0.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-12T15:15:00+05:30'::timestamptz
    WHERE Id = '9085342f-0838-5d25-bd3d-077b3ce22e6a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '8f38117e-585f-59e7-afa0-5ecbcf7799b7', '9085342f-0838-5d25-bd3d-077b3ce22e6a', 'Cash', 'TXN-MAIN-SEED-0075', 553.42, 'Completed', '2026-09-12T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5e2e7000-df7a-5368-a0b2-6018b6bdb155', '2026-09-12T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 553.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '9085342f-0838-5d25-bd3d-077b3ce22e6a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3c8650a0-5bac-5099-9ae5-da316a09036e', v_main_center, 'JE-INV-MAIN-SEED-0076', '2026-10-14'::date, 'InvoiceIssue', '750a2409-abe0-541b-ab39-bd993d6023db', 'Invoice MAIN-SEED-0076', 5181.80, 5181.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('35b300eb-c4be-59c5-9b0f-33afa5078ded', '3c8650a0-5bac-5099-9ae5-da316a09036e', 1, v_acc_ar, 3494.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f7baf31d-a7a1-5dce-aec0-0076f2f48fce', '3c8650a0-5bac-5099-9ae5-da316a09036e', 2, v_acc_svc_rev, 0.00, 180.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('73968b46-79a3-5b76-a5b2-88a24e13054e', '3c8650a0-5bac-5099-9ae5-da316a09036e', 3, v_acc_part_rev, 0.00, 2840.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4b422122-abe6-558c-84f1-ad7edc993ce1', '3c8650a0-5bac-5099-9ae5-da316a09036e', 4, v_acc_out_tax, 0.00, 474.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('64a56d9d-6f8e-5a12-8225-9e17c2ace50a', '3c8650a0-5bac-5099-9ae5-da316a09036e', 5, v_acc_cogs, 1687.20, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ce82e8c7-c4cc-55d5-8072-bb4c9f594347', '3c8650a0-5bac-5099-9ae5-da316a09036e', 6, v_acc_wip, 0.00, 1687.20, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c4e147d1-2805-5da1-96a2-38024001d25b', v_main_center, 'JE-PAY-MAIN-SEED-0076', '2026-10-14'::date, 'CustomerPayment', 'c7f86ca3-d666-53a7-9bd4-c9f129dc3588', 'Payment MAIN-SEED-0076', 3494.60, 3494.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57e77113-0cb1-5910-91f5-7c29c8fba099', 'c4e147d1-2805-5da1-96a2-38024001d25b', 1, v_acc_upi, 3494.60, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8ece0839-1cda-5815-9dc7-df6efe7a4ed5', 'c4e147d1-2805-5da1-96a2-38024001d25b', 2, v_acc_ar, 0.00, 3494.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '750a2409-abe0-541b-ab39-bd993d6023db') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '750a2409-abe0-541b-ab39-bd993d6023db', '373768bb-064b-5070-b4fa-4b9a5a19204c', v_main_center, 'MAIN-SEED-0076', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3020.00, 0.00, 3020.00,
        237.30, 237.30, 0.00, 474.60, 3494.60, 0.00, 3494.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '3c8650a0-5bac-5099-9ae5-da316a09036e', '3c8650a0-5bac-5099-9ae5-da316a09036e',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9cfca381-ced4-5ea1-b0d8-6ad063e65e77', '750a2409-abe0-541b-ab39-bd993d6023db', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7c424050-415a-51d0-a198-faa127a8eeed', '750a2409-abe0-541b-ab39-bd993d6023db', 'Part', 'Workshop Tubeless Sealant 1 Litre', '3824', 1, 1690.00, 0.00, 1690.00,
        18.00, 152.10, 152.10, 0.00, 1994.20,
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', NULL, 'eb3d22e9-da4b-525a-9dc8-462336754c7f',
        'e20f66e5-7fad-5a87-bfa8-ea5deb5de74c', 980.0000, 980.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '9f681b24-3aba-5967-9305-5fcccadd303d', '750a2409-abe0-541b-ab39-bd993d6023db', '7c424050-415a-51d0-a198-faa127a8eeed', '3803934d-183d-5a98-b95a-293c76125f54', 1, 980.0000, 980.00, 'Known', '3c8650a0-5bac-5099-9ae5-da316a09036e', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ebb834dc-5072-509a-aa10-f253c915f657', '750a2409-abe0-541b-ab39-bd993d6023db', 'Part', '8-Speed Cassette 11-32T', '8714', 1, 1150.00, 0.00, 1150.00,
        12.00, 69.00, 69.00, 0.00, 1288.00,
        'a5ae0317-bd66-5fda-9789-ed92f18cff17', NULL, 'f941d3af-cfb6-5143-a436-c5b262c4a78f',
        '6f857973-8374-568f-a3ca-c5c099e069ee', 707.2000, 707.20,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '11c78e27-2723-5172-b40a-f7709b1ec59a', '750a2409-abe0-541b-ab39-bd993d6023db', 'ebb834dc-5072-509a-aa10-f253c915f657', '1ec74265-5e42-53f6-a684-4a6b0ab3f4e8', 1, 707.2000, 707.20, 'Known', '3c8650a0-5bac-5099-9ae5-da316a09036e', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-14T16:15:00+05:30'::timestamptz
    WHERE Id = '750a2409-abe0-541b-ab39-bd993d6023db' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c7f86ca3-d666-53a7-9bd4-c9f129dc3588', '750a2409-abe0-541b-ab39-bd993d6023db', 'UPI', 'TXN-MAIN-SEED-0076', 3494.60, 'Completed', '2026-10-14T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c4e147d1-2805-5da1-96a2-38024001d25b', '2026-10-14T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3494.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '750a2409-abe0-541b-ab39-bd993d6023db' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('df58da3c-c296-5e20-aed0-3beef80b035e', v_main_center, 'JE-INV-MAIN-SEED-0077', '2026-12-17'::date, 'InvoiceIssue', 'f984babe-eec4-50eb-ba8e-248ddb1e491a', 'Invoice MAIN-SEED-0077', 2924.80, 2924.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57ce343a-5068-5922-b308-43b23db178a5', 'df58da3c-c296-5e20-aed0-3beef80b035e', 1, v_acc_ar, 1999.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a1dab5e1-b89b-522d-ac39-a2f602546b8d', 'df58da3c-c296-5e20-aed0-3beef80b035e', 2, v_acc_svc_rev, 0.00, 280.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a68c682e-e7c1-5ea8-bc9a-609887d2ddaa', 'df58da3c-c296-5e20-aed0-3beef80b035e', 3, v_acc_part_rev, 0.00, 1490.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('79e96ad6-7302-56ab-8114-244c63c93e9b', 'df58da3c-c296-5e20-aed0-3beef80b035e', 4, v_acc_out_tax, 0.00, 229.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4ac1c2f4-5a07-50d0-9691-aed4c3017717', 'df58da3c-c296-5e20-aed0-3beef80b035e', 5, v_acc_cogs, 925.60, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6dd2a163-c723-5624-967c-689e01cd6fdd', 'df58da3c-c296-5e20-aed0-3beef80b035e', 6, v_acc_wip, 0.00, 925.60, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('63be7f2d-7487-51a3-b36f-5f441b2b1817', v_main_center, 'JE-PAY-MAIN-SEED-0077', '2026-12-17'::date, 'CustomerPayment', 'e6e9abd6-2ae3-5eca-9e78-82efaee1660a', 'Payment MAIN-SEED-0077', 1999.20, 1999.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50dac0fb-49bc-561d-9bcd-d6cd07e1614b', '63be7f2d-7487-51a3-b36f-5f441b2b1817', 1, v_acc_cash, 1999.20, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e789c64a-addb-5ad0-ba70-30ebdf55fb35', '63be7f2d-7487-51a3-b36f-5f441b2b1817', 2, v_acc_ar, 0.00, 1999.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'f984babe-eec4-50eb-ba8e-248ddb1e491a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'f984babe-eec4-50eb-ba8e-248ddb1e491a', 'd6324627-50bb-50ce-bbbf-6066eac1641f', v_main_center, 'MAIN-SEED-0077', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1770.00, 0.00, 1770.00,
        114.60, 114.60, 0.00, 229.20, 1999.20, 0.00, 1999.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'df58da3c-c296-5e20-aed0-3beef80b035e', 'df58da3c-c296-5e20-aed0-3beef80b035e',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b3cbec43-2125-5b96-a30a-2880b61347df', 'f984babe-eec4-50eb-ba8e-248ddb1e491a', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '460c4d07-3103-5f05-ad0f-688e84d5087a', 'f984babe-eec4-50eb-ba8e-248ddb1e491a', 'Part', '9-Speed Cassette 11-34T', '8714', 1, 1490.00, 0.00, 1490.00,
        12.00, 89.40, 89.40, 0.00, 1668.80,
        '49b3d96f-d118-5dc3-846a-1ee5a84562b7', NULL, '8c2fdcde-21f8-58f5-b9da-5655d1f802b1',
        '8b2ade87-34be-56f1-b5cd-57390278655f', 925.6000, 925.60,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '650ec99c-152f-53a8-a6af-548c1b2c7f4d', 'f984babe-eec4-50eb-ba8e-248ddb1e491a', '460c4d07-3103-5f05-ad0f-688e84d5087a', '89b9bfa5-e625-503f-a359-e004330ee362', 1, 925.6000, 925.60, 'Known', 'df58da3c-c296-5e20-aed0-3beef80b035e', '2026-12-17T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-17T18:15:00+05:30'::timestamptz
    WHERE Id = 'f984babe-eec4-50eb-ba8e-248ddb1e491a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e6e9abd6-2ae3-5eca-9e78-82efaee1660a', 'f984babe-eec4-50eb-ba8e-248ddb1e491a', 'Cash', 'TXN-MAIN-SEED-0077', 1999.20, 'Completed', '2026-12-17T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '63be7f2d-7487-51a3-b36f-5f441b2b1817', '2026-12-17T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1999.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'f984babe-eec4-50eb-ba8e-248ddb1e491a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ab9ad04c-1e02-5aa5-8b82-d452b3706e2f', v_main_center, 'JE-INV-MAIN-SEED-0078', '2026-07-11'::date, 'InvoiceIssue', '1981319a-9e08-54a8-b3b3-742ee239c078', 'Invoice MAIN-SEED-0078', 824.82, 824.82, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ede2627c-8e57-5ad4-bfd7-6069388b1465', 'ab9ad04c-1e02-5aa5-8b82-d452b3706e2f', 1, v_acc_ar, 824.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7e110131-1611-5fe3-8ead-1287474d0cf9', 'ab9ad04c-1e02-5aa5-8b82-d452b3706e2f', 2, v_acc_svc_rev, 0.00, 699.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c733ce35-45f8-5c4b-ae1c-4e660ef14c41', 'ab9ad04c-1e02-5aa5-8b82-d452b3706e2f', 3, v_acc_out_tax, 0.00, 125.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('42900723-bf43-5ba3-b4a3-fe75999f58aa', v_main_center, 'JE-PAY-MAIN-SEED-0078', '2026-07-11'::date, 'CustomerPayment', 'e60f1e28-4439-5691-accb-c9b73cb6e2c4', 'Payment MAIN-SEED-0078', 824.82, 824.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2e2d677e-481a-5b30-baf7-7fc81416360e', '42900723-bf43-5ba3-b4a3-fe75999f58aa', 1, v_acc_upi, 824.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9c8076c7-eccb-5ecc-bd9e-d69731929390', '42900723-bf43-5ba3-b4a3-fe75999f58aa', 2, v_acc_ar, 0.00, 824.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '1981319a-9e08-54a8-b3b3-742ee239c078') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '1981319a-9e08-54a8-b3b3-742ee239c078', 'd826e464-60be-52ad-b094-38a1eafdb4c7', v_main_center, 'MAIN-SEED-0078', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 749.00, 50.00, 699.00,
        62.91, 62.91, 0.00, 125.82, 824.82, 0.00, 824.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'ab9ad04c-1e02-5aa5-8b82-d452b3706e2f', NULL,
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0078',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ceca3e37-710b-563f-aa6c-f1c146e815f4', '1981319a-9e08-54a8-b3b3-742ee239c078', 'Service', 'Gear Tuning & Derailleur Indexing', '998729', 1, 299.00, 50.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '34673427-576c-5a6c-880c-073268b77c2b', '1981319a-9e08-54a8-b3b3-742ee239c078', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-11T13:15:00+05:30'::timestamptz
    WHERE Id = '1981319a-9e08-54a8-b3b3-742ee239c078' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e60f1e28-4439-5691-accb-c9b73cb6e2c4', '1981319a-9e08-54a8-b3b3-742ee239c078', 'UPI', 'TXN-MAIN-SEED-0078', 824.82, 'Completed', '2026-07-11T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '42900723-bf43-5ba3-b4a3-fe75999f58aa', '2026-07-11T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 824.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '1981319a-9e08-54a8-b3b3-742ee239c078' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cf31e46f-2435-52a7-8ca0-32fe28615803', v_main_center, 'JE-INV-MAIN-SEED-0079', '2026-08-12'::date, 'InvoiceIssue', 'a626d1a4-b1c0-5542-893b-8f4269d63cca', 'Invoice MAIN-SEED-0079', 541.25, 541.25, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0847eb74-380d-510a-834c-15d2f45c0d80', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 1, v_acc_ar, 493.10, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0f11626b-628e-57fe-a13e-3c10433c70bc', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 2, v_acc_svc_rev, 0.00, 320.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b254c7c6-4201-5f93-b321-422ade3d9685', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 3, v_acc_part_rev, 0.00, 110.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('597dc681-78ab-53d0-9697-407e4891560b', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 4, v_acc_out_tax, 0.00, 63.10, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d7034778-678f-5fe6-ba4f-853f6a5c41bd', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 5, v_acc_cogs, 48.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1df02737-709b-5501-89aa-dc482fbc725d', 'cf31e46f-2435-52a7-8ca0-32fe28615803', 6, v_acc_wip, 0.00, 48.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('20846f0a-3e77-593b-a74d-9393ddc47055', v_main_center, 'JE-PAY-MAIN-SEED-0079', '2026-08-12'::date, 'CustomerPayment', '6eade936-ef85-5c2f-9596-3e90141e4c8f', 'Payment MAIN-SEED-0079', 493.10, 493.10, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0fadf5e0-5b5e-5d34-b519-7ef1c45fa1ca', '20846f0a-3e77-593b-a74d-9393ddc47055', 1, v_acc_cash, 493.10, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('59a1afae-9196-5041-8222-38663c597f4b', '20846f0a-3e77-593b-a74d-9393ddc47055', 2, v_acc_ar, 0.00, 493.10, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'a626d1a4-b1c0-5542-893b-8f4269d63cca') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'a626d1a4-b1c0-5542-893b-8f4269d63cca', '035b57ca-1be7-57fd-9877-345b2cdb6c63', v_main_center, 'MAIN-SEED-0079', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 430.00, 0.00, 430.00,
        31.55, 31.55, 0.00, 63.10, 493.10, 0.00, 493.10,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'cf31e46f-2435-52a7-8ca0-32fe28615803', 'cf31e46f-2435-52a7-8ca0-32fe28615803',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'da64df0d-79d2-5de0-bbae-48632c607aa5', 'a626d1a4-b1c0-5542-893b-8f4269d63cca', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '21d0ac13-ff2b-5ba8-98ea-0a93f7df5243', 'a626d1a4-b1c0-5542-893b-8f4269d63cca', 'Part', 'Stainless Brake Inner Cable', '8714', 1, 110.00, 0.00, 110.00,
        5.00, 2.75, 2.75, 0.00, 115.50,
        '016241b2-5c37-54f1-8573-28aa81d90b2a', NULL, 'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db',
        '716a2013-e722-560e-bcda-9bbd729630e2', 48.1500, 48.15,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '9e190107-f19e-55e2-adbd-3d472d73c61f', 'a626d1a4-b1c0-5542-893b-8f4269d63cca', '21d0ac13-ff2b-5ba8-98ea-0a93f7df5243', 'e3a1ba02-42b6-5ad6-9eed-7c4d5a0ec2a1', 1, 48.1500, 48.15, 'Known', 'cf31e46f-2435-52a7-8ca0-32fe28615803', '2026-08-12T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-12T14:15:00+05:30'::timestamptz
    WHERE Id = 'a626d1a4-b1c0-5542-893b-8f4269d63cca' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6eade936-ef85-5c2f-9596-3e90141e4c8f', 'a626d1a4-b1c0-5542-893b-8f4269d63cca', 'Cash', 'TXN-MAIN-SEED-0079', 493.10, 'Completed', '2026-08-12T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '20846f0a-3e77-593b-a74d-9393ddc47055', '2026-08-12T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 493.10, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'a626d1a4-b1c0-5542-893b-8f4269d63cca' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', v_main_center, 'JE-INV-MAIN-SEED-0080', '2026-09-13'::date, 'InvoiceIssue', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', 'Invoice MAIN-SEED-0080', 1296.14, 1296.14, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('35f4b8a1-9002-5c83-9fb3-b931219bb20a', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 1, v_acc_ar, 1165.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('819aa283-ddfe-560d-ad4e-781b12ca2f8e', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f0417a72-ad9b-595c-af71-1620f413a1aa', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 3, v_acc_part_rev, 0.00, 250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('04c042a4-338c-53b7-aa5f-0c651c928729', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 4, v_acc_out_tax, 0.00, 165.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e365e893-e9d9-5809-867b-ac57762d414a', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 5, v_acc_cogs, 131.14, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a617575f-19e7-5453-921c-6186a997e89b', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', 6, v_acc_wip, 0.00, 131.14, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c985c305-3434-56b7-ad7c-566a9b830cf6', v_main_center, 'JE-PAY-MAIN-SEED-0080', '2026-09-13'::date, 'CustomerPayment', '27058891-e9ae-54f6-94e4-6ba5dc4c851e', 'Payment MAIN-SEED-0080', 1165.00, 1165.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('53d05db1-67f8-5d68-9533-0a43c9be5bb9', 'c985c305-3434-56b7-ad7c-566a9b830cf6', 1, v_acc_upi, 1165.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e869f096-5cef-5009-afb5-a9bc17ddddce', 'c985c305-3434-56b7-ad7c-566a9b830cf6', 2, v_acc_ar, 0.00, 1165.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', '67962172-b18b-5377-acd2-59a89c37f542', v_main_center, 'MAIN-SEED-0080', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1000.00, 0.00, 1000.00,
        82.50, 82.50, 0.00, 165.00, 1165.00, 0.00, 1165.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '27782760-cea9-5ac9-ad81-c6774c79927e', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', 'Service', 'Gear Cable & Housing Replacement', '998729', 1, 300.00, 0.00, 300.00,
        18.00, 27.00, 27.00, 0.00, 354.00,
        NULL, 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0e7fd1b3-5305-5f0a-877d-9cef16f21ccb', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2100f487-910d-584c-89da-a3f7988dfe11', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, '3d329118-e56e-5482-b4a2-115efc42bb62',
        '0149b079-d115-589e-862c-947cde646bf0', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '613cd6a4-ac2c-54fa-a2a4-14cfaab210af', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', '2100f487-910d-584c-89da-a3f7988dfe11', '99b9b05f-c4b4-5857-9474-09175474a1ff', 1, 131.1360, 131.14, 'Known', '454ac4c7-ad2d-5834-b5b7-50b16d5f9e87', '2026-09-13T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-13T15:15:00+05:30'::timestamptz
    WHERE Id = 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '27058891-e9ae-54f6-94e4-6ba5dc4c851e', 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b', 'UPI', 'TXN-MAIN-SEED-0080', 1165.00, 'Completed', '2026-09-13T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c985c305-3434-56b7-ad7c-566a9b830cf6', '2026-09-13T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1165.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'fb9e9d83-de0b-5ed0-b4c9-3b7641fa470b' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e389b36b-6edf-54d5-ab25-ebfb143357ce', v_main_center, 'JE-INV-MAIN-SEED-0081', '2026-11-16'::date, 'InvoiceIssue', '1f31922d-016c-5f13-bb87-5da9d49bccf6', 'Invoice MAIN-SEED-0081', 883.82, 883.82, 'Posted', 'be465642-17c7-5ab1-97a0-9edace362435', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ec2c0601-3f90-54e3-861a-d1b4c830c29f', 'e389b36b-6edf-54d5-ab25-ebfb143357ce', 1, v_acc_ar, 883.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8789bbef-9f20-5ba8-8eff-c5d096f318e5', 'e389b36b-6edf-54d5-ab25-ebfb143357ce', 2, v_acc_svc_rev, 0.00, 749.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e7ba29bf-d6b0-5c31-8ae3-d8129e931ab5', 'e389b36b-6edf-54d5-ab25-ebfb143357ce', 3, v_acc_out_tax, 0.00, 134.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6f23f546-67a5-5326-abad-a2fa70f0e754', v_main_center, 'JE-PAY-MAIN-SEED-0081', '2026-11-16'::date, 'CustomerPayment', 'a0c8cc40-8599-5812-9111-304195f49dda', 'Payment MAIN-SEED-0081', 883.82, 883.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a7386008-be9e-51a0-9658-a8d448b6f727', '6f23f546-67a5-5326-abad-a2fa70f0e754', 1, v_acc_cash, 883.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f42f63a-4720-5191-8fa3-eddc9f24e5d4', '6f23f546-67a5-5326-abad-a2fa70f0e754', 2, v_acc_ar, 0.00, 883.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '1f31922d-016c-5f13-bb87-5da9d49bccf6') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '1f31922d-016c-5f13-bb87-5da9d49bccf6', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', v_main_center, 'MAIN-SEED-0081', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 749.00, 0.00, 749.00,
        67.41, 67.41, 0.00, 134.82, 883.82, 0.00, 883.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'e389b36b-6edf-54d5-ab25-ebfb143357ce', NULL,
        FALSE, 'be465642-17c7-5ab1-97a0-9edace362435', '2026-11-16T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0e1aa703-3d30-549a-84ab-cba2866fcd34', '1f31922d-016c-5f13-bb87-5da9d49bccf6', 'Service', 'Chain & Cassette Replacement', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, 'bc551533-9f67-53a6-9172-b1132be93062', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b4ad801f-62ae-5431-acb4-709f905810e3', '1f31922d-016c-5f13-bb87-5da9d49bccf6', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-16T17:15:00+05:30'::timestamptz
    WHERE Id = '1f31922d-016c-5f13-bb87-5da9d49bccf6' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a0c8cc40-8599-5812-9111-304195f49dda', '1f31922d-016c-5f13-bb87-5da9d49bccf6', 'Cash', 'TXN-MAIN-SEED-0081', 883.82, 'Completed', '2026-11-16T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '6f23f546-67a5-5326-abad-a2fa70f0e754', '2026-11-16T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 883.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '1f31922d-016c-5f13-bb87-5da9d49bccf6' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0a860e01-2f09-532b-9ba7-7d1a79f98e8f', v_main_center, 'JE-INV-MAIN-SEED-0082', '2026-12-18'::date, 'InvoiceIssue', 'f7385a7d-b340-5456-916d-22bcf22ebf19', 'Invoice MAIN-SEED-0082', 6514.75, 6514.75, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e0ed260-ac55-52f5-a586-8bdefd272329', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 1, v_acc_ar, 4336.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a556bf3d-be48-5fbd-9519-92f8a373203c', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('47036ca7-aab2-5d0f-8953-7046127145d1', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 3, v_acc_part_rev, 0.00, 3450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1152509b-6daf-5f2c-95d3-4f0d717e2f6e', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 4, v_acc_out_tax, 0.00, 486.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5c5d3e20-2149-55a6-b656-13f87b4e13b3', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 5, v_acc_cogs, 2178.75, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b1f4c2b2-7f90-59f9-8c18-3e4b6506af2d', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', 6, v_acc_wip, 0.00, 2178.75, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2fc65b9d-0569-5ce3-875a-3ceadc37fe0f', v_main_center, 'JE-PAY-MAIN-SEED-0082', '2026-12-18'::date, 'CustomerPayment', 'f476b349-6723-5525-af33-e011dd498ab3', 'Payment MAIN-SEED-0082', 4336.00, 4336.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6b81d916-314c-5333-a355-9149f941ef79', '2fc65b9d-0569-5ce3-875a-3ceadc37fe0f', 1, v_acc_upi, 4336.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2708a31b-ab73-5886-aa18-8abe35a8d471', '2fc65b9d-0569-5ce3-875a-3ceadc37fe0f', 2, v_acc_ar, 0.00, 4336.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'f7385a7d-b340-5456-916d-22bcf22ebf19') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'f7385a7d-b340-5456-916d-22bcf22ebf19', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', v_main_center, 'MAIN-SEED-0082', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3850.00, 0.00, 3850.00,
        243.00, 243.00, 0.00, 486.00, 4336.00, 0.00, 4336.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '82b54831-c761-5bbb-baad-086344ea7c25', 'f7385a7d-b340-5456-916d-22bcf22ebf19', 'Service', 'Wheel Hub Overhaul (Per Wheel)', '998729', 1, 400.00, 0.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '6a408db9-5a6b-5498-8070-a49666b6d1aa', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ca423446-8c77-56fc-a4b9-285b368ab47a', 'f7385a7d-b340-5456-916d-22bcf22ebf19', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, '4c182b9e-112a-546b-ae1e-b8b97162ba94',
        '21d0c983-f57a-5497-a394-6fe0865bcbee', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '8d239618-86bb-597a-a260-c09d7a9f8e40', 'f7385a7d-b340-5456-916d-22bcf22ebf19', 'ca423446-8c77-56fc-a4b9-285b368ab47a', '192cf376-32f0-5539-a64e-b3e2eb28711f', 1, 2178.7500, 2178.75, 'Known', '0a860e01-2f09-532b-9ba7-7d1a79f98e8f', '2026-12-18T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-18T18:15:00+05:30'::timestamptz
    WHERE Id = 'f7385a7d-b340-5456-916d-22bcf22ebf19' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'f476b349-6723-5525-af33-e011dd498ab3', 'f7385a7d-b340-5456-916d-22bcf22ebf19', 'UPI', 'TXN-MAIN-SEED-0082', 4336.00, 'Completed', '2026-12-18T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2fc65b9d-0569-5ce3-875a-3ceadc37fe0f', '2026-12-18T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4336.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'f7385a7d-b340-5456-916d-22bcf22ebf19' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4fa89341-914c-5722-aa31-bb7c2e257c30', v_main_center, 'JE-INV-MAIN-SEED-0083', '2026-07-12'::date, 'InvoiceIssue', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Invoice MAIN-SEED-0083', 2390.40, 2390.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57ccbab8-e7a8-5f73-9233-2b7f1ad2bf57', '4fa89341-914c-5722-aa31-bb7c2e257c30', 1, v_acc_ar, 1870.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('81aa2372-9f44-5b57-adff-92830fe3a4cf', '4fa89341-914c-5722-aa31-bb7c2e257c30', 2, v_acc_svc_rev, 0.00, 600.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a562c26c-f20e-590d-88be-f87b89db36a0', '4fa89341-914c-5722-aa31-bb7c2e257c30', 3, v_acc_part_rev, 0.00, 1010.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('32e12f90-88a8-5d1f-ad6e-5713387c5c55', '4fa89341-914c-5722-aa31-bb7c2e257c30', 4, v_acc_out_tax, 0.00, 260.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5e8ea00a-8110-54c1-b70d-912be409a096', '4fa89341-914c-5722-aa31-bb7c2e257c30', 5, v_acc_cogs, 520.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('697e799e-444c-58c6-a655-8cc8fc095cf8', '4fa89341-914c-5722-aa31-bb7c2e257c30', 6, v_acc_wip, 0.00, 520.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c0ddd2d9-a552-5dd7-8a7a-dada3709009d', v_main_center, 'JE-PAY-MAIN-SEED-0083', '2026-07-12'::date, 'CustomerPayment', '0e641752-a509-5197-a46c-1ad7e31a447f', 'Payment MAIN-SEED-0083', 1870.40, 1870.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f329c9a2-2ab2-5312-8d09-ef2c0f63b4f6', 'c0ddd2d9-a552-5dd7-8a7a-dada3709009d', 1, v_acc_cash, 1870.40, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5d32727d-a7e1-5f4a-a225-0f83b41e5503', 'c0ddd2d9-a552-5dd7-8a7a-dada3709009d', 2, v_acc_ar, 0.00, 1870.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'f58779eb-0077-5fe4-ac4b-95105d7b8f71') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'f58779eb-0077-5fe4-ac4b-95105d7b8f71', '29e64983-8fee-5450-980a-25474cc7440d', v_main_center, 'MAIN-SEED-0083', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1610.00, 0.00, 1610.00,
        130.20, 130.20, 0.00, 260.40, 1870.40, 0.00, 1870.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '4fa89341-914c-5722-aa31-bb7c2e257c30', '4fa89341-914c-5722-aa31-bb7c2e257c30',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '47da025d-0933-5c95-a377-62a36a5a1100', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Service', 'Spoke Replacement & Re-Tension', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '12744d3e-b22d-5d11-866d-5fba277c0c1b', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Service', 'Air Fork Pressure & Rebound Setup', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '507c147f-5706-5c43-a271-5dc5e61c93e4', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e2cd7932-baf1-5918-aa2f-915865d4e844', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Part', 'Integrated Headset Bearing 41.8mm', '8482', 1, 520.00, 0.00, 520.00,
        18.00, 46.80, 46.80, 0.00, 613.60,
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', NULL, '7e0e54b6-0210-5d45-87da-076932937c42',
        '2fea761e-e1f0-50b6-a70a-a437b28a6fcf', 280.0000, 280.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'c7742ca6-e036-5c9a-a3d7-3650c9a574e9', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'e2cd7932-baf1-5918-aa2f-915865d4e844', '16633970-a56d-5294-95c8-868e20755219', 1, 280.0000, 280.00, 'Known', '4fa89341-914c-5722-aa31-bb7c2e257c30', '2026-07-12T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '80cae9ba-4963-5433-bff2-e7b9e07bbef5', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Part', 'Lock-On MTB Handlebar Grips', '8714', 1, 490.00, 0.00, 490.00,
        12.00, 29.40, 29.40, 0.00, 548.80,
        'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', NULL, '08d112bc-3a86-515f-bbb3-95a60641e843',
        '8fd8ef87-5d8a-5453-a2cd-896c482657b1', 240.0000, 240.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '1089f605-e88e-5310-a3ad-3e60aa61e6f0', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', '80cae9ba-4963-5433-bff2-e7b9e07bbef5', '1a39fa62-ace9-528a-aff7-95b5db760961', 1, 240.0000, 240.00, 'Known', '4fa89341-914c-5722-aa31-bb7c2e257c30', '2026-07-12T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-12T13:15:00+05:30'::timestamptz
    WHERE Id = 'f58779eb-0077-5fe4-ac4b-95105d7b8f71' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '0e641752-a509-5197-a46c-1ad7e31a447f', 'f58779eb-0077-5fe4-ac4b-95105d7b8f71', 'Cash', 'TXN-MAIN-SEED-0083', 1870.40, 'Completed', '2026-07-12T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c0ddd2d9-a552-5dd7-8a7a-dada3709009d', '2026-07-12T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1870.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'f58779eb-0077-5fe4-ac4b-95105d7b8f71' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cc14e987-190b-58a9-9fc9-e569f0c5390b', v_main_center, 'JE-INV-MAIN-SEED-0084', '2026-08-13'::date, 'InvoiceIssue', '2aaf8a45-6833-5da4-990c-439d59822ad0', 'Invoice MAIN-SEED-0084', 1884.00, 1884.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0de3c98a-1f30-5cfe-9970-ff0d6de9c406', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 1, v_acc_ar, 1424.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cf99f482-5c29-5b3f-afc9-858917a2bc65', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d1856a47-821e-5f2c-84d9-a29e417bce3f', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('766cfe40-bc96-5429-a3d4-471fbfa148b9', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 4, v_acc_out_tax, 0.00, 174.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5edfa8b2-a2cf-508a-9e69-52b946e1a6af', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 5, v_acc_cogs, 460.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('732688d2-ea4d-56c8-8c30-d01d6a94e2b6', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 6, v_acc_wip, 0.00, 460.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('23cee362-8405-5413-938e-f6feb4496ab6', v_main_center, 'JE-PAY-MAIN-SEED-0084', '2026-08-13'::date, 'CustomerPayment', '32dd956c-0797-50d4-b566-daf0b58d0065', 'Payment MAIN-SEED-0084', 1424.00, 1424.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97b7454e-5845-5ddb-b7a5-c1c8346345ca', '23cee362-8405-5413-938e-f6feb4496ab6', 1, v_acc_upi, 1424.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ead4dc4a-8852-5467-8005-ed7ffff6cccc', '23cee362-8405-5413-938e-f6feb4496ab6', 2, v_acc_ar, 0.00, 1424.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '2aaf8a45-6833-5da4-990c-439d59822ad0') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '2aaf8a45-6833-5da4-990c-439d59822ad0', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', v_main_center, 'MAIN-SEED-0084', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1300.00, 50.00, 1250.00,
        87.00, 87.00, 0.00, 174.00, 1424.00, 0.00, 1424.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'cc14e987-190b-58a9-9fc9-e569f0c5390b', 'cc14e987-190b-58a9-9fc9-e569f0c5390b',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0084',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'd6b4a936-10b0-5873-bd7d-c21156d196d0', '2aaf8a45-6833-5da4-990c-439d59822ad0', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 50.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ce8ca806-6513-54de-9657-ffe8bad78b05', '2aaf8a45-6833-5da4-990c-439d59822ad0', 'Part', 'Alloy Platform Flat Pedals (Pair)', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '0e68cf8c-a92e-55d8-b988-bf59058edef2', NULL, 'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785',
        '30f92330-2bb4-5f33-abb3-2aab82a42ae1', 460.0000, 460.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '00e0d435-28c1-52fc-bbd8-3db15b67fb69', '2aaf8a45-6833-5da4-990c-439d59822ad0', 'ce8ca806-6513-54de-9657-ffe8bad78b05', '0c70d630-8274-5377-9e05-70de7ce76023', 1, 460.0000, 460.00, 'Known', 'cc14e987-190b-58a9-9fc9-e569f0c5390b', '2026-08-13T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-13T14:15:00+05:30'::timestamptz
    WHERE Id = '2aaf8a45-6833-5da4-990c-439d59822ad0' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '32dd956c-0797-50d4-b566-daf0b58d0065', '2aaf8a45-6833-5da4-990c-439d59822ad0', 'UPI', 'TXN-MAIN-SEED-0084', 1424.00, 'Completed', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '23cee362-8405-5413-938e-f6feb4496ab6', '2026-08-13T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1424.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '2aaf8a45-6833-5da4-990c-439d59822ad0' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1a584d44-cfec-543d-bc75-7731c58648df', v_main_center, 'JE-INV-MAIN-SEED-0085', '2026-10-16'::date, 'InvoiceIssue', '304ff275-a795-5ac0-bafa-efc10671af03', 'Invoice MAIN-SEED-0085', 4113.00, 4113.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1fef4931-ef26-5fbd-b5c2-65f9e11a5140', '1a584d44-cfec-543d-bc75-7731c58648df', 1, v_acc_ar, 2910.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('28004c6d-0327-5677-be8a-8e6ffb8da6a1', '1a584d44-cfec-543d-bc75-7731c58648df', 2, v_acc_svc_rev, 0.00, 450.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f2b7ffc-6477-50df-bb43-25618fd473f4', '1a584d44-cfec-543d-bc75-7731c58648df', 3, v_acc_part_rev, 0.00, 2100.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d1ddb5d9-70fa-54b9-ba2f-38cdb1823a90', '1a584d44-cfec-543d-bc75-7731c58648df', 4, v_acc_out_tax, 0.00, 360.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f9d7a88b-98c3-555a-bd9f-7335174b6ec5', '1a584d44-cfec-543d-bc75-7731c58648df', 5, v_acc_cogs, 1203.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0745ea55-6dc1-59e5-844e-0385c2ee0ba0', '1a584d44-cfec-543d-bc75-7731c58648df', 6, v_acc_wip, 0.00, 1203.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d1120e9a-77ea-5ba2-90b8-08183297aaff', v_main_center, 'JE-PAY-MAIN-SEED-0085', '2026-10-16'::date, 'CustomerPayment', '04095de8-2ec0-52f7-b8ae-d1f626227f33', 'Payment MAIN-SEED-0085', 2910.00, 2910.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9d068921-717c-5520-8f98-7ae9a431ca7c', 'd1120e9a-77ea-5ba2-90b8-08183297aaff', 1, v_acc_cash, 2910.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9ce4d563-4c90-5708-b97b-712ac36b7b55', 'd1120e9a-77ea-5ba2-90b8-08183297aaff', 2, v_acc_ar, 0.00, 2910.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '304ff275-a795-5ac0-bafa-efc10671af03') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '304ff275-a795-5ac0-bafa-efc10671af03', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', v_main_center, 'MAIN-SEED-0085', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2550.00, 0.00, 2550.00,
        180.00, 180.00, 0.00, 360.00, 2910.00, 0.00, 2910.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '1a584d44-cfec-543d-bc75-7731c58648df', '1a584d44-cfec-543d-bc75-7731c58648df',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '22d9cd77-8f76-57cf-b90f-479c2579333b', '304ff275-a795-5ac0-bafa-efc10671af03', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'eacdfe82-99e5-5465-97eb-22c89b1e3726', '304ff275-a795-5ac0-bafa-efc10671af03', 'Part', 'Wet Weather Ceramic Chain Lube 120ml', '2710', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        '95293448-aa67-53bc-9d84-6bb4a162197d', NULL, 'd3b96edc-60de-58de-8dfc-16c8bba9b024',
        'd98318ff-f3a4-5bca-8144-8a52a68e8e5f', 230.0000, 230.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'eb122383-73b2-5665-825f-be489d34612c', '304ff275-a795-5ac0-bafa-efc10671af03', 'eacdfe82-99e5-5465-97eb-22c89b1e3726', '9e98dbff-208d-52f4-a58c-901598318cd5', 1, 230.0000, 230.00, 'Known', '1a584d44-cfec-543d-bc75-7731c58648df', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '338120d4-88ee-5693-9739-c56aa6a22084', '304ff275-a795-5ac0-bafa-efc10671af03', 'Part', '11-Speed Bicycle Chain (Shimano HG601)', '8714', 1, 1650.00, 0.00, 1650.00,
        12.00, 99.00, 99.00, 0.00, 1848.00,
        'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', NULL, 'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8',
        '3b923024-53ac-5b67-b373-9c1f35c8ee27', 973.0000, 973.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '52b59746-8517-50b4-b470-e02934fd0762', '304ff275-a795-5ac0-bafa-efc10671af03', '338120d4-88ee-5693-9739-c56aa6a22084', 'ad09572c-8828-5176-8df2-6003fff27bec', 1, 973.0000, 973.00, 'Known', '1a584d44-cfec-543d-bc75-7731c58648df', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-16T16:15:00+05:30'::timestamptz
    WHERE Id = '304ff275-a795-5ac0-bafa-efc10671af03' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '04095de8-2ec0-52f7-b8ae-d1f626227f33', '304ff275-a795-5ac0-bafa-efc10671af03', 'Cash', 'TXN-MAIN-SEED-0085', 2910.00, 'Completed', '2026-10-16T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'd1120e9a-77ea-5ba2-90b8-08183297aaff', '2026-10-16T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2910.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '304ff275-a795-5ac0-bafa-efc10671af03' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7b252c62-c980-53f9-aebf-576f1242e7d1', v_main_center, 'JE-INV-MAIN-SEED-0086', '2026-11-17'::date, 'InvoiceIssue', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'Invoice MAIN-SEED-0086', 2605.60, 2605.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('579a6bb0-b994-5aa0-8bac-66608b24ba61', '7b252c62-c980-53f9-aebf-576f1242e7d1', 1, v_acc_ar, 2265.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('209d0e34-f22c-5657-a888-4f9f435eaa8c', '7b252c62-c980-53f9-aebf-576f1242e7d1', 2, v_acc_svc_rev, 0.00, 1300.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('082995ad-dc3a-5681-82a6-fc22a9e2cf59', '7b252c62-c980-53f9-aebf-576f1242e7d1', 3, v_acc_part_rev, 0.00, 620.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8b117b1c-bc17-56d0-8fa8-87a0dd9bdb79', '7b252c62-c980-53f9-aebf-576f1242e7d1', 4, v_acc_out_tax, 0.00, 345.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('988581bc-dfdf-53a7-8dc0-d7d780aac1dc', '7b252c62-c980-53f9-aebf-576f1242e7d1', 5, v_acc_cogs, 340.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4e5a53dc-02ba-5626-a1da-d1d253a5862c', '7b252c62-c980-53f9-aebf-576f1242e7d1', 6, v_acc_wip, 0.00, 340.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f4ad4d3f-823a-5608-8af0-fb81b0e1cda9', v_main_center, 'JE-PAY-MAIN-SEED-0086', '2026-11-17'::date, 'CustomerPayment', 'a1a94f05-e34e-5b12-a92e-968196644bd7', 'Payment MAIN-SEED-0086', 2265.60, 2265.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9e26d47b-a28c-528f-94d6-d8841fdbdfdf', 'f4ad4d3f-823a-5608-8af0-fb81b0e1cda9', 1, v_acc_upi, 2265.60, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('941f36df-bdbe-5239-87df-7ed5913866cb', 'f4ad4d3f-823a-5608-8af0-fb81b0e1cda9', 2, v_acc_ar, 0.00, 2265.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', '226bf7f0-3771-539a-99f3-c24780a753e0', v_main_center, 'MAIN-SEED-0086', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1920.00, 0.00, 1920.00,
        172.80, 172.80, 0.00, 345.60, 2265.60, 0.00, 2265.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7b252c62-c980-53f9-aebf-576f1242e7d1', '7b252c62-c980-53f9-aebf-576f1242e7d1',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '4c944a6f-1189-5e13-831b-36d8ff51baef', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'Service', 'Bottom Bracket Replacement', '998729', 1, 550.00, 0.00, 550.00,
        18.00, 49.50, 49.50, 0.00, 649.00,
        NULL, '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '68141036-9c1d-5a79-baf7-667796b7c405', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'eec4a1d9-fa27-5633-958b-3733dffb555d', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'Part', 'Tubeless Tyre Sealant 250ml', '3824', 1, 620.00, 0.00, 620.00,
        18.00, 55.80, 55.80, 0.00, 731.60,
        '282a52e2-2d32-5886-bd83-06cb00cb701d', NULL, '0a0f04f9-07ac-5066-867c-bd78890d5841',
        '4729f3cd-0100-5f01-89f3-8451e572adf2', 340.0000, 340.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'ad8adb91-1ba3-5e00-9480-5325e0f600cd', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'eec4a1d9-fa27-5633-958b-3733dffb555d', '15665598-6406-573d-a395-a472bfbe8f7e', 1, 340.0000, 340.00, 'Known', '7b252c62-c980-53f9-aebf-576f1242e7d1', '2026-11-17T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-17T17:15:00+05:30'::timestamptz
    WHERE Id = 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a1a94f05-e34e-5b12-a92e-968196644bd7', 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35', 'UPI', 'TXN-MAIN-SEED-0086', 2265.60, 'Completed', '2026-11-17T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'f4ad4d3f-823a-5608-8af0-fb81b0e1cda9', '2026-11-17T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2265.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd99d86b4-01f5-566f-8b42-d0fd65ca4d35' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('281e06be-7c7c-59fa-a4b7-e57ca53d0e36', v_main_center, 'JE-INV-MAIN-SEED-0087', '2026-12-19'::date, 'InvoiceIssue', '5c7ab5b8-77a8-5641-90d1-f7759887009c', 'Invoice MAIN-SEED-0087', 2661.22, 2661.22, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f17218d-e5a6-528c-861f-12076faec036', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 1, v_acc_ar, 1870.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50c1228a-a63e-5c60-bd9e-e9287601f188', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 2, v_acc_svc_rev, 0.00, 399.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5c15ad53-6cfe-524e-959d-dd363b4e2862', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 3, v_acc_part_rev, 0.00, 1250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('563839a9-642a-56d6-b2dd-e23887056414', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 4, v_acc_out_tax, 0.00, 221.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a63a020f-da0d-59a6-b3bd-783bb0317ba1', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 5, v_acc_cogs, 790.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bb3ee27c-c887-5526-9dfb-42fb2d4278c0', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', 6, v_acc_wip, 0.00, 790.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('797c8ed4-24ce-5cdf-9bdf-d5b80c7e756f', v_main_center, 'JE-PAY-MAIN-SEED-0087', '2026-12-19'::date, 'CustomerPayment', 'c2c36e7d-733f-55be-94dc-92a6f077f979', 'Payment MAIN-SEED-0087', 1870.82, 1870.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6309b4ab-2adf-5488-b3f8-4812cce52369', '797c8ed4-24ce-5cdf-9bdf-d5b80c7e756f', 1, v_acc_cash, 1870.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eaf1925a-2eef-5f8a-841f-0a0799b7e4c4', '797c8ed4-24ce-5cdf-9bdf-d5b80c7e756f', 2, v_acc_ar, 0.00, 1870.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '5c7ab5b8-77a8-5641-90d1-f7759887009c') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '5c7ab5b8-77a8-5641-90d1-f7759887009c', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', v_main_center, 'MAIN-SEED-0087', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1649.00, 0.00, 1649.00,
        110.91, 110.91, 0.00, 221.82, 1870.82, 0.00, 1870.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36',
        FALSE, '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '29fb67dd-9047-5588-ac6d-95b91b8764e7', '5c7ab5b8-77a8-5641-90d1-f7759887009c', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '02d368a2-4eeb-568d-ac2c-97586fbc72d9', '5c7ab5b8-77a8-5641-90d1-f7759887009c', 'Part', '10-Speed Bicycle Chain with Master Link', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', NULL, '98fc77e1-e874-51da-8c5f-68c92cc593d4',
        '46956113-149a-537b-a208-f9a4ff4d87ca', 790.4000, 790.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '9b82a873-b1fd-5814-8f93-8c3e4ca08e28', '5c7ab5b8-77a8-5641-90d1-f7759887009c', '02d368a2-4eeb-568d-ac2c-97586fbc72d9', '18e012bd-d691-559d-ac33-136a2c4b94d4', 1, 790.4000, 790.40, 'Known', '281e06be-7c7c-59fa-a4b7-e57ca53d0e36', '2026-12-19T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-19T18:15:00+05:30'::timestamptz
    WHERE Id = '5c7ab5b8-77a8-5641-90d1-f7759887009c' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c2c36e7d-733f-55be-94dc-92a6f077f979', '5c7ab5b8-77a8-5641-90d1-f7759887009c', 'Cash', 'TXN-MAIN-SEED-0087', 1870.82, 'Completed', '2026-12-19T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '797c8ed4-24ce-5cdf-9bdf-d5b80c7e756f', '2026-12-19T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1870.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '5c7ab5b8-77a8-5641-90d1-f7759887009c' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('023186a2-ac6c-529b-8f12-b7b8ad561c33', v_main_center, 'JE-INV-MAIN-SEED-0088', '2026-07-13'::date, 'InvoiceIssue', '96eeb374-5656-5466-b205-e389d06edbc7', 'Invoice MAIN-SEED-0088', 1416.00, 1416.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7b06ca8b-3922-54d6-a632-b68d41ab8f56', '023186a2-ac6c-529b-8f12-b7b8ad561c33', 1, v_acc_ar, 1416.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ecb4a414-ac88-534b-a816-c341c7e01cc9', '023186a2-ac6c-529b-8f12-b7b8ad561c33', 2, v_acc_svc_rev, 0.00, 1200.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e66bbc5-64f1-5e9e-ac58-7b1ad352808e', '023186a2-ac6c-529b-8f12-b7b8ad561c33', 3, v_acc_out_tax, 0.00, 216.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f98ed6df-59af-5d88-b9a7-d6e8e10ec238', v_main_center, 'JE-PAY-MAIN-SEED-0088', '2026-07-13'::date, 'CustomerPayment', 'd99df2a6-a7a0-5003-93b9-c370b4121ac9', 'Payment MAIN-SEED-0088', 1416.00, 1416.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1426c520-7e52-5583-8913-834693058497', 'f98ed6df-59af-5d88-b9a7-d6e8e10ec238', 1, v_acc_upi, 1416.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('87dfa5bd-ec4f-551c-9b92-35edb8f86098', 'f98ed6df-59af-5d88-b9a7-d6e8e10ec238', 2, v_acc_ar, 0.00, 1416.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '96eeb374-5656-5466-b205-e389d06edbc7') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '96eeb374-5656-5466-b205-e389d06edbc7', '741144fa-7ba8-5f05-9344-5bfc701c60b9', v_main_center, 'MAIN-SEED-0088', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1200.00, 0.00, 1200.00,
        108.00, 108.00, 0.00, 216.00, 1416.00, 0.00, 1416.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '023186a2-ac6c-529b-8f12-b7b8ad561c33', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b4d9e860-a09e-5918-b645-22b257be40fc', '96eeb374-5656-5466-b205-e389d06edbc7', 'Service', 'Front Suspension Lower Leg Service', '998729', 1, 950.00, 0.00, 950.00,
        18.00, 85.50, 85.50, 0.00, 1121.00,
        NULL, 'b0dbe750-93c1-534c-9d09-abc9dcc33338', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c9d7494e-0310-5da1-b489-500572327a6d', '96eeb374-5656-5466-b205-e389d06edbc7', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-13T13:15:00+05:30'::timestamptz
    WHERE Id = '96eeb374-5656-5466-b205-e389d06edbc7' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd99df2a6-a7a0-5003-93b9-c370b4121ac9', '96eeb374-5656-5466-b205-e389d06edbc7', 'UPI', 'TXN-MAIN-SEED-0088', 1416.00, 'Completed', '2026-07-13T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'f98ed6df-59af-5d88-b9a7-d6e8e10ec238', '2026-07-13T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1416.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '96eeb374-5656-5466-b205-e389d06edbc7' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', v_main_center, 'JE-INV-MAIN-SEED-0089', '2026-09-15'::date, 'InvoiceIssue', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'Invoice MAIN-SEED-0089', 2179.91, 2179.91, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6a15f218-e5dc-5457-a9e7-5a02bb18f7f2', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 1, v_acc_ar, 1917.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75ebd249-9ce6-5bab-9dec-322ba84c79f6', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 2, v_acc_svc_rev, 0.00, 1198.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6f1eb250-73f6-5a7f-9a34-45a5a6d7b9d7', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 3, v_acc_part_rev, 0.00, 450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f500bfe1-0760-56fa-bf01-5bd120ac9315', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 4, v_acc_out_tax, 0.00, 269.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('862d9887-2745-561d-b7c7-19e0bee34451', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 5, v_acc_cogs, 262.27, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('78e0635a-0627-5ed1-a58e-3d8bd5014b4b', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 6, v_acc_wip, 0.00, 262.27, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1204283c-dc09-5e31-89fd-ccdbf9393f6c', v_main_center, 'JE-PAY-MAIN-SEED-0089', '2026-09-15'::date, 'CustomerPayment', 'd95565a4-18c1-51d5-8412-7947a9f9ae15', 'Payment MAIN-SEED-0089', 1917.64, 1917.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a2049a85-f378-5ea8-af8e-71663e2f272c', '1204283c-dc09-5e31-89fd-ccdbf9393f6c', 1, v_acc_cash, 1917.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('175b008c-86d1-5555-bd8b-726cb533f7f4', '1204283c-dc09-5e31-89fd-ccdbf9393f6c', 2, v_acc_ar, 0.00, 1917.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd9b364cd-2eaf-5c04-9d9a-538d503bde73') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', v_main_center, 'MAIN-SEED-0089', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1648.00, 0.00, 1648.00,
        134.82, 134.82, 0.00, 269.64, 1917.64, 0.00, 1917.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1e2a724c-3c19-59af-ad9a-240b955537eb', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'Service', 'New Bicycle Assembly & Pre-Delivery', '998729', 1, 899.00, 0.00, 899.00,
        18.00, 80.91, 80.91, 0.00, 1060.82,
        NULL, '27a1cbb9-cf3d-5565-a19a-f75d7386e186', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c9c1cbd9-a87c-5069-b25f-71046643e06b', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '03053f15-3767-5cc8-b43d-6e01626421ad', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'Part', 'Road Caliper Cartridge Pads (Pair)', '8714', 1, 450.00, 0.00, 450.00,
        12.00, 27.00, 27.00, 0.00, 504.00,
        '8caa126d-744d-543b-9d02-ad4e98cb7911', NULL, '99ac3d06-25e4-56f9-a53b-df385050c3d2',
        '84b8c9f1-d541-5cf7-aaad-0060b6938ea7', 262.2720, 262.27,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '7602a747-02ce-547e-8a3c-e931b0dd5717', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', '03053f15-3767-5cc8-b43d-6e01626421ad', 'feea1254-9b34-5319-a067-b4b49a2f7b56', 1, 262.2720, 262.27, 'Known', 'b6682a39-d6fd-5d6a-a84a-98e7e56ae0d9', '2026-09-15T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-15T15:15:00+05:30'::timestamptz
    WHERE Id = 'd9b364cd-2eaf-5c04-9d9a-538d503bde73' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd95565a4-18c1-51d5-8412-7947a9f9ae15', 'd9b364cd-2eaf-5c04-9d9a-538d503bde73', 'Cash', 'TXN-MAIN-SEED-0089', 1917.64, 'Completed', '2026-09-15T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '1204283c-dc09-5e31-89fd-ccdbf9393f6c', '2026-09-15T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1917.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd9b364cd-2eaf-5c04-9d9a-538d503bde73' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', v_main_center, 'JE-INV-MAIN-SEED-0090', '2026-10-17'::date, 'InvoiceIssue', '50f6307b-b199-5b22-a698-8098c16377c2', 'Invoice MAIN-SEED-0090', 6601.58, 6601.58, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('adc45f16-0d41-5391-9eb5-6959027d019f', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 1, v_acc_ar, 5392.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('43b44b1e-312b-5644-bc55-3b519a1a5e89', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 2, v_acc_svc_rev, 0.00, 2449.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f6dee1a-b7b3-50bb-bd51-53baec83d72f', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 3, v_acc_part_rev, 0.00, 2130.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('010a40b3-4c76-5c94-8d78-176fa9e62fe6', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 4, v_acc_out_tax, 0.00, 813.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a45ba526-dcc2-520e-939e-eacaa85914fa', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 5, v_acc_cogs, 1209.16, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6514bc15-9bf0-51cf-b613-47fe2f5e1c35', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', 6, v_acc_wip, 0.00, 1209.16, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a421cbcb-74d0-5194-b89f-98c4d7c1aa32', v_main_center, 'JE-PAY-MAIN-SEED-0090', '2026-10-17'::date, 'CustomerPayment', 'cdee2a2f-f28d-598c-b2da-1cb37994bffa', 'Payment MAIN-SEED-0090', 5392.42, 5392.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4b31b8c-ca89-55dd-ae94-20e7e1a8f298', 'a421cbcb-74d0-5194-b89f-98c4d7c1aa32', 1, v_acc_upi, 5392.42, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('76217ee9-7ede-57a7-bc66-cbc96b8f3387', 'a421cbcb-74d0-5194-b89f-98c4d7c1aa32', 2, v_acc_ar, 0.00, 5392.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '50f6307b-b199-5b22-a698-8098c16377c2') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '50f6307b-b199-5b22-a698-8098c16377c2', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', v_main_center, 'MAIN-SEED-0090', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 4629.00, 50.00, 4579.00,
        406.71, 406.71, 0.00, 813.42, 5392.42, 0.00, 5392.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0090',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '760d2a90-2753-5a99-893e-161957f47d17', '50f6307b-b199-5b22-a698-8098c16377c2', 'Service', 'Custom Frame-Up Build', '998729', 1, 2499.00, 50.00, 2449.00,
        18.00, 220.41, 220.41, 0.00, 2889.82,
        NULL, '1f55c815-a1d9-5132-8305-64ba190ab9a1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'bde4098f-526e-5360-a404-751389d69a12', '50f6307b-b199-5b22-a698-8098c16377c2', 'Part', 'Brake Outer Housing (2m Roll)', '8714', 1, 180.00, 0.00, 180.00,
        12.00, 10.80, 10.80, 0.00, 201.60,
        '6f87c3a3-0b24-5f64-9a94-b376278a53ed', NULL, 'dbb39d3a-d891-5788-86c1-c75d0bea74b1',
        'a7978916-3cf0-5f35-b5ad-b2bf2565ab25', 88.4000, 88.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'ff3e183b-ad66-5866-b342-9897d4b427f9', '50f6307b-b199-5b22-a698-8098c16377c2', 'bde4098f-526e-5360-a404-751389d69a12', '5d5d730e-b649-5960-a336-223814d7495f', 1, 88.4000, 88.40, 'Known', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b713f597-cab8-5107-be1b-ce0e0d4f5e79', '50f6307b-b199-5b22-a698-8098c16377c2', 'Part', 'Road Endurance Tyre 700x28c', '4011', 1, 1950.00, 0.00, 1950.00,
        18.00, 175.50, 175.50, 0.00, 2301.00,
        '96a89fab-96d1-56dd-a779-1772b0601268', NULL, '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f',
        '625a06df-1096-5807-b4cf-d474a3313607', 1120.7625, 1120.76,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b56df6f7-0d5a-5637-befa-a46a7dde8b17', '50f6307b-b199-5b22-a698-8098c16377c2', 'b713f597-cab8-5107-be1b-ce0e0d4f5e79', '4d44acd1-e61b-5349-a8e3-d7a45badb7f1', 1, 1120.7625, 1120.76, 'Known', '1fcaa526-a3ac-5710-a7ff-5bdfbf36b54c', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-17T16:15:00+05:30'::timestamptz
    WHERE Id = '50f6307b-b199-5b22-a698-8098c16377c2' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'cdee2a2f-f28d-598c-b2da-1cb37994bffa', '50f6307b-b199-5b22-a698-8098c16377c2', 'UPI', 'TXN-MAIN-SEED-0090', 5392.42, 'Completed', '2026-10-17T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'a421cbcb-74d0-5194-b89f-98c4d7c1aa32', '2026-10-17T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 5392.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '50f6307b-b199-5b22-a698-8098c16377c2' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d867bedf-964e-5244-8258-f1e06d07e6b1', v_main_center, 'JE-INV-MAIN-SEED-0091', '2026-11-18'::date, 'InvoiceIssue', '84df4d2b-29a6-5b33-b665-76a1b9236d94', 'Invoice MAIN-SEED-0091', 1177.64, 1177.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a5fa1ee-8960-5dc0-874f-81005b934e4b', 'd867bedf-964e-5244-8258-f1e06d07e6b1', 1, v_acc_ar, 1177.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('25bfe6ee-0a12-5ae9-bd19-e91ca5a7cb86', 'd867bedf-964e-5244-8258-f1e06d07e6b1', 2, v_acc_svc_rev, 0.00, 998.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a8ada1d-aa01-550e-8672-08420266a3ce', 'd867bedf-964e-5244-8258-f1e06d07e6b1', 3, v_acc_out_tax, 0.00, 179.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('92c3c3de-be0e-54c8-9c04-78d114f33a85', v_main_center, 'JE-PAY-MAIN-SEED-0091', '2026-11-18'::date, 'CustomerPayment', '174f7d8a-041f-51e8-9c7d-996b01ca7c66', 'Payment MAIN-SEED-0091', 1177.64, 1177.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7df67740-1b1c-5d92-97c8-4651b0a06a71', '92c3c3de-be0e-54c8-9c04-78d114f33a85', 1, v_acc_cash, 1177.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('63c75130-402a-565f-a13b-d79724bacdf4', '92c3c3de-be0e-54c8-9c04-78d114f33a85', 2, v_acc_ar, 0.00, 1177.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '84df4d2b-29a6-5b33-b665-76a1b9236d94') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '84df4d2b-29a6-5b33-b665-76a1b9236d94', 'e552aa91-d0ec-5715-9c03-6c498829e9d4', v_main_center, 'MAIN-SEED-0091', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 998.00, 0.00, 998.00,
        89.82, 89.82, 0.00, 179.64, 1177.64, 0.00, 1177.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'd867bedf-964e-5244-8258-f1e06d07e6b1', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c25b33c4-c1b1-5fd8-9301-066d4f7647e7', '84df4d2b-29a6-5b33-b665-76a1b9236d94', 'Service', 'Pre-Ride Safety Inspection', '998729', 1, 199.00, 0.00, 199.00,
        18.00, 17.91, 17.91, 0.00, 234.82,
        NULL, '9939a502-7d3a-59ac-9201-29c13d2e58c7', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e2c391bf-f974-5fc9-81dc-e0ecf6a0ff07', '84df4d2b-29a6-5b33-b665-76a1b9236d94', 'Service', 'Travel Bike Box Packing', '998729', 1, 799.00, 0.00, 799.00,
        18.00, 71.91, 71.91, 0.00, 942.82,
        NULL, '3e211f14-7808-51b6-b132-4542cb63976b', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-18T17:15:00+05:30'::timestamptz
    WHERE Id = '84df4d2b-29a6-5b33-b665-76a1b9236d94' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '174f7d8a-041f-51e8-9c7d-996b01ca7c66', '84df4d2b-29a6-5b33-b665-76a1b9236d94', 'Cash', 'TXN-MAIN-SEED-0091', 1177.64, 'Completed', '2026-11-18T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '92c3c3de-be0e-54c8-9c04-78d114f33a85', '2026-11-18T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1177.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '84df4d2b-29a6-5b33-b665-76a1b9236d94' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('635fc4a1-3f30-5dc8-8539-1b911609b4c9', v_main_center, 'JE-INV-MAIN-SEED-0092', '2026-12-20'::date, 'InvoiceIssue', '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', 'Invoice MAIN-SEED-0092', 5280.38, 5280.38, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d5f66652-6ebf-5205-8193-52b2dd4cb2e8', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 1, v_acc_ar, 3776.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('acc58805-0498-5b5f-bf87-ae34db9153d9', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0aa2783b-6754-5ffa-b378-a1f0e8edba18', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 3, v_acc_part_rev, 0.00, 2450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b51f770e-0669-5f63-8ad2-f554ca27637a', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 4, v_acc_out_tax, 0.00, 576.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ddce619-ee4f-5cdb-b035-bd93717d1f52', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 5, v_acc_cogs, 1504.38, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f3c8aa29-0d66-5724-ba0a-8f67459014c7', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', 6, v_acc_wip, 0.00, 1504.38, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d6634966-8b81-5e12-90a2-fb5463437a4d', v_main_center, 'JE-PAY-MAIN-SEED-0092', '2026-12-20'::date, 'CustomerPayment', 'a4dfb154-3efe-566d-981d-2f39cb3d8621', 'Payment MAIN-SEED-0092', 3776.00, 3776.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dd8ea02d-cb37-5921-b9b6-6e42fb75f4da', 'd6634966-8b81-5e12-90a2-fb5463437a4d', 1, v_acc_upi, 3776.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c108a18-4b67-5160-b676-d69499faf57e', 'd6634966-8b81-5e12-90a2-fb5463437a4d', 2, v_acc_ar, 0.00, 3776.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', '2c650172-df41-50c7-a63f-2f96c31f29e1', v_main_center, 'MAIN-SEED-0092', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3200.00, 0.00, 3200.00,
        288.00, 288.00, 0.00, 576.00, 3776.00, 0.00, 3776.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '635fc4a1-3f30-5dc8-8539-1b911609b4c9', '635fc4a1-3f30-5dc8-8539-1b911609b4c9',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2b6b24b5-1ca1-5942-9809-6d641ea9070d', '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '04e4a0ad-e6ff-51e3-96bd-fbf9cb3fa9c9', '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', 'Part', 'MTB Trail Tyre 29x2.25 Folding', '4011', 1, 2450.00, 0.00, 2450.00,
        18.00, 220.50, 220.50, 0.00, 2891.00,
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', NULL, 'c9ffaff5-03bf-507d-b3aa-8e0cb705602c',
        'f7f1b74f-83e4-5d52-ad29-2a2474072054', 1504.3750, 1504.38,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '19689819-2a03-5dee-a4ac-886e00f80750', '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', '04e4a0ad-e6ff-51e3-96bd-fbf9cb3fa9c9', '168903e7-c0f8-59e6-8ac2-ec8a8c5f1962', 1, 1504.3750, 1504.38, 'Known', '635fc4a1-3f30-5dc8-8539-1b911609b4c9', '2026-12-20T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-20T18:15:00+05:30'::timestamptz
    WHERE Id = '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a4dfb154-3efe-566d-981d-2f39cb3d8621', '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a', 'UPI', 'TXN-MAIN-SEED-0092', 3776.00, 'Completed', '2026-12-20T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'd6634966-8b81-5e12-90a2-fb5463437a4d', '2026-12-20T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3776.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '4e34d027-2fb0-5adc-8d25-0f5d70e20b5a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f8d80a66-7a33-5d7b-9f58-512df5916ac3', v_main_center, 'JE-INV-MAIN-SEED-0093', '2026-08-15'::date, 'InvoiceIssue', '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', 'Invoice MAIN-SEED-0093', 649.60, 649.60, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('05dcd197-a39e-5275-97ed-0aa31f3d0f52', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 1, v_acc_ar, 554.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('105b5240-07d8-5c5e-bf08-78ab7297d2a5', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 2, v_acc_svc_rev, 0.00, 250.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c1e8d429-a0ce-53fa-b92c-152887cb9f64', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 3, v_acc_part_rev, 0.00, 220.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cd65cc5-519f-5b30-955f-f612f023673d', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 4, v_acc_out_tax, 0.00, 84.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cdc0ca6-7978-5599-bef4-ce2e7764d51a', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 5, v_acc_cogs, 95.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('15979c6b-9ab9-5c4c-941d-4c3ff00329e2', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 6, v_acc_wip, 0.00, 95.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('35bdd32c-7459-571c-9357-1caeeb4689fb', v_main_center, 'JE-PAY-MAIN-SEED-0093', '2026-08-15'::date, 'CustomerPayment', 'df76ad9b-707b-53c3-92db-f6a981b923ce', 'Payment MAIN-SEED-0093', 554.60, 554.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1e745c9a-9b87-5195-a633-9952bafd99d2', '35bdd32c-7459-571c-9357-1caeeb4689fb', 1, v_acc_cash, 554.60, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ca6d7d72-7b55-5f34-8432-4cafbaff4157', '35bdd32c-7459-571c-9357-1caeeb4689fb', 2, v_acc_ar, 0.00, 554.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', '645d94c9-dc42-59b9-af23-08d7ee65b40b', v_main_center, 'MAIN-SEED-0093', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 470.00, 0.00, 470.00,
        42.30, 42.30, 0.00, 84.60, 554.60, 0.00, 554.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3',
        FALSE, '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'a55a9ee3-a332-5f4b-89eb-a67546abfb89', '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '45f29ee1-2ab1-5db4-8b72-0b7a3133ee1c', '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', 'Part', 'Sealed Cartridge Hub Bearing 6000-2RS', '8482', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        'ac13cda2-ade5-5591-bac4-7e80c79e4252', NULL, 'f7c554f5-5f8d-5c69-bf41-3f9234940094',
        'd90c1a7a-0d62-5265-9a1a-8f6c5bcef21f', 95.0000, 95.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '351da430-bc83-5f54-98ba-de714d67f687', '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', '45f29ee1-2ab1-5db4-8b72-0b7a3133ee1c', '40f616b9-9b37-5a0c-85f5-7a02e397adda', 1, 95.0000, 95.00, 'Known', 'f8d80a66-7a33-5d7b-9f58-512df5916ac3', '2026-08-15T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-15T14:15:00+05:30'::timestamptz
    WHERE Id = '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'df76ad9b-707b-53c3-92db-f6a981b923ce', '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf', 'Cash', 'TXN-MAIN-SEED-0093', 554.60, 'Completed', '2026-08-15T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '35bdd32c-7459-571c-9357-1caeeb4689fb', '2026-08-15T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 554.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '911bb2e3-ebaf-5f4f-9060-6c89ce2f5dcf' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('462c2a19-f6f7-507f-b46e-14a83ea6cf88', v_main_center, 'JE-INV-MAIN-SEED-0094', '2026-09-16'::date, 'InvoiceIssue', '88355d25-15c7-5739-9bb4-0f8714d9e451', 'Invoice MAIN-SEED-0094', 472.00, 472.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1a2e6d60-eca5-524b-bbaf-1589ebc762ad', '462c2a19-f6f7-507f-b46e-14a83ea6cf88', 1, v_acc_ar, 472.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c420a00f-8d29-52c5-b976-a5d339a872e8', '462c2a19-f6f7-507f-b46e-14a83ea6cf88', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('79255028-95a8-5fb0-90ca-aae79bc76dc7', '462c2a19-f6f7-507f-b46e-14a83ea6cf88', 3, v_acc_out_tax, 0.00, 72.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c7abd8a3-268c-5e0b-996e-3c4f91ee7c49', v_main_center, 'JE-PAY-MAIN-SEED-0094', '2026-09-16'::date, 'CustomerPayment', '5ffb6adf-07f6-5493-9d10-43a978ebedbe', 'Payment MAIN-SEED-0094', 472.00, 472.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f6041196-6acd-516f-bf50-9fde86f756c7', 'c7abd8a3-268c-5e0b-996e-3c4f91ee7c49', 1, v_acc_upi, 472.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('826dc959-ee3b-5b31-9bf5-b2208e0d20fd', 'c7abd8a3-268c-5e0b-996e-3c4f91ee7c49', 2, v_acc_ar, 0.00, 472.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '88355d25-15c7-5739-9bb4-0f8714d9e451') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '88355d25-15c7-5739-9bb4-0f8714d9e451', '393e988a-bb00-57ac-a7a0-0203eab04fa5', v_main_center, 'MAIN-SEED-0094', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 400.00, 0.00, 400.00,
        36.00, 36.00, 0.00, 72.00, 472.00, 0.00, 472.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '462c2a19-f6f7-507f-b46e-14a83ea6cf88', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f9c97968-52e0-51cf-8156-2bf17a7227fe', '88355d25-15c7-5739-9bb4-0f8714d9e451', 'Service', 'Pedal & Cleat Servicing', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0f8df0dd-c085-531c-acfb-e68b12ef0543', '88355d25-15c7-5739-9bb4-0f8714d9e451', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-16T15:15:00+05:30'::timestamptz
    WHERE Id = '88355d25-15c7-5739-9bb4-0f8714d9e451' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '5ffb6adf-07f6-5493-9d10-43a978ebedbe', '88355d25-15c7-5739-9bb4-0f8714d9e451', 'UPI', 'TXN-MAIN-SEED-0094', 472.00, 'Completed', '2026-09-16T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'c7abd8a3-268c-5e0b-996e-3c4f91ee7c49', '2026-09-16T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 472.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '88355d25-15c7-5739-9bb4-0f8714d9e451' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', v_main_center, 'JE-INV-MAIN-SEED-0095', '2026-10-18'::date, 'InvoiceIssue', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'Invoice MAIN-SEED-0095', 1990.44, 1990.44, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2966b4fa-8893-5581-8af1-6ebf0fc1e47b', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 1, v_acc_ar, 1490.44, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a358ae8d-2376-5724-a904-b3990c3c63e7', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 2, v_acc_svc_rev, 0.00, 299.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cc3fbb6-cb5e-5ff4-9a56-c05988ac2a87', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 3, v_acc_part_rev, 0.00, 989.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9de61545-7359-5605-a284-2635d3080287', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 4, v_acc_out_tax, 0.00, 202.44, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e96aa0e0-800e-51aa-b96b-b4e1adf3fbf6', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 5, v_acc_cogs, 500.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ce28ce7-d56d-51bc-99a2-974858c1a763', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 6, v_acc_wip, 0.00, 500.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('94158c97-06f5-55a8-aff9-c7b78169e4dd', v_main_center, 'JE-PAY-MAIN-SEED-0095', '2026-10-18'::date, 'CustomerPayment', 'ef3e1701-1661-5e95-a087-d78c8ed6d132', 'Payment MAIN-SEED-0095', 1490.44, 1490.44, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f4eb6a8c-2f85-5872-bfe2-b918e7126848', '94158c97-06f5-55a8-aff9-c7b78169e4dd', 1, v_acc_cash, 1490.44, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5531fb1d-5461-594f-b22d-bc096450d692', '94158c97-06f5-55a8-aff9-c7b78169e4dd', 2, v_acc_ar, 0.00, 1490.44, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '60d8d522-5eb6-548c-ae14-8a8fd7717f74') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '60d8d522-5eb6-548c-ae14-8a8fd7717f74', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', v_main_center, 'MAIN-SEED-0095', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1288.00, 0.00, 1288.00,
        101.22, 101.22, 0.00, 202.44, 1490.44, 0.00, 1490.44,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cdca38da-f1f5-5f26-89b8-ac70614aa6e7', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '96512d81-0890-54b5-b3fc-40a9921199db', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'Part', 'Lock-On MTB Handlebar Grips', '8714', 1, 490.00, 0.00, 490.00,
        12.00, 29.40, 29.40, 0.00, 548.80,
        'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', NULL, '622ca617-56c8-5030-a0d9-bdf88534a3fb',
        '4830fe8e-97f1-5351-9204-cee092dca31d', 240.0000, 240.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '2f7e675c-14fb-569d-90ef-7709901d80b0', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', '96512d81-0890-54b5-b3fc-40a9921199db', '14d0ba72-2c5a-5410-ad5f-1c68e793c19f', 1, 240.0000, 240.00, 'Known', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f434f2e9-5807-59ab-b234-cd9b7fbe5723', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'Part', 'Bio Drivetrain Degreaser 500ml', '3402', 1, 499.00, 0.00, 499.00,
        18.00, 44.91, 44.91, 0.00, 588.82,
        '40f6dc26-a83e-5119-8724-546e61894e95', NULL, '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7',
        'bce0b535-bfc4-51a4-9bc4-03fbea7d0c06', 260.0000, 260.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'dee38d61-dcc9-51df-9584-4c6056e66c8c', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'f434f2e9-5807-59ab-b234-cd9b7fbe5723', '14f98029-5f18-5e99-bdbb-9395b9298d20', 1, 260.0000, 260.00, 'Known', 'e39bd6ee-7af1-5ce9-a1f8-743018fbd52e', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-18T16:15:00+05:30'::timestamptz
    WHERE Id = '60d8d522-5eb6-548c-ae14-8a8fd7717f74' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'ef3e1701-1661-5e95-a087-d78c8ed6d132', '60d8d522-5eb6-548c-ae14-8a8fd7717f74', 'Cash', 'TXN-MAIN-SEED-0095', 1490.44, 'Completed', '2026-10-18T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '94158c97-06f5-55a8-aff9-c7b78169e4dd', '2026-10-18T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1490.44, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '60d8d522-5eb6-548c-ae14-8a8fd7717f74' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('dfcf57cf-7826-571e-a041-df6688dc5855', v_main_center, 'JE-INV-MAIN-SEED-0096', '2026-11-19'::date, 'InvoiceIssue', '0bf7db17-988e-5644-bbb9-c03d15bdb511', 'Invoice MAIN-SEED-0096', 3158.40, 3158.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('308f1b4a-430a-5b19-99fb-e253dae8f058', 'dfcf57cf-7826-571e-a041-df6688dc5855', 1, v_acc_ar, 2438.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f3632b4e-43ad-5157-b07b-18fbaaacbb32', 'dfcf57cf-7826-571e-a041-df6688dc5855', 2, v_acc_svc_rev, 0.00, 880.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ead9e963-7b61-5c2d-a503-70b825c1dc25', 'dfcf57cf-7826-571e-a041-df6688dc5855', 3, v_acc_part_rev, 0.00, 1250.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f6af0042-11cc-5a54-86ff-0f0ffe67e28f', 'dfcf57cf-7826-571e-a041-df6688dc5855', 4, v_acc_out_tax, 0.00, 308.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4f24a6fc-71d8-5778-a9b7-64f94db6303a', 'dfcf57cf-7826-571e-a041-df6688dc5855', 5, v_acc_cogs, 720.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eae2775f-54b9-5947-9c53-0c557536f460', 'dfcf57cf-7826-571e-a041-df6688dc5855', 6, v_acc_wip, 0.00, 720.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ba0fee4a-b576-5b79-b314-61055057a51e', v_main_center, 'JE-PAY-MAIN-SEED-0096', '2026-11-19'::date, 'CustomerPayment', '3c6eafdd-1e17-5e68-bdff-9fd170309a4e', 'Payment MAIN-SEED-0096', 2438.40, 2438.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e91dc774-ae11-5486-88a1-c7daedc7043b', 'ba0fee4a-b576-5b79-b314-61055057a51e', 1, v_acc_upi, 2438.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75dc0e29-176e-5152-9a95-b7aa2842174e', 'ba0fee4a-b576-5b79-b314-61055057a51e', 2, v_acc_ar, 0.00, 2438.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0bf7db17-988e-5644-bbb9-c03d15bdb511') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0bf7db17-988e-5644-bbb9-c03d15bdb511', '4bf36586-2674-5975-9340-895073d5526f', v_main_center, 'MAIN-SEED-0096', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2180.00, 50.00, 2130.00,
        154.20, 154.20, 0.00, 308.40, 2438.40, 0.00, 2438.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'dfcf57cf-7826-571e-a041-df6688dc5855', 'dfcf57cf-7826-571e-a041-df6688dc5855',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0096',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8ccf3dbe-7ff9-5a23-9c5b-fd9bac71f44b', '0bf7db17-988e-5644-bbb9-c03d15bdb511', 'Service', 'E-Bike Firmware & Sensor Check', '998729', 1, 650.00, 50.00, 600.00,
        18.00, 54.00, 54.00, 0.00, 708.00,
        NULL, 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1b50f4bd-8c8f-5643-8566-dbe590331318', '0bf7db17-988e-5644-bbb9-c03d15bdb511', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0cc9dfb6-caf4-5f26-84ea-51ff0a104542', '0bf7db17-988e-5644-bbb9-c03d15bdb511', 'Part', '180mm Centerlock Brake Rotor', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', NULL, 'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09',
        'caf4bf55-70e1-5f15-8ff2-2fa1d2925f60', 720.0000, 720.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '9600c480-22ed-5842-a9b0-d4889d56c292', '0bf7db17-988e-5644-bbb9-c03d15bdb511', '0cc9dfb6-caf4-5f26-84ea-51ff0a104542', '42273322-eab7-5a0c-ac25-f95a6fcde503', 1, 720.0000, 720.00, 'Known', 'dfcf57cf-7826-571e-a041-df6688dc5855', '2026-11-19T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-19T17:15:00+05:30'::timestamptz
    WHERE Id = '0bf7db17-988e-5644-bbb9-c03d15bdb511' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '3c6eafdd-1e17-5e68-bdff-9fd170309a4e', '0bf7db17-988e-5644-bbb9-c03d15bdb511', 'UPI', 'TXN-MAIN-SEED-0096', 2438.40, 'Completed', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'ba0fee4a-b576-5b79-b314-61055057a51e', '2026-11-19T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2438.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0bf7db17-988e-5644-bbb9-c03d15bdb511' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('123379e8-8858-5a83-b8cf-d7ea87da0535', v_main_center, 'JE-INV-MAIN-SEED-0097', '2026-07-10'::date, 'InvoiceIssue', '3b4d04fe-24d3-544b-a6e4-53b2355b62a9', 'Invoice MAIN-SEED-0097', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c2e9c0d4-78d5-5733-b4b5-2a7090bcb0b9', '123379e8-8858-5a83-b8cf-d7ea87da0535', 1, v_acc_ar, 789.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c15d3527-6987-5332-820b-f6817c9d63ee', '123379e8-8858-5a83-b8cf-d7ea87da0535', 2, v_acc_svc_rev, 0.00, 669.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4e855514-29c7-5747-9ded-56fe501744a3', '123379e8-8858-5a83-b8cf-d7ea87da0535', 3, v_acc_out_tax, 0.00, 120.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('71517363-391a-5dec-951a-bfc705a9a8f1', v_main_center, 'JE-PAY-MAIN-SEED-0097', '2026-07-10'::date, 'CustomerPayment', '7e3ad253-c9d6-583c-ab77-e6438d77e78d', 'Payment MAIN-SEED-0097', 789.42, 789.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a1014486-a8e5-5ef8-a209-c920c0712631', '71517363-391a-5dec-951a-bfc705a9a8f1', 1, v_acc_cash, 789.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a01b4830-f60d-55c0-a2ba-816651ee5a8e', '71517363-391a-5dec-951a-bfc705a9a8f1', 2, v_acc_ar, 0.00, 789.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '3b4d04fe-24d3-544b-a6e4-53b2355b62a9') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '3b4d04fe-24d3-544b-a6e4-53b2355b62a9', 'e57263b5-74e8-55e0-971d-20d7421cf6de', v_main_center, 'MAIN-SEED-0097', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 669.00, 0.00, 669.00,
        60.21, 60.21, 0.00, 120.42, 789.42, 0.00, 789.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '123379e8-8858-5a83-b8cf-d7ea87da0535', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e1a2b8a5-b9de-5f85-b487-aef710c5aa31', '3b4d04fe-24d3-544b-a6e4-53b2355b62a9', 'Service', 'Basic Tune-Up', '998729', 1, 349.00, 0.00, 349.00,
        18.00, 31.41, 31.41, 0.00, 411.82,
        NULL, 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cbd3992c-186f-592c-8eb8-6733b39422ed', '3b4d04fe-24d3-544b-a6e4-53b2355b62a9', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-10T13:15:00+05:30'::timestamptz
    WHERE Id = '3b4d04fe-24d3-544b-a6e4-53b2355b62a9' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '7e3ad253-c9d6-583c-ab77-e6438d77e78d', '3b4d04fe-24d3-544b-a6e4-53b2355b62a9', 'Cash', 'TXN-MAIN-SEED-0097', 789.42, 'Completed', '2026-07-10T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '71517363-391a-5dec-951a-bfc705a9a8f1', '2026-07-10T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 789.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '3b4d04fe-24d3-544b-a6e4-53b2355b62a9' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('05739f41-73ca-5f61-8193-d0be7e1cd8c0', v_main_center, 'JE-INV-MAIN-SEED-0098', '2026-08-11'::date, 'InvoiceIssue', '6b5f4c21-d178-5338-9191-988b6c22183e', 'Invoice MAIN-SEED-0098', 1230.94, 1230.94, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e9e320dc-71c6-575c-91a4-8693b454bf60', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 1, v_acc_ar, 1028.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f958cd64-0571-5522-82d0-be459bf2c769', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 2, v_acc_svc_rev, 0.00, 549.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('72e03bdb-8595-5559-bf03-9df3c82bad83', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 3, v_acc_part_rev, 0.00, 340.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ca8a8d1-2b2f-5a43-a2f7-e519954b4c99', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 4, v_acc_out_tax, 0.00, 139.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('45c80f25-0a5e-5e8a-b9f7-34e521c765a5', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 5, v_acc_cogs, 202.32, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('428aa0bb-9edd-5ee0-9429-bdf89704ff90', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', 6, v_acc_wip, 0.00, 202.32, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('89409d9b-e5b3-5ce6-bbd5-959a8f695096', v_main_center, 'JE-PAY-MAIN-SEED-0098', '2026-08-11'::date, 'CustomerPayment', '6083a3fb-60fe-5ccd-b350-5b2647c7f7d6', 'Payment MAIN-SEED-0098', 1028.62, 1028.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('778504e4-6a70-5981-9d60-81c83643438c', '89409d9b-e5b3-5ce6-bbd5-959a8f695096', 1, v_acc_upi, 1028.62, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3bd3f7f3-0932-576f-bb72-a6c75d34d32c', '89409d9b-e5b3-5ce6-bbd5-959a8f695096', 2, v_acc_ar, 0.00, 1028.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '6b5f4c21-d178-5338-9191-988b6c22183e') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '6b5f4c21-d178-5338-9191-988b6c22183e', '9231154d-558e-585f-ad3f-fcb9782e6b21', v_main_center, 'MAIN-SEED-0098', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 889.00, 0.00, 889.00,
        69.81, 69.81, 0.00, 139.62, 1028.62, 0.00, 1028.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '05739f41-73ca-5f61-8193-d0be7e1cd8c0', '05739f41-73ca-5f61-8193-d0be7e1cd8c0',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '98b551b9-fa63-525c-a409-d602c0d3f61b', '6b5f4c21-d178-5338-9191-988b6c22183e', 'Service', 'General Bicycle Service', '998729', 1, 549.00, 0.00, 549.00,
        18.00, 49.41, 49.41, 0.00, 647.82,
        NULL, '97045b1d-ff9f-58ec-b273-4c8aa549828d', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '8e256ae1-878e-583e-a602-d6c273e49038', '6b5f4c21-d178-5338-9191-988b6c22183e', 'Part', 'Single-Speed Heavy Duty Chain', '8714', 1, 340.00, 0.00, 340.00,
        12.00, 20.40, 20.40, 0.00, 380.80,
        '42451a74-1791-56ae-86d0-182750052a3c', NULL, 'a362f76c-49e3-57d8-a251-9f9d49d7d0e7',
        '81c8f77b-357b-5e89-88bb-40a3a991b8b7', 202.3230, 202.32,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '17fac0f5-2e94-565f-99c8-6e67a59fee71', '6b5f4c21-d178-5338-9191-988b6c22183e', '8e256ae1-878e-583e-a602-d6c273e49038', '09157458-2c0d-5ea7-8fa5-3e78a804e988', 1, 202.3230, 202.32, 'Known', '05739f41-73ca-5f61-8193-d0be7e1cd8c0', '2026-08-11T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-11T14:15:00+05:30'::timestamptz
    WHERE Id = '6b5f4c21-d178-5338-9191-988b6c22183e' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6083a3fb-60fe-5ccd-b350-5b2647c7f7d6', '6b5f4c21-d178-5338-9191-988b6c22183e', 'UPI', 'TXN-MAIN-SEED-0098', 1028.62, 'Completed', '2026-08-11T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '89409d9b-e5b3-5ce6-bbd5-959a8f695096', '2026-08-11T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1028.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '6b5f4c21-d178-5338-9191-988b6c22183e' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('71ccad11-9bbd-5a16-816a-58f76b1f3a61', v_main_center, 'JE-INV-MAIN-SEED-0099', '2026-09-12'::date, 'InvoiceIssue', '63b9e663-6c04-5f3e-8613-ff9912544600', 'Invoice MAIN-SEED-0099', 4205.42, 4205.42, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('af051ec8-c717-51c4-bc77-6c26e0d1690a', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 1, v_acc_ar, 2905.42, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5647da01-fa3a-5e44-8dd7-35e6bd3f1582', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 2, v_acc_svc_rev, 0.00, 469.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d59aade0-7e2f-51ab-af36-7074cc1005d6', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 3, v_acc_part_rev, 0.00, 2100.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('199b6782-80f8-54f3-9686-3abc255a6a63', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 4, v_acc_out_tax, 0.00, 336.42, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c406a8a2-841d-5b09-bc28-ea26b8ac99ae', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 5, v_acc_cogs, 1300.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1a53e1fd-be96-50e4-8244-9acdef6813b9', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', 6, v_acc_wip, 0.00, 1300.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('04ff45f2-f336-5a03-88b4-ed143e582c1e', v_main_center, 'JE-PAY-MAIN-SEED-0099', '2026-09-12'::date, 'CustomerPayment', '82d478a2-b4c3-57cc-baaa-64d7b260abe1', 'Payment MAIN-SEED-0099', 2905.42, 2905.42, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ca6d0201-1626-5d98-b873-5ed64440e6ea', '04ff45f2-f336-5a03-88b4-ed143e582c1e', 1, v_acc_cash, 2905.42, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bb3dd8ef-b4e1-59e7-a1c9-b41a324382c9', '04ff45f2-f336-5a03-88b4-ed143e582c1e', 2, v_acc_ar, 0.00, 2905.42, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '63b9e663-6c04-5f3e-8613-ff9912544600') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '63b9e663-6c04-5f3e-8613-ff9912544600', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', v_main_center, 'MAIN-SEED-0099', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2569.00, 0.00, 2569.00,
        168.21, 168.21, 0.00, 336.42, 2905.42, 0.00, 2905.42,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '71ccad11-9bbd-5a16-816a-58f76b1f3a61', '71ccad11-9bbd-5a16-816a-58f76b1f3a61',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '302c86fd-6b5b-515c-89b5-8143aed1db56', '63b9e663-6c04-5f3e-8613-ff9912544600', 'Service', 'Mechanical Brake Adjustment', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '4a101f91-beee-5d84-9646-12b6d2fa398c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '9eadc8a9-6915-5e25-aeee-5078703de31b', '63b9e663-6c04-5f3e-8613-ff9912544600', 'Service', 'Chain Cleaning & Lubrication', '998729', 1, 249.00, 0.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '01fb6d8a-0f21-5122-8d1b-d6a547adfe5f', '63b9e663-6c04-5f3e-8613-ff9912544600', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, '1aa816e3-a1ec-5915-9fb1-c805ef375c9a',
        'f053503a-1715-5b45-9c3f-1a65e792021d', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'adeadfcc-73b6-52df-895c-2c4c7aa0d16a', '63b9e663-6c04-5f3e-8613-ff9912544600', '01fb6d8a-0f21-5122-8d1b-d6a547adfe5f', '5eeb022d-82bb-5f62-8975-eb12422b44fa', 1, 1300.0000, 1300.00, 'Known', '71ccad11-9bbd-5a16-816a-58f76b1f3a61', '2026-09-12T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-12T15:15:00+05:30'::timestamptz
    WHERE Id = '63b9e663-6c04-5f3e-8613-ff9912544600' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '82d478a2-b4c3-57cc-baaa-64d7b260abe1', '63b9e663-6c04-5f3e-8613-ff9912544600', 'Cash', 'TXN-MAIN-SEED-0099', 2905.42, 'Completed', '2026-09-12T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '04ff45f2-f336-5a03-88b4-ed143e582c1e', '2026-09-12T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2905.42, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '63b9e663-6c04-5f3e-8613-ff9912544600' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9c849701-b79b-5fc7-bf49-8bd3bf509581', v_main_center, 'JE-INV-MAIN-SEED-0100', '2026-10-14'::date, 'InvoiceIssue', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'Invoice MAIN-SEED-0100', 1708.97, 1708.97, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3eb6c0f9-e650-57ef-99f6-2c7487124b3b', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 1, v_acc_ar, 1220.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4136b78b-e62a-57d7-827b-e93a05a647c9', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 2, v_acc_svc_rev, 0.00, 180.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3d9c845a-8d4b-5938-92f2-bd5c7c5cf0db', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 3, v_acc_part_rev, 0.00, 900.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c012ff05-6c3f-51ee-99b8-d325074cffb1', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 4, v_acc_out_tax, 0.00, 140.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9bf906c8-fa6c-5c83-aa7b-5c8ad9c24616', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 5, v_acc_cogs, 488.57, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ea1ef6d-ea9a-5ad3-9cb2-c788d2257a19', '9c849701-b79b-5fc7-bf49-8bd3bf509581', 6, v_acc_wip, 0.00, 488.57, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fb8a2de0-ed7f-594d-b7c2-ae6c4bf499bf', v_main_center, 'JE-PAY-MAIN-SEED-0100', '2026-10-14'::date, 'CustomerPayment', '826e8b9c-8525-5b8d-ac21-ae6d7ca8aa05', 'Payment MAIN-SEED-0100', 1220.40, 1220.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a8670013-b2d9-5203-89f9-0076a6ba2ca3', 'fb8a2de0-ed7f-594d-b7c2-ae6c4bf499bf', 1, v_acc_upi, 1220.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ffa81ae7-fa82-5ce2-b691-aba347656cd2', 'fb8a2de0-ed7f-594d-b7c2-ae6c4bf499bf', 2, v_acc_ar, 0.00, 1220.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', v_main_center, 'MAIN-SEED-0100', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1080.00, 0.00, 1080.00,
        70.20, 70.20, 0.00, 140.40, 1220.40, 0.00, 1220.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '9c849701-b79b-5fc7-bf49-8bd3bf509581', '9c849701-b79b-5fc7-bf49-8bd3bf509581',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '90582abf-35e4-5618-a084-7902e2a006fd', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2beb1b2b-3466-5d3c-9b65-1847fea0ba2d', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'Part', 'Sintered Metallic Disc Brake Pads', '8714', 1, 650.00, 0.00, 650.00,
        12.00, 39.00, 39.00, 0.00, 728.00,
        'cbe07411-9b63-5e84-951a-b9e52fe9eb94', NULL, '6f17f4c2-302e-5aee-add2-d3807cc3ebad',
        '050a83a2-1da0-5285-b17e-374f579642a7', 357.4287, 357.43,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'd14c7c6a-dcaf-5766-944f-c387c139e301', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', '2beb1b2b-3466-5d3c-9b65-1847fea0ba2d', '39865887-b743-53a7-95a6-775d2808814c', 1, 357.4287, 357.43, 'Known', '9c849701-b79b-5fc7-bf49-8bd3bf509581', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '98ee1b07-a683-521c-857d-2d096d9b09b5', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, '8904cfad-dabe-5b21-8069-bfaa03bf5e6a',
        'bccd23a4-4163-51d8-b2a7-1f5c1f39be64', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'ed65c512-5cc5-5156-9bc8-6fa7a8c46926', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', '98ee1b07-a683-521c-857d-2d096d9b09b5', '5b4e69e2-0193-505d-8ebc-b71c7d6c4b60', 1, 131.1360, 131.14, 'Known', '9c849701-b79b-5fc7-bf49-8bd3bf509581', '2026-10-14T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-14T16:15:00+05:30'::timestamptz
    WHERE Id = 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '826e8b9c-8525-5b8d-ac21-ae6d7ca8aa05', 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1', 'UPI', 'TXN-MAIN-SEED-0100', 1220.40, 'Completed', '2026-10-14T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'fb8a2de0-ed7f-594d-b7c2-ae6c4bf499bf', '2026-10-14T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1220.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'ccfba9c3-9fc7-51d4-8021-f744b4495fe1' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('894dde57-7342-5faf-88b0-dc7aee7d8b33', v_main_center, 'JE-INV-MAIN-SEED-0101', '2026-12-17'::date, 'InvoiceIssue', 'c1881e2f-556b-5d9e-8036-15a6be976af1', 'Invoice MAIN-SEED-0101', 794.83, 794.83, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('420d44e4-fc87-58df-8fee-36e03e780bd4', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 1, v_acc_ar, 637.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c50a2794-4ab8-59c2-8119-b0e4ce02d45a', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 2, v_acc_svc_rev, 0.00, 280.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6ab5b73f-207e-5660-ba92-b5088eac6799', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 3, v_acc_part_rev, 0.00, 260.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('23b9369c-2c5d-52dc-a31f-426e7a60d6d8', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 4, v_acc_out_tax, 0.00, 97.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dfca8a2d-aca4-5322-8208-bcfe0e9da8d8', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 5, v_acc_cogs, 157.63, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f398c691-9a69-5c82-82bd-87b425423c90', '894dde57-7342-5faf-88b0-dc7aee7d8b33', 6, v_acc_wip, 0.00, 157.63, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b112d3a9-195f-57da-807e-a47955a2118a', v_main_center, 'JE-PAY-MAIN-SEED-0101', '2026-12-17'::date, 'CustomerPayment', '911ac715-7155-572d-b80d-198fa1f56dbe', 'Payment MAIN-SEED-0101', 637.20, 637.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e53afcfa-3557-5be9-971b-9a5e0cd17dd5', 'b112d3a9-195f-57da-807e-a47955a2118a', 1, v_acc_cash, 637.20, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ba4445a9-b8de-5f04-8b93-fc82acd814fa', 'b112d3a9-195f-57da-807e-a47955a2118a', 2, v_acc_ar, 0.00, 637.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c1881e2f-556b-5d9e-8036-15a6be976af1') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c1881e2f-556b-5d9e-8036-15a6be976af1', '613b2d52-a012-57bd-a29e-c295c45e53ef', v_main_center, 'MAIN-SEED-0101', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 540.00, 0.00, 540.00,
        48.60, 48.60, 0.00, 97.20, 637.20, 0.00, 637.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '894dde57-7342-5faf-88b0-dc7aee7d8b33', '894dde57-7342-5faf-88b0-dc7aee7d8b33',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e067fada-e760-5476-8b4d-779311966442', 'c1881e2f-556b-5d9e-8036-15a6be976af1', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1980ce70-72f0-5f08-b4e0-52ee3eeeb100', 'c1881e2f-556b-5d9e-8036-15a6be976af1', 'Part', 'Inner Tube 26x1.95-2.125 Schrader', '4013', 1, 260.00, 0.00, 260.00,
        18.00, 23.40, 23.40, 0.00, 306.80,
        '72b874cd-b074-5bf9-849d-4514244df569', NULL, '7f5965ce-e19b-5ac4-b6a3-1793201522e7',
        'a85ce36e-d052-56e1-b97a-24b942a80686', 157.6263, 157.63,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'd2257e6f-55ca-5406-b8f2-b0cde463b434', 'c1881e2f-556b-5d9e-8036-15a6be976af1', '1980ce70-72f0-5f08-b4e0-52ee3eeeb100', 'f6131312-2ceb-5269-90ee-e4613753768e', 1, 157.6263, 157.63, 'Known', '894dde57-7342-5faf-88b0-dc7aee7d8b33', '2026-12-17T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-17T18:15:00+05:30'::timestamptz
    WHERE Id = 'c1881e2f-556b-5d9e-8036-15a6be976af1' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '911ac715-7155-572d-b80d-198fa1f56dbe', 'c1881e2f-556b-5d9e-8036-15a6be976af1', 'Cash', 'TXN-MAIN-SEED-0101', 637.20, 'Completed', '2026-12-17T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b112d3a9-195f-57da-807e-a47955a2118a', '2026-12-17T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 637.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c1881e2f-556b-5d9e-8036-15a6be976af1' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bc4d8741-a58e-5f92-8359-87460db834b7', v_main_center, 'JE-INV-MAIN-SEED-0102', '2026-07-11'::date, 'InvoiceIssue', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'Invoice MAIN-SEED-0102', 10289.33, 10289.33, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cc0bac9e-cc77-5246-aa59-7d1dec40dc17', 'bc4d8741-a58e-5f92-8359-87460db834b7', 1, v_acc_ar, 6989.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('39dc4556-2247-5fce-ad58-0153bfc3a739', 'bc4d8741-a58e-5f92-8359-87460db834b7', 2, v_acc_svc_rev, 0.00, 699.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('54fa8688-fe75-59da-9078-ca4f20d7095d', 'bc4d8741-a58e-5f92-8359-87460db834b7', 3, v_acc_part_rev, 0.00, 5400.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3938610-aec6-5402-a1fe-24cfb4b9fa9a', 'bc4d8741-a58e-5f92-8359-87460db834b7', 4, v_acc_out_tax, 0.00, 890.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('350eb7f4-b597-55cb-957b-dc74fb064290', 'bc4d8741-a58e-5f92-8359-87460db834b7', 5, v_acc_cogs, 3299.51, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('25367114-0c5b-5ca6-a3a0-764441b8ea2c', 'bc4d8741-a58e-5f92-8359-87460db834b7', 6, v_acc_wip, 0.00, 3299.51, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('df86359c-5a09-5f9f-9617-740482c0c70a', v_main_center, 'JE-PAY-MAIN-SEED-0102', '2026-07-11'::date, 'CustomerPayment', 'f57ffee1-0431-5efe-baa5-7863e950b5c9', 'Payment MAIN-SEED-0102', 6989.82, 6989.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('28f3c9ac-0a6d-50a7-b9c5-4932dd038aac', 'df86359c-5a09-5f9f-9617-740482c0c70a', 1, v_acc_upi, 6989.82, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fd7c9e9e-a7fe-59bd-b987-f010d74d3f3b', 'df86359c-5a09-5f9f-9617-740482c0c70a', 2, v_acc_ar, 0.00, 6989.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'db7ce2a8-45e5-5168-a505-de2d2afebb58') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'db7ce2a8-45e5-5168-a505-de2d2afebb58', '27c32d38-46eb-57f7-bf7e-fa59031f666f', v_main_center, 'MAIN-SEED-0102', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 6149.00, 50.00, 6099.00,
        445.41, 445.41, 0.00, 890.82, 6989.82, 0.00, 6989.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'bc4d8741-a58e-5f92-8359-87460db834b7', 'bc4d8741-a58e-5f92-8359-87460db834b7',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-07-11T13:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0102',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '559d6f42-217f-5ea7-a8b1-68a26c803dd8', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'Service', 'Gear Tuning & Derailleur Indexing', '998729', 1, 299.00, 50.00, 249.00,
        18.00, 22.41, 22.41, 0.00, 293.82,
        NULL, '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '5926f9ef-1087-5a0e-84cb-f8eb7d212376', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c03ff57c-1928-5ebd-9ae6-e3b90908a35c', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'Part', 'Road Endurance Tyre 700x28c', '4011', 1, 1950.00, 0.00, 1950.00,
        18.00, 175.50, 175.50, 0.00, 2301.00,
        '96a89fab-96d1-56dd-a779-1772b0601268', NULL, '90b4caf8-e5e6-5179-8e93-e4a911f06e73',
        '10c47e71-f58d-524d-9543-ea3948557ea2', 1120.7625, 1120.76,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'f682bd63-add6-5004-b874-d8c8c4a5f9c7', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'c03ff57c-1928-5ebd-9ae6-e3b90908a35c', 'f2e9e5a1-56d1-53f0-9fa9-d5195db317f5', 1, 1120.7625, 1120.76, 'Known', 'bc4d8741-a58e-5f92-8359-87460db834b7', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c6a161db-399c-5f7a-9660-19d92f1dbe42', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, 'd06e4db7-5266-5d69-860a-ba13f41fb687',
        '5327cad8-9660-523c-841e-7f0ee3317e8b', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'f91a3d26-7072-53bf-b05c-2ee2103b2c0e', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'c6a161db-399c-5f7a-9660-19d92f1dbe42', 'acfa52be-a9fe-5846-84ca-30eea42b7eff', 1, 2178.7500, 2178.75, 'Known', 'bc4d8741-a58e-5f92-8359-87460db834b7', '2026-07-11T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-11T13:15:00+05:30'::timestamptz
    WHERE Id = 'db7ce2a8-45e5-5168-a505-de2d2afebb58' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'f57ffee1-0431-5efe-baa5-7863e950b5c9', 'db7ce2a8-45e5-5168-a505-de2d2afebb58', 'UPI', 'TXN-MAIN-SEED-0102', 6989.82, 'Completed', '2026-07-11T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'df86359c-5a09-5f9f-9617-740482c0c70a', '2026-07-11T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 6989.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'db7ce2a8-45e5-5168-a505-de2d2afebb58' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('423ee8ee-f0df-514e-aa89-5580230de5ab', v_main_center, 'JE-INV-MAIN-SEED-0103', '2026-08-12'::date, 'InvoiceIssue', '81c236fb-6351-58bb-aeb8-0e5dbc603126', 'Invoice MAIN-SEED-0103', 3279.69, 3279.69, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a23781e-b55f-5acb-a255-4ac9d3c8a37b', '423ee8ee-f0df-514e-aa89-5580230de5ab', 1, v_acc_ar, 2324.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fcb5bfa7-b57a-5932-85aa-e96b678f8cbc', '423ee8ee-f0df-514e-aa89-5580230de5ab', 2, v_acc_svc_rev, 0.00, 320.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('466f258e-824f-5c22-b8d4-559a9825792b', '423ee8ee-f0df-514e-aa89-5580230de5ab', 3, v_acc_part_rev, 0.00, 1650.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c45d9e66-51d1-5cba-a594-4f7655d38bd2', '423ee8ee-f0df-514e-aa89-5580230de5ab', 4, v_acc_out_tax, 0.00, 354.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a2d63ee-8b6e-599e-9dde-6ef349979a81', '423ee8ee-f0df-514e-aa89-5580230de5ab', 5, v_acc_cogs, 955.09, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('15db167b-6531-5285-9c6e-90ee75423b47', '423ee8ee-f0df-514e-aa89-5580230de5ab', 6, v_acc_wip, 0.00, 955.09, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ebfdb65c-76c3-51e1-bb75-fe26f6ebbe90', v_main_center, 'JE-PAY-MAIN-SEED-0103', '2026-08-12'::date, 'CustomerPayment', 'c298f160-6926-5eb4-8d1f-eddc9cd6a923', 'Payment MAIN-SEED-0103', 2324.60, 2324.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f339af2-e8a5-5f93-928a-41e2b33a725b', 'ebfdb65c-76c3-51e1-bb75-fe26f6ebbe90', 1, v_acc_cash, 2324.60, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f7ce93d7-9660-567a-90f6-f11f5e4a05d5', 'ebfdb65c-76c3-51e1-bb75-fe26f6ebbe90', 2, v_acc_ar, 0.00, 2324.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '81c236fb-6351-58bb-aeb8-0e5dbc603126') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '81c236fb-6351-58bb-aeb8-0e5dbc603126', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', v_main_center, 'MAIN-SEED-0103', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1970.00, 0.00, 1970.00,
        177.30, 177.30, 0.00, 354.60, 2324.60, 0.00, 2324.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '423ee8ee-f0df-514e-aa89-5580230de5ab', '423ee8ee-f0df-514e-aa89-5580230de5ab',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '40911297-b0d3-512f-8d84-92c2434c3816', '81c236fb-6351-58bb-aeb8-0e5dbc603126', 'Service', 'Derailleur Hanger Alignment', '998729', 1, 320.00, 0.00, 320.00,
        18.00, 28.80, 28.80, 0.00, 377.60,
        NULL, '8b083442-a365-5bfc-94ce-24a0eb6bd591', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '30d967b7-fd8e-542d-a149-37d998ba7e4c', '81c236fb-6351-58bb-aeb8-0e5dbc603126', 'Part', 'Hybrid Puncture-Guard Tyre 700x38c', '4011', 1, 1650.00, 0.00, 1650.00,
        18.00, 148.50, 148.50, 0.00, 1947.00,
        'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', NULL, '08935b4e-360e-5834-a7e6-58b4effece9a',
        'c44e94c8-6392-5cc7-9314-1a0767812730', 955.0850, 955.09,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'd208881d-d793-5133-baa3-3167793ae9f9', '81c236fb-6351-58bb-aeb8-0e5dbc603126', '30d967b7-fd8e-542d-a149-37d998ba7e4c', '7d2c6b38-3f14-5f09-8330-0a4f8d58ee34', 1, 955.0850, 955.09, 'Known', '423ee8ee-f0df-514e-aa89-5580230de5ab', '2026-08-12T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-12T14:15:00+05:30'::timestamptz
    WHERE Id = '81c236fb-6351-58bb-aeb8-0e5dbc603126' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c298f160-6926-5eb4-8d1f-eddc9cd6a923', '81c236fb-6351-58bb-aeb8-0e5dbc603126', 'Cash', 'TXN-MAIN-SEED-0103', 2324.60, 'Completed', '2026-08-12T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'ebfdb65c-76c3-51e1-bb75-fe26f6ebbe90', '2026-08-12T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2324.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '81c236fb-6351-58bb-aeb8-0e5dbc603126' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('30412ce7-e6cd-5ecc-b01b-beeb6b191c79', v_main_center, 'JE-INV-MAIN-SEED-0104', '2026-09-13'::date, 'InvoiceIssue', '9ec0d1d7-9bef-5192-99a6-ff4bcef10769', 'Invoice MAIN-SEED-0104', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6e13398c-c857-5fb8-83e3-7ecf1fa28d83', '30412ce7-e6cd-5ecc-b01b-beeb6b191c79', 1, v_acc_ar, 885.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('df4758b8-3505-51ad-93f6-4f2490997af4', '30412ce7-e6cd-5ecc-b01b-beeb6b191c79', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('00924b90-d9c5-57c5-9953-cb3096073f8b', '30412ce7-e6cd-5ecc-b01b-beeb6b191c79', 3, v_acc_out_tax, 0.00, 135.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('60da4735-e3d6-5084-8c67-3ce245645e6f', v_main_center, 'JE-PAY-MAIN-SEED-0104', '2026-09-13'::date, 'CustomerPayment', '05288383-f4bc-5c9c-8803-92a36a074bac', 'Payment MAIN-SEED-0104', 885.00, 885.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1296fc47-e683-57b5-aad1-39b26b1c49de', '60da4735-e3d6-5084-8c67-3ce245645e6f', 1, v_acc_upi, 885.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ca427d47-c15b-553c-b46b-ca7e7d6aeb0a', '60da4735-e3d6-5084-8c67-3ce245645e6f', 2, v_acc_ar, 0.00, 885.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '9ec0d1d7-9bef-5192-99a6-ff4bcef10769') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '9ec0d1d7-9bef-5192-99a6-ff4bcef10769', 'f71a11a6-3da0-5119-8084-09bd3ec45617', v_main_center, 'MAIN-SEED-0104', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 750.00, 0.00, 750.00,
        67.50, 67.50, 0.00, 135.00, 885.00, 0.00, 885.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '30412ce7-e6cd-5ecc-b01b-beeb6b191c79', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ac203262-519b-517f-a31c-229ee3671658', '9ec0d1d7-9bef-5192-99a6-ff4bcef10769', 'Service', 'Gear Cable & Housing Replacement', '998729', 1, 300.00, 0.00, 300.00,
        18.00, 27.00, 27.00, 0.00, 354.00,
        NULL, 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c10d704b-b23d-5ad5-be15-db0942154575', '9ec0d1d7-9bef-5192-99a6-ff4bcef10769', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-13T15:15:00+05:30'::timestamptz
    WHERE Id = '9ec0d1d7-9bef-5192-99a6-ff4bcef10769' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '05288383-f4bc-5c9c-8803-92a36a074bac', '9ec0d1d7-9bef-5192-99a6-ff4bcef10769', 'UPI', 'TXN-MAIN-SEED-0104', 885.00, 'Completed', '2026-09-13T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '60da4735-e3d6-5084-8c67-3ce245645e6f', '2026-09-13T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 885.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '9ec0d1d7-9bef-5192-99a6-ff4bcef10769' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', v_main_center, 'JE-INV-MAIN-SEED-0105', '2026-11-16'::date, 'InvoiceIssue', '96393786-a762-51ee-8f6b-7dc4042db777', 'Invoice MAIN-SEED-0105', 5613.82, 5613.82, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d8cef34c-f612-51ed-86da-c1992cdbd17b', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 1, v_acc_ar, 3963.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6b8ecd22-b776-5892-a42f-4898f045123c', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 2, v_acc_svc_rev, 0.00, 749.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b973c5f-0be4-50dc-a046-f721d9872475', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 3, v_acc_part_rev, 0.00, 2750.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('06d92a33-3a1f-5154-818a-567fc61f0831', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 4, v_acc_out_tax, 0.00, 464.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cba1a97d-d1f4-509b-ba4a-4e1b2a6b696f', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 5, v_acc_cogs, 1650.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3415c581-0c71-5a49-8f79-6b0332a4803e', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 6, v_acc_wip, 0.00, 1650.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5f94f6a6-8a5b-59f4-be04-384a8b9302c3', v_main_center, 'JE-PAY-MAIN-SEED-0105', '2026-11-16'::date, 'CustomerPayment', 'b5d91b86-ddd3-517b-b211-79ba0f5941db', 'Payment MAIN-SEED-0105', 3963.82, 3963.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c3a3de36-ee17-53fc-aa8f-4401306d7dd6', '5f94f6a6-8a5b-59f4-be04-384a8b9302c3', 1, v_acc_cash, 3963.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7867f0cb-2ac0-5452-b256-b1732bac2ab6', '5f94f6a6-8a5b-59f4-be04-384a8b9302c3', 2, v_acc_ar, 0.00, 3963.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '96393786-a762-51ee-8f6b-7dc4042db777') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '96393786-a762-51ee-8f6b-7dc4042db777', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', v_main_center, 'MAIN-SEED-0105', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3499.00, 0.00, 3499.00,
        232.41, 232.41, 0.00, 464.82, 3963.82, 0.00, 3963.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f',
        FALSE, '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3c0133b0-fcf9-5d36-9071-0e3a7cf66134', '96393786-a762-51ee-8f6b-7dc4042db777', 'Service', 'Chain & Cassette Replacement', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, 'bc551533-9f67-53a6-9172-b1132be93062', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'dde36e11-eb79-5b50-a2d9-99fb85c0a5a8', '96393786-a762-51ee-8f6b-7dc4042db777', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '35f69a8a-891b-5810-ac7c-1e1079947783', '96393786-a762-51ee-8f6b-7dc4042db777', 'Part', 'Clipless SPD MTB Pedals (Pair)', '8714', 1, 2750.00, 0.00, 2750.00,
        12.00, 165.00, 165.00, 0.00, 3080.00,
        'b5febd91-02c0-5383-ac21-18fa03423b50', NULL, '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2',
        '1ad4e957-bc82-56ad-8c11-8e9930956d5c', 1650.0000, 1650.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '00339197-ca8d-5697-ab96-e2ac69a07ebc', '96393786-a762-51ee-8f6b-7dc4042db777', '35f69a8a-891b-5810-ac7c-1e1079947783', '3882bd0a-7ebf-54ba-b6d8-6bd388ae66ff', 1, 1650.0000, 1650.00, 'Known', 'a574fc93-53b0-5dde-af90-fdb9ed3a7f0f', '2026-11-16T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-16T17:15:00+05:30'::timestamptz
    WHERE Id = '96393786-a762-51ee-8f6b-7dc4042db777' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'b5d91b86-ddd3-517b-b211-79ba0f5941db', '96393786-a762-51ee-8f6b-7dc4042db777', 'Cash', 'TXN-MAIN-SEED-0105', 3963.82, 'Completed', '2026-11-16T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '5f94f6a6-8a5b-59f4-be04-384a8b9302c3', '2026-11-16T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 3963.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '96393786-a762-51ee-8f6b-7dc4042db777' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('59453a95-5825-5060-b32c-ce786cf0ece2', v_main_center, 'JE-INV-MAIN-SEED-0106', '2026-12-18'::date, 'InvoiceIssue', '93b43550-7910-5f12-9191-8f311a4d6d6f', 'Invoice MAIN-SEED-0106', 1904.00, 1904.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('47c03883-8016-5bdc-a72e-4f2e5f3b6344', '59453a95-5825-5060-b32c-ce786cf0ece2', 1, v_acc_ar, 1424.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('abda1ee5-ac6b-56c2-9f00-b7dca30906cd', '59453a95-5825-5060-b32c-ce786cf0ece2', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('64b93a50-0d17-5a8a-889f-88b8151099ce', '59453a95-5825-5060-b32c-ce786cf0ece2', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6dce57ba-59bd-58db-a0e5-f2582c179a2e', '59453a95-5825-5060-b32c-ce786cf0ece2', 4, v_acc_out_tax, 0.00, 174.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3fffc64c-367e-526f-9f5d-84cb33f9d443', '59453a95-5825-5060-b32c-ce786cf0ece2', 5, v_acc_cogs, 480.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1b0c462e-731b-51d4-ac5a-3f3ed1b0c099', '59453a95-5825-5060-b32c-ce786cf0ece2', 6, v_acc_wip, 0.00, 480.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('49a2aa9f-44a8-5224-826a-6186fb4b0e43', v_main_center, 'JE-PAY-MAIN-SEED-0106', '2026-12-18'::date, 'CustomerPayment', '049030e4-61c5-50d3-99d3-e0633eeb6be5', 'Payment MAIN-SEED-0106', 1424.00, 1424.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7fb81630-fa84-5a41-992d-a2e3d421253d', '49a2aa9f-44a8-5224-826a-6186fb4b0e43', 1, v_acc_upi, 1424.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ea954a01-8133-5753-97da-362ae04564ca', '49a2aa9f-44a8-5224-826a-6186fb4b0e43', 2, v_acc_ar, 0.00, 1424.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '93b43550-7910-5f12-9191-8f311a4d6d6f') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '93b43550-7910-5f12-9191-8f311a4d6d6f', '6d261d2c-7470-5ad8-a210-b8ab66175d10', v_main_center, 'MAIN-SEED-0106', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1250.00, 0.00, 1250.00,
        87.00, 87.00, 0.00, 174.00, 1424.00, 0.00, 1424.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '59453a95-5825-5060-b32c-ce786cf0ece2', '59453a95-5825-5060-b32c-ce786cf0ece2',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '80669fb6-0485-5dd5-aae8-8bc1fc8b789a', '93b43550-7910-5f12-9191-8f311a4d6d6f', 'Service', 'Wheel Hub Overhaul (Per Wheel)', '998729', 1, 400.00, 0.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '6a408db9-5a6b-5498-8070-a49666b6d1aa', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '386b9741-419e-5b02-9fa8-68a200da6982', '93b43550-7910-5f12-9191-8f311a4d6d6f', 'Part', '160mm 6-Bolt Stainless Brake Rotor', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '841811d0-cc80-57d7-9519-170f22a77438', NULL, 'e0b8413a-85b0-51a9-aa1e-02dedc33b084',
        'b5c660aa-b2b6-5655-b08e-b81d2bbaa27f', 480.0000, 480.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'e36d4b83-ffd9-53cb-b4bf-a85f30f6a1f6', '93b43550-7910-5f12-9191-8f311a4d6d6f', '386b9741-419e-5b02-9fa8-68a200da6982', 'dc26c932-61b5-5fef-a59f-b9fc6d6c5ee3', 1, 480.0000, 480.00, 'Known', '59453a95-5825-5060-b32c-ce786cf0ece2', '2026-12-18T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-18T18:15:00+05:30'::timestamptz
    WHERE Id = '93b43550-7910-5f12-9191-8f311a4d6d6f' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '049030e4-61c5-50d3-99d3-e0633eeb6be5', '93b43550-7910-5f12-9191-8f311a4d6d6f', 'UPI', 'TXN-MAIN-SEED-0106', 1424.00, 'Completed', '2026-12-18T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '49a2aa9f-44a8-5224-826a-6186fb4b0e43', '2026-12-18T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1424.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '93b43550-7910-5f12-9191-8f311a4d6d6f' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7b6017d9-46c8-5adb-ade9-139939ec58ce', v_main_center, 'JE-INV-MAIN-SEED-0107', '2026-07-12'::date, 'InvoiceIssue', 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4', 'Invoice MAIN-SEED-0107', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5817c8c3-60ea-5b05-955c-1904c84d870c', '7b6017d9-46c8-5adb-ade9-139939ec58ce', 1, v_acc_ar, 708.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3890b915-f5fb-5c98-bca8-e8c6745a6a45', '7b6017d9-46c8-5adb-ade9-139939ec58ce', 2, v_acc_svc_rev, 0.00, 600.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c8ccf8d4-e7b6-5236-85db-e8a212aec285', '7b6017d9-46c8-5adb-ade9-139939ec58ce', 3, v_acc_out_tax, 0.00, 108.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f176f1be-40d7-5e5a-8618-82d4f53ee50b', v_main_center, 'JE-PAY-MAIN-SEED-0107', '2026-07-12'::date, 'CustomerPayment', '4c25d932-e4b3-5f4b-bbbe-ba1f1b912e94', 'Payment MAIN-SEED-0107', 708.00, 708.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c44c24c6-b6fb-559b-b687-9c0540e5dbe0', 'f176f1be-40d7-5e5a-8618-82d4f53ee50b', 1, v_acc_cash, 708.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0fcd376c-87bd-597d-945e-b38670aaee68', 'f176f1be-40d7-5e5a-8618-82d4f53ee50b', 2, v_acc_ar, 0.00, 708.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c0a744c6-5532-5696-a0ab-8db75f6bf8c4', 'ed6d1f0f-9349-537c-83f8-961c845fc106', v_main_center, 'MAIN-SEED-0107', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 600.00, 0.00, 600.00,
        54.00, 54.00, 0.00, 108.00, 708.00, 0.00, 708.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7b6017d9-46c8-5adb-ade9-139939ec58ce', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '915f6942-90dd-5940-9583-0232de544b45', 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4', 'Service', 'Spoke Replacement & Re-Tension', '998729', 1, 350.00, 0.00, 350.00,
        18.00, 31.50, 31.50, 0.00, 413.00,
        NULL, '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2072e6d5-a173-5e17-b1f1-41647c5bbbcf', 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4', 'Service', 'Air Fork Pressure & Rebound Setup', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '507c147f-5706-5c43-a271-5dc5e61c93e4', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-12T13:15:00+05:30'::timestamptz
    WHERE Id = 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '4c25d932-e4b3-5f4b-bbbe-ba1f1b912e94', 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4', 'Cash', 'TXN-MAIN-SEED-0107', 708.00, 'Completed', '2026-07-12T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'f176f1be-40d7-5e5a-8618-82d4f53ee50b', '2026-07-12T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 708.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c0a744c6-5532-5696-a0ab-8db75f6bf8c4' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('15cf8605-d563-5f34-b364-75d81b410532', v_main_center, 'JE-INV-MAIN-SEED-0108', '2026-08-13'::date, 'InvoiceIssue', 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', 'Invoice MAIN-SEED-0108', 3446.20, 3446.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bdfbc1a5-3727-5746-a948-be32c383bfa6', '15cf8605-d563-5f34-b364-75d81b410532', 1, v_acc_ar, 2466.20, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cdbcae59-e276-5728-963e-a1bd921405d1', '15cf8605-d563-5f34-b364-75d81b410532', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6acbd689-3172-5703-9a3b-0672ad953709', '15cf8605-d563-5f34-b364-75d81b410532', 3, v_acc_part_rev, 0.00, 1690.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d08df7a9-6ede-52f9-8f92-399c28c2c9cc', '15cf8605-d563-5f34-b364-75d81b410532', 4, v_acc_out_tax, 0.00, 376.20, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0775c071-3b88-5f9b-9fcd-b344c34c4a5e', '15cf8605-d563-5f34-b364-75d81b410532', 5, v_acc_cogs, 980.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('38d4f863-152e-51cf-bc7b-4069b801d4aa', '15cf8605-d563-5f34-b364-75d81b410532', 6, v_acc_wip, 0.00, 980.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('83b32a61-85d3-59dc-9aab-cfc93d76175a', v_main_center, 'JE-PAY-MAIN-SEED-0108', '2026-08-13'::date, 'CustomerPayment', '09f23143-c28a-52ac-b495-9c2f7b89e5e3', 'Payment MAIN-SEED-0108', 2466.20, 2466.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('77debfc1-6d37-5235-b50a-b13ecbe6d3af', '83b32a61-85d3-59dc-9aab-cfc93d76175a', 1, v_acc_upi, 2466.20, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d5c92638-d49a-5ef8-b9ca-c549692338e6', '83b32a61-85d3-59dc-9aab-cfc93d76175a', 2, v_acc_ar, 0.00, 2466.20, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', '0546343d-1690-559d-a425-0fd5640f7ec2', v_main_center, 'MAIN-SEED-0108', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2140.00, 50.00, 2090.00,
        188.10, 188.10, 0.00, 376.20, 2466.20, 0.00, 2466.20,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '15cf8605-d563-5f34-b364-75d81b410532', '15cf8605-d563-5f34-b364-75d81b410532',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T14:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0108',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '12d1559d-ec9b-59ee-8365-b18b9c09e460', 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', 'Service', 'Tubeless Tyre Setup (Per Wheel)', '998729', 1, 450.00, 50.00, 400.00,
        18.00, 36.00, 36.00, 0.00, 472.00,
        NULL, '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0971ee8c-c18e-5029-9dbe-f0a14ac7415f', 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', 'Part', 'Workshop Tubeless Sealant 1 Litre', '3824', 1, 1690.00, 0.00, 1690.00,
        18.00, 152.10, 152.10, 0.00, 1994.20,
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', NULL, '6bf92583-9b60-53e3-9c13-c0d9bb853915',
        'd37e5fc1-8451-5731-886b-8496fd6e8055', 980.0000, 980.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'ad01035d-c051-55b2-9b90-01387f9a6aab', 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', '0971ee8c-c18e-5029-9dbe-f0a14ac7415f', 'e54a491a-6e61-5e1c-ad1a-b1a6e31aa6a1', 1, 980.0000, 980.00, 'Known', '15cf8605-d563-5f34-b364-75d81b410532', '2026-08-13T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-13T14:15:00+05:30'::timestamptz
    WHERE Id = 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '09f23143-c28a-52ac-b495-9c2f7b89e5e3', 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c', 'UPI', 'TXN-MAIN-SEED-0108', 2466.20, 'Completed', '2026-08-13T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '83b32a61-85d3-59dc-9aab-cfc93d76175a', '2026-08-13T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2466.20, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd6e51abe-f2cc-57ff-bea8-20478fcfe46c' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', v_main_center, 'JE-INV-MAIN-SEED-0109', '2026-10-16'::date, 'InvoiceIssue', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'Invoice MAIN-SEED-0109', 3891.67, 3891.67, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6c9c833-5699-5d21-aa06-b1bdfdfbe0cc', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 1, v_acc_ar, 2703.80, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0dc486f7-474d-5b71-a202-bbfaf99e2b49', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 2, v_acc_svc_rev, 0.00, 450.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b5b2269c-85f5-518b-a23d-3baf377baeaf', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 3, v_acc_part_rev, 0.00, 1940.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ce0e30a5-b9fb-5770-9a05-d2662a5b48d9', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 4, v_acc_out_tax, 0.00, 313.80, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('82618f3f-bfb4-5006-b064-976d5f0c0b29', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 5, v_acc_cogs, 1187.87, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('787e5aee-b95b-556c-b890-d31046b9f16e', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', 6, v_acc_wip, 0.00, 1187.87, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4c1eb12b-6c2c-5e8e-a72a-a0ce80af12ae', v_main_center, 'JE-PAY-MAIN-SEED-0109', '2026-10-16'::date, 'CustomerPayment', 'c3b359aa-e838-58ab-91af-df3292cf04e3', 'Payment MAIN-SEED-0109', 2703.80, 2703.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('52b35824-303d-5e89-a0a5-8a1d5639d610', '4c1eb12b-6c2c-5e8e-a72a-a0ce80af12ae', 1, v_acc_cash, 2703.80, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b21acd9a-6d12-53c7-9a81-dad76211f2a2', '4c1eb12b-6c2c-5e8e-a72a-a0ce80af12ae', 2, v_acc_ar, 0.00, 2703.80, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '4623bb27-8b0e-597e-bba9-f40271c08a9b') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', v_main_center, 'MAIN-SEED-0109', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 2390.00, 0.00, 2390.00,
        156.90, 156.90, 0.00, 313.80, 2703.80, 0.00, 2703.80,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'dda2a7e3-8828-5a39-8345-e9d723b3cc8f', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'Service', 'Bottom Bracket Servicing', '998729', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        NULL, '515de795-bbe5-53b5-a7a2-f29a1fba816f', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'ef64e762-c31f-55fc-8f6f-b0d86c74925e', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'Part', '9-Speed Cassette 11-34T', '8714', 1, 1490.00, 0.00, 1490.00,
        12.00, 89.40, 89.40, 0.00, 1668.80,
        '49b3d96f-d118-5dc3-846a-1ee5a84562b7', NULL, 'ec49fd0e-c029-5ba7-a422-615f8d0677a9',
        'e8437d3c-5816-563d-8f54-6eadb6c00b70', 925.6000, 925.60,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'b5f86f55-3662-5814-a2c9-d6917e1b8cb5', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'ef64e762-c31f-55fc-8f6f-b0d86c74925e', '152244c0-d328-5abb-bc37-2589c2f4c672', 1, 925.6000, 925.60, 'Known', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3d015059-e749-5dfb-bdfa-6781f5e6c849', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'Part', 'Road Caliper Cartridge Pads (Pair)', '8714', 1, 450.00, 0.00, 450.00,
        12.00, 27.00, 27.00, 0.00, 504.00,
        '8caa126d-744d-543b-9d02-ad4e98cb7911', NULL, 'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea',
        '50bbe679-7550-5859-8986-5e078282581d', 262.2720, 262.27,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '528c68e4-e774-5ac3-983d-c5db3472fe2a', '4623bb27-8b0e-597e-bba9-f40271c08a9b', '3d015059-e749-5dfb-bdfa-6781f5e6c849', '9370179f-ff85-58f5-93ea-9556517eea0b', 1, 262.2720, 262.27, 'Known', '7fb5de0a-0526-5f05-a789-0f8fb7bde9f7', '2026-10-16T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-16T16:15:00+05:30'::timestamptz
    WHERE Id = '4623bb27-8b0e-597e-bba9-f40271c08a9b' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'c3b359aa-e838-58ab-91af-df3292cf04e3', '4623bb27-8b0e-597e-bba9-f40271c08a9b', 'Cash', 'TXN-MAIN-SEED-0109', 2703.80, 'Completed', '2026-10-16T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4c1eb12b-6c2c-5e8e-a72a-a0ce80af12ae', '2026-10-16T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 2703.80, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '4623bb27-8b0e-597e-bba9-f40271c08a9b' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b7068e83-0fba-58ee-821a-81d9540c64ae', v_main_center, 'JE-INV-MAIN-SEED-0110', '2026-11-17'::date, 'InvoiceIssue', '0f54b75b-1198-5259-9b28-b3a4ed9f5595', 'Invoice MAIN-SEED-0110', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a13afdba-16be-54a3-bb7f-c2152058069b', 'b7068e83-0fba-58ee-821a-81d9540c64ae', 1, v_acc_ar, 1534.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9989b016-b27b-5207-aae8-70379ee3dda8', 'b7068e83-0fba-58ee-821a-81d9540c64ae', 2, v_acc_svc_rev, 0.00, 1300.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9c4cc3c7-c67f-59fb-9ab4-6cd1c81b3f3f', 'b7068e83-0fba-58ee-821a-81d9540c64ae', 3, v_acc_out_tax, 0.00, 234.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e93eeb48-cef7-5c4c-952f-83ec8ac2782e', v_main_center, 'JE-PAY-MAIN-SEED-0110', '2026-11-17'::date, 'CustomerPayment', 'a5eb936b-64ae-5c7f-be87-5ff98c9c48f5', 'Payment MAIN-SEED-0110', 1534.00, 1534.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('75fafa65-eb49-583d-b952-f2dcd805930c', 'e93eeb48-cef7-5c4c-952f-83ec8ac2782e', 1, v_acc_upi, 1534.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('efa1d150-442b-558d-8d22-00d64fdba9a2', 'e93eeb48-cef7-5c4c-952f-83ec8ac2782e', 2, v_acc_ar, 0.00, 1534.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0f54b75b-1198-5259-9b28-b3a4ed9f5595') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0f54b75b-1198-5259-9b28-b3a4ed9f5595', '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', v_main_center, 'MAIN-SEED-0110', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1300.00, 0.00, 1300.00,
        117.00, 117.00, 0.00, 234.00, 1534.00, 0.00, 1534.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b7068e83-0fba-58ee-821a-81d9540c64ae', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '6fee533e-6132-5fe2-8373-ad931948d5e0', '0f54b75b-1198-5259-9b28-b3a4ed9f5595', 'Service', 'Bottom Bracket Replacement', '998729', 1, 550.00, 0.00, 550.00,
        18.00, 49.50, 49.50, 0.00, 649.00,
        NULL, '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7c8f35c1-b369-5e55-9c9b-02477e9b0c93', '0f54b75b-1198-5259-9b28-b3a4ed9f5595', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-17T17:15:00+05:30'::timestamptz
    WHERE Id = '0f54b75b-1198-5259-9b28-b3a4ed9f5595' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'a5eb936b-64ae-5c7f-be87-5ff98c9c48f5', '0f54b75b-1198-5259-9b28-b3a4ed9f5595', 'UPI', 'TXN-MAIN-SEED-0110', 1534.00, 'Completed', '2026-11-17T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'e93eeb48-cef7-5c4c-952f-83ec8ac2782e', '2026-11-17T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1534.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0f54b75b-1198-5259-9b28-b3a4ed9f5595' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('20a37cc5-2001-57d9-a301-c79eef3b49ba', v_main_center, 'JE-INV-MAIN-SEED-0111', '2026-12-19'::date, 'InvoiceIssue', 'c23d4542-6939-5ecb-993f-e1128fb2fb2c', 'Invoice MAIN-SEED-0111', 634.47, 634.47, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3c9e437-e9dd-5848-b3cc-9c8bb547d029', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 1, v_acc_ar, 586.32, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('21c29f76-ea5b-518a-a563-cb797d2bdb28', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 2, v_acc_svc_rev, 0.00, 399.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('71c1a61a-e1fe-56ec-8691-2459ba7981de', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 3, v_acc_part_rev, 0.00, 110.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d049c0e1-9fd3-543e-9377-147294f0e3d6', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 4, v_acc_out_tax, 0.00, 77.32, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('611d32dc-02a3-560c-9abb-9357d1da9aa5', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 5, v_acc_cogs, 48.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4a4cc39f-ecf4-52aa-8f90-b6efacd63679', '20a37cc5-2001-57d9-a301-c79eef3b49ba', 6, v_acc_wip, 0.00, 48.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('54dc3fc5-20a1-5e7a-98cc-21938d1033e5', v_main_center, 'JE-PAY-MAIN-SEED-0111', '2026-12-19'::date, 'CustomerPayment', '1c621e54-e309-503a-9376-9bf6e48e8c5c', 'Payment MAIN-SEED-0111', 586.32, 586.32, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5dfaf5ec-8f3f-561d-bd9a-c90d09a237e0', '54dc3fc5-20a1-5e7a-98cc-21938d1033e5', 1, v_acc_cash, 586.32, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('709225c9-49b7-539b-a22f-f5a0629195d9', '54dc3fc5-20a1-5e7a-98cc-21938d1033e5', 2, v_acc_ar, 0.00, 586.32, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'c23d4542-6939-5ecb-993f-e1128fb2fb2c') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'c23d4542-6939-5ecb-993f-e1128fb2fb2c', 'acaf2a98-5710-5491-9d0a-6ac593c08814', v_main_center, 'MAIN-SEED-0111', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 509.00, 0.00, 509.00,
        38.66, 38.66, 0.00, 77.32, 586.32, 0.00, 586.32,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '20a37cc5-2001-57d9-a301-c79eef3b49ba', '20a37cc5-2001-57d9-a301-c79eef3b49ba',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '69cb6907-42e5-5a40-8c2b-40b986b80f63', 'c23d4542-6939-5ecb-993f-e1128fb2fb2c', 'Service', 'Headset Servicing & Bearing Grease', '998729', 1, 399.00, 0.00, 399.00,
        18.00, 35.91, 35.91, 0.00, 470.82,
        NULL, '162ceb69-f8c4-5089-8808-0dcf2b9998a8', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0aabf2c1-239e-5027-a5fd-b9dbe31b8670', 'c23d4542-6939-5ecb-993f-e1128fb2fb2c', 'Part', 'Stainless Brake Inner Cable', '8714', 1, 110.00, 0.00, 110.00,
        5.00, 2.75, 2.75, 0.00, 115.50,
        '016241b2-5c37-54f1-8573-28aa81d90b2a', NULL, '989ebb79-5944-5ba3-a61d-d0f97f465d83',
        '31f4dc9f-6240-5645-b094-48c8c5c1406c', 48.1500, 48.15,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '22774f25-bc15-5593-8888-17967f54cd15', 'c23d4542-6939-5ecb-993f-e1128fb2fb2c', '0aabf2c1-239e-5027-a5fd-b9dbe31b8670', '33d820a3-c62d-5753-b77f-cf52c24bb139', 1, 48.1500, 48.15, 'Known', '20a37cc5-2001-57d9-a301-c79eef3b49ba', '2026-12-19T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-19T18:15:00+05:30'::timestamptz
    WHERE Id = 'c23d4542-6939-5ecb-993f-e1128fb2fb2c' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '1c621e54-e309-503a-9376-9bf6e48e8c5c', 'c23d4542-6939-5ecb-993f-e1128fb2fb2c', 'Cash', 'TXN-MAIN-SEED-0111', 586.32, 'Completed', '2026-12-19T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '54dc3fc5-20a1-5e7a-98cc-21938d1033e5', '2026-12-19T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 586.32, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'c23d4542-6939-5ecb-993f-e1128fb2fb2c' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1a4471d4-809f-5b4d-a583-959431d14496', v_main_center, 'JE-INV-MAIN-SEED-0112', '2026-07-13'::date, 'InvoiceIssue', 'a30479af-ab3a-500a-9819-60032431a4db', 'Invoice MAIN-SEED-0112', 6222.52, 6222.52, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3c62036f-8ba2-5446-a87f-5bf7cb699e11', '1a4471d4-809f-5b4d-a583-959431d14496', 1, v_acc_ar, 4587.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('59f22d99-4942-54eb-a2b3-279c38a570e9', '1a4471d4-809f-5b4d-a583-959431d14496', 2, v_acc_svc_rev, 0.00, 1200.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('107fec38-7c44-5356-9164-ecaaddfd0d46', '1a4471d4-809f-5b4d-a583-959431d14496', 3, v_acc_part_rev, 0.00, 2700.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d310cb1c-4aa0-53ec-bf6a-73190f7471ee', '1a4471d4-809f-5b4d-a583-959431d14496', 4, v_acc_out_tax, 0.00, 687.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('754d60d0-2848-5ad0-a176-960b92d00ffe', '1a4471d4-809f-5b4d-a583-959431d14496', 5, v_acc_cogs, 1635.52, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a595c16a-7d85-59df-8641-ca7fb2987f11', '1a4471d4-809f-5b4d-a583-959431d14496', 6, v_acc_wip, 0.00, 1635.52, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b24f8bad-b39f-5b0f-9cee-24e96da5023c', v_main_center, 'JE-PAY-MAIN-SEED-0112', '2026-07-13'::date, 'CustomerPayment', 'e197f432-0fe6-5631-8569-ab5fbc4eadb3', 'Payment MAIN-SEED-0112', 4587.00, 4587.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4213e958-77b5-5a8f-bcf2-2a0903519c05', 'b24f8bad-b39f-5b0f-9cee-24e96da5023c', 1, v_acc_upi, 4587.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ba0af7d1-3a4c-5250-a815-cb33414f9a08', 'b24f8bad-b39f-5b0f-9cee-24e96da5023c', 2, v_acc_ar, 0.00, 4587.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'a30479af-ab3a-500a-9819-60032431a4db') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'a30479af-ab3a-500a-9819-60032431a4db', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', v_main_center, 'MAIN-SEED-0112', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3900.00, 0.00, 3900.00,
        343.50, 343.50, 0.00, 687.00, 4587.00, 0.00, 4587.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '1a4471d4-809f-5b4d-a583-959431d14496', '1a4471d4-809f-5b4d-a583-959431d14496',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T13:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '448d4373-317a-5748-9a5c-322b448f23e8', 'a30479af-ab3a-500a-9819-60032431a4db', 'Service', 'Front Suspension Lower Leg Service', '998729', 1, 950.00, 0.00, 950.00,
        18.00, 85.50, 85.50, 0.00, 1121.00,
        NULL, 'b0dbe750-93c1-534c-9d09-abc9dcc33338', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'dd663624-e325-5d03-b3fb-43c2eb32df5f', 'a30479af-ab3a-500a-9819-60032431a4db', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1db2a5af-ef06-5c58-981b-2bfd8b979c44', 'a30479af-ab3a-500a-9819-60032431a4db', 'Part', 'Compressionless Shift Housing (2m)', '8714', 1, 250.00, 0.00, 250.00,
        12.00, 15.00, 15.00, 0.00, 280.00,
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', NULL, '494357b7-0ca5-598f-ae80-a3380507c7d1',
        '02eb0585-f294-5b7b-a91b-598c657fcda8', 131.1360, 131.14,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '4f9c5034-e489-516d-99f9-c58fe5666751', 'a30479af-ab3a-500a-9819-60032431a4db', '1db2a5af-ef06-5c58-981b-2bfd8b979c44', '9c8a947d-ce6f-55d8-8b54-889a6a521046', 1, 131.1360, 131.14, 'Known', '1a4471d4-809f-5b4d-a583-959431d14496', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'eab5f792-cc17-5821-aa12-7b9aaed251d5', 'a30479af-ab3a-500a-9819-60032431a4db', 'Part', 'MTB Trail Tyre 29x2.25 Folding', '4011', 1, 2450.00, 0.00, 2450.00,
        18.00, 220.50, 220.50, 0.00, 2891.00,
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', NULL, '75b377c2-fe1a-5c4d-aa2a-2665eed59dae',
        '416b7904-e93c-5f6b-8061-8d4cb968748d', 1504.3750, 1504.38,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '0b5ab3d5-3f99-595c-abae-f977cd5fda69', 'a30479af-ab3a-500a-9819-60032431a4db', 'eab5f792-cc17-5821-aa12-7b9aaed251d5', 'fa4248e6-bbd5-5e43-b190-e48d2665dd75', 1, 1504.3750, 1504.38, 'Known', '1a4471d4-809f-5b4d-a583-959431d14496', '2026-07-13T13:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-07-13T13:15:00+05:30'::timestamptz
    WHERE Id = 'a30479af-ab3a-500a-9819-60032431a4db' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'e197f432-0fe6-5631-8569-ab5fbc4eadb3', 'a30479af-ab3a-500a-9819-60032431a4db', 'UPI', 'TXN-MAIN-SEED-0112', 4587.00, 'Completed', '2026-07-13T13:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b24f8bad-b39f-5b0f-9cee-24e96da5023c', '2026-07-13T13:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4587.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'a30479af-ab3a-500a-9819-60032431a4db' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6f14db4b-898f-5aaf-b878-f42b09c196f5', v_main_center, 'JE-INV-MAIN-SEED-0113', '2026-09-15'::date, 'InvoiceIssue', '0e06d301-2748-51f5-8cd6-60c76b6820c9', 'Invoice MAIN-SEED-0113', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2fb10cf3-b681-5232-b0d9-944dd53ae113', '6f14db4b-898f-5aaf-b878-f42b09c196f5', 1, v_acc_ar, 1413.64, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50319127-3b21-56ab-a257-2076d0cb99cf', '6f14db4b-898f-5aaf-b878-f42b09c196f5', 2, v_acc_svc_rev, 0.00, 1198.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5c76a667-b3f4-5806-bbf5-73307f6e8d73', '6f14db4b-898f-5aaf-b878-f42b09c196f5', 3, v_acc_out_tax, 0.00, 215.64, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b23c45df-ac35-50d7-8ef3-077488f74fd1', v_main_center, 'JE-PAY-MAIN-SEED-0113', '2026-09-15'::date, 'CustomerPayment', 'd89eb56b-0966-5278-9079-644a890744c5', 'Payment MAIN-SEED-0113', 1413.64, 1413.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c7a559de-7e50-5a55-8117-8ab38adbf465', 'b23c45df-ac35-50d7-8ef3-077488f74fd1', 1, v_acc_cash, 1413.64, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('783abc65-65a2-506e-a60e-f8ca651d7174', 'b23c45df-ac35-50d7-8ef3-077488f74fd1', 2, v_acc_ar, 0.00, 1413.64, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0e06d301-2748-51f5-8cd6-60c76b6820c9') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0e06d301-2748-51f5-8cd6-60c76b6820c9', '0720f436-a4df-5641-9865-19eb6c9261a0', v_main_center, 'MAIN-SEED-0113', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1198.00, 0.00, 1198.00,
        107.82, 107.82, 0.00, 215.64, 1413.64, 0.00, 1413.64,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '6f14db4b-898f-5aaf-b878-f42b09c196f5', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '1be56530-6c65-5a49-87a1-944847fa1057', '0e06d301-2748-51f5-8cd6-60c76b6820c9', 'Service', 'New Bicycle Assembly & Pre-Delivery', '998729', 1, 899.00, 0.00, 899.00,
        18.00, 80.91, 80.91, 0.00, 1060.82,
        NULL, '27a1cbb9-cf3d-5565-a19a-f75d7386e186', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '3b925783-104c-5cf4-8e52-0fcffda27bb3', '0e06d301-2748-51f5-8cd6-60c76b6820c9', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-15T15:15:00+05:30'::timestamptz
    WHERE Id = '0e06d301-2748-51f5-8cd6-60c76b6820c9' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd89eb56b-0966-5278-9079-644a890744c5', '0e06d301-2748-51f5-8cd6-60c76b6820c9', 'Cash', 'TXN-MAIN-SEED-0113', 1413.64, 'Completed', '2026-09-15T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b23c45df-ac35-50d7-8ef3-077488f74fd1', '2026-09-15T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1413.64, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0e06d301-2748-51f5-8cd6-60c76b6820c9' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f345685f-2147-5862-b87f-69699d586df3', v_main_center, 'JE-INV-MAIN-SEED-0114', '2026-10-17'::date, 'InvoiceIssue', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'Invoice MAIN-SEED-0114', 11407.77, 11407.77, 'Posted', '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57eb3f2a-30c4-520f-8164-47eaed24846d', 'f345685f-2147-5862-b87f-69699d586df3', 1, v_acc_ar, 8310.62, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a068b4e2-b406-52cd-a298-321d33a315f4', 'f345685f-2147-5862-b87f-69699d586df3', 2, v_acc_svc_rev, 0.00, 2449.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('94c2332d-7a45-5620-bdc2-acec82c774a2', 'f345685f-2147-5862-b87f-69699d586df3', 3, v_acc_part_rev, 0.00, 4840.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('12be268e-a4a6-5ab7-ad71-99a3559c91c4', 'f345685f-2147-5862-b87f-69699d586df3', 4, v_acc_out_tax, 0.00, 1021.62, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f196408d-2fb2-5bb0-a8ea-04c5e893c94b', 'f345685f-2147-5862-b87f-69699d586df3', 5, v_acc_cogs, 3097.15, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4b7eb45-1c20-5de2-ad89-b3316a3f0d26', 'f345685f-2147-5862-b87f-69699d586df3', 6, v_acc_wip, 0.00, 3097.15, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1a48f069-3068-598a-9535-297b7a1e0c5c', v_main_center, 'JE-PAY-MAIN-SEED-0114', '2026-10-17'::date, 'CustomerPayment', 'f09ab976-bfea-5020-8ede-9c9bb6601b1e', 'Payment MAIN-SEED-0114', 8310.62, 8310.62, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('962aece2-d5d1-54e4-81a1-3e1d71e58e89', '1a48f069-3068-598a-9535-297b7a1e0c5c', 1, v_acc_upi, 8310.62, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ab66941b-9e08-5ee9-89fa-29bed9ee4021', '1a48f069-3068-598a-9535-297b7a1e0c5c', 2, v_acc_ar, 0.00, 8310.62, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', v_main_center, 'MAIN-SEED-0114', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 7339.00, 50.00, 7289.00,
        510.81, 510.81, 0.00, 1021.62, 8310.62, 0.00, 8310.62,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'f345685f-2147-5862-b87f-69699d586df3', 'f345685f-2147-5862-b87f-69699d586df3',
        FALSE, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', '2026-10-17T16:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0114',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'fab4a8b0-05bf-5629-a455-2f16646c9f60', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'Service', 'Custom Frame-Up Build', '998729', 1, 2499.00, 50.00, 2449.00,
        18.00, 220.41, 220.41, 0.00, 2889.82,
        NULL, '1f55c815-a1d9-5132-8305-64ba190ab9a1', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b6acce6a-686e-5484-a4ca-1d0383b5b860', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'Part', '10-Speed Clutch Rear Derailleur', '8714', 1, 3450.00, 0.00, 3450.00,
        12.00, 207.00, 207.00, 0.00, 3864.00,
        'f4228fcf-45a3-5647-8e45-074218689bd7', NULL, 'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c',
        'ef88f203-74de-5b24-bb9c-b171c7513a25', 2178.7500, 2178.75,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '878946d1-2a89-5260-a2f6-6e4760e7d242', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'b6acce6a-686e-5484-a4ca-1d0383b5b860', '94fb8380-4376-5065-bdfd-f5e60a2a6585', 1, 2178.7500, 2178.75, 'Known', 'f345685f-2147-5862-b87f-69699d586df3', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cd66bc31-c0cb-5002-871e-07dca4b6bddd', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'Part', 'Hollowtech II Threaded Bottom Bracket', '8714', 1, 1390.00, 0.00, 1390.00,
        12.00, 83.40, 83.40, 0.00, 1556.80,
        'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', NULL, '168dd26f-b3e5-516a-a87a-aaab9c88cfbc',
        '3de96638-61fa-5ceb-b832-2874fa985c66', 918.4000, 918.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '434d2c90-be91-5f7a-a463-3495ce78ce56', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'cd66bc31-c0cb-5002-871e-07dca4b6bddd', '1fe286be-e529-57be-888b-8f529bbf6e21', 1, 918.4000, 918.40, 'Known', 'f345685f-2147-5862-b87f-69699d586df3', '2026-10-17T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-17T16:15:00+05:30'::timestamptz
    WHERE Id = 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'f09ab976-bfea-5020-8ede-9c9bb6601b1e', 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408', 'UPI', 'TXN-MAIN-SEED-0114', 8310.62, 'Completed', '2026-10-17T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '1a48f069-3068-598a-9535-297b7a1e0c5c', '2026-10-17T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 8310.62, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'd7180f2c-ad8a-57a5-973b-fbcf9aad7408' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('791b2dc2-34f9-55a5-8f13-01b2f2f4552a', v_main_center, 'JE-INV-MAIN-SEED-0115', '2026-11-18'::date, 'InvoiceIssue', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'Invoice MAIN-SEED-0115', 2071.24, 2071.24, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe2a3fde-f330-544e-a89d-b024efb5f495', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 1, v_acc_ar, 1791.24, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('530e43ae-e116-5311-9898-6400ed94bf5b', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 2, v_acc_svc_rev, 0.00, 998.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a536073f-f2d9-58da-ae21-cce4c1c3c75e', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 3, v_acc_part_rev, 0.00, 520.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('094b4184-3563-53e3-8035-b5b5e3b18cd0', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 4, v_acc_out_tax, 0.00, 273.24, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b0929af9-be70-5ae7-9355-c6c2e8353c68', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 5, v_acc_cogs, 280.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cc387edd-3a0d-52b7-86c9-85de37618ead', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', 6, v_acc_wip, 0.00, 280.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4dbaaade-f540-5cfd-bdde-23648bbaccc0', v_main_center, 'JE-PAY-MAIN-SEED-0115', '2026-11-18'::date, 'CustomerPayment', '6e4ff59a-cda2-5e0b-b604-73c7c1fb9cab', 'Payment MAIN-SEED-0115', 1791.24, 1791.24, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e22e01af-4f89-5462-9418-b2b1e278866d', '4dbaaade-f540-5cfd-bdde-23648bbaccc0', 1, v_acc_cash, 1791.24, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('09e9fb84-fe41-5295-befd-99d780c5fbb9', '4dbaaade-f540-5cfd-bdde-23648bbaccc0', 2, v_acc_ar, 0.00, 1791.24, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '0ee0308a-a35e-5e89-94f5-dc50b6abc79a') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'ce266a12-feb5-5f3b-b76e-50147570451b', v_main_center, 'MAIN-SEED-0115', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1518.00, 0.00, 1518.00,
        136.62, 136.62, 0.00, 273.24, 1791.24, 0.00, 1791.24,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'b14750f2-b728-557b-9d6d-c234349e8267', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'Service', 'Pre-Ride Safety Inspection', '998729', 1, 199.00, 0.00, 199.00,
        18.00, 17.91, 17.91, 0.00, 234.82,
        NULL, '9939a502-7d3a-59ac-9201-29c13d2e58c7', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'cba13176-c107-53a0-bcfb-b32e21cfcc4a', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'Service', 'Travel Bike Box Packing', '998729', 1, 799.00, 0.00, 799.00,
        18.00, 71.91, 71.91, 0.00, 942.82,
        NULL, '3e211f14-7808-51b6-b132-4542cb63976b', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '29895ab2-935d-5d06-8ad4-49542e5f9a4c', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'Part', 'Integrated Headset Bearing 41.8mm', '8482', 1, 520.00, 0.00, 520.00,
        18.00, 46.80, 46.80, 0.00, 613.60,
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', NULL, 'fbc05b07-26a5-57f9-985d-187173fd8591',
        '516b12c3-4a83-55d6-a66c-d06148ddf7c4', 280.0000, 280.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'd3a62b65-d686-5b89-a3c3-83a2a6ea4464', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', '29895ab2-935d-5d06-8ad4-49542e5f9a4c', 'f94395f0-ba9f-5fa7-8be3-b8f091af6699', 1, 280.0000, 280.00, 'Known', '791b2dc2-34f9-55a5-8f13-01b2f2f4552a', '2026-11-18T17:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-18T17:15:00+05:30'::timestamptz
    WHERE Id = '0ee0308a-a35e-5e89-94f5-dc50b6abc79a' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '6e4ff59a-cda2-5e0b-b604-73c7c1fb9cab', '0ee0308a-a35e-5e89-94f5-dc50b6abc79a', 'Cash', 'TXN-MAIN-SEED-0115', 1791.24, 'Completed', '2026-11-18T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '4dbaaade-f540-5cfd-bdde-23648bbaccc0', '2026-11-18T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1791.24, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '0ee0308a-a35e-5e89-94f5-dc50b6abc79a' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('66251298-b90e-5cd1-87ab-c8bf7ddcc031', v_main_center, 'JE-INV-MAIN-SEED-0116', '2026-12-20'::date, 'InvoiceIssue', 'e6672f78-3664-53ab-9023-dfc7e9babe72', 'Invoice MAIN-SEED-0116', 2297.00, 2297.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48ad8c94-f021-5fb7-b6bd-d8bc07686cbf', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 1, v_acc_ar, 1837.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e2e4955b-e828-5572-88ad-c36a77459530', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 2, v_acc_svc_rev, 0.00, 750.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9160fc49-3efe-579d-a438-b17fc6073eac', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 3, v_acc_part_rev, 0.00, 850.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d43f2228-023f-53c0-9738-ef008c367435', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 4, v_acc_out_tax, 0.00, 237.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cc324a21-2707-5e76-849f-161f78982a8d', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 5, v_acc_cogs, 460.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b85a2dd0-cda4-57bf-9fff-c6bcca6b8384', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', 6, v_acc_wip, 0.00, 460.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('576990d8-9280-5070-b3d0-5af99437a7ba', v_main_center, 'JE-PAY-MAIN-SEED-0116', '2026-12-20'::date, 'CustomerPayment', 'd1cc7a74-24b0-5955-96fd-2d08f5fd3632', 'Payment MAIN-SEED-0116', 1837.00, 1837.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b3d5bbb-c042-5e23-b4c0-c0858c238a4c', '576990d8-9280-5070-b3d0-5af99437a7ba', 1, v_acc_upi, 1837.00, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56a5bfb7-bc2b-52bf-9dee-473a4e23b8ca', '576990d8-9280-5070-b3d0-5af99437a7ba', 2, v_acc_ar, 0.00, 1837.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'e6672f78-3664-53ab-9023-dfc7e9babe72') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'e6672f78-3664-53ab-9023-dfc7e9babe72', '899ce611-aa0e-50a5-ba8b-986d5a023427', v_main_center, 'MAIN-SEED-0116', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1600.00, 0.00, 1600.00,
        118.50, 118.50, 0.00, 237.00, 1837.00, 0.00, 1837.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '66251298-b90e-5cd1-87ab-c8bf7ddcc031', '66251298-b90e-5cd1-87ab-c8bf7ddcc031',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T18:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'eaafdbe4-7369-59d9-af3d-7e6156d4b68e', 'e6672f78-3664-53ab-9023-dfc7e9babe72', 'Service', 'Basic Rider Fitting & Ergonomics', '998729', 1, 750.00, 0.00, 750.00,
        18.00, 67.50, 67.50, 0.00, 885.00,
        NULL, '25cb1f1a-043c-5ac4-bd62-45b348e6f549', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '7b675ec0-9d21-5fd3-8594-e8b1876425b5', 'e6672f78-3664-53ab-9023-dfc7e9babe72', 'Part', 'Alloy Platform Flat Pedals (Pair)', '8714', 1, 850.00, 0.00, 850.00,
        12.00, 51.00, 51.00, 0.00, 952.00,
        '0e68cf8c-a92e-55d8-b988-bf59058edef2', NULL, '853577fc-429b-5ce8-9955-4ee4d1189c72',
        '19d8b196-f4d7-507e-aab8-ff16e3215283', 460.0000, 460.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '6e395391-06f2-5e08-970c-ed71dac21f61', 'e6672f78-3664-53ab-9023-dfc7e9babe72', '7b675ec0-9d21-5fd3-8594-e8b1876425b5', 'f4215b63-269d-53d0-8d76-5f257c91cc84', 1, 460.0000, 460.00, 'Known', '66251298-b90e-5cd1-87ab-c8bf7ddcc031', '2026-12-20T18:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-12-20T18:15:00+05:30'::timestamptz
    WHERE Id = 'e6672f78-3664-53ab-9023-dfc7e9babe72' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'd1cc7a74-24b0-5955-96fd-2d08f5fd3632', 'e6672f78-3664-53ab-9023-dfc7e9babe72', 'UPI', 'TXN-MAIN-SEED-0116', 1837.00, 'Completed', '2026-12-20T18:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '576990d8-9280-5070-b3d0-5af99437a7ba', '2026-12-20T18:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1837.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'e6672f78-3664-53ab-9023-dfc7e9babe72' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c7081a84-8b62-5068-b2de-76fd0099d9f9', v_main_center, 'JE-INV-MAIN-SEED-0117', '2026-08-15'::date, 'InvoiceIssue', '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'Invoice MAIN-SEED-0117', 1056.00, 1056.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e4e1b13a-2a7c-50c9-8d76-36522fc3394b', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 1, v_acc_ar, 826.00, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ee7429b5-38a9-5394-a97f-5e6ba048f1cd', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 2, v_acc_svc_rev, 0.00, 250.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ff61a328-79e7-5aee-b555-4cb5812bd298', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 3, v_acc_part_rev, 0.00, 450.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe88fec8-b1b5-5b85-9d55-9dc73a63d9d9', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 4, v_acc_out_tax, 0.00, 126.00, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6247d63e-b1b5-5a48-9d6b-1df023335806', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 5, v_acc_cogs, 230.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e791ca0-547b-5a34-be5c-34b6fd0831ed', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 6, v_acc_wip, 0.00, 230.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2c0caadf-067b-52d2-a83a-e36091f22a39', v_main_center, 'JE-PAY-MAIN-SEED-0117', '2026-08-15'::date, 'CustomerPayment', '51767e0c-36cf-552a-9278-b6c704c7a338', 'Payment MAIN-SEED-0117', 826.00, 826.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('94ac95bd-64b4-5f1b-81c2-1544c9ded84e', '2c0caadf-067b-52d2-a83a-e36091f22a39', 1, v_acc_cash, 826.00, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ec441da2-4509-5d5e-bcd9-35f87fde37e5', '2c0caadf-067b-52d2-a83a-e36091f22a39', 2, v_acc_ar, 0.00, 826.00, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '775f1b8e-c858-52bf-b9a6-48ac1951c6e8') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', v_main_center, 'MAIN-SEED-0117', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 700.00, 0.00, 700.00,
        63.00, 63.00, 0.00, 126.00, 826.00, 0.00, 826.00,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'c7081a84-8b62-5068-b2de-76fd0099d9f9', 'c7081a84-8b62-5068-b2de-76fd0099d9f9',
        FALSE, 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T14:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '320f1334-dc3e-5b93-be31-adb6d9a53d14', '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'Service', 'Handlebar Tape / Grip Replacement', '998729', 1, 250.00, 0.00, 250.00,
        18.00, 22.50, 22.50, 0.00, 295.00,
        NULL, '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'a28f95ad-0641-59a7-b09e-534bd2c6a4da', '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'Part', 'Wet Weather Ceramic Chain Lube 120ml', '2710', 1, 450.00, 0.00, 450.00,
        18.00, 40.50, 40.50, 0.00, 531.00,
        '95293448-aa67-53bc-9d84-6bb4a162197d', NULL, '3999b704-2215-5769-ac7b-8fdede7bb383',
        'd000d3e1-8d60-514a-9656-cadf151c0a94', 230.0000, 230.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'bcf68f6d-ec19-540e-8e7a-6ee1d20c557a', '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'a28f95ad-0641-59a7-b09e-534bd2c6a4da', '4b77563d-66af-5b52-8fe2-2f81a3ca7c12', 1, 230.0000, 230.00, 'Known', 'c7081a84-8b62-5068-b2de-76fd0099d9f9', '2026-08-15T14:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-08-15T14:15:00+05:30'::timestamptz
    WHERE Id = '775f1b8e-c858-52bf-b9a6-48ac1951c6e8' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '51767e0c-36cf-552a-9278-b6c704c7a338', '775f1b8e-c858-52bf-b9a6-48ac1951c6e8', 'Cash', 'TXN-MAIN-SEED-0117', 826.00, 'Completed', '2026-08-15T14:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '2c0caadf-067b-52d2-a83a-e36091f22a39', '2026-08-15T14:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 826.00, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '775f1b8e-c858-52bf-b9a6-48ac1951c6e8' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('47a8681f-a108-5b98-8dc4-cfd4c0946273', v_main_center, 'JE-INV-MAIN-SEED-0118', '2026-09-16'::date, 'InvoiceIssue', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'Invoice MAIN-SEED-0118', 1543.60, 1543.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6cec523-f5a2-5174-851b-ffb96754a8cc', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 1, v_acc_ar, 1203.60, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bf6e4176-e077-5e36-bd12-a5df82b2e0de', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 2, v_acc_svc_rev, 0.00, 400.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('811fa9bc-d709-59f8-b565-d1c077041968', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 3, v_acc_part_rev, 0.00, 620.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('867a6f95-0409-546a-ab63-67e2bf3ddc13', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 4, v_acc_out_tax, 0.00, 183.60, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('42b86d11-38c7-513e-bfb5-c20677a13191', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 5, v_acc_cogs, 340.00, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('80f7e99d-faed-5dc0-951a-c624009abe15', '47a8681f-a108-5b98-8dc4-cfd4c0946273', 6, v_acc_wip, 0.00, 340.00, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b904e8f1-1f02-5559-a961-f6bdd81a7ac2', v_main_center, 'JE-PAY-MAIN-SEED-0118', '2026-09-16'::date, 'CustomerPayment', 'dbbdeeb2-0fad-55aa-b2f3-824c0cbf9750', 'Payment MAIN-SEED-0118', 1203.60, 1203.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4315a1b1-ae2b-55a5-9658-2e8ce3097323', 'b904e8f1-1f02-5559-a961-f6bdd81a7ac2', 1, v_acc_upi, 1203.60, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('06686deb-bcf9-55b3-985c-acfb1fac41b2', 'b904e8f1-1f02-5559-a961-f6bdd81a7ac2', 2, v_acc_ar, 0.00, 1203.60, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '44b4cecf-009b-5f62-bfdb-05bd59642abd') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '44b4cecf-009b-5f62-bfdb-05bd59642abd', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', v_main_center, 'MAIN-SEED-0118', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 1020.00, 0.00, 1020.00,
        91.80, 91.80, 0.00, 183.60, 1203.60, 0.00, 1203.60,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '47a8681f-a108-5b98-8dc4-cfd4c0946273', '47a8681f-a108-5b98-8dc4-cfd4c0946273',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T15:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '0fa6965c-b826-5613-80c3-67165b38007a', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'Service', 'Pedal & Cleat Servicing', '998729', 1, 220.00, 0.00, 220.00,
        18.00, 19.80, 19.80, 0.00, 259.60,
        NULL, '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2f610018-ec92-5b79-a5df-dff528a575c5', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'Service', 'Brake Pad Replacement (Pair)', '998729', 1, 180.00, 0.00, 180.00,
        18.00, 16.20, 16.20, 0.00, 212.40,
        NULL, 'c8ff13c6-5125-5cf8-b00b-a344cb276391', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'e1bf0e52-484e-54cb-a055-b2d786b3a0e4', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'Part', 'Tubeless Tyre Sealant 250ml', '3824', 1, 620.00, 0.00, 620.00,
        18.00, 55.80, 55.80, 0.00, 731.60,
        '282a52e2-2d32-5886-bd83-06cb00cb701d', NULL, 'e227b07b-1f8d-530c-8063-cb74f2ce2ee9',
        '2792a965-07d4-5e53-92e0-01709387acf8', 340.0000, 340.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        'a2b6ecd0-0b5f-5a7f-9bf5-5a9fc672228f', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'e1bf0e52-484e-54cb-a055-b2d786b3a0e4', 'b5dc0130-d3db-56f9-b2b0-5c6cdc012ea3', 1, 340.0000, 340.00, 'Known', '47a8681f-a108-5b98-8dc4-cfd4c0946273', '2026-09-16T15:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-09-16T15:15:00+05:30'::timestamptz
    WHERE Id = '44b4cecf-009b-5f62-bfdb-05bd59642abd' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        'dbbdeeb2-0fad-55aa-b2f3-824c0cbf9750', '44b4cecf-009b-5f62-bfdb-05bd59642abd', 'UPI', 'TXN-MAIN-SEED-0118', 1203.60, 'Completed', '2026-09-16T15:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, 'b904e8f1-1f02-5559-a961-f6bdd81a7ac2', '2026-09-16T15:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1203.60, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '44b4cecf-009b-5f62-bfdb-05bd59642abd' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b4b1e163-e3fb-55d5-9c02-abc7bb90769b', v_main_center, 'JE-INV-MAIN-SEED-0119', '2026-10-18'::date, 'InvoiceIssue', '449d901a-de61-5752-bb77-9bb4dcb01577', 'Invoice MAIN-SEED-0119', 6195.22, 6195.22, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('404eab21-2075-5385-a1d5-22c7fe7ecb56', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 1, v_acc_ar, 4104.82, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9d76fefa-6229-5aa6-9b69-e154eaf94dc1', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 2, v_acc_svc_rev, 0.00, 299.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d05170c3-829d-5596-a3f1-410a3f6d2065', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 3, v_acc_part_rev, 0.00, 3350.00, 'Parts Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4d8ea788-5868-57a4-b3e6-0ab37ee6c95d', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 4, v_acc_out_tax, 0.00, 455.82, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('065087e3-4909-5980-a201-277abe84bca2', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 5, v_acc_cogs, 2090.40, 0.00, 'COGS') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a6e5a88-6922-5393-b7a2-5b2cc3363dfd', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 6, v_acc_wip, 0.00, 2090.40, 'Clear WIP 1250') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1a52cd28-7e05-5443-a673-da1124905dcf', v_main_center, 'JE-PAY-MAIN-SEED-0119', '2026-10-18'::date, 'CustomerPayment', '33c4a677-444c-5677-ba94-ea8c726754a6', 'Payment MAIN-SEED-0119', 4104.82, 4104.82, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('387d5657-6323-5b13-822d-374cceca8b4b', '1a52cd28-7e05-5443-a673-da1124905dcf', 1, v_acc_cash, 4104.82, 0.00, 'Payment received via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('63fcb8b6-c9ea-528c-8417-e30e926329eb', '1a52cd28-7e05-5443-a673-da1124905dcf', 2, v_acc_ar, 0.00, 4104.82, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = '449d901a-de61-5752-bb77-9bb4dcb01577') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        '449d901a-de61-5752-bb77-9bb4dcb01577', 'a244737e-7281-5194-80fc-81026aca046c', v_main_center, 'MAIN-SEED-0119', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 3649.00, 0.00, 3649.00,
        227.91, 227.91, 0.00, 455.82, 4104.82, 0.00, 4104.82,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b',
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T16:15:00+05:30'::timestamptz, NULL, NULL, NULL,
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2ed8d0a4-36f4-589f-a7fc-add31a2ad9ff', '449d901a-de61-5752-bb77-9bb4dcb01577', 'Service', 'Premium Foam Wash & Wax', '998729', 1, 299.00, 0.00, 299.00,
        18.00, 26.91, 26.91, 0.00, 352.82,
        NULL, 'c4831d53-269d-590e-9adf-94029a1022f6', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '2025c7c4-7b88-5c65-a08d-326e534351ec', '449d901a-de61-5752-bb77-9bb4dcb01577', 'Part', '10-Speed Bicycle Chain with Master Link', '8714', 1, 1250.00, 0.00, 1250.00,
        12.00, 75.00, 75.00, 0.00, 1400.00,
        'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', NULL, 'f4f627b2-1ea7-5761-878c-c176a2706f78',
        '5db0cfaf-2c9f-50ab-be84-2795f29124da', 790.4000, 790.40,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '92ac6749-a9ce-5b73-bd40-ac56ed64ccda', '449d901a-de61-5752-bb77-9bb4dcb01577', '2025c7c4-7b88-5c65-a08d-326e534351ec', '46b304be-c120-53e5-b322-e612b5a7d3e2', 1, 790.4000, 790.40, 'Known', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        '869a87c0-0680-5885-90f7-7ecf688d7e01', '449d901a-de61-5752-bb77-9bb4dcb01577', 'Part', '10-Speed Cassette 11-36T', '8714', 1, 2100.00, 0.00, 2100.00,
        12.00, 126.00, 126.00, 0.00, 2352.00,
        'b3659d0b-168c-5c87-89df-b08d66e7df76', NULL, '1a5d29e4-e9a4-5003-bfe2-e8729666d996',
        'c65ef87e-694c-55fb-8762-3f4b83021802', 1300.0000, 1300.00,
        'Known', 0
    );
    INSERT INTO public.InvoiceItemConsumptionLinks (
        Id, InvoiceId, InvoiceItemId, TicketPartUsageEventId, MatchedQuantity, UnitCostSnapshot, MatchedCostAmount, CostValuationStatus, CogsJournalEntryId, RecognizedAt
    ) VALUES (
        '3ece9a4a-9f27-54fc-b22f-2b92aab1bf92', '449d901a-de61-5752-bb77-9bb4dcb01577', '869a87c0-0680-5885-90f7-7ecf688d7e01', '4c936c6a-ac94-53bf-951d-f7eacbf22a60', 1, 1300.0000, 1300.00, 'Known', 'b4b1e163-e3fb-55d5-9c02-abc7bb90769b', '2026-10-18T16:15:00+05:30'::timestamptz
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-10-18T16:15:00+05:30'::timestamptz
    WHERE Id = '449d901a-de61-5752-bb77-9bb4dcb01577' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '33c4a677-444c-5677-ba94-ea8c726754a6', '449d901a-de61-5752-bb77-9bb4dcb01577', 'Cash', 'TXN-MAIN-SEED-0119', 4104.82, 'Completed', '2026-10-18T16:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '1a52cd28-7e05-5443-a673-da1124905dcf', '2026-10-18T16:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 4104.82, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = '449d901a-de61-5752-bb77-9bb4dcb01577' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7d9da690-66f5-5aa9-a5e8-64c321246b71', v_main_center, 'JE-INV-MAIN-SEED-0120', '2026-11-19'::date, 'InvoiceIssue', 'fff155a5-bdd7-50d4-ae03-421c775ca153', 'Invoice MAIN-SEED-0120', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('27ecd2ed-1c26-5edd-8a68-9c94941540d5', '7d9da690-66f5-5aa9-a5e8-64c321246b71', 1, v_acc_ar, 1038.40, 0.00, 'Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('224c4a81-8a23-5ad5-8bc8-8859988d8d08', '7d9da690-66f5-5aa9-a5e8-64c321246b71', 2, v_acc_svc_rev, 0.00, 880.00, 'Service Revenue') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('80734c79-8ef0-51b5-ac07-b9917c15ebbb', '7d9da690-66f5-5aa9-a5e8-64c321246b71', 3, v_acc_out_tax, 0.00, 158.40, 'Output GST') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('60fd0dbd-3a1c-521d-bdc4-4e711a57c18d', v_main_center, 'JE-PAY-MAIN-SEED-0120', '2026-11-19'::date, 'CustomerPayment', '1dc91a3f-3005-54c3-bb6e-437b14665a5f', 'Payment MAIN-SEED-0120', 1038.40, 1038.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9b48971a-1a29-5c76-9184-0a28138dad59', '60fd0dbd-3a1c-521d-bdc4-4e711a57c18d', 1, v_acc_upi, 1038.40, 0.00, 'Payment received via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('06aef30f-e753-5483-a79b-a7e48bef35a2', '60fd0dbd-3a1c-521d-bdc4-4e711a57c18d', 2, v_acc_ar, 0.00, 1038.40, 'Settle Customer Receivable') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Invoices WHERE Id = 'fff155a5-bdd7-50d4-ae03-421c775ca153') THEN
    INSERT INTO public.Invoices (
        Id, TicketId, ServiceCenterId, InvoiceNumber, CustomerName, CustomerPhone, CustomerEmail, CustomerAddress,
        ServiceCenterName, ServiceCenterAddress, ServiceCenterPhone, SubTotal, DiscountAmount, TaxableAmount,
        CgstAmount, SgstAmount, IgstAmount, TotalTaxAmount, GrandTotal, PaidAmount, DueAmount,
        InvoiceStatus, PaymentStatus, IsLocked, IssuedAt, TaxMode, AdvanceAppliedAmount, JournalEntryId, CogsJournalEntryId,
        HasUnknownCost, CreatedBy, CreatedAt, DiscountApprovedByUserId, DiscountApprovedAt, DiscountApprovedSnapshotHash,
        StockHandlingMode, HasPendingPartConsumption, HasReconciliationConflict
    ) VALUES (
        'fff155a5-bdd7-50d4-ae03-421c775ca153', '0718efb6-b14a-520e-8c2c-2c062f08b0b1', v_main_center, 'MAIN-SEED-0120', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028',
        'Freewheel Central Workshop', 'Chennai, Tamil Nadu', '+919000000001', 930.00, 50.00, 880.00,
        79.20, 79.20, 0.00, 158.40, 1038.40, 0.00, 1038.40,
        'Draft', 'Unpaid', FALSE, NULL, 'Exclusive', 0.00, '7d9da690-66f5-5aa9-a5e8-64c321246b71', NULL,
        FALSE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:15:00+05:30'::timestamptz, 'sha256-seed-MAIN-SEED-0120',
        'TicketConsumption', FALSE, FALSE
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'c9e0adbc-25ef-557b-9335-7a369c6bc558', 'fff155a5-bdd7-50d4-ae03-421c775ca153', 'Service', 'E-Bike Firmware & Sensor Check', '998729', 1, 650.00, 50.00, 600.00,
        18.00, 54.00, 54.00, 0.00, 708.00,
        NULL, 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    INSERT INTO public.InvoiceItems (
        Id, InvoiceId, ItemType, Description, HsnSacCode, Quantity, UnitPrice, DiscountAmount, TaxableValue,
        GstRate, CgstAmount, SgstAmount, IgstAmount, TotalAmount, ProductId, ServiceId, TicketPartId,
        InventoryTransactionId, UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, PendingConsumptionQuantity
    ) VALUES (
        'f0c1e638-1335-5bab-af48-37a6782ca00d', 'fff155a5-bdd7-50d4-ae03-421c775ca153', 'Service', 'Brake Cable & Housing Replacement', '998729', 1, 280.00, 0.00, 280.00,
        18.00, 25.20, 25.20, 0.00, 330.40,
        NULL, 'f5a22df8-fb82-5287-9466-2e5594459d57', NULL,
        NULL, NULL, NULL,
        NULL, 0
    );
    UPDATE public.Invoices
    SET InvoiceStatus = 'Issued', IssuedAt = '2026-11-19T17:15:00+05:30'::timestamptz
    WHERE Id = 'fff155a5-bdd7-50d4-ae03-421c775ca153' AND InvoiceStatus = 'Draft';

    INSERT INTO public.Payments (
        Id, InvoiceId, PaymentMethod, TransactionReference, Amount, PaymentStatus, PaidAt, RecordedByUserId, ServiceCenterId, JournalEntryId, CreatedAt
    ) VALUES (
        '1dc91a3f-3005-54c3-bb6e-437b14665a5f', 'fff155a5-bdd7-50d4-ae03-421c775ca153', 'UPI', 'TXN-MAIN-SEED-0120', 1038.40, 'Completed', '2026-11-19T17:15:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, '60fd0dbd-3a1c-521d-bdc4-4e711a57c18d', '2026-11-19T17:15:00+05:30'::timestamptz
    );

    UPDATE public.Invoices
    SET InvoiceStatus = 'Paid', PaymentStatus = 'Paid', PaidAmount = 1038.40, DueAmount = 0.00, IsLocked = TRUE
    WHERE Id = 'fff155a5-bdd7-50d4-ae03-421c775ca153' AND InvoiceStatus = 'Issued';
    END IF;

    INSERT INTO public.ServiceCenterInvoiceSequences (ServiceCenterId, LastNumber, UpdatedAt)
    VALUES (v_main_center, 120, NOW())
    ON CONFLICT (ServiceCenterId) DO UPDATE SET LastNumber = GREATEST(ServiceCenterInvoiceSequences.LastNumber, EXCLUDED.LastNumber), UpdatedAt = NOW();
END $$;
COMMIT;
