-- =============================================================================
-- 08-suppliers-and-purchases.sql: 8 Suppliers, 35 Posted Purchases, Items, Payments & Journals
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
    v_acc_cash UUID;
    v_acc_upi UUID;
    v_acc_inv UUID;
    v_acc_itc UUID;
    v_acc_prov_tax UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';
    SELECT Id INTO STRICT v_acc_cash FROM public.Accounts WHERE Code = '1100';
    SELECT Id INTO STRICT v_acc_upi FROM public.Accounts WHERE Code = '1110';
    SELECT Id INTO STRICT v_acc_inv FROM public.Accounts WHERE Code = '1200';
    SELECT Id INTO STRICT v_acc_itc FROM public.Accounts WHERE Code = '1300';
    SELECT Id INTO STRICT v_acc_prov_tax FROM public.Accounts WHERE Code = '1310';

    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('5a0e8dc8-7e42-5619-b328-56809019e689', 'Madras Cycle Spares Distributors', '+919000030001', '112 Broadway, George Town, Chennai, TN 600001', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('04e5de36-606f-5439-8405-80b425461ce3', 'Kovai Shimano & Drivetrain Hub', '+919000030002', '48 Avinashi Road, Coimbatore, TN 641004', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'Deccan Tyre & Tube Agencies', '+919000030003', '77 Goods Shed Street, Madurai, TN 625001', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('b7c32a97-bdd0-52ef-93fd-2a3ba56f4d75', 'Apex Hydraulic & Bearing Co.', '+919000030004', '23 Guindy Industrial Estate, Chennai, TN 600032', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('b4248ba9-4806-543e-8104-5dfe600dbe54', 'South India Rim & Wheel Works', '+919000030005', '15 Omalur Main Road, Salem, TN 636009', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('fb507b0f-037c-5be3-9566-9204263749e0', 'VeloLube & Workshop Consumables', '+919000030006', '9 Ambattur Estate, Chennai, TN 600058', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('d87fc4e7-9f0f-5e34-9ea2-6538a3584586', 'Southern Precision Cables Pvt Ltd', '+919000030007', '64 Trichy Road, Thanjavur, TN 613001', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Suppliers (Id, Name, Phone, Address, IsActive, CreatedBy, CreatedAt)
    VALUES ('9f78e3bf-165d-5140-8305-bbf2c07ec180', 'Cauvery Cycle Accessories Wholesale', '+919000030008', '33 Salai Road, Tiruchirappalli, TN 620018', TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fbafd8d4-3310-525e-a2c5-3eb0b2741c67', v_main_center, 'JE-PUR-SEED-0001', '2026-06-27'::date, 'PurchasePost', 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', 'Purchase PUR-SEED-0001', 29944.80, 29944.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9a01ac4e-c6bd-512d-8a7c-0ccebbafd868', 'fbafd8d4-3310-525e-a2c5-3eb0b2741c67', 1, v_acc_inv, 26640.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c79c9187-7f72-5f74-bd9f-1256d9e97a19', 'fbafd8d4-3310-525e-a2c5-3eb0b2741c67', 2, v_acc_itc, 3304.80, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a9ebebdf-c63e-5984-ace0-5c534e0bd2c9', 'fbafd8d4-3310-525e-a2c5-3eb0b2741c67', 3, v_acc_cash, 0.00, 29944.80, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'fd224827-e4e2-53fb-8d82-cd43a8a263cc') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'fd224827-e4e2-53fb-8d82-cd43a8a263cc', v_main_center, '5a0e8dc8-7e42-5619-b328-56809019e689', 'PUR-SEED-0001', 'BILL-SEED-1', '2026-06-27'::date, 'Draft', 'Eligible',
        26640.00, 3304.80, 3304.80, 0.00, 29944.80,
        NULL, 0.00, NULL, NULL, 'fbafd8d4-3310-525e-a2c5-3eb0b2741c67', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '96ab238e-ab91-533e-8546-f96d970a9319', 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', '11-Speed Bicycle Chain (Shimano HG601)', 'FF-CHN-11S', '8714',
        18, 'Exclusive', 980.00, 12.00, 17640.00, 2116.80, 19756.80, 17640.00, 980.0000, '2026-06-27T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '0e25616a-446d-502b-bd46-26360fc14b13', 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 'FF-TUB-GRV', '4013',
        10, 'Exclusive', 180.00, 18.00, 1800.00, 324.00, 2124.00, 1800.00, 180.0000, '2026-06-27T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'dd9d5d04-640a-52d1-bccf-602ae8cb83e7', 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', '180mm Centerlock Brake Rotor', 'FF-ROT-180', '8714',
        10, 'Exclusive', 720.00, 12.00, 7200.00, 864.00, 8064.00, 7200.00, 720.0000, '2026-06-27T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 29944.80, PostedAt = '2026-06-27T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'fd224827-e4e2-53fb-8d82-cd43a8a263cc' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('784a15b3-823f-5d01-90e9-a63e30ef8808', 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', 'Cash', 29944.80, 'REF-PUR-SEED-0001', '2026-06-27T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('afe0e25e-e20c-5774-b976-980b17674777', v_main_center, 'JE-PUR-SEED-0002', '2026-07-01'::date, 'PurchasePost', '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', 'Purchase PUR-SEED-0002', 31605.60, 31605.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a6c14aca-6a28-5508-8a5a-6d1744275a26', 'afe0e25e-e20c-5774-b976-980b17674777', 1, v_acc_inv, 27480.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('33b28907-f536-5f69-92be-5092296563eb', 'afe0e25e-e20c-5774-b976-980b17674777', 2, v_acc_itc, 4125.60, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4776d58c-d380-5464-bec4-9bcf7f1bdf1e', 'afe0e25e-e20c-5774-b976-980b17674777', 3, v_acc_upi, 0.00, 31605.60, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', v_main_center, '04e5de36-606f-5439-8405-80b425461ce3', 'PUR-SEED-0002', 'BILL-SEED-2', '2026-07-01'::date, 'Draft', 'Eligible',
        27480.00, 4125.60, 4125.60, 0.00, 31605.60,
        NULL, 0.00, NULL, NULL, 'afe0e25e-e20c-5774-b976-980b17674777', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '34c3b957-33b9-57e1-92b3-a28d0e7a2f4f', '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 'FF-CHN-10S', '8714',
        18, 'Exclusive', 760.00, 12.00, 13680.00, 1641.60, 15321.60, 13680.00, 760.0000, '2026-07-01T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'd0f04bf5-9cd0-5de6-9fc7-0fefb0fb6270', '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 'FF-TYR-700', '4011',
        10, 'Exclusive', 1150.00, 18.00, 11500.00, 2070.00, 13570.00, 11500.00, 1150.0000, '2026-07-01T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '43d2e64f-c1ec-54f0-b718-1fd931c917ff', '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 'FF-LUB-WET', '2710',
        10, 'Exclusive', 230.00, 18.00, 2300.00, 414.00, 2714.00, 2300.00, 230.0000, '2026-07-01T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 31605.60, PostedAt = '2026-07-01T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('8a171888-1d5c-5699-9dce-9d512d03ef6d', '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', 'UPI', 31605.60, 'REF-PUR-SEED-0002', '2026-07-01T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('295ba0c8-de56-59ae-81a4-660c6509c2e2', v_main_center, 'JE-PUR-SEED-0003', '2026-07-05'::date, 'PurchasePost', 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', 'Purchase PUR-SEED-0003', 27032.40, 27032.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2394aedb-32a7-5ca8-8abe-abf63e0badc8', '295ba0c8-de56-59ae-81a4-660c6509c2e2', 1, v_acc_inv, 23220.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e4eabce1-e1fd-5422-8f40-1ce1e73424cc', '295ba0c8-de56-59ae-81a4-660c6509c2e2', 2, v_acc_itc, 3812.40, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bb56a7cb-8848-5ce9-8b3c-4957f54682e7', '295ba0c8-de56-59ae-81a4-660c6509c2e2', 3, v_acc_cash, 0.00, 27032.40, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', v_main_center, '8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'PUR-SEED-0003', 'BILL-SEED-3', '2026-07-05'::date, 'Draft', 'Eligible',
        23220.00, 3812.40, 3812.40, 0.00, 27032.40,
        NULL, 0.00, NULL, NULL, '295ba0c8-de56-59ae-81a4-660c6509c2e2', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '16d7986e-6210-5c3c-a7ae-ccfc1b298f10', 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', '61eb4d2c-0755-524a-9879-a43690432645', '8-Speed Bicycle Chain (KMC Z8)', 'FF-CHN-8S', '8714',
        18, 'Exclusive', 340.00, 12.00, 6120.00, 734.40, 6854.40, 6120.00, 340.0000, '2026-07-05T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '8242ca68-3d30-5028-b7d1-5d023534ef88', 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 'FF-TYR-29', '4011',
        10, 'Exclusive', 1450.00, 18.00, 14500.00, 2610.00, 17110.00, 14500.00, 1450.0000, '2026-07-05T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '4c4de658-2485-579a-a8ea-58ec01268196', 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', '40f6dc26-a83e-5119-8724-546e61894e95', 'Bio Drivetrain Degreaser 500ml', 'FF-DEG-BIO', '3402',
        10, 'Exclusive', 260.00, 18.00, 2600.00, 468.00, 3068.00, 2600.00, 260.0000, '2026-07-05T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 27032.40, PostedAt = '2026-07-05T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('f519cf43-a5aa-517d-9753-739d15b891e0', 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', 'Cash', 27032.40, 'REF-PUR-SEED-0003', '2026-07-05T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cb6ca3f2-b984-5f5c-bb2f-07d24b11e1f3', v_main_center, 'JE-PUR-SEED-0004', '2026-07-09'::date, 'PurchasePost', '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', 'Purchase PUR-SEED-0004', 16338.40, 16338.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9452c3e9-1cb0-5573-a83e-f0445c3902c0', 'cb6ca3f2-b984-5f5c-bb2f-07d24b11e1f3', 1, v_acc_inv, 16338.40, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97ffbdcb-6d97-5b27-abf8-2812da46bc4f', 'cb6ca3f2-b984-5f5c-bb2f-07d24b11e1f3', 2, v_acc_upi, 0.00, 16338.40, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '885f56a8-75d1-5b98-b4b3-2df7ab19b67e') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', v_main_center, 'b7c32a97-bdd0-52ef-93fd-2a3ba56f4d75', 'PUR-SEED-0004', 'BILL-SEED-4', '2026-07-09'::date, 'Draft', 'Unknown',
        14020.00, 2318.40, 0.00, 0.00, 16338.40,
        NULL, 0.00, NULL, NULL, 'cb6ca3f2-b984-5f5c-bb2f-07d24b11e1f3', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b528a6b9-2f9b-5694-b69a-2efd17226691', '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 'FF-CHN-SS', '8714',
        18, 'Exclusive', 190.00, 12.00, 3420.00, 410.40, 3830.40, 3830.40, 212.8000, '2026-07-09T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '6eecd608-874a-52d1-bb97-6020aa77f126', '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', '10baa4b3-114a-5446-9848-11c0276f3e55', 'MTB Tyre 27.5x2.20 Wire Bead', 'FF-TYR-275', '4011',
        10, 'Exclusive', 880.00, 18.00, 8800.00, 1584.00, 10384.00, 10384.00, 1038.4000, '2026-07-09T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'e7ba3cef-f7c5-5cb0-ae77-626be6a741ee', '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Waterproof Polyurea Bearing Grease 100g', 'FF-GRS-WP', '2710',
        10, 'Exclusive', 180.00, 18.00, 1800.00, 324.00, 2124.00, 2124.00, 212.4000, '2026-07-09T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 16338.40, PostedAt = '2026-07-09T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '885f56a8-75d1-5b98-b4b3-2df7ab19b67e' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('d32c8dd6-b51b-51e8-b2cc-94403c4585cd', '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', 'UPI', 16338.40, 'REF-PUR-SEED-0004', '2026-07-09T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5095240e-3f0e-55db-be9b-63123d095f49', v_main_center, 'JE-PUR-SEED-0005', '2026-07-13'::date, 'PurchasePost', 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', 'Purchase PUR-SEED-0005', 29284.80, 29284.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e8abba7-4b14-5b0e-becb-7c12f5a687b8', '5095240e-3f0e-55db-be9b-63123d095f49', 1, v_acc_inv, 25440.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c84be03f-691b-5242-a4a9-3ca8e8b0517e', '5095240e-3f0e-55db-be9b-63123d095f49', 2, v_acc_itc, 3844.80, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9bbc7ddd-d80e-5783-86ba-64df17850a52', '5095240e-3f0e-55db-be9b-63123d095f49', 3, v_acc_cash, 0.00, 29284.80, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'd1e2c130-d953-5e4f-9daa-122b1b8ad295') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'd1e2c130-d953-5e4f-9daa-122b1b8ad295', v_main_center, 'b4248ba9-4806-543e-8104-5dfe600dbe54', 'PUR-SEED-0005', 'BILL-SEED-5', '2026-07-13'::date, 'Draft', 'Eligible',
        25440.00, 3844.80, 3844.80, 0.00, 29284.80,
        NULL, 0.00, NULL, NULL, '5095240e-3f0e-55db-be9b-63123d095f49', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b2272611-a466-58be-b763-5aed520446e5', 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', 'a5ae0317-bd66-5fda-9789-ed92f18cff17', '8-Speed Cassette 11-32T', 'FF-CAS-8S', '8714',
        18, 'Exclusive', 680.00, 12.00, 12240.00, 1468.80, 13708.80, 12240.00, 680.0000, '2026-07-13T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '65ca28cc-81f0-58c6-aff8-41e16d83ee5a', 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 'FF-TYR-HYB', '4011',
        10, 'Exclusive', 980.00, 18.00, 9800.00, 1764.00, 11564.00, 9800.00, 980.0000, '2026-07-13T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '2aee8bb6-fc45-5d20-9b6f-5ce7fa8e09ac', 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 'FF-SLT-250', '3824',
        10, 'Exclusive', 340.00, 18.00, 3400.00, 612.00, 4012.00, 3400.00, 340.0000, '2026-07-13T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 29284.80, PostedAt = '2026-07-13T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'd1e2c130-d953-5e4f-9daa-122b1b8ad295' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('74df1a7d-aadf-5b7e-9e21-387b2455edde', 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', 'Cash', 29284.80, 'REF-PUR-SEED-0005', '2026-07-13T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2608a19a-dbff-57c6-8e9d-58b7ec4d4a8b', v_main_center, 'JE-PUR-SEED-0006', '2026-07-17'::date, 'PurchasePost', '132cfe54-1687-5665-8ca0-1b4204aaa27f', 'Purchase PUR-SEED-0006', 44626.40, 44626.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('00f03488-b26e-5130-a5c7-6ce7e39a6b7a', '2608a19a-dbff-57c6-8e9d-58b7ec4d4a8b', 1, v_acc_inv, 39320.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6deb435e-ef00-576b-93bd-b936f8b2dea7', '2608a19a-dbff-57c6-8e9d-58b7ec4d4a8b', 2, v_acc_itc, 5306.40, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a56afaea-b20b-5a7c-9817-e2248fe183bb', '2608a19a-dbff-57c6-8e9d-58b7ec4d4a8b', 3, v_acc_upi, 0.00, 44626.40, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '132cfe54-1687-5665-8ca0-1b4204aaa27f') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '132cfe54-1687-5665-8ca0-1b4204aaa27f', v_main_center, NULL, 'PUR-SEED-0006', 'BILL-SEED-6', '2026-07-17'::date, 'Draft', 'Eligible',
        39320.00, 5306.40, 5306.40, 0.00, 44626.40,
        NULL, 0.00, NULL, NULL, '2608a19a-dbff-57c6-8e9d-58b7ec4d4a8b', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '7c1d20d6-7fcf-53e9-8d14-86972ed07108', '132cfe54-1687-5665-8ca0-1b4204aaa27f', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 'FF-CAS-9S', '8714',
        18, 'Exclusive', 890.00, 12.00, 16020.00, 1922.40, 17942.40, 16020.00, 890.0000, '2026-07-17T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '8ea5889f-e1ea-5661-81ef-fd101c6da9e6', '132cfe54-1687-5665-8ca0-1b4204aaa27f', '746e1203-0c32-55f8-9582-5e3b9820f8b1', '9-Speed Rear Derailleur (Alivio)', 'FF-DER-R9', '8714',
        10, 'Exclusive', 1350.00, 12.00, 13500.00, 1620.00, 15120.00, 13500.00, 1350.0000, '2026-07-17T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '65535c1e-6a9b-57a2-8233-1a96e9ad7e6e', '132cfe54-1687-5665-8ca0-1b4204aaa27f', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 'FF-SLT-1L', '3824',
        10, 'Exclusive', 980.00, 18.00, 9800.00, 1764.00, 11564.00, 9800.00, 980.0000, '2026-07-17T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 44626.40, PostedAt = '2026-07-17T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '132cfe54-1687-5665-8ca0-1b4204aaa27f' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('73b22e90-49c9-5950-b066-7d38e925240a', '132cfe54-1687-5665-8ca0-1b4204aaa27f', 'UPI', 44626.40, 'REF-PUR-SEED-0006', '2026-07-17T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('538ab6ac-5d7f-5c4c-8002-16ede03a5f10', v_main_center, 'JE-PUR-SEED-0007', '2026-07-21'::date, 'PurchasePost', '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'Purchase PUR-SEED-0007', 49257.60, 49257.60, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('28510433-bf2a-59e8-b9bc-628d33de6650', '538ab6ac-5d7f-5c4c-8002-16ede03a5f10', 1, v_acc_inv, 43980.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('79e0fd3d-543e-50de-aba6-8f408f1ab129', '538ab6ac-5d7f-5c4c-8002-16ede03a5f10', 2, v_acc_itc, 5277.60, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7bb37a21-e80c-5054-b99a-23c370e64749', '538ab6ac-5d7f-5c4c-8002-16ede03a5f10', 3, v_acc_cash, 0.00, 49257.60, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', v_main_center, 'd87fc4e7-9f0f-5e34-9ea2-6538a3584586', 'PUR-SEED-0007', 'BILL-SEED-7', '2026-07-21'::date, 'Draft', 'Eligible',
        43980.00, 5277.60, 5277.60, 0.00, 49257.60,
        NULL, 0.00, NULL, NULL, '538ab6ac-5d7f-5c4c-8002-16ede03a5f10', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'e34c77a5-4ee7-50f3-baf9-a2930f0afdc6', '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 'FF-CAS-10S', '8714',
        18, 'Exclusive', 1250.00, 12.00, 22500.00, 2700.00, 25200.00, 22500.00, 1250.0000, '2026-07-21T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'aa8f5b2d-b9a7-5b57-a8d5-8ef7e0430cf1', '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 'FF-DER-R10', '8714',
        10, 'Exclusive', 2100.00, 12.00, 21000.00, 2520.00, 23520.00, 21000.00, 2100.0000, '2026-07-21T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '5b0847ec-508f-50bf-b4ec-31f0d4073cf5', '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'c97f4d13-18bc-5dfe-b2ee-731fc6242550', 'Stainless 14G J-Bend Spoke 292mm (Pack 10)', 'FF-SPK-292', '8714',
        3, 'Exclusive', 160.00, 12.00, 480.00, 57.60, 537.60, 480.00, 160.0000, '2026-07-21T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 49257.60, PostedAt = '2026-07-21T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('92d071e8-39b7-509b-a51d-c3867a286a08', '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'Cash', 49257.60, 'REF-PUR-SEED-0007', '2026-07-21T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bd6f9eb4-8588-57a7-9585-ac2a17116172', v_main_center, 'JE-PUR-SEED-0008', '2026-07-25'::date, 'PurchasePost', '128ed4e9-2d03-56d6-84a1-0f24f4925228', 'Purchase PUR-SEED-0008', 46776.80, 46776.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('88b1f9b1-a940-55d4-a2c5-8a5927c5b088', 'bd6f9eb4-8588-57a7-9585-ac2a17116172', 1, v_acc_inv, 46776.80, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0d34a742-0622-5bcc-9a6d-9292a189cc40', 'bd6f9eb4-8588-57a7-9585-ac2a17116172', 2, v_acc_upi, 0.00, 46776.80, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '128ed4e9-2d03-56d6-84a1-0f24f4925228') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '128ed4e9-2d03-56d6-84a1-0f24f4925228', v_main_center, '9f78e3bf-165d-5140-8305-bbf2c07ec180', 'PUR-SEED-0008', 'BILL-SEED-8', '2026-07-25'::date, 'Draft', 'Unknown',
        41765.00, 5011.80, 0.00, 0.00, 46776.80,
        NULL, 0.00, NULL, NULL, 'bd6f9eb4-8588-57a7-9585-ac2a17116172', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'd84f5022-b3aa-5a13-af99-c62400afe05b', '128ed4e9-2d03-56d6-84a1-0f24f4925228', '324e4106-e37f-57d1-9efb-3ec3dc184e78', '11-Speed Cassette 11-42T', 'FF-CAS-11S', '8714',
        18, 'Exclusive', 1950.00, 12.00, 35100.00, 4212.00, 39312.00, 39312.00, 2184.0000, '2026-07-25T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'c000fe12-3f89-5aaa-86f7-3a48ed783841', '128ed4e9-2d03-56d6-84a1-0f24f4925228', '35e193a9-67bd-5144-b0dd-cb67f56965c9', '3x9 Front Derailleur Top-Swing', 'FF-DER-F3', '8714',
        10, 'Exclusive', 620.00, 12.00, 6200.00, 744.00, 6944.00, 6944.00, 694.4000, '2026-07-25T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'd9d011cb-c002-5559-9bcc-0d9aefac2002', '128ed4e9-2d03-56d6-84a1-0f24f4925228', '5ec36ed8-76df-5aa9-b94f-4a40d8564021', 'Stainless 14G J-Bend Spoke 274mm (Pack 10)', 'FF-SPK-274', '8714',
        3, 'Exclusive', 155.00, 12.00, 465.00, 55.80, 520.80, 520.80, 173.6000, '2026-07-25T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 46776.80, PostedAt = '2026-07-25T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '128ed4e9-2d03-56d6-84a1-0f24f4925228' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('ae259803-034e-5e51-b061-f590c2f27821', '128ed4e9-2d03-56d6-84a1-0f24f4925228', 'UPI', 46776.80, 'REF-PUR-SEED-0008', '2026-07-25T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('33548033-a183-547b-a6a8-3494f8e3a634', v_main_center, 'JE-PUR-SEED-0009', '2026-07-29'::date, 'PurchasePost', '68c83d18-4725-56f6-b499-79f3936bc145', 'Purchase PUR-SEED-0009', 3954.80, 3954.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('41e040ba-0b13-5a68-84f0-95b2f7b7683e', '33548033-a183-547b-a6a8-3494f8e3a634', 1, v_acc_inv, 3530.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2da870f6-5bcf-51b8-a331-244ae6c62ef1', '33548033-a183-547b-a6a8-3494f8e3a634', 2, v_acc_itc, 424.80, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('24092a95-5d97-5a27-8537-14be35bf992d', '33548033-a183-547b-a6a8-3494f8e3a634', 3, v_acc_cash, 0.00, 3954.80, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '68c83d18-4725-56f6-b499-79f3936bc145') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '68c83d18-4725-56f6-b499-79f3936bc145', v_main_center, '5a0e8dc8-7e42-5619-b328-56809019e689', 'PUR-SEED-0009', 'BILL-SEED-9', '2026-07-29'::date, 'Draft', 'Eligible',
        3530.00, 424.80, 424.80, 0.00, 3954.80,
        NULL, 0.00, NULL, NULL, '33548033-a183-547b-a6a8-3494f8e3a634', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '38a1d042-99ac-56ff-a0ad-f85bf7a37a9e', '68c83d18-4725-56f6-b499-79f3936bc145', '3a0bf342-311b-521c-a237-f3474de4fc29', 'V-Brake Rubber Pads (Pair)', 'FF-PAD-VBR', '8714',
        18, 'Exclusive', 90.00, 5.00, 1620.00, 81.00, 1701.00, 1620.00, 90.0000, '2026-07-29T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b61875d7-725c-56b7-bf33-6ccf7f0d0618', '68c83d18-4725-56f6-b499-79f3936bc145', 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Sealed Cartridge Hub Bearing 6000-2RS', 'FF-BRG-HUB', '8482',
        10, 'Exclusive', 95.00, 18.00, 950.00, 171.00, 1121.00, 950.00, 95.0000, '2026-07-29T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'c083d398-7420-556e-9a67-02c2cad74047', '68c83d18-4725-56f6-b499-79f3936bc145', '2f4d3722-f0b6-5363-9d4c-3cd9a34502b0', 'Tubeless Rim Tape 25mm x 10m', 'FF-RIM-TP', '3919',
        3, 'Exclusive', 320.00, 18.00, 960.00, 172.80, 1132.80, 960.00, 320.0000, '2026-07-29T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 3954.80, PostedAt = '2026-07-29T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '68c83d18-4725-56f6-b499-79f3936bc145' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('cf8a90af-637d-5beb-96ea-7752b0bf3111', '68c83d18-4725-56f6-b499-79f3936bc145', 'Cash', 3954.80, 'REF-PUR-SEED-0009', '2026-07-29T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9aca757b-fdfa-5cad-85fa-16c4fafe02ec', v_main_center, 'JE-PUR-SEED-0010', '2026-08-02'::date, 'PurchasePost', 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', 'Purchase PUR-SEED-0010', 11368.00, 11368.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50fa76cb-6ab9-55af-9e12-cf264ae889aa', '9aca757b-fdfa-5cad-85fa-16c4fafe02ec', 1, v_acc_inv, 10000.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('376a5121-40cb-5642-a6eb-0a3118b36e0f', '9aca757b-fdfa-5cad-85fa-16c4fafe02ec', 2, v_acc_itc, 1368.00, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0899b9c8-9b48-5c3b-b007-c308012b64ce', '9aca757b-fdfa-5cad-85fa-16c4fafe02ec', 3, v_acc_upi, 0.00, 11368.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', v_main_center, '04e5de36-606f-5439-8405-80b425461ce3', 'PUR-SEED-0010', 'BILL-SEED-10', '2026-08-02'::date, 'Draft', 'Eligible',
        10000.00, 1368.00, 1368.00, 0.00, 11368.00,
        NULL, 0.00, NULL, NULL, '9aca757b-fdfa-5cad-85fa-16c4fafe02ec', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '77d62fc6-a94a-5724-80c0-950c77f4faa8', 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 'FF-PAD-MET', '8714',
        18, 'Exclusive', 360.00, 12.00, 6480.00, 777.60, 7257.60, 6480.00, 360.0000, '2026-08-02T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '4019824c-5095-5527-be26-56602f665362', 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 'FF-BRG-HED', '8482',
        10, 'Exclusive', 280.00, 18.00, 2800.00, 504.00, 3304.00, 2800.00, 280.0000, '2026-08-02T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b57c8990-56eb-5b37-844c-102ec75fd6ea', 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', '8a3d17e2-8918-524b-b36a-eb2abf418b60', 'Alloy Tubeless Presta Valves (Pair)', 'FF-VLV-TL', '8714',
        3, 'Exclusive', 240.00, 12.00, 720.00, 86.40, 806.40, 720.00, 240.0000, '2026-08-02T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 11368.00, PostedAt = '2026-08-02T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('8c156bbc-23f7-5a9f-bc38-5700574401d5', 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', 'UPI', 11368.00, 'REF-PUR-SEED-0010', '2026-08-02T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('133fa20e-ca9e-55f4-bb8c-84f164a73b2f', v_main_center, 'JE-PUR-SEED-0011', '2026-08-06'::date, 'PurchasePost', '9968247c-6a4a-52b2-9e6f-943ba42bd738', 'Purchase PUR-SEED-0011', 10233.00, 10233.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('940d02a8-6c2d-59c1-87b2-93684e7a364e', '133fa20e-ca9e-55f4-bb8c-84f164a73b2f', 1, v_acc_inv, 9090.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('af4071ae-03a2-5a15-a6e8-780300b758e1', '133fa20e-ca9e-55f4-bb8c-84f164a73b2f', 2, v_acc_itc, 1143.00, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cbf4e076-2573-5778-97e4-d99e07a773c6', '133fa20e-ca9e-55f4-bb8c-84f164a73b2f', 3, v_acc_cash, 0.00, 10233.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '9968247c-6a4a-52b2-9e6f-943ba42bd738') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '9968247c-6a4a-52b2-9e6f-943ba42bd738', v_main_center, '8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'PUR-SEED-0011', 'BILL-SEED-11', '2026-08-06'::date, 'Draft', 'Eligible',
        9090.00, 1143.00, 1143.00, 0.00, 10233.00,
        NULL, 0.00, NULL, NULL, '133fa20e-ca9e-55f4-bb8c-84f164a73b2f', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '851aebd9-331a-578c-9b72-f142d84eb7ae', '9968247c-6a4a-52b2-9e6f-943ba42bd738', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 'FF-PAD-ROAD', '8714',
        18, 'Exclusive', 240.00, 12.00, 4320.00, 518.40, 4838.40, 4320.00, 240.0000, '2026-08-06T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '7efdb4cb-26d1-51b8-8570-106c5196913a', '9968247c-6a4a-52b2-9e6f-943ba42bd738', '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Square Taper Bottom Bracket 68x122.5', 'FF-BB-SQ', '8714',
        10, 'Exclusive', 390.00, 12.00, 3900.00, 468.00, 4368.00, 3900.00, 390.0000, '2026-08-06T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '3249891e-3ad0-5f1e-9ec5-d6ef6c5eddbf', '9968247c-6a4a-52b2-9e6f-943ba42bd738', '6ed6c400-8e18-5da4-8f7a-614628aff161', 'Hydraulic Mineral Brake Oil 100ml', 'FF-FLD-MIN', '2710',
        3, 'Exclusive', 290.00, 18.00, 870.00, 156.60, 1026.60, 870.00, 290.0000, '2026-08-06T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 10233.00, PostedAt = '2026-08-06T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '9968247c-6a4a-52b2-9e6f-943ba42bd738' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('2ad9c9ad-ad87-5ea0-9788-ee2915b597d0', '9968247c-6a4a-52b2-9e6f-943ba42bd738', 'Cash', 10233.00, 'REF-PUR-SEED-0011', '2026-08-06T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('713ba6ba-aa86-519a-82fa-19cb878aa5c9', v_main_center, 'JE-PUR-SEED-0012', '2026-08-10'::date, 'PurchasePost', 'f50fb549-aab0-5177-9b59-701c0d7f46f4', 'Purchase PUR-SEED-0012', 11131.90, 11131.90, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9e0038b8-1aff-5935-9d3b-01d5c1873476', '713ba6ba-aa86-519a-82fa-19cb878aa5c9', 1, v_acc_inv, 11131.90, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dfd656af-6dbd-5ed8-8754-767bdb0fad4b', '713ba6ba-aa86-519a-82fa-19cb878aa5c9', 2, v_acc_upi, 0.00, 11131.90, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'f50fb549-aab0-5177-9b59-701c0d7f46f4') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'f50fb549-aab0-5177-9b59-701c0d7f46f4', v_main_center, 'b7c32a97-bdd0-52ef-93fd-2a3ba56f4d75', 'PUR-SEED-0012', 'BILL-SEED-12', '2026-08-10'::date, 'Draft', 'Unknown',
        9940.00, 1191.90, 0.00, 0.00, 11131.90,
        NULL, 0.00, NULL, NULL, '713ba6ba-aa86-519a-82fa-19cb878aa5c9', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '893749ae-cac2-52a8-8b87-23203ce47436', 'f50fb549-aab0-5177-9b59-701c0d7f46f4', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 'FF-CBL-BRK', '8714',
        18, 'Exclusive', 45.00, 5.00, 810.00, 40.50, 850.50, 850.50, 47.2500, '2026-08-10T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'ab1d82db-1e51-5eb3-8496-9a74f43cd6d3', 'f50fb549-aab0-5177-9b59-701c0d7f46f4', 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Hollowtech II Threaded Bottom Bracket', 'FF-BB-HT2', '8714',
        10, 'Exclusive', 820.00, 12.00, 8200.00, 984.00, 9184.00, 9184.00, 918.4000, '2026-08-10T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'bbe25268-4fac-5b23-b3b3-67f97d9c5f21', 'f50fb549-aab0-5177-9b59-701c0d7f46f4', '2fd901ae-cc3c-541c-81d7-6ba898134f5a', 'DOT 5.1 Brake Fluid 250ml', 'FF-FLD-DOT', '3819',
        3, 'Exclusive', 310.00, 18.00, 930.00, 167.40, 1097.40, 1097.40, 365.8000, '2026-08-10T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 11131.90, PostedAt = '2026-08-10T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'f50fb549-aab0-5177-9b59-701c0d7f46f4' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('d0fa5ccc-e682-5f1e-8f05-c528bb26d655', 'f50fb549-aab0-5177-9b59-701c0d7f46f4', 'UPI', 11131.90, 'REF-PUR-SEED-0012', '2026-08-10T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d9fead27-af44-5d16-8260-252563761acc', v_main_center, 'JE-PUR-SEED-0013', '2026-08-14'::date, 'PurchasePost', '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', 'Purchase PUR-SEED-0013', 6386.50, 6386.50, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('49dfb309-779e-5abb-a80f-c9468a3e7336', 'd9fead27-af44-5d16-8260-252563761acc', 1, v_acc_inv, 5785.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a5e38ee9-5c27-5d6f-b832-8e3bada48262', 'd9fead27-af44-5d16-8260-252563761acc', 2, v_acc_itc, 601.50, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b72d62d7-58d9-558c-a92c-1a512b6d4216', 'd9fead27-af44-5d16-8260-252563761acc', 3, v_acc_cash, 0.00, 6386.50, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '4211170d-28b3-5a1c-b5c5-17f06ba32a8e') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', v_main_center, 'b4248ba9-4806-543e-8104-5dfe600dbe54', 'PUR-SEED-0013', 'BILL-SEED-13', '2026-08-14'::date, 'Draft', 'Eligible',
        5785.00, 601.50, 601.50, 0.00, 6386.50,
        NULL, 0.00, NULL, NULL, 'd9fead27-af44-5d16-8260-252563761acc', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '0242ef0b-b68c-52e0-ad37-6f317ddb3cd3', '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Stainless Shifter Inner Cable', 'FF-CBL-GER', '8714',
        18, 'Exclusive', 55.00, 5.00, 990.00, 49.50, 1039.50, 990.00, 55.0000, '2026-08-14T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '120d2390-82c9-56bc-a5db-24b08f361f29', '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Alloy Platform Flat Pedals (Pair)', 'FF-PED-ALY', '8714',
        10, 'Exclusive', 460.00, 12.00, 4600.00, 552.00, 5152.00, 4600.00, 460.0000, '2026-08-14T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'c4054530-16e1-5a28-b81f-26624fc0614e', '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', '2aca2a35-421c-5d34-a191-7e7edce75fdb', 'Glueless Tube Patch Kit', 'FF-PTCH-KT', '4016',
        3, 'Exclusive', 65.00, 0.00, 195.00, 0.00, 195.00, 195.00, 65.0000, '2026-08-14T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 6386.50, PostedAt = '2026-08-14T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '4211170d-28b3-5a1c-b5c5-17f06ba32a8e' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('61029632-801d-5064-89f4-d573ba200225', '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', 'Cash', 6386.50, 'REF-PUR-SEED-0013', '2026-08-14T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0d543b84-33b6-5e7c-9c3c-adb882dbdb2c', v_main_center, 'JE-PUR-SEED-0014', '2026-08-18'::date, 'PurchasePost', 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'Purchase PUR-SEED-0014', 20664.00, 20664.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('43de4a1d-a8d6-5a46-b951-cf0f26567b60', '0d543b84-33b6-5e7c-9c3c-adb882dbdb2c', 1, v_acc_inv, 18450.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('71d6fb32-8d2b-5c3d-bc3a-14ae47194509', '0d543b84-33b6-5e7c-9c3c-adb882dbdb2c', 2, v_acc_itc, 2214.00, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('370aed24-3307-5d8f-8f36-282a14859afd', '0d543b84-33b6-5e7c-9c3c-adb882dbdb2c', 3, v_acc_upi, 0.00, 20664.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'cccc679e-a28d-52c4-b116-6f845693e1a9') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'cccc679e-a28d-52c4-b116-6f845693e1a9', v_main_center, 'fb507b0f-037c-5be3-9566-9204263749e0', 'PUR-SEED-0014', 'BILL-SEED-14', '2026-08-18'::date, 'Draft', 'Eligible',
        18450.00, 2214.00, 2214.00, 0.00, 20664.00,
        NULL, 0.00, NULL, NULL, '0d543b84-33b6-5e7c-9c3c-adb882dbdb2c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'dc0f6372-2f7a-5f31-bfed-3f479034b3ef', 'cccc679e-a28d-52c4-b116-6f845693e1a9', '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Brake Outer Housing (2m Roll)', 'FF-HSG-BRK', '8714',
        18, 'Exclusive', 85.00, 12.00, 1530.00, 183.60, 1713.60, 1530.00, 85.0000, '2026-08-18T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'c0d2fa3c-4eb5-5c90-925b-2572f27b4ffb', 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 'FF-PED-SPD', '8714',
        10, 'Exclusive', 1650.00, 12.00, 16500.00, 1980.00, 18480.00, 16500.00, 1650.0000, '2026-08-18T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'e7ff4231-b4f1-5007-8a08-079b4ab96dcf', 'cccc679e-a28d-52c4-b116-6f845693e1a9', '300fcc50-4c8f-53a1-bc95-4fbf0383477c', '11-Speed Quick Link (Pair)', 'FF-QLK-11S', '8714',
        3, 'Exclusive', 140.00, 12.00, 420.00, 50.40, 470.40, 420.00, 140.0000, '2026-08-18T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 20664.00, PostedAt = '2026-08-18T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'cccc679e-a28d-52c4-b116-6f845693e1a9' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('3c03a5fa-d98a-52a6-af8c-779b8d99b0bf', 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'UPI', 20664.00, 'REF-PUR-SEED-0014', '2026-08-18T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('585a0658-57cf-5730-bd27-537d7eb86543', v_main_center, 'JE-PUR-SEED-0015', '2026-08-22'::date, 'PurchasePost', 'b8131a8d-9e2a-5a5b-b940-44c3526846be', 'Purchase PUR-SEED-0015', 8299.20, 8299.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('59b07f0e-fb75-5f5d-b415-b7c3500d41a9', '585a0658-57cf-5730-bd27-537d7eb86543', 1, v_acc_inv, 7410.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3f91860d-da1e-5836-a4ce-2b8b0866ecfc', '585a0658-57cf-5730-bd27-537d7eb86543', 2, v_acc_itc, 889.20, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f96fcd82-d4f0-5632-af75-b748f8af1b59', '585a0658-57cf-5730-bd27-537d7eb86543', 3, v_acc_cash, 0.00, 8299.20, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'b8131a8d-9e2a-5a5b-b940-44c3526846be') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'b8131a8d-9e2a-5a5b-b940-44c3526846be', v_main_center, 'd87fc4e7-9f0f-5e34-9ea2-6538a3584586', 'PUR-SEED-0015', 'BILL-SEED-15', '2026-08-22'::date, 'Draft', 'Eligible',
        7410.00, 889.20, 889.20, 0.00, 8299.20,
        NULL, 0.00, NULL, NULL, '585a0658-57cf-5730-bd27-537d7eb86543', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '11be5f0c-ff5e-5351-bcc8-89f782c63a99', 'b8131a8d-9e2a-5a5b-b940-44c3526846be', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 'FF-HSG-GER', '8714',
        18, 'Exclusive', 120.00, 12.00, 2160.00, 259.20, 2419.20, 2160.00, 120.0000, '2026-08-22T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '46829b19-359c-57c2-99ef-1880a9e28c42', 'b8131a8d-9e2a-5a5b-b940-44c3526846be', 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Lock-On MTB Handlebar Grips', 'FF-GRP-LCK', '8714',
        10, 'Exclusive', 240.00, 12.00, 2400.00, 288.00, 2688.00, 2400.00, 240.0000, '2026-08-22T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '83955382-afed-53cd-b799-1f4f425f34e4', 'b8131a8d-9e2a-5a5b-b940-44c3526846be', '6ad34522-39b5-511f-aa89-6c1f30e8b40a', 'Triple Crankset 42/34/24T 170mm', 'FF-CRK-3X', '8714',
        3, 'Exclusive', 950.00, 12.00, 2850.00, 342.00, 3192.00, 2850.00, 950.0000, '2026-08-22T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 8299.20, PostedAt = '2026-08-22T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'b8131a8d-9e2a-5a5b-b940-44c3526846be' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('cef0777c-265a-5233-9c1a-1c7cb3dbdc21', 'b8131a8d-9e2a-5a5b-b940-44c3526846be', 'Cash', 8299.20, 'REF-PUR-SEED-0015', '2026-08-22T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7e34fae4-ffd5-500e-95eb-63b4de56d1d1', v_main_center, 'JE-PUR-SEED-0016', '2026-08-26'::date, 'PurchasePost', '47ba6d17-c714-50cf-9682-8951d4a0789a', 'Purchase PUR-SEED-0016', 6997.40, 6997.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('22c48d46-4b42-5b30-b65c-a8c9ca1abe2d', '7e34fae4-ffd5-500e-95eb-63b4de56d1d1', 1, v_acc_inv, 6997.40, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b514f7dc-0b63-5143-b675-8b2b5be80efd', '7e34fae4-ffd5-500e-95eb-63b4de56d1d1', 2, v_acc_upi, 0.00, 6997.40, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '47ba6d17-c714-50cf-9682-8951d4a0789a') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '47ba6d17-c714-50cf-9682-8951d4a0789a', v_main_center, NULL, 'PUR-SEED-0016', 'BILL-SEED-16', '2026-08-26'::date, 'Draft', 'Unknown',
        6170.00, 827.40, 0.00, 0.00, 6997.40,
        NULL, 0.00, NULL, NULL, '7e34fae4-ffd5-500e-95eb-63b4de56d1d1', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '293bf90f-72d0-5e48-908a-0260b9aa81f1', '47ba6d17-c714-50cf-9682-8951d4a0789a', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 'FF-TUB-26', '4013',
        10, 'Exclusive', 145.00, 18.00, 1450.00, 261.00, 1711.00, 1711.00, 171.1000, '2026-08-26T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '64adc6c9-90cd-5df6-b9b9-9cbb5142c614', '47ba6d17-c714-50cf-9682-8951d4a0789a', '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'EVA Cushion Road Handlebar Tape', 'FF-TAP-EVA', '8714',
        10, 'Exclusive', 310.00, 12.00, 3100.00, 372.00, 3472.00, 3472.00, 347.2000, '2026-08-26T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '7d2f50c8-6e83-5e1d-879d-bc01c5b65f17', '47ba6d17-c714-50cf-9682-8951d4a0789a', 'd06891f9-e556-52fd-8653-18f095bbaf8d', 'Ergonomic Touring Gel Saddle', 'FF-SDL-GEL', '8714',
        3, 'Exclusive', 540.00, 12.00, 1620.00, 194.40, 1814.40, 1814.40, 604.8000, '2026-08-26T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 6997.40, PostedAt = '2026-08-26T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '47ba6d17-c714-50cf-9682-8951d4a0789a' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('eb7ff6bc-ff90-531e-8b21-db8461e41a0a', '47ba6d17-c714-50cf-9682-8951d4a0789a', 'UPI', 6997.40, 'REF-PUR-SEED-0016', '2026-08-26T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a6cbd90f-611c-5c88-b4f6-c3f347a07a5f', v_main_center, 'JE-PUR-SEED-0017', '2026-08-30'::date, 'PurchasePost', '13f28592-1614-58a6-ab94-8eefe7687902', 'Purchase PUR-SEED-0017', 7726.20, 7726.20, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b80858d5-b504-5391-8370-9a622ffffd28', 'a6cbd90f-611c-5c88-b4f6-c3f347a07a5f', 1, v_acc_inv, 6810.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('96daf387-d9a2-5716-84a8-d1707b8abb56', 'a6cbd90f-611c-5c88-b4f6-c3f347a07a5f', 2, v_acc_itc, 916.20, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9fdc117e-a1d8-5243-8f9e-50928468ef6f', 'a6cbd90f-611c-5c88-b4f6-c3f347a07a5f', 3, v_acc_cash, 0.00, 7726.20, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '13f28592-1614-58a6-ab94-8eefe7687902') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '13f28592-1614-58a6-ab94-8eefe7687902', v_main_center, '5a0e8dc8-7e42-5619-b328-56809019e689', 'PUR-SEED-0017', 'BILL-SEED-17', '2026-08-30'::date, 'Draft', 'Eligible',
        6810.00, 916.20, 916.20, 0.00, 7726.20,
        NULL, 0.00, NULL, NULL, 'a6cbd90f-611c-5c88-b4f6-c3f347a07a5f', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '3364ce2d-9443-5b01-a38d-f445141fefef', '13f28592-1614-58a6-ab94-8eefe7687902', 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Inner Tube 27.5x2.1-2.35 Presta', 'FF-TUB-275', '4013',
        10, 'Exclusive', 165.00, 18.00, 1650.00, 297.00, 1947.00, 1650.00, 165.0000, '2026-08-30T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '1b8c73dd-6faa-58ce-a392-4f11c5a048d7', '13f28592-1614-58a6-ab94-8eefe7687902', '841811d0-cc80-57d7-9519-170f22a77438', '160mm 6-Bolt Stainless Brake Rotor', 'FF-ROT-160', '8714',
        10, 'Exclusive', 480.00, 12.00, 4800.00, 576.00, 5376.00, 4800.00, 480.0000, '2026-08-30T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'fd373e07-ceb1-5571-9daa-0d398f7f8dc8', '13f28592-1614-58a6-ab94-8eefe7687902', '938be949-fcb4-57df-9bfc-1bfef556ee6c', 'Lightweight Alloy Bottle Cage', 'FF-CGE-ALY', '8714',
        3, 'Exclusive', 120.00, 12.00, 360.00, 43.20, 403.20, 360.00, 120.0000, '2026-08-30T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 7726.20, PostedAt = '2026-08-30T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '13f28592-1614-58a6-ab94-8eefe7687902' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('47bd4394-9a5f-5df5-9064-9ade460794e5', '13f28592-1614-58a6-ab94-8eefe7687902', 'Cash', 7726.20, 'REF-PUR-SEED-0017', '2026-08-30T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('905bce57-9d41-5795-a8d0-3f8052861859', v_main_center, 'JE-PUR-SEED-0018', '2026-09-03'::date, 'PurchasePost', '2b45019e-fc08-5dff-b8fc-28e9207afddc', 'Purchase PUR-SEED-0018', 20526.00, 20526.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-03T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6fa981d5-125e-5469-a10c-3af8ae58a7d7', '905bce57-9d41-5795-a8d0-3f8052861859', 1, v_acc_inv, 17982.20, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2e8dd562-c6db-56f7-9125-c7ab86b97f3e', '905bce57-9d41-5795-a8d0-3f8052861859', 2, v_acc_itc, 2543.80, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7ebe5c86-8e12-5540-a009-a2ed49b00fc6', '905bce57-9d41-5795-a8d0-3f8052861859', 3, v_acc_upi, 0.00, 20526.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '2b45019e-fc08-5dff-b8fc-28e9207afddc') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '2b45019e-fc08-5dff-b8fc-28e9207afddc', v_main_center, '04e5de36-606f-5439-8405-80b425461ce3', 'PUR-SEED-0018', 'BILL-SEED-18', '2026-09-03'::date, 'Draft', 'Eligible',
        17982.20, 2543.80, 2543.80, 0.00, 20526.00,
        NULL, 0.00, NULL, NULL, '905bce57-9d41-5795-a8d0-3f8052861859', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-03T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b77ac81e-b680-58e3-91f4-8a5e9ecd7cb8', '2b45019e-fc08-5dff-b8fc-28e9207afddc', 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', '11-Speed Bicycle Chain (Shimano HG601)', 'FF-CHN-11S', '8714',
        12, 'Inclusive', 1078.00, 12.00, 11550.00, 1386.00, 12936.00, 11550.00, 962.5000, '2026-09-03T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'ee9efd6b-eeb3-5806-842f-719826396277', '2b45019e-fc08-5dff-b8fc-28e9207afddc', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 'FF-TYR-700', '4011',
        6, 'Inclusive', 1265.00, 18.00, 6432.20, 1157.80, 7590.00, 6432.20, 1072.0333, '2026-09-03T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 20526.00, PostedAt = '2026-09-03T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '2b45019e-fc08-5dff-b8fc-28e9207afddc' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('179b2b2f-4fef-53fd-a4f7-2a022a55f95f', '2b45019e-fc08-5dff-b8fc-28e9207afddc', 'UPI', 20526.00, 'REF-PUR-SEED-0018', '2026-09-03T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-03T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('62197e13-50a5-5fb6-8aaa-7a89d8b9efdb', v_main_center, 'JE-PUR-SEED-0019', '2026-09-07'::date, 'PurchasePost', '4739f511-8d49-5519-8250-10a10249af15', 'Purchase PUR-SEED-0019', 22528.44, 22528.44, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-07T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('323a509a-3643-59fa-9f48-b7ab4b0b6f40', '62197e13-50a5-5fb6-8aaa-7a89d8b9efdb', 1, v_acc_inv, 19602.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('521de65d-1109-5037-ac7e-ac54c0fd491f', '62197e13-50a5-5fb6-8aaa-7a89d8b9efdb', 2, v_acc_itc, 2926.44, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6cc07d9-08b9-563b-8e71-d79545df628d', '62197e13-50a5-5fb6-8aaa-7a89d8b9efdb', 3, v_acc_cash, 0.00, 22528.44, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '4739f511-8d49-5519-8250-10a10249af15') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '4739f511-8d49-5519-8250-10a10249af15', v_main_center, '8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'PUR-SEED-0019', 'BILL-SEED-19', '2026-09-07'::date, 'Draft', 'Eligible',
        19602.00, 2926.44, 2926.44, 0.00, 22528.44,
        NULL, 0.00, NULL, NULL, '62197e13-50a5-5fb6-8aaa-7a89d8b9efdb', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-07T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '4f87be68-0f6d-51d9-88ff-a0fc8f617849', '4739f511-8d49-5519-8250-10a10249af15', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 'FF-CHN-10S', '8714',
        12, 'Exclusive', 836.00, 12.00, 10032.00, 1203.84, 11235.84, 10032.00, 836.0000, '2026-09-07T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '8dfe6c73-d783-5b08-9695-21bfa994ae5f', '4739f511-8d49-5519-8250-10a10249af15', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 'FF-TYR-29', '4011',
        6, 'Exclusive', 1595.00, 18.00, 9570.00, 1722.60, 11292.60, 9570.00, 1595.0000, '2026-09-07T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 22528.44, PostedAt = '2026-09-07T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '4739f511-8d49-5519-8250-10a10249af15' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('582df7a9-bc69-534d-b9c2-99ca5cd5c366', '4739f511-8d49-5519-8250-10a10249af15', 'Cash', 22528.44, 'REF-PUR-SEED-0019', '2026-09-07T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-07T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9ceba8cf-8d4e-5951-9975-fd709cc63992', v_main_center, 'JE-PUR-SEED-0020', '2026-09-11'::date, 'PurchasePost', '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', 'Purchase PUR-SEED-0020', 11880.00, 11880.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a2b034b5-5949-5322-a851-d94014bee3cc', '9ceba8cf-8d4e-5951-9975-fd709cc63992', 1, v_acc_inv, 11880.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cb26cdea-80ed-528c-9aea-3ed00370423f', '9ceba8cf-8d4e-5951-9975-fd709cc63992', 2, v_acc_upi, 0.00, 11880.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '21aa8a81-ee78-53e5-b098-f9e59b4c38bf') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', v_main_center, 'b7c32a97-bdd0-52ef-93fd-2a3ba56f4d75', 'PUR-SEED-0020', 'BILL-SEED-20', '2026-09-11'::date, 'Draft', 'Unknown',
        10296.00, 1584.00, 0.00, 0.00, 11880.00,
        NULL, 0.00, NULL, NULL, '9ceba8cf-8d4e-5951-9975-fd709cc63992', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '4a541847-6fec-5f95-9d94-6975349f4985', '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', '61eb4d2c-0755-524a-9879-a43690432645', '8-Speed Bicycle Chain (KMC Z8)', 'FF-CHN-8S', '8714',
        12, 'Exclusive', 374.00, 12.00, 4488.00, 538.56, 5026.56, 5026.56, 418.8800, '2026-09-11T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '0e9d7925-3e27-5feb-8057-96b8f70b48c4', '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', '10baa4b3-114a-5446-9848-11c0276f3e55', 'MTB Tyre 27.5x2.20 Wire Bead', 'FF-TYR-275', '4011',
        6, 'Exclusive', 968.00, 18.00, 5808.00, 1045.44, 6853.44, 6853.44, 1142.2400, '2026-09-11T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 11880.00, PostedAt = '2026-09-11T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '21aa8a81-ee78-53e5-b098-f9e59b4c38bf' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('82936c8d-017b-529d-961e-4d67a732d122', '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', 'UPI', 11880.00, 'REF-PUR-SEED-0020', '2026-09-11T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('00ebd765-ac44-576a-a906-c0543ddd4082', v_main_center, 'JE-PUR-SEED-0021', '2026-09-15'::date, 'PurchasePost', '6f4e09df-6690-5a37-96ca-3c7ffc765966', 'Purchase PUR-SEED-0021', 8976.00, 8976.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('10bfc2c1-d5ee-5593-a96a-b2be083730e5', '00ebd765-ac44-576a-a906-c0543ddd4082', 1, v_acc_inv, 7720.65, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ada6663f-e773-5185-ad1a-369c9465509b', '00ebd765-ac44-576a-a906-c0543ddd4082', 2, v_acc_itc, 1255.35, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7e15b18a-4850-52eb-a8d2-bee352e91181', '00ebd765-ac44-576a-a906-c0543ddd4082', 3, v_acc_cash, 0.00, 8976.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '6f4e09df-6690-5a37-96ca-3c7ffc765966') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '6f4e09df-6690-5a37-96ca-3c7ffc765966', v_main_center, 'b4248ba9-4806-543e-8104-5dfe600dbe54', 'PUR-SEED-0021', 'BILL-SEED-21', '2026-09-15'::date, 'Draft', 'Eligible',
        7720.65, 1255.35, 1255.35, 0.00, 8976.00,
        NULL, 0.00, NULL, NULL, '00ebd765-ac44-576a-a906-c0543ddd4082', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '3c29c847-c5c2-53b4-8dee-29f495a925f3', '6f4e09df-6690-5a37-96ca-3c7ffc765966', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 'FF-CHN-SS', '8714',
        12, 'Inclusive', 209.00, 12.00, 2239.29, 268.71, 2508.00, 2239.29, 186.6075, '2026-09-15T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'abaa9952-6b67-56b7-add3-d0823b8c3335', '6f4e09df-6690-5a37-96ca-3c7ffc765966', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 'FF-TYR-HYB', '4011',
        6, 'Inclusive', 1078.00, 18.00, 5481.36, 986.64, 6468.00, 5481.36, 913.5600, '2026-09-15T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 8976.00, PostedAt = '2026-09-15T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '6f4e09df-6690-5a37-96ca-3c7ffc765966' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('d982e3ba-dd8b-5994-9f3c-fa1cd93f7f27', '6f4e09df-6690-5a37-96ca-3c7ffc765966', 'Cash', 8976.00, 'REF-PUR-SEED-0021', '2026-09-15T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6d9d8b79-9271-5094-935b-cef994b720f4', v_main_center, 'JE-PUR-SEED-0022', '2026-09-19'::date, 'PurchasePost', '04c6e6e8-0978-5248-969d-71a769aabf8f', 'Purchase PUR-SEED-0022', 20032.32, 20032.32, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d581b61c-7703-53f9-b170-068407cbb458', '6d9d8b79-9271-5094-935b-cef994b720f4', 1, v_acc_inv, 17886.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('afbf34ae-b2a8-5822-9e0b-09d797b8a441', '6d9d8b79-9271-5094-935b-cef994b720f4', 2, v_acc_itc, 2146.32, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0219a8e9-6da1-5de1-a424-93243ccc498a', '6d9d8b79-9271-5094-935b-cef994b720f4', 3, v_acc_upi, 0.00, 20032.32, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '04c6e6e8-0978-5248-969d-71a769aabf8f') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '04c6e6e8-0978-5248-969d-71a769aabf8f', v_main_center, 'fb507b0f-037c-5be3-9566-9204263749e0', 'PUR-SEED-0022', 'BILL-SEED-22', '2026-09-19'::date, 'Draft', 'Eligible',
        17886.00, 2146.32, 2146.32, 0.00, 20032.32,
        NULL, 0.00, NULL, NULL, '6d9d8b79-9271-5094-935b-cef994b720f4', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '6dab5564-473d-5deb-beea-942b31c11cc5', '04c6e6e8-0978-5248-969d-71a769aabf8f', 'a5ae0317-bd66-5fda-9789-ed92f18cff17', '8-Speed Cassette 11-32T', 'FF-CAS-8S', '8714',
        12, 'Exclusive', 748.00, 12.00, 8976.00, 1077.12, 10053.12, 8976.00, 748.0000, '2026-09-19T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '2e5a3f64-a8db-591c-b452-84b9be0dab83', '04c6e6e8-0978-5248-969d-71a769aabf8f', '746e1203-0c32-55f8-9582-5e3b9820f8b1', '9-Speed Rear Derailleur (Alivio)', 'FF-DER-R9', '8714',
        6, 'Exclusive', 1485.00, 12.00, 8910.00, 1069.20, 9979.20, 8910.00, 1485.0000, '2026-09-19T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 20032.32, PostedAt = '2026-09-19T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '04c6e6e8-0978-5248-969d-71a769aabf8f' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('2f344d41-6135-539f-9f78-e02dd268f60b', '04c6e6e8-0978-5248-969d-71a769aabf8f', 'UPI', 20032.32, 'REF-PUR-SEED-0022', '2026-09-19T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('841715d6-f030-5a8f-8c76-45dd89c5b0ca', v_main_center, 'JE-PUR-SEED-0023', '2026-09-23'::date, 'PurchasePost', 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', 'Purchase PUR-SEED-0023', 28680.96, 28680.96, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-23T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ab041666-d3fa-5b9f-9272-040e649c87ab', '841715d6-f030-5a8f-8c76-45dd89c5b0ca', 1, v_acc_inv, 25608.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e7494d5f-229f-54b0-a2fd-fd0d5473893a', '841715d6-f030-5a8f-8c76-45dd89c5b0ca', 2, v_acc_itc, 3072.96, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b5557df4-f7a5-55d0-bf57-049d78f3b2fd', '841715d6-f030-5a8f-8c76-45dd89c5b0ca', 3, v_acc_cash, 0.00, 28680.96, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', v_main_center, 'd87fc4e7-9f0f-5e34-9ea2-6538a3584586', 'PUR-SEED-0023', 'BILL-SEED-23', '2026-09-23'::date, 'Draft', 'Eligible',
        25608.00, 3072.96, 3072.96, 0.00, 28680.96,
        NULL, 0.00, NULL, NULL, '841715d6-f030-5a8f-8c76-45dd89c5b0ca', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-23T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '1294d3b4-c441-57a1-a909-43f8f5018327', 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 'FF-CAS-9S', '8714',
        12, 'Exclusive', 979.00, 12.00, 11748.00, 1409.76, 13157.76, 11748.00, 979.0000, '2026-09-23T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '36daecdc-bd2a-5387-bf0e-78193582eb44', 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 'FF-DER-R10', '8714',
        6, 'Exclusive', 2310.00, 12.00, 13860.00, 1663.20, 15523.20, 13860.00, 2310.0000, '2026-09-23T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 28680.96, PostedAt = '2026-09-23T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('f8ee4f2e-9064-593f-bd7f-aa984400e5b3', 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', 'Cash', 28680.96, 'REF-PUR-SEED-0023', '2026-09-23T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-23T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0e1f1585-b092-5fcb-93de-ba3167e24f01', v_main_center, 'JE-PUR-SEED-0024', '2026-09-27'::date, 'PurchasePost', '1ce012bd-1f21-5205-881f-03fef5424418', 'Purchase PUR-SEED-0024', 20592.00, 20592.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-27T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('050ca3bf-07cc-5538-a76d-e71fad1a6d5f', '0e1f1585-b092-5fcb-93de-ba3167e24f01', 1, v_acc_inv, 20592.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bf0609f5-f77a-5e5d-8b23-2281676d8073', '0e1f1585-b092-5fcb-93de-ba3167e24f01', 2, v_acc_upi, 0.00, 20592.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '1ce012bd-1f21-5205-881f-03fef5424418') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '1ce012bd-1f21-5205-881f-03fef5424418', v_main_center, '9f78e3bf-165d-5140-8305-bbf2c07ec180', 'PUR-SEED-0024', 'BILL-SEED-24', '2026-09-27'::date, 'Draft', 'Unknown',
        18385.71, 2206.29, 0.00, 0.00, 20592.00,
        NULL, 0.00, NULL, NULL, '0e1f1585-b092-5fcb-93de-ba3167e24f01', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-27T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '8294f290-c270-5664-b658-56b5a0556daf', '1ce012bd-1f21-5205-881f-03fef5424418', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 'FF-CAS-10S', '8714',
        12, 'Inclusive', 1375.00, 12.00, 14732.14, 1767.86, 16500.00, 16500.00, 1375.0000, '2026-09-27T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '501b35a9-d630-500f-81dc-df96cfdfb8f5', '1ce012bd-1f21-5205-881f-03fef5424418', '35e193a9-67bd-5144-b0dd-cb67f56965c9', '3x9 Front Derailleur Top-Swing', 'FF-DER-F3', '8714',
        6, 'Inclusive', 682.00, 12.00, 3653.57, 438.43, 4092.00, 4092.00, 682.0000, '2026-09-27T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 20592.00, PostedAt = '2026-09-27T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '1ce012bd-1f21-5205-881f-03fef5424418' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('a7790ceb-0f2f-569a-b149-ff92194d2793', '1ce012bd-1f21-5205-881f-03fef5424418', 'UPI', 20592.00, 'REF-PUR-SEED-0024', '2026-09-27T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-27T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('93c9694e-d8d2-5e99-9a06-dffedf26e457', v_main_center, 'JE-PUR-SEED-0025', '2026-10-01'::date, 'PurchasePost', 'a4dc8db7-2588-5fca-9dff-afe43826c2f2', 'Purchase PUR-SEED-0025', 28828.80, 28828.80, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-01T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3d932e92-9960-54db-8a8a-f701dcc3a6cf', '93c9694e-d8d2-5e99-9a06-dffedf26e457', 1, v_acc_inv, 25740.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b6606a58-26a3-59d8-997a-40f40d26e332', '93c9694e-d8d2-5e99-9a06-dffedf26e457', 2, v_acc_itc, 3088.80, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bbb9c7a6-26f4-5fee-b84a-fe80d435cba4', '93c9694e-d8d2-5e99-9a06-dffedf26e457', 3, v_acc_cash, 0.00, 28828.80, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'a4dc8db7-2588-5fca-9dff-afe43826c2f2') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'a4dc8db7-2588-5fca-9dff-afe43826c2f2', v_main_center, '5a0e8dc8-7e42-5619-b328-56809019e689', 'PUR-SEED-0025', 'BILL-SEED-25', '2026-10-01'::date, 'Draft', 'Eligible',
        25740.00, 3088.80, 3088.80, 0.00, 28828.80,
        NULL, 0.00, NULL, NULL, '93c9694e-d8d2-5e99-9a06-dffedf26e457', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-01T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'df60744f-dbcf-5dc1-bfc6-0d7b6878cc6e', 'a4dc8db7-2588-5fca-9dff-afe43826c2f2', '324e4106-e37f-57d1-9efb-3ec3dc184e78', '11-Speed Cassette 11-42T', 'FF-CAS-11S', '8714',
        12, 'Exclusive', 2145.00, 12.00, 25740.00, 3088.80, 28828.80, 25740.00, 2145.0000, '2026-10-01T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 28828.80, PostedAt = '2026-10-01T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'a4dc8db7-2588-5fca-9dff-afe43826c2f2' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('d5243819-13f1-5dc3-8f7d-740354c0e760', 'a4dc8db7-2588-5fca-9dff-afe43826c2f2', 'Cash', 28828.80, 'REF-PUR-SEED-0025', '2026-10-01T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-01T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6b91fd93-c606-5c3f-ae08-f6ced0b9c141', v_main_center, 'JE-PUR-SEED-0026', '2026-10-05'::date, 'PurchasePost', 'a7d2fff1-459e-513f-a07e-f814d0ddf0db', 'Purchase PUR-SEED-0026', 1247.40, 1247.40, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-05T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('54105469-9ee4-5833-8b58-9d776e983c79', '6b91fd93-c606-5c3f-ae08-f6ced0b9c141', 1, v_acc_inv, 1188.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('164bdedd-ea17-566d-9564-e1aa6129b810', '6b91fd93-c606-5c3f-ae08-f6ced0b9c141', 2, v_acc_itc, 59.40, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('97070cea-0e48-5818-95d7-64f5af0b2290', '6b91fd93-c606-5c3f-ae08-f6ced0b9c141', 3, v_acc_upi, 0.00, 1247.40, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'a7d2fff1-459e-513f-a07e-f814d0ddf0db') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'a7d2fff1-459e-513f-a07e-f814d0ddf0db', v_main_center, NULL, 'PUR-SEED-0026', 'BILL-SEED-26', '2026-10-05'::date, 'Draft', 'Eligible',
        1188.00, 59.40, 59.40, 0.00, 1247.40,
        NULL, 0.00, NULL, NULL, '6b91fd93-c606-5c3f-ae08-f6ced0b9c141', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-05T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '345646ba-b0c7-599c-adc7-0990d10fea88', 'a7d2fff1-459e-513f-a07e-f814d0ddf0db', '3a0bf342-311b-521c-a237-f3474de4fc29', 'V-Brake Rubber Pads (Pair)', 'FF-PAD-VBR', '8714',
        12, 'Exclusive', 99.00, 5.00, 1188.00, 59.40, 1247.40, 1188.00, 99.0000, '2026-10-05T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 1247.40, PostedAt = '2026-10-05T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'a7d2fff1-459e-513f-a07e-f814d0ddf0db' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('80a93871-a905-5675-abfd-66ee05e760a4', 'a7d2fff1-459e-513f-a07e-f814d0ddf0db', 'UPI', 1247.40, 'REF-PUR-SEED-0026', '2026-10-05T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-05T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1b1b2eb3-39a0-5fad-8c2f-70832d9e2caf', v_main_center, 'JE-PUR-SEED-0027', '2026-10-09'::date, 'PurchasePost', '47da6b92-fb5a-594d-a4a7-ce648de8872a', 'Purchase PUR-SEED-0027', 4752.00, 4752.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-09T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b1a973d9-6527-5222-8e59-9db0babec590', '1b1b2eb3-39a0-5fad-8c2f-70832d9e2caf', 1, v_acc_inv, 4242.86, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ba474468-e938-5486-825b-b7db4994acef', '1b1b2eb3-39a0-5fad-8c2f-70832d9e2caf', 2, v_acc_itc, 509.14, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('163d6a6c-dcdb-5726-bc88-22e0353b5281', '1b1b2eb3-39a0-5fad-8c2f-70832d9e2caf', 3, v_acc_cash, 0.00, 4752.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '47da6b92-fb5a-594d-a4a7-ce648de8872a') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '47da6b92-fb5a-594d-a4a7-ce648de8872a', v_main_center, '8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'PUR-SEED-0027', 'BILL-SEED-27', '2026-10-09'::date, 'Draft', 'Eligible',
        4242.86, 509.14, 509.14, 0.00, 4752.00,
        NULL, 0.00, NULL, NULL, '1b1b2eb3-39a0-5fad-8c2f-70832d9e2caf', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-09T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '77058556-5c04-56f2-9a1d-551d10fa4429', '47da6b92-fb5a-594d-a4a7-ce648de8872a', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 'FF-PAD-MET', '8714',
        12, 'Inclusive', 396.00, 12.00, 4242.86, 509.14, 4752.00, 4242.86, 353.5717, '2026-10-09T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 4752.00, PostedAt = '2026-10-09T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '47da6b92-fb5a-594d-a4a7-ce648de8872a' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('4a64c02d-5c69-55b1-bd15-1ce7491d39f3', '47da6b92-fb5a-594d-a4a7-ce648de8872a', 'Cash', 4752.00, 'REF-PUR-SEED-0027', '2026-10-09T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-09T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fe658ebe-5c24-5bda-9706-daf4d2b8c73e', v_main_center, 'JE-PUR-SEED-0028', '2026-10-13'::date, 'PurchasePost', 'f0df0698-b258-5b72-9802-2994249816d6', 'Purchase PUR-SEED-0028', 3548.16, 3548.16, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-13T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3baff84b-885b-510c-a4ac-41fff6ff78c0', 'fe658ebe-5c24-5bda-9706-daf4d2b8c73e', 1, v_acc_inv, 3548.16, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3a3d6770-3c53-5462-a6c8-5728471b4f10', 'fe658ebe-5c24-5bda-9706-daf4d2b8c73e', 2, v_acc_upi, 0.00, 3548.16, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'f0df0698-b258-5b72-9802-2994249816d6') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'f0df0698-b258-5b72-9802-2994249816d6', v_main_center, 'b7c32a97-bdd0-52ef-93fd-2a3ba56f4d75', 'PUR-SEED-0028', 'BILL-SEED-28', '2026-10-13'::date, 'Draft', 'Unknown',
        3168.00, 380.16, 0.00, 0.00, 3548.16,
        NULL, 0.00, NULL, NULL, 'fe658ebe-5c24-5bda-9706-daf4d2b8c73e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-13T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'b64a04ce-aba1-5a8c-814d-616519225556', 'f0df0698-b258-5b72-9802-2994249816d6', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 'FF-PAD-ROAD', '8714',
        12, 'Exclusive', 264.00, 12.00, 3168.00, 380.16, 3548.16, 3548.16, 295.6800, '2026-10-13T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 3548.16, PostedAt = '2026-10-13T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'f0df0698-b258-5b72-9802-2994249816d6' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('1115cae8-0a7d-559b-a585-983a2163607b', 'f0df0698-b258-5b72-9802-2994249816d6', 'UPI', 3548.16, 'REF-PUR-SEED-0028', '2026-10-13T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-13T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4c5e8382-e1a6-5835-bda8-27ead14f2db8', v_main_center, 'JE-PUR-SEED-0029', '2026-10-17'::date, 'PurchasePost', '9ee5ab5f-a574-572b-a169-bc492088d6d8', 'Purchase PUR-SEED-0029', 623.70, 623.70, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d212c71d-5f4a-5e65-a917-2516bda510a7', '4c5e8382-e1a6-5835-bda8-27ead14f2db8', 1, v_acc_inv, 594.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ffb005b9-907f-567b-9751-16b2d7b7cf7b', '4c5e8382-e1a6-5835-bda8-27ead14f2db8', 2, v_acc_itc, 29.70, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('202e9bf5-94d3-50c8-908d-fb28d7ddf3b1', '4c5e8382-e1a6-5835-bda8-27ead14f2db8', 3, v_acc_cash, 0.00, 623.70, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '9ee5ab5f-a574-572b-a169-bc492088d6d8') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '9ee5ab5f-a574-572b-a169-bc492088d6d8', v_main_center, 'b4248ba9-4806-543e-8104-5dfe600dbe54', 'PUR-SEED-0029', 'BILL-SEED-29', '2026-10-17'::date, 'Draft', 'Eligible',
        594.00, 29.70, 29.70, 0.00, 623.70,
        NULL, 0.00, NULL, NULL, '4c5e8382-e1a6-5835-bda8-27ead14f2db8', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'a2b9fb98-176d-59c9-b467-bec2ee73c2a6', '9ee5ab5f-a574-572b-a169-bc492088d6d8', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 'FF-CBL-BRK', '8714',
        12, 'Exclusive', 49.50, 5.00, 594.00, 29.70, 623.70, 594.00, 49.5000, '2026-10-17T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 623.70, PostedAt = '2026-10-17T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '9ee5ab5f-a574-572b-a169-bc492088d6d8' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('7a917611-514f-5bc7-8eba-55f1b817bb06', '9ee5ab5f-a574-572b-a169-bc492088d6d8', 'Cash', 623.70, 'REF-PUR-SEED-0029', '2026-10-17T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1f1391c2-a015-5d4a-b3d0-b98284667b04', v_main_center, 'JE-PUR-SEED-0030', '2026-10-21'::date, 'PurchasePost', 'f2f77864-d051-50e6-915e-164e532fd006', 'Purchase PUR-SEED-0030', 726.00, 726.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f243bc63-c569-54fa-a6ab-c9beb7ed1d39', '1f1391c2-a015-5d4a-b3d0-b98284667b04', 1, v_acc_inv, 691.43, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b163d38-6aca-5ee4-94bc-2db8dd345b94', '1f1391c2-a015-5d4a-b3d0-b98284667b04', 2, v_acc_itc, 34.57, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fc3def1d-3496-5af4-90aa-973f641d223c', '1f1391c2-a015-5d4a-b3d0-b98284667b04', 3, v_acc_upi, 0.00, 726.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'f2f77864-d051-50e6-915e-164e532fd006') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'f2f77864-d051-50e6-915e-164e532fd006', v_main_center, 'fb507b0f-037c-5be3-9566-9204263749e0', 'PUR-SEED-0030', 'BILL-SEED-30', '2026-10-21'::date, 'Draft', 'Eligible',
        691.43, 34.57, 34.57, 0.00, 726.00,
        NULL, 0.00, NULL, NULL, '1f1391c2-a015-5d4a-b3d0-b98284667b04', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '2fe29971-e858-5786-97ff-610c0a6eff9c', 'f2f77864-d051-50e6-915e-164e532fd006', 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Stainless Shifter Inner Cable', 'FF-CBL-GER', '8714',
        12, 'Inclusive', 60.50, 5.00, 691.43, 34.57, 726.00, 691.43, 57.6192, '2026-10-21T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 726.00, PostedAt = '2026-10-21T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'f2f77864-d051-50e6-915e-164e532fd006' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('7c43c127-de2a-5dfe-ac24-b97c5b989241', 'f2f77864-d051-50e6-915e-164e532fd006', 'UPI', 726.00, 'REF-PUR-SEED-0030', '2026-10-21T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c8ef6dde-6321-5211-85b3-f664be94c027', v_main_center, 'JE-PUR-SEED-0031', '2026-10-25'::date, 'PurchasePost', '7973c6d4-32c7-5b71-93f2-16ea44e44a90', 'Purchase PUR-SEED-0031', 1256.64, 1256.64, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-25T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b92ed82d-71f4-5782-80de-0b34ea98d435', 'c8ef6dde-6321-5211-85b3-f664be94c027', 1, v_acc_inv, 1122.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6126f7e9-f151-5915-a5a6-081a0751abac', 'c8ef6dde-6321-5211-85b3-f664be94c027', 2, v_acc_itc, 134.64, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ef117333-567c-5a80-ba49-b2204a3f0065', 'c8ef6dde-6321-5211-85b3-f664be94c027', 3, v_acc_cash, 0.00, 1256.64, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '7973c6d4-32c7-5b71-93f2-16ea44e44a90') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '7973c6d4-32c7-5b71-93f2-16ea44e44a90', v_main_center, 'd87fc4e7-9f0f-5e34-9ea2-6538a3584586', 'PUR-SEED-0031', 'BILL-SEED-31', '2026-10-25'::date, 'Draft', 'Eligible',
        1122.00, 134.64, 134.64, 0.00, 1256.64,
        NULL, 0.00, NULL, NULL, 'c8ef6dde-6321-5211-85b3-f664be94c027', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-25T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '9c54b0ac-2794-5e7a-9c9b-fb85a6d37752', '7973c6d4-32c7-5b71-93f2-16ea44e44a90', '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Brake Outer Housing (2m Roll)', 'FF-HSG-BRK', '8714',
        12, 'Exclusive', 93.50, 12.00, 1122.00, 134.64, 1256.64, 1122.00, 93.5000, '2026-10-25T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 1256.64, PostedAt = '2026-10-25T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '7973c6d4-32c7-5b71-93f2-16ea44e44a90' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('184edb1f-9cb0-590c-a124-1d6db0ba8121', '7973c6d4-32c7-5b71-93f2-16ea44e44a90', 'Cash', 1256.64, 'REF-PUR-SEED-0031', '2026-10-25T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-25T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ebe83a06-8b91-5fee-9e5b-d4090cfca744', v_main_center, 'JE-PUR-SEED-0032', '2026-10-29'::date, 'PurchasePost', '4c47b438-b4a8-52fa-91be-a4d2515b3c22', 'Purchase PUR-SEED-0032', 1774.08, 1774.08, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-29T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2c3c6664-345e-5cba-9aa3-3546ca4a8ea0', 'ebe83a06-8b91-5fee-9e5b-d4090cfca744', 1, v_acc_inv, 1774.08, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b8c361a-1395-5ffd-b4aa-bb65e4e361ce', 'ebe83a06-8b91-5fee-9e5b-d4090cfca744', 2, v_acc_upi, 0.00, 1774.08, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '4c47b438-b4a8-52fa-91be-a4d2515b3c22') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '4c47b438-b4a8-52fa-91be-a4d2515b3c22', v_main_center, '9f78e3bf-165d-5140-8305-bbf2c07ec180', 'PUR-SEED-0032', 'BILL-SEED-32', '2026-10-29'::date, 'Draft', 'Unknown',
        1584.00, 190.08, 0.00, 0.00, 1774.08,
        NULL, 0.00, NULL, NULL, 'ebe83a06-8b91-5fee-9e5b-d4090cfca744', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-29T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'e8552a1b-c17c-55fc-8048-130508bdb83f', '4c47b438-b4a8-52fa-91be-a4d2515b3c22', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 'FF-HSG-GER', '8714',
        12, 'Exclusive', 132.00, 12.00, 1584.00, 190.08, 1774.08, 1774.08, 147.8400, '2026-10-29T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 1774.08, PostedAt = '2026-10-29T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '4c47b438-b4a8-52fa-91be-a4d2515b3c22' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('fabdecd7-51a8-5437-a35a-a7692c1cb4f5', '4c47b438-b4a8-52fa-91be-a4d2515b3c22', 'UPI', 1774.08, 'REF-PUR-SEED-0032', '2026-10-29T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-29T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5c1c0c54-6a2f-51ed-9280-f7d8d3032530', v_main_center, 'JE-PUR-SEED-0033', '2026-11-02'::date, 'PurchasePost', 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d', 'Purchase PUR-SEED-0033', 957.00, 957.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-02T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e07b8e79-5b6b-558b-88cd-abc378e6ed8a', '5c1c0c54-6a2f-51ed-9280-f7d8d3032530', 1, v_acc_inv, 811.02, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cdac69d-513e-519a-8fdd-c85a1d715a2c', '5c1c0c54-6a2f-51ed-9280-f7d8d3032530', 2, v_acc_itc, 145.98, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1775f886-f28b-5d96-9288-3fbd125c201f', '5c1c0c54-6a2f-51ed-9280-f7d8d3032530', 3, v_acc_cash, 0.00, 957.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d', v_main_center, '5a0e8dc8-7e42-5619-b328-56809019e689', 'PUR-SEED-0033', 'BILL-SEED-33', '2026-11-02'::date, 'Draft', 'Eligible',
        811.02, 145.98, 145.98, 0.00, 957.00,
        NULL, 0.00, NULL, NULL, '5c1c0c54-6a2f-51ed-9280-f7d8d3032530', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-02T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '341f2df1-7b77-5964-84e4-f0cb0043fd2f', 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 'FF-TUB-26', '4013',
        6, 'Inclusive', 159.50, 18.00, 811.02, 145.98, 957.00, 811.02, 135.1700, '2026-11-02T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 957.00, PostedAt = '2026-11-02T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('a8bc6930-4123-5b23-adb2-d2e1383b11e7', 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d', 'Cash', 957.00, 'REF-PUR-SEED-0033', '2026-11-02T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-02T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f56e22bd-2452-55b9-8f28-ebb780ab292e', v_main_center, 'JE-PUR-SEED-0034', '2026-11-06'::date, 'PurchasePost', '38ba12ec-98db-563b-8703-7c96ebcb49a3', 'Purchase PUR-SEED-0034', 1285.02, 1285.02, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-06T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9c91ef95-be2b-54fd-bfb6-f86335ca63fe', 'f56e22bd-2452-55b9-8f28-ebb780ab292e', 1, v_acc_inv, 1089.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('01d0f616-9217-5b9e-a742-e4d7e87d6c75', 'f56e22bd-2452-55b9-8f28-ebb780ab292e', 2, v_acc_itc, 196.02, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a4311fba-6495-57fd-a215-125afc910679', 'f56e22bd-2452-55b9-8f28-ebb780ab292e', 3, v_acc_upi, 0.00, 1285.02, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = '38ba12ec-98db-563b-8703-7c96ebcb49a3') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        '38ba12ec-98db-563b-8703-7c96ebcb49a3', v_main_center, '04e5de36-606f-5439-8405-80b425461ce3', 'PUR-SEED-0034', 'BILL-SEED-34', '2026-11-06'::date, 'Draft', 'Eligible',
        1089.00, 196.02, 196.02, 0.00, 1285.02,
        NULL, 0.00, NULL, NULL, 'f56e22bd-2452-55b9-8f28-ebb780ab292e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-06T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        'be7e6640-fff5-52ae-894f-ac5352becb1f', '38ba12ec-98db-563b-8703-7c96ebcb49a3', 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Inner Tube 27.5x2.1-2.35 Presta', 'FF-TUB-275', '4013',
        6, 'Exclusive', 181.50, 18.00, 1089.00, 196.02, 1285.02, 1089.00, 181.5000, '2026-11-06T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'UPI', PaidAmount = 1285.02, PostedAt = '2026-11-06T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = '38ba12ec-98db-563b-8703-7c96ebcb49a3' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('5bc36e0f-4b01-572a-bebb-fdcbe3eef581', '38ba12ec-98db-563b-8703-7c96ebcb49a3', 'UPI', 1285.02, 'REF-PUR-SEED-0034', '2026-11-06T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-06T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b833b43e-a277-5823-8acf-0858a2fda20e', v_main_center, 'JE-PUR-SEED-0035', '2026-11-10'::date, 'PurchasePost', 'f905e1ac-9c0f-5912-8d74-9645b373a88d', 'Purchase PUR-SEED-0035', 1401.84, 1401.84, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-10T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('09415e21-9445-5e6f-af39-f77ea9be1e12', 'b833b43e-a277-5823-8acf-0858a2fda20e', 1, v_acc_inv, 1188.00, 0.00, 'Inventory receipt') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ae55e2c-a645-579a-8320-6dbeea110c1e', 'b833b43e-a277-5823-8acf-0858a2fda20e', 2, v_acc_itc, 213.84, 0.00, 'Input GST ITC') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5821ebd8-705e-5c51-8290-51aed1f1fd9a', 'b833b43e-a277-5823-8acf-0858a2fda20e', 3, v_acc_cash, 0.00, 1401.84, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    IF NOT EXISTS (SELECT 1 FROM public.Purchases WHERE Id = 'f905e1ac-9c0f-5912-8d74-9645b373a88d') THEN
    INSERT INTO public.Purchases (
        Id, ServiceCenterId, SupplierId, PurchaseNumber, SupplierReference, PurchaseDate, Status, TaxEligibility,
        SubTotalBase, TotalTaxAmount, RecoverableTaxAmount, NonRecoverableTaxAmount, GrandTotal,
        PaymentMethod, PaidAmount, PostedAt, PostedBy, JournalEntryId, CreatedBy, CreatedAt
    ) VALUES (
        'f905e1ac-9c0f-5912-8d74-9645b373a88d', v_main_center, '8650687a-17c1-53d5-a9d2-f7b05ddd627a', 'PUR-SEED-0035', 'BILL-SEED-35', '2026-11-10'::date, 'Draft', 'Eligible',
        1188.00, 213.84, 213.84, 0.00, 1401.84,
        NULL, 0.00, NULL, NULL, 'b833b43e-a277-5823-8acf-0858a2fda20e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-10T11:00:00+05:30'::timestamptz
    );
    INSERT INTO public.PurchaseItems (
        Id, PurchaseId, ProductId, ProductNameSnapshot, SkuSnapshot, HsnSacCodeSnapshot,
        Quantity, TaxMode, EnteredUnitCost, GstRate, BaseAmount, TaxAmount, GrossAmount, InventoryCostAmount, UnitInventoryCost, CreatedAt
    ) VALUES (
        '5aabbeea-ceac-50a8-a1f0-f3246e2a4fa3', 'f905e1ac-9c0f-5912-8d74-9645b373a88d', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 'FF-TUB-GRV', '4013',
        6, 'Exclusive', 198.00, 18.00, 1188.00, 213.84, 1401.84, 1188.00, 198.0000, '2026-11-10T11:00:00+05:30'::timestamptz
    );
    UPDATE public.Purchases
    SET Status = 'Posted', PaymentMethod = 'Cash', PaidAmount = 1401.84, PostedAt = '2026-11-10T11:00:00+05:30'::timestamptz, PostedBy = '7745ec40-f812-5749-99fe-08ad50991a8d'
    WHERE Id = 'f905e1ac-9c0f-5912-8d74-9645b373a88d' AND Status = 'Draft';
    END IF;

    INSERT INTO public.PurchasePayments (Id, PurchaseId, PaymentMethod, Amount, PaymentReference, PaidAt, RecordedByUserId, CreatedAt)
    VALUES ('5cb1559b-e54f-5806-ad5c-926b22ab91bd', 'f905e1ac-9c0f-5912-8d74-9645b373a88d', 'Cash', 1401.84, 'REF-PUR-SEED-0035', '2026-11-10T11:00:00+05:30'::timestamptz, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-10T11:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
END $$;
COMMIT;
