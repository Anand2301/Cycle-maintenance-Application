-- =============================================================================
-- 09-inventory.sql: InventoryTransactions (Received) & ServiceCenterInventory WAC/Thresholds
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';

    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '287197a0-fa57-5f6f-853b-60fe3310cfd6') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '287197a0-fa57-5f6f-853b-60fe3310cfd6', v_main_center, 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 'Received', 18, 0,
        980.0000, 17640.00, 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', '96ab238e-ab91-533e-8546-f96d970a9319', 'PUR-SEED-0001', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '07bf98f3-30d4-59c0-aabf-03a7514c9e2f') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '07bf98f3-30d4-59c0-aabf-03a7514c9e2f', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Received', 10, 0,
        180.0000, 1800.00, 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', '0e25616a-446d-502b-bd46-26360fc14b13', 'PUR-SEED-0001', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '4ab2b8ca-10ec-5a6c-b5c3-ef31e6b14d7b') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4ab2b8ca-10ec-5a6c-b5c3-ef31e6b14d7b', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'Received', 10, 0,
        720.0000, 7200.00, 'fd224827-e4e2-53fb-8d82-cd43a8a263cc', 'dd9d5d04-640a-52d1-bccf-602ae8cb83e7', 'PUR-SEED-0001', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-27T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'c5501e38-bf27-5a56-a63a-fa26fa376157') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c5501e38-bf27-5a56-a63a-fa26fa376157', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Received', 18, 0,
        760.0000, 13680.00, '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', '34c3b957-33b9-57e1-92b3-a28d0e7a2f4f', 'PUR-SEED-0002', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'f2e33695-9c06-5969-947c-69c7eb918ef7') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f2e33695-9c06-5969-947c-69c7eb918ef7', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Received', 10, 0,
        1150.0000, 11500.00, '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', 'd0f04bf5-9cd0-5de6-9fc7-0fefb0fb6270', 'PUR-SEED-0002', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'a7a2e12d-a64f-5586-ad88-7c4e05348a93') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a7a2e12d-a64f-5586-ad88-7c4e05348a93', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Received', 10, 0,
        230.0000, 2300.00, '3270f69c-14d7-5b10-aa8a-49aa1c44ed3c', '43d2e64f-c1ec-54f0-b718-1fd931c917ff', 'PUR-SEED-0002', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-01T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '052497ed-2cd7-5542-9f68-3260074a1575') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '052497ed-2cd7-5542-9f68-3260074a1575', v_main_center, '61eb4d2c-0755-524a-9879-a43690432645', 'Received', 18, 0,
        340.0000, 6120.00, 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', '16d7986e-6210-5c3c-a7ae-ccfc1b298f10', 'PUR-SEED-0003', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '54c15727-46f6-5d9c-a4bf-3fdd08ef08aa') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '54c15727-46f6-5d9c-a4bf-3fdd08ef08aa', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Received', 10, 0,
        1450.0000, 14500.00, 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', '8242ca68-3d30-5028-b7d1-5d023534ef88', 'PUR-SEED-0003', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'de636de3-e84f-536b-b6c9-f2ead4ab8c27') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'de636de3-e84f-536b-b6c9-f2ead4ab8c27', v_main_center, '40f6dc26-a83e-5119-8724-546e61894e95', 'Received', 10, 0,
        260.0000, 2600.00, 'cced73a3-0931-5b39-8178-9d1e7ad0d4b0', '4c4de658-2485-579a-a8ea-58ec01268196', 'PUR-SEED-0003', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-05T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '9cb25e99-fa75-51b9-8f3d-c3c6762be113') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '9cb25e99-fa75-51b9-8f3d-c3c6762be113', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Received', 18, 0,
        212.8000, 3830.40, '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', 'b528a6b9-2f9b-5694-b69a-2efd17226691', 'PUR-SEED-0004', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'cb6b2e5b-68a7-5b6f-bc53-0e8b06da1a64') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'cb6b2e5b-68a7-5b6f-bc53-0e8b06da1a64', v_main_center, '10baa4b3-114a-5446-9848-11c0276f3e55', 'Received', 10, 0,
        1038.4000, 10384.00, '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', '6eecd608-874a-52d1-bb97-6020aa77f126', 'PUR-SEED-0004', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '930066d5-89c3-5df3-9145-97e1013b83a6') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '930066d5-89c3-5df3-9145-97e1013b83a6', v_main_center, '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Received', 10, 0,
        212.4000, 2124.00, '885f56a8-75d1-5b98-b4b3-2df7ab19b67e', 'e7ba3cef-f7c5-5cb0-ae77-626be6a741ee', 'PUR-SEED-0004', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-09T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e5d24fcf-620b-506a-b3ff-a287c1bca241') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e5d24fcf-620b-506a-b3ff-a287c1bca241', v_main_center, 'a5ae0317-bd66-5fda-9789-ed92f18cff17', 'Received', 18, 0,
        680.0000, 12240.00, 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', 'b2272611-a466-58be-b763-5aed520446e5', 'PUR-SEED-0005', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e0286c1e-c50f-5552-b012-6361c5419e39') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e0286c1e-c50f-5552-b012-6361c5419e39', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Received', 10, 0,
        980.0000, 9800.00, 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', '65ca28cc-81f0-58c6-aff8-41e16d83ee5a', 'PUR-SEED-0005', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'da007752-8cf2-58f5-8c78-f1c928b2a77e') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'da007752-8cf2-58f5-8c78-f1c928b2a77e', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Received', 10, 0,
        340.0000, 3400.00, 'd1e2c130-d953-5e4f-9daa-122b1b8ad295', '2aee8bb6-fc45-5d20-9b6f-5ce7fa8e09ac', 'PUR-SEED-0005', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'f70be1da-8046-51e7-82db-899ee8ee0def') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f70be1da-8046-51e7-82db-899ee8ee0def', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Received', 18, 0,
        890.0000, 16020.00, '132cfe54-1687-5665-8ca0-1b4204aaa27f', '7c1d20d6-7fcf-53e9-8d14-86972ed07108', 'PUR-SEED-0006', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'b15abc28-e373-59a5-a595-b42476db18ad') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'b15abc28-e373-59a5-a595-b42476db18ad', v_main_center, '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'Received', 10, 0,
        1350.0000, 13500.00, '132cfe54-1687-5665-8ca0-1b4204aaa27f', '8ea5889f-e1ea-5661-81ef-fd101c6da9e6', 'PUR-SEED-0006', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e98603d4-8be5-5e01-842b-2e3c699fac66') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e98603d4-8be5-5e01-842b-2e3c699fac66', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Received', 10, 0,
        980.0000, 9800.00, '132cfe54-1687-5665-8ca0-1b4204aaa27f', '65535c1e-6a9b-57a2-8233-1a96e9ad7e6e', 'PUR-SEED-0006', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-17T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '019dbb13-7ab2-5f7c-9a68-c063ab0a2490') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '019dbb13-7ab2-5f7c-9a68-c063ab0a2490', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Received', 18, 0,
        1250.0000, 22500.00, '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'e34c77a5-4ee7-50f3-baf9-a2930f0afdc6', 'PUR-SEED-0007', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'bd92d47a-d020-5865-bd8f-ece70f2820af') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bd92d47a-d020-5865-bd8f-ece70f2820af', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Received', 10, 0,
        2100.0000, 21000.00, '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', 'aa8f5b2d-b9a7-5b57-a8d5-8ef7e0430cf1', 'PUR-SEED-0007', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e2f93249-3336-52dc-a13a-f33ee834f72d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e2f93249-3336-52dc-a13a-f33ee834f72d', v_main_center, 'c97f4d13-18bc-5dfe-b2ee-731fc6242550', 'Received', 3, 0,
        160.0000, 480.00, '3b0c829f-ca14-5392-ae8c-7aed78d1cdaa', '5b0847ec-508f-50bf-b4ec-31f0d4073cf5', 'PUR-SEED-0007', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '960cfb46-5c33-59c3-a013-f1433263fe69') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '960cfb46-5c33-59c3-a013-f1433263fe69', v_main_center, '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'Received', 18, 0,
        2184.0000, 39312.00, '128ed4e9-2d03-56d6-84a1-0f24f4925228', 'd84f5022-b3aa-5a13-af99-c62400afe05b', 'PUR-SEED-0008', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'fed3f161-4164-58b5-9f94-e4fada80efb8') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'fed3f161-4164-58b5-9f94-e4fada80efb8', v_main_center, '35e193a9-67bd-5144-b0dd-cb67f56965c9', 'Received', 10, 0,
        694.4000, 6944.00, '128ed4e9-2d03-56d6-84a1-0f24f4925228', 'c000fe12-3f89-5aaa-86f7-3a48ed783841', 'PUR-SEED-0008', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '5ca03f44-4751-5720-9071-67fd2eedb0e3') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5ca03f44-4751-5720-9071-67fd2eedb0e3', v_main_center, '5ec36ed8-76df-5aa9-b94f-4a40d8564021', 'Received', 3, 0,
        173.6000, 520.80, '128ed4e9-2d03-56d6-84a1-0f24f4925228', 'd9d011cb-c002-5559-9bcc-0d9aefac2002', 'PUR-SEED-0008', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-25T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'fe0fb2fe-bd46-5c0c-b0fd-68209d984d54') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'fe0fb2fe-bd46-5c0c-b0fd-68209d984d54', v_main_center, '3a0bf342-311b-521c-a237-f3474de4fc29', 'Received', 18, 0,
        90.0000, 1620.00, '68c83d18-4725-56f6-b499-79f3936bc145', '38a1d042-99ac-56ff-a0ad-f85bf7a37a9e', 'PUR-SEED-0009', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '169d93e1-f066-5ad3-8b24-5a308be7c4e4') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '169d93e1-f066-5ad3-8b24-5a308be7c4e4', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Received', 10, 0,
        95.0000, 950.00, '68c83d18-4725-56f6-b499-79f3936bc145', 'b61875d7-725c-56b7-bf33-6ccf7f0d0618', 'PUR-SEED-0009', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'c46f5aa3-636a-54b3-95e3-84c4f94c3be2') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c46f5aa3-636a-54b3-95e3-84c4f94c3be2', v_main_center, '2f4d3722-f0b6-5363-9d4c-3cd9a34502b0', 'Received', 3, 0,
        320.0000, 960.00, '68c83d18-4725-56f6-b499-79f3936bc145', 'c083d398-7420-556e-9a67-02c2cad74047', 'PUR-SEED-0009', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-29T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '3d0fb1c5-9861-5061-8c21-5bf8775e9eea') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '3d0fb1c5-9861-5061-8c21-5bf8775e9eea', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Received', 18, 0,
        360.0000, 6480.00, 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', '77d62fc6-a94a-5724-80c0-950c77f4faa8', 'PUR-SEED-0010', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'eecf6f24-a24f-5c7a-81f7-e810520f78d2') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'eecf6f24-a24f-5c7a-81f7-e810520f78d2', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Received', 10, 0,
        280.0000, 2800.00, 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', '4019824c-5095-5527-be26-56602f665362', 'PUR-SEED-0010', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'c2830974-c900-5599-b057-bb7e32cf24fd') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c2830974-c900-5599-b057-bb7e32cf24fd', v_main_center, '8a3d17e2-8918-524b-b36a-eb2abf418b60', 'Received', 3, 0,
        240.0000, 720.00, 'e0b81858-069c-54ba-a6f8-8c7b8e2cfe3f', 'b57c8990-56eb-5b37-844c-102ec75fd6ea', 'PUR-SEED-0010', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '251f61db-8153-5b5a-a660-0acbc79e116f') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '251f61db-8153-5b5a-a660-0acbc79e116f', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Received', 18, 0,
        240.0000, 4320.00, '9968247c-6a4a-52b2-9e6f-943ba42bd738', '851aebd9-331a-578c-9b72-f142d84eb7ae', 'PUR-SEED-0011', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '8fcbbf0d-8667-5e55-b1a6-93524bdc52a6') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8fcbbf0d-8667-5e55-b1a6-93524bdc52a6', v_main_center, '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Received', 10, 0,
        390.0000, 3900.00, '9968247c-6a4a-52b2-9e6f-943ba42bd738', '7efdb4cb-26d1-51b8-8570-106c5196913a', 'PUR-SEED-0011', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '67ec2a3b-c4ce-56e2-92ae-b6766e6d9d7d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '67ec2a3b-c4ce-56e2-92ae-b6766e6d9d7d', v_main_center, '6ed6c400-8e18-5da4-8f7a-614628aff161', 'Received', 3, 0,
        290.0000, 870.00, '9968247c-6a4a-52b2-9e6f-943ba42bd738', '3249891e-3ad0-5f1e-9ec5-d6ef6c5eddbf', 'PUR-SEED-0011', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-06T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '096a7455-e6ec-535c-b503-7530250ec507') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '096a7455-e6ec-535c-b503-7530250ec507', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Received', 18, 0,
        47.2500, 850.50, 'f50fb549-aab0-5177-9b59-701c0d7f46f4', '893749ae-cac2-52a8-8b87-23203ce47436', 'PUR-SEED-0012', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '5340a0bb-ace3-5434-9d9e-65a0e640b21e') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5340a0bb-ace3-5434-9d9e-65a0e640b21e', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Received', 10, 0,
        918.4000, 9184.00, 'f50fb549-aab0-5177-9b59-701c0d7f46f4', 'ab1d82db-1e51-5eb3-8496-9a74f43cd6d3', 'PUR-SEED-0012', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e41a717f-e154-5cc7-9e15-52788fd6c45f') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e41a717f-e154-5cc7-9e15-52788fd6c45f', v_main_center, '2fd901ae-cc3c-541c-81d7-6ba898134f5a', 'Received', 3, 0,
        365.8000, 1097.40, 'f50fb549-aab0-5177-9b59-701c0d7f46f4', 'bbe25268-4fac-5b23-b3b3-67f97d9c5f21', 'PUR-SEED-0012', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-10T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'ea59a06b-1af9-56ac-beb3-3ae3433811be') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'ea59a06b-1af9-56ac-beb3-3ae3433811be', v_main_center, 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Received', 18, 0,
        55.0000, 990.00, '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', '0242ef0b-b68c-52e0-ad37-6f317ddb3cd3', 'PUR-SEED-0013', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '634606b5-fc70-5e7d-91c9-4e6502f788b4') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '634606b5-fc70-5e7d-91c9-4e6502f788b4', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Received', 10, 0,
        460.0000, 4600.00, '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', '120d2390-82c9-56bc-a5db-24b08f361f29', 'PUR-SEED-0013', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '4272a1e3-2f6b-51a6-b235-fb9d4b1368e1') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4272a1e3-2f6b-51a6-b235-fb9d4b1368e1', v_main_center, '2aca2a35-421c-5d34-a191-7e7edce75fdb', 'Received', 3, 0,
        65.0000, 195.00, '4211170d-28b3-5a1c-b5c5-17f06ba32a8e', 'c4054530-16e1-5a28-b81f-26624fc0614e', 'PUR-SEED-0013', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '9dcf25cc-172e-5868-8e44-06a08b976a7e') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '9dcf25cc-172e-5868-8e44-06a08b976a7e', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Received', 18, 0,
        85.0000, 1530.00, 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'dc0f6372-2f7a-5f31-bfed-3f479034b3ef', 'PUR-SEED-0014', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '4df6a879-bd1b-5344-8d66-9d3d0a37f177') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4df6a879-bd1b-5344-8d66-9d3d0a37f177', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Received', 10, 0,
        1650.0000, 16500.00, 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'c0d2fa3c-4eb5-5c90-925b-2572f27b4ffb', 'PUR-SEED-0014', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '500e1d42-3d04-5307-8eca-a171119c6a0b') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '500e1d42-3d04-5307-8eca-a171119c6a0b', v_main_center, '300fcc50-4c8f-53a1-bc95-4fbf0383477c', 'Received', 3, 0,
        140.0000, 420.00, 'cccc679e-a28d-52c4-b116-6f845693e1a9', 'e7ff4231-b4f1-5007-8a08-079b4ab96dcf', 'PUR-SEED-0014', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-18T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '24502016-b0ca-5e8d-afe9-cb3c8424514b') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '24502016-b0ca-5e8d-afe9-cb3c8424514b', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Received', 18, 0,
        120.0000, 2160.00, 'b8131a8d-9e2a-5a5b-b940-44c3526846be', '11be5f0c-ff5e-5351-bcc8-89f782c63a99', 'PUR-SEED-0015', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'bcd67b44-fa37-5a7d-80e8-6931d0dae47a') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bcd67b44-fa37-5a7d-80e8-6931d0dae47a', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Received', 10, 0,
        240.0000, 2400.00, 'b8131a8d-9e2a-5a5b-b940-44c3526846be', '46829b19-359c-57c2-99ef-1880a9e28c42', 'PUR-SEED-0015', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'cacd36af-f952-57b7-ade2-38fff21e4cb3') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'cacd36af-f952-57b7-ade2-38fff21e4cb3', v_main_center, '6ad34522-39b5-511f-aa89-6c1f30e8b40a', 'Received', 3, 0,
        950.0000, 2850.00, 'b8131a8d-9e2a-5a5b-b940-44c3526846be', '83955382-afed-53cd-b799-1f4f425f34e4', 'PUR-SEED-0015', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'd93496b8-415b-5f43-b409-b7c181fdbf1a') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd93496b8-415b-5f43-b409-b7c181fdbf1a', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Received', 10, 0,
        171.1000, 1711.00, '47ba6d17-c714-50cf-9682-8951d4a0789a', '293bf90f-72d0-5e48-908a-0260b9aa81f1', 'PUR-SEED-0016', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '5fc6eed8-14ff-571e-a050-c04bd28658db') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5fc6eed8-14ff-571e-a050-c04bd28658db', v_main_center, '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'Received', 10, 0,
        347.2000, 3472.00, '47ba6d17-c714-50cf-9682-8951d4a0789a', '64adc6c9-90cd-5df6-b9b9-9cbb5142c614', 'PUR-SEED-0016', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '4b93c6b3-1fef-5cdb-9cdd-e937b0d18a3a') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4b93c6b3-1fef-5cdb-9cdd-e937b0d18a3a', v_main_center, 'd06891f9-e556-52fd-8653-18f095bbaf8d', 'Received', 3, 0,
        604.8000, 1814.40, '47ba6d17-c714-50cf-9682-8951d4a0789a', '7d2f50c8-6e83-5e1d-879d-bc01c5b65f17', 'PUR-SEED-0016', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-26T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '97194663-747e-5b2c-907a-c4c8fa49d0da') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '97194663-747e-5b2c-907a-c4c8fa49d0da', v_main_center, 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Received', 10, 0,
        165.0000, 1650.00, '13f28592-1614-58a6-ab94-8eefe7687902', '3364ce2d-9443-5b01-a38d-f445141fefef', 'PUR-SEED-0017', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '1fc0535e-82ab-53ef-b08d-567510371fa6') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1fc0535e-82ab-53ef-b08d-567510371fa6', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'Received', 10, 0,
        480.0000, 4800.00, '13f28592-1614-58a6-ab94-8eefe7687902', '1b8c73dd-6faa-58ce-a392-4f11c5a048d7', 'PUR-SEED-0017', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '93ce61cc-bace-5100-a901-d2613ccf56d7') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '93ce61cc-bace-5100-a901-d2613ccf56d7', v_main_center, '938be949-fcb4-57df-9bfc-1bfef556ee6c', 'Received', 3, 0,
        120.0000, 360.00, '13f28592-1614-58a6-ab94-8eefe7687902', 'fd373e07-ceb1-5571-9daa-0d398f7f8dc8', 'PUR-SEED-0017', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-30T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '9f9cfcb2-5eef-5773-85b5-c353039afe4d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '9f9cfcb2-5eef-5773-85b5-c353039afe4d', v_main_center, 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 'Received', 12, 0,
        962.5000, 11550.00, '2b45019e-fc08-5dff-b8fc-28e9207afddc', 'b77ac81e-b680-58e3-91f4-8a5e9ecd7cb8', 'PUR-SEED-0018', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-03T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'd987017b-feeb-502d-9643-e4f725bc8c47') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd987017b-feeb-502d-9643-e4f725bc8c47', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Received', 6, 0,
        1072.0333, 6432.20, '2b45019e-fc08-5dff-b8fc-28e9207afddc', 'ee9efd6b-eeb3-5806-842f-719826396277', 'PUR-SEED-0018', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-03T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'f39f2d84-256c-5dd5-a741-4e20abdebc31') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f39f2d84-256c-5dd5-a741-4e20abdebc31', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Received', 12, 0,
        836.0000, 10032.00, '4739f511-8d49-5519-8250-10a10249af15', '4f87be68-0f6d-51d9-88ff-a0fc8f617849', 'PUR-SEED-0019', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-07T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'd1ffc689-21f0-5c53-b164-2993fd890ac8') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd1ffc689-21f0-5c53-b164-2993fd890ac8', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Received', 6, 0,
        1595.0000, 9570.00, '4739f511-8d49-5519-8250-10a10249af15', '8dfe6c73-d783-5b08-9695-21bfa994ae5f', 'PUR-SEED-0019', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-07T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '3c0ce98a-8186-5bad-b90d-faf4e43c2912') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '3c0ce98a-8186-5bad-b90d-faf4e43c2912', v_main_center, '61eb4d2c-0755-524a-9879-a43690432645', 'Received', 12, 0,
        418.8800, 5026.56, '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', '4a541847-6fec-5f95-9d94-6975349f4985', 'PUR-SEED-0020', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '4e52d09b-a2b1-572f-aa29-2c76633595ae') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4e52d09b-a2b1-572f-aa29-2c76633595ae', v_main_center, '10baa4b3-114a-5446-9848-11c0276f3e55', 'Received', 6, 0,
        1142.2400, 6853.44, '21aa8a81-ee78-53e5-b098-f9e59b4c38bf', '0e9d7925-3e27-5feb-8057-96b8f70b48c4', 'PUR-SEED-0020', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '59c9ee36-6197-5a9d-be87-88e1ae5dc32d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '59c9ee36-6197-5a9d-be87-88e1ae5dc32d', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Received', 12, 0,
        186.6075, 2239.29, '6f4e09df-6690-5a37-96ca-3c7ffc765966', '3c29c847-c5c2-53b4-8dee-29f495a925f3', 'PUR-SEED-0021', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '5529499f-b295-582d-a4aa-5c0b1e35852f') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5529499f-b295-582d-a4aa-5c0b1e35852f', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Received', 6, 0,
        913.5600, 5481.36, '6f4e09df-6690-5a37-96ca-3c7ffc765966', 'abaa9952-6b67-56b7-add3-d0823b8c3335', 'PUR-SEED-0021', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '612f1aac-7022-500d-9781-1c45836ce6c3') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '612f1aac-7022-500d-9781-1c45836ce6c3', v_main_center, 'a5ae0317-bd66-5fda-9789-ed92f18cff17', 'Received', 12, 0,
        748.0000, 8976.00, '04c6e6e8-0978-5248-969d-71a769aabf8f', '6dab5564-473d-5deb-beea-942b31c11cc5', 'PUR-SEED-0022', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'a3c88b84-3b80-5b05-b813-3a68437082e8') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a3c88b84-3b80-5b05-b813-3a68437082e8', v_main_center, '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'Received', 6, 0,
        1485.0000, 8910.00, '04c6e6e8-0978-5248-969d-71a769aabf8f', '2e5a3f64-a8db-591c-b452-84b9be0dab83', 'PUR-SEED-0022', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '7da95702-0393-5649-8d11-5aa805c0dfca') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '7da95702-0393-5649-8d11-5aa805c0dfca', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Received', 12, 0,
        979.0000, 11748.00, 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', '1294d3b4-c441-57a1-a909-43f8f5018327', 'PUR-SEED-0023', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-23T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'fa3fe8b7-c5c6-5bc0-92c8-51d7e3089fba') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'fa3fe8b7-c5c6-5bc0-92c8-51d7e3089fba', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Received', 6, 0,
        2310.0000, 13860.00, 'c24fd6b0-9063-5fb9-8484-b8d3b4b8a942', '36daecdc-bd2a-5387-bf0e-78193582eb44', 'PUR-SEED-0023', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-23T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '7b0d43b8-416e-5bcc-a1e4-159022ec62c6') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '7b0d43b8-416e-5bcc-a1e4-159022ec62c6', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Received', 12, 0,
        1375.0000, 16500.00, '1ce012bd-1f21-5205-881f-03fef5424418', '8294f290-c270-5664-b658-56b5a0556daf', 'PUR-SEED-0024', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-27T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '56ae251b-64d9-5602-9a64-e26be8c81bed') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '56ae251b-64d9-5602-9a64-e26be8c81bed', v_main_center, '35e193a9-67bd-5144-b0dd-cb67f56965c9', 'Received', 6, 0,
        682.0000, 4092.00, '1ce012bd-1f21-5205-881f-03fef5424418', '501b35a9-d630-500f-81dc-df96cfdfb8f5', 'PUR-SEED-0024', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-27T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '8f777fe6-c061-50c7-946f-3b0854650606') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8f777fe6-c061-50c7-946f-3b0854650606', v_main_center, '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'Received', 12, 0,
        2145.0000, 25740.00, 'a4dc8db7-2588-5fca-9dff-afe43826c2f2', 'df60744f-dbcf-5dc1-bfc6-0d7b6878cc6e', 'PUR-SEED-0025', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-01T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '9cf63d14-a255-5757-b2ca-05ccd4bf4f29') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '9cf63d14-a255-5757-b2ca-05ccd4bf4f29', v_main_center, '3a0bf342-311b-521c-a237-f3474de4fc29', 'Received', 12, 0,
        99.0000, 1188.00, 'a7d2fff1-459e-513f-a07e-f814d0ddf0db', '345646ba-b0c7-599c-adc7-0990d10fea88', 'PUR-SEED-0026', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-05T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '33f401fb-295b-5d78-95ce-b1f21e79cd71') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '33f401fb-295b-5d78-95ce-b1f21e79cd71', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Received', 12, 0,
        353.5717, 4242.86, '47da6b92-fb5a-594d-a4a7-ce648de8872a', '77058556-5c04-56f2-9a1d-551d10fa4429', 'PUR-SEED-0027', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-09T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '534c4dad-8f1e-520f-85b7-202abfd2c178') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '534c4dad-8f1e-520f-85b7-202abfd2c178', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Received', 12, 0,
        295.6800, 3548.16, 'f0df0698-b258-5b72-9802-2994249816d6', 'b64a04ce-aba1-5a8c-814d-616519225556', 'PUR-SEED-0028', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-13T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'f21893ef-11fd-5c19-8526-c3052bd1f35c') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f21893ef-11fd-5c19-8526-c3052bd1f35c', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Received', 12, 0,
        49.5000, 594.00, '9ee5ab5f-a574-572b-a169-bc492088d6d8', 'a2b9fb98-176d-59c9-b467-bec2ee73c2a6', 'PUR-SEED-0029', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '6f0e7a2f-57d0-5e97-8ed2-ec41754f962e') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '6f0e7a2f-57d0-5e97-8ed2-ec41754f962e', v_main_center, 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Received', 12, 0,
        57.6192, 691.43, 'f2f77864-d051-50e6-915e-164e532fd006', '2fe29971-e858-5786-97ff-610c0a6eff9c', 'PUR-SEED-0030', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = 'e8d520f0-7ea3-53ca-80b2-7b6b06edbc5e') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e8d520f0-7ea3-53ca-80b2-7b6b06edbc5e', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Received', 12, 0,
        93.5000, 1122.00, '7973c6d4-32c7-5b71-93f2-16ea44e44a90', '9c54b0ac-2794-5e7a-9c9b-fb85a6d37752', 'PUR-SEED-0031', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-25T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '3896241b-205d-5b40-b5b4-355f301cda1c') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '3896241b-205d-5b40-b5b4-355f301cda1c', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Received', 12, 0,
        147.8400, 1774.08, '4c47b438-b4a8-52fa-91be-a4d2515b3c22', 'e8552a1b-c17c-55fc-8048-130508bdb83f', 'PUR-SEED-0032', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-29T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '1fcf688d-ffac-5257-a3b6-233f8e62b14d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1fcf688d-ffac-5257-a3b6-233f8e62b14d', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Received', 6, 0,
        135.1700, 811.02, 'ac66fb4d-f215-505e-9f5d-08f4f9bdef7d', '341f2df1-7b77-5964-84e4-f0cb0043fd2f', 'PUR-SEED-0033', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-02T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '25811077-e23c-5f2c-a5f6-44066745e48d') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '25811077-e23c-5f2c-a5f6-44066745e48d', v_main_center, 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Received', 6, 0,
        181.5000, 1089.00, '38ba12ec-98db-563b-8703-7c96ebcb49a3', 'be7e6640-fff5-52ae-894f-ac5352becb1f', 'PUR-SEED-0034', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-06T11:00:00+05:30'::timestamptz
    );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.InventoryTransactions WHERE Id = '6e4aa8e9-882f-5c13-8d55-f586eafccea2') THEN
    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, PurchaseId, PurchaseItemId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '6e4aa8e9-882f-5c13-8d55-f586eafccea2', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Received', 6, 0,
        198.0000, 1188.00, 'f905e1ac-9c0f-5912-8d74-9645b373a88d', '5aabbeea-ceac-50a8-a1f0-f3246e2a4fa3', 'PUR-SEED-0035', 'Seeded purchase receipt', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-10T11:00:00+05:30'::timestamptz
    );
    END IF;

    -- Set initial WAC, TotalInventoryValue, ValuationStatus & LowStockThreshold
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 973.0000, TotalInventoryValue = 29190.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 790.4000, TotalInventoryValue = 23712.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 371.5520, TotalInventoryValue = 11146.56, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '61eb4d2c-0755-524a-9879-a43690432645';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 202.3230, TotalInventoryValue = 6069.69, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '42451a74-1791-56ae-86d0-182750052a3c';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 707.2000, TotalInventoryValue = 21216.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a5ae0317-bd66-5fda-9789-ed92f18cff17';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 925.6000, TotalInventoryValue = 27768.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '49b3d96f-d118-5dc3-846a-1ee5a84562b7';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1300.0000, TotalInventoryValue = 39000.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b3659d0b-168c-5c87-89df-b08d66e7df76';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 2168.4000, TotalInventoryValue = 65052.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '324e4106-e37f-57d1-9efb-3ec3dc184e78';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 93.6000, TotalInventoryValue = 2808.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '3a0bf342-311b-521c-a237-f3474de4fc29';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 357.4287, TotalInventoryValue = 10722.86, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'cbe07411-9b63-5e84-951a-b9e52fe9eb94';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 262.2720, TotalInventoryValue = 7868.16, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '8caa126d-744d-543b-9d02-ad4e98cb7911';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 48.1500, TotalInventoryValue = 1444.50, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '016241b2-5c37-54f1-8573-28aa81d90b2a';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 56.0477, TotalInventoryValue = 1681.43, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b1036509-82c8-5cf6-851d-a12c7d9de112';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 88.4000, TotalInventoryValue = 2652.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '6f87c3a3-0b24-5f64-9a94-b376278a53ed';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 131.1360, TotalInventoryValue = 3934.08, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 157.6263, TotalInventoryValue = 2522.02, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '72b874cd-b074-5bf9-849d-4514244df569';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 171.1875, TotalInventoryValue = 2739.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c05d0962-740f-5c43-909f-4373da9e3b5f';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 186.7500, TotalInventoryValue = 2988.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '5525922f-3a73-5733-bd5f-6e9e6650c9d6';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1120.7625, TotalInventoryValue = 17932.20, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '96a89fab-96d1-56dd-a779-1772b0601268';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1504.3750, TotalInventoryValue = 24070.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1077.3400, TotalInventoryValue = 17237.44, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '10baa4b3-114a-5446-9848-11c0276f3e55';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 955.0850, TotalInventoryValue = 15281.36, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1400.6250, TotalInventoryValue = 22410.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '746e1203-0c32-55f8-9582-5e3b9820f8b1';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 2178.7500, TotalInventoryValue = 34860.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'f4228fcf-45a3-5647-8e45-074218689bd7';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 689.7500, TotalInventoryValue = 11036.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '35e193a9-67bd-5144-b0dd-cb67f56965c9';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 95.0000, TotalInventoryValue = 950.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'ac13cda2-ade5-5591-bac4-7e80c79e4252';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 280.0000, TotalInventoryValue = 2800.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 390.0000, TotalInventoryValue = 3900.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '3d9bff02-d106-52f0-9061-a19cce709ff0';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 918.4000, TotalInventoryValue = 9184.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 460.0000, TotalInventoryValue = 4600.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '0e68cf8c-a92e-55d8-b988-bf59058edef2';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 1650.0000, TotalInventoryValue = 16500.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b5febd91-02c0-5383-ac21-18fa03423b50';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 240.0000, TotalInventoryValue = 2400.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 347.2000, TotalInventoryValue = 3472.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '869dc8b8-f976-573a-9d5d-dc5641d34b07';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 480.0000, TotalInventoryValue = 4800.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '841811d0-cc80-57d7-9519-170f22a77438';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 720.0000, TotalInventoryValue = 7200.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 230.0000, TotalInventoryValue = 2300.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '95293448-aa67-53bc-9d84-6bb4a162197d';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 260.0000, TotalInventoryValue = 2600.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '40f6dc26-a83e-5119-8724-546e61894e95';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 212.4000, TotalInventoryValue = 2124.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '3b5a01d6-ad07-5f4b-8d7c-241c6b167375';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 340.0000, TotalInventoryValue = 3400.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '282a52e2-2d32-5886-bd83-06cb00cb701d';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 980.0000, TotalInventoryValue = 9800.00, ValuationStatus = 'Known', ReorderThreshold = 5
    WHERE ServiceCenterId = v_main_center AND ProductId = '54d130ba-80e7-5d43-ae89-09b2ad0baa04';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 160.0000, TotalInventoryValue = 480.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c97f4d13-18bc-5dfe-b2ee-731fc6242550';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 173.6000, TotalInventoryValue = 520.80, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '5ec36ed8-76df-5aa9-b94f-4a40d8564021';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 320.0000, TotalInventoryValue = 960.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '2f4d3722-f0b6-5363-9d4c-3cd9a34502b0';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 240.0000, TotalInventoryValue = 720.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '8a3d17e2-8918-524b-b36a-eb2abf418b60';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 290.0000, TotalInventoryValue = 870.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '6ed6c400-8e18-5da4-8f7a-614628aff161';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 365.8000, TotalInventoryValue = 1097.40, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '2fd901ae-cc3c-541c-81d7-6ba898134f5a';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 65.0000, TotalInventoryValue = 195.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '2aca2a35-421c-5d34-a191-7e7edce75fdb';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 140.0000, TotalInventoryValue = 420.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '300fcc50-4c8f-53a1-bc95-4fbf0383477c';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 950.0000, TotalInventoryValue = 2850.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '6ad34522-39b5-511f-aa89-6c1f30e8b40a';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 604.8000, TotalInventoryValue = 1814.40, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = 'd06891f9-e556-52fd-8653-18f095bbaf8d';
    UPDATE public.ServiceCenterInventory
    SET AverageUnitCost = 120.0000, TotalInventoryValue = 360.00, ValuationStatus = 'Known', ReorderThreshold = 4
    WHERE ServiceCenterId = v_main_center AND ProductId = '938be949-fcb4-57df-9bfc-1bfef556ee6c';
END $$;
COMMIT;
