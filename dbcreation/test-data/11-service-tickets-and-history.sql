-- =============================================================================
-- 11-service-tickets-and-history.sql: 150 Tickets, Services, Parts, Usage Events & History
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
    v_st_new UUID; v_st_asgn UUID; v_st_prog UUID; v_st_hold UUID;
    v_st_qc UUID; v_st_ready UUID; v_st_comp UUID; v_st_canc UUID;
    v_prio_low UUID; v_prio_med UUID; v_prio_high UUID;
    v_acc_inv UUID; v_acc_wip UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';
    SELECT Id INTO STRICT v_st_new FROM public.Statuses WHERE Name = 'New';
    SELECT Id INTO STRICT v_st_asgn FROM public.Statuses WHERE Name = 'Assigned';
    SELECT Id INTO STRICT v_st_prog FROM public.Statuses WHERE Name = 'In Progress';
    SELECT Id INTO STRICT v_st_hold FROM public.Statuses WHERE Name = 'On Hold';
    SELECT Id INTO STRICT v_st_qc FROM public.Statuses WHERE Name = 'Quality Check';
    SELECT Id INTO STRICT v_st_ready FROM public.Statuses WHERE Name = 'Ready for Collection';
    SELECT Id INTO STRICT v_st_comp FROM public.Statuses WHERE Name = 'Completed';
    SELECT Id INTO STRICT v_st_canc FROM public.Statuses WHERE Name = 'Cancelled';
    SELECT Id INTO STRICT v_prio_low FROM public.Priorities WHERE Name = 'Low';
    SELECT Id INTO STRICT v_prio_med FROM public.Priorities WHERE Name = 'Medium';
    SELECT Id INTO STRICT v_prio_high FROM public.Priorities WHERE Name = 'High';
    SELECT Id INTO STRICT v_acc_inv FROM public.Accounts WHERE Code = '1200';
    SELECT Id INTO STRICT v_acc_wip FROM public.Accounts WHERE Code = '1250';
    PERFORM set_config('app.current_user_id', '7745ec40-f812-5749-99fe-08ad50991a8d', true);


    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '9180abd2-114a-5d95-abd4-7c8e097a057a') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '9180abd2-114a-5d95-abd4-7c8e097a057a', 'TKT-SEED-0001', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #1 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-10T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('fce7e303-cbbc-5a82-897b-c4f710b79384', '9180abd2-114a-5d95-abd4-7c8e097a057a', 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', 'Basic Tune-Up', 349.00, 1, 0.00, 349.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('003d223b-ea24-56e7-be20-96bed255701a', '9180abd2-114a-5d95-abd4-7c8e097a057a', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('51a264c3-96e5-58f6-b9f8-db7f9bdf3221', '9180abd2-114a-5d95-abd4-7c8e097a057a', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-10T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 789.42,
        StartedAt = '2026-07-10T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-10T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-10T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '9180abd2-114a-5d95-abd4-7c8e097a057a' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a3eed801-c17e-5bcb-81cb-d9c6ec51ef09', '9180abd2-114a-5d95-abd4-7c8e097a057a', '324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 789.42,
        'Visit #1 service for Trek Marlin 7 Gen 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-10T13:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Marlin 7 Gen 3', 'FF-SN-2024-0001', 'Senthil Kumar', 'Senthil Kumar', '2026-07-10T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'aece1d1a-b3a8-5538-a228-faf439efd86b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'aece1d1a-b3a8-5538-a228-faf439efd86b', 'TKT-SEED-0002', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #2 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-11T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('2337e631-9972-5d70-b7f7-c2765d9c23f6', 'aece1d1a-b3a8-5538-a228-faf439efd86b', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b', 'aece1d1a-b3a8-5538-a228-faf439efd86b', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 340.00, 1, 0.00, 340.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'dac2f7e4-3a0a-5672-8641-fc007367017b', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'ConsumedInTicket', -1, 0,
        202.3230, 202.32, 'aece1d1a-b3a8-5538-a228-faf439efd86b', '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b', 'TKT-SEED-0002', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'dac2f7e4-3a0a-5672-8641-fc007367017b' WHERE Id = '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6cf1fd2d-472b-59d8-91c3-e05472b603ec', v_main_center, 'JE-WIP-TKT-SEED-0002-1', '2026-08-11'::date, 'TicketPartUsage', '8d45668b-3ac7-5acb-ba95-0262312372cb', 'WIP TKT-SEED-0002 FF-CHN-SS', 202.32, 202.32, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dd536006-1dde-5c0b-9893-b4f9e6a07349', '6cf1fd2d-472b-59d8-91c3-e05472b603ec', 1, v_acc_wip, 202.32, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5fb376e2-76a6-55f9-b190-8bea06f3bfe9', '6cf1fd2d-472b-59d8-91c3-e05472b603ec', 2, v_acc_inv, 0.00, 202.32, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7d3324d6-29d7-5a2d-92fe-47cf8637bdd8', '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b', 'aece1d1a-b3a8-5538-a228-faf439efd86b', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '8d45668b-3ac7-5acb-ba95-0262312372cb', '9cfcbc7c-bb6e-5ddd-a375-9ca56bddf64b', 'aece1d1a-b3a8-5538-a228-faf439efd86b', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 1, 'dac2f7e4-3a0a-5672-8641-fc007367017b',
        202.3230, 202.32, 'Known', '6cf1fd2d-472b-59d8-91c3-e05472b603ec', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0002-0', 'hash-TKT-SEED-0002-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('22215f86-3038-5016-a6c0-9859552c2304', 'aece1d1a-b3a8-5538-a228-faf439efd86b', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-11T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1028.62,
        StartedAt = '2026-08-11T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-11T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-11T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'aece1d1a-b3a8-5538-a228-faf439efd86b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'fce164e1-b603-5e63-ae12-2d1ab6bc7690', 'aece1d1a-b3a8-5538-a228-faf439efd86b', '324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 1028.62,
        'Visit #2 service for Trek Marlin 7 Gen 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-11T14:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Marlin 7 Gen 3', 'FF-SN-2024-0001', 'Murugan Selvam', 'Murugan Selvam', '2026-08-11T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '25af821e-b8da-5421-afa9-1388b5636505') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '25af821e-b8da-5421-afa9-1388b5636505', 'TKT-SEED-0003', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #3 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-12T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('cfc64ec9-1385-5ef4-b656-b7468481f21d', '25af821e-b8da-5421-afa9-1388b5636505', '4a101f91-beee-5d84-9646-12b6d2fa398c', 'Mechanical Brake Adjustment', 220.00, 1, 0.00, 220.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4e865c0b-1768-506d-ba0c-31277be89476', '25af821e-b8da-5421-afa9-1388b5636505', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ea986bdd-91b6-50ab-8a91-4397c7c0d328', '25af821e-b8da-5421-afa9-1388b5636505', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '74017d03-f7f4-5eda-82a5-270967e7dc09', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, '25af821e-b8da-5421-afa9-1388b5636505', 'ea986bdd-91b6-50ab-8a91-4397c7c0d328', 'TKT-SEED-0003', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '74017d03-f7f4-5eda-82a5-270967e7dc09' WHERE Id = 'ea986bdd-91b6-50ab-8a91-4397c7c0d328';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8644bce8-7547-50db-b11e-b317725de6e6', v_main_center, 'JE-WIP-TKT-SEED-0003-1', '2026-09-12'::date, 'TicketPartUsage', '04974e1f-d351-5797-b29c-16bc33619e51', 'WIP TKT-SEED-0003 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('69d9be3b-eb21-5261-a61b-a981520932e4', '8644bce8-7547-50db-b11e-b317725de6e6', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('924c521f-bc49-5e79-a12b-4a3218199b23', '8644bce8-7547-50db-b11e-b317725de6e6', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('abcfb3bf-e4de-5a72-bbe9-5dfbb5b30193', 'ea986bdd-91b6-50ab-8a91-4397c7c0d328', '25af821e-b8da-5421-afa9-1388b5636505', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '04974e1f-d351-5797-b29c-16bc33619e51', 'ea986bdd-91b6-50ab-8a91-4397c7c0d328', '25af821e-b8da-5421-afa9-1388b5636505', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, '74017d03-f7f4-5eda-82a5-270967e7dc09',
        1300.0000, 1300.00, 'Known', '8644bce8-7547-50db-b11e-b317725de6e6', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0003-0', 'hash-TKT-SEED-0003-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('e329439b-96c8-58a2-8e5c-ceb039c1ca52', '25af821e-b8da-5421-afa9-1388b5636505', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-12T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2905.42,
        StartedAt = '2026-09-12T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-12T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-12T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '25af821e-b8da-5421-afa9-1388b5636505' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '9905c035-4758-5f5e-bada-c770bdba47cf', '25af821e-b8da-5421-afa9-1388b5636505', '324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2905.42,
        'Visit #3 service for Trek Marlin 7 Gen 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-12T15:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Marlin 7 Gen 3', 'FF-SN-2024-0001', 'Prakash Rajan', 'Prakash Rajan', '2026-09-12T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '34482879-1b7b-5462-bf41-63506f83a3fc') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '34482879-1b7b-5462-bf41-63506f83a3fc', 'TKT-SEED-0004', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #4 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-14T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('124d1c8f-74b7-5ede-bd24-7a845b3fbf53', '34482879-1b7b-5462-bf41-63506f83a3fc', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '9c92422a-8729-5ab9-9d28-8b6e74147343', '34482879-1b7b-5462-bf41-63506f83a3fc', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 650.00, 1, 0.00, 650.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '69cc2b37-7b37-58e5-b76f-143c58989b15', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'ConsumedInTicket', -1, 0,
        357.4287, 357.43, '34482879-1b7b-5462-bf41-63506f83a3fc', '9c92422a-8729-5ab9-9d28-8b6e74147343', 'TKT-SEED-0004', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '69cc2b37-7b37-58e5-b76f-143c58989b15' WHERE Id = '9c92422a-8729-5ab9-9d28-8b6e74147343';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('922d249c-8ff0-529b-9139-3a4fcaafe682', v_main_center, 'JE-WIP-TKT-SEED-0004-1', '2026-10-14'::date, 'TicketPartUsage', '531ebe93-2ebe-51b7-969a-735dc91f163b', 'WIP TKT-SEED-0004 FF-PAD-MET', 357.43, 357.43, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7d094eca-d260-5164-b028-79a042eeb5da', '922d249c-8ff0-529b-9139-3a4fcaafe682', 1, v_acc_wip, 357.43, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('66959c1f-e003-5dcc-bb82-4a5edb23890a', '922d249c-8ff0-529b-9139-3a4fcaafe682', 2, v_acc_inv, 0.00, 357.43, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('3b69f3e3-8a13-5a60-b528-3da9ebc4c6ed', '9c92422a-8729-5ab9-9d28-8b6e74147343', '34482879-1b7b-5462-bf41-63506f83a3fc', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '531ebe93-2ebe-51b7-969a-735dc91f163b', '9c92422a-8729-5ab9-9d28-8b6e74147343', '34482879-1b7b-5462-bf41-63506f83a3fc', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 1, '69cc2b37-7b37-58e5-b76f-143c58989b15',
        357.4287, 357.43, 'Known', '922d249c-8ff0-529b-9139-3a4fcaafe682', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0004-0', 'hash-TKT-SEED-0004-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '8cd568ba-c335-5e20-8757-12014116e767', '34482879-1b7b-5462-bf41-63506f83a3fc', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '57169402-d11f-52fc-ab04-e3ac595a4f93', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, '34482879-1b7b-5462-bf41-63506f83a3fc', '8cd568ba-c335-5e20-8757-12014116e767', 'TKT-SEED-0004', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '57169402-d11f-52fc-ab04-e3ac595a4f93' WHERE Id = '8cd568ba-c335-5e20-8757-12014116e767';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9fe9672b-355c-52b9-9255-90505ba90362', v_main_center, 'JE-WIP-TKT-SEED-0004-2', '2026-10-14'::date, 'TicketPartUsage', 'aad9b353-e9cc-5e26-92c9-3b0c39b661b3', 'WIP TKT-SEED-0004 FF-HSG-GER', 131.14, 131.14, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('570c5136-5edd-53eb-a277-2f844c6515c5', '9fe9672b-355c-52b9-9255-90505ba90362', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2324ecab-501b-5b75-8160-6f45dcbeac85', '9fe9672b-355c-52b9-9255-90505ba90362', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7faabcfa-6570-51cb-922a-da62b6099136', '8cd568ba-c335-5e20-8757-12014116e767', '34482879-1b7b-5462-bf41-63506f83a3fc', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'aad9b353-e9cc-5e26-92c9-3b0c39b661b3', '8cd568ba-c335-5e20-8757-12014116e767', '34482879-1b7b-5462-bf41-63506f83a3fc', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, '57169402-d11f-52fc-ab04-e3ac595a4f93',
        131.1360, 131.14, 'Known', '9fe9672b-355c-52b9-9255-90505ba90362', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0004-1', 'hash-TKT-SEED-0004-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('282f301a-4459-5793-b247-ad6c92b19d55', '34482879-1b7b-5462-bf41-63506f83a3fc', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-14T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1220.40,
        StartedAt = '2026-10-14T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-14T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-14T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '34482879-1b7b-5462-bf41-63506f83a3fc' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '05a7504d-e853-518a-8c71-80d34239421d', '34482879-1b7b-5462-bf41-63506f83a3fc', '324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1220.40,
        'Visit #4 service for Trek Marlin 7 Gen 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-14T16:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Marlin 7 Gen 3', 'FF-SN-2024-0001', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-14T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '068e587d-eaca-5391-ad7c-464f37609fd7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '068e587d-eaca-5391-ad7c-464f37609fd7', 'TKT-SEED-0005', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #5 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-15T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f9bb15d8-838f-5432-aa28-22985c84b6c1', '068e587d-eaca-5391-ad7c-464f37609fd7', '717421fa-dfc8-555e-ac75-4c56d29bf83b', 'Brake Rotor Truing & Alignment', 250.00, 1, 0.00, 250.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('c68b235e-4a42-5a6d-a0db-2459129d5604', '068e587d-eaca-5391-ad7c-464f37609fd7', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('19998dfd-691e-5a38-9cb1-710c55d7cc4e', '068e587d-eaca-5391-ad7c-464f37609fd7', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-15T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-11-15T14:15:00+05:30'::timestamptz
    WHERE Id = '068e587d-eaca-5391-ad7c-464f37609fd7';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4ddf9322-6dcc-55d5-8122-5230df84e035') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4ddf9322-6dcc-55d5-8122-5230df84e035', 'TKT-SEED-0006', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #6 service for Trek Marlin 7 Gen 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-17T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('79a71912-f0f1-5941-a600-415aa748b24f', '4ddf9322-6dcc-55d5-8122-5230df84e035', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '4d8edf0f-3999-5f7d-be6f-791cf6b475af', '4ddf9322-6dcc-55d5-8122-5230df84e035', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 260.00, 1, 0.00, 260.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '66048699-addf-5e88-9d38-b99587e4762e', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'ConsumedInTicket', -1, 0,
        157.6263, 157.63, '4ddf9322-6dcc-55d5-8122-5230df84e035', '4d8edf0f-3999-5f7d-be6f-791cf6b475af', 'TKT-SEED-0006', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '66048699-addf-5e88-9d38-b99587e4762e' WHERE Id = '4d8edf0f-3999-5f7d-be6f-791cf6b475af';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a1e3cbc5-03f1-5f21-a22b-6d73a2541f21', v_main_center, 'JE-WIP-TKT-SEED-0006-1', '2026-12-17'::date, 'TicketPartUsage', '8235bcff-967c-5aba-9ce6-df7755c706b2', 'WIP TKT-SEED-0006 FF-TUB-26', 157.63, 157.63, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a4421b65-3b88-599c-bfba-a64e4df8c529', 'a1e3cbc5-03f1-5f21-a22b-6d73a2541f21', 1, v_acc_wip, 157.63, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4affe61b-694f-5bb4-8efc-b72bd604360d', 'a1e3cbc5-03f1-5f21-a22b-6d73a2541f21', 2, v_acc_inv, 0.00, 157.63, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b676e707-b92b-5862-86eb-e9a155df1b75', '4d8edf0f-3999-5f7d-be6f-791cf6b475af', '4ddf9322-6dcc-55d5-8122-5230df84e035', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '8235bcff-967c-5aba-9ce6-df7755c706b2', '4d8edf0f-3999-5f7d-be6f-791cf6b475af', '4ddf9322-6dcc-55d5-8122-5230df84e035', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 1, '66048699-addf-5e88-9d38-b99587e4762e',
        157.6263, 157.63, 'Known', 'a1e3cbc5-03f1-5f21-a22b-6d73a2541f21', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0006-0', 'hash-TKT-SEED-0006-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('05c43896-ea60-5855-9368-c86e86f17645', '4ddf9322-6dcc-55d5-8122-5230df84e035', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-17T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 637.20,
        StartedAt = '2026-12-17T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-17T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-17T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '4ddf9322-6dcc-55d5-8122-5230df84e035' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f2d91cf7-2b01-5b8d-b365-b3160da249b4', '4ddf9322-6dcc-55d5-8122-5230df84e035', '324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 637.20,
        'Visit #6 service for Trek Marlin 7 Gen 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-17T18:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Marlin 7 Gen 3', 'FF-SN-2024-0001', 'Murugan Selvam', 'Murugan Selvam', '2026-12-17T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '13775e99-96c3-51f5-b9d8-48042a5dd905') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '13775e99-96c3-51f5-b9d8-48042a5dd905', 'TKT-SEED-0007', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #1 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-11T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bcbd8b1a-4002-5618-9ab3-e8fa3b11fad4', '13775e99-96c3-51f5-b9d8-48042a5dd905', '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', 'Gear Tuning & Derailleur Indexing', 299.00, 1, 0.00, 299.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('6355cf4d-0835-55f9-aa8d-77dda68406c7', '13775e99-96c3-51f5-b9d8-48042a5dd905', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'dc4a45ec-422e-5610-9acd-bb696dedf3e9', '13775e99-96c3-51f5-b9d8-48042a5dd905', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 1950.00, 1, 0.00, 1950.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5d7db60c-3a44-5517-87ea-69cc8c87c631', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'ConsumedInTicket', -1, 0,
        1120.7625, 1120.76, '13775e99-96c3-51f5-b9d8-48042a5dd905', 'dc4a45ec-422e-5610-9acd-bb696dedf3e9', 'TKT-SEED-0007', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5d7db60c-3a44-5517-87ea-69cc8c87c631' WHERE Id = 'dc4a45ec-422e-5610-9acd-bb696dedf3e9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7f164e9c-0673-58a6-b5ee-79fde416b7e8', v_main_center, 'JE-WIP-TKT-SEED-0007-1', '2026-07-11'::date, 'TicketPartUsage', '41519858-8991-5d09-a085-98ff56cba1e8', 'WIP TKT-SEED-0007 FF-TYR-700', 1120.76, 1120.76, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c9d0cb84-251e-5d81-953e-3d2de3a8c0ca', '7f164e9c-0673-58a6-b5ee-79fde416b7e8', 1, v_acc_wip, 1120.76, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('23865888-5c5a-552b-bf4c-84c986b533d6', '7f164e9c-0673-58a6-b5ee-79fde416b7e8', 2, v_acc_inv, 0.00, 1120.76, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('29fd6569-829a-5dd3-80b0-0b4efcf2cca7', 'dc4a45ec-422e-5610-9acd-bb696dedf3e9', '13775e99-96c3-51f5-b9d8-48042a5dd905', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '41519858-8991-5d09-a085-98ff56cba1e8', 'dc4a45ec-422e-5610-9acd-bb696dedf3e9', '13775e99-96c3-51f5-b9d8-48042a5dd905', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 1, '5d7db60c-3a44-5517-87ea-69cc8c87c631',
        1120.7625, 1120.76, 'Known', '7f164e9c-0673-58a6-b5ee-79fde416b7e8', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0007-0', 'hash-TKT-SEED-0007-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6990e09a-09a6-5109-918b-22f4a2ede6b8', '13775e99-96c3-51f5-b9d8-48042a5dd905', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c2c0f2e9-6d4d-507e-8d6f-555ee5199baa', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, '13775e99-96c3-51f5-b9d8-48042a5dd905', '6990e09a-09a6-5109-918b-22f4a2ede6b8', 'TKT-SEED-0007', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c2c0f2e9-6d4d-507e-8d6f-555ee5199baa' WHERE Id = '6990e09a-09a6-5109-918b-22f4a2ede6b8';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e590c963-4620-593b-9b0a-ee1936efbe54', v_main_center, 'JE-WIP-TKT-SEED-0007-2', '2026-07-11'::date, 'TicketPartUsage', '171ba102-2328-5c40-b73a-44a9a04615f0', 'WIP TKT-SEED-0007 FF-DER-R10', 2178.75, 2178.75, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3e21fa6-b673-5189-a3f4-921e92ef213e', 'e590c963-4620-593b-9b0a-ee1936efbe54', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e07fac62-3d22-5092-af48-8cee64773510', 'e590c963-4620-593b-9b0a-ee1936efbe54', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('f5844e70-c1e5-5cdb-b5cb-d2089f8bca57', '6990e09a-09a6-5109-918b-22f4a2ede6b8', '13775e99-96c3-51f5-b9d8-48042a5dd905', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '171ba102-2328-5c40-b73a-44a9a04615f0', '6990e09a-09a6-5109-918b-22f4a2ede6b8', '13775e99-96c3-51f5-b9d8-48042a5dd905', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, 'c2c0f2e9-6d4d-507e-8d6f-555ee5199baa',
        2178.7500, 2178.75, 'Known', 'e590c963-4620-593b-9b0a-ee1936efbe54', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0007-1', 'hash-TKT-SEED-0007-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('af058861-fc1d-59d2-bea0-26e74c006981', '13775e99-96c3-51f5-b9d8-48042a5dd905', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-11T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 6989.82,
        StartedAt = '2026-07-11T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-11T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-11T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '13775e99-96c3-51f5-b9d8-48042a5dd905' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '37f48abd-8a01-5d56-9910-b7e9ee7a3580', '13775e99-96c3-51f5-b9d8-48042a5dd905', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 6989.82,
        'Visit #1 service for Trek Domane AL 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-11T13:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Domane AL 3', 'FF-SN-2025-0002', 'Prakash Rajan', 'Prakash Rajan', '2026-07-11T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b941b376-5f2b-54c7-92a5-af8693f880ef') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b941b376-5f2b-54c7-92a5-af8693f880ef', 'TKT-SEED-0008', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #2 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-12T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3fd9b6e9-42f3-5ebb-81ec-376a2deaac09', 'b941b376-5f2b-54c7-92a5-af8693f880ef', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '18ced675-0961-5bdf-a8a1-11472fc72247', 'b941b376-5f2b-54c7-92a5-af8693f880ef', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 1650.00, 1, 0.00, 1650.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bf37f225-2cc6-596f-bee1-164ead9254e3', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'ConsumedInTicket', -1, 0,
        955.0850, 955.09, 'b941b376-5f2b-54c7-92a5-af8693f880ef', '18ced675-0961-5bdf-a8a1-11472fc72247', 'TKT-SEED-0008', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'bf37f225-2cc6-596f-bee1-164ead9254e3' WHERE Id = '18ced675-0961-5bdf-a8a1-11472fc72247';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d9584732-23a7-5d30-a12f-5e12b303a27b', v_main_center, 'JE-WIP-TKT-SEED-0008-1', '2026-08-12'::date, 'TicketPartUsage', '01c3f93a-62b1-5506-8267-0268ee242d03', 'WIP TKT-SEED-0008 FF-TYR-HYB', 955.09, 955.09, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6cdb9af7-9702-54a2-84dd-e17736ef9a86', 'd9584732-23a7-5d30-a12f-5e12b303a27b', 1, v_acc_wip, 955.09, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1d8e03db-6224-5edf-8c6c-9c51f24d40ec', 'd9584732-23a7-5d30-a12f-5e12b303a27b', 2, v_acc_inv, 0.00, 955.09, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4ecacb50-cf1e-5891-8e19-d876e324a996', '18ced675-0961-5bdf-a8a1-11472fc72247', 'b941b376-5f2b-54c7-92a5-af8693f880ef', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '01c3f93a-62b1-5506-8267-0268ee242d03', '18ced675-0961-5bdf-a8a1-11472fc72247', 'b941b376-5f2b-54c7-92a5-af8693f880ef', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 1, 'bf37f225-2cc6-596f-bee1-164ead9254e3',
        955.0850, 955.09, 'Known', 'd9584732-23a7-5d30-a12f-5e12b303a27b', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0008-0', 'hash-TKT-SEED-0008-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('50a8396c-63e8-5152-a938-a2e3ee589a72', 'b941b376-5f2b-54c7-92a5-af8693f880ef', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-12T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2324.60,
        StartedAt = '2026-08-12T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-12T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-12T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b941b376-5f2b-54c7-92a5-af8693f880ef' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '32ef78bd-e291-56d1-b1a4-e7f2d5ff7165', 'b941b376-5f2b-54c7-92a5-af8693f880ef', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2324.60,
        'Visit #2 service for Trek Domane AL 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-12T14:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Domane AL 3', 'FF-SN-2025-0002', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-12T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '45dc732c-e3e5-57dc-9a8a-016804c14b6b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '45dc732c-e3e5-57dc-9a8a-016804c14b6b', 'TKT-SEED-0009', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #3 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-13T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('188ab5e2-6c37-509e-bd2f-0fd2e0d055e5', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', 'Gear Cable & Housing Replacement', 300.00, 1, 0.00, 300.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('72318d97-6587-56c9-8ebb-9d8fe82234b7', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f60acb3b-9312-5021-896b-55fb356508a8', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-13T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 885.00,
        StartedAt = '2026-09-13T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-13T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-13T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '45dc732c-e3e5-57dc-9a8a-016804c14b6b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b57f50f6-6e2b-56b2-ba79-59e554b8641b', '45dc732c-e3e5-57dc-9a8a-016804c14b6b', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 885.00,
        'Visit #3 service for Trek Domane AL 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-13T15:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Domane AL 3', 'FF-SN-2025-0002', 'Senthil Kumar', 'Senthil Kumar', '2026-09-13T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0bc11065-b409-51a3-9e79-400ad2b80899') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0bc11065-b409-51a3-9e79-400ad2b80899', 'TKT-SEED-0010', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_new, v_prio_low, NULL,
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #4 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-15T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('d3c18930-01ba-5133-a6a7-4c482448f0b8', '0bc11065-b409-51a3-9e79-400ad2b80899', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0cb689dd-66e8-5f26-a5a5-9078bf138c19', '0bc11065-b409-51a3-9e79-400ad2b80899', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-15T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7b340474-0310-5cdb-97f9-a77f36d6cbb9') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'TKT-SEED-0011', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #5 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-16T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bcb51328-ee12-566a-938b-0d2910da29a3', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'bc551533-9f67-53a6-9172-b1132be93062', 'Chain & Cassette Replacement', 350.00, 1, 0.00, 350.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('de4967d8-2451-5752-9c1f-adad273d9f84', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 2750.00, 1, 0.00, 2750.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '2d23a80c-ec0d-5c8a-8ff8-1d9dd60f3287', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'ConsumedInTicket', -1, 0,
        1650.0000, 1650.00, '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb', 'TKT-SEED-0011', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '2d23a80c-ec0d-5c8a-8ff8-1d9dd60f3287' WHERE Id = 'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ba4a8cae-9bdc-5b9c-a0ae-301e52c72280', v_main_center, 'JE-WIP-TKT-SEED-0011-1', '2026-11-16'::date, 'TicketPartUsage', '26c8304f-5aee-593a-8c25-18d230d60e64', 'WIP TKT-SEED-0011 FF-PED-SPD', 1650.00, 1650.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('63fcfac5-2617-5997-87cd-8e80c24c813e', 'ba4a8cae-9bdc-5b9c-a0ae-301e52c72280', 1, v_acc_wip, 1650.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d4b94596-9f25-5ec7-aa50-a7187d0286f2', 'ba4a8cae-9bdc-5b9c-a0ae-301e52c72280', 2, v_acc_inv, 0.00, 1650.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6e415659-84b1-5781-9ed5-bb2eda0a2d6d', 'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '26c8304f-5aee-593a-8c25-18d230d60e64', 'ea34b6bf-e88c-5d58-a6e8-0d907a4b15cb', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 1, '2d23a80c-ec0d-5c8a-8ff8-1d9dd60f3287',
        1650.0000, 1650.00, 'Known', 'ba4a8cae-9bdc-5b9c-a0ae-301e52c72280', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0011-0', 'hash-TKT-SEED-0011-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('48d0f6b2-995d-55b5-8ae4-7a2fe0c967b4', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-16T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3963.82,
        StartedAt = '2026-11-16T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-16T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-16T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '7b340474-0310-5cdb-97f9-a77f36d6cbb9' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '3a05fd5b-0500-54f2-b4d3-c6b32524939a', '7b340474-0310-5cdb-97f9-a77f36d6cbb9', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 3963.82,
        'Visit #5 service for Trek Domane AL 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-16T17:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Domane AL 3', 'FF-SN-2025-0002', 'Prakash Rajan', 'Prakash Rajan', '2026-11-16T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'c60fdf87-18dc-5975-b849-4bfa21ed0a43') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'c60fdf87-18dc-5975-b849-4bfa21ed0a43', 'TKT-SEED-0012', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #6 service for Trek Domane AL 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-18T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ad190ff0-f927-5f77-b246-df08bf267a54', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'b510e51e-ca15-54cb-97e9-bfcea1e0c182', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', '841811d0-cc80-57d7-9519-170f22a77438', '160mm 6-Bolt Stainless Brake Rotor', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '02624b67-dc94-5d69-95cb-3de72edda2a9', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'ConsumedInTicket', -1, 0,
        480.0000, 480.00, 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', 'b510e51e-ca15-54cb-97e9-bfcea1e0c182', 'TKT-SEED-0012', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '02624b67-dc94-5d69-95cb-3de72edda2a9' WHERE Id = 'b510e51e-ca15-54cb-97e9-bfcea1e0c182';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('46f41621-4431-536d-9ba3-047ed10ac3f9', v_main_center, 'JE-WIP-TKT-SEED-0012-1', '2026-12-18'::date, 'TicketPartUsage', '554c40b5-d4a9-583d-8357-316b854905fd', 'WIP TKT-SEED-0012 FF-ROT-160', 480.00, 480.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('546b4347-1a28-5048-8bee-7dd743a29f85', '46f41621-4431-536d-9ba3-047ed10ac3f9', 1, v_acc_wip, 480.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3519db00-29ef-53cd-90dd-0537c373b411', '46f41621-4431-536d-9ba3-047ed10ac3f9', 2, v_acc_inv, 0.00, 480.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('54074971-768d-57fb-a2b8-cae347829b30', 'b510e51e-ca15-54cb-97e9-bfcea1e0c182', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '554c40b5-d4a9-583d-8357-316b854905fd', 'b510e51e-ca15-54cb-97e9-bfcea1e0c182', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 1, '02624b67-dc94-5d69-95cb-3de72edda2a9',
        480.0000, 480.00, 'Known', '46f41621-4431-536d-9ba3-047ed10ac3f9', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0012-0', 'hash-TKT-SEED-0012-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('d9b0d8fc-a27a-5e09-9832-ac4d8ad19b9a', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-18T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1424.00,
        StartedAt = '2026-12-18T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-18T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-18T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'c60fdf87-18dc-5975-b849-4bfa21ed0a43' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'd1ae8bf0-17e2-5ebd-bdd7-67eb646692c6', 'c60fdf87-18dc-5975-b849-4bfa21ed0a43', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1424.00,
        'Visit #6 service for Trek Domane AL 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-18T18:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Trek', 'Domane AL 3', 'FF-SN-2025-0002', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-18T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7c665bcf-5442-5664-b2b9-a622ca147c9b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7c665bcf-5442-5664-b2b9-a622ca147c9b', 'TKT-SEED-0013', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #1 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-12T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3750fbfe-9df8-5864-9f23-46fa17ea14d2', '7c665bcf-5442-5664-b2b9-a622ca147c9b', '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', 'Spoke Replacement & Re-Tension', 350.00, 1, 0.00, 350.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b60c3add-9980-5669-b786-35f4cb1412d4', '7c665bcf-5442-5664-b2b9-a622ca147c9b', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f25e1066-0f78-5893-a606-0a2b91d13372', '7c665bcf-5442-5664-b2b9-a622ca147c9b', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-12T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 708.00,
        StartedAt = '2026-07-12T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-12T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-12T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '7c665bcf-5442-5664-b2b9-a622ca147c9b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'e9089f18-8bc4-5fdc-994a-cf591eb49eb7', '7c665bcf-5442-5664-b2b9-a622ca147c9b', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 708.00,
        'Visit #1 service for Giant Talon 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-12T13:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Giant', 'Talon 1', 'FF-SN-2026-0003', 'Senthil Kumar', 'Senthil Kumar', '2026-07-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5d5eb49c-87b2-569f-bb6c-ff3440c1b721') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', 'TKT-SEED-0014', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #2 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-13T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0138dec2-dd5c-5140-afa3-381a8b712caf', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fb650da1-722f-5d17-b09f-7ea5799d54fc', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 1690.00, 1, 0.00, 1690.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'eec11d39-7f56-5a50-b2c4-7f559d7ea6c1', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'ConsumedInTicket', -1, 0,
        980.0000, 980.00, '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', 'fb650da1-722f-5d17-b09f-7ea5799d54fc', 'TKT-SEED-0014', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'eec11d39-7f56-5a50-b2c4-7f559d7ea6c1' WHERE Id = 'fb650da1-722f-5d17-b09f-7ea5799d54fc';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6cec0774-fd49-5f78-8664-f9567680bb8b', v_main_center, 'JE-WIP-TKT-SEED-0014-1', '2026-08-13'::date, 'TicketPartUsage', '2e545ea7-5c4e-59cf-aa86-a61241500f79', 'WIP TKT-SEED-0014 FF-SLT-1L', 980.00, 980.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b7ba747e-8b6c-5215-9a23-7a9f79f42a75', '6cec0774-fd49-5f78-8664-f9567680bb8b', 1, v_acc_wip, 980.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('67829ac3-4dfe-5fe9-869d-41fcb367f028', '6cec0774-fd49-5f78-8664-f9567680bb8b', 2, v_acc_inv, 0.00, 980.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('9743e54b-ab2a-58f6-8ee4-335d9ae54f81', 'fb650da1-722f-5d17-b09f-7ea5799d54fc', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '2e545ea7-5c4e-59cf-aa86-a61241500f79', 'fb650da1-722f-5d17-b09f-7ea5799d54fc', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 1, 'eec11d39-7f56-5a50-b2c4-7f559d7ea6c1',
        980.0000, 980.00, 'Known', '6cec0774-fd49-5f78-8664-f9567680bb8b', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0014-0', 'hash-TKT-SEED-0014-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('7606efea-552a-5452-b177-1f9d2b11a473', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-13T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2466.20,
        StartedAt = '2026-08-13T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-13T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-13T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '5d5eb49c-87b2-569f-bb6c-ff3440c1b721' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '4a9552f9-33ff-5761-9f6a-0d8d21cc0486', '5d5eb49c-87b2-569f-bb6c-ff3440c1b721', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 2466.20,
        'Visit #2 service for Giant Talon 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-13T14:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Giant', 'Talon 1', 'FF-SN-2026-0003', 'Murugan Selvam', 'Murugan Selvam', '2026-08-13T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '883e41d9-f8fa-5756-be31-9a5b81b2acda') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '883e41d9-f8fa-5756-be31-9a5b81b2acda', 'TKT-SEED-0015', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_new, v_prio_med, NULL,
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #3 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-14T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('197b9eb6-c984-5f6a-8eaf-69c86ccf6e42', '883e41d9-f8fa-5756-be31-9a5b81b2acda', '547dfee4-66a9-587a-9386-0f8439c1dfc6', 'Puncture Repair & Tube Replacement', 150.00, 1, 0.00, 150.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3a6c2d29-519a-58dc-9241-1e78734ad4ca', '883e41d9-f8fa-5756-be31-9a5b81b2acda', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('7be7407f-03b9-5d94-9abd-183059be8664', '883e41d9-f8fa-5756-be31-9a5b81b2acda', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-14T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '8207fa31-4ec5-5f5d-897a-a2a3925305c1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'TKT-SEED-0016', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #4 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-16T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e66e8024-011b-5cce-a7a5-95ba5d86f69b', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fb2b84cd-5212-5914-8522-2baa6108477e', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 1490.00, 1, 0.00, 1490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c4a3d9f1-1f80-5e4b-9f81-fb9a307c0b14', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'ConsumedInTicket', -1, 0,
        925.6000, 925.60, '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'fb2b84cd-5212-5914-8522-2baa6108477e', 'TKT-SEED-0016', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c4a3d9f1-1f80-5e4b-9f81-fb9a307c0b14' WHERE Id = 'fb2b84cd-5212-5914-8522-2baa6108477e';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('22202c14-d224-5ab1-8e2c-50bcbd0f8247', v_main_center, 'JE-WIP-TKT-SEED-0016-1', '2026-10-16'::date, 'TicketPartUsage', '319534a0-8bbb-5360-8197-5cffed1cdbea', 'WIP TKT-SEED-0016 FF-CAS-9S', 925.60, 925.60, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4b308dfd-dead-5523-b9b9-d283f1efc401', '22202c14-d224-5ab1-8e2c-50bcbd0f8247', 1, v_acc_wip, 925.60, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d0c831bc-8854-555c-b6c6-b9c222ebdcd4', '22202c14-d224-5ab1-8e2c-50bcbd0f8247', 2, v_acc_inv, 0.00, 925.60, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('12acf066-36ce-5dd0-98da-5366bc54baba', 'fb2b84cd-5212-5914-8522-2baa6108477e', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '319534a0-8bbb-5360-8197-5cffed1cdbea', 'fb2b84cd-5212-5914-8522-2baa6108477e', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 1, 'c4a3d9f1-1f80-5e4b-9f81-fb9a307c0b14',
        925.6000, 925.60, 'Known', '22202c14-d224-5ab1-8e2c-50bcbd0f8247', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0016-0', 'hash-TKT-SEED-0016-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'aa569b2b-0c0e-59e6-8323-b3d7bc7692da', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'ConsumedInTicket', -1, 0,
        262.2720, 262.27, '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6', 'TKT-SEED-0016', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'aa569b2b-0c0e-59e6-8323-b3d7bc7692da' WHERE Id = 'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1885f61f-e227-5c7c-800e-0060c3549c46', v_main_center, 'JE-WIP-TKT-SEED-0016-2', '2026-10-16'::date, 'TicketPartUsage', '8a78628a-cccb-5a0b-850c-591847c5e6de', 'WIP TKT-SEED-0016 FF-PAD-ROAD', 262.27, 262.27, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f3b44d98-49a7-54a6-97b5-64c889233074', '1885f61f-e227-5c7c-800e-0060c3549c46', 1, v_acc_wip, 262.27, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b89786ea-89b8-51eb-8ad1-df91ea6ad045', '1885f61f-e227-5c7c-800e-0060c3549c46', 2, v_acc_inv, 0.00, 262.27, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4dd9598e-da01-5ae5-b97c-64f0e5a8c437', 'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '8a78628a-cccb-5a0b-850c-591847c5e6de', 'f4da7a00-ba88-591f-81e8-bac9cd0fe6a6', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 1, 'aa569b2b-0c0e-59e6-8323-b3d7bc7692da',
        262.2720, 262.27, 'Known', '1885f61f-e227-5c7c-800e-0060c3549c46', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0016-1', 'hash-TKT-SEED-0016-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('562d23a4-b72e-56bf-b5b1-589811d88033', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-16T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2703.80,
        StartedAt = '2026-10-16T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-16T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-16T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '8207fa31-4ec5-5f5d-897a-a2a3925305c1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '2cf95fd9-c309-528d-b991-35ad87c30f3a', '8207fa31-4ec5-5f5d-897a-a2a3925305c1', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2703.80,
        'Visit #4 service for Giant Talon 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-16T16:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Giant', 'Talon 1', 'FF-SN-2026-0003', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-16T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f974d6ff-7f35-5dc9-8255-f33eb3019e24') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f974d6ff-7f35-5dc9-8255-f33eb3019e24', 'TKT-SEED-0017', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #5 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-17T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('282e006f-77d0-53f3-bca8-578e9f5d52b4', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', 'Bottom Bracket Replacement', 550.00, 1, 0.00, 550.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9a98adac-53c8-5d2e-96bd-605a7234fa71', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('eac04c17-b693-5c1d-bdc4-74e0963596fc', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-17T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1534.00,
        StartedAt = '2026-11-17T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-17T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-17T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'f974d6ff-7f35-5dc9-8255-f33eb3019e24' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '43bbf5ba-dfdb-5464-90e0-78eee691e7c5', 'f974d6ff-7f35-5dc9-8255-f33eb3019e24', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1534.00,
        'Visit #5 service for Giant Talon 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-17T17:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Giant', 'Talon 1', 'FF-SN-2026-0003', 'Senthil Kumar', 'Senthil Kumar', '2026-11-17T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', 'TKT-SEED-0018', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020001', 'raghavan.iyer@example.com', 'Visit #6 service for Giant Talon 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-19T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ce0d3d0e-979a-52bc-991b-51a56fe0ddfd', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '80783829-f8ba-59e1-9389-b12ea252ebe6', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 110.00, 1, 0.00, 110.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5779bb21-b958-57a1-87a9-8799907e6154', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'ConsumedInTicket', -1, 0,
        48.1500, 48.15, '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', '80783829-f8ba-59e1-9389-b12ea252ebe6', 'TKT-SEED-0018', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5779bb21-b958-57a1-87a9-8799907e6154' WHERE Id = '80783829-f8ba-59e1-9389-b12ea252ebe6';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7d98cd55-f3e0-5d41-99d1-af357b79387c', v_main_center, 'JE-WIP-TKT-SEED-0018-1', '2026-12-19'::date, 'TicketPartUsage', '2e1afd77-afbc-53c1-8fc4-16b3691b98f6', 'WIP TKT-SEED-0018 FF-CBL-BRK', 48.15, 48.15, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('957ba633-44fd-5cd0-91f4-d7744fb71f6e', '7d98cd55-f3e0-5d41-99d1-af357b79387c', 1, v_acc_wip, 48.15, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ca8b491a-3700-5517-a473-6bca5e3bd6d3', '7d98cd55-f3e0-5d41-99d1-af357b79387c', 2, v_acc_inv, 0.00, 48.15, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('8a6f2d58-ee54-5091-b3fc-fd508ffa149d', '80783829-f8ba-59e1-9389-b12ea252ebe6', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '2e1afd77-afbc-53c1-8fc4-16b3691b98f6', '80783829-f8ba-59e1-9389-b12ea252ebe6', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 1, '5779bb21-b958-57a1-87a9-8799907e6154',
        48.1500, 48.15, 'Known', '7d98cd55-f3e0-5d41-99d1-af357b79387c', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0018-0', 'hash-TKT-SEED-0018-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('22cc80dd-8df1-5210-a049-eff1bfa028c6', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-19T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 586.32,
        StartedAt = '2026-12-19T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-19T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-19T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'bc5c158e-c0d3-571c-9aa3-f20fc624f6fe', '0ea04b29-40d4-5aaa-bf58-2935ec3e4bea', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 586.32,
        'Visit #6 service for Giant Talon 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-19T18:15:00+05:30'::timestamptz,
        'Raghavan Iyer', '+919000020001', 'Giant', 'Talon 1', 'FF-SN-2026-0003', 'Murugan Selvam', 'Murugan Selvam', '2026-12-19T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '46547b7b-aa85-5262-b029-f42e0014610b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '46547b7b-aa85-5262-b029-f42e0014610b', 'TKT-SEED-0019', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #1 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-13T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('6cfce996-889c-5155-8f2d-de1a79458f44', '46547b7b-aa85-5262-b029-f42e0014610b', 'b0dbe750-93c1-534c-9d09-abc9dcc33338', 'Front Suspension Lower Leg Service', 950.00, 1, 0.00, 950.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8f37bfee-5f27-5715-9bce-8f7308e263e8', '46547b7b-aa85-5262-b029-f42e0014610b', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '2171e876-058a-5877-a687-a70d50e1f726', '46547b7b-aa85-5262-b029-f42e0014610b', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'b7d73742-af34-5b5f-a5c0-44958da7fae3', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, '46547b7b-aa85-5262-b029-f42e0014610b', '2171e876-058a-5877-a687-a70d50e1f726', 'TKT-SEED-0019', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'b7d73742-af34-5b5f-a5c0-44958da7fae3' WHERE Id = '2171e876-058a-5877-a687-a70d50e1f726';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1743f5f8-2677-5af3-aa1d-de0875f2f5ca', v_main_center, 'JE-WIP-TKT-SEED-0019-1', '2026-07-13'::date, 'TicketPartUsage', 'a2a68da5-ce58-5e76-8e23-f79ab9a76570', 'WIP TKT-SEED-0019 FF-HSG-GER', 131.14, 131.14, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fb33fee1-5ae6-5c80-8fe0-00fc0110eaf8', '1743f5f8-2677-5af3-aa1d-de0875f2f5ca', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('10ab1aad-d11b-557d-85d5-9c5620e6a319', '1743f5f8-2677-5af3-aa1d-de0875f2f5ca', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e656399a-1b02-537c-92df-e807a188ed47', '2171e876-058a-5877-a687-a70d50e1f726', '46547b7b-aa85-5262-b029-f42e0014610b', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'a2a68da5-ce58-5e76-8e23-f79ab9a76570', '2171e876-058a-5877-a687-a70d50e1f726', '46547b7b-aa85-5262-b029-f42e0014610b', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, 'b7d73742-af34-5b5f-a5c0-44958da7fae3',
        131.1360, 131.14, 'Known', '1743f5f8-2677-5af3-aa1d-de0875f2f5ca', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0019-0', 'hash-TKT-SEED-0019-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'cb4a92ef-ca8f-58f9-afe1-0224bb95f910', '46547b7b-aa85-5262-b029-f42e0014610b', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 2450.00, 1, 0.00, 2450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '61d1217a-5672-5a05-ba2c-891cddc34db9', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'ConsumedInTicket', -1, 0,
        1504.3750, 1504.38, '46547b7b-aa85-5262-b029-f42e0014610b', 'cb4a92ef-ca8f-58f9-afe1-0224bb95f910', 'TKT-SEED-0019', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '61d1217a-5672-5a05-ba2c-891cddc34db9' WHERE Id = 'cb4a92ef-ca8f-58f9-afe1-0224bb95f910';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4ab1c088-40fb-51b5-a3b9-b98b5c2ed037', v_main_center, 'JE-WIP-TKT-SEED-0019-2', '2026-07-13'::date, 'TicketPartUsage', '9aaf336e-2d99-5386-a73a-8ec242815026', 'WIP TKT-SEED-0019 FF-TYR-29', 1504.38, 1504.38, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e0fc527-b6b3-5a51-b659-4824cdf4182a', '4ab1c088-40fb-51b5-a3b9-b98b5c2ed037', 1, v_acc_wip, 1504.38, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e02f00cd-86b9-5400-ac36-8aa26ba0f277', '4ab1c088-40fb-51b5-a3b9-b98b5c2ed037', 2, v_acc_inv, 0.00, 1504.38, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('efe52727-610e-5840-a36d-be88ce87cddf', 'cb4a92ef-ca8f-58f9-afe1-0224bb95f910', '46547b7b-aa85-5262-b029-f42e0014610b', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '9aaf336e-2d99-5386-a73a-8ec242815026', 'cb4a92ef-ca8f-58f9-afe1-0224bb95f910', '46547b7b-aa85-5262-b029-f42e0014610b', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 1, '61d1217a-5672-5a05-ba2c-891cddc34db9',
        1504.3750, 1504.38, 'Known', '4ab1c088-40fb-51b5-a3b9-b98b5c2ed037', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0019-1', 'hash-TKT-SEED-0019-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('29f105fe-a8f7-5b77-90c2-a1b1f465c226', '46547b7b-aa85-5262-b029-f42e0014610b', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-13T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4587.00,
        StartedAt = '2026-07-13T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-13T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-13T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '46547b7b-aa85-5262-b029-f42e0014610b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f91e86c4-0d19-561f-879d-5a6e2857ce00', '46547b7b-aa85-5262-b029-f42e0014610b', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 4587.00,
        'Visit #1 service for Giant Escape 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-13T13:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Giant', 'Escape 2 Disc', 'FF-SN-2024-0004', 'Prakash Rajan', 'Prakash Rajan', '2026-07-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'd6f9aa26-bd88-5188-95c2-4dd96dbf3db0') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'd6f9aa26-bd88-5188-95c2-4dd96dbf3db0', 'TKT-SEED-0020', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_new, v_prio_med, NULL,
        '+919000020002', 'meenakshi.s@example.com', 'Visit #2 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-14T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0c4546c2-beda-56ee-8116-4cb78770538a', 'd6f9aa26-bd88-5188-95c2-4dd96dbf3db0', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('b60cca7e-4552-5c26-8c92-4c0421176eee', 'd6f9aa26-bd88-5188-95c2-4dd96dbf3db0', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-14T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f131e73d-4c31-50f1-830c-54a710f654fd') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f131e73d-4c31-50f1-830c-54a710f654fd', 'TKT-SEED-0021', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #3 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-15T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ce99e33d-a6a5-5e37-8770-f93c6da941c1', 'f131e73d-4c31-50f1-830c-54a710f654fd', '27a1cbb9-cf3d-5565-a19a-f75d7386e186', 'New Bicycle Assembly & Pre-Delivery', 899.00, 1, 0.00, 899.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ba74693a-0535-5945-bd77-b6f897ad24bf', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('5ac4c3d6-6b67-50d0-9bfc-dde9cb613a3d', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-15T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1413.64,
        StartedAt = '2026-09-15T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-15T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-15T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'f131e73d-4c31-50f1-830c-54a710f654fd' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '68ec049d-17f6-59b9-ab74-bd39240fe841', 'f131e73d-4c31-50f1-830c-54a710f654fd', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1413.64,
        'Visit #3 service for Giant Escape 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-15T15:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Giant', 'Escape 2 Disc', 'FF-SN-2024-0004', 'Senthil Kumar', 'Senthil Kumar', '2026-09-15T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7fe9c330-9531-5731-a2d3-4e0bf9facf39') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'TKT-SEED-0022', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #4 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-17T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('de045a35-2357-5ff0-9119-25d760642d4f', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'a28610f7-587b-5741-9350-580bded62680', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '0d8f9cad-eab9-58d6-84f2-bf88ec820360', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'a28610f7-587b-5741-9350-580bded62680', 'TKT-SEED-0022', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '0d8f9cad-eab9-58d6-84f2-bf88ec820360' WHERE Id = 'a28610f7-587b-5741-9350-580bded62680';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5fe4d300-cea0-51c0-84d1-6ffe1a5aae97', v_main_center, 'JE-WIP-TKT-SEED-0022-1', '2026-10-17'::date, 'TicketPartUsage', 'dbff7077-6d25-5ac0-bc27-258e3d8174da', 'WIP TKT-SEED-0022 FF-DER-R10', 2178.75, 2178.75, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fd9d832c-85a1-57e0-b235-3fe1dd51ed41', '5fe4d300-cea0-51c0-84d1-6ffe1a5aae97', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('468603fe-a755-5660-bf0c-03a1d478d6d4', '5fe4d300-cea0-51c0-84d1-6ffe1a5aae97', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('212e42a5-10e1-50a7-89bd-e6adba2f233f', 'a28610f7-587b-5741-9350-580bded62680', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'dbff7077-6d25-5ac0-bc27-258e3d8174da', 'a28610f7-587b-5741-9350-580bded62680', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, '0d8f9cad-eab9-58d6-84f2-bf88ec820360',
        2178.7500, 2178.75, 'Known', '5fe4d300-cea0-51c0-84d1-6ffe1a5aae97', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0022-0', 'hash-TKT-SEED-0022-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'eebd2ab3-087f-5dac-93de-20d0e091838b', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Hollowtech II Threaded Bottom Bracket', 1390.00, 1, 0.00, 1390.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '65e74403-1c76-5f71-a581-8d0794555f4d', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'ConsumedInTicket', -1, 0,
        918.4000, 918.40, '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'eebd2ab3-087f-5dac-93de-20d0e091838b', 'TKT-SEED-0022', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '65e74403-1c76-5f71-a581-8d0794555f4d' WHERE Id = 'eebd2ab3-087f-5dac-93de-20d0e091838b';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ea2358c7-1230-5f2f-9be2-876cd0e384d3', v_main_center, 'JE-WIP-TKT-SEED-0022-2', '2026-10-17'::date, 'TicketPartUsage', '3ad3062f-8099-5400-8ccd-29f763ca727e', 'WIP TKT-SEED-0022 FF-BB-HT2', 918.40, 918.40, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e2bee133-53fe-5c1f-966c-0649a4290882', 'ea2358c7-1230-5f2f-9be2-876cd0e384d3', 1, v_acc_wip, 918.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('85fff403-9493-5031-a5c8-244861e8e2a4', 'ea2358c7-1230-5f2f-9be2-876cd0e384d3', 2, v_acc_inv, 0.00, 918.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('cfec85bc-4f3b-505b-a657-078a9c24dfc6', 'eebd2ab3-087f-5dac-93de-20d0e091838b', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '3ad3062f-8099-5400-8ccd-29f763ca727e', 'eebd2ab3-087f-5dac-93de-20d0e091838b', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 1, '65e74403-1c76-5f71-a581-8d0794555f4d',
        918.4000, 918.40, 'Known', 'ea2358c7-1230-5f2f-9be2-876cd0e384d3', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0022-1', 'hash-TKT-SEED-0022-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('443898f9-8f3a-5542-92ae-192bbd27e5cb', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-17T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 8310.62,
        StartedAt = '2026-10-17T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-17T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-17T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '7fe9c330-9531-5731-a2d3-4e0bf9facf39' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '2c5922e0-e26b-525c-b4d2-65901034b6ed', '7fe9c330-9531-5731-a2d3-4e0bf9facf39', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 8310.62,
        'Visit #4 service for Giant Escape 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-17T16:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Giant', 'Escape 2 Disc', 'FF-SN-2024-0004', 'Murugan Selvam', 'Murugan Selvam', '2026-10-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'bfd0ead7-45a3-5b53-a578-5737f27cfedf') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'bfd0ead7-45a3-5b53-a578-5737f27cfedf', 'TKT-SEED-0023', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #5 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-18T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0b9500d1-7b6a-5e56-b69e-f0f641d52435', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', '9939a502-7d3a-59ac-9201-29c13d2e58c7', 'Pre-Ride Safety Inspection', 199.00, 1, 0.00, 199.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0ec78990-2ec7-5d42-bf6d-7cb16472437c', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'cdf3e95d-9deb-5da6-91b9-9b10b03e8141', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 520.00, 1, 0.00, 520.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5330539b-22b9-5b94-aa38-43376496fd7c', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'ConsumedInTicket', -1, 0,
        280.0000, 280.00, 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', 'cdf3e95d-9deb-5da6-91b9-9b10b03e8141', 'TKT-SEED-0023', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5330539b-22b9-5b94-aa38-43376496fd7c' WHERE Id = 'cdf3e95d-9deb-5da6-91b9-9b10b03e8141';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0eb3087c-d29e-52b8-a8c2-1f0a05a028ea', v_main_center, 'JE-WIP-TKT-SEED-0023-1', '2026-11-18'::date, 'TicketPartUsage', 'd2458d6c-408d-5b1b-8462-950d593f12eb', 'WIP TKT-SEED-0023 FF-BRG-HED', 280.00, 280.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fb7bcbb1-30fe-5ce5-a583-4e7831e4706e', '0eb3087c-d29e-52b8-a8c2-1f0a05a028ea', 1, v_acc_wip, 280.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('828bb4f8-b57f-59de-afcf-285570789709', '0eb3087c-d29e-52b8-a8c2-1f0a05a028ea', 2, v_acc_inv, 0.00, 280.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('345db9a0-6b23-5036-8ab1-1be2f329bfa2', 'cdf3e95d-9deb-5da6-91b9-9b10b03e8141', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'd2458d6c-408d-5b1b-8462-950d593f12eb', 'cdf3e95d-9deb-5da6-91b9-9b10b03e8141', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 1, '5330539b-22b9-5b94-aa38-43376496fd7c',
        280.0000, 280.00, 'Known', '0eb3087c-d29e-52b8-a8c2-1f0a05a028ea', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0023-0', 'hash-TKT-SEED-0023-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ef98aafe-f8ef-5428-9184-97803eaba9e2', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-18T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1791.24,
        StartedAt = '2026-11-18T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-18T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-18T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'bfd0ead7-45a3-5b53-a578-5737f27cfedf' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '904c4199-8c7a-5105-8507-42d6ea9b2ebe', 'bfd0ead7-45a3-5b53-a578-5737f27cfedf', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1791.24,
        'Visit #5 service for Giant Escape 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-18T17:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Giant', 'Escape 2 Disc', 'FF-SN-2024-0004', 'Prakash Rajan', 'Prakash Rajan', '2026-11-18T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '18705891-8700-53a5-8b29-04a954a5b63e') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '18705891-8700-53a5-8b29-04a954a5b63e', 'TKT-SEED-0024', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #6 service for Giant Escape 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-20T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('c839a3fb-2fd0-5987-ade7-110b9689a8db', '18705891-8700-53a5-8b29-04a954a5b63e', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '79e10e56-0ff0-5759-a175-3781198a7807', '18705891-8700-53a5-8b29-04a954a5b63e', '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Alloy Platform Flat Pedals (Pair)', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5b9fdc7a-2226-5aa8-9b36-f5f3945f0c82', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'ConsumedInTicket', -1, 0,
        460.0000, 460.00, '18705891-8700-53a5-8b29-04a954a5b63e', '79e10e56-0ff0-5759-a175-3781198a7807', 'TKT-SEED-0024', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5b9fdc7a-2226-5aa8-9b36-f5f3945f0c82' WHERE Id = '79e10e56-0ff0-5759-a175-3781198a7807';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('44ad1f34-3929-5f04-865b-7e4eef10f915', v_main_center, 'JE-WIP-TKT-SEED-0024-1', '2026-12-20'::date, 'TicketPartUsage', '0eeb1e0b-68ad-524e-b938-0f8c3182d260', 'WIP TKT-SEED-0024 FF-PED-ALY', 460.00, 460.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('832dfbe6-49b0-572a-af93-dd6372daf26a', '44ad1f34-3929-5f04-865b-7e4eef10f915', 1, v_acc_wip, 460.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ab25c997-11cb-59dc-8e7b-a0a76d07cb23', '44ad1f34-3929-5f04-865b-7e4eef10f915', 2, v_acc_inv, 0.00, 460.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('3b7ca946-33e3-52a2-a9b7-906000844bd2', '79e10e56-0ff0-5759-a175-3781198a7807', '18705891-8700-53a5-8b29-04a954a5b63e', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '0eeb1e0b-68ad-524e-b938-0f8c3182d260', '79e10e56-0ff0-5759-a175-3781198a7807', '18705891-8700-53a5-8b29-04a954a5b63e', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 1, '5b9fdc7a-2226-5aa8-9b36-f5f3945f0c82',
        460.0000, 460.00, 'Known', '44ad1f34-3929-5f04-865b-7e4eef10f915', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0024-0', 'hash-TKT-SEED-0024-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('cf3ad0d1-a739-5206-aab2-1f5f7c0a549f', '18705891-8700-53a5-8b29-04a954a5b63e', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-20T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1837.00,
        StartedAt = '2026-12-20T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-20T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-20T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '18705891-8700-53a5-8b29-04a954a5b63e' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '0d30db1e-cadd-5448-82d9-c9589cde4800', '18705891-8700-53a5-8b29-04a954a5b63e', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1837.00,
        'Visit #6 service for Giant Escape 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-20T18:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Giant', 'Escape 2 Disc', 'FF-SN-2024-0004', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-20T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3', 'TKT-SEED-0025', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_new, v_prio_high, NULL,
        '+919000020002', 'meenakshi.s@example.com', 'Visit #1 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-14T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('412c53f2-99ca-5136-a325-89c5c886ac63', 'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3', '225df23e-e912-5068-a538-782805c95931', 'Pro Endurance Bike Fit', 1800.00, 1, 0.00, 1800.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('499e6a83-f8de-55b2-9b76-51b2352f24c0', 'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('7a130461-da1a-5927-a73e-97d177dc5df3', 'eabc7911-e7ba-56c7-ad9d-da5f932dc4f3', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-14T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'cac47380-f016-5fad-bca4-01f448305d41') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'cac47380-f016-5fad-bca4-01f448305d41', 'TKT-SEED-0026', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #2 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-15T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ad8c6cf8-5fc0-50d7-bcef-e16e446f4800', 'cac47380-f016-5fad-bca4-01f448305d41', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '824a05e3-5c4e-5c98-954b-42997444384a', 'cac47380-f016-5fad-bca4-01f448305d41', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'cadcf341-a5d8-5736-9d50-6e29ebe7df4c', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'ConsumedInTicket', -1, 0,
        230.0000, 230.00, 'cac47380-f016-5fad-bca4-01f448305d41', '824a05e3-5c4e-5c98-954b-42997444384a', 'TKT-SEED-0026', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'cadcf341-a5d8-5736-9d50-6e29ebe7df4c' WHERE Id = '824a05e3-5c4e-5c98-954b-42997444384a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0759550a-0aa3-5058-ac30-f2103d0640d2', v_main_center, 'JE-WIP-TKT-SEED-0026-1', '2026-08-15'::date, 'TicketPartUsage', '54b01542-c3cd-553b-91eb-305a79890812', 'WIP TKT-SEED-0026 FF-LUB-WET', 230.00, 230.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('81403e0e-2045-5571-92f8-b9e4b58c1481', '0759550a-0aa3-5058-ac30-f2103d0640d2', 1, v_acc_wip, 230.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bcbca087-949f-5b1e-8b96-a4548c372812', '0759550a-0aa3-5058-ac30-f2103d0640d2', 2, v_acc_inv, 0.00, 230.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('bda92cd0-6741-57bf-89ee-d325d019d75e', '824a05e3-5c4e-5c98-954b-42997444384a', 'cac47380-f016-5fad-bca4-01f448305d41', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '54b01542-c3cd-553b-91eb-305a79890812', '824a05e3-5c4e-5c98-954b-42997444384a', 'cac47380-f016-5fad-bca4-01f448305d41', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 1, 'cadcf341-a5d8-5736-9d50-6e29ebe7df4c',
        230.0000, 230.00, 'Known', '0759550a-0aa3-5058-ac30-f2103d0640d2', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0026-0', 'hash-TKT-SEED-0026-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('b72d7faf-f61f-58c3-93fc-8afbe6bececc', 'cac47380-f016-5fad-bca4-01f448305d41', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-15T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 826.00,
        StartedAt = '2026-08-15T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-15T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-15T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'cac47380-f016-5fad-bca4-01f448305d41' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '87adf4be-5878-57c8-b991-d410fa1a4e51', 'cac47380-f016-5fad-bca4-01f448305d41', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 826.00,
        'Visit #2 service for Marin Four Corners', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-15T14:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Four Corners', 'FF-SN-2025-0005', 'Murugan Selvam', 'Murugan Selvam', '2026-08-15T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '63538219-01f4-5e03-b29d-7d259807c830') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '63538219-01f4-5e03-b29d-7d259807c830', 'TKT-SEED-0027', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #3 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-16T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('45ce4538-9210-577a-9f56-b92ef9d14978', '63538219-01f4-5e03-b29d-7d259807c830', '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', 'Pedal & Cleat Servicing', 220.00, 1, 0.00, 220.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('770f4ab8-e2b7-5bad-9873-036e101847fe', '63538219-01f4-5e03-b29d-7d259807c830', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '3c35e541-ef24-58ab-9734-dd798fb27d88', '63538219-01f4-5e03-b29d-7d259807c830', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 620.00, 1, 0.00, 620.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '0b2351d5-0c36-5928-94df-3c72f6148a7d', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'ConsumedInTicket', -1, 0,
        340.0000, 340.00, '63538219-01f4-5e03-b29d-7d259807c830', '3c35e541-ef24-58ab-9734-dd798fb27d88', 'TKT-SEED-0027', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '0b2351d5-0c36-5928-94df-3c72f6148a7d' WHERE Id = '3c35e541-ef24-58ab-9734-dd798fb27d88';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('04c98aaf-22c4-5527-a583-896aa1d99f84', v_main_center, 'JE-WIP-TKT-SEED-0027-1', '2026-09-16'::date, 'TicketPartUsage', '0123ed37-aa24-5a8c-9219-876d6b6ee19b', 'WIP TKT-SEED-0027 FF-SLT-250', 340.00, 340.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6cb1ca51-9c49-5d64-9942-ca3a2a81f5e0', '04c98aaf-22c4-5527-a583-896aa1d99f84', 1, v_acc_wip, 340.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a7aa8c0a-04c8-57f2-a84a-ced8c1cce289', '04c98aaf-22c4-5527-a583-896aa1d99f84', 2, v_acc_inv, 0.00, 340.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c24f1bc5-7adf-54ca-ad3f-8d435378364c', '3c35e541-ef24-58ab-9734-dd798fb27d88', '63538219-01f4-5e03-b29d-7d259807c830', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '0123ed37-aa24-5a8c-9219-876d6b6ee19b', '3c35e541-ef24-58ab-9734-dd798fb27d88', '63538219-01f4-5e03-b29d-7d259807c830', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 1, '0b2351d5-0c36-5928-94df-3c72f6148a7d',
        340.0000, 340.00, 'Known', '04c98aaf-22c4-5527-a583-896aa1d99f84', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0027-0', 'hash-TKT-SEED-0027-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('16ebc7ae-b0f4-5be7-8e91-d0265046832e', '63538219-01f4-5e03-b29d-7d259807c830', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-16T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1203.60,
        StartedAt = '2026-09-16T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-16T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-16T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '63538219-01f4-5e03-b29d-7d259807c830' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '60821a47-398f-52ee-8f16-5b2d5960cedd', '63538219-01f4-5e03-b29d-7d259807c830', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1203.60,
        'Visit #3 service for Marin Four Corners', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-16T15:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Four Corners', 'FF-SN-2025-0005', 'Prakash Rajan', 'Prakash Rajan', '2026-09-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5cb6c28c-5472-5687-a3b2-bf01a79db757') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'TKT-SEED-0028', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #4 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-18T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a9df883e-61d2-534c-a20c-631265c968bc', '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fb4d48db-9813-5379-aac5-d993a728d94e', '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '6fa62488-04a5-5d3f-ba71-45fb901b0a88', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'ConsumedInTicket', -1, 0,
        790.4000, 790.40, '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'fb4d48db-9813-5379-aac5-d993a728d94e', 'TKT-SEED-0028', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '6fa62488-04a5-5d3f-ba71-45fb901b0a88' WHERE Id = 'fb4d48db-9813-5379-aac5-d993a728d94e';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c38939db-2726-586d-ae50-08be8890765b', v_main_center, 'JE-WIP-TKT-SEED-0028-1', '2026-10-18'::date, 'TicketPartUsage', 'd1269497-7080-5c9f-b45d-e1eb20ab1af7', 'WIP TKT-SEED-0028 FF-CHN-10S', 790.40, 790.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6e39d08d-37d4-51e5-9b0a-01b57ba7ad4b', 'c38939db-2726-586d-ae50-08be8890765b', 1, v_acc_wip, 790.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fc184d8f-7799-5dfa-9029-6739a4d4583b', 'c38939db-2726-586d-ae50-08be8890765b', 2, v_acc_inv, 0.00, 790.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0a6e3df5-dfdb-5605-a6cd-47b62ae443b3', 'fb4d48db-9813-5379-aac5-d993a728d94e', '5cb6c28c-5472-5687-a3b2-bf01a79db757', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'd1269497-7080-5c9f-b45d-e1eb20ab1af7', 'fb4d48db-9813-5379-aac5-d993a728d94e', '5cb6c28c-5472-5687-a3b2-bf01a79db757', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 1, '6fa62488-04a5-5d3f-ba71-45fb901b0a88',
        790.4000, 790.40, 'Known', 'c38939db-2726-586d-ae50-08be8890765b', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0028-0', 'hash-TKT-SEED-0028-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a', '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '63e16513-c640-5772-bca7-28897e146084', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, '5cb6c28c-5472-5687-a3b2-bf01a79db757', '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a', 'TKT-SEED-0028', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '63e16513-c640-5772-bca7-28897e146084' WHERE Id = '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('41ad0e0c-9fb2-5aef-a615-b64ab1e9c79a', v_main_center, 'JE-WIP-TKT-SEED-0028-2', '2026-10-18'::date, 'TicketPartUsage', '907c101a-7d58-5ff2-ba58-f1615dcdf4b7', 'WIP TKT-SEED-0028 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6f9c8f55-6dc3-5cf9-87f8-5f7d570c565a', '41ad0e0c-9fb2-5aef-a615-b64ab1e9c79a', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('11591b85-bd59-54d4-995b-f965b8610160', '41ad0e0c-9fb2-5aef-a615-b64ab1e9c79a', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0db5145e-9df7-5e9a-a05a-cb0ad05f1beb', '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a', '5cb6c28c-5472-5687-a3b2-bf01a79db757', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '907c101a-7d58-5ff2-ba58-f1615dcdf4b7', '5ed47e29-fe61-5a24-9c1d-de3e6647fe2a', '5cb6c28c-5472-5687-a3b2-bf01a79db757', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, '63e16513-c640-5772-bca7-28897e146084',
        1300.0000, 1300.00, 'Known', '41ad0e0c-9fb2-5aef-a615-b64ab1e9c79a', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0028-1', 'hash-TKT-SEED-0028-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('947539aa-00a2-5302-aa39-d48c9b87c440', '5cb6c28c-5472-5687-a3b2-bf01a79db757', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-18T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4104.82,
        StartedAt = '2026-10-18T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-18T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-18T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '5cb6c28c-5472-5687-a3b2-bf01a79db757' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ceb1c911-078b-569b-b791-7f452963c8d8', '5cb6c28c-5472-5687-a3b2-bf01a79db757', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 4104.82,
        'Visit #4 service for Marin Four Corners', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-18T16:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Four Corners', 'FF-SN-2025-0005', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ef49dafe-288a-5497-b926-6bafc076e122') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ef49dafe-288a-5497-b926-6bafc076e122', 'TKT-SEED-0029', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #5 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-19T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b0cb3e8d-eb24-5e54-a791-e12f62d09933', 'ef49dafe-288a-5497-b926-6bafc076e122', 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', 'E-Bike Firmware & Sensor Check', 650.00, 1, 0.00, 650.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('da463841-ad51-566f-b918-24e62324b15b', 'ef49dafe-288a-5497-b926-6bafc076e122', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('7e9698ea-e8c1-51b5-b883-29fba009413c', 'ef49dafe-288a-5497-b926-6bafc076e122', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-19T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1038.40,
        StartedAt = '2026-11-19T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-19T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-19T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'ef49dafe-288a-5497-b926-6bafc076e122' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '5dce25ae-8756-5cee-ad9b-f0252f13e621', 'ef49dafe-288a-5497-b926-6bafc076e122', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1038.40,
        'Visit #5 service for Marin Four Corners', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-19T17:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Four Corners', 'FF-SN-2025-0005', 'Senthil Kumar', 'Senthil Kumar', '2026-11-19T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ef34211c-0934-56f8-ac67-dd606ee6e38c') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ef34211c-0934-56f8-ac67-dd606ee6e38c', 'TKT-SEED-0030', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #6 service for Marin Four Corners',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-21T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('daf34928-ab9a-58f0-a67a-32099b24b2f4', 'ef34211c-0934-56f8-ac67-dd606ee6e38c', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0fe92906-33a3-5280-b6e1-3d6a44918f66', 'ef34211c-0934-56f8-ac67-dd606ee6e38c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-21T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-12-21T15:15:00+05:30'::timestamptz
    WHERE Id = 'ef34211c-0934-56f8-ac67-dd606ee6e38c';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'de6777c1-5e79-5b1c-bf82-a7411e951e2b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'TKT-SEED-0031', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #1 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-10T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('feaed246-b4d7-5afe-8859-5583fde795e2', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', 'Basic Tune-Up', 349.00, 1, 0.00, 349.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b56b5f5a-7c14-5f99-9064-d3f460420daf', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '4f23faa8-b72e-5225-8d95-2630719f4176', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f00817e3-65b2-5cd9-9d0d-bab0281f997c', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'ConsumedInTicket', -1, 0,
        262.2720, 262.27, 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '4f23faa8-b72e-5225-8d95-2630719f4176', 'TKT-SEED-0031', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'f00817e3-65b2-5cd9-9d0d-bab0281f997c' WHERE Id = '4f23faa8-b72e-5225-8d95-2630719f4176';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4d5c75b4-6afe-550b-836b-fff10e8dd1c4', v_main_center, 'JE-WIP-TKT-SEED-0031-1', '2026-07-10'::date, 'TicketPartUsage', 'bf089707-9e81-59b8-bc4e-9e835cec9177', 'WIP TKT-SEED-0031 FF-PAD-ROAD', 262.27, 262.27, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b37ac27b-4017-5f7b-a978-7d4274ed1904', '4d5c75b4-6afe-550b-836b-fff10e8dd1c4', 1, v_acc_wip, 262.27, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e7a3d0f9-ab06-5610-97fa-9e85bea47d77', '4d5c75b4-6afe-550b-836b-fff10e8dd1c4', 2, v_acc_inv, 0.00, 262.27, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6deaedfc-5e6d-5d47-b842-649516ec1001', '4f23faa8-b72e-5225-8d95-2630719f4176', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'bf089707-9e81-59b8-bc4e-9e835cec9177', '4f23faa8-b72e-5225-8d95-2630719f4176', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 1, 'f00817e3-65b2-5cd9-9d0d-bab0281f997c',
        262.2720, 262.27, 'Known', '4d5c75b4-6afe-550b-836b-fff10e8dd1c4', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0031-0', 'hash-TKT-SEED-0031-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'beea886c-d444-5b23-976e-7c13ab10f2db', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 260.00, 1, 0.00, 260.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '08e55881-242d-5b6e-8349-3e990fde2344', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'ConsumedInTicket', -1, 0,
        157.6263, 157.63, 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', 'beea886c-d444-5b23-976e-7c13ab10f2db', 'TKT-SEED-0031', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '08e55881-242d-5b6e-8349-3e990fde2344' WHERE Id = 'beea886c-d444-5b23-976e-7c13ab10f2db';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2bf04445-105c-5321-9df6-0f7b327e63b6', v_main_center, 'JE-WIP-TKT-SEED-0031-2', '2026-07-10'::date, 'TicketPartUsage', '2e4b799c-d82d-5bfb-91fc-b2cd29fc995f', 'WIP TKT-SEED-0031 FF-TUB-26', 157.63, 157.63, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f252bbca-0204-5ded-bb35-e2f8d57ed2af', '2bf04445-105c-5321-9df6-0f7b327e63b6', 1, v_acc_wip, 157.63, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0b2db37d-34a0-55e9-8553-0ce294bb32ab', '2bf04445-105c-5321-9df6-0f7b327e63b6', 2, v_acc_inv, 0.00, 157.63, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('ba0ce913-959b-5560-a526-e3f2c593042e', 'beea886c-d444-5b23-976e-7c13ab10f2db', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '2e4b799c-d82d-5bfb-91fc-b2cd29fc995f', 'beea886c-d444-5b23-976e-7c13ab10f2db', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 1, '08e55881-242d-5b6e-8349-3e990fde2344',
        157.6263, 157.63, 'Known', '2bf04445-105c-5321-9df6-0f7b327e63b6', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0031-1', 'hash-TKT-SEED-0031-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('67e1f6b5-4d8d-5772-a859-db6cc2331ffe', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-10T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1600.22,
        StartedAt = '2026-07-10T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-10T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-10T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'de6777c1-5e79-5b1c-bf82-a7411e951e2b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'fb288c7b-0913-5a42-ae6c-89b6b09f6f47', 'de6777c1-5e79-5b1c-bf82-a7411e951e2b', '917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1600.22,
        'Visit #1 service for Marin Fairfax 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-10T13:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Fairfax 1', 'FF-SN-2026-0006', 'Prakash Rajan', 'Prakash Rajan', '2026-07-10T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', 'TKT-SEED-0032', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #2 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-11T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('42b83023-29c7-502f-b464-28e4753a5f96', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7b675c2f-93fb-5ff4-a945-e25592cac59f', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Brake Outer Housing (2m Roll)', 180.00, 1, 0.00, 180.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '6d9f40cc-cdc2-5e07-9bea-6808a04f9d43', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'ConsumedInTicket', -1, 0,
        88.4000, 88.40, '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', '7b675c2f-93fb-5ff4-a945-e25592cac59f', 'TKT-SEED-0032', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '6d9f40cc-cdc2-5e07-9bea-6808a04f9d43' WHERE Id = '7b675c2f-93fb-5ff4-a945-e25592cac59f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('35b7d818-9253-5cfa-b36a-55276360afca', v_main_center, 'JE-WIP-TKT-SEED-0032-1', '2026-08-11'::date, 'TicketPartUsage', 'c0a7dbc7-ce39-5fdd-912b-b7a7676d9a14', 'WIP TKT-SEED-0032 FF-HSG-BRK', 88.40, 88.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f154c744-47f9-5343-8b51-41d9b8ef4131', '35b7d818-9253-5cfa-b36a-55276360afca', 1, v_acc_wip, 88.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d37cdfe4-f0f4-555e-ad03-04638adcb528', '35b7d818-9253-5cfa-b36a-55276360afca', 2, v_acc_inv, 0.00, 88.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6e209a93-c293-53b0-ae21-b9251d3fe3f9', '7b675c2f-93fb-5ff4-a945-e25592cac59f', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'c0a7dbc7-ce39-5fdd-912b-b7a7676d9a14', '7b675c2f-93fb-5ff4-a945-e25592cac59f', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 1, '6d9f40cc-cdc2-5e07-9bea-6808a04f9d43',
        88.4000, 88.40, 'Known', '35b7d818-9253-5cfa-b36a-55276360afca', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0032-0', 'hash-TKT-SEED-0032-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f8577d4f-d0bf-565c-a379-51c1a8ce55da', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-11T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 849.42,
        StartedAt = '2026-08-11T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-11T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-11T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'c994a2d7-c47f-52c5-a0f1-2fa57ab3fb7e', '27c8d5f4-988d-5a6f-8e18-d45499b1ebc5', '917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 849.42,
        'Visit #2 service for Marin Fairfax 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-11T14:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Fairfax 1', 'FF-SN-2026-0006', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-11T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a551fc71-eef8-57cb-b831-9622815c6708') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a551fc71-eef8-57cb-b831-9622815c6708', 'TKT-SEED-0033', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #3 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-12T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('2fe38e98-1b72-5781-b516-a22912104e83', 'a551fc71-eef8-57cb-b831-9622815c6708', '4a101f91-beee-5d84-9646-12b6d2fa398c', 'Mechanical Brake Adjustment', 220.00, 1, 0.00, 220.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('dd08de69-8ec7-5b1e-a35f-a4e6d0ffa651', 'a551fc71-eef8-57cb-b831-9622815c6708', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('544438f5-b65f-59fa-966c-a1e073b2a7b7', 'a551fc71-eef8-57cb-b831-9622815c6708', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-12T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 553.42,
        StartedAt = '2026-09-12T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-12T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-12T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'a551fc71-eef8-57cb-b831-9622815c6708' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '0c934cf8-058d-5777-b8e6-918a9a29ab6a', 'a551fc71-eef8-57cb-b831-9622815c6708', '917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 553.42,
        'Visit #3 service for Marin Fairfax 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-12T15:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Fairfax 1', 'FF-SN-2026-0006', 'Senthil Kumar', 'Senthil Kumar', '2026-09-12T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'TKT-SEED-0034', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #4 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-14T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4800b527-58e7-5953-a679-8cbaed5594be', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd448a31d-cf8c-5656-9ccb-71e952fe62aa', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 2450.00, 1, 0.00, 2450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'df32553a-d087-5722-9abf-dacb1eaad350', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'ConsumedInTicket', -1, 0,
        1504.3750, 1504.38, '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'd448a31d-cf8c-5656-9ccb-71e952fe62aa', 'TKT-SEED-0034', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'df32553a-d087-5722-9abf-dacb1eaad350' WHERE Id = 'd448a31d-cf8c-5656-9ccb-71e952fe62aa';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3e386195-97b3-5e29-bcfc-c466d02da14c', v_main_center, 'JE-WIP-TKT-SEED-0034-1', '2026-10-14'::date, 'TicketPartUsage', '31b674d3-af67-56d6-ae89-8c8fc87f4ade', 'WIP TKT-SEED-0034 FF-TYR-29', 1504.38, 1504.38, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e184073e-b195-5ef7-9de3-24e2ccc392ef', '3e386195-97b3-5e29-bcfc-c466d02da14c', 1, v_acc_wip, 1504.38, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('38f69867-45c6-5dfa-86f9-a4b4a42e82bd', '3e386195-97b3-5e29-bcfc-c466d02da14c', 2, v_acc_inv, 0.00, 1504.38, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('cee50677-9037-5cec-9084-7e18b655a25b', 'd448a31d-cf8c-5656-9ccb-71e952fe62aa', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '31b674d3-af67-56d6-ae89-8c8fc87f4ade', 'd448a31d-cf8c-5656-9ccb-71e952fe62aa', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 1, 'df32553a-d087-5722-9abf-dacb1eaad350',
        1504.3750, 1504.38, 'Known', '3e386195-97b3-5e29-bcfc-c466d02da14c', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0034-0', 'hash-TKT-SEED-0034-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1f903b4d-fa6e-5c43-a496-a36c3887ae22', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', '35e193a9-67bd-5144-b0dd-cb67f56965c9', '3x9 Front Derailleur Top-Swing', 1050.00, 1, 0.00, 1050.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c818b08d-3846-55fd-ba53-be732b3e55a1', v_main_center, '35e193a9-67bd-5144-b0dd-cb67f56965c9', 'ConsumedInTicket', -1, 0,
        689.7500, 689.75, '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', '1f903b4d-fa6e-5c43-a496-a36c3887ae22', 'TKT-SEED-0034', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c818b08d-3846-55fd-ba53-be732b3e55a1' WHERE Id = '1f903b4d-fa6e-5c43-a496-a36c3887ae22';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d40cd33e-86b5-5c91-aeef-a199c8d363e5', v_main_center, 'JE-WIP-TKT-SEED-0034-2', '2026-10-14'::date, 'TicketPartUsage', '79a89034-324c-5b53-9bdd-04163fc6190e', 'WIP TKT-SEED-0034 FF-DER-F3', 689.75, 689.75, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('91a21be4-75c3-5a0d-ad00-1ca87163f24c', 'd40cd33e-86b5-5c91-aeef-a199c8d363e5', 1, v_acc_wip, 689.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dddb8310-e373-5b55-9872-fbcd727b3727', 'd40cd33e-86b5-5c91-aeef-a199c8d363e5', 2, v_acc_inv, 0.00, 689.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('3a92821b-43ad-5398-ab1f-2c0449b40197', '1f903b4d-fa6e-5c43-a496-a36c3887ae22', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', v_main_center, '35e193a9-67bd-5144-b0dd-cb67f56965c9', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '79a89034-324c-5b53-9bdd-04163fc6190e', '1f903b4d-fa6e-5c43-a496-a36c3887ae22', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', v_main_center, '35e193a9-67bd-5144-b0dd-cb67f56965c9', 1, 'c818b08d-3846-55fd-ba53-be732b3e55a1',
        689.7500, 689.75, 'Known', 'd40cd33e-86b5-5c91-aeef-a199c8d363e5', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0034-1', 'hash-TKT-SEED-0034-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c0d203f9-a347-5ece-afa6-994ca4ee07e8', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-14T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4279.40,
        StartedAt = '2026-10-14T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-14T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-14T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '1db307eb-5e4f-5651-9379-8982442bc2d0', '1bc1f3f5-3cb8-5940-9cc6-0e1f687ca94e', '917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 4279.40,
        'Visit #4 service for Marin Fairfax 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-14T16:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Fairfax 1', 'FF-SN-2026-0006', 'Murugan Selvam', 'Murugan Selvam', '2026-10-14T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067', 'TKT-SEED-0035', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_asgn, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #5 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-15T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('c4d79cdb-6ef6-56b3-8316-35b0d46c3f94', '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067', '717421fa-dfc8-555e-ac75-4c56d29bf83b', 'Brake Rotor Truing & Alignment', 250.00, 1, 0.00, 250.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8c0497c5-cdbe-509b-af8a-3a6b01a6111f', '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('a35df89f-423d-5478-9597-8d9b0093745e', '3f5d7e83-4eb7-55e7-b470-7c3cbf02b067', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-15T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a30699c9-3043-5c27-bdab-96ee01d7e771') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a30699c9-3043-5c27-bdab-96ee01d7e771', 'TKT-SEED-0036', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020002', 'meenakshi.s@example.com', 'Visit #6 service for Marin Fairfax 1',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-17T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 730, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('49fa35c9-8681-5c39-bf52-7bb16925c03b', 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd9c23645-84dd-5769-997a-57a7281003e0', 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Sealed Cartridge Hub Bearing 6000-2RS', 220.00, 1, 0.00, 220.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '63855f59-403d-5ef9-b751-38e80c05c86a', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'ConsumedInTicket', -1, 0,
        95.0000, 95.00, 'a30699c9-3043-5c27-bdab-96ee01d7e771', 'd9c23645-84dd-5769-997a-57a7281003e0', 'TKT-SEED-0036', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '63855f59-403d-5ef9-b751-38e80c05c86a' WHERE Id = 'd9c23645-84dd-5769-997a-57a7281003e0';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1fcb9600-4b4e-544f-965e-45cd1e0ee7d6', v_main_center, 'JE-WIP-TKT-SEED-0036-1', '2026-12-17'::date, 'TicketPartUsage', 'b138ac39-7434-509a-a8ea-185dac14a142', 'WIP TKT-SEED-0036 FF-BRG-HUB', 95.00, 95.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('188064f6-ae32-5938-a79c-d4b1bd1f5883', '1fcb9600-4b4e-544f-965e-45cd1e0ee7d6', 1, v_acc_wip, 95.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d549930a-788d-57c2-9092-8491b9ddfc00', '1fcb9600-4b4e-544f-965e-45cd1e0ee7d6', 2, v_acc_inv, 0.00, 95.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6abbed56-3d63-5281-91f3-ddd408ed6e0f', 'd9c23645-84dd-5769-997a-57a7281003e0', 'a30699c9-3043-5c27-bdab-96ee01d7e771', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'b138ac39-7434-509a-a8ea-185dac14a142', 'd9c23645-84dd-5769-997a-57a7281003e0', 'a30699c9-3043-5c27-bdab-96ee01d7e771', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 1, '63855f59-403d-5ef9-b751-38e80c05c86a',
        95.0000, 95.00, 'Known', '1fcb9600-4b4e-544f-965e-45cd1e0ee7d6', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0036-0', 'hash-TKT-SEED-0036-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0397c693-17e1-5698-bdad-3ee76d42186f', 'a30699c9-3043-5c27-bdab-96ee01d7e771', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-17T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 590.00,
        StartedAt = '2026-12-17T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-17T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-17T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'a30699c9-3043-5c27-bdab-96ee01d7e771' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '8284b0aa-c8c3-5b23-bcf0-18f52c32fa95', 'a30699c9-3043-5c27-bdab-96ee01d7e771', '917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 590.00,
        'Visit #6 service for Marin Fairfax 1', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-17T18:15:00+05:30'::timestamptz,
        'Meenakshi Sundaram', '+919000020002', 'Marin', 'Fairfax 1', 'FF-SN-2026-0006', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-17T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4b978519-590e-5560-88ca-01a0a1b45b82') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4b978519-590e-5560-88ca-01a0a1b45b82', 'TKT-SEED-0037', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020003', 'anand.pillai@example.com', 'Visit #1 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-11T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('91365509-bd38-5ae6-92d8-f9e7c8e8e539', '4b978519-590e-5560-88ca-01a0a1b45b82', '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', 'Gear Tuning & Derailleur Indexing', 299.00, 1, 0.00, 299.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3c41875b-b37a-500b-969f-9e0d20a3b6bf', '4b978519-590e-5560-88ca-01a0a1b45b82', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('243a4d47-93d3-5558-83d3-a0368e80df3e', '4b978519-590e-5560-88ca-01a0a1b45b82', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-11T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 824.82,
        StartedAt = '2026-07-11T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-11T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-11T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '4b978519-590e-5560-88ca-01a0a1b45b82' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'deaba631-206a-527a-9bd0-ed26ac53bfdb', '4b978519-590e-5560-88ca-01a0a1b45b82', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 824.82,
        'Visit #1 service for Scott Aspect 940', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-11T13:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Aspect 940', 'FF-SN-2024-0007', 'Senthil Kumar', 'Senthil Kumar', '2026-07-11T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '8547e117-92b5-5b19-8ad4-1e043cc94017') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '8547e117-92b5-5b19-8ad4-1e043cc94017', 'TKT-SEED-0038', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020003', 'anand.pillai@example.com', 'Visit #2 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-12T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('62186f0d-7320-5a1a-a27b-8e91b3bdd9ba', '8547e117-92b5-5b19-8ad4-1e043cc94017', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '75da2d52-b602-5d8e-85af-993bd06c0cc9', '8547e117-92b5-5b19-8ad4-1e043cc94017', 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Lock-On MTB Handlebar Grips', 490.00, 1, 0.00, 490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'dfb31397-7c0c-5ba4-80c7-ff767d3415bc', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'ConsumedInTicket', -1, 0,
        240.0000, 240.00, '8547e117-92b5-5b19-8ad4-1e043cc94017', '75da2d52-b602-5d8e-85af-993bd06c0cc9', 'TKT-SEED-0038', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'dfb31397-7c0c-5ba4-80c7-ff767d3415bc' WHERE Id = '75da2d52-b602-5d8e-85af-993bd06c0cc9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('772754d9-ae87-5ade-b041-668b9784e8aa', v_main_center, 'JE-WIP-TKT-SEED-0038-1', '2026-08-12'::date, 'TicketPartUsage', '92958a5c-2f1c-54a1-9864-a1b0d8f65252', 'WIP TKT-SEED-0038 FF-GRP-LCK', 240.00, 240.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f534d17-5d9d-5f97-8613-4de3d8e3c694', '772754d9-ae87-5ade-b041-668b9784e8aa', 1, v_acc_wip, 240.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4f849e40-be60-5be5-ad3d-906e7d84e407', '772754d9-ae87-5ade-b041-668b9784e8aa', 2, v_acc_inv, 0.00, 240.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('cbcb8d57-4511-5b7e-aba6-ea59c546efd1', '75da2d52-b602-5d8e-85af-993bd06c0cc9', '8547e117-92b5-5b19-8ad4-1e043cc94017', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '92958a5c-2f1c-54a1-9864-a1b0d8f65252', '75da2d52-b602-5d8e-85af-993bd06c0cc9', '8547e117-92b5-5b19-8ad4-1e043cc94017', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 1, 'dfb31397-7c0c-5ba4-80c7-ff767d3415bc',
        240.0000, 240.00, 'Known', '772754d9-ae87-5ade-b041-668b9784e8aa', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0038-0', 'hash-TKT-SEED-0038-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('cf391063-f2bf-5141-8e3e-7f6c030a5270', '8547e117-92b5-5b19-8ad4-1e043cc94017', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-12T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 926.40,
        StartedAt = '2026-08-12T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-12T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-12T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '8547e117-92b5-5b19-8ad4-1e043cc94017' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '8891534d-d59f-58f0-8662-5d64dec3b4e9', '8547e117-92b5-5b19-8ad4-1e043cc94017', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 926.40,
        'Visit #2 service for Scott Aspect 940', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-12T14:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Aspect 940', 'FF-SN-2024-0007', 'Murugan Selvam', 'Murugan Selvam', '2026-08-12T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '50f123d4-7be7-5351-983a-ab6dd7033500') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '50f123d4-7be7-5351-983a-ab6dd7033500', 'TKT-SEED-0039', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020003', 'anand.pillai@example.com', 'Visit #3 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-13T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('d419ef88-09a6-54db-b4fc-4e77b0ed3067', '50f123d4-7be7-5351-983a-ab6dd7033500', 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', 'Gear Cable & Housing Replacement', 300.00, 1, 0.00, 300.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('859e3166-c0e6-5de1-9b56-9be0860f91dc', '50f123d4-7be7-5351-983a-ab6dd7033500', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '364796d2-41e6-54be-a4b3-e711d8f59c33', '50f123d4-7be7-5351-983a-ab6dd7033500', 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', '180mm Centerlock Brake Rotor', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'cb4417b0-ddd3-593d-8f7c-5e4d51c0c743', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'ConsumedInTicket', -1, 0,
        720.0000, 720.00, '50f123d4-7be7-5351-983a-ab6dd7033500', '364796d2-41e6-54be-a4b3-e711d8f59c33', 'TKT-SEED-0039', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'cb4417b0-ddd3-593d-8f7c-5e4d51c0c743' WHERE Id = '364796d2-41e6-54be-a4b3-e711d8f59c33';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fb29ddd3-96e6-51f6-a357-52e04c8357a8', v_main_center, 'JE-WIP-TKT-SEED-0039-1', '2026-09-13'::date, 'TicketPartUsage', 'bf256c22-86a1-59af-88df-7be7b74d4079', 'WIP TKT-SEED-0039 FF-ROT-180', 720.00, 720.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f7037eea-b8ce-5441-b9ae-ad27e15c37a6', 'fb29ddd3-96e6-51f6-a357-52e04c8357a8', 1, v_acc_wip, 720.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6efcd0ec-000b-5ae7-9a67-df3d5f4a600e', 'fb29ddd3-96e6-51f6-a357-52e04c8357a8', 2, v_acc_inv, 0.00, 720.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('45e4cbd9-d6c9-5fb4-b4c6-0fcb2f484d72', '364796d2-41e6-54be-a4b3-e711d8f59c33', '50f123d4-7be7-5351-983a-ab6dd7033500', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'bf256c22-86a1-59af-88df-7be7b74d4079', '364796d2-41e6-54be-a4b3-e711d8f59c33', '50f123d4-7be7-5351-983a-ab6dd7033500', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 1, 'cb4417b0-ddd3-593d-8f7c-5e4d51c0c743',
        720.0000, 720.00, 'Known', 'fb29ddd3-96e6-51f6-a357-52e04c8357a8', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0039-0', 'hash-TKT-SEED-0039-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c29afb7c-de1f-5bfa-81c9-03c3a353d5eb', '50f123d4-7be7-5351-983a-ab6dd7033500', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-13T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2285.00,
        StartedAt = '2026-09-13T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-13T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-13T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '50f123d4-7be7-5351-983a-ab6dd7033500' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ad2e8502-9de5-577b-abf4-fadf6168ead0', '50f123d4-7be7-5351-983a-ab6dd7033500', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2285.00,
        'Visit #3 service for Scott Aspect 940', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-13T15:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Aspect 940', 'FF-SN-2024-0007', 'Prakash Rajan', 'Prakash Rajan', '2026-09-13T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'aafd4957-74b0-5898-9dd5-f9ef0b8c83c1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'aafd4957-74b0-5898-9dd5-f9ef0b8c83c1', 'TKT-SEED-0040', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_asgn, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020003', 'anand.pillai@example.com', 'Visit #4 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-15T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3fc6e892-8207-58ac-ab91-c81f1e448da4', 'aafd4957-74b0-5898-9dd5-f9ef0b8c83c1', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3b0abfbc-7260-5ea3-b11b-50e75435e932', 'aafd4957-74b0-5898-9dd5-f9ef0b8c83c1', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-15T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5695fbc7-2388-575e-aca8-781b547ec4db') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5695fbc7-2388-575e-aca8-781b547ec4db', 'TKT-SEED-0041', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020003', 'anand.pillai@example.com', 'Visit #5 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-16T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ef3a3d21-b0aa-5ed1-a7aa-094d063c63f9', '5695fbc7-2388-575e-aca8-781b547ec4db', 'bc551533-9f67-53a6-9172-b1132be93062', 'Chain & Cassette Replacement', 350.00, 1, 0.00, 350.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3348664f-b30a-5f69-88a7-44b36310945e', '5695fbc7-2388-575e-aca8-781b547ec4db', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('12c1c70f-e5d4-5811-bfae-50667927baeb', '5695fbc7-2388-575e-aca8-781b547ec4db', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-16T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 883.82,
        StartedAt = '2026-11-16T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-16T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-16T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '5695fbc7-2388-575e-aca8-781b547ec4db' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '25b81c27-0759-5a9d-8132-9c6642714f31', '5695fbc7-2388-575e-aca8-781b547ec4db', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 883.82,
        'Visit #5 service for Scott Aspect 940', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-16T17:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Aspect 940', 'FF-SN-2024-0007', 'Senthil Kumar', 'Senthil Kumar', '2026-11-16T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '273f7981-d12d-5875-aaac-16267f153e9b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '273f7981-d12d-5875-aaac-16267f153e9b', 'TKT-SEED-0042', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020003', 'anand.pillai@example.com', 'Visit #6 service for Scott Aspect 940',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-18T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 731, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4383d194-ecc5-5b8b-9f78-a3328554e063', '273f7981-d12d-5875-aaac-16267f153e9b', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7fb7d473-70bd-5e1a-ba13-6be207490a0c', '273f7981-d12d-5875-aaac-16267f153e9b', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 340.00, 1, 0.00, 340.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'dc76e7e5-0f98-57a6-9eef-4ccf60c53310', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'ConsumedInTicket', -1, 0,
        202.3230, 202.32, '273f7981-d12d-5875-aaac-16267f153e9b', '7fb7d473-70bd-5e1a-ba13-6be207490a0c', 'TKT-SEED-0042', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'dc76e7e5-0f98-57a6-9eef-4ccf60c53310' WHERE Id = '7fb7d473-70bd-5e1a-ba13-6be207490a0c';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8e6383db-a5a0-5ef6-b9da-5ff43653741d', v_main_center, 'JE-WIP-TKT-SEED-0042-1', '2026-12-18'::date, 'TicketPartUsage', '052ed730-cdcf-5e06-bdf8-19d5b1b80e0d', 'WIP TKT-SEED-0042 FF-CHN-SS', 202.32, 202.32, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('56b34868-bab2-52c6-be7e-be0934a77a36', '8e6383db-a5a0-5ef6-b9da-5ff43653741d', 1, v_acc_wip, 202.32, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('69015938-39d8-5595-9c1c-1d0ccb2c2375', '8e6383db-a5a0-5ef6-b9da-5ff43653741d', 2, v_acc_inv, 0.00, 202.32, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6c71c908-1e3c-530b-95f6-ec4d56dd1b5c', '7fb7d473-70bd-5e1a-ba13-6be207490a0c', '273f7981-d12d-5875-aaac-16267f153e9b', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '052ed730-cdcf-5e06-bdf8-19d5b1b80e0d', '7fb7d473-70bd-5e1a-ba13-6be207490a0c', '273f7981-d12d-5875-aaac-16267f153e9b', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 1, 'dc76e7e5-0f98-57a6-9eef-4ccf60c53310',
        202.3230, 202.32, 'Known', '8e6383db-a5a0-5ef6-b9da-5ff43653741d', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0042-0', 'hash-TKT-SEED-0042-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f0518b1f-2875-509e-8dbc-bc2eeef739d2', '273f7981-d12d-5875-aaac-16267f153e9b', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-18T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 852.80,
        StartedAt = '2026-12-18T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-18T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-18T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '273f7981-d12d-5875-aaac-16267f153e9b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b7af352c-f108-5d96-95dc-423f9d1d7cdf', '273f7981-d12d-5875-aaac-16267f153e9b', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 852.80,
        'Visit #6 service for Scott Aspect 940', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-18T18:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Aspect 940', 'FF-SN-2024-0007', 'Murugan Selvam', 'Murugan Selvam', '2026-12-18T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', 'TKT-SEED-0043', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020003', 'anand.pillai@example.com', 'Visit #1 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-12T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('453c14ec-82bd-5fdf-b1b1-223aee8718a1', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', 'Spoke Replacement & Re-Tension', 350.00, 1, 0.00, 350.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f8a79577-2bb7-55cd-8f90-3ba75c4f256b', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'aac8d956-23f0-57b1-bf5d-f4bde9593d7a', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '67cfe720-bd75-5402-abfd-86c1cf252048', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', 'aac8d956-23f0-57b1-bf5d-f4bde9593d7a', 'TKT-SEED-0043', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '67cfe720-bd75-5402-abfd-86c1cf252048' WHERE Id = 'aac8d956-23f0-57b1-bf5d-f4bde9593d7a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('733b258b-ca1d-5e18-8110-22c978efba24', v_main_center, 'JE-WIP-TKT-SEED-0043-1', '2026-07-12'::date, 'TicketPartUsage', 'ca5ac4dc-906a-5693-9ab2-882891d67415', 'WIP TKT-SEED-0043 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9f588d3c-2cc9-5145-a9e8-f12dc92c1025', '733b258b-ca1d-5e18-8110-22c978efba24', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('30f9c74a-98d6-5b5c-a810-987046a1d47e', '733b258b-ca1d-5e18-8110-22c978efba24', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0de4f67e-5223-5c2b-9c31-b2034240be44', 'aac8d956-23f0-57b1-bf5d-f4bde9593d7a', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'ca5ac4dc-906a-5693-9ab2-882891d67415', 'aac8d956-23f0-57b1-bf5d-f4bde9593d7a', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, '67cfe720-bd75-5402-abfd-86c1cf252048',
        1300.0000, 1300.00, 'Known', '733b258b-ca1d-5e18-8110-22c978efba24', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0043-0', 'hash-TKT-SEED-0043-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '406054c7-a20e-565a-bd86-90e432a7679d', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 110.00, 1, 0.00, 110.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd5ef60b5-a745-573d-a934-4036adc5c650', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'ConsumedInTicket', -1, 0,
        48.1500, 48.15, 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', '406054c7-a20e-565a-bd86-90e432a7679d', 'TKT-SEED-0043', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd5ef60b5-a745-573d-a934-4036adc5c650' WHERE Id = '406054c7-a20e-565a-bd86-90e432a7679d';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0e3ed70a-0ddc-504b-a026-b87b0c4bf73b', v_main_center, 'JE-WIP-TKT-SEED-0043-2', '2026-07-12'::date, 'TicketPartUsage', '54708e59-b453-583c-8e07-5c2109d9a70f', 'WIP TKT-SEED-0043 FF-CBL-BRK', 48.15, 48.15, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bcc3c80c-900e-5535-a3c1-14da4f045ce3', '0e3ed70a-0ddc-504b-a026-b87b0c4bf73b', 1, v_acc_wip, 48.15, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b085a7aa-5f26-57fb-b581-24578143bc27', '0e3ed70a-0ddc-504b-a026-b87b0c4bf73b', 2, v_acc_inv, 0.00, 48.15, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('9289330c-d3a5-5fba-80af-f1db66d9d305', '406054c7-a20e-565a-bd86-90e432a7679d', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '54708e59-b453-583c-8e07-5c2109d9a70f', '406054c7-a20e-565a-bd86-90e432a7679d', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 1, 'd5ef60b5-a745-573d-a934-4036adc5c650',
        48.1500, 48.15, 'Known', '0e3ed70a-0ddc-504b-a026-b87b0c4bf73b', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0043-1', 'hash-TKT-SEED-0043-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c221137d-4130-5a81-80d6-432cd82a3f10', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-12T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3175.50,
        StartedAt = '2026-07-12T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-12T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-12T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '26a9f239-5c56-5559-8c4b-46e449e9554f', 'a849d5ae-1af4-5896-92fa-af29cf1f4cfa', 'e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 3175.50,
        'Visit #1 service for Scott Speedster 30', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-12T13:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Speedster 30', 'FF-SN-2025-0008', 'Prakash Rajan', 'Prakash Rajan', '2026-07-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '88284d9e-f35c-5ff6-96ee-93501625c1b8') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '88284d9e-f35c-5ff6-96ee-93501625c1b8', 'TKT-SEED-0044', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020003', 'anand.pillai@example.com', 'Visit #2 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-13T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bd3e8bae-8bad-5a1a-ba76-a5d795645c3f', '88284d9e-f35c-5ff6-96ee-93501625c1b8', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '717c4f44-a65f-5343-8dc7-227a7df8ab81', '88284d9e-f35c-5ff6-96ee-93501625c1b8', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 650.00, 1, 0.00, 650.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '477a1419-6d32-562c-b4c9-8680efb45d66', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'ConsumedInTicket', -1, 0,
        357.4287, 357.43, '88284d9e-f35c-5ff6-96ee-93501625c1b8', '717c4f44-a65f-5343-8dc7-227a7df8ab81', 'TKT-SEED-0044', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '477a1419-6d32-562c-b4c9-8680efb45d66' WHERE Id = '717c4f44-a65f-5343-8dc7-227a7df8ab81';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d57eeca4-2cdb-50e1-8e5b-8c55e5e7e32b', v_main_center, 'JE-WIP-TKT-SEED-0044-1', '2026-08-13'::date, 'TicketPartUsage', '1ac56c34-ac38-522b-9a48-821a67ec47fe', 'WIP TKT-SEED-0044 FF-PAD-MET', 357.43, 357.43, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('68afefe0-7e6b-53ca-9831-2eea57062630', 'd57eeca4-2cdb-50e1-8e5b-8c55e5e7e32b', 1, v_acc_wip, 357.43, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ca654c4f-2cb0-5337-9380-b31a7caa7664', 'd57eeca4-2cdb-50e1-8e5b-8c55e5e7e32b', 2, v_acc_inv, 0.00, 357.43, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c5847139-02a3-558a-afc3-3b91f3df6110', '717c4f44-a65f-5343-8dc7-227a7df8ab81', '88284d9e-f35c-5ff6-96ee-93501625c1b8', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '1ac56c34-ac38-522b-9a48-821a67ec47fe', '717c4f44-a65f-5343-8dc7-227a7df8ab81', '88284d9e-f35c-5ff6-96ee-93501625c1b8', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 1, '477a1419-6d32-562c-b4c9-8680efb45d66',
        357.4287, 357.43, 'Known', 'd57eeca4-2cdb-50e1-8e5b-8c55e5e7e32b', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0044-0', 'hash-TKT-SEED-0044-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('29b34413-0400-58a1-9991-3b6f7e14269c', '88284d9e-f35c-5ff6-96ee-93501625c1b8', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-13T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1200.00,
        StartedAt = '2026-08-13T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-13T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-13T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '88284d9e-f35c-5ff6-96ee-93501625c1b8' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '5e04b614-2d0b-52ed-b65a-0d99e81bc472', '88284d9e-f35c-5ff6-96ee-93501625c1b8', 'e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1200.00,
        'Visit #2 service for Scott Speedster 30', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-13T14:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Speedster 30', 'FF-SN-2025-0008', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-13T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5e00cb91-e2e5-5766-8210-84b0a9fe52f1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5e00cb91-e2e5-5766-8210-84b0a9fe52f1', 'TKT-SEED-0045', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_asgn, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020003', 'anand.pillai@example.com', 'Visit #3 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-14T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bdc179b7-9237-5670-8938-93eef1e9fa63', '5e00cb91-e2e5-5766-8210-84b0a9fe52f1', '547dfee4-66a9-587a-9386-0f8439c1dfc6', 'Puncture Repair & Tube Replacement', 150.00, 1, 0.00, 150.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0bb5eda2-e9a4-5705-8746-2938e3f39ef8', '5e00cb91-e2e5-5766-8210-84b0a9fe52f1', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('a90c5f24-3ccc-564a-83d0-3bc871526968', '5e00cb91-e2e5-5766-8210-84b0a9fe52f1', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-14T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', 'TKT-SEED-0046', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020003', 'anand.pillai@example.com', 'Visit #4 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-16T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9a4d84b0-3294-5957-b0c7-d0250da7a83a', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '07c75280-386a-5a2a-bac7-15602439dbd0', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 260.00, 1, 0.00, 260.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '84d90c7e-39dd-5bf8-a0ae-b5342894d7b6', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'ConsumedInTicket', -1, 0,
        157.6263, 157.63, 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '07c75280-386a-5a2a-bac7-15602439dbd0', 'TKT-SEED-0046', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '84d90c7e-39dd-5bf8-a0ae-b5342894d7b6' WHERE Id = '07c75280-386a-5a2a-bac7-15602439dbd0';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('09389209-9a23-5f51-9b92-0133ecdbcabb', v_main_center, 'JE-WIP-TKT-SEED-0046-1', '2026-10-16'::date, 'TicketPartUsage', '7b183528-8783-5112-9991-09fbb53b2ebf', 'WIP TKT-SEED-0046 FF-TUB-26', 157.63, 157.63, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('748df9be-508c-550d-beab-26cce80851ce', '09389209-9a23-5f51-9b92-0133ecdbcabb', 1, v_acc_wip, 157.63, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ddcbecce-17db-5e20-9a0f-7ed6ac0f8f7a', '09389209-9a23-5f51-9b92-0133ecdbcabb', 2, v_acc_inv, 0.00, 157.63, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('fd3c826c-ab1d-5b0f-875e-6866b1cb8848', '07c75280-386a-5a2a-bac7-15602439dbd0', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '7b183528-8783-5112-9991-09fbb53b2ebf', '07c75280-386a-5a2a-bac7-15602439dbd0', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 1, '84d90c7e-39dd-5bf8-a0ae-b5342894d7b6',
        157.6263, 157.63, 'Known', '09389209-9a23-5f51-9b92-0133ecdbcabb', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0046-0', 'hash-TKT-SEED-0046-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '651f0859-c4de-504e-a3ba-05e41a0af135', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '10baa4b3-114a-5446-9848-11c0276f3e55', 'MTB Tyre 27.5x2.20 Wire Bead', 1490.00, 1, 0.00, 1490.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'ff63c73e-a72a-5c8a-9b6f-cc267dc7ded6', v_main_center, '10baa4b3-114a-5446-9848-11c0276f3e55', 'ConsumedInTicket', -1, 0,
        1077.3400, 1077.34, 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', '651f0859-c4de-504e-a3ba-05e41a0af135', 'TKT-SEED-0046', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'ff63c73e-a72a-5c8a-9b6f-cc267dc7ded6' WHERE Id = '651f0859-c4de-504e-a3ba-05e41a0af135';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('37fda6ee-9d14-5940-9be8-ed9317f8cf02', v_main_center, 'JE-WIP-TKT-SEED-0046-2', '2026-10-16'::date, 'TicketPartUsage', '35808b43-6448-5e18-b5fe-2f3ba6c35358', 'WIP TKT-SEED-0046 FF-TYR-275', 1077.34, 1077.34, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1b9a0b38-c1b6-5d40-8cf9-c6d334757b2c', '37fda6ee-9d14-5940-9be8-ed9317f8cf02', 1, v_acc_wip, 1077.34, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f49ecabf-4373-573e-b992-c988bfde086a', '37fda6ee-9d14-5940-9be8-ed9317f8cf02', 2, v_acc_inv, 0.00, 1077.34, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('ea1a3fbd-d052-5def-8683-3abe2cd5b18c', '651f0859-c4de-504e-a3ba-05e41a0af135', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', v_main_center, '10baa4b3-114a-5446-9848-11c0276f3e55', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '35808b43-6448-5e18-b5fe-2f3ba6c35358', '651f0859-c4de-504e-a3ba-05e41a0af135', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', v_main_center, '10baa4b3-114a-5446-9848-11c0276f3e55', 1, 'ff63c73e-a72a-5c8a-9b6f-cc267dc7ded6',
        1077.3400, 1077.34, 'Known', '37fda6ee-9d14-5940-9be8-ed9317f8cf02', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0046-1', 'hash-TKT-SEED-0046-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ba57038f-ed49-5d66-8b26-31c177aeca89', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-16T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2596.00,
        StartedAt = '2026-10-16T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-16T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-16T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '058b8e83-e7dd-50b3-bb8a-9db6526f65d4', 'ed8bae3e-4df8-5f27-b6fd-8133c16c09bd', 'e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 2596.00,
        'Visit #4 service for Scott Speedster 30', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-16T16:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Speedster 30', 'FF-SN-2025-0008', 'Murugan Selvam', 'Murugan Selvam', '2026-10-16T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '12b14058-4813-5b05-b318-5f6282ac2ebd') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '12b14058-4813-5b05-b318-5f6282ac2ebd', 'TKT-SEED-0047', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020003', 'anand.pillai@example.com', 'Visit #5 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-17T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('7678c2b0-e717-5adb-8e5f-69970861ffa0', '12b14058-4813-5b05-b318-5f6282ac2ebd', '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', 'Bottom Bracket Replacement', 550.00, 1, 0.00, 550.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5366600e-ef04-5234-b101-5cc9c7b84b5a', '12b14058-4813-5b05-b318-5f6282ac2ebd', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd9256450-0f0a-516b-981e-30b6f2ee178d', '12b14058-4813-5b05-b318-5f6282ac2ebd', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 1950.00, 1, 0.00, 1950.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1190de3d-cc86-5e75-95c5-3535ceff8c47', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'ConsumedInTicket', -1, 0,
        1120.7625, 1120.76, '12b14058-4813-5b05-b318-5f6282ac2ebd', 'd9256450-0f0a-516b-981e-30b6f2ee178d', 'TKT-SEED-0047', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '1190de3d-cc86-5e75-95c5-3535ceff8c47' WHERE Id = 'd9256450-0f0a-516b-981e-30b6f2ee178d';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('50477759-2b6c-54db-bdb6-c53021cf3588', v_main_center, 'JE-WIP-TKT-SEED-0047-1', '2026-11-17'::date, 'TicketPartUsage', '45f8746c-a4c8-578f-ac24-2153352a741a', 'WIP TKT-SEED-0047 FF-TYR-700', 1120.76, 1120.76, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c77246ee-de8c-584c-bedc-0a8d146248c1', '50477759-2b6c-54db-bdb6-c53021cf3588', 1, v_acc_wip, 1120.76, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ff323cc4-3aa8-5f59-8f87-80a6ea016649', '50477759-2b6c-54db-bdb6-c53021cf3588', 2, v_acc_inv, 0.00, 1120.76, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('94d4b844-522c-5331-a00b-34bf9eec5570', 'd9256450-0f0a-516b-981e-30b6f2ee178d', '12b14058-4813-5b05-b318-5f6282ac2ebd', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '45f8746c-a4c8-578f-ac24-2153352a741a', 'd9256450-0f0a-516b-981e-30b6f2ee178d', '12b14058-4813-5b05-b318-5f6282ac2ebd', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 1, '1190de3d-cc86-5e75-95c5-3535ceff8c47',
        1120.7625, 1120.76, 'Known', '50477759-2b6c-54db-bdb6-c53021cf3588', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0047-0', 'hash-TKT-SEED-0047-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('e5609ab2-381e-5c4d-bd15-2fbc19fde772', '12b14058-4813-5b05-b318-5f6282ac2ebd', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-17T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3835.00,
        StartedAt = '2026-11-17T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-17T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-17T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '12b14058-4813-5b05-b318-5f6282ac2ebd' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'dc7f350b-c8c9-5b03-a6b7-d85a423ad0d3', '12b14058-4813-5b05-b318-5f6282ac2ebd', 'e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 3835.00,
        'Visit #5 service for Scott Speedster 30', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-17T17:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Speedster 30', 'FF-SN-2025-0008', 'Prakash Rajan', 'Prakash Rajan', '2026-11-17T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7daf5b52-dd60-5886-b5e7-68f2524a6935') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7daf5b52-dd60-5886-b5e7-68f2524a6935', 'TKT-SEED-0048', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020003', 'anand.pillai@example.com', 'Visit #6 service for Scott Speedster 30',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-19T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 732, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ea32e3d5-e138-5e70-8f85-b3b084cdb03c', '7daf5b52-dd60-5886-b5e7-68f2524a6935', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'dc6bc9f1-a146-51e1-a9db-dec6003720b8', '7daf5b52-dd60-5886-b5e7-68f2524a6935', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 1650.00, 1, 0.00, 1650.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '7c7947ac-613c-5db0-b87a-f03de8c76ee1', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'ConsumedInTicket', -1, 0,
        955.0850, 955.09, '7daf5b52-dd60-5886-b5e7-68f2524a6935', 'dc6bc9f1-a146-51e1-a9db-dec6003720b8', 'TKT-SEED-0048', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '7c7947ac-613c-5db0-b87a-f03de8c76ee1' WHERE Id = 'dc6bc9f1-a146-51e1-a9db-dec6003720b8';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e46a84cc-81cc-5aa8-9ba5-b66c00cd26f7', v_main_center, 'JE-WIP-TKT-SEED-0048-1', '2026-12-19'::date, 'TicketPartUsage', 'aed0093c-52e0-5c1f-a0bc-8d39f6e04d1d', 'WIP TKT-SEED-0048 FF-TYR-HYB', 955.09, 955.09, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8f0eb40f-6312-5bf7-b07e-f5382eb0ea1b', 'e46a84cc-81cc-5aa8-9ba5-b66c00cd26f7', 1, v_acc_wip, 955.09, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8f9333a8-09d5-5d7f-b60e-d246828367bd', 'e46a84cc-81cc-5aa8-9ba5-b66c00cd26f7', 2, v_acc_inv, 0.00, 955.09, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('fb19ea82-993b-5ae3-8a0f-011ec3502625', 'dc6bc9f1-a146-51e1-a9db-dec6003720b8', '7daf5b52-dd60-5886-b5e7-68f2524a6935', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'aed0093c-52e0-5c1f-a0bc-8d39f6e04d1d', 'dc6bc9f1-a146-51e1-a9db-dec6003720b8', '7daf5b52-dd60-5886-b5e7-68f2524a6935', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 1, '7c7947ac-613c-5db0-b87a-f03de8c76ee1',
        955.0850, 955.09, 'Known', 'e46a84cc-81cc-5aa8-9ba5-b66c00cd26f7', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0048-0', 'hash-TKT-SEED-0048-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('658235fa-8afb-549f-95a4-21de779160ae', '7daf5b52-dd60-5886-b5e7-68f2524a6935', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-19T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2417.82,
        StartedAt = '2026-12-19T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-19T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-19T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '7daf5b52-dd60-5886-b5e7-68f2524a6935' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '8ebafb28-eb8f-572c-9a19-e1c8ea622ad2', '7daf5b52-dd60-5886-b5e7-68f2524a6935', 'e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2417.82,
        'Visit #6 service for Scott Speedster 30', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-19T18:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Scott', 'Speedster 30', 'FF-SN-2025-0008', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-19T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f880cd36-2913-548b-9393-a4d1e5abb792') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f880cd36-2913-548b-9393-a4d1e5abb792', 'TKT-SEED-0049', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020003', 'anand.pillai@example.com', 'Visit #1 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-13T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9fe8d874-7ce5-57fe-992d-1aea24317bfb', 'f880cd36-2913-548b-9393-a4d1e5abb792', 'b0dbe750-93c1-534c-9d09-abc9dcc33338', 'Front Suspension Lower Leg Service', 950.00, 1, 0.00, 950.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a04634af-f551-51b5-8ad4-5b7e5fa90a2e', 'f880cd36-2913-548b-9393-a4d1e5abb792', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('63539ea5-3246-5f9b-a334-2ff16b569078', 'f880cd36-2913-548b-9393-a4d1e5abb792', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-13T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1416.00,
        StartedAt = '2026-07-13T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-13T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-13T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'f880cd36-2913-548b-9393-a4d1e5abb792' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '580299a0-29e8-549e-9a9a-04c9127e5f5a', 'f880cd36-2913-548b-9393-a4d1e5abb792', '67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1416.00,
        'Visit #1 service for Merida Big Nine 300', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-13T13:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Merida', 'Big Nine 300', 'FF-SN-2026-0009', 'Senthil Kumar', 'Senthil Kumar', '2026-07-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '1cf514d2-c9f0-5a50-b5b1-12a3d43f83c3') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '1cf514d2-c9f0-5a50-b5b1-12a3d43f83c3', 'TKT-SEED-0050', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_asgn, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020003', 'anand.pillai@example.com', 'Visit #2 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-14T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a9ad7073-009f-5bfa-818e-0d10f410d861', '1cf514d2-c9f0-5a50-b5b1-12a3d43f83c3', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0940e58d-077a-54cf-b104-95f80dfc58cf', '1cf514d2-c9f0-5a50-b5b1-12a3d43f83c3', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-14T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'TKT-SEED-0051', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020003', 'anand.pillai@example.com', 'Visit #3 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-15T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('eef8bec4-dc8e-59c4-a083-56272368cccb', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', '27a1cbb9-cf3d-5565-a19a-f75d7386e186', 'New Bicycle Assembly & Pre-Delivery', 899.00, 1, 0.00, 899.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ab516fa7-e3f7-53dc-bf80-9852d5a0b927', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ea080676-3dca-541a-99d0-13b3dc7bbd93', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 2750.00, 1, 0.00, 2750.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd0bf171e-d970-5c89-93a1-3c4f64327cc1', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'ConsumedInTicket', -1, 0,
        1650.0000, 1650.00, 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', 'ea080676-3dca-541a-99d0-13b3dc7bbd93', 'TKT-SEED-0051', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd0bf171e-d970-5c89-93a1-3c4f64327cc1' WHERE Id = 'ea080676-3dca-541a-99d0-13b3dc7bbd93';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b2d49b59-8896-5101-8511-26fe0404547c', v_main_center, 'JE-WIP-TKT-SEED-0051-1', '2026-09-15'::date, 'TicketPartUsage', '160c9ebd-161d-5a12-9e69-d763ef15fe3e', 'WIP TKT-SEED-0051 FF-PED-SPD', 1650.00, 1650.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('86d6f2ae-cda1-57c5-a310-368388483fa4', 'b2d49b59-8896-5101-8511-26fe0404547c', 1, v_acc_wip, 1650.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1ba95e9d-0d2e-52a3-abd7-880e7328eb39', 'b2d49b59-8896-5101-8511-26fe0404547c', 2, v_acc_inv, 0.00, 1650.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('287a8853-c3c6-50ea-8be9-7ea5cf6e9420', 'ea080676-3dca-541a-99d0-13b3dc7bbd93', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '160c9ebd-161d-5a12-9e69-d763ef15fe3e', 'ea080676-3dca-541a-99d0-13b3dc7bbd93', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 1, 'd0bf171e-d970-5c89-93a1-3c4f64327cc1',
        1650.0000, 1650.00, 'Known', 'b2d49b59-8896-5101-8511-26fe0404547c', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0051-0', 'hash-TKT-SEED-0051-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8133e5f2-e2a9-5744-b1eb-326407f9b32c', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-15T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4493.64,
        StartedAt = '2026-09-15T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-15T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-15T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '3bbcc015-e310-573d-a730-f09c17d0ab93', 'afbc5b5f-f708-50e2-8744-cdb1790e8e5a', '67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 4493.64,
        'Visit #3 service for Merida Big Nine 300', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-15T15:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Merida', 'Big Nine 300', 'FF-SN-2026-0009', 'Prakash Rajan', 'Prakash Rajan', '2026-09-15T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '752b93f2-02df-5518-8399-030bf7c9dab5') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '752b93f2-02df-5518-8399-030bf7c9dab5', 'TKT-SEED-0052', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020003', 'anand.pillai@example.com', 'Visit #4 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-17T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a7873e17-f7aa-5096-b371-0feb0d9e4761', '752b93f2-02df-5518-8399-030bf7c9dab5', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '12b313e1-aeb7-5571-8084-1a5dacd37e3d', '752b93f2-02df-5518-8399-030bf7c9dab5', '841811d0-cc80-57d7-9519-170f22a77438', '160mm 6-Bolt Stainless Brake Rotor', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c780f3e3-a058-573a-85fd-f6f3d916d781', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'ConsumedInTicket', -1, 0,
        480.0000, 480.00, '752b93f2-02df-5518-8399-030bf7c9dab5', '12b313e1-aeb7-5571-8084-1a5dacd37e3d', 'TKT-SEED-0052', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c780f3e3-a058-573a-85fd-f6f3d916d781' WHERE Id = '12b313e1-aeb7-5571-8084-1a5dacd37e3d';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('505a2658-e854-5082-88da-f5d17983e448', v_main_center, 'JE-WIP-TKT-SEED-0052-1', '2026-10-17'::date, 'TicketPartUsage', 'd9998ac8-3906-5e11-82b4-3f508b055a15', 'WIP TKT-SEED-0052 FF-ROT-160', 480.00, 480.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('082477cb-3184-5aa0-93c1-b8dc49720b6d', '505a2658-e854-5082-88da-f5d17983e448', 1, v_acc_wip, 480.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('29bcb2be-d2a1-5b58-88d6-b807d0bc2b0c', '505a2658-e854-5082-88da-f5d17983e448', 2, v_acc_inv, 0.00, 480.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0f13d3ab-289c-5478-b2af-0acc906f249c', '12b313e1-aeb7-5571-8084-1a5dacd37e3d', '752b93f2-02df-5518-8399-030bf7c9dab5', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'd9998ac8-3906-5e11-82b4-3f508b055a15', '12b313e1-aeb7-5571-8084-1a5dacd37e3d', '752b93f2-02df-5518-8399-030bf7c9dab5', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 1, 'c780f3e3-a058-573a-85fd-f6f3d916d781',
        480.0000, 480.00, 'Known', '505a2658-e854-5082-88da-f5d17983e448', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0052-0', 'hash-TKT-SEED-0052-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '34f47a07-e549-5b11-8a80-f2c14d11484b', '752b93f2-02df-5518-8399-030bf7c9dab5', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 620.00, 1, 0.00, 620.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e7762666-228f-59c9-9142-94dcbaeafff5', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'ConsumedInTicket', -1, 0,
        340.0000, 340.00, '752b93f2-02df-5518-8399-030bf7c9dab5', '34f47a07-e549-5b11-8a80-f2c14d11484b', 'TKT-SEED-0052', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'e7762666-228f-59c9-9142-94dcbaeafff5' WHERE Id = '34f47a07-e549-5b11-8a80-f2c14d11484b';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3b9d5991-e503-5b6f-a24a-cf24e37cff21', v_main_center, 'JE-WIP-TKT-SEED-0052-2', '2026-10-17'::date, 'TicketPartUsage', '25708e2f-082e-5ddb-a658-d98906092d42', 'WIP TKT-SEED-0052 FF-SLT-250', 340.00, 340.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c49e594a-6bf1-5efd-bc77-1e29d0d6ab0d', '3b9d5991-e503-5b6f-a24a-cf24e37cff21', 1, v_acc_wip, 340.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0e510f7e-f7ef-5894-beb3-50648b98d9a1', '3b9d5991-e503-5b6f-a24a-cf24e37cff21', 2, v_acc_inv, 0.00, 340.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b7cf7933-0cdb-58ef-83cd-ba691c1c4510', '34f47a07-e549-5b11-8a80-f2c14d11484b', '752b93f2-02df-5518-8399-030bf7c9dab5', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '25708e2f-082e-5ddb-a658-d98906092d42', '34f47a07-e549-5b11-8a80-f2c14d11484b', '752b93f2-02df-5518-8399-030bf7c9dab5', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 1, 'e7762666-228f-59c9-9142-94dcbaeafff5',
        340.0000, 340.00, 'Known', '3b9d5991-e503-5b6f-a24a-cf24e37cff21', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0052-1', 'hash-TKT-SEED-0052-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8e69c86c-0fd7-563c-8aa0-ec2a675b81cf', '752b93f2-02df-5518-8399-030bf7c9dab5', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-17T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4573.42,
        StartedAt = '2026-10-17T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-17T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-17T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '752b93f2-02df-5518-8399-030bf7c9dab5' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '50b135dc-19d5-58b4-a634-d8092d0e0669', '752b93f2-02df-5518-8399-030bf7c9dab5', '67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 4573.42,
        'Visit #4 service for Merida Big Nine 300', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-17T16:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Merida', 'Big Nine 300', 'FF-SN-2026-0009', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '10a05fc9-74cd-543c-b0a6-d6862ffef23b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '10a05fc9-74cd-543c-b0a6-d6862ffef23b', 'TKT-SEED-0053', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020003', 'anand.pillai@example.com', 'Visit #5 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-18T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ec409ba1-54f1-5dd6-9812-7b6f7d6c3a28', '10a05fc9-74cd-543c-b0a6-d6862ffef23b', '9939a502-7d3a-59ac-9201-29c13d2e58c7', 'Pre-Ride Safety Inspection', 199.00, 1, 0.00, 199.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('44c9ab97-3fec-50d4-8262-4767e007a87b', '10a05fc9-74cd-543c-b0a6-d6862ffef23b', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6b2b7a1d-661c-5370-9311-75415e05d08b', '10a05fc9-74cd-543c-b0a6-d6862ffef23b', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-18T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1177.64,
        StartedAt = '2026-11-18T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-18T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-18T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '10a05fc9-74cd-543c-b0a6-d6862ffef23b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a89a0edb-fd77-5a53-bbfb-13b7d966d54f', '10a05fc9-74cd-543c-b0a6-d6862ffef23b', '67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1177.64,
        'Visit #5 service for Merida Big Nine 300', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-18T17:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Merida', 'Big Nine 300', 'FF-SN-2026-0009', 'Senthil Kumar', 'Senthil Kumar', '2026-11-18T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '085fc486-fd42-56c7-ac52-9c093ff97b20') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '085fc486-fd42-56c7-ac52-9c093ff97b20', 'TKT-SEED-0054', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020003', 'anand.pillai@example.com', 'Visit #6 service for Merida Big Nine 300',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-20T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 733, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9ef78d42-6c74-5835-970b-57ec263b9ab8', '085fc486-fd42-56c7-ac52-9c093ff97b20', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'cba60100-b92a-5ee5-bf75-a0b8adefc4d4', '085fc486-fd42-56c7-ac52-9c093ff97b20', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 1690.00, 1, 0.00, 1690.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c832f78f-abf1-51e2-8087-dfc92a74e840', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'ConsumedInTicket', -1, 0,
        980.0000, 980.00, '085fc486-fd42-56c7-ac52-9c093ff97b20', 'cba60100-b92a-5ee5-bf75-a0b8adefc4d4', 'TKT-SEED-0054', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c832f78f-abf1-51e2-8087-dfc92a74e840' WHERE Id = 'cba60100-b92a-5ee5-bf75-a0b8adefc4d4';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ed3b8ea3-61e4-59a3-9529-686b640f377f', v_main_center, 'JE-WIP-TKT-SEED-0054-1', '2026-12-20'::date, 'TicketPartUsage', '449aa6a4-300f-56e1-94c9-a3c636b18a9d', 'WIP TKT-SEED-0054 FF-SLT-1L', 980.00, 980.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3bddb8e7-7d62-5585-9f34-598a0965bba0', 'ed3b8ea3-61e4-59a3-9529-686b640f377f', 1, v_acc_wip, 980.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('060b6658-57cb-5f3f-9e3c-071c4efdee3e', 'ed3b8ea3-61e4-59a3-9529-686b640f377f', 2, v_acc_inv, 0.00, 980.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('71202778-c822-581d-84ce-ceaf5e4188a5', 'cba60100-b92a-5ee5-bf75-a0b8adefc4d4', '085fc486-fd42-56c7-ac52-9c093ff97b20', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '449aa6a4-300f-56e1-94c9-a3c636b18a9d', 'cba60100-b92a-5ee5-bf75-a0b8adefc4d4', '085fc486-fd42-56c7-ac52-9c093ff97b20', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 1, 'c832f78f-abf1-51e2-8087-dfc92a74e840',
        980.0000, 980.00, 'Known', 'ed3b8ea3-61e4-59a3-9529-686b640f377f', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0054-0', 'hash-TKT-SEED-0054-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c13cd01d-288f-5c21-a2df-be4aae5b272d', '085fc486-fd42-56c7-ac52-9c093ff97b20', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-20T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2879.20,
        StartedAt = '2026-12-20T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-20T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-20T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '085fc486-fd42-56c7-ac52-9c093ff97b20' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '8bbca1f4-7eeb-5c89-ac3d-7e5b5bf1bef5', '085fc486-fd42-56c7-ac52-9c093ff97b20', '67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 2879.20,
        'Visit #6 service for Merida Big Nine 300', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-20T18:15:00+05:30'::timestamptz,
        'Anandhakrishnan Pillai', '+919000020003', 'Merida', 'Big Nine 300', 'FF-SN-2026-0009', 'Murugan Selvam', 'Murugan Selvam', '2026-12-20T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b3190dc7-31d4-50ae-adfc-1addceb6af65') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b3190dc7-31d4-50ae-adfc-1addceb6af65', 'TKT-SEED-0055', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020004', 'priya.mohan@example.com', 'Visit #1 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-14T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('d27bfa47-aae6-54c3-8a90-d22654d8ba7d', 'b3190dc7-31d4-50ae-adfc-1addceb6af65', '225df23e-e912-5068-a538-782805c95931', 'Pro Endurance Bike Fit', 1800.00, 1, 0.00, 1800.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('cafdecd8-8720-571a-8e78-677d279d428f', 'b3190dc7-31d4-50ae-adfc-1addceb6af65', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ee907536-0a3b-5594-8615-72e5379ebcce', 'b3190dc7-31d4-50ae-adfc-1addceb6af65', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-14T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-07-14T10:15:00+05:30'::timestamptz
    WHERE Id = 'b3190dc7-31d4-50ae-adfc-1addceb6af65';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', 'TKT-SEED-0056', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020004', 'priya.mohan@example.com', 'Visit #2 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-15T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0dbf79bf-9bf2-591b-9e74-6f28a23d45dc', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'b014ec33-9fe3-59d7-ba17-aa08586654c9', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 1490.00, 1, 0.00, 1490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '13d0d35a-33fb-5242-91ba-9ec66623ec62', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'ConsumedInTicket', -1, 0,
        925.6000, 925.60, 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', 'b014ec33-9fe3-59d7-ba17-aa08586654c9', 'TKT-SEED-0056', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '13d0d35a-33fb-5242-91ba-9ec66623ec62' WHERE Id = 'b014ec33-9fe3-59d7-ba17-aa08586654c9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4f77c846-c37e-5f45-81a9-fc2e8b4bdef5', v_main_center, 'JE-WIP-TKT-SEED-0056-1', '2026-08-15'::date, 'TicketPartUsage', '62e4bb3f-4ec4-5f4b-a5ed-493f1016236b', 'WIP TKT-SEED-0056 FF-CAS-9S', 925.60, 925.60, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('11e372c9-a3d2-5e54-9085-9cf24d351b6a', '4f77c846-c37e-5f45-81a9-fc2e8b4bdef5', 1, v_acc_wip, 925.60, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a545cafa-e461-55f5-b002-a5b675ef8818', '4f77c846-c37e-5f45-81a9-fc2e8b4bdef5', 2, v_acc_inv, 0.00, 925.60, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('ec4095d1-b6de-5ee3-9991-797ea8c7cd3b', 'b014ec33-9fe3-59d7-ba17-aa08586654c9', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '62e4bb3f-4ec4-5f4b-a5ed-493f1016236b', 'b014ec33-9fe3-59d7-ba17-aa08586654c9', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 1, '13d0d35a-33fb-5242-91ba-9ec66623ec62',
        925.6000, 925.60, 'Known', '4f77c846-c37e-5f45-81a9-fc2e8b4bdef5', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0056-0', 'hash-TKT-SEED-0056-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('b61e487f-e482-5ab2-a401-e9de8fae14ad', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-15T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1963.80,
        StartedAt = '2026-08-15T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-15T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-15T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '75d1582c-86fd-5341-8bd9-4dac4fb238e4', 'b306fadd-d8cb-50aa-a7ff-30e41bdf58b6', '02ed8515-0934-5707-8802-e836d9a50ec2', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1963.80,
        'Visit #2 service for Merida Crossway 100', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-15T14:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Merida', 'Crossway 100', 'FF-SN-2024-0010', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-15T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '60f089bf-4de2-5f6e-a41e-cad0a6085329') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '60f089bf-4de2-5f6e-a41e-cad0a6085329', 'TKT-SEED-0057', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020004', 'priya.mohan@example.com', 'Visit #3 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-16T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('60942d1c-a4ce-59a6-ad63-94d00634bc22', '60f089bf-4de2-5f6e-a41e-cad0a6085329', '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', 'Pedal & Cleat Servicing', 220.00, 1, 0.00, 220.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3b36a6f2-bcb6-59db-92f1-92c37ea74e1b', '60f089bf-4de2-5f6e-a41e-cad0a6085329', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('dc4a3879-6fce-52ff-987b-da95d9242783', '60f089bf-4de2-5f6e-a41e-cad0a6085329', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-16T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 472.00,
        StartedAt = '2026-09-16T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-16T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-16T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '60f089bf-4de2-5f6e-a41e-cad0a6085329' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a9d4d845-2211-5a73-b42a-bc15b997320e', '60f089bf-4de2-5f6e-a41e-cad0a6085329', '02ed8515-0934-5707-8802-e836d9a50ec2', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 472.00,
        'Visit #3 service for Merida Crossway 100', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-16T15:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Merida', 'Crossway 100', 'FF-SN-2024-0010', 'Senthil Kumar', 'Senthil Kumar', '2026-09-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f2ace7e8-acbb-507e-a1e2-23cf59c34533') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f2ace7e8-acbb-507e-a1e2-23cf59c34533', 'TKT-SEED-0058', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020004', 'priya.mohan@example.com', 'Visit #4 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-18T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('142a3605-42aa-51c5-9522-630a6e43133d', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ac9cb6bc-395e-5372-8c23-ab30480c6ebb', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 110.00, 1, 0.00, 110.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd974c903-a6ee-585b-b6fb-36e279e9e1f5', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'ConsumedInTicket', -1, 0,
        48.1500, 48.15, 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', 'ac9cb6bc-395e-5372-8c23-ab30480c6ebb', 'TKT-SEED-0058', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd974c903-a6ee-585b-b6fb-36e279e9e1f5' WHERE Id = 'ac9cb6bc-395e-5372-8c23-ab30480c6ebb';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d67b19d8-afbb-5c57-b15f-92eccb7216a4', v_main_center, 'JE-WIP-TKT-SEED-0058-1', '2026-10-18'::date, 'TicketPartUsage', 'fdc462d7-f1e7-5920-ac20-7207ae820a94', 'WIP TKT-SEED-0058 FF-CBL-BRK', 48.15, 48.15, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cb8fc9cd-7276-539e-b909-bc7f84f81fae', 'd67b19d8-afbb-5c57-b15f-92eccb7216a4', 1, v_acc_wip, 48.15, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e4b8c945-6ecd-5df1-8b57-d330a64514a3', 'd67b19d8-afbb-5c57-b15f-92eccb7216a4', 2, v_acc_inv, 0.00, 48.15, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4eb2b49f-4bf5-5dd5-b377-7874928ca205', 'ac9cb6bc-395e-5372-8c23-ab30480c6ebb', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'fdc462d7-f1e7-5920-ac20-7207ae820a94', 'ac9cb6bc-395e-5372-8c23-ab30480c6ebb', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 1, 'd974c903-a6ee-585b-b6fb-36e279e9e1f5',
        48.1500, 48.15, 'Known', 'd67b19d8-afbb-5c57-b15f-92eccb7216a4', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0058-0', 'hash-TKT-SEED-0058-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Inner Tube 27.5x2.1-2.35 Presta', 290.00, 1, 0.00, 290.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4b7544f4-8da0-5bc0-af53-1eabb765e68c', v_main_center, 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'ConsumedInTicket', -1, 0,
        171.1875, 171.19, 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd', 'TKT-SEED-0058', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '4b7544f4-8da0-5bc0-af53-1eabb765e68c' WHERE Id = '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6fd10281-95b7-5182-b636-10d087c9cdfc', v_main_center, 'JE-WIP-TKT-SEED-0058-2', '2026-10-18'::date, 'TicketPartUsage', 'b9a240ca-f008-5bd5-8561-09b19327615a', 'WIP TKT-SEED-0058 FF-TUB-275', 171.19, 171.19, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2e184539-0ef7-5fc2-a1a9-0e575200e964', '6fd10281-95b7-5182-b636-10d087c9cdfc', 1, v_acc_wip, 171.19, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2285e63a-8ba5-5064-8f72-bec184435f4b', '6fd10281-95b7-5182-b636-10d087c9cdfc', 2, v_acc_inv, 0.00, 171.19, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('58bcc2fd-bc27-5c14-a017-971c9542636f', '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', v_main_center, 'c05d0962-740f-5c43-909f-4373da9e3b5f', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'b9a240ca-f008-5bd5-8561-09b19327615a', '56f5ccda-c9e5-55b3-a2e7-6f028816b0fd', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', v_main_center, 'c05d0962-740f-5c43-909f-4373da9e3b5f', 1, '4b7544f4-8da0-5bc0-af53-1eabb765e68c',
        171.1875, 171.19, 'Known', '6fd10281-95b7-5182-b636-10d087c9cdfc', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0058-1', 'hash-TKT-SEED-0058-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('73fed80a-f4a6-533c-9228-d67eef3a7519', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-18T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 810.52,
        StartedAt = '2026-10-18T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-18T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-18T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'f2ace7e8-acbb-507e-a1e2-23cf59c34533' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '3fb504ae-5283-5875-bfbe-203ce7238f5a', 'f2ace7e8-acbb-507e-a1e2-23cf59c34533', '02ed8515-0934-5707-8802-e836d9a50ec2', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 810.52,
        'Visit #4 service for Merida Crossway 100', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-18T16:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Merida', 'Crossway 100', 'FF-SN-2024-0010', 'Murugan Selvam', 'Murugan Selvam', '2026-10-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '6f2eae62-aad4-5913-b4ed-2468e58d4af5') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '6f2eae62-aad4-5913-b4ed-2468e58d4af5', 'TKT-SEED-0059', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020004', 'priya.mohan@example.com', 'Visit #5 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-19T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f87a03ae-eab4-54ba-b7eb-fd9a12e18e2b', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', 'E-Bike Firmware & Sensor Check', 650.00, 1, 0.00, 650.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('11684b6e-8271-546c-918c-609616cb36ac', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'daaea3cd-c934-5902-8b96-861011dc558f', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bf772eab-1ba8-5a00-b709-01e4f2638076', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, '6f2eae62-aad4-5913-b4ed-2468e58d4af5', 'daaea3cd-c934-5902-8b96-861011dc558f', 'TKT-SEED-0059', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'bf772eab-1ba8-5a00-b709-01e4f2638076' WHERE Id = 'daaea3cd-c934-5902-8b96-861011dc558f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bb95c5a7-2b68-5938-9fe8-49f2a95926cd', v_main_center, 'JE-WIP-TKT-SEED-0059-1', '2026-11-19'::date, 'TicketPartUsage', '1077b5da-69cf-5fc9-82ac-b5ef2bd25a04', 'WIP TKT-SEED-0059 FF-HSG-GER', 131.14, 131.14, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c3cd14be-bc28-5e84-b6d7-108d133fc4b1', 'bb95c5a7-2b68-5938-9fe8-49f2a95926cd', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('756d4bc9-49c6-5fd5-ace1-b79da77a862c', 'bb95c5a7-2b68-5938-9fe8-49f2a95926cd', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c0519063-fed2-5807-8559-e95601f5c1f4', 'daaea3cd-c934-5902-8b96-861011dc558f', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '1077b5da-69cf-5fc9-82ac-b5ef2bd25a04', 'daaea3cd-c934-5902-8b96-861011dc558f', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, 'bf772eab-1ba8-5a00-b709-01e4f2638076',
        131.1360, 131.14, 'Known', 'bb95c5a7-2b68-5938-9fe8-49f2a95926cd', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0059-0', 'hash-TKT-SEED-0059-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0b6ca597-039f-5588-99eb-fee5ea6d0d2f', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-19T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1318.40,
        StartedAt = '2026-11-19T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-19T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-19T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '6f2eae62-aad4-5913-b4ed-2468e58d4af5' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'adca6c6e-cec9-5e6c-bda7-683a7d3c490d', '6f2eae62-aad4-5913-b4ed-2468e58d4af5', '02ed8515-0934-5707-8802-e836d9a50ec2', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1318.40,
        'Visit #5 service for Merida Crossway 100', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-19T17:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Merida', 'Crossway 100', 'FF-SN-2024-0010', 'Prakash Rajan', 'Prakash Rajan', '2026-11-19T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e9c8d93c-0579-52d9-9d1d-08b80830fcba') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e9c8d93c-0579-52d9-9d1d-08b80830fcba', 'TKT-SEED-0060', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020004', 'priya.mohan@example.com', 'Visit #6 service for Merida Crossway 100',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-21T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 734, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('885b6138-f165-579e-882a-08118fe9c33e', 'e9c8d93c-0579-52d9-9d1d-08b80830fcba', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7dab2cfb-1744-5a4a-9829-c648c2bb218a', 'e9c8d93c-0579-52d9-9d1d-08b80830fcba', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 320.00, 1, 0.00, 320.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('09265d72-5feb-5414-bfd6-4865364c9600', '7dab2cfb-1744-5a4a-9829-c648c2bb218a', 'e9c8d93c-0579-52d9-9d1d-08b80830fcba', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3f1a5bcc-a152-55d6-9433-51df07325775', 'e9c8d93c-0579-52d9-9d1d-08b80830fcba', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-21T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a2b9510b-f557-5503-9065-fbdb52c26821') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a2b9510b-f557-5503-9065-fbdb52c26821', 'TKT-SEED-0061', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020004', 'priya.mohan@example.com', 'Visit #1 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-10T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e6e83d2e-6c2d-56a5-9576-4e3b931bdfa8', 'a2b9510b-f557-5503-9065-fbdb52c26821', 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', 'Basic Tune-Up', 349.00, 1, 0.00, 349.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('572dc974-bc80-569e-aeb7-f5016ce95464', 'a2b9510b-f557-5503-9065-fbdb52c26821', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3747516e-cccb-5096-8903-01447cfe0d43', 'a2b9510b-f557-5503-9065-fbdb52c26821', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-10T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 789.42,
        StartedAt = '2026-07-10T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-10T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-10T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'a2b9510b-f557-5503-9065-fbdb52c26821' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a85c0b8b-69d6-5de5-9ec3-18402913120d', 'a2b9510b-f557-5503-9065-fbdb52c26821', '742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 789.42,
        'Visit #1 service for Polygon Path 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-10T13:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Path 3', 'FF-SN-2025-0011', 'Senthil Kumar', 'Senthil Kumar', '2026-07-10T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', 'TKT-SEED-0062', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020004', 'priya.mohan@example.com', 'Visit #2 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-11T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('6de0773b-ad95-5936-8028-152bccc9e98d', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'adda5b2e-85f5-5413-ace6-f2a053bc6fc1', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e33fa749-430a-5776-a4ec-3e79c805d2ec', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', 'adda5b2e-85f5-5413-ace6-f2a053bc6fc1', 'TKT-SEED-0062', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'e33fa749-430a-5776-a4ec-3e79c805d2ec' WHERE Id = 'adda5b2e-85f5-5413-ace6-f2a053bc6fc1';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c4772443-702c-5a9c-8045-8c76277ff9f5', v_main_center, 'JE-WIP-TKT-SEED-0062-1', '2026-08-11'::date, 'TicketPartUsage', '0e46342a-256c-53b9-9aa7-1394dd4f731d', 'WIP TKT-SEED-0062 FF-DER-R10', 2178.75, 2178.75, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2e88e9de-adf5-5b4b-aa6a-2a985e9186a3', 'c4772443-702c-5a9c-8045-8c76277ff9f5', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b39a6549-f98b-5778-9b8b-953ea456fcc7', 'c4772443-702c-5a9c-8045-8c76277ff9f5', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('d4194dae-3831-590e-b060-f4adf57d6859', 'adda5b2e-85f5-5413-ace6-f2a053bc6fc1', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '0e46342a-256c-53b9-9aa7-1394dd4f731d', 'adda5b2e-85f5-5413-ace6-f2a053bc6fc1', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, 'e33fa749-430a-5776-a4ec-3e79c805d2ec',
        2178.7500, 2178.75, 'Known', 'c4772443-702c-5a9c-8045-8c76277ff9f5', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0062-0', 'hash-TKT-SEED-0062-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8c7e4932-4d97-5e1a-a2c4-7b506db5847c', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-11T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4511.82,
        StartedAt = '2026-08-11T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-11T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-11T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '9fb39006-9ac8-51a7-92c3-9eec874eddbb', '8c60448b-ac6c-5ad3-bc9e-5d33ec075d90', '742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 4511.82,
        'Visit #2 service for Polygon Path 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-11T14:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Path 3', 'FF-SN-2025-0011', 'Murugan Selvam', 'Murugan Selvam', '2026-08-11T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', 'TKT-SEED-0063', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020004', 'priya.mohan@example.com', 'Visit #3 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-12T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('76fff1d8-76d9-506c-91d1-18ec6f7ac3f3', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', '4a101f91-beee-5d84-9646-12b6d2fa398c', 'Mechanical Brake Adjustment', 220.00, 1, 0.00, 220.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bc17c7ce-c0b3-571d-b38a-ffe291e3bb09', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '5aeefc2b-71c5-5826-b223-a79c932a7161', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 520.00, 1, 0.00, 520.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '2ef950b1-4d74-5afc-bb29-724a36bf56bf', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'ConsumedInTicket', -1, 0,
        280.0000, 280.00, 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', '5aeefc2b-71c5-5826-b223-a79c932a7161', 'TKT-SEED-0063', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '2ef950b1-4d74-5afc-bb29-724a36bf56bf' WHERE Id = '5aeefc2b-71c5-5826-b223-a79c932a7161';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('96d8d34f-ed9b-567c-b413-7f24aa57c2bd', v_main_center, 'JE-WIP-TKT-SEED-0063-1', '2026-09-12'::date, 'TicketPartUsage', '6dab69ea-4ec9-524c-92b4-3baa2bffed27', 'WIP TKT-SEED-0063 FF-BRG-HED', 280.00, 280.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e4db57e9-cc1d-5526-81e0-6cd35b37803e', '96d8d34f-ed9b-567c-b413-7f24aa57c2bd', 1, v_acc_wip, 280.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0bd38f67-6802-5b13-8711-80fc1864a403', '96d8d34f-ed9b-567c-b413-7f24aa57c2bd', 2, v_acc_inv, 0.00, 280.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('d542200b-bdf2-5cd6-93ee-280d9120bf3b', '5aeefc2b-71c5-5826-b223-a79c932a7161', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '6dab69ea-4ec9-524c-92b4-3baa2bffed27', '5aeefc2b-71c5-5826-b223-a79c932a7161', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 1, '2ef950b1-4d74-5afc-bb29-724a36bf56bf',
        280.0000, 280.00, 'Known', '96d8d34f-ed9b-567c-b413-7f24aa57c2bd', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0063-0', 'hash-TKT-SEED-0063-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('1c3748f4-f066-5b7e-a50d-e8d317b6308c', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-12T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1167.02,
        StartedAt = '2026-09-12T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-12T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-12T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'cfbbe57e-c1b6-5275-8b87-05c5b3e19e31', 'e1673b8d-9a6f-5d03-bae8-34391d7e3fbd', '742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1167.02,
        'Visit #3 service for Polygon Path 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-12T15:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Path 3', 'FF-SN-2025-0011', 'Prakash Rajan', 'Prakash Rajan', '2026-09-12T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b306de4e-6d00-5233-906d-b7102781bf13') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b306de4e-6d00-5233-906d-b7102781bf13', 'TKT-SEED-0064', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020004', 'priya.mohan@example.com', 'Visit #4 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-14T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8cbf0a70-4d42-5e47-8ee8-2858d754e81b', 'b306de4e-6d00-5233-906d-b7102781bf13', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb', 'b306de4e-6d00-5233-906d-b7102781bf13', '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Alloy Platform Flat Pedals (Pair)', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a09342aa-13ff-5cd9-bed3-fdb82423892b', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'ConsumedInTicket', -1, 0,
        460.0000, 460.00, 'b306de4e-6d00-5233-906d-b7102781bf13', 'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb', 'TKT-SEED-0064', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'a09342aa-13ff-5cd9-bed3-fdb82423892b' WHERE Id = 'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6625d3e1-978c-52da-8c08-ac8d7cc42cd0', v_main_center, 'JE-WIP-TKT-SEED-0064-1', '2026-10-14'::date, 'TicketPartUsage', '7de26f4e-f124-5115-86ac-4ec3fd6830f8', 'WIP TKT-SEED-0064 FF-PED-ALY', 460.00, 460.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6e3052fa-c113-52f1-89e7-b5d59b0c9d6a', '6625d3e1-978c-52da-8c08-ac8d7cc42cd0', 1, v_acc_wip, 460.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('aaf9683f-40c3-5775-a17e-8f5c5afdf1d3', '6625d3e1-978c-52da-8c08-ac8d7cc42cd0', 2, v_acc_inv, 0.00, 460.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('55473dab-1d8c-57b2-968a-bedb4fd1ef8e', 'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb', 'b306de4e-6d00-5233-906d-b7102781bf13', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '7de26f4e-f124-5115-86ac-4ec3fd6830f8', 'd6e0c0dc-7bcf-5e13-8cc4-3c8efb8a8fcb', 'b306de4e-6d00-5233-906d-b7102781bf13', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 1, 'a09342aa-13ff-5cd9-bed3-fdb82423892b',
        460.0000, 460.00, 'Known', '6625d3e1-978c-52da-8c08-ac8d7cc42cd0', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0064-0', 'hash-TKT-SEED-0064-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'f437ffa3-95cb-5841-9e76-925e4723d083', 'b306de4e-6d00-5233-906d-b7102781bf13', 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', '180mm Centerlock Brake Rotor', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd70b9d8f-9b13-58eb-857c-7af95e58d2e7', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'ConsumedInTicket', -1, 0,
        720.0000, 720.00, 'b306de4e-6d00-5233-906d-b7102781bf13', 'f437ffa3-95cb-5841-9e76-925e4723d083', 'TKT-SEED-0064', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd70b9d8f-9b13-58eb-857c-7af95e58d2e7' WHERE Id = 'f437ffa3-95cb-5841-9e76-925e4723d083';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('04eec2b4-856d-5517-913c-8dcb6b043bf0', v_main_center, 'JE-WIP-TKT-SEED-0064-2', '2026-10-14'::date, 'TicketPartUsage', '7f0a8e7d-d08e-599b-83e1-b4b1e3ddb1aa', 'WIP TKT-SEED-0064 FF-ROT-180', 720.00, 720.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0006ff34-582c-5f97-8bde-3c3203f53531', '04eec2b4-856d-5517-913c-8dcb6b043bf0', 1, v_acc_wip, 720.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bb8a42de-1cf1-5466-b490-8183ec60c5b0', '04eec2b4-856d-5517-913c-8dcb6b043bf0', 2, v_acc_inv, 0.00, 720.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('1ffd4e2f-ddef-5981-acd0-24aac8d0c4ec', 'f437ffa3-95cb-5841-9e76-925e4723d083', 'b306de4e-6d00-5233-906d-b7102781bf13', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '7f0a8e7d-d08e-599b-83e1-b4b1e3ddb1aa', 'f437ffa3-95cb-5841-9e76-925e4723d083', 'b306de4e-6d00-5233-906d-b7102781bf13', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 1, 'd70b9d8f-9b13-58eb-857c-7af95e58d2e7',
        720.0000, 720.00, 'Known', '04eec2b4-856d-5517-913c-8dcb6b043bf0', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0064-1', 'hash-TKT-SEED-0064-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('b4f26fe9-2547-5df8-8b0b-a94f118ce0e8', 'b306de4e-6d00-5233-906d-b7102781bf13', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-14T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2564.40,
        StartedAt = '2026-10-14T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-14T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-14T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b306de4e-6d00-5233-906d-b7102781bf13' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'cb6dc19a-09bb-5d66-a926-98115208a1e4', 'b306de4e-6d00-5233-906d-b7102781bf13', '742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2564.40,
        'Visit #4 service for Polygon Path 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-14T16:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Path 3', 'FF-SN-2025-0011', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-14T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7c317882-a446-54bc-9579-ab4889df80b2') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7c317882-a446-54bc-9579-ab4889df80b2', 'TKT-SEED-0065', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020004', 'priya.mohan@example.com', 'Visit #5 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-15T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('84222eb3-2f58-576e-b02a-91bdcc07bf8c', '7c317882-a446-54bc-9579-ab4889df80b2', '717421fa-dfc8-555e-ac75-4c56d29bf83b', 'Brake Rotor Truing & Alignment', 250.00, 1, 0.00, 250.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('6e95eed3-c29e-51ae-9b5d-be6295b25b7f', '7c317882-a446-54bc-9579-ab4889df80b2', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'c239a95f-7f23-548f-9fcc-6b81bdfce76c', '7c317882-a446-54bc-9579-ab4889df80b2', '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'EVA Cushion Road Handlebar Tape', 599.00, 1, 0.00, 599.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('cc899b16-b584-566d-934d-9823ead0232e', 'c239a95f-7f23-548f-9fcc-6b81bdfce76c', '7c317882-a446-54bc-9579-ab4889df80b2', v_main_center, '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('d64af06d-4e6f-5053-9753-966626220355', '7c317882-a446-54bc-9579-ab4889df80b2', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-15T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '24f71e42-3db3-579c-b209-95c3134fea51') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '24f71e42-3db3-579c-b209-95c3134fea51', 'TKT-SEED-0066', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020004', 'priya.mohan@example.com', 'Visit #6 service for Polygon Path 3',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-17T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 735, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('36e42659-ff80-5e12-b1a1-e6dd76749382', '24f71e42-3db3-579c-b209-95c3134fea51', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '020aa92d-a9a7-5ca8-a78b-3cbcb39df676', '24f71e42-3db3-579c-b209-95c3134fea51', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '9bdd3e58-a80c-5a8d-b44d-ac366055494d', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'ConsumedInTicket', -1, 0,
        230.0000, 230.00, '24f71e42-3db3-579c-b209-95c3134fea51', '020aa92d-a9a7-5ca8-a78b-3cbcb39df676', 'TKT-SEED-0066', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '9bdd3e58-a80c-5a8d-b44d-ac366055494d' WHERE Id = '020aa92d-a9a7-5ca8-a78b-3cbcb39df676';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3ae4b91c-9526-5a9e-844d-6528183a8872', v_main_center, 'JE-WIP-TKT-SEED-0066-1', '2026-12-17'::date, 'TicketPartUsage', 'ba3959d5-e7e4-59d0-8b86-403df0f76009', 'WIP TKT-SEED-0066 FF-LUB-WET', 230.00, 230.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a020f275-5f6c-5cde-932d-98619e121e93', '3ae4b91c-9526-5a9e-844d-6528183a8872', 1, v_acc_wip, 230.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('93e6144c-7f5f-5eb4-a4c1-c385747876c4', '3ae4b91c-9526-5a9e-844d-6528183a8872', 2, v_acc_inv, 0.00, 230.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('05304087-9fc5-510a-874c-51697d80900e', '020aa92d-a9a7-5ca8-a78b-3cbcb39df676', '24f71e42-3db3-579c-b209-95c3134fea51', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'ba3959d5-e7e4-59d0-8b86-403df0f76009', '020aa92d-a9a7-5ca8-a78b-3cbcb39df676', '24f71e42-3db3-579c-b209-95c3134fea51', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 1, '9bdd3e58-a80c-5a8d-b44d-ac366055494d',
        230.0000, 230.00, 'Known', '3ae4b91c-9526-5a9e-844d-6528183a8872', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0066-0', 'hash-TKT-SEED-0066-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('32a67d60-6048-53cb-b010-25c3614991d8', '24f71e42-3db3-579c-b209-95c3134fea51', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-17T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 861.40,
        StartedAt = '2026-12-17T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-17T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-17T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '24f71e42-3db3-579c-b209-95c3134fea51' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '82aff201-ef9d-5730-bc88-fd24242ddc99', '24f71e42-3db3-579c-b209-95c3134fea51', '742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 861.40,
        'Visit #6 service for Polygon Path 3', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-17T18:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Path 3', 'FF-SN-2025-0011', 'Murugan Selvam', 'Murugan Selvam', '2026-12-17T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4232e966-5baf-5c08-85dc-0f683d675b20') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4232e966-5baf-5c08-85dc-0f683d675b20', 'TKT-SEED-0067', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020004', 'priya.mohan@example.com', 'Visit #1 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-11T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('89f1cc23-2b86-5a0a-b58b-b82ee9630d91', '4232e966-5baf-5c08-85dc-0f683d675b20', '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', 'Gear Tuning & Derailleur Indexing', 299.00, 1, 0.00, 299.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b38abcd7-799b-5c83-9bd9-9667705e010b', '4232e966-5baf-5c08-85dc-0f683d675b20', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '99e22b50-0752-5189-9475-a2568491dd7c', '4232e966-5baf-5c08-85dc-0f683d675b20', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 620.00, 1, 0.00, 620.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'ec1b38a4-d03b-5db6-b39d-e7320c79b13c', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'ConsumedInTicket', -1, 0,
        340.0000, 340.00, '4232e966-5baf-5c08-85dc-0f683d675b20', '99e22b50-0752-5189-9475-a2568491dd7c', 'TKT-SEED-0067', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'ec1b38a4-d03b-5db6-b39d-e7320c79b13c' WHERE Id = '99e22b50-0752-5189-9475-a2568491dd7c';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3b10678d-af0c-5502-8a39-5eec7c4af009', v_main_center, 'JE-WIP-TKT-SEED-0067-1', '2026-07-11'::date, 'TicketPartUsage', 'eedf91d2-00e2-5b32-87cc-ebfce156e19e', 'WIP TKT-SEED-0067 FF-SLT-250', 340.00, 340.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('74848a15-26e4-5839-971f-f664bf5cadb6', '3b10678d-af0c-5502-8a39-5eec7c4af009', 1, v_acc_wip, 340.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4b258533-ed4a-56f6-ad37-80efbd9f37a2', '3b10678d-af0c-5502-8a39-5eec7c4af009', 2, v_acc_inv, 0.00, 340.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('37eaa31c-ba4e-5b7d-9735-2e1673099e5f', '99e22b50-0752-5189-9475-a2568491dd7c', '4232e966-5baf-5c08-85dc-0f683d675b20', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'eedf91d2-00e2-5b32-87cc-ebfce156e19e', '99e22b50-0752-5189-9475-a2568491dd7c', '4232e966-5baf-5c08-85dc-0f683d675b20', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 1, 'ec1b38a4-d03b-5db6-b39d-e7320c79b13c',
        340.0000, 340.00, 'Known', '3b10678d-af0c-5502-8a39-5eec7c4af009', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0067-0', 'hash-TKT-SEED-0067-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd48412fe-a1ef-57c1-b813-a331bc7e6dfc', '4232e966-5baf-5c08-85dc-0f683d675b20', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 340.00, 1, 0.00, 340.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '2ff20291-c759-52d7-a90c-dee087f8b23a', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'ConsumedInTicket', -1, 0,
        202.3230, 202.32, '4232e966-5baf-5c08-85dc-0f683d675b20', 'd48412fe-a1ef-57c1-b813-a331bc7e6dfc', 'TKT-SEED-0067', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '2ff20291-c759-52d7-a90c-dee087f8b23a' WHERE Id = 'd48412fe-a1ef-57c1-b813-a331bc7e6dfc';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('24e269e4-0d5c-55af-ac6a-cbcc1aac88e3', v_main_center, 'JE-WIP-TKT-SEED-0067-2', '2026-07-11'::date, 'TicketPartUsage', '498b1b73-0dc8-50bc-b8f0-a33d5b60dd23', 'WIP TKT-SEED-0067 FF-CHN-SS', 202.32, 202.32, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('391667c3-0916-5258-9164-917915c37784', '24e269e4-0d5c-55af-ac6a-cbcc1aac88e3', 1, v_acc_wip, 202.32, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ffe170a6-f0c5-5064-b7d8-df8e0f46bdf2', '24e269e4-0d5c-55af-ac6a-cbcc1aac88e3', 2, v_acc_inv, 0.00, 202.32, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('f831482f-a8cd-5f85-a8e1-6c922a61c1b1', 'd48412fe-a1ef-57c1-b813-a331bc7e6dfc', '4232e966-5baf-5c08-85dc-0f683d675b20', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '498b1b73-0dc8-50bc-b8f0-a33d5b60dd23', 'd48412fe-a1ef-57c1-b813-a331bc7e6dfc', '4232e966-5baf-5c08-85dc-0f683d675b20', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 1, '2ff20291-c759-52d7-a90c-dee087f8b23a',
        202.3230, 202.32, 'Known', '24e269e4-0d5c-55af-ac6a-cbcc1aac88e3', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0067-1', 'hash-TKT-SEED-0067-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('fed233b6-df1f-5b16-845b-175402404a84', '4232e966-5baf-5c08-85dc-0f683d675b20', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-11T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1937.22,
        StartedAt = '2026-07-11T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-11T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-11T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '4232e966-5baf-5c08-85dc-0f683d675b20' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b4d511e5-17b7-5ca0-ad79-c7dfc9007c88', '4232e966-5baf-5c08-85dc-0f683d675b20', 'e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1937.22,
        'Visit #1 service for Polygon Bend R2', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-11T13:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Bend R2', 'FF-SN-2026-0012', 'Prakash Rajan', 'Prakash Rajan', '2026-07-11T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', 'TKT-SEED-0068', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020004', 'priya.mohan@example.com', 'Visit #2 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-12T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('56177b86-e57e-58f3-9b6e-9ee2bdd7cff7', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '3172ee26-b97a-5eb0-88d5-c52bc8223d35', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8f7b71b2-a1e8-51d5-a878-fe8ece30e489', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'ConsumedInTicket', -1, 0,
        790.4000, 790.40, 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', '3172ee26-b97a-5eb0-88d5-c52bc8223d35', 'TKT-SEED-0068', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '8f7b71b2-a1e8-51d5-a878-fe8ece30e489' WHERE Id = '3172ee26-b97a-5eb0-88d5-c52bc8223d35';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0d54bad6-f255-5a0f-82fe-b6dc18be40cd', v_main_center, 'JE-WIP-TKT-SEED-0068-1', '2026-08-12'::date, 'TicketPartUsage', '09efeafc-3ad9-5e99-b3ba-4171456d067b', 'WIP TKT-SEED-0068 FF-CHN-10S', 790.40, 790.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7bc03a33-25f3-5afd-991b-d890ebc4754d', '0d54bad6-f255-5a0f-82fe-b6dc18be40cd', 1, v_acc_wip, 790.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6afc7bf7-405d-5a7f-936c-ca90730b8f00', '0d54bad6-f255-5a0f-82fe-b6dc18be40cd', 2, v_acc_inv, 0.00, 790.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('90463793-1a89-5f0e-84cf-bcf19180492c', '3172ee26-b97a-5eb0-88d5-c52bc8223d35', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '09efeafc-3ad9-5e99-b3ba-4171456d067b', '3172ee26-b97a-5eb0-88d5-c52bc8223d35', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 1, '8f7b71b2-a1e8-51d5-a878-fe8ece30e489',
        790.4000, 790.40, 'Known', '0d54bad6-f255-5a0f-82fe-b6dc18be40cd', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0068-0', 'hash-TKT-SEED-0068-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ce405646-ff01-5319-a173-a31166643776', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-12T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1777.60,
        StartedAt = '2026-08-12T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-12T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-12T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '7416f6db-8426-5ecd-8ae8-cd6260f822e9', 'b4c11bae-c30d-59b6-a9f1-075bc8f63c2b', 'e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1777.60,
        'Visit #2 service for Polygon Bend R2', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-12T14:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Bend R2', 'FF-SN-2026-0012', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-12T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4264c870-d9d8-57d4-9deb-22273fbb8e13') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4264c870-d9d8-57d4-9deb-22273fbb8e13', 'TKT-SEED-0069', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020004', 'priya.mohan@example.com', 'Visit #3 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-13T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3aa1ab4d-4ec8-5094-888b-85c352006811', '4264c870-d9d8-57d4-9deb-22273fbb8e13', 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', 'Gear Cable & Housing Replacement', 300.00, 1, 0.00, 300.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('aa7f47f2-86eb-59a5-bbba-a4a7d1f66c5e', '4264c870-d9d8-57d4-9deb-22273fbb8e13', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('a3ba6e5a-b79d-5dba-9471-ae22e0798c54', '4264c870-d9d8-57d4-9deb-22273fbb8e13', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-13T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 885.00,
        StartedAt = '2026-09-13T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-13T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-13T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '4264c870-d9d8-57d4-9deb-22273fbb8e13' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'd1c02032-b263-5bd2-aa97-32a7070e2306', '4264c870-d9d8-57d4-9deb-22273fbb8e13', 'e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 885.00,
        'Visit #3 service for Polygon Bend R2', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-13T15:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Bend R2', 'FF-SN-2026-0012', 'Senthil Kumar', 'Senthil Kumar', '2026-09-13T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7ef995db-9b76-543f-a77f-6d83e5bcef14') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7ef995db-9b76-543f-a77f-6d83e5bcef14', 'TKT-SEED-0070', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020004', 'priya.mohan@example.com', 'Visit #4 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-15T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3e315c44-b901-5f04-992b-6a1422b91a7f', '7ef995db-9b76-543f-a77f-6d83e5bcef14', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1d54d17c-a0ea-5a97-8947-50b048c595ad', '7ef995db-9b76-543f-a77f-6d83e5bcef14', '324e4106-e37f-57d1-9efb-3ec3dc184e78', '11-Speed Cassette 11-42T', 3200.00, 1, 0.00, 3200.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('824e9904-15ff-5799-8758-8769464e6adb', '1d54d17c-a0ea-5a97-8947-50b048c595ad', '7ef995db-9b76-543f-a77f-6d83e5bcef14', v_main_center, '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '82448802-7013-5678-a0f6-68542f052400', '7ef995db-9b76-543f-a77f-6d83e5bcef14', 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Stainless Shifter Inner Cable', 130.00, 1, 0.00, 130.00,
        v_main_center, 1, 0, 0, 5.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('d0cfcd76-44b7-57bf-a50c-74217cf5cb4e', '82448802-7013-5678-a0f6-68542f052400', '7ef995db-9b76-543f-a77f-6d83e5bcef14', v_main_center, 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0112bd05-2df3-5fe6-ad53-00dc62246a22', '7ef995db-9b76-543f-a77f-6d83e5bcef14', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-15T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7dce4a41-91de-572d-bb26-92b205a0c404') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7dce4a41-91de-572d-bb26-92b205a0c404', 'TKT-SEED-0071', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020004', 'priya.mohan@example.com', 'Visit #5 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-16T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('fce3f457-c9d2-551a-810f-a2251b8fa9cc', '7dce4a41-91de-572d-bb26-92b205a0c404', 'bc551533-9f67-53a6-9172-b1132be93062', 'Chain & Cassette Replacement', 350.00, 1, 0.00, 350.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('372df787-6b36-5b72-a163-1c8f92a07201', '7dce4a41-91de-572d-bb26-92b205a0c404', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '40186863-6067-585e-bb33-1d91f28688a0', '7dce4a41-91de-572d-bb26-92b205a0c404', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '53f5070f-c7cc-571a-9331-e54f940f31f2', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'ConsumedInTicket', -1, 0,
        262.2720, 262.27, '7dce4a41-91de-572d-bb26-92b205a0c404', '40186863-6067-585e-bb33-1d91f28688a0', 'TKT-SEED-0071', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '53f5070f-c7cc-571a-9331-e54f940f31f2' WHERE Id = '40186863-6067-585e-bb33-1d91f28688a0';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7c744c41-4376-5caa-aab0-93e6e14278b9', v_main_center, 'JE-WIP-TKT-SEED-0071-1', '2026-11-16'::date, 'TicketPartUsage', '15b82046-f402-550a-8749-285f0df67a87', 'WIP TKT-SEED-0071 FF-PAD-ROAD', 262.27, 262.27, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe339df2-4d7a-5591-a9b2-68671132be01', '7c744c41-4376-5caa-aab0-93e6e14278b9', 1, v_acc_wip, 262.27, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('aebbe835-e6ee-5bbb-a800-aa2c610096e3', '7c744c41-4376-5caa-aab0-93e6e14278b9', 2, v_acc_inv, 0.00, 262.27, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('3097b5ac-53bb-5670-b31e-11edcf0561f7', '40186863-6067-585e-bb33-1d91f28688a0', '7dce4a41-91de-572d-bb26-92b205a0c404', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '15b82046-f402-550a-8749-285f0df67a87', '40186863-6067-585e-bb33-1d91f28688a0', '7dce4a41-91de-572d-bb26-92b205a0c404', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 1, '53f5070f-c7cc-571a-9331-e54f940f31f2',
        262.2720, 262.27, 'Known', '7c744c41-4376-5caa-aab0-93e6e14278b9', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0071-0', 'hash-TKT-SEED-0071-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('60dcd8d2-34ea-5e53-881d-2f33cc3df197', '7dce4a41-91de-572d-bb26-92b205a0c404', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-16T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1387.82,
        StartedAt = '2026-11-16T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-16T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-16T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '7dce4a41-91de-572d-bb26-92b205a0c404' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '2d1d7ee3-6750-5c59-8e47-13f72305bc58', '7dce4a41-91de-572d-bb26-92b205a0c404', 'e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1387.82,
        'Visit #5 service for Polygon Bend R2', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-16T17:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Bend R2', 'FF-SN-2026-0012', 'Prakash Rajan', 'Prakash Rajan', '2026-11-16T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', 'TKT-SEED-0072', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020004', 'priya.mohan@example.com', 'Visit #6 service for Polygon Bend R2',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-18T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 736, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0b144a3c-49e4-5be9-8366-a5037ff99ac0', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fabf8f96-add5-568a-b23a-5951478a8ca8', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Brake Outer Housing (2m Roll)', 180.00, 1, 0.00, 180.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1665b810-650c-5638-8262-4e2f900b95b1', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'ConsumedInTicket', -1, 0,
        88.4000, 88.40, '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', 'fabf8f96-add5-568a-b23a-5951478a8ca8', 'TKT-SEED-0072', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '1665b810-650c-5638-8262-4e2f900b95b1' WHERE Id = 'fabf8f96-add5-568a-b23a-5951478a8ca8';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('de99054f-aec5-5e17-abd9-8d8b279898ce', v_main_center, 'JE-WIP-TKT-SEED-0072-1', '2026-12-18'::date, 'TicketPartUsage', 'aef2151f-6e85-5fbf-b8b2-db38b39f41dd', 'WIP TKT-SEED-0072 FF-HSG-BRK', 88.40, 88.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('904c00ac-4a52-522c-8350-7b6f7b069f91', 'de99054f-aec5-5e17-abd9-8d8b279898ce', 1, v_acc_wip, 88.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('dc27261a-b364-5507-b401-aa1c8af969e1', 'de99054f-aec5-5e17-abd9-8d8b279898ce', 2, v_acc_inv, 0.00, 88.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4df6c05f-1b36-55b9-ac8e-b675f4655cf8', 'fabf8f96-add5-568a-b23a-5951478a8ca8', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'aef2151f-6e85-5fbf-b8b2-db38b39f41dd', 'fabf8f96-add5-568a-b23a-5951478a8ca8', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 1, '1665b810-650c-5638-8262-4e2f900b95b1',
        88.4000, 88.40, 'Known', 'de99054f-aec5-5e17-abd9-8d8b279898ce', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0072-0', 'hash-TKT-SEED-0072-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('18e10332-c289-5470-a048-b12722c8c353', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-18T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 673.60,
        StartedAt = '2026-12-18T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-18T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-18T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '501e8dd0-b22c-54b5-a0b9-ca60f46dac44', '36f101e2-9be6-53aa-8ed2-4b29a37e0ab1', 'e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 673.60,
        'Visit #6 service for Polygon Bend R2', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-18T18:15:00+05:30'::timestamptz,
        'Priyadharshini Mohan', '+919000020004', 'Polygon', 'Bend R2', 'FF-SN-2026-0012', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-18T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '20b0464a-0101-522e-a2e7-4620fe814eac') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '20b0464a-0101-522e-a2e7-4620fe814eac', 'TKT-SEED-0073', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020005', 'suresh.babu@example.com', 'Visit #1 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-12T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b405c961-f4cc-55b3-a935-1baef6ef4872', '20b0464a-0101-522e-a2e7-4620fe814eac', '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', 'Spoke Replacement & Re-Tension', 350.00, 1, 0.00, 350.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4ff523a2-ae30-5123-bc8b-e604e1203cd5', '20b0464a-0101-522e-a2e7-4620fe814eac', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('d8b00a8b-7051-56df-a49d-7d8196ded120', '20b0464a-0101-522e-a2e7-4620fe814eac', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-12T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 708.00,
        StartedAt = '2026-07-12T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-12T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-12T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '20b0464a-0101-522e-a2e7-4620fe814eac' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '20b5967e-1a9a-5277-a36c-e1dee61b44e4', '20b0464a-0101-522e-a2e7-4620fe814eac', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 708.00,
        'Visit #1 service for Firefox Bad Attitude 8', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-12T13:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Bad Attitude 8', 'FF-SN-2024-0013', 'Senthil Kumar', 'Senthil Kumar', '2026-07-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '93e809ab-5568-5b0b-af0c-b20930a4aaba') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '93e809ab-5568-5b0b-af0c-b20930a4aaba', 'TKT-SEED-0074', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020005', 'suresh.babu@example.com', 'Visit #2 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-13T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('aece62ca-129c-59a1-87be-c0c2ac1dfc10', '93e809ab-5568-5b0b-af0c-b20930a4aaba', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '4293bc4d-9968-5353-9d12-77971212792c', '93e809ab-5568-5b0b-af0c-b20930a4aaba', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 2450.00, 1, 0.00, 2450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4f5c6033-50bf-5e86-b1d7-1fca6c1d8878', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'ConsumedInTicket', -1, 0,
        1504.3750, 1504.38, '93e809ab-5568-5b0b-af0c-b20930a4aaba', '4293bc4d-9968-5353-9d12-77971212792c', 'TKT-SEED-0074', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '4f5c6033-50bf-5e86-b1d7-1fca6c1d8878' WHERE Id = '4293bc4d-9968-5353-9d12-77971212792c';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6f5c2762-f7c6-5a20-901f-7cd98d590d3c', v_main_center, 'JE-WIP-TKT-SEED-0074-1', '2026-08-13'::date, 'TicketPartUsage', '45fac0d6-2d57-5afb-9549-f0576b1a4c27', 'WIP TKT-SEED-0074 FF-TYR-29', 1504.38, 1504.38, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c2ae415a-d26f-5efc-a72f-a897b8cd2afc', '6f5c2762-f7c6-5a20-901f-7cd98d590d3c', 1, v_acc_wip, 1504.38, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('386d6ab0-f522-5ad2-8e49-6077d82a03f4', '6f5c2762-f7c6-5a20-901f-7cd98d590d3c', 2, v_acc_inv, 0.00, 1504.38, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('26bf7a2e-127a-55a5-8dba-6906344526b7', '4293bc4d-9968-5353-9d12-77971212792c', '93e809ab-5568-5b0b-af0c-b20930a4aaba', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '45fac0d6-2d57-5afb-9549-f0576b1a4c27', '4293bc4d-9968-5353-9d12-77971212792c', '93e809ab-5568-5b0b-af0c-b20930a4aaba', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 1, '4f5c6033-50bf-5e86-b1d7-1fca6c1d8878',
        1504.3750, 1504.38, 'Known', '6f5c2762-f7c6-5a20-901f-7cd98d590d3c', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0074-0', 'hash-TKT-SEED-0074-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('478058f7-6a73-550e-bc67-7cb87124e09f', '93e809ab-5568-5b0b-af0c-b20930a4aaba', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-13T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3363.00,
        StartedAt = '2026-08-13T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-13T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-13T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '93e809ab-5568-5b0b-af0c-b20930a4aaba' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ba4199c2-e98c-5b6a-a6c4-6c7af3debc63', '93e809ab-5568-5b0b-af0c-b20930a4aaba', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 3363.00,
        'Visit #2 service for Firefox Bad Attitude 8', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-13T14:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Bad Attitude 8', 'FF-SN-2024-0013', 'Murugan Selvam', 'Murugan Selvam', '2026-08-13T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a8b91811-de3f-5d99-a608-c62547ed3088') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a8b91811-de3f-5d99-a608-c62547ed3088', 'TKT-SEED-0075', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020005', 'suresh.babu@example.com', 'Visit #3 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-14T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a5744aa4-e777-5cfe-aa55-1586c05df9e6', 'a8b91811-de3f-5d99-a608-c62547ed3088', '547dfee4-66a9-587a-9386-0f8439c1dfc6', 'Puncture Repair & Tube Replacement', 150.00, 1, 0.00, 150.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('15b23ddc-7a48-5872-b017-35bf3ebdcac7', 'a8b91811-de3f-5d99-a608-c62547ed3088', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '72988756-6231-5d5c-ade2-c3c885b34c01', 'a8b91811-de3f-5d99-a608-c62547ed3088', '746e1203-0c32-55f8-9582-5e3b9820f8b1', '9-Speed Rear Derailleur (Alivio)', 2250.00, 1, 0.00, 2250.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('72c1f3ba-e135-5659-b212-24d94355f2bd', '72988756-6231-5d5c-ade2-c3c885b34c01', 'a8b91811-de3f-5d99-a608-c62547ed3088', v_main_center, '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('fc1b0a95-4905-5a6e-baf7-7d57f9958f29', 'a8b91811-de3f-5d99-a608-c62547ed3088', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-14T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'TKT-SEED-0076', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020005', 'suresh.babu@example.com', 'Visit #4 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-16T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('96829a2a-d7f2-5fed-92d5-fbdb591e0d96', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'a634dcf8-cb97-5595-871e-099141b8eed9', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Sealed Cartridge Hub Bearing 6000-2RS', 220.00, 1, 0.00, 220.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'de2ec3cb-c5d5-5872-b048-af21d7eeb786', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'ConsumedInTicket', -1, 0,
        95.0000, 95.00, 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'a634dcf8-cb97-5595-871e-099141b8eed9', 'TKT-SEED-0076', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'de2ec3cb-c5d5-5872-b048-af21d7eeb786' WHERE Id = 'a634dcf8-cb97-5595-871e-099141b8eed9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f2879cd0-c761-588e-8dd8-6f52f50e1bb6', v_main_center, 'JE-WIP-TKT-SEED-0076-1', '2026-10-16'::date, 'TicketPartUsage', '6f4643f4-5bcb-5058-9f7c-6917baf14e32', 'WIP TKT-SEED-0076 FF-BRG-HUB', 95.00, 95.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('439d692b-3740-561b-9986-e27435f139b2', 'f2879cd0-c761-588e-8dd8-6f52f50e1bb6', 1, v_acc_wip, 95.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('da40a164-5920-57c7-84b6-e2e7319d307a', 'f2879cd0-c761-588e-8dd8-6f52f50e1bb6', 2, v_acc_inv, 0.00, 95.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4b9a9d97-3b8c-5750-aea5-2c89c14ebfd3', 'a634dcf8-cb97-5595-871e-099141b8eed9', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '6f4643f4-5bcb-5058-9f7c-6917baf14e32', 'a634dcf8-cb97-5595-871e-099141b8eed9', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 1, 'de2ec3cb-c5d5-5872-b048-af21d7eeb786',
        95.0000, 95.00, 'Known', 'f2879cd0-c761-588e-8dd8-6f52f50e1bb6', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0076-0', 'hash-TKT-SEED-0076-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6b6e0786-d2eb-569e-9070-1c22ac839369', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 2750.00, 1, 0.00, 2750.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '48478b65-3b5d-5925-b0f7-3dbc1d60586d', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'ConsumedInTicket', -1, 0,
        1650.0000, 1650.00, 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', '6b6e0786-d2eb-569e-9070-1c22ac839369', 'TKT-SEED-0076', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '48478b65-3b5d-5925-b0f7-3dbc1d60586d' WHERE Id = '6b6e0786-d2eb-569e-9070-1c22ac839369';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c0dca9f3-c6c0-5e68-aad2-b0ed5c523a1c', v_main_center, 'JE-WIP-TKT-SEED-0076-2', '2026-10-16'::date, 'TicketPartUsage', 'a8426375-6278-511e-b7f9-a9af30cef7d4', 'WIP TKT-SEED-0076 FF-PED-SPD', 1650.00, 1650.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2ba48a5e-1652-57e8-8e29-81db13822c3f', 'c0dca9f3-c6c0-5e68-aad2-b0ed5c523a1c', 1, v_acc_wip, 1650.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('320ddf42-58f3-56a1-ba61-984d768676aa', 'c0dca9f3-c6c0-5e68-aad2-b0ed5c523a1c', 2, v_acc_inv, 0.00, 1650.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('043a932d-4b51-5a1c-8cf5-eb4d929e25bb', '6b6e0786-d2eb-569e-9070-1c22ac839369', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'a8426375-6278-511e-b7f9-a9af30cef7d4', '6b6e0786-d2eb-569e-9070-1c22ac839369', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 1, '48478b65-3b5d-5925-b0f7-3dbc1d60586d',
        1650.0000, 1650.00, 'Known', 'c0dca9f3-c6c0-5e68-aad2-b0ed5c523a1c', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0076-1', 'hash-TKT-SEED-0076-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('9f30f8e1-ed5d-5f5d-a933-464229994fb4', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-16T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3870.60,
        StartedAt = '2026-10-16T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-16T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-16T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b94fd987-1ca0-5db0-9331-dea81a846d0b', 'aa44ee09-a319-53d1-89e8-8a0ff30ae86d', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 3870.60,
        'Visit #4 service for Firefox Bad Attitude 8', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-16T16:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Bad Attitude 8', 'FF-SN-2024-0013', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-16T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '7c716b55-5b3a-57b3-9103-25880e7ad444') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '7c716b55-5b3a-57b3-9103-25880e7ad444', 'TKT-SEED-0077', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020005', 'suresh.babu@example.com', 'Visit #5 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-17T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('747c0aed-ad18-5878-88b7-36ac6c9dfa62', '7c716b55-5b3a-57b3-9103-25880e7ad444', '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', 'Bottom Bracket Replacement', 550.00, 1, 0.00, 550.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a26d015d-a747-5bcf-8e30-29a67eb42f29', '7c716b55-5b3a-57b3-9103-25880e7ad444', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c483ac3b-10c5-57f9-bc18-5d405f0201fc', '7c716b55-5b3a-57b3-9103-25880e7ad444', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-17T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1534.00,
        StartedAt = '2026-11-17T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-17T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-17T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '7c716b55-5b3a-57b3-9103-25880e7ad444' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a4b41a75-6c31-5a82-9da7-7d4045c9f11a', '7c716b55-5b3a-57b3-9103-25880e7ad444', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1534.00,
        'Visit #5 service for Firefox Bad Attitude 8', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-17T17:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Bad Attitude 8', 'FF-SN-2024-0013', 'Senthil Kumar', 'Senthil Kumar', '2026-11-17T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '95a3a6c0-6a15-5a51-bc41-860d1bb7a673') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', 'TKT-SEED-0078', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020005', 'suresh.babu@example.com', 'Visit #6 service for Firefox Bad Attitude 8',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-19T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 737, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f11bf169-3ef7-546a-9f76-c4da67e3f420', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '41187fd9-6fd3-563b-af74-5edd7c59020b', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Lock-On MTB Handlebar Grips', 490.00, 1, 0.00, 490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8179f3ce-d077-589b-ad7f-68d759b6fa62', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'ConsumedInTicket', -1, 0,
        240.0000, 240.00, '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', '41187fd9-6fd3-563b-af74-5edd7c59020b', 'TKT-SEED-0078', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '8179f3ce-d077-589b-ad7f-68d759b6fa62' WHERE Id = '41187fd9-6fd3-563b-af74-5edd7c59020b';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1f77aac1-66e5-5f12-b2bf-ce995230d588', v_main_center, 'JE-WIP-TKT-SEED-0078-1', '2026-12-19'::date, 'TicketPartUsage', '264d414c-e547-51a8-a106-83d27caa5733', 'WIP TKT-SEED-0078 FF-GRP-LCK', 240.00, 240.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('202d6d50-a9fa-5e41-bffd-4086de47effa', '1f77aac1-66e5-5f12-b2bf-ce995230d588', 1, v_acc_wip, 240.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5a41fd30-4786-5ec4-b4e8-dedb52aa45ca', '1f77aac1-66e5-5f12-b2bf-ce995230d588', 2, v_acc_inv, 0.00, 240.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0b50e68b-606a-5853-a83b-e0d3ed9ad76c', '41187fd9-6fd3-563b-af74-5edd7c59020b', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '264d414c-e547-51a8-a106-83d27caa5733', '41187fd9-6fd3-563b-af74-5edd7c59020b', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 1, '8179f3ce-d077-589b-ad7f-68d759b6fa62',
        240.0000, 240.00, 'Known', '1f77aac1-66e5-5f12-b2bf-ce995230d588', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0078-0', 'hash-TKT-SEED-0078-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ce617f81-939d-515c-920a-afc92a95bc4e', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-19T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1019.62,
        StartedAt = '2026-12-19T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-19T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-19T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '95a3a6c0-6a15-5a51-bc41-860d1bb7a673' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'eac522b1-a425-5a8d-840c-7dae0fdea620', '95a3a6c0-6a15-5a51-bc41-860d1bb7a673', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 1019.62,
        'Visit #6 service for Firefox Bad Attitude 8', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-19T18:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Bad Attitude 8', 'FF-SN-2024-0013', 'Murugan Selvam', 'Murugan Selvam', '2026-12-19T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '2f3ecac0-d888-5343-bd7d-540ad659c705') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '2f3ecac0-d888-5343-bd7d-540ad659c705', 'TKT-SEED-0079', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020005', 'suresh.babu@example.com', 'Visit #1 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-13T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('44846c4e-c512-597a-91aa-c737eb5f10fb', '2f3ecac0-d888-5343-bd7d-540ad659c705', 'b0dbe750-93c1-534c-9d09-abc9dcc33338', 'Front Suspension Lower Leg Service', 950.00, 1, 0.00, 950.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e56c9bbf-b7b2-5d49-b5cd-e6b1376b80c7', '2f3ecac0-d888-5343-bd7d-540ad659c705', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '9ff22a9e-f987-542d-8052-e06d35d1b985', '2f3ecac0-d888-5343-bd7d-540ad659c705', 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', '180mm Centerlock Brake Rotor', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1dcd66d7-996f-56e3-b0e4-66a09eda4749', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'ConsumedInTicket', -1, 0,
        720.0000, 720.00, '2f3ecac0-d888-5343-bd7d-540ad659c705', '9ff22a9e-f987-542d-8052-e06d35d1b985', 'TKT-SEED-0079', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '1dcd66d7-996f-56e3-b0e4-66a09eda4749' WHERE Id = '9ff22a9e-f987-542d-8052-e06d35d1b985';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('47201bdc-6b36-569f-94e1-e845a56408e2', v_main_center, 'JE-WIP-TKT-SEED-0079-1', '2026-07-13'::date, 'TicketPartUsage', 'cf718a5d-23e4-5303-9dc8-2e3122bb7550', 'WIP TKT-SEED-0079 FF-ROT-180', 720.00, 720.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('76538b93-7232-5506-a2e2-c8687f5bb968', '47201bdc-6b36-569f-94e1-e845a56408e2', 1, v_acc_wip, 720.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bfb73148-958e-50b4-9ddd-761243e84592', '47201bdc-6b36-569f-94e1-e845a56408e2', 2, v_acc_inv, 0.00, 720.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7d9dbc09-ff93-5709-b575-0ce223946478', '9ff22a9e-f987-542d-8052-e06d35d1b985', '2f3ecac0-d888-5343-bd7d-540ad659c705', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'cf718a5d-23e4-5303-9dc8-2e3122bb7550', '9ff22a9e-f987-542d-8052-e06d35d1b985', '2f3ecac0-d888-5343-bd7d-540ad659c705', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 1, '1dcd66d7-996f-56e3-b0e4-66a09eda4749',
        720.0000, 720.00, 'Known', '47201bdc-6b36-569f-94e1-e845a56408e2', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0079-0', 'hash-TKT-SEED-0079-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'be188576-9ff1-5b61-9727-bdb6d2b59446', '2f3ecac0-d888-5343-bd7d-540ad659c705', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 1690.00, 1, 0.00, 1690.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd0a2eb21-be27-57ab-ab73-341bc2172db5', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'ConsumedInTicket', -1, 0,
        980.0000, 980.00, '2f3ecac0-d888-5343-bd7d-540ad659c705', 'be188576-9ff1-5b61-9727-bdb6d2b59446', 'TKT-SEED-0079', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd0a2eb21-be27-57ab-ab73-341bc2172db5' WHERE Id = 'be188576-9ff1-5b61-9727-bdb6d2b59446';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e61a6c27-a7b4-578a-a46f-0e57348ad181', v_main_center, 'JE-WIP-TKT-SEED-0079-2', '2026-07-13'::date, 'TicketPartUsage', '97b527d8-da9e-5cba-b0d2-b3849ecd699f', 'WIP TKT-SEED-0079 FF-SLT-1L', 980.00, 980.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c473411-5e6c-5aa3-9d0b-29f5afc11dc3', 'e61a6c27-a7b4-578a-a46f-0e57348ad181', 1, v_acc_wip, 980.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9873ce98-c832-5aca-961e-d8a9c8e00f51', 'e61a6c27-a7b4-578a-a46f-0e57348ad181', 2, v_acc_inv, 0.00, 980.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('44220e70-fe0c-5227-a128-a04f41cdf234', 'be188576-9ff1-5b61-9727-bdb6d2b59446', '2f3ecac0-d888-5343-bd7d-540ad659c705', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '97b527d8-da9e-5cba-b0d2-b3849ecd699f', 'be188576-9ff1-5b61-9727-bdb6d2b59446', '2f3ecac0-d888-5343-bd7d-540ad659c705', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 1, 'd0a2eb21-be27-57ab-ab73-341bc2172db5',
        980.0000, 980.00, 'Known', 'e61a6c27-a7b4-578a-a46f-0e57348ad181', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0079-1', 'hash-TKT-SEED-0079-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('1f41e3b1-d6b8-5ad8-90a9-326ed815e856', '2f3ecac0-d888-5343-bd7d-540ad659c705', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-13T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4810.20,
        StartedAt = '2026-07-13T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-13T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-13T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '2f3ecac0-d888-5343-bd7d-540ad659c705' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '443cf5a9-f538-5149-96a6-a3e8b33ce1c5', '2f3ecac0-d888-5343-bd7d-540ad659c705', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 4810.20,
        'Visit #1 service for Firefox Rapide 21S', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-13T13:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Rapide 21S', 'FF-SN-2025-0014', 'Prakash Rajan', 'Prakash Rajan', '2026-07-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '9162997d-7f58-549c-a2e6-7fd66ef932e6') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '9162997d-7f58-549c-a2e6-7fd66ef932e6', 'TKT-SEED-0080', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020005', 'suresh.babu@example.com', 'Visit #2 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-14T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('cf88121f-ec00-5a16-84cc-180bd264bd19', '9162997d-7f58-549c-a2e6-7fd66ef932e6', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6d9f96b9-0df1-5cd5-a161-161c005aaef8', '9162997d-7f58-549c-a2e6-7fd66ef932e6', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-14T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-08-14T11:15:00+05:30'::timestamptz
    WHERE Id = '9162997d-7f58-549c-a2e6-7fd66ef932e6';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '8078c4a9-3263-52fd-ac5e-735b57552692') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '8078c4a9-3263-52fd-ac5e-735b57552692', 'TKT-SEED-0081', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020005', 'suresh.babu@example.com', 'Visit #3 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-15T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('c950bcb9-31c8-5acd-9be0-f9e29587afba', '8078c4a9-3263-52fd-ac5e-735b57552692', '27a1cbb9-cf3d-5565-a19a-f75d7386e186', 'New Bicycle Assembly & Pre-Delivery', 899.00, 1, 0.00, 899.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('41967f9b-c1ed-5b9f-9069-f41bf4d07d9f', '8078c4a9-3263-52fd-ac5e-735b57552692', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6b210acc-cf46-5aa1-ae0d-554f0e34c974', '8078c4a9-3263-52fd-ac5e-735b57552692', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-15T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1413.64,
        StartedAt = '2026-09-15T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-15T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-15T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '8078c4a9-3263-52fd-ac5e-735b57552692' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '7c0a8dd8-9e85-5cb8-adf3-834a785fab99', '8078c4a9-3263-52fd-ac5e-735b57552692', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1413.64,
        'Visit #3 service for Firefox Rapide 21S', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-15T15:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Rapide 21S', 'FF-SN-2025-0014', 'Senthil Kumar', 'Senthil Kumar', '2026-09-15T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', 'TKT-SEED-0082', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020005', 'suresh.babu@example.com', 'Visit #4 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-17T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8f32364b-d7c5-5dc3-a30c-66dab81c42f0', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '02c6832b-a852-5e07-a5c9-309cc0708b14', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 340.00, 1, 0.00, 340.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd8b431a0-0425-5ad8-8a70-ad4e7059c53e', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'ConsumedInTicket', -1, 0,
        202.3230, 202.32, 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', '02c6832b-a852-5e07-a5c9-309cc0708b14', 'TKT-SEED-0082', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd8b431a0-0425-5ad8-8a70-ad4e7059c53e' WHERE Id = '02c6832b-a852-5e07-a5c9-309cc0708b14';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('cdfd76da-5660-57b3-813d-00c60945cff7', v_main_center, 'JE-WIP-TKT-SEED-0082-1', '2026-10-17'::date, 'TicketPartUsage', 'f4e9250b-c545-56ef-ac5f-a7ca2d17f741', 'WIP TKT-SEED-0082 FF-CHN-SS', 202.32, 202.32, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('079f15ab-a54c-58c6-b27f-cf313a684b52', 'cdfd76da-5660-57b3-813d-00c60945cff7', 1, v_acc_wip, 202.32, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0338c97c-b3b7-5e49-b9bc-985805f75f5a', 'cdfd76da-5660-57b3-813d-00c60945cff7', 2, v_acc_inv, 0.00, 202.32, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('190c09e7-e3e0-5dff-acf7-3cd931b7bcd2', '02c6832b-a852-5e07-a5c9-309cc0708b14', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f4e9250b-c545-56ef-ac5f-a7ca2d17f741', '02c6832b-a852-5e07-a5c9-309cc0708b14', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 1, 'd8b431a0-0425-5ad8-8a70-ad4e7059c53e',
        202.3230, 202.32, 'Known', 'cdfd76da-5660-57b3-813d-00c60945cff7', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0082-0', 'hash-TKT-SEED-0082-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '329507f0-a75c-55b1-8d5c-99521a31a715', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', '3a0bf342-311b-521c-a237-f3474de4fc29', 'V-Brake Rubber Pads (Pair)', 180.00, 1, 0.00, 180.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'b82709c9-2998-5ea9-a2de-7b75f13e5fda', v_main_center, '3a0bf342-311b-521c-a237-f3474de4fc29', 'ConsumedInTicket', -1, 0,
        93.6000, 93.60, 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', '329507f0-a75c-55b1-8d5c-99521a31a715', 'TKT-SEED-0082', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'b82709c9-2998-5ea9-a2de-7b75f13e5fda' WHERE Id = '329507f0-a75c-55b1-8d5c-99521a31a715';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('205d96aa-e4c5-5ac1-8b5a-40307d4b6967', v_main_center, 'JE-WIP-TKT-SEED-0082-2', '2026-10-17'::date, 'TicketPartUsage', 'd9b28ac2-0d12-5633-aa62-695f03206c4c', 'WIP TKT-SEED-0082 FF-PAD-VBR', 93.60, 93.60, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('90e88b53-f3ef-5f82-98dc-b7ca2cfd1047', '205d96aa-e4c5-5ac1-8b5a-40307d4b6967', 1, v_acc_wip, 93.60, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('da8f3cc8-8988-5921-bae7-19a990983406', '205d96aa-e4c5-5ac1-8b5a-40307d4b6967', 2, v_acc_inv, 0.00, 93.60, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('d6d106a2-6bc6-5da8-90ea-c44dc7b9fa3e', '329507f0-a75c-55b1-8d5c-99521a31a715', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', v_main_center, '3a0bf342-311b-521c-a237-f3474de4fc29', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'd9b28ac2-0d12-5633-aa62-695f03206c4c', '329507f0-a75c-55b1-8d5c-99521a31a715', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', v_main_center, '3a0bf342-311b-521c-a237-f3474de4fc29', 1, 'b82709c9-2998-5ea9-a2de-7b75f13e5fda',
        93.6000, 93.60, 'Known', '205d96aa-e4c5-5ac1-8b5a-40307d4b6967', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0082-1', 'hash-TKT-SEED-0082-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('bad67bc5-bef0-533f-98ba-88205e8d1785', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-17T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3459.62,
        StartedAt = '2026-10-17T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-17T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-17T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '16e37f35-1086-5793-bfea-890fe895d1ff', 'f47adc4f-6b18-5bcf-9a6c-f033412fa50f', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 3459.62,
        'Visit #4 service for Firefox Rapide 21S', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-17T16:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Rapide 21S', 'FF-SN-2025-0014', 'Murugan Selvam', 'Murugan Selvam', '2026-10-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '8e9925e0-cc60-5074-8846-7797b92c18f1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '8e9925e0-cc60-5074-8846-7797b92c18f1', 'TKT-SEED-0083', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020005', 'suresh.babu@example.com', 'Visit #5 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-18T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('01fc4e5c-015a-5df8-ab07-e0e370624b42', '8e9925e0-cc60-5074-8846-7797b92c18f1', '9939a502-7d3a-59ac-9201-29c13d2e58c7', 'Pre-Ride Safety Inspection', 199.00, 1, 0.00, 199.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('59742d4d-1ab3-5412-840f-f9548273dfda', '8e9925e0-cc60-5074-8846-7797b92c18f1', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '85ddfd38-096b-52bb-9565-169188450a98', '8e9925e0-cc60-5074-8846-7797b92c18f1', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '44a95200-d2b9-52eb-9a4c-700e888530bf', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, '8e9925e0-cc60-5074-8846-7797b92c18f1', '85ddfd38-096b-52bb-9565-169188450a98', 'TKT-SEED-0083', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '44a95200-d2b9-52eb-9a4c-700e888530bf' WHERE Id = '85ddfd38-096b-52bb-9565-169188450a98';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3560c313-4589-517a-a82e-0247ecb9c461', v_main_center, 'JE-WIP-TKT-SEED-0083-1', '2026-11-18'::date, 'TicketPartUsage', 'b6fea1c8-9b37-5cd5-8782-b41557fa6b6a', 'WIP TKT-SEED-0083 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eccdb8e9-65e9-5d41-9b8a-fa714cbf2029', '3560c313-4589-517a-a82e-0247ecb9c461', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1326f59f-0e37-5039-b53a-a8445d5afb3f', '3560c313-4589-517a-a82e-0247ecb9c461', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b61bcd50-f274-5e9b-a605-350e6cde9619', '85ddfd38-096b-52bb-9565-169188450a98', '8e9925e0-cc60-5074-8846-7797b92c18f1', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'b6fea1c8-9b37-5cd5-8782-b41557fa6b6a', '85ddfd38-096b-52bb-9565-169188450a98', '8e9925e0-cc60-5074-8846-7797b92c18f1', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, '44a95200-d2b9-52eb-9a4c-700e888530bf',
        1300.0000, 1300.00, 'Known', '3560c313-4589-517a-a82e-0247ecb9c461', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0083-0', 'hash-TKT-SEED-0083-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c8f96f8c-25dd-5df6-bbf6-70530324c65e', '8e9925e0-cc60-5074-8846-7797b92c18f1', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-18T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3529.64,
        StartedAt = '2026-11-18T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-18T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-18T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '8e9925e0-cc60-5074-8846-7797b92c18f1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '297c27e5-6a49-5ec1-a579-b6543daf2e36', '8e9925e0-cc60-5074-8846-7797b92c18f1', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 3529.64,
        'Visit #5 service for Firefox Rapide 21S', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-18T17:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Rapide 21S', 'FF-SN-2025-0014', 'Prakash Rajan', 'Prakash Rajan', '2026-11-18T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '981fa616-4812-5117-83bb-a2c0511ec5e1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '981fa616-4812-5117-83bb-a2c0511ec5e1', 'TKT-SEED-0084', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020005', 'suresh.babu@example.com', 'Visit #6 service for Firefox Rapide 21S',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-20T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 738, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('d8d36d88-dfe5-5970-9a54-f71f8bf7c5b6', '981fa616-4812-5117-83bb-a2c0511ec5e1', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '39faa011-fb8b-5177-8f3a-6d44c7ed47f6', '981fa616-4812-5117-83bb-a2c0511ec5e1', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 650.00, 1, 0.00, 650.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'fe773a5e-52d4-5432-8b05-9dd8aff76da2', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'ConsumedInTicket', -1, 0,
        357.4287, 357.43, '981fa616-4812-5117-83bb-a2c0511ec5e1', '39faa011-fb8b-5177-8f3a-6d44c7ed47f6', 'TKT-SEED-0084', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'fe773a5e-52d4-5432-8b05-9dd8aff76da2' WHERE Id = '39faa011-fb8b-5177-8f3a-6d44c7ed47f6';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bfc27ef9-5b64-5bbe-a961-4ec6c1cce80e', v_main_center, 'JE-WIP-TKT-SEED-0084-1', '2026-12-20'::date, 'TicketPartUsage', '42ab4fb4-0d70-5ecd-b15d-97c37133a35c', 'WIP TKT-SEED-0084 FF-PAD-MET', 357.43, 357.43, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('981905f2-d8e8-509c-b0ba-4d77cbe8616d', 'bfc27ef9-5b64-5bbe-a961-4ec6c1cce80e', 1, v_acc_wip, 357.43, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('65fcc7d0-b20e-504e-9527-d440f2bccd77', 'bfc27ef9-5b64-5bbe-a961-4ec6c1cce80e', 2, v_acc_inv, 0.00, 357.43, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('6799186b-6d79-5cb8-a2f6-6bbadbe23079', '39faa011-fb8b-5177-8f3a-6d44c7ed47f6', '981fa616-4812-5117-83bb-a2c0511ec5e1', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '42ab4fb4-0d70-5ecd-b15d-97c37133a35c', '39faa011-fb8b-5177-8f3a-6d44c7ed47f6', '981fa616-4812-5117-83bb-a2c0511ec5e1', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 1, 'fe773a5e-52d4-5432-8b05-9dd8aff76da2',
        357.4287, 357.43, 'Known', 'bfc27ef9-5b64-5bbe-a961-4ec6c1cce80e', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0084-0', 'hash-TKT-SEED-0084-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8399af3a-5ca9-5bf4-8c71-022c70f27cd3', '981fa616-4812-5117-83bb-a2c0511ec5e1', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-20T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1613.00,
        StartedAt = '2026-12-20T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-20T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-20T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '981fa616-4812-5117-83bb-a2c0511ec5e1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'd0d20b9e-4bab-5fc2-932e-04f11586123a', '981fa616-4812-5117-83bb-a2c0511ec5e1', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1613.00,
        'Visit #6 service for Firefox Rapide 21S', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-20T18:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Firefox', 'Rapide 21S', 'FF-SN-2025-0014', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-20T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5c3ea7d1-b5a8-586e-b12d-10e8359fd210') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', 'TKT-SEED-0085', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020005', 'suresh.babu@example.com', 'Visit #1 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-14T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e6c0b009-bb51-5bc8-972f-7c1b089bc594', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', '225df23e-e912-5068-a538-782805c95931', 'Pro Endurance Bike Fit', 1800.00, 1, 0.00, 1800.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ebf14c20-0565-5226-b960-e81457e7f536', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '99b63fe7-9a66-51ef-ba9e-56db70089903', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Stainless Shifter Inner Cable', 130.00, 1, 0.00, 130.00,
        v_main_center, 1, 0, 0, 5.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('91985b2f-ecaa-5358-a1e6-e9c14bbfed30', '99b63fe7-9a66-51ef-ba9e-56db70089903', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', v_main_center, 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7bc653ae-775c-53c1-8f49-5151ae25d48b', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 320.00, 1, 0.00, 320.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('a22e75d6-a160-5060-9cfe-85d446de3180', '7bc653ae-775c-53c1-8f49-5151ae25d48b', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('11445eda-23a4-5777-8d9d-f6a5585c54c7', '5c3ea7d1-b5a8-586e-b12d-10e8359fd210', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-14T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', 'TKT-SEED-0086', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020005', 'suresh.babu@example.com', 'Visit #2 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-15T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('41743724-5ea4-53ec-a591-e2da29d691a2', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 260.00, 1, 0.00, 260.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '41ad5f39-f6f8-52e3-b25c-9969a4582933', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'ConsumedInTicket', -1, 0,
        157.6263, 157.63, 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f', 'TKT-SEED-0086', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '41ad5f39-f6f8-52e3-b25c-9969a4582933' WHERE Id = '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('da9280ff-e401-5325-8979-a7a2b1cbba0b', v_main_center, 'JE-WIP-TKT-SEED-0086-1', '2026-08-15'::date, 'TicketPartUsage', 'a378fe02-99cc-5c5f-bcd9-1be6966e2c5a', 'WIP TKT-SEED-0086 FF-TUB-26', 157.63, 157.63, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b3fe7841-ea0b-5568-8d12-792fd013eac8', 'da9280ff-e401-5325-8979-a7a2b1cbba0b', 1, v_acc_wip, 157.63, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e87a8c64-cfe1-5f80-86e9-aecceec94f18', 'da9280ff-e401-5325-8979-a7a2b1cbba0b', 2, v_acc_inv, 0.00, 157.63, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4af60e0e-154c-57a4-8f05-35524b68e34c', '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'a378fe02-99cc-5c5f-bcd9-1be6966e2c5a', '14b75972-587c-5ea2-8f1b-e9fa4bfcda9f', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 1, '41ad5f39-f6f8-52e3-b25c-9969a4582933',
        157.6263, 157.63, 'Known', 'da9280ff-e401-5325-8979-a7a2b1cbba0b', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0086-0', 'hash-TKT-SEED-0086-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c0e413b2-a414-51d2-9530-867a2c22bccf', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-15T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 601.80,
        StartedAt = '2026-08-15T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-15T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-15T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '10616de9-951f-555c-84da-d6fdcd73cfdc', 'ab83ba46-68ec-5da1-934a-38aaabcb2aa0', '280deaa6-4f8d-518d-b734-357c0b357e62', '65c5a851-86db-562d-ae79-121047a7746c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 601.80,
        'Visit #2 service for Rockrider ST 530', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-15T14:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Rockrider', 'ST 530', 'FF-SN-2026-0015', 'Murugan Selvam', 'Murugan Selvam', '2026-08-15T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'db9293f6-b32b-5b65-a939-350fbe188231') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'db9293f6-b32b-5b65-a939-350fbe188231', 'TKT-SEED-0087', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020005', 'suresh.babu@example.com', 'Visit #3 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-16T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5a0c35d5-6646-5fd6-ac4e-82e040575e44', 'db9293f6-b32b-5b65-a939-350fbe188231', '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', 'Pedal & Cleat Servicing', 220.00, 1, 0.00, 220.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a0a7ca45-9d95-58e7-9868-57fb7e625eef', 'db9293f6-b32b-5b65-a939-350fbe188231', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '8eaf4c5f-750c-51f5-97b0-74eec0105c96', 'db9293f6-b32b-5b65-a939-350fbe188231', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 1950.00, 1, 0.00, 1950.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a60aee03-7b54-51ea-805d-058b58811537', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'ConsumedInTicket', -1, 0,
        1120.7625, 1120.76, 'db9293f6-b32b-5b65-a939-350fbe188231', '8eaf4c5f-750c-51f5-97b0-74eec0105c96', 'TKT-SEED-0087', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'a60aee03-7b54-51ea-805d-058b58811537' WHERE Id = '8eaf4c5f-750c-51f5-97b0-74eec0105c96';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('53e2acf0-6acd-5951-94d5-81339e5ec198', v_main_center, 'JE-WIP-TKT-SEED-0087-1', '2026-09-16'::date, 'TicketPartUsage', '19dcce8c-f0d4-5be6-93bd-16b636f57f15', 'WIP TKT-SEED-0087 FF-TYR-700', 1120.76, 1120.76, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8d0c2ed6-61c0-5ed8-aabc-2ed5c193846e', '53e2acf0-6acd-5951-94d5-81339e5ec198', 1, v_acc_wip, 1120.76, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('db9fa111-b756-55a9-ad05-150ca45d9401', '53e2acf0-6acd-5951-94d5-81339e5ec198', 2, v_acc_inv, 0.00, 1120.76, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4f6ceeac-b5f4-5aea-b6ac-88399d413aac', '8eaf4c5f-750c-51f5-97b0-74eec0105c96', 'db9293f6-b32b-5b65-a939-350fbe188231', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '19dcce8c-f0d4-5be6-93bd-16b636f57f15', '8eaf4c5f-750c-51f5-97b0-74eec0105c96', 'db9293f6-b32b-5b65-a939-350fbe188231', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 1, 'a60aee03-7b54-51ea-805d-058b58811537',
        1120.7625, 1120.76, 'Known', '53e2acf0-6acd-5951-94d5-81339e5ec198', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0087-0', 'hash-TKT-SEED-0087-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('5f07ae67-32a9-5b61-88ad-b2b0593184b9', 'db9293f6-b32b-5b65-a939-350fbe188231', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-16T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2773.00,
        StartedAt = '2026-09-16T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-16T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-16T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'db9293f6-b32b-5b65-a939-350fbe188231' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '73ecf17d-6c82-5947-9bd8-4c299e9fcf2c', 'db9293f6-b32b-5b65-a939-350fbe188231', '280deaa6-4f8d-518d-b734-357c0b357e62', '65c5a851-86db-562d-ae79-121047a7746c', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2773.00,
        'Visit #3 service for Rockrider ST 530', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-16T15:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Rockrider', 'ST 530', 'FF-SN-2026-0015', 'Prakash Rajan', 'Prakash Rajan', '2026-09-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '3a28f692-b3bb-5e3d-8b94-a694b84450a6') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '3a28f692-b3bb-5e3d-8b94-a694b84450a6', 'TKT-SEED-0088', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020005', 'suresh.babu@example.com', 'Visit #4 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-18T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b53fc8ff-176a-5c6d-83fc-a8f79b54e749', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '5ad75b27-7ad1-54b5-8ef5-e2edbe491000', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 1650.00, 1, 0.00, 1650.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5c6a8764-722a-58cb-b513-d6d631e28303', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'ConsumedInTicket', -1, 0,
        955.0850, 955.09, '3a28f692-b3bb-5e3d-8b94-a694b84450a6', '5ad75b27-7ad1-54b5-8ef5-e2edbe491000', 'TKT-SEED-0088', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5c6a8764-722a-58cb-b513-d6d631e28303' WHERE Id = '5ad75b27-7ad1-54b5-8ef5-e2edbe491000';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('15bf269d-0dc4-52b2-bf75-5cfc4762f3ee', v_main_center, 'JE-WIP-TKT-SEED-0088-1', '2026-10-18'::date, 'TicketPartUsage', 'ce240eaf-8426-5f36-ae5d-0df5e3e31846', 'WIP TKT-SEED-0088 FF-TYR-HYB', 955.09, 955.09, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7665b385-be63-5cd6-91e8-7bcff47a78dc', '15bf269d-0dc4-52b2-bf75-5cfc4762f3ee', 1, v_acc_wip, 955.09, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a55eb41f-bb46-5949-aa5e-48bd6a9e515e', '15bf269d-0dc4-52b2-bf75-5cfc4762f3ee', 2, v_acc_inv, 0.00, 955.09, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4fcb123b-21d7-5514-8bde-c325cb2c86b8', '5ad75b27-7ad1-54b5-8ef5-e2edbe491000', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'ce240eaf-8426-5f36-ae5d-0df5e3e31846', '5ad75b27-7ad1-54b5-8ef5-e2edbe491000', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 1, '5c6a8764-722a-58cb-b513-d6d631e28303',
        955.0850, 955.09, 'Known', '15bf269d-0dc4-52b2-bf75-5cfc4762f3ee', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0088-0', 'hash-TKT-SEED-0088-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '71fd6e47-283b-5f1b-9176-3016f85704bf', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 520.00, 1, 0.00, 520.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '83a80b7e-893e-5e9a-944d-cf0fd0a8b960', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'ConsumedInTicket', -1, 0,
        280.0000, 280.00, '3a28f692-b3bb-5e3d-8b94-a694b84450a6', '71fd6e47-283b-5f1b-9176-3016f85704bf', 'TKT-SEED-0088', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '83a80b7e-893e-5e9a-944d-cf0fd0a8b960' WHERE Id = '71fd6e47-283b-5f1b-9176-3016f85704bf';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b3179b5d-1e43-5c0b-974c-e5c9405436f0', v_main_center, 'JE-WIP-TKT-SEED-0088-2', '2026-10-18'::date, 'TicketPartUsage', 'f162e24f-90f8-5b91-910d-ef5b223e7733', 'WIP TKT-SEED-0088 FF-BRG-HED', 280.00, 280.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('59812843-941d-5bc1-b8fd-2b46f0b3860c', 'b3179b5d-1e43-5c0b-974c-e5c9405436f0', 1, v_acc_wip, 280.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b2271a50-9954-50dc-ba95-250b57eec722', 'b3179b5d-1e43-5c0b-974c-e5c9405436f0', 2, v_acc_inv, 0.00, 280.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('42a101b5-7e64-5f1b-9b96-c55bf8573d8f', '71fd6e47-283b-5f1b-9176-3016f85704bf', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f162e24f-90f8-5b91-910d-ef5b223e7733', '71fd6e47-283b-5f1b-9176-3016f85704bf', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 1, '83a80b7e-893e-5e9a-944d-cf0fd0a8b960',
        280.0000, 280.00, 'Known', 'b3179b5d-1e43-5c0b-974c-e5c9405436f0', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0088-1', 'hash-TKT-SEED-0088-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ddbf48eb-693c-5faa-a318-e001bbbcc53e', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-18T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2913.42,
        StartedAt = '2026-10-18T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-18T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-18T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '3a28f692-b3bb-5e3d-8b94-a694b84450a6' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b6f40d8d-4eaa-55be-a777-313bf74fb467', '3a28f692-b3bb-5e3d-8b94-a694b84450a6', '280deaa6-4f8d-518d-b734-357c0b357e62', '65c5a851-86db-562d-ae79-121047a7746c', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2913.42,
        'Visit #4 service for Rockrider ST 530', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-18T16:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Rockrider', 'ST 530', 'FF-SN-2026-0015', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '2b53e1c7-c512-5873-a85d-e7406a5a9b35') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '2b53e1c7-c512-5873-a85d-e7406a5a9b35', 'TKT-SEED-0089', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020005', 'suresh.babu@example.com', 'Visit #5 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-19T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e0ef4667-31f8-5ee1-9159-7dfddfc96a2e', '2b53e1c7-c512-5873-a85d-e7406a5a9b35', 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', 'E-Bike Firmware & Sensor Check', 650.00, 1, 0.00, 650.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bbb7cf62-0633-5f81-8e9a-9cee318dcb22', '2b53e1c7-c512-5873-a85d-e7406a5a9b35', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('5cf29fe7-32fe-52a8-8814-c1effd436881', '2b53e1c7-c512-5873-a85d-e7406a5a9b35', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-19T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1038.40,
        StartedAt = '2026-11-19T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-19T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-19T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '2b53e1c7-c512-5873-a85d-e7406a5a9b35' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'fd0e4377-0557-5a24-8412-f92643f02cd7', '2b53e1c7-c512-5873-a85d-e7406a5a9b35', '280deaa6-4f8d-518d-b734-357c0b357e62', '65c5a851-86db-562d-ae79-121047a7746c', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1038.40,
        'Visit #5 service for Rockrider ST 530', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-19T17:15:00+05:30'::timestamptz,
        'Suresh Babu', '+919000020005', 'Rockrider', 'ST 530', 'FF-SN-2026-0015', 'Senthil Kumar', 'Senthil Kumar', '2026-11-19T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '872be88a-d62a-5edb-be4c-d0f3ab9363d7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '872be88a-d62a-5edb-be4c-d0f3ab9363d7', 'TKT-SEED-0090', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020005', 'suresh.babu@example.com', 'Visit #6 service for Rockrider ST 530',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-21T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 739, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b068e650-7ce3-5912-acf7-10aa386ae474', '872be88a-d62a-5edb-be4c-d0f3ab9363d7', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '15f7a812-bcde-5682-a017-b5ccb068181d', '872be88a-d62a-5edb-be4c-d0f3ab9363d7', '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Square Taper Bottom Bracket 68x122.5', 690.00, 1, 0.00, 690.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b45a2615-2f00-5da7-b614-f9eb623361cc', '15f7a812-bcde-5682-a017-b5ccb068181d', '872be88a-d62a-5edb-be4c-d0f3ab9363d7', v_main_center, '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ce933099-f980-5b21-83dd-dd45890521cb', '872be88a-d62a-5edb-be4c-d0f3ab9363d7', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-21T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '16139a29-dec1-5986-9d35-fe3a4726fc70') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '16139a29-dec1-5986-9d35-fe3a4726fc70', 'TKT-SEED-0091', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020006', 'kavitha.b@example.com', 'Visit #1 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-10T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('1493e002-1eb3-5aec-ad9e-ae16cfe53af8', '16139a29-dec1-5986-9d35-fe3a4726fc70', 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', 'Basic Tune-Up', 349.00, 1, 0.00, 349.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('6280f279-a596-5106-8aea-d8f07362dd0c', '16139a29-dec1-5986-9d35-fe3a4726fc70', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '5c14ad2a-af02-5301-bab5-c2447edea65f', '16139a29-dec1-5986-9d35-fe3a4726fc70', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 2750.00, 1, 0.00, 2750.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd07fa3ca-2f0c-5a52-9833-1298be826778', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'ConsumedInTicket', -1, 0,
        1650.0000, 1650.00, '16139a29-dec1-5986-9d35-fe3a4726fc70', '5c14ad2a-af02-5301-bab5-c2447edea65f', 'TKT-SEED-0091', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd07fa3ca-2f0c-5a52-9833-1298be826778' WHERE Id = '5c14ad2a-af02-5301-bab5-c2447edea65f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('eae26c4b-8c37-58cb-92f4-87825d9192f9', v_main_center, 'JE-WIP-TKT-SEED-0091-1', '2026-07-10'::date, 'TicketPartUsage', '886477f3-22e9-5e8e-86a9-faa91edd2f46', 'WIP TKT-SEED-0091 FF-PED-SPD', 1650.00, 1650.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('788dc40f-5129-517b-b086-cf6c4fe19631', 'eae26c4b-8c37-58cb-92f4-87825d9192f9', 1, v_acc_wip, 1650.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('232a13da-49e5-5436-9021-3c26629d9cf8', 'eae26c4b-8c37-58cb-92f4-87825d9192f9', 2, v_acc_inv, 0.00, 1650.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0a20f6a8-92c5-537d-b95f-c76ff5cb46e2', '5c14ad2a-af02-5301-bab5-c2447edea65f', '16139a29-dec1-5986-9d35-fe3a4726fc70', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '886477f3-22e9-5e8e-86a9-faa91edd2f46', '5c14ad2a-af02-5301-bab5-c2447edea65f', '16139a29-dec1-5986-9d35-fe3a4726fc70', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 1, 'd07fa3ca-2f0c-5a52-9833-1298be826778',
        1650.0000, 1650.00, 'Known', 'eae26c4b-8c37-58cb-92f4-87825d9192f9', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0091-0', 'hash-TKT-SEED-0091-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1a5ab3ea-755a-558e-bb04-86ccca9b910e', '16139a29-dec1-5986-9d35-fe3a4726fc70', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'b545ab21-ca16-5d70-84a6-522c3699c215', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'ConsumedInTicket', -1, 0,
        230.0000, 230.00, '16139a29-dec1-5986-9d35-fe3a4726fc70', '1a5ab3ea-755a-558e-bb04-86ccca9b910e', 'TKT-SEED-0091', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'b545ab21-ca16-5d70-84a6-522c3699c215' WHERE Id = '1a5ab3ea-755a-558e-bb04-86ccca9b910e';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8a86f322-8d41-5242-927d-e25aa2e6410c', v_main_center, 'JE-WIP-TKT-SEED-0091-2', '2026-07-10'::date, 'TicketPartUsage', '18ada33d-5766-576d-99eb-86356a356a2c', 'WIP TKT-SEED-0091 FF-LUB-WET', 230.00, 230.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a8737d86-2e7b-5e28-baca-39128507ca75', '8a86f322-8d41-5242-927d-e25aa2e6410c', 1, v_acc_wip, 230.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ede9e29-0f96-5dd8-8373-77f9d3092caa', '8a86f322-8d41-5242-927d-e25aa2e6410c', 2, v_acc_inv, 0.00, 230.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c9fd6884-6982-579f-89ff-11f17f7b292f', '1a5ab3ea-755a-558e-bb04-86ccca9b910e', '16139a29-dec1-5986-9d35-fe3a4726fc70', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '18ada33d-5766-576d-99eb-86356a356a2c', '1a5ab3ea-755a-558e-bb04-86ccca9b910e', '16139a29-dec1-5986-9d35-fe3a4726fc70', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 1, 'b545ab21-ca16-5d70-84a6-522c3699c215',
        230.0000, 230.00, 'Known', '8a86f322-8d41-5242-927d-e25aa2e6410c', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-10T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0091-1', 'hash-TKT-SEED-0091-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8baeff0e-24c3-5c4c-86c7-20b696414c57', '16139a29-dec1-5986-9d35-fe3a4726fc70', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-10T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4400.42,
        StartedAt = '2026-07-10T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-10T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-10T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '16139a29-dec1-5986-9d35-fe3a4726fc70' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '649c8e5c-87c7-504f-bebd-f7ee8c5ea158', '16139a29-dec1-5986-9d35-fe3a4726fc70', '77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 4400.42,
        'Visit #1 service for Rockrider Triban RC 120', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-10T13:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Rockrider', 'Triban RC 120', 'FF-SN-2024-0016', 'Prakash Rajan', 'Prakash Rajan', '2026-07-10T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e6ce7c9d-0e54-5288-9935-81051a000727') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e6ce7c9d-0e54-5288-9935-81051a000727', 'TKT-SEED-0092', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020006', 'kavitha.b@example.com', 'Visit #2 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-11T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f9a1f425-a4f5-553d-ad2e-8618de2229be', 'e6ce7c9d-0e54-5288-9935-81051a000727', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'cd166e65-fa94-59ff-b100-87b7299d2fc7', 'e6ce7c9d-0e54-5288-9935-81051a000727', '841811d0-cc80-57d7-9519-170f22a77438', '160mm 6-Bolt Stainless Brake Rotor', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'ba027794-e82c-5994-ad09-b71951e0ef78', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'ConsumedInTicket', -1, 0,
        480.0000, 480.00, 'e6ce7c9d-0e54-5288-9935-81051a000727', 'cd166e65-fa94-59ff-b100-87b7299d2fc7', 'TKT-SEED-0092', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'ba027794-e82c-5994-ad09-b71951e0ef78' WHERE Id = 'cd166e65-fa94-59ff-b100-87b7299d2fc7';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('da84dfe9-a521-51e6-870d-eb31750af573', v_main_center, 'JE-WIP-TKT-SEED-0092-1', '2026-08-11'::date, 'TicketPartUsage', '96fae40c-86b7-5701-8bcb-8768faad793e', 'WIP TKT-SEED-0092 FF-ROT-160', 480.00, 480.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ce0673f-3d2a-586f-8dd1-bd715f6735fc', 'da84dfe9-a521-51e6-870d-eb31750af573', 1, v_acc_wip, 480.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('778a1762-de39-58fb-899e-0cf2b0354678', 'da84dfe9-a521-51e6-870d-eb31750af573', 2, v_acc_inv, 0.00, 480.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('8c1c659e-a15c-593b-b7ce-d2a3a211d7e8', 'cd166e65-fa94-59ff-b100-87b7299d2fc7', 'e6ce7c9d-0e54-5288-9935-81051a000727', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '96fae40c-86b7-5701-8bcb-8768faad793e', 'cd166e65-fa94-59ff-b100-87b7299d2fc7', 'e6ce7c9d-0e54-5288-9935-81051a000727', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 1, 'ba027794-e82c-5994-ad09-b71951e0ef78',
        480.0000, 480.00, 'Known', 'da84dfe9-a521-51e6-870d-eb31750af573', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-11T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0092-0', 'hash-TKT-SEED-0092-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6681fcf4-aac3-5b2c-ad5e-4d7377026c5a', 'e6ce7c9d-0e54-5288-9935-81051a000727', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-11T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1599.82,
        StartedAt = '2026-08-11T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-11T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-11T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'e6ce7c9d-0e54-5288-9935-81051a000727' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'da5692a8-b73c-586e-8f69-17836f2f43f9', 'e6ce7c9d-0e54-5288-9935-81051a000727', '77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1599.82,
        'Visit #2 service for Rockrider Triban RC 120', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-11T14:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Rockrider', 'Triban RC 120', 'FF-SN-2024-0016', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-11T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0c960311-28af-5909-bd72-a944ede61652') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0c960311-28af-5909-bd72-a944ede61652', 'TKT-SEED-0093', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020006', 'kavitha.b@example.com', 'Visit #3 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-12T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('087ee5c6-4c1f-5af8-a360-befe0988937e', '0c960311-28af-5909-bd72-a944ede61652', '4a101f91-beee-5d84-9646-12b6d2fa398c', 'Mechanical Brake Adjustment', 220.00, 1, 0.00, 220.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a4fcfdbb-5470-5ef6-8e9b-793641e58d78', '0c960311-28af-5909-bd72-a944ede61652', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3e7bba79-aa37-539a-a60e-ca58f0739440', '0c960311-28af-5909-bd72-a944ede61652', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-12T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 553.42,
        StartedAt = '2026-09-12T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-12T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-12T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '0c960311-28af-5909-bd72-a944ede61652' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ccb12f98-b7ae-599a-8efa-73f22b1a2382', '0c960311-28af-5909-bd72-a944ede61652', '77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 553.42,
        'Visit #3 service for Rockrider Triban RC 120', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-12T15:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Rockrider', 'Triban RC 120', 'FF-SN-2024-0016', 'Senthil Kumar', 'Senthil Kumar', '2026-09-12T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '373768bb-064b-5070-b4fa-4b9a5a19204c') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '373768bb-064b-5070-b4fa-4b9a5a19204c', 'TKT-SEED-0094', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020006', 'kavitha.b@example.com', 'Visit #4 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-14T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a99dc1bd-837f-5579-b04e-924dd02167e5', '373768bb-064b-5070-b4fa-4b9a5a19204c', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'eb3d22e9-da4b-525a-9dc8-462336754c7f', '373768bb-064b-5070-b4fa-4b9a5a19204c', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 1690.00, 1, 0.00, 1690.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e20f66e5-7fad-5a87-bfa8-ea5deb5de74c', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'ConsumedInTicket', -1, 0,
        980.0000, 980.00, '373768bb-064b-5070-b4fa-4b9a5a19204c', 'eb3d22e9-da4b-525a-9dc8-462336754c7f', 'TKT-SEED-0094', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'e20f66e5-7fad-5a87-bfa8-ea5deb5de74c' WHERE Id = 'eb3d22e9-da4b-525a-9dc8-462336754c7f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('84f4c8b0-c5bb-5959-a64e-ffea570235e1', v_main_center, 'JE-WIP-TKT-SEED-0094-1', '2026-10-14'::date, 'TicketPartUsage', '3803934d-183d-5a98-b95a-293c76125f54', 'WIP TKT-SEED-0094 FF-SLT-1L', 980.00, 980.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5172c90f-b63e-54e3-83ba-a1a3952f9b1e', '84f4c8b0-c5bb-5959-a64e-ffea570235e1', 1, v_acc_wip, 980.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d692603f-5016-5574-95b1-58374fdabdd2', '84f4c8b0-c5bb-5959-a64e-ffea570235e1', 2, v_acc_inv, 0.00, 980.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b5d3736f-24af-552d-b2a4-8e37678046ec', 'eb3d22e9-da4b-525a-9dc8-462336754c7f', '373768bb-064b-5070-b4fa-4b9a5a19204c', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '3803934d-183d-5a98-b95a-293c76125f54', 'eb3d22e9-da4b-525a-9dc8-462336754c7f', '373768bb-064b-5070-b4fa-4b9a5a19204c', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 1, 'e20f66e5-7fad-5a87-bfa8-ea5deb5de74c',
        980.0000, 980.00, 'Known', '84f4c8b0-c5bb-5959-a64e-ffea570235e1', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0094-0', 'hash-TKT-SEED-0094-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'f941d3af-cfb6-5143-a436-c5b262c4a78f', '373768bb-064b-5070-b4fa-4b9a5a19204c', 'a5ae0317-bd66-5fda-9789-ed92f18cff17', '8-Speed Cassette 11-32T', 1150.00, 1, 0.00, 1150.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '6f857973-8374-568f-a3ca-c5c099e069ee', v_main_center, 'a5ae0317-bd66-5fda-9789-ed92f18cff17', 'ConsumedInTicket', -1, 0,
        707.2000, 707.20, '373768bb-064b-5070-b4fa-4b9a5a19204c', 'f941d3af-cfb6-5143-a436-c5b262c4a78f', 'TKT-SEED-0094', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '6f857973-8374-568f-a3ca-c5c099e069ee' WHERE Id = 'f941d3af-cfb6-5143-a436-c5b262c4a78f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('783a2bf9-29b6-5c1b-bbe7-f69455264298', v_main_center, 'JE-WIP-TKT-SEED-0094-2', '2026-10-14'::date, 'TicketPartUsage', '1ec74265-5e42-53f6-a684-4a6b0ab3f4e8', 'WIP TKT-SEED-0094 FF-CAS-8S', 707.20, 707.20, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('26b19a72-69af-50cb-a278-2d3f8d5f0d8e', '783a2bf9-29b6-5c1b-bbe7-f69455264298', 1, v_acc_wip, 707.20, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e768f004-77a9-58e4-a518-58c1e862acea', '783a2bf9-29b6-5c1b-bbe7-f69455264298', 2, v_acc_inv, 0.00, 707.20, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('96a0b2f2-462f-5240-97d5-1bd1571d9ef5', 'f941d3af-cfb6-5143-a436-c5b262c4a78f', '373768bb-064b-5070-b4fa-4b9a5a19204c', v_main_center, 'a5ae0317-bd66-5fda-9789-ed92f18cff17', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '1ec74265-5e42-53f6-a684-4a6b0ab3f4e8', 'f941d3af-cfb6-5143-a436-c5b262c4a78f', '373768bb-064b-5070-b4fa-4b9a5a19204c', v_main_center, 'a5ae0317-bd66-5fda-9789-ed92f18cff17', 1, '6f857973-8374-568f-a3ca-c5c099e069ee',
        707.2000, 707.20, 'Known', '783a2bf9-29b6-5c1b-bbe7-f69455264298', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0094-1', 'hash-TKT-SEED-0094-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('e7678cf2-4460-5bd5-887f-fea8d72a5231', '373768bb-064b-5070-b4fa-4b9a5a19204c', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-14T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3494.60,
        StartedAt = '2026-10-14T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-14T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-14T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '373768bb-064b-5070-b4fa-4b9a5a19204c' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '298d1974-f0b4-593a-a3ac-984bc76ec50d', '373768bb-064b-5070-b4fa-4b9a5a19204c', '77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 3494.60,
        'Visit #4 service for Rockrider Triban RC 120', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-14T16:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Rockrider', 'Triban RC 120', 'FF-SN-2024-0016', 'Murugan Selvam', 'Murugan Selvam', '2026-10-14T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4072f1c2-78a7-56bd-848e-e131f342ed25') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4072f1c2-78a7-56bd-848e-e131f342ed25', 'TKT-SEED-0095', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_hold, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020006', 'kavitha.b@example.com', 'Visit #5 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-15T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('22272f0b-1a42-5c44-aaf4-db4697d408ca', '4072f1c2-78a7-56bd-848e-e131f342ed25', '717421fa-dfc8-555e-ac75-4c56d29bf83b', 'Brake Rotor Truing & Alignment', 250.00, 1, 0.00, 250.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('74557eaf-c41c-5e51-bd73-55aab4c06c63', '4072f1c2-78a7-56bd-848e-e131f342ed25', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1b3bdd8c-fdc8-5004-9840-a4d4ca77c771', '4072f1c2-78a7-56bd-848e-e131f342ed25', '61eb4d2c-0755-524a-9879-a43690432645', '8-Speed Bicycle Chain (KMC Z8)', 590.00, 1, 0.00, 590.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('dd7e6d56-f1e1-5e44-8348-d7e09c13759a', '1b3bdd8c-fdc8-5004-9840-a4d4ca77c771', '4072f1c2-78a7-56bd-848e-e131f342ed25', v_main_center, '61eb4d2c-0755-524a-9879-a43690432645', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('2308379b-e331-5357-a07c-83f43b2cb2f8', '4072f1c2-78a7-56bd-848e-e131f342ed25', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-15T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'd6324627-50bb-50ce-bbbf-6066eac1641f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'd6324627-50bb-50ce-bbbf-6066eac1641f', 'TKT-SEED-0096', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020006', 'kavitha.b@example.com', 'Visit #6 service for Rockrider Triban RC 120',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-17T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 740, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('813f92ce-52b8-5858-8730-c9c1695ae3c4', 'd6324627-50bb-50ce-bbbf-6066eac1641f', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '8c2fdcde-21f8-58f5-b9da-5655d1f802b1', 'd6324627-50bb-50ce-bbbf-6066eac1641f', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 1490.00, 1, 0.00, 1490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8b2ade87-34be-56f1-b5cd-57390278655f', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'ConsumedInTicket', -1, 0,
        925.6000, 925.60, 'd6324627-50bb-50ce-bbbf-6066eac1641f', '8c2fdcde-21f8-58f5-b9da-5655d1f802b1', 'TKT-SEED-0096', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '8b2ade87-34be-56f1-b5cd-57390278655f' WHERE Id = '8c2fdcde-21f8-58f5-b9da-5655d1f802b1';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e2dc874a-7526-53c0-99fa-e8ef1c6f14f0', v_main_center, 'JE-WIP-TKT-SEED-0096-1', '2026-12-17'::date, 'TicketPartUsage', '89b9bfa5-e625-503f-a359-e004330ee362', 'WIP TKT-SEED-0096 FF-CAS-9S', 925.60, 925.60, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b0a6912f-612d-5c9c-acb7-35b9d03fbe44', 'e2dc874a-7526-53c0-99fa-e8ef1c6f14f0', 1, v_acc_wip, 925.60, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6210a87c-9b89-5a9a-99f7-ef39113258cb', 'e2dc874a-7526-53c0-99fa-e8ef1c6f14f0', 2, v_acc_inv, 0.00, 925.60, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('2b722fe6-d86e-5ad3-950b-69dc5d5422fa', '8c2fdcde-21f8-58f5-b9da-5655d1f802b1', 'd6324627-50bb-50ce-bbbf-6066eac1641f', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '89b9bfa5-e625-503f-a359-e004330ee362', '8c2fdcde-21f8-58f5-b9da-5655d1f802b1', 'd6324627-50bb-50ce-bbbf-6066eac1641f', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 1, '8b2ade87-34be-56f1-b5cd-57390278655f',
        925.6000, 925.60, 'Known', 'e2dc874a-7526-53c0-99fa-e8ef1c6f14f0', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-17T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0096-0', 'hash-TKT-SEED-0096-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('e6463be2-d3fb-5ee7-8eb3-69718457df15', 'd6324627-50bb-50ce-bbbf-6066eac1641f', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-17T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1999.20,
        StartedAt = '2026-12-17T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-17T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-17T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'd6324627-50bb-50ce-bbbf-6066eac1641f' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '39f569c4-4cc6-528f-9737-eb3c0ab0a23a', 'd6324627-50bb-50ce-bbbf-6066eac1641f', '77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1999.20,
        'Visit #6 service for Rockrider Triban RC 120', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-17T18:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Rockrider', 'Triban RC 120', 'FF-SN-2024-0016', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-17T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'd826e464-60be-52ad-b094-38a1eafdb4c7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'd826e464-60be-52ad-b094-38a1eafdb4c7', 'TKT-SEED-0097', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020006', 'kavitha.b@example.com', 'Visit #1 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-11T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b1ac9e2d-6e30-5c6c-9b98-9055de7a2b66', 'd826e464-60be-52ad-b094-38a1eafdb4c7', '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', 'Gear Tuning & Derailleur Indexing', 299.00, 1, 0.00, 299.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('975af9bf-323c-5dbe-9072-e24ec73769ea', 'd826e464-60be-52ad-b094-38a1eafdb4c7', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('eb8f6770-c4eb-5668-8c39-842dae524658', 'd826e464-60be-52ad-b094-38a1eafdb4c7', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-11T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 824.82,
        StartedAt = '2026-07-11T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-11T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-11T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'd826e464-60be-52ad-b094-38a1eafdb4c7' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '62e13ba1-8fba-5b64-abf9-c367fe463043', 'd826e464-60be-52ad-b094-38a1eafdb4c7', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 824.82,
        'Visit #1 service for Cannondale Trail 6', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-11T13:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Cannondale', 'Trail 6', 'FF-SN-2025-0017', 'Senthil Kumar', 'Senthil Kumar', '2026-07-11T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '035b57ca-1be7-57fd-9877-345b2cdb6c63') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '035b57ca-1be7-57fd-9877-345b2cdb6c63', 'TKT-SEED-0098', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020006', 'kavitha.b@example.com', 'Visit #2 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-12T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('2019b18e-0ada-5a49-b61a-2bc90eb745b2', '035b57ca-1be7-57fd-9877-345b2cdb6c63', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db', '035b57ca-1be7-57fd-9877-345b2cdb6c63', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 110.00, 1, 0.00, 110.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '716a2013-e722-560e-bcda-9bbd729630e2', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'ConsumedInTicket', -1, 0,
        48.1500, 48.15, '035b57ca-1be7-57fd-9877-345b2cdb6c63', 'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db', 'TKT-SEED-0098', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '716a2013-e722-560e-bcda-9bbd729630e2' WHERE Id = 'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('126cc400-5239-5892-9dfd-497946037832', v_main_center, 'JE-WIP-TKT-SEED-0098-1', '2026-08-12'::date, 'TicketPartUsage', 'e3a1ba02-42b6-5ad6-9eed-7c4d5a0ec2a1', 'WIP TKT-SEED-0098 FF-CBL-BRK', 48.15, 48.15, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f97e36f-d393-5e34-8eb1-04e50062c68a', '126cc400-5239-5892-9dfd-497946037832', 1, v_acc_wip, 48.15, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cc9e46d5-026a-521a-9acc-d872df6bc98b', '126cc400-5239-5892-9dfd-497946037832', 2, v_acc_inv, 0.00, 48.15, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c4417a73-c4c9-5bca-a1fe-ea5d5fae4ddc', 'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db', '035b57ca-1be7-57fd-9877-345b2cdb6c63', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'e3a1ba02-42b6-5ad6-9eed-7c4d5a0ec2a1', 'd0750b3e-ce6b-5cb3-b6d3-2493eacac2db', '035b57ca-1be7-57fd-9877-345b2cdb6c63', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 1, '716a2013-e722-560e-bcda-9bbd729630e2',
        48.1500, 48.15, 'Known', '126cc400-5239-5892-9dfd-497946037832', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-12T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0098-0', 'hash-TKT-SEED-0098-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3c2ac33b-e784-5b9e-be5a-3b2ddc3d0830', '035b57ca-1be7-57fd-9877-345b2cdb6c63', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-12T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 493.10,
        StartedAt = '2026-08-12T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-12T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-12T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '035b57ca-1be7-57fd-9877-345b2cdb6c63' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'dfaec98b-7b91-5022-8a7a-e1d75580bd4f', '035b57ca-1be7-57fd-9877-345b2cdb6c63', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 493.10,
        'Visit #2 service for Cannondale Trail 6', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-12T14:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Cannondale', 'Trail 6', 'FF-SN-2025-0017', 'Murugan Selvam', 'Murugan Selvam', '2026-08-12T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '67962172-b18b-5377-acd2-59a89c37f542') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '67962172-b18b-5377-acd2-59a89c37f542', 'TKT-SEED-0099', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020006', 'kavitha.b@example.com', 'Visit #3 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-13T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('95b5d3f9-3663-509c-8fa2-cc4a853a5e82', '67962172-b18b-5377-acd2-59a89c37f542', 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', 'Gear Cable & Housing Replacement', 300.00, 1, 0.00, 300.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('82a54450-c61d-5674-ba06-d4bcf83c720c', '67962172-b18b-5377-acd2-59a89c37f542', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '3d329118-e56e-5482-b4a2-115efc42bb62', '67962172-b18b-5377-acd2-59a89c37f542', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '0149b079-d115-589e-862c-947cde646bf0', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, '67962172-b18b-5377-acd2-59a89c37f542', '3d329118-e56e-5482-b4a2-115efc42bb62', 'TKT-SEED-0099', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '0149b079-d115-589e-862c-947cde646bf0' WHERE Id = '3d329118-e56e-5482-b4a2-115efc42bb62';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('aa1f92dc-1ae8-55c4-994e-5d79d056db6f', v_main_center, 'JE-WIP-TKT-SEED-0099-1', '2026-09-13'::date, 'TicketPartUsage', '99b9b05f-c4b4-5857-9474-09175474a1ff', 'WIP TKT-SEED-0099 FF-HSG-GER', 131.14, 131.14, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('661cd3bd-54ba-590a-b848-48e1a0419ba9', 'aa1f92dc-1ae8-55c4-994e-5d79d056db6f', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('df2cf5ec-fde2-5950-834f-371e02921a70', 'aa1f92dc-1ae8-55c4-994e-5d79d056db6f', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('ab5d5bfe-182d-54b8-81ea-d7a13e6a23fa', '3d329118-e56e-5482-b4a2-115efc42bb62', '67962172-b18b-5377-acd2-59a89c37f542', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '99b9b05f-c4b4-5857-9474-09175474a1ff', '3d329118-e56e-5482-b4a2-115efc42bb62', '67962172-b18b-5377-acd2-59a89c37f542', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, '0149b079-d115-589e-862c-947cde646bf0',
        131.1360, 131.14, 'Known', 'aa1f92dc-1ae8-55c4-994e-5d79d056db6f', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-13T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0099-0', 'hash-TKT-SEED-0099-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('07b98a66-b997-593c-9fac-6224bab6d2c6', '67962172-b18b-5377-acd2-59a89c37f542', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-13T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1165.00,
        StartedAt = '2026-09-13T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-13T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-13T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '67962172-b18b-5377-acd2-59a89c37f542' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '07d24a55-c957-5403-8c76-1be90d2ac0d4', '67962172-b18b-5377-acd2-59a89c37f542', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1165.00,
        'Visit #3 service for Cannondale Trail 6', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-13T15:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Cannondale', 'Trail 6', 'FF-SN-2025-0017', 'Prakash Rajan', 'Prakash Rajan', '2026-09-13T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'c8f3633c-4444-51a6-b7ed-7789b4978d33') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'c8f3633c-4444-51a6-b7ed-7789b4978d33', 'TKT-SEED-0100', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_hold, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020006', 'kavitha.b@example.com', 'Visit #4 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-15T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('23ffee29-78c3-5191-8f3f-ec79dc75c102', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ffc1dc88-05ec-597f-82cf-1442b40103e8', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 320.00, 1, 0.00, 320.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('bccbae48-028a-52da-b6cb-d6fb4e59590f', 'ffc1dc88-05ec-597f-82cf-1442b40103e8', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Reserved', 1, 3, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '587e740b-697f-5502-aa70-f242f78e13e8', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', '746e1203-0c32-55f8-9582-5e3b9820f8b1', '9-Speed Rear Derailleur (Alivio)', 2250.00, 1, 0.00, 2250.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('13a3b831-f6d7-5830-8a9e-58b70b94f5ca', '587e740b-697f-5502-aa70-f242f78e13e8', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', v_main_center, '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('cdc070bc-678c-54e6-934b-19da1e8bc944', 'c8f3633c-4444-51a6-b7ed-7789b4978d33', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-15T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', 'TKT-SEED-0101', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020006', 'kavitha.b@example.com', 'Visit #5 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-16T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3700735c-3b5c-5310-a011-8832dffab8d3', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', 'bc551533-9f67-53a6-9172-b1132be93062', 'Chain & Cassette Replacement', 350.00, 1, 0.00, 350.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('35a6a358-25e0-5088-a04d-434e89d0a75f', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('40736986-6cd4-574a-984a-0eb1facdf28a', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-16T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 883.82,
        StartedAt = '2026-11-16T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-16T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-16T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f9509a3c-c407-584a-9650-351a485d9ab1', 'fff0d2f3-ff0c-5b35-9e5c-f077abc9fd25', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 883.82,
        'Visit #5 service for Cannondale Trail 6', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-16T17:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Cannondale', 'Trail 6', 'FF-SN-2025-0017', 'Senthil Kumar', 'Senthil Kumar', '2026-11-16T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', 'TKT-SEED-0102', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020006', 'kavitha.b@example.com', 'Visit #6 service for Cannondale Trail 6',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-18T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 741, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('aae13795-bcef-5db2-a446-858a9bafed83', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '4c182b9e-112a-546b-ae1e-b8b97162ba94', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '21d0c983-f57a-5497-a394-6fe0865bcbee', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', '4c182b9e-112a-546b-ae1e-b8b97162ba94', 'TKT-SEED-0102', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '21d0c983-f57a-5497-a394-6fe0865bcbee' WHERE Id = '4c182b9e-112a-546b-ae1e-b8b97162ba94';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('e8b72799-70f6-5377-8142-bfd147476621', v_main_center, 'JE-WIP-TKT-SEED-0102-1', '2026-12-18'::date, 'TicketPartUsage', '192cf376-32f0-5539-a64e-b3e2eb28711f', 'WIP TKT-SEED-0102 FF-DER-R10', 2178.75, 2178.75, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d629b015-c04f-574c-8229-5c008ff485c6', 'e8b72799-70f6-5377-8142-bfd147476621', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d45be0c1-42db-521c-b041-b446f8cc9527', 'e8b72799-70f6-5377-8142-bfd147476621', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('a3538a92-0803-542f-8e39-8d3bda9972c4', '4c182b9e-112a-546b-ae1e-b8b97162ba94', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '192cf376-32f0-5539-a64e-b3e2eb28711f', '4c182b9e-112a-546b-ae1e-b8b97162ba94', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, '21d0c983-f57a-5497-a394-6fe0865bcbee',
        2178.7500, 2178.75, 'Known', 'e8b72799-70f6-5377-8142-bfd147476621', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-18T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0102-0', 'hash-TKT-SEED-0102-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('390c2a1b-2056-5234-a88e-8d48cc284da1', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-18T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4336.00,
        StartedAt = '2026-12-18T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-18T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-18T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '371f2134-6450-5cc6-b897-3498e1497dc9', 'd4c46bfe-51d4-5acd-bddb-59ab2ba9772d', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 4336.00,
        'Visit #6 service for Cannondale Trail 6', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-18T18:15:00+05:30'::timestamptz,
        'Kavitha Balasubramanian', '+919000020006', 'Cannondale', 'Trail 6', 'FF-SN-2025-0017', 'Murugan Selvam', 'Murugan Selvam', '2026-12-18T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '29e64983-8fee-5450-980a-25474cc7440d') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '29e64983-8fee-5450-980a-25474cc7440d', 'TKT-SEED-0103', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020007', 'nithin.r@example.com', 'Visit #1 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-12T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('36ddd627-f450-5be8-95ab-6dfdaa023285', '29e64983-8fee-5450-980a-25474cc7440d', '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', 'Spoke Replacement & Re-Tension', 350.00, 1, 0.00, 350.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('94f12427-0fb5-5ea1-96f1-a82b6cce1c5d', '29e64983-8fee-5450-980a-25474cc7440d', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7e0e54b6-0210-5d45-87da-076932937c42', '29e64983-8fee-5450-980a-25474cc7440d', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 520.00, 1, 0.00, 520.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '2fea761e-e1f0-50b6-a70a-a437b28a6fcf', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'ConsumedInTicket', -1, 0,
        280.0000, 280.00, '29e64983-8fee-5450-980a-25474cc7440d', '7e0e54b6-0210-5d45-87da-076932937c42', 'TKT-SEED-0103', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '2fea761e-e1f0-50b6-a70a-a437b28a6fcf' WHERE Id = '7e0e54b6-0210-5d45-87da-076932937c42';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('85a50a0e-dd3c-5586-8311-5a5f6255e9ce', v_main_center, 'JE-WIP-TKT-SEED-0103-1', '2026-07-12'::date, 'TicketPartUsage', '16633970-a56d-5294-95c8-868e20755219', 'WIP TKT-SEED-0103 FF-BRG-HED', 280.00, 280.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f2c2b782-ad98-5814-bb61-a05c8483e523', '85a50a0e-dd3c-5586-8311-5a5f6255e9ce', 1, v_acc_wip, 280.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('116a28be-ff4c-582a-8aa7-1adeeb21e1b0', '85a50a0e-dd3c-5586-8311-5a5f6255e9ce', 2, v_acc_inv, 0.00, 280.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e419f11a-7369-508a-956b-9815da0277b9', '7e0e54b6-0210-5d45-87da-076932937c42', '29e64983-8fee-5450-980a-25474cc7440d', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '16633970-a56d-5294-95c8-868e20755219', '7e0e54b6-0210-5d45-87da-076932937c42', '29e64983-8fee-5450-980a-25474cc7440d', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 1, '2fea761e-e1f0-50b6-a70a-a437b28a6fcf',
        280.0000, 280.00, 'Known', '85a50a0e-dd3c-5586-8311-5a5f6255e9ce', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0103-0', 'hash-TKT-SEED-0103-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '08d112bc-3a86-515f-bbb3-95a60641e843', '29e64983-8fee-5450-980a-25474cc7440d', 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Lock-On MTB Handlebar Grips', 490.00, 1, 0.00, 490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '8fd8ef87-5d8a-5453-a2cd-896c482657b1', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'ConsumedInTicket', -1, 0,
        240.0000, 240.00, '29e64983-8fee-5450-980a-25474cc7440d', '08d112bc-3a86-515f-bbb3-95a60641e843', 'TKT-SEED-0103', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '8fd8ef87-5d8a-5453-a2cd-896c482657b1' WHERE Id = '08d112bc-3a86-515f-bbb3-95a60641e843';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9837f03f-1215-5939-842b-e286b2b1c5f8', v_main_center, 'JE-WIP-TKT-SEED-0103-2', '2026-07-12'::date, 'TicketPartUsage', '1a39fa62-ace9-528a-aff7-95b5db760961', 'WIP TKT-SEED-0103 FF-GRP-LCK', 240.00, 240.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6fc5f5c-c01a-531b-9a08-596736ebdc84', '9837f03f-1215-5939-842b-e286b2b1c5f8', 1, v_acc_wip, 240.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5cada7b7-54ca-571f-9e6c-978d0df2bd14', '9837f03f-1215-5939-842b-e286b2b1c5f8', 2, v_acc_inv, 0.00, 240.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('625c9a24-35ba-5788-8d11-5963ee0f0244', '08d112bc-3a86-515f-bbb3-95a60641e843', '29e64983-8fee-5450-980a-25474cc7440d', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '1a39fa62-ace9-528a-aff7-95b5db760961', '08d112bc-3a86-515f-bbb3-95a60641e843', '29e64983-8fee-5450-980a-25474cc7440d', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 1, '8fd8ef87-5d8a-5453-a2cd-896c482657b1',
        240.0000, 240.00, 'Known', '9837f03f-1215-5939-842b-e286b2b1c5f8', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-12T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0103-1', 'hash-TKT-SEED-0103-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3d443d82-7b6b-5a8f-82d3-863d4332e52c', '29e64983-8fee-5450-980a-25474cc7440d', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-12T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1870.40,
        StartedAt = '2026-07-12T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-12T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-12T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '29e64983-8fee-5450-980a-25474cc7440d' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f76fa281-a503-5847-917a-2a05f40fe710', '29e64983-8fee-5450-980a-25474cc7440d', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1870.40,
        'Visit #1 service for Cannondale Topstone 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-12T13:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Cannondale', 'Topstone 4', 'FF-SN-2026-0018', 'Prakash Rajan', 'Prakash Rajan', '2026-07-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '158bb80c-3b15-56e0-afb4-9aa9c7110a15') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '158bb80c-3b15-56e0-afb4-9aa9c7110a15', 'TKT-SEED-0104', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020007', 'nithin.r@example.com', 'Visit #2 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-13T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('04b1dff3-885f-591a-b5dd-41986b1d04ed', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Alloy Platform Flat Pedals (Pair)', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '30f92330-2bb4-5f33-abb3-2aab82a42ae1', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'ConsumedInTicket', -1, 0,
        460.0000, 460.00, '158bb80c-3b15-56e0-afb4-9aa9c7110a15', 'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785', 'TKT-SEED-0104', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '30f92330-2bb4-5f33-abb3-2aab82a42ae1' WHERE Id = 'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('44a6f0f0-b816-566a-9f25-d361fcb6f494', v_main_center, 'JE-WIP-TKT-SEED-0104-1', '2026-08-13'::date, 'TicketPartUsage', '0c70d630-8274-5377-9e05-70de7ce76023', 'WIP TKT-SEED-0104 FF-PED-ALY', 460.00, 460.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('21daae5e-14fe-57dc-9ef1-30a28e481f4c', '44a6f0f0-b816-566a-9f25-d361fcb6f494', 1, v_acc_wip, 460.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c01caa74-b1cb-5163-9021-b3ba76b8a719', '44a6f0f0-b816-566a-9f25-d361fcb6f494', 2, v_acc_inv, 0.00, 460.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('da40032d-eed7-550a-bdff-776a8919274f', 'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '0c70d630-8274-5377-9e05-70de7ce76023', 'cd3bd04e-6a8b-5b2b-a0bd-c8f562a22785', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 1, '30f92330-2bb4-5f33-abb3-2aab82a42ae1',
        460.0000, 460.00, 'Known', '44a6f0f0-b816-566a-9f25-d361fcb6f494', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-13T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0104-0', 'hash-TKT-SEED-0104-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('61aac2c2-39d4-527f-b61b-8933dd034b3e', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-13T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1424.00,
        StartedAt = '2026-08-13T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-13T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-13T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '158bb80c-3b15-56e0-afb4-9aa9c7110a15' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'bdf6dd93-79db-5381-b527-4fb9b6eaa80c', '158bb80c-3b15-56e0-afb4-9aa9c7110a15', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1424.00,
        'Visit #2 service for Cannondale Topstone 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-13T14:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Cannondale', 'Topstone 4', 'FF-SN-2026-0018', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-13T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7', 'TKT-SEED-0105', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020007', 'nithin.r@example.com', 'Visit #3 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-14T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('271933e7-1104-5efe-8992-67a8aef8ce3a', '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7', '547dfee4-66a9-587a-9386-0f8439c1dfc6', 'Puncture Repair & Tube Replacement', 150.00, 1, 0.00, 150.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('1fa390bf-0caf-5c86-a681-98a43e1143c9', '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('b5315f97-1367-5a4d-bbb2-291043e8216a', '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-14T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-09-14T12:15:00+05:30'::timestamptz
    WHERE Id = '55c3f13d-e3b0-58fa-bbd3-87f4af46bec7';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4e448c26-dfc5-5356-ad8a-a5a141b6b119') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'TKT-SEED-0106', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020007', 'nithin.r@example.com', 'Visit #4 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-16T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('d547741c-23c7-51d8-8350-a2f4c5f43776', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd3b96edc-60de-58de-8dfc-16c8bba9b024', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd98318ff-f3a4-5bca-8144-8a52a68e8e5f', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'ConsumedInTicket', -1, 0,
        230.0000, 230.00, '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'd3b96edc-60de-58de-8dfc-16c8bba9b024', 'TKT-SEED-0106', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd98318ff-f3a4-5bca-8144-8a52a68e8e5f' WHERE Id = 'd3b96edc-60de-58de-8dfc-16c8bba9b024';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('51560bcb-7ec3-53b1-be5f-3723fa648eaf', v_main_center, 'JE-WIP-TKT-SEED-0106-1', '2026-10-16'::date, 'TicketPartUsage', '9e98dbff-208d-52f4-a58c-901598318cd5', 'WIP TKT-SEED-0106 FF-LUB-WET', 230.00, 230.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9f0559d8-3761-5f86-bf4a-7004cd203c00', '51560bcb-7ec3-53b1-be5f-3723fa648eaf', 1, v_acc_wip, 230.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a62cfa90-bc5b-585f-bb09-36a1c0849b04', '51560bcb-7ec3-53b1-be5f-3723fa648eaf', 2, v_acc_inv, 0.00, 230.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('ba0a095a-669f-5010-9683-c3c0a6552a36', 'd3b96edc-60de-58de-8dfc-16c8bba9b024', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '9e98dbff-208d-52f4-a58c-901598318cd5', 'd3b96edc-60de-58de-8dfc-16c8bba9b024', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 1, 'd98318ff-f3a4-5bca-8144-8a52a68e8e5f',
        230.0000, 230.00, 'Known', '51560bcb-7ec3-53b1-be5f-3723fa648eaf', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0106-0', 'hash-TKT-SEED-0106-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', '11-Speed Bicycle Chain (Shimano HG601)', 1650.00, 1, 0.00, 1650.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '3b923024-53ac-5b67-b373-9c1f35c8ee27', v_main_center, 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 'ConsumedInTicket', -1, 0,
        973.0000, 973.00, '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8', 'TKT-SEED-0106', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '3b923024-53ac-5b67-b373-9c1f35c8ee27' WHERE Id = 'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('07b39b1d-0f43-55ba-b5b1-6a23798764d3', v_main_center, 'JE-WIP-TKT-SEED-0106-2', '2026-10-16'::date, 'TicketPartUsage', 'ad09572c-8828-5176-8df2-6003fff27bec', 'WIP TKT-SEED-0106 FF-CHN-11S', 973.00, 973.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a76b56cf-e56f-5bb0-a9fa-e643edf50bff', '07b39b1d-0f43-55ba-b5b1-6a23798764d3', 1, v_acc_wip, 973.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('240ed30d-e05c-54f6-88bb-8df8956b5c63', '07b39b1d-0f43-55ba-b5b1-6a23798764d3', 2, v_acc_inv, 0.00, 973.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7e67d8ac-6a31-5d08-9f29-fba2a0e8c8e0', 'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', v_main_center, 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'ad09572c-8828-5176-8df2-6003fff27bec', 'a1c1d680-bfa7-551f-8715-dcad7c3f1fe8', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', v_main_center, 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 1, '3b923024-53ac-5b67-b373-9c1f35c8ee27',
        973.0000, 973.00, 'Known', '07b39b1d-0f43-55ba-b5b1-6a23798764d3', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0106-1', 'hash-TKT-SEED-0106-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ca336515-3145-50ae-9d45-1e4b4ba1f858', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-16T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2910.00,
        StartedAt = '2026-10-16T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-16T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-16T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '4e448c26-dfc5-5356-ad8a-a5a141b6b119' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '9907e2c1-ea9d-5db6-95ba-5570767bd4b5', '4e448c26-dfc5-5356-ad8a-a5a141b6b119', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 2910.00,
        'Visit #4 service for Cannondale Topstone 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-16T16:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Cannondale', 'Topstone 4', 'FF-SN-2026-0018', 'Murugan Selvam', 'Murugan Selvam', '2026-10-16T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '226bf7f0-3771-539a-99f3-c24780a753e0') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '226bf7f0-3771-539a-99f3-c24780a753e0', 'TKT-SEED-0107', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020007', 'nithin.r@example.com', 'Visit #5 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-17T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b8eb9a12-5745-5998-860a-085e2a5ae008', '226bf7f0-3771-539a-99f3-c24780a753e0', '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', 'Bottom Bracket Replacement', 550.00, 1, 0.00, 550.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('c5078c3e-a763-50a6-8ee0-56b23a974b78', '226bf7f0-3771-539a-99f3-c24780a753e0', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '0a0f04f9-07ac-5066-867c-bd78890d5841', '226bf7f0-3771-539a-99f3-c24780a753e0', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 620.00, 1, 0.00, 620.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4729f3cd-0100-5f01-89f3-8451e572adf2', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'ConsumedInTicket', -1, 0,
        340.0000, 340.00, '226bf7f0-3771-539a-99f3-c24780a753e0', '0a0f04f9-07ac-5066-867c-bd78890d5841', 'TKT-SEED-0107', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '4729f3cd-0100-5f01-89f3-8451e572adf2' WHERE Id = '0a0f04f9-07ac-5066-867c-bd78890d5841';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2d1b1d34-298f-5681-92ed-afb14d3d46c1', v_main_center, 'JE-WIP-TKT-SEED-0107-1', '2026-11-17'::date, 'TicketPartUsage', '15665598-6406-573d-a395-a472bfbe8f7e', 'WIP TKT-SEED-0107 FF-SLT-250', 340.00, 340.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ecbdc724-2cde-50b6-b212-0bdb84d24165', '2d1b1d34-298f-5681-92ed-afb14d3d46c1', 1, v_acc_wip, 340.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2dfd7e28-ff66-5b35-977a-54ea3f97b3bc', '2d1b1d34-298f-5681-92ed-afb14d3d46c1', 2, v_acc_inv, 0.00, 340.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('26bf3d5c-1df7-5dc0-9fc9-5c48bea675d7', '0a0f04f9-07ac-5066-867c-bd78890d5841', '226bf7f0-3771-539a-99f3-c24780a753e0', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '15665598-6406-573d-a395-a472bfbe8f7e', '0a0f04f9-07ac-5066-867c-bd78890d5841', '226bf7f0-3771-539a-99f3-c24780a753e0', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 1, '4729f3cd-0100-5f01-89f3-8451e572adf2',
        340.0000, 340.00, 'Known', '2d1b1d34-298f-5681-92ed-afb14d3d46c1', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-17T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0107-0', 'hash-TKT-SEED-0107-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('a6eb1695-6d84-55da-95ca-50fa73687c90', '226bf7f0-3771-539a-99f3-c24780a753e0', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-17T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2265.60,
        StartedAt = '2026-11-17T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-17T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-17T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '226bf7f0-3771-539a-99f3-c24780a753e0' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '1bbd7b27-2a3f-5196-9482-7984b68c13f8', '226bf7f0-3771-539a-99f3-c24780a753e0', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2265.60,
        'Visit #5 service for Cannondale Topstone 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-17T17:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Cannondale', 'Topstone 4', 'FF-SN-2026-0018', 'Prakash Rajan', 'Prakash Rajan', '2026-11-17T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', 'TKT-SEED-0108', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020007', 'nithin.r@example.com', 'Visit #6 service for Cannondale Topstone 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-19T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 742, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('97027e7f-f498-5986-80a0-430316035336', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '98fc77e1-e874-51da-8c5f-68c92cc593d4', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '46956113-149a-537b-a208-f9a4ff4d87ca', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'ConsumedInTicket', -1, 0,
        790.4000, 790.40, 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', '98fc77e1-e874-51da-8c5f-68c92cc593d4', 'TKT-SEED-0108', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '46956113-149a-537b-a208-f9a4ff4d87ca' WHERE Id = '98fc77e1-e874-51da-8c5f-68c92cc593d4';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3026bf77-6c1a-54a8-a00f-f08d49271504', v_main_center, 'JE-WIP-TKT-SEED-0108-1', '2026-12-19'::date, 'TicketPartUsage', '18e012bd-d691-559d-ac33-136a2c4b94d4', 'WIP TKT-SEED-0108 FF-CHN-10S', 790.40, 790.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('93fcf6cd-085e-596f-ba96-aa326c6f4f22', '3026bf77-6c1a-54a8-a00f-f08d49271504', 1, v_acc_wip, 790.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('44c542a8-698e-5d5c-bfa1-e78bdd0baa7f', '3026bf77-6c1a-54a8-a00f-f08d49271504', 2, v_acc_inv, 0.00, 790.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('29ed26fb-5058-506e-9b10-0aa7d3d1ae54', '98fc77e1-e874-51da-8c5f-68c92cc593d4', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '18e012bd-d691-559d-ac33-136a2c4b94d4', '98fc77e1-e874-51da-8c5f-68c92cc593d4', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 1, '46956113-149a-537b-a208-f9a4ff4d87ca',
        790.4000, 790.40, 'Known', '3026bf77-6c1a-54a8-a00f-f08d49271504', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-19T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0108-0', 'hash-TKT-SEED-0108-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('60c3c39f-5f66-502a-99ac-bcda0aabb610', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-19T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1870.82,
        StartedAt = '2026-12-19T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-19T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-19T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'df61166d-149d-56ff-86a0-6d269f9c616b', 'e8e04c7e-d8a5-53ad-9f74-70a1a78cc5df', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1870.82,
        'Visit #6 service for Cannondale Topstone 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-19T18:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Cannondale', 'Topstone 4', 'FF-SN-2026-0018', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-19T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '741144fa-7ba8-5f05-9344-5bfc701c60b9') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '741144fa-7ba8-5f05-9344-5bfc701c60b9', 'TKT-SEED-0109', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020007', 'nithin.r@example.com', 'Visit #1 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-13T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('637d04bd-3552-52ca-a6ca-bb102257fa03', '741144fa-7ba8-5f05-9344-5bfc701c60b9', 'b0dbe750-93c1-534c-9d09-abc9dcc33338', 'Front Suspension Lower Leg Service', 950.00, 1, 0.00, 950.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5db36d71-6dd1-5561-ad86-4cb96bbd6291', '741144fa-7ba8-5f05-9344-5bfc701c60b9', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('58f0c96c-1465-5e62-babc-7dc2fee94619', '741144fa-7ba8-5f05-9344-5bfc701c60b9', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-13T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1416.00,
        StartedAt = '2026-07-13T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-13T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-13T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '741144fa-7ba8-5f05-9344-5bfc701c60b9' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '1c97aff6-d11a-5241-bba4-bf2945581aaa', '741144fa-7ba8-5f05-9344-5bfc701c60b9', 'f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1416.00,
        'Visit #1 service for Specialized Rockhopper Comp', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-13T13:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Specialized', 'Rockhopper Comp', 'FF-SN-2024-0019', 'Senthil Kumar', 'Senthil Kumar', '2026-07-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '849b8e19-921e-5778-a8b2-743f45372066') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '849b8e19-921e-5778-a8b2-743f45372066', 'TKT-SEED-0110', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_hold, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020007', 'nithin.r@example.com', 'Visit #2 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-14T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e98a67a1-85d0-5921-a551-352485351d01', '849b8e19-921e-5778-a8b2-743f45372066', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '9828c793-9557-5637-aa8b-2b3602ebf36b', '849b8e19-921e-5778-a8b2-743f45372066', '324e4106-e37f-57d1-9efb-3ec3dc184e78', '11-Speed Cassette 11-42T', 3200.00, 1, 0.00, 3200.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0536ffc6-4648-591f-bfd5-8e942cd32fb5', '9828c793-9557-5637-aa8b-2b3602ebf36b', '849b8e19-921e-5778-a8b2-743f45372066', v_main_center, '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('28ba043f-df7a-5dec-a3ce-4e82e395c768', '849b8e19-921e-5778-a8b2-743f45372066', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-14T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'TKT-SEED-0111', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020007', 'nithin.r@example.com', 'Visit #3 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-15T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('7e66430f-c9cd-59e4-ba39-b0dfd0ae8e5e', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', '27a1cbb9-cf3d-5565-a19a-f75d7386e186', 'New Bicycle Assembly & Pre-Delivery', 899.00, 1, 0.00, 899.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('bd40a178-a14e-5727-af87-96e85208e08a', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '99ac3d06-25e4-56f9-a53b-df385050c3d2', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '84b8c9f1-d541-5cf7-aaad-0060b6938ea7', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'ConsumedInTicket', -1, 0,
        262.2720, 262.27, 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', '99ac3d06-25e4-56f9-a53b-df385050c3d2', 'TKT-SEED-0111', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '84b8c9f1-d541-5cf7-aaad-0060b6938ea7' WHERE Id = '99ac3d06-25e4-56f9-a53b-df385050c3d2';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8afc2971-2da3-5245-bd01-0aca69e52013', v_main_center, 'JE-WIP-TKT-SEED-0111-1', '2026-09-15'::date, 'TicketPartUsage', 'feea1254-9b34-5319-a067-b4b49a2f7b56', 'WIP TKT-SEED-0111 FF-PAD-ROAD', 262.27, 262.27, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c6d53e7f-e947-56e7-9527-9b5e0b49f52f', '8afc2971-2da3-5245-bd01-0aca69e52013', 1, v_acc_wip, 262.27, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('207bfe12-7b71-522e-b90e-b0c63d8e986d', '8afc2971-2da3-5245-bd01-0aca69e52013', 2, v_acc_inv, 0.00, 262.27, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('45d57f9d-7467-501b-88cf-d0839fb5d009', '99ac3d06-25e4-56f9-a53b-df385050c3d2', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'feea1254-9b34-5319-a067-b4b49a2f7b56', '99ac3d06-25e4-56f9-a53b-df385050c3d2', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 1, '84b8c9f1-d541-5cf7-aaad-0060b6938ea7',
        262.2720, 262.27, 'Known', '8afc2971-2da3-5245-bd01-0aca69e52013', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-15T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0111-0', 'hash-TKT-SEED-0111-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ea13a6e7-a668-5455-9f0c-db4f667d540c', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-15T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1917.64,
        StartedAt = '2026-09-15T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-15T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-15T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '87f6523b-93d3-57ba-8a00-54f05faff811', 'ca191e08-8030-5bb6-bba6-b4ef1bfef0cf', 'f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1917.64,
        'Visit #3 service for Specialized Rockhopper Comp', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-15T15:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Specialized', 'Rockhopper Comp', 'FF-SN-2024-0019', 'Prakash Rajan', 'Prakash Rajan', '2026-09-15T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', 'TKT-SEED-0112', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020007', 'nithin.r@example.com', 'Visit #4 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-17T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5655be7e-0d42-55f1-890d-fcfe1ea030b4', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'dbb39d3a-d891-5788-86c1-c75d0bea74b1', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Brake Outer Housing (2m Roll)', 180.00, 1, 0.00, 180.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a7978916-3cf0-5f35-b5ad-b2bf2565ab25', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'ConsumedInTicket', -1, 0,
        88.4000, 88.40, 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', 'dbb39d3a-d891-5788-86c1-c75d0bea74b1', 'TKT-SEED-0112', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'a7978916-3cf0-5f35-b5ad-b2bf2565ab25' WHERE Id = 'dbb39d3a-d891-5788-86c1-c75d0bea74b1';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('eeb29f0e-0197-5fb7-a380-c9c1c2d63c19', v_main_center, 'JE-WIP-TKT-SEED-0112-1', '2026-10-17'::date, 'TicketPartUsage', '5d5d730e-b649-5960-a336-223814d7495f', 'WIP TKT-SEED-0112 FF-HSG-BRK', 88.40, 88.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7a0b3c55-0b0d-5b1d-83bf-85a2afa6eada', 'eeb29f0e-0197-5fb7-a380-c9c1c2d63c19', 1, v_acc_wip, 88.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3cc8ee62-49eb-55ff-8937-c95d8ca472b8', 'eeb29f0e-0197-5fb7-a380-c9c1c2d63c19', 2, v_acc_inv, 0.00, 88.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('406f7f4c-1d28-5ac9-b381-107b72c9edaa', 'dbb39d3a-d891-5788-86c1-c75d0bea74b1', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '5d5d730e-b649-5960-a336-223814d7495f', 'dbb39d3a-d891-5788-86c1-c75d0bea74b1', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', v_main_center, '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 1, 'a7978916-3cf0-5f35-b5ad-b2bf2565ab25',
        88.4000, 88.40, 'Known', 'eeb29f0e-0197-5fb7-a380-c9c1c2d63c19', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0112-0', 'hash-TKT-SEED-0112-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 1950.00, 1, 0.00, 1950.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '625a06df-1096-5807-b4cf-d474a3313607', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'ConsumedInTicket', -1, 0,
        1120.7625, 1120.76, 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f', 'TKT-SEED-0112', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '625a06df-1096-5807-b4cf-d474a3313607' WHERE Id = '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ec464dc0-bb4b-587f-b05f-29fb9bc78918', v_main_center, 'JE-WIP-TKT-SEED-0112-2', '2026-10-17'::date, 'TicketPartUsage', '4d44acd1-e61b-5349-a8e3-d7a45badb7f1', 'WIP TKT-SEED-0112 FF-TYR-700', 1120.76, 1120.76, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2ae25ebb-dc68-55c6-ba6b-f7454e74a0cc', 'ec464dc0-bb4b-587f-b05f-29fb9bc78918', 1, v_acc_wip, 1120.76, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d6207cfd-932a-579a-9a6d-09d6d88f8f7c', 'ec464dc0-bb4b-587f-b05f-29fb9bc78918', 2, v_acc_inv, 0.00, 1120.76, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e4c5e163-fd0d-5e58-a851-976489ad78c6', '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '4d44acd1-e61b-5349-a8e3-d7a45badb7f1', '75e6ec33-4ffa-5ed5-b1a7-b9ef9e78778f', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 1, '625a06df-1096-5807-b4cf-d474a3313607',
        1120.7625, 1120.76, 'Known', 'ec464dc0-bb4b-587f-b05f-29fb9bc78918', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0112-1', 'hash-TKT-SEED-0112-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('8603714b-48cf-5dc5-ba13-9cc9eed162bc', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-17T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 5392.42,
        StartedAt = '2026-10-17T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-17T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-17T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b45da370-7156-5881-9ded-7bd0ef659857', 'b4f6b797-8ffb-563e-817d-528dbfc7bb4b', 'f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 5392.42,
        'Visit #4 service for Specialized Rockhopper Comp', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-17T16:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Specialized', 'Rockhopper Comp', 'FF-SN-2024-0019', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e552aa91-d0ec-5715-9c03-6c498829e9d4') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e552aa91-d0ec-5715-9c03-6c498829e9d4', 'TKT-SEED-0113', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020007', 'nithin.r@example.com', 'Visit #5 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-18T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('da7cbe29-96b9-5d21-a558-7f94b7f50da5', 'e552aa91-d0ec-5715-9c03-6c498829e9d4', '9939a502-7d3a-59ac-9201-29c13d2e58c7', 'Pre-Ride Safety Inspection', 199.00, 1, 0.00, 199.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8845f708-11ce-504f-ab72-612d62f4d3ee', 'e552aa91-d0ec-5715-9c03-6c498829e9d4', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('2c6ca156-4213-5b3c-aea9-daef07f34225', 'e552aa91-d0ec-5715-9c03-6c498829e9d4', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-18T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1177.64,
        StartedAt = '2026-11-18T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-18T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-18T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'e552aa91-d0ec-5715-9c03-6c498829e9d4' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '813faef6-bc32-5d72-ba0d-b73e434a33d0', 'e552aa91-d0ec-5715-9c03-6c498829e9d4', 'f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1177.64,
        'Visit #5 service for Specialized Rockhopper Comp', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-18T17:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Specialized', 'Rockhopper Comp', 'FF-SN-2024-0019', 'Senthil Kumar', 'Senthil Kumar', '2026-11-18T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '2c650172-df41-50c7-a63f-2f96c31f29e1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '2c650172-df41-50c7-a63f-2f96c31f29e1', 'TKT-SEED-0114', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020007', 'nithin.r@example.com', 'Visit #6 service for Specialized Rockhopper Comp',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-20T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 743, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('2f907351-8796-5d19-a7f3-95df7b16dd91', '2c650172-df41-50c7-a63f-2f96c31f29e1', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'c9ffaff5-03bf-507d-b3aa-8e0cb705602c', '2c650172-df41-50c7-a63f-2f96c31f29e1', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 2450.00, 1, 0.00, 2450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f7f1b74f-83e4-5d52-ad29-2a2474072054', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'ConsumedInTicket', -1, 0,
        1504.3750, 1504.38, '2c650172-df41-50c7-a63f-2f96c31f29e1', 'c9ffaff5-03bf-507d-b3aa-8e0cb705602c', 'TKT-SEED-0114', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'f7f1b74f-83e4-5d52-ad29-2a2474072054' WHERE Id = 'c9ffaff5-03bf-507d-b3aa-8e0cb705602c';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6b7a2b7e-608d-5ca9-be82-a3e4dafeb741', v_main_center, 'JE-WIP-TKT-SEED-0114-1', '2026-12-20'::date, 'TicketPartUsage', '168903e7-c0f8-59e6-8ac2-ec8a8c5f1962', 'WIP TKT-SEED-0114 FF-TYR-29', 1504.38, 1504.38, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d14df57a-5deb-5c31-ad3d-9172fbf74cee', '6b7a2b7e-608d-5ca9-be82-a3e4dafeb741', 1, v_acc_wip, 1504.38, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('03b87bf3-daa3-583b-8242-0927d886d521', '6b7a2b7e-608d-5ca9-be82-a3e4dafeb741', 2, v_acc_inv, 0.00, 1504.38, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c2feef72-af8c-5246-880f-14889abcd1a2', 'c9ffaff5-03bf-507d-b3aa-8e0cb705602c', '2c650172-df41-50c7-a63f-2f96c31f29e1', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '168903e7-c0f8-59e6-8ac2-ec8a8c5f1962', 'c9ffaff5-03bf-507d-b3aa-8e0cb705602c', '2c650172-df41-50c7-a63f-2f96c31f29e1', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 1, 'f7f1b74f-83e4-5d52-ad29-2a2474072054',
        1504.3750, 1504.38, 'Known', '6b7a2b7e-608d-5ca9-be82-a3e4dafeb741', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-20T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0114-0', 'hash-TKT-SEED-0114-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6ff39af7-c00b-5163-84bf-4544f12f3abb', '2c650172-df41-50c7-a63f-2f96c31f29e1', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-20T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3776.00,
        StartedAt = '2026-12-20T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-20T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-20T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '2c650172-df41-50c7-a63f-2f96c31f29e1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '86536446-6fc0-5e51-8dae-500b45b021d9', '2c650172-df41-50c7-a63f-2f96c31f29e1', 'f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 3776.00,
        'Visit #6 service for Specialized Rockhopper Comp', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-20T18:15:00+05:30'::timestamptz,
        'Nithin Rajagopal', '+919000020007', 'Specialized', 'Rockhopper Comp', 'FF-SN-2024-0019', 'Murugan Selvam', 'Murugan Selvam', '2026-12-20T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ca836443-76b7-53eb-9fde-7e81bd342d6f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ca836443-76b7-53eb-9fde-7e81bd342d6f', 'TKT-SEED-0115', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_hold, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020008', 'deepika.v@example.com', 'Visit #1 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-14T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9e9c04d4-7230-59df-ac45-47305d9d8374', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', '225df23e-e912-5068-a538-782805c95931', 'Pro Endurance Bike Fit', 1800.00, 1, 0.00, 1800.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('a67a9c71-6bd1-57c6-8751-966d797606cc', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7f8b0161-8153-5cc0-9d66-40cd10ed4ff8', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', '746e1203-0c32-55f8-9582-5e3b9820f8b1', '9-Speed Rear Derailleur (Alivio)', 2250.00, 1, 0.00, 2250.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('13ef261e-70e9-58dd-92cf-4baf5c476e6c', '7f8b0161-8153-5cc0-9d66-40cd10ed4ff8', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', v_main_center, '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'Reserved', 1, 3, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '462482ef-e32c-56cf-a3df-c75e3b0f74df', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Square Taper Bottom Bracket 68x122.5', 690.00, 1, 0.00, 690.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e66d5975-923a-5151-bbd9-77a6cfa78ae1', '462482ef-e32c-56cf-a3df-c75e3b0f74df', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', v_main_center, '3d9bff02-d106-52f0-9061-a19cce709ff0', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('75a1fcc1-6a97-51a7-861f-0320e28b4c37', 'ca836443-76b7-53eb-9fde-7e81bd342d6f', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-14T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '645d94c9-dc42-59b9-af23-08d7ee65b40b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'TKT-SEED-0116', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020008', 'deepika.v@example.com', 'Visit #2 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-15T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('7e6fc960-c2ea-541a-a0bf-4ca2c7bf3490', '645d94c9-dc42-59b9-af23-08d7ee65b40b', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'f7c554f5-5f8d-5c69-bf41-3f9234940094', '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Sealed Cartridge Hub Bearing 6000-2RS', 220.00, 1, 0.00, 220.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd90c1a7a-0d62-5265-9a1a-8f6c5bcef21f', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'ConsumedInTicket', -1, 0,
        95.0000, 95.00, '645d94c9-dc42-59b9-af23-08d7ee65b40b', 'f7c554f5-5f8d-5c69-bf41-3f9234940094', 'TKT-SEED-0116', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd90c1a7a-0d62-5265-9a1a-8f6c5bcef21f' WHERE Id = 'f7c554f5-5f8d-5c69-bf41-3f9234940094';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('51b8c0a1-e10a-5533-adcf-25f5c289a288', v_main_center, 'JE-WIP-TKT-SEED-0116-1', '2026-08-15'::date, 'TicketPartUsage', '40f616b9-9b37-5a0c-85f5-7a02e397adda', 'WIP TKT-SEED-0116 FF-BRG-HUB', 95.00, 95.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4c18a1bc-d060-5726-800d-468b4a0150a4', '51b8c0a1-e10a-5533-adcf-25f5c289a288', 1, v_acc_wip, 95.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5e990346-11ed-54ca-b8e6-19c0117351be', '51b8c0a1-e10a-5533-adcf-25f5c289a288', 2, v_acc_inv, 0.00, 95.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('9cdc437f-d6f2-5a08-b743-04f4d6af7bcd', 'f7c554f5-5f8d-5c69-bf41-3f9234940094', '645d94c9-dc42-59b9-af23-08d7ee65b40b', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '40f616b9-9b37-5a0c-85f5-7a02e397adda', 'f7c554f5-5f8d-5c69-bf41-3f9234940094', '645d94c9-dc42-59b9-af23-08d7ee65b40b', v_main_center, 'ac13cda2-ade5-5591-bac4-7e80c79e4252', 1, 'd90c1a7a-0d62-5265-9a1a-8f6c5bcef21f',
        95.0000, 95.00, 'Known', '51b8c0a1-e10a-5533-adcf-25f5c289a288', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-15T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0116-0', 'hash-TKT-SEED-0116-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('19fd73f5-4ca4-5ee0-b822-356f61bdc5e1', '645d94c9-dc42-59b9-af23-08d7ee65b40b', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-15T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 554.60,
        StartedAt = '2026-08-15T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-15T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-15T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '645d94c9-dc42-59b9-af23-08d7ee65b40b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '6e30d7b8-95fe-5fbf-9869-776c29885dac', '645d94c9-dc42-59b9-af23-08d7ee65b40b', '62a0991f-d1d9-5700-8691-c91f070c40b4', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 554.60,
        'Visit #2 service for Specialized Sirrus X 2.0', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-15T14:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Specialized', 'Sirrus X 2.0', 'FF-SN-2025-0020', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-15T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '393e988a-bb00-57ac-a7a0-0203eab04fa5') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '393e988a-bb00-57ac-a7a0-0203eab04fa5', 'TKT-SEED-0117', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020008', 'deepika.v@example.com', 'Visit #3 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-16T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('17a9bb01-68d3-5fb9-b2d9-4d2b5dbc3f7e', '393e988a-bb00-57ac-a7a0-0203eab04fa5', '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', 'Pedal & Cleat Servicing', 220.00, 1, 0.00, 220.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ffb2eeec-d3bf-5b39-adf0-ff2ba61cdc06', '393e988a-bb00-57ac-a7a0-0203eab04fa5', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('54f64cc7-0548-5ef6-ad25-46ad4135cfd3', '393e988a-bb00-57ac-a7a0-0203eab04fa5', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-16T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 472.00,
        StartedAt = '2026-09-16T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-16T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-16T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '393e988a-bb00-57ac-a7a0-0203eab04fa5' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f7d4ea6c-2803-57e8-9d11-2a5ee1f1b307', '393e988a-bb00-57ac-a7a0-0203eab04fa5', '62a0991f-d1d9-5700-8691-c91f070c40b4', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 472.00,
        'Visit #3 service for Specialized Sirrus X 2.0', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-16T15:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Specialized', 'Sirrus X 2.0', 'FF-SN-2025-0020', 'Senthil Kumar', 'Senthil Kumar', '2026-09-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', 'TKT-SEED-0118', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020008', 'deepika.v@example.com', 'Visit #4 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-18T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f8202dec-ad67-5969-bdac-7fc72304e788', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '622ca617-56c8-5030-a0d9-bdf88534a3fb', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Lock-On MTB Handlebar Grips', 490.00, 1, 0.00, 490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '4830fe8e-97f1-5351-9204-cee092dca31d', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'ConsumedInTicket', -1, 0,
        240.0000, 240.00, '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', '622ca617-56c8-5030-a0d9-bdf88534a3fb', 'TKT-SEED-0118', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '4830fe8e-97f1-5351-9204-cee092dca31d' WHERE Id = '622ca617-56c8-5030-a0d9-bdf88534a3fb';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('25030922-6243-511f-88dd-6c16360fa86e', v_main_center, 'JE-WIP-TKT-SEED-0118-1', '2026-10-18'::date, 'TicketPartUsage', '14d0ba72-2c5a-5410-ad5f-1c68e793c19f', 'WIP TKT-SEED-0118 FF-GRP-LCK', 240.00, 240.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e2848bce-474b-598b-8fb9-347a54272c6c', '25030922-6243-511f-88dd-6c16360fa86e', 1, v_acc_wip, 240.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cfa85f6-7f91-5667-9ed5-d126b78617dc', '25030922-6243-511f-88dd-6c16360fa86e', 2, v_acc_inv, 0.00, 240.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('58e67c43-e763-5e3d-a4d5-ceb3874c6cc1', '622ca617-56c8-5030-a0d9-bdf88534a3fb', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '14d0ba72-2c5a-5410-ad5f-1c68e793c19f', '622ca617-56c8-5030-a0d9-bdf88534a3fb', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', v_main_center, 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 1, '4830fe8e-97f1-5351-9204-cee092dca31d',
        240.0000, 240.00, 'Known', '25030922-6243-511f-88dd-6c16360fa86e', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0118-0', 'hash-TKT-SEED-0118-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', '40f6dc26-a83e-5119-8724-546e61894e95', 'Bio Drivetrain Degreaser 500ml', 499.00, 1, 0.00, 499.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bce0b535-bfc4-51a4-9bc4-03fbea7d0c06', v_main_center, '40f6dc26-a83e-5119-8724-546e61894e95', 'ConsumedInTicket', -1, 0,
        260.0000, 260.00, '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7', 'TKT-SEED-0118', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'bce0b535-bfc4-51a4-9bc4-03fbea7d0c06' WHERE Id = '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('daa2ab33-b028-5f1d-ba54-0ec00de53598', v_main_center, 'JE-WIP-TKT-SEED-0118-2', '2026-10-18'::date, 'TicketPartUsage', '14f98029-5f18-5e99-bdbb-9395b9298d20', 'WIP TKT-SEED-0118 FF-DEG-BIO', 260.00, 260.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6bd08953-0637-5b2f-a1b7-ca7abd3bc435', 'daa2ab33-b028-5f1d-ba54-0ec00de53598', 1, v_acc_wip, 260.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('99547fc4-5cef-5388-a9e9-27429006bf28', 'daa2ab33-b028-5f1d-ba54-0ec00de53598', 2, v_acc_inv, 0.00, 260.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('2b8ed4c3-5e62-5cb4-8bed-8e6cec4ef2d8', '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', v_main_center, '40f6dc26-a83e-5119-8724-546e61894e95', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '14f98029-5f18-5e99-bdbb-9395b9298d20', '16f05d0c-0da2-5c51-ac07-f693cc3a0ea7', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', v_main_center, '40f6dc26-a83e-5119-8724-546e61894e95', 1, 'bce0b535-bfc4-51a4-9bc4-03fbea7d0c06',
        260.0000, 260.00, 'Known', 'daa2ab33-b028-5f1d-ba54-0ec00de53598', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0118-1', 'hash-TKT-SEED-0118-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('4276fbde-141a-52d2-8c69-ca2eb3764e90', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-18T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1490.44,
        StartedAt = '2026-10-18T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-18T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-18T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f4a7f3b4-b444-5605-ba5e-e042988b250b', '08cf31ef-fb28-5830-a3e7-6ae1d4598c3f', '62a0991f-d1d9-5700-8691-c91f070c40b4', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 1490.44,
        'Visit #4 service for Specialized Sirrus X 2.0', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-18T16:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Specialized', 'Sirrus X 2.0', 'FF-SN-2025-0020', 'Murugan Selvam', 'Murugan Selvam', '2026-10-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4bf36586-2674-5975-9340-895073d5526f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4bf36586-2674-5975-9340-895073d5526f', 'TKT-SEED-0119', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020008', 'deepika.v@example.com', 'Visit #5 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-19T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e693392c-1ae2-584b-80f3-01243b41d3ca', '4bf36586-2674-5975-9340-895073d5526f', 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', 'E-Bike Firmware & Sensor Check', 650.00, 1, 0.00, 650.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4d541948-9157-5a46-bb4b-d9e4fee5c98b', '4bf36586-2674-5975-9340-895073d5526f', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09', '4bf36586-2674-5975-9340-895073d5526f', 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', '180mm Centerlock Brake Rotor', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'caf4bf55-70e1-5f15-8ff2-2fa1d2925f60', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'ConsumedInTicket', -1, 0,
        720.0000, 720.00, '4bf36586-2674-5975-9340-895073d5526f', 'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09', 'TKT-SEED-0119', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'caf4bf55-70e1-5f15-8ff2-2fa1d2925f60' WHERE Id = 'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2634cd13-fa46-5311-8ad8-7ce5fe1d038d', v_main_center, 'JE-WIP-TKT-SEED-0119-1', '2026-11-19'::date, 'TicketPartUsage', '42273322-eab7-5a0c-ac25-f95a6fcde503', 'WIP TKT-SEED-0119 FF-ROT-180', 720.00, 720.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5f40c24d-5c4f-52d6-a077-9b4096b60fde', '2634cd13-fa46-5311-8ad8-7ce5fe1d038d', 1, v_acc_wip, 720.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3249366a-8481-5392-95d6-3b85e52e8832', '2634cd13-fa46-5311-8ad8-7ce5fe1d038d', 2, v_acc_inv, 0.00, 720.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e0aa80f7-e166-5432-9f57-7e9f15865fa2', 'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09', '4bf36586-2674-5975-9340-895073d5526f', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '42273322-eab7-5a0c-ac25-f95a6fcde503', 'aefe2d17-04a9-5a87-bfbb-8c6c30b99f09', '4bf36586-2674-5975-9340-895073d5526f', v_main_center, 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 1, 'caf4bf55-70e1-5f15-8ff2-2fa1d2925f60',
        720.0000, 720.00, 'Known', '2634cd13-fa46-5311-8ad8-7ce5fe1d038d', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-19T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0119-0', 'hash-TKT-SEED-0119-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('d7bdf55d-574a-5837-9644-834700a086d6', '4bf36586-2674-5975-9340-895073d5526f', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-19T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2438.40,
        StartedAt = '2026-11-19T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-19T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-19T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '4bf36586-2674-5975-9340-895073d5526f' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '425d6e90-1aec-5458-a6ce-987730145420', '4bf36586-2674-5975-9340-895073d5526f', '62a0991f-d1d9-5700-8691-c91f070c40b4', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2438.40,
        'Visit #5 service for Specialized Sirrus X 2.0', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-19T17:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Specialized', 'Sirrus X 2.0', 'FF-SN-2025-0020', 'Prakash Rajan', 'Prakash Rajan', '2026-11-19T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '58b415ba-57b0-5be9-aed3-597b0a24637a') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '58b415ba-57b0-5be9-aed3-597b0a24637a', 'TKT-SEED-0120', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', v_st_qc, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020008', 'deepika.v@example.com', 'Visit #6 service for Specialized Sirrus X 2.0',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-21T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 744, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8d02e20e-f95c-564e-80f5-fae776834075', '58b415ba-57b0-5be9-aed3-597b0a24637a', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7aaeba68-c571-5828-a78c-610b1a7dea33', '58b415ba-57b0-5be9-aed3-597b0a24637a', '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Waterproof Polyurea Bearing Grease 100g', 350.00, 1, 0.00, 350.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('4633658d-3162-57da-a1e4-577336c6cccb', '7aaeba68-c571-5828-a78c-610b1a7dea33', '58b415ba-57b0-5be9-aed3-597b0a24637a', v_main_center, '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('320c2b65-36ea-5e37-98f9-4ff7598e3006', '58b415ba-57b0-5be9-aed3-597b0a24637a', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-21T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e57263b5-74e8-55e0-971d-20d7421cf6de') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e57263b5-74e8-55e0-971d-20d7421cf6de', 'TKT-SEED-0121', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020008', 'deepika.v@example.com', 'Visit #1 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-10T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-10T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b229b56d-9422-5223-87f9-c727501d2b16', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'c74c49a7-8c31-5a8b-8887-b1982fce7ec1', 'Basic Tune-Up', 349.00, 1, 0.00, 349.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('dbdaed49-1dc8-5c58-a78f-e096c9878aee', 'e57263b5-74e8-55e0-971d-20d7421cf6de', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-07-10T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('bcb8b306-258f-501f-b1b4-93ff1e6cb3c9', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-10T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 789.42,
        StartedAt = '2026-07-10T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-10T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-10T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'e57263b5-74e8-55e0-971d-20d7421cf6de' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a58f2afa-b929-5af0-bdbd-3e902eaed75a', 'e57263b5-74e8-55e0-971d-20d7421cf6de', 'a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 789.42,
        'Visit #1 service for Trek FX 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-10T13:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Trek', 'FX 2 Disc', 'FF-SN-2026-0021', 'Senthil Kumar', 'Senthil Kumar', '2026-07-10T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '9231154d-558e-585f-ad3f-fcb9782e6b21') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '9231154d-558e-585f-ad3f-fcb9782e6b21', 'TKT-SEED-0122', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020008', 'deepika.v@example.com', 'Visit #2 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-11T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('290b3ca0-4a1b-5ea1-a22e-e2dac649594c', '9231154d-558e-585f-ad3f-fcb9782e6b21', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'a362f76c-49e3-57d8-a251-9f9d49d7d0e7', '9231154d-558e-585f-ad3f-fcb9782e6b21', '42451a74-1791-56ae-86d0-182750052a3c', 'Single-Speed Heavy Duty Chain', 340.00, 1, 0.00, 340.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '81c8f77b-357b-5e89-88bb-40a3a991b8b7', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'ConsumedInTicket', -1, 0,
        202.3230, 202.32, '9231154d-558e-585f-ad3f-fcb9782e6b21', 'a362f76c-49e3-57d8-a251-9f9d49d7d0e7', 'TKT-SEED-0122', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '81c8f77b-357b-5e89-88bb-40a3a991b8b7' WHERE Id = 'a362f76c-49e3-57d8-a251-9f9d49d7d0e7';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3c872cac-f65b-52a8-b0c3-e26fb2878dd8', v_main_center, 'JE-WIP-TKT-SEED-0122-1', '2026-08-11'::date, 'TicketPartUsage', '09157458-2c0d-5ea7-8fa5-3e78a804e988', 'WIP TKT-SEED-0122 FF-CHN-SS', 202.32, 202.32, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c7fbbee-8165-5fb4-834d-6fc061b916e6', '3c872cac-f65b-52a8-b0c3-e26fb2878dd8', 1, v_acc_wip, 202.32, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('50f86e3e-f8ab-5510-93dd-c9348e058452', '3c872cac-f65b-52a8-b0c3-e26fb2878dd8', 2, v_acc_inv, 0.00, 202.32, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7ba57305-22ad-58f3-9f81-9911555f1817', 'a362f76c-49e3-57d8-a251-9f9d49d7d0e7', '9231154d-558e-585f-ad3f-fcb9782e6b21', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-11T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '09157458-2c0d-5ea7-8fa5-3e78a804e988', 'a362f76c-49e3-57d8-a251-9f9d49d7d0e7', '9231154d-558e-585f-ad3f-fcb9782e6b21', v_main_center, '42451a74-1791-56ae-86d0-182750052a3c', 1, '81c8f77b-357b-5e89-88bb-40a3a991b8b7',
        202.3230, 202.32, 'Known', '3c872cac-f65b-52a8-b0c3-e26fb2878dd8', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-11T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0122-0', 'hash-TKT-SEED-0122-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('7c88a142-fe37-5600-b649-58a9a5db5bca', '9231154d-558e-585f-ad3f-fcb9782e6b21', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-11T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1028.62,
        StartedAt = '2026-08-11T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-11T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-11T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '9231154d-558e-585f-ad3f-fcb9782e6b21' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'fe2e29f4-a798-56b0-8870-8f1d08af6f33', '9231154d-558e-585f-ad3f-fcb9782e6b21', 'a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 1028.62,
        'Visit #2 service for Trek FX 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-11T14:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Trek', 'FX 2 Disc', 'FF-SN-2026-0021', 'Murugan Selvam', 'Murugan Selvam', '2026-08-11T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '5c70df1e-d302-569c-a1ac-b1bf97a66cf7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', 'TKT-SEED-0123', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020008', 'deepika.v@example.com', 'Visit #3 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-12T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('44680ac2-779f-5d00-b0eb-6b1862057aa1', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', '4a101f91-beee-5d84-9646-12b6d2fa398c', 'Mechanical Brake Adjustment', 220.00, 1, 0.00, 220.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('776c8efb-52b1-5786-b612-376e23c222b0', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1aa816e3-a1ec-5915-9fb1-c805ef375c9a', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'f053503a-1715-5b45-9c3f-1a65e792021d', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', '1aa816e3-a1ec-5915-9fb1-c805ef375c9a', 'TKT-SEED-0123', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'f053503a-1715-5b45-9c3f-1a65e792021d' WHERE Id = '1aa816e3-a1ec-5915-9fb1-c805ef375c9a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('4c67d3b7-0ee2-5567-82cd-74ffc4d9e33f', v_main_center, 'JE-WIP-TKT-SEED-0123-1', '2026-09-12'::date, 'TicketPartUsage', '5eeb022d-82bb-5f62-8975-eb12422b44fa', 'WIP TKT-SEED-0123 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('58225e00-252a-53e4-a45b-55bd8e68cfde', '4c67d3b7-0ee2-5567-82cd-74ffc4d9e33f', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('bbce1b14-d3a2-51e4-aa9e-6d26ee118115', '4c67d3b7-0ee2-5567-82cd-74ffc4d9e33f', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('98551428-96db-55c9-8f7a-d64a8bfb114c', '1aa816e3-a1ec-5915-9fb1-c805ef375c9a', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-12T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '5eeb022d-82bb-5f62-8975-eb12422b44fa', '1aa816e3-a1ec-5915-9fb1-c805ef375c9a', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, 'f053503a-1715-5b45-9c3f-1a65e792021d',
        1300.0000, 1300.00, 'Known', '4c67d3b7-0ee2-5567-82cd-74ffc4d9e33f', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-12T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0123-0', 'hash-TKT-SEED-0123-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('af3eab5a-d372-5925-aa19-1177d11b5828', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-12T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2905.42,
        StartedAt = '2026-09-12T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-12T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-12T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '5c70df1e-d302-569c-a1ac-b1bf97a66cf7' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'c00577ce-476d-575c-8882-1d06d4d4ca4a', '5c70df1e-d302-569c-a1ac-b1bf97a66cf7', 'a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 2905.42,
        'Visit #3 service for Trek FX 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-12T15:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Trek', 'FX 2 Disc', 'FF-SN-2026-0021', 'Prakash Rajan', 'Prakash Rajan', '2026-09-12T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f3a7d10e-a787-56a1-92ee-3b02e326a797') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f3a7d10e-a787-56a1-92ee-3b02e326a797', 'TKT-SEED-0124', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020008', 'deepika.v@example.com', 'Visit #4 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-14T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('dc0afeb7-e867-5a27-b066-06c696f353a1', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6f17f4c2-302e-5aee-add2-d3807cc3ebad', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Sintered Metallic Disc Brake Pads', 650.00, 1, 0.00, 650.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '050a83a2-1da0-5285-b17e-374f579642a7', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'ConsumedInTicket', -1, 0,
        357.4287, 357.43, 'f3a7d10e-a787-56a1-92ee-3b02e326a797', '6f17f4c2-302e-5aee-add2-d3807cc3ebad', 'TKT-SEED-0124', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '050a83a2-1da0-5285-b17e-374f579642a7' WHERE Id = '6f17f4c2-302e-5aee-add2-d3807cc3ebad';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8752d815-0b85-58b1-bb0f-2b5f19b66d51', v_main_center, 'JE-WIP-TKT-SEED-0124-1', '2026-10-14'::date, 'TicketPartUsage', '39865887-b743-53a7-95a6-775d2808814c', 'WIP TKT-SEED-0124 FF-PAD-MET', 357.43, 357.43, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4dfa20ec-9e8b-5b6d-bc95-96450205825f', '8752d815-0b85-58b1-bb0f-2b5f19b66d51', 1, v_acc_wip, 357.43, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3ceec04f-1ee7-5a3a-b805-34c1c724493c', '8752d815-0b85-58b1-bb0f-2b5f19b66d51', 2, v_acc_inv, 0.00, 357.43, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('c8f0f773-5818-517d-a7fb-e741eea28369', '6f17f4c2-302e-5aee-add2-d3807cc3ebad', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '39865887-b743-53a7-95a6-775d2808814c', '6f17f4c2-302e-5aee-add2-d3807cc3ebad', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', v_main_center, 'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 1, '050a83a2-1da0-5285-b17e-374f579642a7',
        357.4287, 357.43, 'Known', '8752d815-0b85-58b1-bb0f-2b5f19b66d51', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0124-0', 'hash-TKT-SEED-0124-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '8904cfad-dabe-5b21-8069-bfaa03bf5e6a', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'bccd23a4-4163-51d8-b2a7-1f5c1f39be64', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, 'f3a7d10e-a787-56a1-92ee-3b02e326a797', '8904cfad-dabe-5b21-8069-bfaa03bf5e6a', 'TKT-SEED-0124', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'bccd23a4-4163-51d8-b2a7-1f5c1f39be64' WHERE Id = '8904cfad-dabe-5b21-8069-bfaa03bf5e6a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f24cbab3-c5f8-5988-bdbc-302964d74967', v_main_center, 'JE-WIP-TKT-SEED-0124-2', '2026-10-14'::date, 'TicketPartUsage', '5b4e69e2-0193-505d-8ebc-b71c7d6c4b60', 'WIP TKT-SEED-0124 FF-HSG-GER', 131.14, 131.14, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('955cc1bf-4e8f-5a29-9732-44437f839e0c', 'f24cbab3-c5f8-5988-bdbc-302964d74967', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7f9c943b-31c4-521d-a33d-ff2406d15c6e', 'f24cbab3-c5f8-5988-bdbc-302964d74967', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('637e3195-de5c-5f5c-8df9-459dad3f5ebe', '8904cfad-dabe-5b21-8069-bfaa03bf5e6a', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-14T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '5b4e69e2-0193-505d-8ebc-b71c7d6c4b60', '8904cfad-dabe-5b21-8069-bfaa03bf5e6a', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, 'bccd23a4-4163-51d8-b2a7-1f5c1f39be64',
        131.1360, 131.14, 'Known', 'f24cbab3-c5f8-5988-bdbc-302964d74967', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-14T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0124-1', 'hash-TKT-SEED-0124-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('e20ff406-7292-5f69-b352-c50e1ff98e6b', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-14T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1220.40,
        StartedAt = '2026-10-14T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-14T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-14T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'f3a7d10e-a787-56a1-92ee-3b02e326a797' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '7a6d8026-f6e2-5b6e-87fa-1b822e06943d', 'f3a7d10e-a787-56a1-92ee-3b02e326a797', 'a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1220.40,
        'Visit #4 service for Trek FX 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-14T16:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Trek', 'FX 2 Disc', 'FF-SN-2026-0021', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-14T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0b533108-ee34-54c1-a80b-510e23af3234') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0b533108-ee34-54c1-a80b-510e23af3234', 'TKT-SEED-0125', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_qc, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020008', 'deepika.v@example.com', 'Visit #5 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-15T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('cedaad41-f8b3-501e-84d9-21dfa5fb6356', '0b533108-ee34-54c1-a80b-510e23af3234', '717421fa-dfc8-555e-ac75-4c56d29bf83b', 'Brake Rotor Truing & Alignment', 250.00, 1, 0.00, 250.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('17590c78-9531-59fb-9d14-adec069970a4', '0b533108-ee34-54c1-a80b-510e23af3234', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '3851ca2e-0ca8-5004-9942-91b4c1f8e5a4', '0b533108-ee34-54c1-a80b-510e23af3234', 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Stainless Shifter Inner Cable', 130.00, 1, 0.00, 130.00,
        v_main_center, 1, 0, 0, 5.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('613910df-88b6-57cf-b488-091938e69272', '3851ca2e-0ca8-5004-9942-91b4c1f8e5a4', '0b533108-ee34-54c1-a80b-510e23af3234', v_main_center, 'b1036509-82c8-5cf6-851d-a12c7d9de112', 'Reserved', 1, 3, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-15T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('83339e07-f2ec-51d3-9aa1-3b90fa5a3778', '0b533108-ee34-54c1-a80b-510e23af3234', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-15T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '613b2d52-a012-57bd-a29e-c295c45e53ef') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '613b2d52-a012-57bd-a29e-c295c45e53ef', 'TKT-SEED-0126', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020008', 'deepika.v@example.com', 'Visit #6 service for Trek FX 2 Disc',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-17T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 725, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4666aac8-8db3-5473-9e08-ab96b9246eb2', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '7f5965ce-e19b-5ac4-b6a3-1793201522e7', '613b2d52-a012-57bd-a29e-c295c45e53ef', '72b874cd-b074-5bf9-849d-4514244df569', 'Inner Tube 26x1.95-2.125 Schrader', 260.00, 1, 0.00, 260.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'a85ce36e-d052-56e1-b97a-24b942a80686', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'ConsumedInTicket', -1, 0,
        157.6263, 157.63, '613b2d52-a012-57bd-a29e-c295c45e53ef', '7f5965ce-e19b-5ac4-b6a3-1793201522e7', 'TKT-SEED-0126', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'a85ce36e-d052-56e1-b97a-24b942a80686' WHERE Id = '7f5965ce-e19b-5ac4-b6a3-1793201522e7';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f67687ef-a23a-504f-bf87-a3bdd605a716', v_main_center, 'JE-WIP-TKT-SEED-0126-1', '2026-12-17'::date, 'TicketPartUsage', 'f6131312-2ceb-5269-90ee-e4613753768e', 'WIP TKT-SEED-0126 FF-TUB-26', 157.63, 157.63, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('020fd1ed-c49f-5a22-828e-1565f374f753', 'f67687ef-a23a-504f-bf87-a3bdd605a716', 1, v_acc_wip, 157.63, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0775bfd7-e3d9-53bc-afd5-8c8e73f9daed', 'f67687ef-a23a-504f-bf87-a3bdd605a716', 2, v_acc_inv, 0.00, 157.63, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('d2b2a50a-7577-5957-85be-61323b5a45e5', '7f5965ce-e19b-5ac4-b6a3-1793201522e7', '613b2d52-a012-57bd-a29e-c295c45e53ef', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f6131312-2ceb-5269-90ee-e4613753768e', '7f5965ce-e19b-5ac4-b6a3-1793201522e7', '613b2d52-a012-57bd-a29e-c295c45e53ef', v_main_center, '72b874cd-b074-5bf9-849d-4514244df569', 1, 'a85ce36e-d052-56e1-b97a-24b942a80686',
        157.6263, 157.63, 'Known', 'f67687ef-a23a-504f-bf87-a3bdd605a716', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-17T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0126-0', 'hash-TKT-SEED-0126-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('3661984d-bfc4-50f8-806e-1fbb6a9b7dac', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-17T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 637.20,
        StartedAt = '2026-12-17T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-17T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-17T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '613b2d52-a012-57bd-a29e-c295c45e53ef' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'bb3db09a-ed83-59b5-82f5-7f4da207b046', '613b2d52-a012-57bd-a29e-c295c45e53ef', 'a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 637.20,
        'Visit #6 service for Trek FX 2 Disc', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-17T18:15:00+05:30'::timestamptz,
        'Deepika Venkatesan', '+919000020008', 'Trek', 'FX 2 Disc', 'FF-SN-2026-0021', 'Murugan Selvam', 'Murugan Selvam', '2026-12-17T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '27c32d38-46eb-57f7-bf7e-fa59031f666f') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '27c32d38-46eb-57f7-bf7e-fa59031f666f', 'TKT-SEED-0127', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020009', 'gokul.s@example.com', 'Visit #1 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-11T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('f2ca1031-b9a7-57db-9305-faf685fdf7f2', '27c32d38-46eb-57f7-bf7e-fa59031f666f', '8a22b2cd-e816-5195-bcd8-0d92df55b9b9', 'Gear Tuning & Derailleur Indexing', 299.00, 1, 0.00, 299.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('fc3f2e41-b703-507f-a983-e0dd98c584c8', '27c32d38-46eb-57f7-bf7e-fa59031f666f', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '90b4caf8-e5e6-5179-8e93-e4a911f06e73', '27c32d38-46eb-57f7-bf7e-fa59031f666f', '96a89fab-96d1-56dd-a779-1772b0601268', 'Road Endurance Tyre 700x28c', 1950.00, 1, 0.00, 1950.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '10c47e71-f58d-524d-9543-ea3948557ea2', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'ConsumedInTicket', -1, 0,
        1120.7625, 1120.76, '27c32d38-46eb-57f7-bf7e-fa59031f666f', '90b4caf8-e5e6-5179-8e93-e4a911f06e73', 'TKT-SEED-0127', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '10c47e71-f58d-524d-9543-ea3948557ea2' WHERE Id = '90b4caf8-e5e6-5179-8e93-e4a911f06e73';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('ef2eb7ff-7f05-51f4-937d-2fe3f4bc3993', v_main_center, 'JE-WIP-TKT-SEED-0127-1', '2026-07-11'::date, 'TicketPartUsage', 'f2e9e5a1-56d1-53f0-9fa9-d5195db317f5', 'WIP TKT-SEED-0127 FF-TYR-700', 1120.76, 1120.76, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c70c4d90-fd06-51b8-a167-f4db46665126', 'ef2eb7ff-7f05-51f4-937d-2fe3f4bc3993', 1, v_acc_wip, 1120.76, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e95d1eb6-cae5-570d-8b9f-6a6438155e13', 'ef2eb7ff-7f05-51f4-937d-2fe3f4bc3993', 2, v_acc_inv, 0.00, 1120.76, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b9847246-6fcb-538a-8b06-02215f4b8f10', '90b4caf8-e5e6-5179-8e93-e4a911f06e73', '27c32d38-46eb-57f7-bf7e-fa59031f666f', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f2e9e5a1-56d1-53f0-9fa9-d5195db317f5', '90b4caf8-e5e6-5179-8e93-e4a911f06e73', '27c32d38-46eb-57f7-bf7e-fa59031f666f', v_main_center, '96a89fab-96d1-56dd-a779-1772b0601268', 1, '10c47e71-f58d-524d-9543-ea3948557ea2',
        1120.7625, 1120.76, 'Known', 'ef2eb7ff-7f05-51f4-937d-2fe3f4bc3993', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0127-0', 'hash-TKT-SEED-0127-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'd06e4db7-5266-5d69-860a-ba13f41fb687', '27c32d38-46eb-57f7-bf7e-fa59031f666f', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5327cad8-9660-523c-841e-7f0ee3317e8b', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, '27c32d38-46eb-57f7-bf7e-fa59031f666f', 'd06e4db7-5266-5d69-860a-ba13f41fb687', 'TKT-SEED-0127', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5327cad8-9660-523c-841e-7f0ee3317e8b' WHERE Id = 'd06e4db7-5266-5d69-860a-ba13f41fb687';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('abadce61-198f-5af0-a5ed-df95db2ae557', v_main_center, 'JE-WIP-TKT-SEED-0127-2', '2026-07-11'::date, 'TicketPartUsage', 'acfa52be-a9fe-5846-84ca-30eea42b7eff', 'WIP TKT-SEED-0127 FF-DER-R10', 2178.75, 2178.75, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('99fcf54e-ad50-5028-875c-62d0866ff630', 'abadce61-198f-5af0-a5ed-df95db2ae557', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4c605d2e-74fa-5559-a98c-5314cfcb099e', 'abadce61-198f-5af0-a5ed-df95db2ae557', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('de8aacb9-e142-587c-95aa-b99ab1fa2ba8', 'd06e4db7-5266-5d69-860a-ba13f41fb687', '27c32d38-46eb-57f7-bf7e-fa59031f666f', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-11T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'acfa52be-a9fe-5846-84ca-30eea42b7eff', 'd06e4db7-5266-5d69-860a-ba13f41fb687', '27c32d38-46eb-57f7-bf7e-fa59031f666f', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, '5327cad8-9660-523c-841e-7f0ee3317e8b',
        2178.7500, 2178.75, 'Known', 'abadce61-198f-5af0-a5ed-df95db2ae557', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-11T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0127-1', 'hash-TKT-SEED-0127-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('33ed7f36-c149-5305-bc21-286facae3edb', '27c32d38-46eb-57f7-bf7e-fa59031f666f', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-11T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 6989.82,
        StartedAt = '2026-07-11T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-11T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-11T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '27c32d38-46eb-57f7-bf7e-fa59031f666f' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '3e168043-ac40-5715-a879-d2c5deb457de', '27c32d38-46eb-57f7-bf7e-fa59031f666f', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 6989.82,
        'Visit #1 service for Giant Contend AR 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-11T13:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Giant', 'Contend AR 4', 'FF-SN-2024-0022', 'Prakash Rajan', 'Prakash Rajan', '2026-07-11T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', 'TKT-SEED-0128', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020009', 'gokul.s@example.com', 'Visit #2 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-12T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('74ea6966-4838-532d-8873-c5fb5f87b3af', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', '8b083442-a365-5bfc-94ce-24a0eb6bd591', 'Derailleur Hanger Alignment', 320.00, 1, 0.00, 320.00, '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '08935b4e-360e-5834-a7e6-58b4effece9a', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Hybrid Puncture-Guard Tyre 700x38c', 1650.00, 1, 0.00, 1650.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c44e94c8-6392-5cc7-9314-1a0767812730', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'ConsumedInTicket', -1, 0,
        955.0850, 955.09, 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', '08935b4e-360e-5834-a7e6-58b4effece9a', 'TKT-SEED-0128', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c44e94c8-6392-5cc7-9314-1a0767812730' WHERE Id = '08935b4e-360e-5834-a7e6-58b4effece9a';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7f036582-2b0b-536d-9b88-28a4568cf843', v_main_center, 'JE-WIP-TKT-SEED-0128-1', '2026-08-12'::date, 'TicketPartUsage', '7d2c6b38-3f14-5f09-8330-0a4f8d58ee34', 'WIP TKT-SEED-0128 FF-TYR-HYB', 955.09, 955.09, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('672448c0-3fc4-5697-ac9d-1c4b4a46685b', '7f036582-2b0b-536d-9b88-28a4568cf843', 1, v_acc_wip, 955.09, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f73df04c-e26d-5ac2-85ac-f293416cc0bb', '7f036582-2b0b-536d-9b88-28a4568cf843', 2, v_acc_inv, 0.00, 955.09, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('71e1660b-d71d-516a-99d3-9c9ea034dcb3', '08935b4e-360e-5834-a7e6-58b4effece9a', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '7d2c6b38-3f14-5f09-8330-0a4f8d58ee34', '08935b4e-360e-5834-a7e6-58b4effece9a', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', v_main_center, 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 1, 'c44e94c8-6392-5cc7-9314-1a0767812730',
        955.0850, 955.09, 'Known', '7f036582-2b0b-536d-9b88-28a4568cf843', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-08-12T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0128-0', 'hash-TKT-SEED-0128-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('4785148f-30eb-53ea-848a-6cbc061c88e4', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-12T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2324.60,
        StartedAt = '2026-08-12T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-12T14:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-12T14:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '4a79f0eb-13b3-5999-9f02-0800caef8761', 'e0fe3836-f6b1-5e05-ac8d-a97c66b8594c', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2324.60,
        'Visit #2 service for Giant Contend AR 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-12T14:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Giant', 'Contend AR 4', 'FF-SN-2024-0022', 'Vignesh Balaji', 'Vignesh Balaji', '2026-08-12T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f71a11a6-3da0-5119-8084-09bd3ec45617') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f71a11a6-3da0-5119-8084-09bd3ec45617', 'TKT-SEED-0129', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020009', 'gokul.s@example.com', 'Visit #3 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-13T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-13T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('b87d0557-f133-536d-9a17-7d518d34da88', 'f71a11a6-3da0-5119-8084-09bd3ec45617', 'ee01e6db-0ebf-5d41-a65b-115d26f693c9', 'Gear Cable & Housing Replacement', 300.00, 1, 0.00, 300.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5f38c460-8f2b-521a-94ac-081a8b4ae1dd', 'f71a11a6-3da0-5119-8084-09bd3ec45617', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-09-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('4adf0c80-fb40-5b58-a4ec-95a4909044fd', 'f71a11a6-3da0-5119-8084-09bd3ec45617', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-13T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 885.00,
        StartedAt = '2026-09-13T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-13T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-13T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'f71a11a6-3da0-5119-8084-09bd3ec45617' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '8770c2d7-5581-57cd-9140-54670e5a093c', 'f71a11a6-3da0-5119-8084-09bd3ec45617', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 885.00,
        'Visit #3 service for Giant Contend AR 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-13T15:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Giant', 'Contend AR 4', 'FF-SN-2024-0022', 'Senthil Kumar', 'Senthil Kumar', '2026-09-13T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '696417ac-1d78-519a-b85f-092ca45c4eb5') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '696417ac-1d78-519a-b85f-092ca45c4eb5', 'TKT-SEED-0130', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020009', 'gokul.s@example.com', 'Visit #4 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-15T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-15T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e0598175-c309-58a9-8b2a-c92644ee22c1', '696417ac-1d78-519a-b85f-092ca45c4eb5', '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9', 'Chain Cleaning & Lubrication', 249.00, 1, 0.00, 249.00, '2026-10-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('c9402f5d-3f9a-52a8-8b7d-8be94f881c9d', '696417ac-1d78-519a-b85f-092ca45c4eb5', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-15T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_canc, CancellationReason = 'Customer rescheduled / cancelled', CancelledAt = '2026-10-15T13:15:00+05:30'::timestamptz
    WHERE Id = '696417ac-1d78-519a-b85f-092ca45c4eb5';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4b82fc2f-5864-520c-9c42-c0f5d9e12153') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4b82fc2f-5864-520c-9c42-c0f5d9e12153', 'TKT-SEED-0131', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020009', 'gokul.s@example.com', 'Visit #5 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-16T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4696374b-a51c-5669-af50-d6932dba0753', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', 'bc551533-9f67-53a6-9172-b1132be93062', 'Chain & Cassette Replacement', 350.00, 1, 0.00, 350.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e29ff61b-f567-5648-aeef-90a3ccc66e7b', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Clipless SPD MTB Pedals (Pair)', 2750.00, 1, 0.00, 2750.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '1ad4e957-bc82-56ad-8c11-8e9930956d5c', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'ConsumedInTicket', -1, 0,
        1650.0000, 1650.00, '4b82fc2f-5864-520c-9c42-c0f5d9e12153', '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2', 'TKT-SEED-0131', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '1ad4e957-bc82-56ad-8c11-8e9930956d5c' WHERE Id = '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9a3115cc-531d-599e-b776-45c1f65fb323', v_main_center, 'JE-WIP-TKT-SEED-0131-1', '2026-11-16'::date, 'TicketPartUsage', '3882bd0a-7ebf-54ba-b6d8-6bd388ae66ff', 'WIP TKT-SEED-0131 FF-PED-SPD', 1650.00, 1650.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6f54f139-6d80-5e79-8991-2c9aeab8ed68', '9a3115cc-531d-599e-b776-45c1f65fb323', 1, v_acc_wip, 1650.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d205d99b-f2bd-5ca3-869a-0a07519598c9', '9a3115cc-531d-599e-b776-45c1f65fb323', 2, v_acc_inv, 0.00, 1650.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('51596c6c-da64-58f8-8edb-7148c97074b2', '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '3882bd0a-7ebf-54ba-b6d8-6bd388ae66ff', '6de2a4bb-c433-5bf1-a0a5-dd016425f2a2', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', v_main_center, 'b5febd91-02c0-5383-ac21-18fa03423b50', 1, '1ad4e957-bc82-56ad-8c11-8e9930956d5c',
        1650.0000, 1650.00, 'Known', '9a3115cc-531d-599e-b776-45c1f65fb323', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-16T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0131-0', 'hash-TKT-SEED-0131-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('19a9c0b7-0383-5ca3-9974-deb352756359', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-16T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 3963.82,
        StartedAt = '2026-11-16T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-16T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-16T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '4b82fc2f-5864-520c-9c42-c0f5d9e12153' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'df7aeeef-de13-588f-9b48-53f44d29d4cf', '4b82fc2f-5864-520c-9c42-c0f5d9e12153', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 3963.82,
        'Visit #5 service for Giant Contend AR 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-16T17:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Giant', 'Contend AR 4', 'FF-SN-2024-0022', 'Prakash Rajan', 'Prakash Rajan', '2026-11-16T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '6d261d2c-7470-5ad8-a210-b8ab66175d10') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '6d261d2c-7470-5ad8-a210-b8ab66175d10', 'TKT-SEED-0132', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020009', 'gokul.s@example.com', 'Visit #6 service for Giant Contend AR 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-18T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 726, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4b136f10-ab0f-5538-bde6-13c37bbe3034', '6d261d2c-7470-5ad8-a210-b8ab66175d10', '6a408db9-5a6b-5498-8070-a49666b6d1aa', 'Wheel Hub Overhaul (Per Wheel)', 400.00, 1, 0.00, 400.00, '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'e0b8413a-85b0-51a9-aa1e-02dedc33b084', '6d261d2c-7470-5ad8-a210-b8ab66175d10', '841811d0-cc80-57d7-9519-170f22a77438', '160mm 6-Bolt Stainless Brake Rotor', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'b5c660aa-b2b6-5655-b08e-b81d2bbaa27f', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'ConsumedInTicket', -1, 0,
        480.0000, 480.00, '6d261d2c-7470-5ad8-a210-b8ab66175d10', 'e0b8413a-85b0-51a9-aa1e-02dedc33b084', 'TKT-SEED-0132', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'b5c660aa-b2b6-5655-b08e-b81d2bbaa27f' WHERE Id = 'e0b8413a-85b0-51a9-aa1e-02dedc33b084';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7c75cc2e-10b2-5970-973f-8b3a45948212', v_main_center, 'JE-WIP-TKT-SEED-0132-1', '2026-12-18'::date, 'TicketPartUsage', 'dc26c932-61b5-5fef-a59f-b9fc6d6c5ee3', 'WIP TKT-SEED-0132 FF-ROT-160', 480.00, 480.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ec15d119-9b5f-50cc-bdac-6cd1548c2382', '7c75cc2e-10b2-5970-973f-8b3a45948212', 1, v_acc_wip, 480.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2ab6a891-d9e7-50f8-a0bd-1b9c7e8e5b08', '7c75cc2e-10b2-5970-973f-8b3a45948212', 2, v_acc_inv, 0.00, 480.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('10386617-3f31-55d8-a4f4-08237cb5e0f3', 'e0b8413a-85b0-51a9-aa1e-02dedc33b084', '6d261d2c-7470-5ad8-a210-b8ab66175d10', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'dc26c932-61b5-5fef-a59f-b9fc6d6c5ee3', 'e0b8413a-85b0-51a9-aa1e-02dedc33b084', '6d261d2c-7470-5ad8-a210-b8ab66175d10', v_main_center, '841811d0-cc80-57d7-9519-170f22a77438', 1, 'b5c660aa-b2b6-5655-b08e-b81d2bbaa27f',
        480.0000, 480.00, 'Known', '7c75cc2e-10b2-5970-973f-8b3a45948212', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-18T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0132-0', 'hash-TKT-SEED-0132-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('db1b4240-9d98-5b73-990a-a190314c0b2b', '6d261d2c-7470-5ad8-a210-b8ab66175d10', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-18T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1424.00,
        StartedAt = '2026-12-18T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-18T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-18T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '6d261d2c-7470-5ad8-a210-b8ab66175d10' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '247e0fa1-0392-5a27-b2ad-e597f211450e', '6d261d2c-7470-5ad8-a210-b8ab66175d10', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1424.00,
        'Visit #6 service for Giant Contend AR 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-18T18:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Giant', 'Contend AR 4', 'FF-SN-2024-0022', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-18T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ed6d1f0f-9349-537c-83f8-961c845fc106') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ed6d1f0f-9349-537c-83f8-961c845fc106', 'TKT-SEED-0133', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_prog, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020009', 'gokul.s@example.com', 'Visit #1 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-12T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-12T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ec5e67b6-a7a3-545f-8c3f-af654c644023', 'ed6d1f0f-9349-537c-83f8-961c845fc106', '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a', 'Spoke Replacement & Re-Tension', 350.00, 1, 0.00, 350.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('ee5a6490-c280-53d6-ba18-1aaa34962bb8', 'ed6d1f0f-9349-537c-83f8-961c845fc106', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-07-12T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('55a5afb5-6181-5b4a-b58d-69011657de6c', 'ed6d1f0f-9349-537c-83f8-961c845fc106', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-12T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 708.00,
        StartedAt = '2026-07-12T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-12T13:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-12T13:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = 'ed6d1f0f-9349-537c-83f8-961c845fc106' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'a6c469f1-97e4-5a73-a1c8-74ef34080169', 'ed6d1f0f-9349-537c-83f8-961c845fc106', '91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 708.00,
        'Visit #1 service for Marin Nicasio', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-12T13:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Marin', 'Nicasio', 'FF-SN-2025-0023', 'Senthil Kumar', 'Senthil Kumar', '2026-07-12T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0546343d-1690-559d-a425-0fd5640f7ec2') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0546343d-1690-559d-a425-0fd5640f7ec2', 'TKT-SEED-0134', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020009', 'gokul.s@example.com', 'Visit #2 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-13T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('34b8ffb4-1886-568c-9c85-be31557001e8', '0546343d-1690-559d-a425-0fd5640f7ec2', '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08', 'Tubeless Tyre Setup (Per Wheel)', 450.00, 1, 0.00, 450.00, '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6bf92583-9b60-53e3-9c13-c0d9bb853915', '0546343d-1690-559d-a425-0fd5640f7ec2', '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Workshop Tubeless Sealant 1 Litre', 1690.00, 1, 0.00, 1690.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd37e5fc1-8451-5731-886b-8496fd6e8055', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'ConsumedInTicket', -1, 0,
        980.0000, 980.00, '0546343d-1690-559d-a425-0fd5640f7ec2', '6bf92583-9b60-53e3-9c13-c0d9bb853915', 'TKT-SEED-0134', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd37e5fc1-8451-5731-886b-8496fd6e8055' WHERE Id = '6bf92583-9b60-53e3-9c13-c0d9bb853915';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('85c41e08-b561-5558-a22f-fc572d2558cf', v_main_center, 'JE-WIP-TKT-SEED-0134-1', '2026-08-13'::date, 'TicketPartUsage', 'e54a491a-6e61-5e1c-ad1a-b1a6e31aa6a1', 'WIP TKT-SEED-0134 FF-SLT-1L', 980.00, 980.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('78ec96bf-8ff8-5b03-98ad-6a28e45be5e3', '85c41e08-b561-5558-a22f-fc572d2558cf', 1, v_acc_wip, 980.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('33cc4424-9a60-5257-ba59-8c61ceae5faa', '85c41e08-b561-5558-a22f-fc572d2558cf', 2, v_acc_inv, 0.00, 980.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('671d0156-21ba-5435-9360-71a630a69737', '6bf92583-9b60-53e3-9c13-c0d9bb853915', '0546343d-1690-559d-a425-0fd5640f7ec2', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-13T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'e54a491a-6e61-5e1c-ad1a-b1a6e31aa6a1', '6bf92583-9b60-53e3-9c13-c0d9bb853915', '0546343d-1690-559d-a425-0fd5640f7ec2', v_main_center, '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 1, 'd37e5fc1-8451-5731-886b-8496fd6e8055',
        980.0000, 980.00, 'Known', '85c41e08-b561-5558-a22f-fc572d2558cf', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-13T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0134-0', 'hash-TKT-SEED-0134-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('d6ac36cc-7536-596e-ae74-bbd3e299643d', '0546343d-1690-559d-a425-0fd5640f7ec2', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-13T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2466.20,
        StartedAt = '2026-08-13T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-13T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-13T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '0546343d-1690-559d-a425-0fd5640f7ec2' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'fbaecd7d-4aec-580e-92a0-a3218878f69a', '0546343d-1690-559d-a425-0fd5640f7ec2', '91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 2466.20,
        'Visit #2 service for Marin Nicasio', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-13T14:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Marin', 'Nicasio', 'FF-SN-2025-0023', 'Murugan Selvam', 'Murugan Selvam', '2026-08-13T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'add1b737-2893-5829-9ebd-677da7f95d97') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'add1b737-2893-5829-9ebd-677da7f95d97', 'TKT-SEED-0135', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_qc, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020009', 'gokul.s@example.com', 'Visit #3 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-14T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('e45c80d8-7212-57be-bb4e-bd47f8bb45ff', 'add1b737-2893-5829-9ebd-677da7f95d97', '547dfee4-66a9-587a-9386-0f8439c1dfc6', 'Puncture Repair & Tube Replacement', 150.00, 1, 0.00, 150.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('975fd001-8d5d-5dab-be3a-3c7ebed009f0', 'add1b737-2893-5829-9ebd-677da7f95d97', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fae4ab2e-3ad4-5dda-b92b-49d670c4fc2f', 'add1b737-2893-5829-9ebd-677da7f95d97', '61eb4d2c-0755-524a-9879-a43690432645', '8-Speed Bicycle Chain (KMC Z8)', 590.00, 1, 0.00, 590.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('03e2f026-c513-5db7-902e-5ff435929d1c', 'fae4ab2e-3ad4-5dda-b92b-49d670c4fc2f', 'add1b737-2893-5829-9ebd-677da7f95d97', v_main_center, '61eb4d2c-0755-524a-9879-a43690432645', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-14T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('5ae994c1-fab7-5a69-a3e0-1629b3b102df', 'add1b737-2893-5829-9ebd-677da7f95d97', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-14T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'b8e3bfd2-04c9-575a-8a32-350e1820308c') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'b8e3bfd2-04c9-575a-8a32-350e1820308c', 'TKT-SEED-0136', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020009', 'gokul.s@example.com', 'Visit #4 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-16T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('3537c530-e3ce-575a-8205-c83a84d8dab3', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '515de795-bbe5-53b5-a7a2-f29a1fba816f', 'Bottom Bracket Servicing', 450.00, 1, 0.00, 450.00, '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'ec49fd0e-c029-5ba7-a422-615f8d0677a9', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '49b3d96f-d118-5dc3-846a-1ee5a84562b7', '9-Speed Cassette 11-34T', 1490.00, 1, 0.00, 1490.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'e8437d3c-5816-563d-8f54-6eadb6c00b70', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'ConsumedInTicket', -1, 0,
        925.6000, 925.60, 'b8e3bfd2-04c9-575a-8a32-350e1820308c', 'ec49fd0e-c029-5ba7-a422-615f8d0677a9', 'TKT-SEED-0136', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'e8437d3c-5816-563d-8f54-6eadb6c00b70' WHERE Id = 'ec49fd0e-c029-5ba7-a422-615f8d0677a9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a8c9644c-9593-5df5-b13d-c79aa1db7872', v_main_center, 'JE-WIP-TKT-SEED-0136-1', '2026-10-16'::date, 'TicketPartUsage', '152244c0-d328-5abb-bc37-2589c2f4c672', 'WIP TKT-SEED-0136 FF-CAS-9S', 925.60, 925.60, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0d02c208-a47f-5856-8023-67eec5d9477e', 'a8c9644c-9593-5df5-b13d-c79aa1db7872', 1, v_acc_wip, 925.60, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ad22a964-e560-5982-884c-1cce0ffbcb95', 'a8c9644c-9593-5df5-b13d-c79aa1db7872', 2, v_acc_inv, 0.00, 925.60, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('e827e0fa-a1af-5dc0-b6c3-efb81ec7e00c', 'ec49fd0e-c029-5ba7-a422-615f8d0677a9', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '152244c0-d328-5abb-bc37-2589c2f4c672', 'ec49fd0e-c029-5ba7-a422-615f8d0677a9', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', v_main_center, '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 1, 'e8437d3c-5816-563d-8f54-6eadb6c00b70',
        925.6000, 925.60, 'Known', 'a8c9644c-9593-5df5-b13d-c79aa1db7872', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0136-0', 'hash-TKT-SEED-0136-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Road Caliper Cartridge Pads (Pair)', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '50bbe679-7550-5859-8986-5e078282581d', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'ConsumedInTicket', -1, 0,
        262.2720, 262.27, 'b8e3bfd2-04c9-575a-8a32-350e1820308c', 'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea', 'TKT-SEED-0136', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '50bbe679-7550-5859-8986-5e078282581d' WHERE Id = 'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c501dbb7-a3da-5f41-b9c4-95a83e5951d5', v_main_center, 'JE-WIP-TKT-SEED-0136-2', '2026-10-16'::date, 'TicketPartUsage', '9370179f-ff85-58f5-93ea-9556517eea0b', 'WIP TKT-SEED-0136 FF-PAD-ROAD', 262.27, 262.27, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4fe8c086-dd59-5d92-8ba0-740c22611925', 'c501dbb7-a3da-5f41-b9c4-95a83e5951d5', 1, v_acc_wip, 262.27, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d659b5ca-de23-58cd-9a13-d359a50cadc5', 'c501dbb7-a3da-5f41-b9c4-95a83e5951d5', 2, v_acc_inv, 0.00, 262.27, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('5e2c92b3-086a-5543-9ab0-f4e91a6eefe2', 'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '9370179f-ff85-58f5-93ea-9556517eea0b', 'afe2bbee-efff-5b65-b0c2-7a3fe63d95ea', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', v_main_center, '8caa126d-744d-543b-9d02-ad4e98cb7911', 1, '50bbe679-7550-5859-8986-5e078282581d',
        262.2720, 262.27, 'Known', 'c501dbb7-a3da-5f41-b9c4-95a83e5951d5', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-16T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0136-1', 'hash-TKT-SEED-0136-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6bf0755b-ec8e-5889-85e7-4333fd412773', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-16T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 2703.80,
        StartedAt = '2026-10-16T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-16T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-16T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'b8e3bfd2-04c9-575a-8a32-350e1820308c' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '78b28b86-08be-57b6-87c6-dc724fef4320', 'b8e3bfd2-04c9-575a-8a32-350e1820308c', '91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 2703.80,
        'Visit #4 service for Marin Nicasio', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-16T16:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Marin', 'Nicasio', 'FF-SN-2025-0023', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-16T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', 'TKT-SEED-0137', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020009', 'gokul.s@example.com', 'Visit #5 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-17T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('483aa443-2089-56ac-87e3-b2e3d9955799', '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c', 'Bottom Bracket Replacement', 550.00, 1, 0.00, 550.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8ebdfd36-f672-58ae-b19c-8b7b36bfe33b', '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-11-17T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('11d40ea0-0ffb-5d3f-a51e-0fd3c1114c22', '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-17T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1534.00,
        StartedAt = '2026-11-17T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-17T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-17T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '1dff4e1f-79d7-586a-93fb-839e8cb6b3de', '4ae50c2a-d7af-54d1-a9fa-bc39fa0f13ef', '91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1534.00,
        'Visit #5 service for Marin Nicasio', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-17T17:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Marin', 'Nicasio', 'FF-SN-2025-0023', 'Senthil Kumar', 'Senthil Kumar', '2026-11-17T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'acaf2a98-5710-5491-9d0a-6ac593c08814') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'acaf2a98-5710-5491-9d0a-6ac593c08814', 'TKT-SEED-0138', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020009', 'gokul.s@example.com', 'Visit #6 service for Marin Nicasio',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-19T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 727, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('09e582d6-c6f1-59e9-800c-8f76e9f59b3f', 'acaf2a98-5710-5491-9d0a-6ac593c08814', '162ceb69-f8c4-5089-8808-0dcf2b9998a8', 'Headset Servicing & Bearing Grease', 399.00, 1, 0.00, 399.00, '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '989ebb79-5944-5ba3-a61d-d0f97f465d83', 'acaf2a98-5710-5491-9d0a-6ac593c08814', '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Stainless Brake Inner Cable', 110.00, 1, 0.00, 110.00,
        NULL, v_main_center, 0, 1, 0, 5.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '31f4dc9f-6240-5645-b094-48c8c5c1406c', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'ConsumedInTicket', -1, 0,
        48.1500, 48.15, 'acaf2a98-5710-5491-9d0a-6ac593c08814', '989ebb79-5944-5ba3-a61d-d0f97f465d83', 'TKT-SEED-0138', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '31f4dc9f-6240-5645-b094-48c8c5c1406c' WHERE Id = '989ebb79-5944-5ba3-a61d-d0f97f465d83';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0f84835c-bfac-54ab-89c3-5abe160bd35c', v_main_center, 'JE-WIP-TKT-SEED-0138-1', '2026-12-19'::date, 'TicketPartUsage', '33d820a3-c62d-5753-b77f-cf52c24bb139', 'WIP TKT-SEED-0138 FF-CBL-BRK', 48.15, 48.15, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('abf780fa-eb86-5258-a495-b83909f93400', '0f84835c-bfac-54ab-89c3-5abe160bd35c', 1, v_acc_wip, 48.15, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('84271315-b77c-5a28-b014-8dcdf5cf6fd0', '0f84835c-bfac-54ab-89c3-5abe160bd35c', 2, v_acc_inv, 0.00, 48.15, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('81c92908-d993-5659-be4a-0dec2f4423a5', '989ebb79-5944-5ba3-a61d-d0f97f465d83', 'acaf2a98-5710-5491-9d0a-6ac593c08814', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '33d820a3-c62d-5753-b77f-cf52c24bb139', '989ebb79-5944-5ba3-a61d-d0f97f465d83', 'acaf2a98-5710-5491-9d0a-6ac593c08814', v_main_center, '016241b2-5c37-54f1-8573-28aa81d90b2a', 1, '31f4dc9f-6240-5645-b094-48c8c5c1406c',
        48.1500, 48.15, 'Known', '0f84835c-bfac-54ab-89c3-5abe160bd35c', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-12-19T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0138-0', 'hash-TKT-SEED-0138-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('6c6c92a0-c9f6-5559-8131-7fc02ce3a68c', 'acaf2a98-5710-5491-9d0a-6ac593c08814', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-19T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 586.32,
        StartedAt = '2026-12-19T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-19T18:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-19T18:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'acaf2a98-5710-5491-9d0a-6ac593c08814' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'b3e6492c-ebb8-5d6b-beee-03021f503f66', 'acaf2a98-5710-5491-9d0a-6ac593c08814', '91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 586.32,
        'Visit #6 service for Marin Nicasio', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-19T18:15:00+05:30'::timestamptz,
        'Gokulakrishnan S', '+919000020009', 'Marin', 'Nicasio', 'FF-SN-2025-0023', 'Murugan Selvam', 'Murugan Selvam', '2026-12-19T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', 'TKT-SEED-0139', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_prog, v_prio_high, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020010', 'swathi.n@example.com', 'Visit #1 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-13T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('aa43c266-0d7d-597a-97b6-4872086d953b', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', 'b0dbe750-93c1-534c-9d09-abc9dcc33338', 'Front Suspension Lower Leg Service', 950.00, 1, 0.00, 950.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('18d016e8-2282-508a-8e64-f9cf9bb21396', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '494357b7-0ca5-598f-ae80-a3380507c7d1', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Compressionless Shift Housing (2m)', 250.00, 1, 0.00, 250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '02eb0585-f294-5b7b-a91b-598c657fcda8', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'ConsumedInTicket', -1, 0,
        131.1360, 131.14, 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', '494357b7-0ca5-598f-ae80-a3380507c7d1', 'TKT-SEED-0139', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '02eb0585-f294-5b7b-a91b-598c657fcda8' WHERE Id = '494357b7-0ca5-598f-ae80-a3380507c7d1';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9471c910-9f77-5927-9c51-90ff492b8676', v_main_center, 'JE-WIP-TKT-SEED-0139-1', '2026-07-13'::date, 'TicketPartUsage', '9c8a947d-ce6f-55d8-8b54-889a6a521046', 'WIP TKT-SEED-0139 FF-HSG-GER', 131.14, 131.14, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('67ec88c9-12f7-594b-8639-4ba6ad68be3e', '9471c910-9f77-5927-9c51-90ff492b8676', 1, v_acc_wip, 131.14, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5148fff1-f1b3-58d4-bb92-a17d0cd864af', '9471c910-9f77-5927-9c51-90ff492b8676', 2, v_acc_inv, 0.00, 131.14, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('07b82493-b893-57a1-b2e4-3226aa1deaac', '494357b7-0ca5-598f-ae80-a3380507c7d1', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '9c8a947d-ce6f-55d8-8b54-889a6a521046', '494357b7-0ca5-598f-ae80-a3380507c7d1', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', v_main_center, 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 1, '02eb0585-f294-5b7b-a91b-598c657fcda8',
        131.1360, 131.14, 'Known', '9471c910-9f77-5927-9c51-90ff492b8676', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0139-0', 'hash-TKT-SEED-0139-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '75b377c2-fe1a-5c4d-aa2a-2665eed59dae', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'MTB Trail Tyre 29x2.25 Folding', 2450.00, 1, 0.00, 2450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '416b7904-e93c-5f6b-8061-8d4cb968748d', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'ConsumedInTicket', -1, 0,
        1504.3750, 1504.38, 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', '75b377c2-fe1a-5c4d-aa2a-2665eed59dae', 'TKT-SEED-0139', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '416b7904-e93c-5f6b-8061-8d4cb968748d' WHERE Id = '75b377c2-fe1a-5c4d-aa2a-2665eed59dae';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8a19ed8c-db8e-5cdb-a563-cc298328bfcb', v_main_center, 'JE-WIP-TKT-SEED-0139-2', '2026-07-13'::date, 'TicketPartUsage', 'fa4248e6-bbd5-5e43-b190-e48d2665dd75', 'WIP TKT-SEED-0139 FF-TYR-29', 1504.38, 1504.38, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7df065c9-ec58-513a-bd39-488831fa7c85', '8a19ed8c-db8e-5cdb-a563-cc298328bfcb', 1, v_acc_wip, 1504.38, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('776d42ba-a1fe-51a9-9464-3365432ef266', '8a19ed8c-db8e-5cdb-a563-cc298328bfcb', 2, v_acc_inv, 0.00, 1504.38, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('cf9314ee-ee7f-5890-882d-27bec50ba45b', '75b377c2-fe1a-5c4d-aa2a-2665eed59dae', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'fa4248e6-bbd5-5e43-b190-e48d2665dd75', '75b377c2-fe1a-5c4d-aa2a-2665eed59dae', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', v_main_center, 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 1, '416b7904-e93c-5f6b-8061-8d4cb968748d',
        1504.3750, 1504.38, 'Known', '8a19ed8c-db8e-5cdb-a563-cc298328bfcb', '5a1200dc-8829-517e-a041-c274654f6740', '2026-07-13T11:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0139-1', 'hash-TKT-SEED-0139-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f2635d88-485c-5717-b2ba-c7e26cdccfb2', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-13T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4587.00,
        StartedAt = '2026-07-13T09:45:00+05:30'::timestamptz, CompletedAt = '2026-07-13T13:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-07-13T13:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '98a3708c-b9f1-5e8c-95d0-77221e556867', 'f1abbcfa-52e4-5eea-9f63-7f8fc12b96a3', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 4587.00,
        'Visit #1 service for Polygon Siskiu D5', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-07-13T13:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Polygon', 'Siskiu D5', 'FF-SN-2026-0024', 'Prakash Rajan', 'Prakash Rajan', '2026-07-13T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '65ab337b-e154-5ec0-90f7-fedc0e621780') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '65ab337b-e154-5ec0-90f7-fedc0e621780', 'TKT-SEED-0140', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_ready, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020010', 'swathi.n@example.com', 'Visit #2 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-14T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8dfe3b42-f79b-5981-9358-58138d7f1681', '65ab337b-e154-5ec0-90f7-fedc0e621780', '507c147f-5706-5c43-a271-5dc5e61c93e4', 'Air Fork Pressure & Rebound Setup', 250.00, 1, 0.00, 250.00, '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '17127c6b-60c7-5c56-a638-21ea2222e09f', '65ab337b-e154-5ec0-90f7-fedc0e621780', '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Inner Tube 700x35-45c Gravel Presta', 320.00, 1, 0.00, 320.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('7a783c44-882e-56b5-a241-557d6565e0be', '17127c6b-60c7-5c56-a638-21ea2222e09f', '65ab337b-e154-5ec0-90f7-fedc0e621780', v_main_center, '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'Reserved', 1, 4, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-14T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('04bd0bd0-a8dc-500d-833d-b320e683d1bf', '65ab337b-e154-5ec0-90f7-fedc0e621780', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-14T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0720f436-a4df-5641-9865-19eb6c9261a0') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0720f436-a4df-5641-9865-19eb6c9261a0', 'TKT-SEED-0141', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020010', 'swathi.n@example.com', 'Visit #3 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-15T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-15T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9496751f-cbdc-512d-804c-b56fc1661ce1', '0720f436-a4df-5641-9865-19eb6c9261a0', '27a1cbb9-cf3d-5565-a19a-f75d7386e186', 'New Bicycle Assembly & Pre-Delivery', 899.00, 1, 0.00, 899.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('1b54eb30-2725-5ea0-8759-804b7cf75ef1', '0720f436-a4df-5641-9865-19eb6c9261a0', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-09-15T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('052d3621-b7c3-5334-8aec-be9002cd88a9', '0720f436-a4df-5641-9865-19eb6c9261a0', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-15T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1413.64,
        StartedAt = '2026-09-15T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-15T15:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-15T15:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '0720f436-a4df-5641-9865-19eb6c9261a0' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '47614e52-ad50-5869-9c3c-919775324686', '0720f436-a4df-5641-9865-19eb6c9261a0', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1413.64,
        'Visit #3 service for Polygon Siskiu D5', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-15T15:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Polygon', 'Siskiu D5', 'FF-SN-2026-0024', 'Senthil Kumar', 'Senthil Kumar', '2026-09-15T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '55f96bea-6606-5e2d-bdbe-1055021cc6f8') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'TKT-SEED-0142', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_prog, v_prio_low, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020010', 'swathi.n@example.com', 'Visit #4 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-17T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('07f4a72e-755b-5da0-bf68-844127559c29', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', '1f55c815-a1d9-5132-8305-64ba190ab9a1', 'Custom Frame-Up Build', 2499.00, 1, 0.00, 2499.00, '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'f4228fcf-45a3-5647-8e45-074218689bd7', '10-Speed Clutch Rear Derailleur', 3450.00, 1, 0.00, 3450.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'ef88f203-74de-5b24-bb9c-b171c7513a25', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'ConsumedInTicket', -1, 0,
        2178.7500, 2178.75, '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c', 'TKT-SEED-0142', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'ef88f203-74de-5b24-bb9c-b171c7513a25' WHERE Id = 'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b3f4148e-6eb8-58cd-94f8-313d3859faed', v_main_center, 'JE-WIP-TKT-SEED-0142-1', '2026-10-17'::date, 'TicketPartUsage', '94fb8380-4376-5065-bdfd-f5e60a2a6585', 'WIP TKT-SEED-0142 FF-DER-R10', 2178.75, 2178.75, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6f9ad285-eb2e-523b-bc84-3ffc24c8adff', 'b3f4148e-6eb8-58cd-94f8-313d3859faed', 1, v_acc_wip, 2178.75, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9a3f82a3-e420-5e18-8e79-9238fa158df6', 'b3f4148e-6eb8-58cd-94f8-313d3859faed', 2, v_acc_inv, 0.00, 2178.75, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('28888de8-d177-54c9-b601-669f262ab67b', 'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '94fb8380-4376-5065-bdfd-f5e60a2a6585', 'b1e0cba3-8de5-595f-bc6c-4e31ee3c447c', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', v_main_center, 'f4228fcf-45a3-5647-8e45-074218689bd7', 1, 'ef88f203-74de-5b24-bb9c-b171c7513a25',
        2178.7500, 2178.75, 'Known', 'b3f4148e-6eb8-58cd-94f8-313d3859faed', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0142-0', 'hash-TKT-SEED-0142-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '168dd26f-b3e5-516a-a87a-aaab9c88cfbc', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Hollowtech II Threaded Bottom Bracket', 1390.00, 1, 0.00, 1390.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '3de96638-61fa-5ceb-b832-2874fa985c66', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'ConsumedInTicket', -1, 0,
        918.4000, 918.40, '55f96bea-6606-5e2d-bdbe-1055021cc6f8', '168dd26f-b3e5-516a-a87a-aaab9c88cfbc', 'TKT-SEED-0142', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '3de96638-61fa-5ceb-b832-2874fa985c66' WHERE Id = '168dd26f-b3e5-516a-a87a-aaab9c88cfbc';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d5e8802f-3da3-514d-b88a-fd530771f303', v_main_center, 'JE-WIP-TKT-SEED-0142-2', '2026-10-17'::date, 'TicketPartUsage', '1fe286be-e529-57be-888b-8f529bbf6e21', 'WIP TKT-SEED-0142 FF-BB-HT2', 918.40, 918.40, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('968af4ee-c41f-54ae-8dd9-eaa7acb8f02e', 'd5e8802f-3da3-514d-b88a-fd530771f303', 1, v_acc_wip, 918.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('595b5271-7b0f-5e60-9b73-fb38ef87c257', 'd5e8802f-3da3-514d-b88a-fd530771f303', 2, v_acc_inv, 0.00, 918.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('b4f95a45-5dca-53da-ac04-ac7352316bb3', '168dd26f-b3e5-516a-a87a-aaab9c88cfbc', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-17T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '1fe286be-e529-57be-888b-8f529bbf6e21', '168dd26f-b3e5-516a-a87a-aaab9c88cfbc', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', v_main_center, 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 1, '3de96638-61fa-5ceb-b832-2874fa985c66',
        918.4000, 918.40, 'Known', 'd5e8802f-3da3-514d-b88a-fd530771f303', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-10-17T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0142-1', 'hash-TKT-SEED-0142-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0c2acac6-7693-5386-8137-482c7e4961d9', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-17T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 8310.62,
        StartedAt = '2026-10-17T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-17T16:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-17T16:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = '55f96bea-6606-5e2d-bdbe-1055021cc6f8' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '640547b9-53c8-5ddd-a814-fa44d5b7d6d7', '55f96bea-6606-5e2d-bdbe-1055021cc6f8', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 8310.62,
        'Visit #4 service for Polygon Siskiu D5', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-17T16:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Polygon', 'Siskiu D5', 'FF-SN-2026-0024', 'Murugan Selvam', 'Murugan Selvam', '2026-10-17T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'ce266a12-feb5-5f3b-b76e-50147570451b') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'ce266a12-feb5-5f3b-b76e-50147570451b', 'TKT-SEED-0143', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020010', 'swathi.n@example.com', 'Visit #5 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-18T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8511a756-2502-5c17-acb5-84c039332ade', 'ce266a12-feb5-5f3b-b76e-50147570451b', '9939a502-7d3a-59ac-9201-29c13d2e58c7', 'Pre-Ride Safety Inspection', 199.00, 1, 0.00, 199.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('8829ba8d-19ab-5c98-9db5-44ae81d169fd', 'ce266a12-feb5-5f3b-b76e-50147570451b', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'fbc05b07-26a5-57f9-985d-187173fd8591', 'ce266a12-feb5-5f3b-b76e-50147570451b', 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Integrated Headset Bearing 41.8mm', 520.00, 1, 0.00, 520.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '516b12c3-4a83-55d6-a66c-d06148ddf7c4', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'ConsumedInTicket', -1, 0,
        280.0000, 280.00, 'ce266a12-feb5-5f3b-b76e-50147570451b', 'fbc05b07-26a5-57f9-985d-187173fd8591', 'TKT-SEED-0143', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '516b12c3-4a83-55d6-a66c-d06148ddf7c4' WHERE Id = 'fbc05b07-26a5-57f9-985d-187173fd8591';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('05481489-d5aa-55b5-9f4f-56bc3cc35fd2', v_main_center, 'JE-WIP-TKT-SEED-0143-1', '2026-11-18'::date, 'TicketPartUsage', 'f94395f0-ba9f-5fa7-8be3-b8f091af6699', 'WIP TKT-SEED-0143 FF-BRG-HED', 280.00, 280.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0c22b35d-b3f4-5030-bf70-469ecda37014', '05481489-d5aa-55b5-9f4f-56bc3cc35fd2', 1, v_acc_wip, 280.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4c2534d8-b6b1-51ea-aa10-a724b10dff31', '05481489-d5aa-55b5-9f4f-56bc3cc35fd2', 2, v_acc_inv, 0.00, 280.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('1d229481-92b1-5f26-aff3-542f0d74f623', 'fbc05b07-26a5-57f9-985d-187173fd8591', 'ce266a12-feb5-5f3b-b76e-50147570451b', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f94395f0-ba9f-5fa7-8be3-b8f091af6699', 'fbc05b07-26a5-57f9-985d-187173fd8591', 'ce266a12-feb5-5f3b-b76e-50147570451b', v_main_center, 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 1, '516b12c3-4a83-55d6-a66c-d06148ddf7c4',
        280.0000, 280.00, 'Known', '05481489-d5aa-55b5-9f4f-56bc3cc35fd2', '5a1200dc-8829-517e-a041-c274654f6740', '2026-11-18T15:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0143-0', 'hash-TKT-SEED-0143-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('96e40ac4-4d9d-5e46-9408-01dd06472011', 'ce266a12-feb5-5f3b-b76e-50147570451b', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-18T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1791.24,
        StartedAt = '2026-11-18T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-18T17:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-18T17:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = 'ce266a12-feb5-5f3b-b76e-50147570451b' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f97a1601-3617-5965-81ea-5e38f1b3a1a0', 'ce266a12-feb5-5f3b-b76e-50147570451b', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1791.24,
        'Visit #5 service for Polygon Siskiu D5', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-18T17:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Polygon', 'Siskiu D5', 'FF-SN-2026-0024', 'Prakash Rajan', 'Prakash Rajan', '2026-11-18T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '899ce611-aa0e-50a5-ba8b-986d5a023427') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '899ce611-aa0e-50a5-ba8b-986d5a023427', 'TKT-SEED-0144', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', v_st_prog, v_prio_med, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020010', 'swathi.n@example.com', 'Visit #6 service for Polygon Siskiu D5',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-20T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 728, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('7aea55ad-edca-560c-8a8a-5ffe1d162e20', '899ce611-aa0e-50a5-ba8b-986d5a023427', '25cb1f1a-043c-5ac4-bd62-45b348e6f549', 'Basic Rider Fitting & Ergonomics', 750.00, 1, 0.00, 750.00, '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '853577fc-429b-5ce8-9955-4ee4d1189c72', '899ce611-aa0e-50a5-ba8b-986d5a023427', '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Alloy Platform Flat Pedals (Pair)', 850.00, 1, 0.00, 850.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '19d8b196-f4d7-507e-aab8-ff16e3215283', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'ConsumedInTicket', -1, 0,
        460.0000, 460.00, '899ce611-aa0e-50a5-ba8b-986d5a023427', '853577fc-429b-5ce8-9955-4ee4d1189c72', 'TKT-SEED-0144', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '19d8b196-f4d7-507e-aab8-ff16e3215283' WHERE Id = '853577fc-429b-5ce8-9955-4ee4d1189c72';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('1bf5783a-452a-586a-8aa1-67d8fcf98e0b', v_main_center, 'JE-WIP-TKT-SEED-0144-1', '2026-12-20'::date, 'TicketPartUsage', 'f4215b63-269d-53d0-8d76-5f257c91cc84', 'WIP TKT-SEED-0144 FF-PED-ALY', 460.00, 460.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6eb1b0d6-f838-533c-aebe-d3c4af9dc879', '1bf5783a-452a-586a-8aa1-67d8fcf98e0b', 1, v_acc_wip, 460.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a5daf25d-c68b-50aa-a650-bf2abf2465fb', '1bf5783a-452a-586a-8aa1-67d8fcf98e0b', 2, v_acc_inv, 0.00, 460.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('33ea5aab-c199-59c6-9d77-165afcb57045', '853577fc-429b-5ce8-9955-4ee4d1189c72', '899ce611-aa0e-50a5-ba8b-986d5a023427', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'f4215b63-269d-53d0-8d76-5f257c91cc84', '853577fc-429b-5ce8-9955-4ee4d1189c72', '899ce611-aa0e-50a5-ba8b-986d5a023427', v_main_center, '0e68cf8c-a92e-55d8-b988-bf59058edef2', 1, '19d8b196-f4d7-507e-aab8-ff16e3215283',
        460.0000, 460.00, 'Known', '1bf5783a-452a-586a-8aa1-67d8fcf98e0b', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-12-20T16:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0144-0', 'hash-TKT-SEED-0144-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ef431782-c23e-5b38-8701-787a51f69b63', '899ce611-aa0e-50a5-ba8b-986d5a023427', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-20T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1837.00,
        StartedAt = '2026-12-20T14:45:00+05:30'::timestamptz, CompletedAt = '2026-12-20T18:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-12-20T18:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = '899ce611-aa0e-50a5-ba8b-986d5a023427' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'f34288eb-b104-5fed-96d6-c606aa6d69c1', '899ce611-aa0e-50a5-ba8b-986d5a023427', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 1837.00,
        'Visit #6 service for Polygon Siskiu D5', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-12-20T18:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Polygon', 'Siskiu D5', 'FF-SN-2026-0024', 'Vignesh Balaji', 'Vignesh Balaji', '2026-12-20T18:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', 'TKT-SEED-0145', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_ready, v_prio_high, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020010', 'swathi.n@example.com', 'Visit #1 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-07-14T11:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('0522c22c-c650-5f8e-8ada-1c0e1d728d2c', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', '225df23e-e912-5068-a538-782805c95931', 'Pro Endurance Bike Fit', 1800.00, 1, 0.00, 1800.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4a4292be-f58c-5c92-a80d-e787aebd4110', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', '97045b1d-ff9f-58ec-b273-4c8aa549828d', 'General Bicycle Service', 549.00, 1, 0.00, 549.00, '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '482c3edc-34b8-55a4-829e-6ca9913f9c08', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'EVA Cushion Road Handlebar Tape', 599.00, 1, 0.00, 599.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0578c531-8a74-563f-ae6a-121ad0db6032', '482c3edc-34b8-55a4-829e-6ca9913f9c08', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', v_main_center, '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '6096a3ca-4364-5b36-93aa-cf015d9670f8', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Waterproof Polyurea Bearing Grease 100g', 350.00, 1, 0.00, 350.00,
        v_main_center, 1, 0, 0, 18.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('976daa3f-460c-58d1-80f3-02f24b50fe59', '6096a3ca-4364-5b36-93aa-cf015d9670f8', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', v_main_center, '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'Reserved', 1, 2, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-14T09:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('f21c3a6d-ef7d-5278-a967-fd780f0ee287', 'a021565e-ae8c-5fdb-8f1b-2195b0d1703d', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-07-14T09:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'f7c7f299-2697-5d98-af44-83f66bdfd9d7') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'f7c7f299-2697-5d98-af44-83f66bdfd9d7', 'TKT-SEED-0146', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_prog, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020010', 'swathi.n@example.com', 'Visit #2 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-08-15T12:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('31419973-b7dc-581f-bc8f-eeccb3cba5f5', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3', 'Handlebar Tape / Grip Replacement', 250.00, 1, 0.00, 250.00, '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '3999b704-2215-5769-ac7b-8fdede7bb383', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', '95293448-aa67-53bc-9d84-6bb4a162197d', 'Wet Weather Ceramic Chain Lube 120ml', 450.00, 1, 0.00, 450.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'd000d3e1-8d60-514a-9656-cadf151c0a94', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'ConsumedInTicket', -1, 0,
        230.0000, 230.00, 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', '3999b704-2215-5769-ac7b-8fdede7bb383', 'TKT-SEED-0146', 'Technician confirmed usage', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'd000d3e1-8d60-514a-9656-cadf151c0a94' WHERE Id = '3999b704-2215-5769-ac7b-8fdede7bb383';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('9cf4dbac-de16-5bb0-b812-273505bcc243', v_main_center, 'JE-WIP-TKT-SEED-0146-1', '2026-08-15'::date, 'TicketPartUsage', '4b77563d-66af-5b52-8fe2-2f81a3ca7c12', 'WIP TKT-SEED-0146 FF-LUB-WET', 230.00, 230.00, 'Posted', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0a47c7ef-c09f-56fd-b6c6-149e9b6df66b', '9cf4dbac-de16-5bb0-b812-273505bcc243', 1, v_acc_wip, 230.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ad9a316f-b4fd-59ca-88a8-2c41c22d9b67', '9cf4dbac-de16-5bb0-b812-273505bcc243', 2, v_acc_inv, 0.00, 230.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('a9165168-fb10-5c97-87af-b2a260b69225', '3999b704-2215-5769-ac7b-8fdede7bb383', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-15T10:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '4b77563d-66af-5b52-8fe2-2f81a3ca7c12', '3999b704-2215-5769-ac7b-8fdede7bb383', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', v_main_center, '95293448-aa67-53bc-9d84-6bb4a162197d', 1, 'd000d3e1-8d60-514a-9656-cadf151c0a94',
        230.0000, 230.00, 'Known', '9cf4dbac-de16-5bb0-b812-273505bcc243', 'e95fc332-e261-5430-9786-84e8e0b6654d', '2026-08-15T12:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0146-0', 'hash-TKT-SEED-0146-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0e1eb4a8-7386-545d-986b-4133f00097af', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-08-15T10:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 826.00,
        StartedAt = '2026-08-15T10:45:00+05:30'::timestamptz, CompletedAt = '2026-08-15T14:15:00+05:30'::timestamptz, CompletedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-08-15T14:15:00+05:30'::timestamptz, UpdatedBy = 'e95fc332-e261-5430-9786-84e8e0b6654d'
    WHERE Id = 'f7c7f299-2697-5d98-af44-83f66bdfd9d7' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ce26d9b3-1021-5e92-9c5d-1b23ff82f583', 'f7c7f299-2697-5d98-af44-83f66bdfd9d7', '02ba34b3-5c73-5064-99e4-001df7b2b67c', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'e95fc332-e261-5430-9786-84e8e0b6654d', v_st_comp, 826.00,
        'Visit #2 service for Cannondale Quick 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-08-15T14:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Cannondale', 'Quick 4', 'FF-SN-2024-0025', 'Murugan Selvam', 'Murugan Selvam', '2026-08-15T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '80101b6e-7d9b-55f9-b66d-0d687ca38a97') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '80101b6e-7d9b-55f9-b66d-0d687ca38a97', 'TKT-SEED-0147', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_prog, v_prio_med, '5a1200dc-8829-517e-a041-c274654f6740',
        '+919000020010', 'swathi.n@example.com', 'Visit #3 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-09-16T13:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('13bbd297-6ebd-532b-aa35-b0afde0e011e', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38', 'Pedal & Cleat Servicing', 220.00, 1, 0.00, 220.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('5f16d269-57e3-50c8-afed-51ba1436b792', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', 'c8ff13c6-5125-5cf8-b00b-a344cb276391', 'Brake Pad Replacement (Pair)', 180.00, 1, 0.00, 180.00, '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'e227b07b-1f8d-530c-8063-cb74f2ce2ee9', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Tubeless Tyre Sealant 250ml', 620.00, 1, 0.00, 620.00,
        NULL, v_main_center, 0, 1, 0, 18.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '2792a965-07d4-5e53-92e0-01709387acf8', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'ConsumedInTicket', -1, 0,
        340.0000, 340.00, '80101b6e-7d9b-55f9-b66d-0d687ca38a97', 'e227b07b-1f8d-530c-8063-cb74f2ce2ee9', 'TKT-SEED-0147', 'Technician confirmed usage', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '2792a965-07d4-5e53-92e0-01709387acf8' WHERE Id = 'e227b07b-1f8d-530c-8063-cb74f2ce2ee9';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c1b01b86-fcb9-5d0f-ad14-ae89454c74b8', v_main_center, 'JE-WIP-TKT-SEED-0147-1', '2026-09-16'::date, 'TicketPartUsage', 'b5dc0130-d3db-56f9-b2b0-5c6cdc012ea3', 'WIP TKT-SEED-0147 FF-SLT-250', 340.00, 340.00, 'Posted', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe49c091-a4a2-5ff2-914c-f21792f89c2d', 'c1b01b86-fcb9-5d0f-ad14-ae89454c74b8', 1, v_acc_wip, 340.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4dae87c0-ae94-5f2e-93a6-ca5eacade606', 'c1b01b86-fcb9-5d0f-ad14-ae89454c74b8', 2, v_acc_inv, 0.00, 340.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('1590d96c-bb2b-5788-b67c-8ef797bfd2c4', 'e227b07b-1f8d-530c-8063-cb74f2ce2ee9', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T11:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        'b5dc0130-d3db-56f9-b2b0-5c6cdc012ea3', 'e227b07b-1f8d-530c-8063-cb74f2ce2ee9', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', v_main_center, '282a52e2-2d32-5886-bd83-06cb00cb701d', 1, '2792a965-07d4-5e53-92e0-01709387acf8',
        340.0000, 340.00, 'Known', 'c1b01b86-fcb9-5d0f-ad14-ae89454c74b8', '5a1200dc-8829-517e-a041-c274654f6740', '2026-09-16T13:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0147-0', 'hash-TKT-SEED-0147-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('26520fa9-31f4-5ad2-b0d8-5557f80b0a0f', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', '5a1200dc-8829-517e-a041-c274654f6740', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-09-16T11:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1203.60,
        StartedAt = '2026-09-16T11:45:00+05:30'::timestamptz, CompletedAt = '2026-09-16T15:15:00+05:30'::timestamptz, CompletedBy = '5a1200dc-8829-517e-a041-c274654f6740',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-09-16T15:15:00+05:30'::timestamptz, UpdatedBy = '5a1200dc-8829-517e-a041-c274654f6740'
    WHERE Id = '80101b6e-7d9b-55f9-b66d-0d687ca38a97' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'ddbcde87-68b8-550d-9447-bf5b26d73b95', '80101b6e-7d9b-55f9-b66d-0d687ca38a97', '02ba34b3-5c73-5064-99e4-001df7b2b67c', 'eb015660-48de-5cf9-8a71-db8e063245d2', '5a1200dc-8829-517e-a041-c274654f6740', '5a1200dc-8829-517e-a041-c274654f6740', v_st_comp, 1203.60,
        'Visit #3 service for Cannondale Quick 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-09-16T15:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Cannondale', 'Quick 4', 'FF-SN-2024-0025', 'Prakash Rajan', 'Prakash Rajan', '2026-09-16T15:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'a244737e-7281-5194-80fc-81026aca046c') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'a244737e-7281-5194-80fc-81026aca046c', 'TKT-SEED-0148', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_prog, v_prio_low, '92650f12-9a09-5f55-8a24-ab438897ba54',
        '+919000020010', 'swathi.n@example.com', 'Visit #4 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-10-18T14:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('434a24ab-48f3-5f72-86c4-efa19e000ebb', 'a244737e-7281-5194-80fc-81026aca046c', 'c4831d53-269d-590e-9adf-94029a1022f6', 'Premium Foam Wash & Wax', 299.00, 1, 0.00, 299.00, '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        'f4f627b2-1ea7-5761-878c-c176a2706f78', 'a244737e-7281-5194-80fc-81026aca046c', 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', '10-Speed Bicycle Chain with Master Link', 1250.00, 1, 0.00, 1250.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        '5db0cfaf-2c9f-50ab-be84-2795f29124da', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'ConsumedInTicket', -1, 0,
        790.4000, 790.40, 'a244737e-7281-5194-80fc-81026aca046c', 'f4f627b2-1ea7-5761-878c-c176a2706f78', 'TKT-SEED-0148', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = '5db0cfaf-2c9f-50ab-be84-2795f29124da' WHERE Id = 'f4f627b2-1ea7-5761-878c-c176a2706f78';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c4162c9e-cfa2-566c-8668-cf1f2aea3045', v_main_center, 'JE-WIP-TKT-SEED-0148-1', '2026-10-18'::date, 'TicketPartUsage', '46b304be-c120-53e5-b322-e612b5a7d3e2', 'WIP TKT-SEED-0148 FF-CHN-10S', 790.40, 790.40, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f1dabb56-3d9f-5e68-8cc7-0d20038c7a50', 'c4162c9e-cfa2-566c-8668-cf1f2aea3045', 1, v_acc_wip, 790.40, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5415aec6-79f1-5c14-af06-59147633d21f', 'c4162c9e-cfa2-566c-8668-cf1f2aea3045', 2, v_acc_inv, 0.00, 790.40, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('0193daf0-214c-5c53-83b5-fb0c2e0cf689', 'f4f627b2-1ea7-5761-878c-c176a2706f78', 'a244737e-7281-5194-80fc-81026aca046c', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '46b304be-c120-53e5-b322-e612b5a7d3e2', 'f4f627b2-1ea7-5761-878c-c176a2706f78', 'a244737e-7281-5194-80fc-81026aca046c', v_main_center, 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 1, '5db0cfaf-2c9f-50ab-be84-2795f29124da',
        790.4000, 790.40, 'Known', 'c4162c9e-cfa2-566c-8668-cf1f2aea3045', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0148-0', 'hash-TKT-SEED-0148-0'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        InventoryTransactionId, ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '1a5d29e4-e9a4-5003-bfe2-e8729666d996', 'a244737e-7281-5194-80fc-81026aca046c', 'b3659d0b-168c-5c87-89df-b08d66e7df76', '10-Speed Cassette 11-36T', 2100.00, 1, 0.00, 2100.00,
        NULL, v_main_center, 0, 1, 0, 12.00, 'Used', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.InventoryTransactions (
        Id, ServiceCenterId, ProductId, TransactionType, QuantityChange, QuantityAfter,
        UnitCost, TotalCost, TicketId, TicketPartId, ReferenceNumber, Notes, CreatedByUserId, CreatedAt
    ) VALUES (
        'c65ef87e-694c-55fb-8762-3f4b83021802', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'ConsumedInTicket', -1, 0,
        1300.0000, 1300.00, 'a244737e-7281-5194-80fc-81026aca046c', '1a5d29e4-e9a4-5003-bfe2-e8729666d996', 'TKT-SEED-0148', 'Technician confirmed usage', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    UPDATE public.TicketParts SET InventoryTransactionId = 'c65ef87e-694c-55fb-8762-3f4b83021802' WHERE Id = '1a5d29e4-e9a4-5003-bfe2-e8729666d996';

    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('57f6c053-610e-55b8-8f27-74230b263fb7', v_main_center, 'JE-WIP-TKT-SEED-0148-2', '2026-10-18'::date, 'TicketPartUsage', '4c936c6a-ac94-53bf-951d-f7eacbf22a60', 'WIP TKT-SEED-0148 FF-CAS-10S', 1300.00, 1300.00, 'Posted', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4b4008b-2429-567a-996f-5c3b43bb53ec', '57f6c053-610e-55b8-8f27-74230b263fb7', 1, v_acc_wip, 1300.00, 0.00, 'WIP Clearing') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7d942b00-cc58-5dac-aaf0-3f31b32c987c', '57f6c053-610e-55b8-8f27-74230b263fb7', 2, v_acc_inv, 0.00, 1300.00, 'Inventory consumed') ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('3f748e87-34a1-5476-82db-375072047292', '1a5d29e4-e9a4-5003-bfe2-e8729666d996', 'a244737e-7281-5194-80fc-81026aca046c', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 'Reserved', 1, 1, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T12:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartUsageEvents (
        Id, TicketPartId, TicketId, ServiceCenterId, ProductId, Quantity, InventoryTransactionId,
        UnitCostSnapshot, TotalCostSnapshot, CostValuationStatus, WipJournalEntryId, ConfirmedByUserId, ConfirmedAt, IdempotencyKey, RequestHash
    ) VALUES (
        '4c936c6a-ac94-53bf-951d-f7eacbf22a60', '1a5d29e4-e9a4-5003-bfe2-e8729666d996', 'a244737e-7281-5194-80fc-81026aca046c', v_main_center, 'b3659d0b-168c-5c87-89df-b08d66e7df76', 1, 'c65ef87e-694c-55fb-8762-3f4b83021802',
        1300.0000, 1300.00, 'Known', '57f6c053-610e-55b8-8f27-74230b263fb7', '92650f12-9a09-5f55-8a24-ab438897ba54', '2026-10-18T14:15:00+05:30'::timestamptz, 'seed-use-TKT-SEED-0148-1', 'hash-TKT-SEED-0148-1'
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('ab3ab7aa-b187-5660-a157-05618e7e9e33', 'a244737e-7281-5194-80fc-81026aca046c', '92650f12-9a09-5f55-8a24-ab438897ba54', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-10-18T12:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 4104.82,
        StartedAt = '2026-10-18T12:45:00+05:30'::timestamptz, CompletedAt = '2026-10-18T16:15:00+05:30'::timestamptz, CompletedBy = '92650f12-9a09-5f55-8a24-ab438897ba54',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-10-18T16:15:00+05:30'::timestamptz, UpdatedBy = '92650f12-9a09-5f55-8a24-ab438897ba54'
    WHERE Id = 'a244737e-7281-5194-80fc-81026aca046c' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        '307e901b-2472-5cb9-9cbe-bd311c613f4d', 'a244737e-7281-5194-80fc-81026aca046c', '02ba34b3-5c73-5064-99e4-001df7b2b67c', 'eb015660-48de-5cf9-8a71-db8e063245d2', '92650f12-9a09-5f55-8a24-ab438897ba54', '92650f12-9a09-5f55-8a24-ab438897ba54', v_st_comp, 4104.82,
        'Visit #4 service for Cannondale Quick 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-10-18T16:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Cannondale', 'Quick 4', 'FF-SN-2024-0025', 'Vignesh Balaji', 'Vignesh Balaji', '2026-10-18T16:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = '0718efb6-b14a-520e-8c2c-2c062f08b0b1') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        '0718efb6-b14a-520e-8c2c-2c062f08b0b1', 'TKT-SEED-0149', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_prog, v_prio_med, 'be465642-17c7-5ab1-97a0-9edace362435',
        '+919000020010', 'swathi.n@example.com', 'Visit #5 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-11-19T15:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T13:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('9dfdccb6-7f5b-5dff-a4fb-8900541ebccb', '0718efb6-b14a-520e-8c2c-2c062f08b0b1', 'b4df7a0a-7d6e-536a-823d-16aee91cdb70', 'E-Bike Firmware & Sensor Check', 650.00, 1, 0.00, 650.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('4c43494d-425a-51a0-8b68-3f44966f01bc', '0718efb6-b14a-520e-8c2c-2c062f08b0b1', 'f5a22df8-fb82-5287-9466-2e5594459d57', 'Brake Cable & Housing Replacement', 280.00, 1, 0.00, 280.00, '2026-11-19T13:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('0731ad11-9c63-50ab-84f6-44d5670384b1', '0718efb6-b14a-520e-8c2c-2c062f08b0b1', 'be465642-17c7-5ab1-97a0-9edace362435', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-11-19T13:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    UPDATE public.Tickets
    SET StatusId = v_st_comp, IsLocked = TRUE, FinalAmount = 1038.40,
        StartedAt = '2026-11-19T13:45:00+05:30'::timestamptz, CompletedAt = '2026-11-19T17:15:00+05:30'::timestamptz, CompletedBy = 'be465642-17c7-5ab1-97a0-9edace362435',
        Diagnosis = 'Checked wear and alignment', WorkPerformed = 'Completed requested services and parts replacement',
        CompletionNotes = 'Quality checked and test ridden', UpdatedAt = '2026-11-19T17:15:00+05:30'::timestamptz, UpdatedBy = 'be465642-17c7-5ab1-97a0-9edace362435'
    WHERE Id = '0718efb6-b14a-520e-8c2c-2c062f08b0b1' AND IsLocked = FALSE;

    INSERT INTO public.ServiceHistory (
        Id, TicketId, CycleId, CustomerId, TechnicianId, CompletedBy, StatusId, FinalAmount,
        ServiceDescription, Diagnosis, WorkPerformed, CompletionNotes, ServiceDate,
        CustomerName, CustomerPhone, CycleBrand, CycleModel, CycleSerialNumber, TechnicianName, CompletedByName, CreatedAt
    ) VALUES (
        'feba4379-5d7f-548e-8c7b-0d4ae8842be2', '0718efb6-b14a-520e-8c2c-2c062f08b0b1', '02ba34b3-5c73-5064-99e4-001df7b2b67c', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'be465642-17c7-5ab1-97a0-9edace362435', 'be465642-17c7-5ab1-97a0-9edace362435', v_st_comp, 1038.40,
        'Visit #5 service for Cannondale Quick 4', 'Checked wear and alignment', 'Completed requested services and parts replacement', 'Quality checked and test ridden', '2026-11-19T17:15:00+05:30'::timestamptz,
        'Swathi Narayanan', '+919000020010', 'Cannondale', 'Quick 4', 'FF-SN-2024-0025', 'Senthil Kumar', 'Senthil Kumar', '2026-11-19T17:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM public.Tickets WHERE Id = 'd95ad3d7-9308-5ce6-aa96-220294135bba') THEN
    INSERT INTO public.Tickets (
        Id, TicketNumber, ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
        ContactPhone, ContactEmail, Description, FulfillmentType, Metadata, CreatedBy, CreatedAt, IsLocked
    ) VALUES (
        'd95ad3d7-9308-5ce6-aa96-220294135bba', 'TKT-SEED-0150', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', v_st_ready, v_prio_med, 'e95fc332-e261-5430-9786-84e8e0b6654d',
        '+919000020010', 'swathi.n@example.com', 'Visit #6 service for Cannondale Quick 4',
        'WalkIn', '{"inspection": {"brakeCheck": true, "gearShiftCheck": true, "wheelTrueCheck": true, "tyrePressureCheck": true, "torqueSafetyCheck": true, "completedAt": "2026-12-21T16:15:00+05:30"}, "riderFit": {"saddleHeightMm": 729, "stemLengthMm": 90}}'::jsonb, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz, FALSE
    );
    INSERT INTO public.TicketServices (Id, TicketId, ServiceId, ServiceName, UnitPrice, Quantity, DiscountAmount, TotalPrice, CreatedAt)
    VALUES ('56d24a37-b31e-53ae-8c8a-d91f5a624c0f', 'd95ad3d7-9308-5ce6-aa96-220294135bba', '3e211f14-7808-51b6-b132-4542cb63976b', 'Travel Bike Box Packing', 799.00, 1, 0.00, 799.00, '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketParts (
        Id, TicketId, ProductId, ProductName, UnitPrice, Quantity, DiscountAmount, TotalPrice,
        ServiceCenterId, ReservedQuantity, ConsumedQuantity, ReleasedQuantity, GstRate, LineStatus, CreatedByUserId, CreatedAt
    ) VALUES (
        '728ccaac-b368-5a93-bc7e-b1f23a2ec1fb', 'd95ad3d7-9308-5ce6-aa96-220294135bba', '324e4106-e37f-57d1-9efb-3ec3dc184e78', '11-Speed Cassette 11-42T', 3200.00, 1, 0.00, 3200.00,
        v_main_center, 1, 0, 0, 12.00, 'Reserved', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;

    INSERT INTO public.TicketPartReservationEvents (Id, TicketPartId, TicketId, ServiceCenterId, ProductId, EventType, QuantityDelta, ReservedAfter, ActorUserId, CreatedAt)
    VALUES ('daaf856f-d0c3-5ce4-8df3-7cf927b38471', '728ccaac-b368-5a93-bc7e-b1f23a2ec1fb', 'd95ad3d7-9308-5ce6-aa96-220294135bba', v_main_center, '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'Reserved', 1, 3, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T14:15:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.TicketNotes (Id, TicketId, UserId, Note, IsInternal, CreatedAt)
    VALUES ('1e737838-b8f8-51ca-9dd8-12c76db1cb9f', 'd95ad3d7-9308-5ce6-aa96-220294135bba', 'e95fc332-e261-5430-9786-84e8e0b6654d', 'Inspected drivetrain, brakes and wheel trueness.', FALSE, '2026-12-21T14:45:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    END IF;

    -- Sync ReservedQuantity and TotalInventoryValue after ticket consumption & reservations
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 28217.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 20550.40
    WHERE ServiceCenterId = v_main_center AND ProductId = 'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 2, TotalInventoryValue = 11146.56
    WHERE ServiceCenterId = v_main_center AND ProductId = '61eb4d2c-0755-524a-9879-a43690432645';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 5058.09
    WHERE ServiceCenterId = v_main_center AND ProductId = '42451a74-1791-56ae-86d0-182750052a3c';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 20508.80
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a5ae0317-bd66-5fda-9789-ed92f18cff17';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 24065.60
    WHERE ServiceCenterId = v_main_center AND ProductId = '49b3d96f-d118-5dc3-846a-1ee5a84562b7';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 31200.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b3659d0b-168c-5c87-89df-b08d66e7df76';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 3, TotalInventoryValue = 65052.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '324e4106-e37f-57d1-9efb-3ec3dc184e78';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2714.40
    WHERE ServiceCenterId = v_main_center AND ProductId = '3a0bf342-311b-521c-a237-f3474de4fc29';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 9293.14
    WHERE ServiceCenterId = v_main_center AND ProductId = 'cbe07411-9b63-5e84-951a-b9e52fe9eb94';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 6556.81
    WHERE ServiceCenterId = v_main_center AND ProductId = '8caa126d-744d-543b-9d02-ad4e98cb7911';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1203.75
    WHERE ServiceCenterId = v_main_center AND ProductId = '016241b2-5c37-54f1-8573-28aa81d90b2a';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 3, TotalInventoryValue = 1681.43
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b1036509-82c8-5cf6-851d-a12c7d9de112';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2386.80
    WHERE ServiceCenterId = v_main_center AND ProductId = '6f87c3a3-0b24-5f64-9a94-b376278a53ed';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 3147.24
    WHERE ServiceCenterId = v_main_center AND ProductId = 'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1733.87
    WHERE ServiceCenterId = v_main_center AND ProductId = '72b874cd-b074-5bf9-849d-4514244df569';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2567.81
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c05d0962-740f-5c43-909f-4373da9e3b5f';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 4, TotalInventoryValue = 2988.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '5525922f-3a73-5733-bd5f-6e9e6650c9d6';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 12328.40
    WHERE ServiceCenterId = v_main_center AND ProductId = '96a89fab-96d1-56dd-a779-1772b0601268';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 16548.10
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a92e9603-8f84-53d2-8cea-69bd9f55ddbb';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 16160.10
    WHERE ServiceCenterId = v_main_center AND ProductId = '10baa4b3-114a-5446-9848-11c0276f3e55';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 11461.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 3, TotalInventoryValue = 22410.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '746e1203-0c32-55f8-9582-5e3b9820f8b1';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 21787.50
    WHERE ServiceCenterId = v_main_center AND ProductId = 'f4228fcf-45a3-5647-8e45-074218689bd7';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 10346.25
    WHERE ServiceCenterId = v_main_center AND ProductId = '35e193a9-67bd-5144-b0dd-cb67f56965c9';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 665.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'ac13cda2-ade5-5591-bac4-7e80c79e4252';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1400.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 2, TotalInventoryValue = 3900.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '3d9bff02-d106-52f0-9061-a19cce709ff0';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 7347.20
    WHERE ServiceCenterId = v_main_center AND ProductId = 'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2760.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '0e68cf8c-a92e-55d8-b988-bf59058edef2';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 8250.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'b5febd91-02c0-5383-ac21-18fa03423b50';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1440.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'e0fa9950-66cf-5faf-a80a-cd1c964bbb06';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 2, TotalInventoryValue = 3472.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '869dc8b8-f976-573a-9d5d-dc5641d34b07';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2880.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '841811d0-cc80-57d7-9519-170f22a77438';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 4320.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c2e9399c-a833-5408-87fa-1ead4e7b8bb8';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1150.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '95293448-aa67-53bc-9d84-6bb4a162197d';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2340.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '40f6dc26-a83e-5119-8724-546e61894e95';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 2, TotalInventoryValue = 2124.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '3b5a01d6-ad07-5f4b-8d7c-241c6b167375';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1700.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '282a52e2-2d32-5886-bd83-06cb00cb701d';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 4900.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '54d130ba-80e7-5d43-ae89-09b2ad0baa04';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 480.00
    WHERE ServiceCenterId = v_main_center AND ProductId = 'c97f4d13-18bc-5dfe-b2ee-731fc6242550';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 520.80
    WHERE ServiceCenterId = v_main_center AND ProductId = '5ec36ed8-76df-5aa9-b94f-4a40d8564021';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 960.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '2f4d3722-f0b6-5363-9d4c-3cd9a34502b0';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 720.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '8a3d17e2-8918-524b-b36a-eb2abf418b60';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 870.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '6ed6c400-8e18-5da4-8f7a-614628aff161';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1097.40
    WHERE ServiceCenterId = v_main_center AND ProductId = '2fd901ae-cc3c-541c-81d7-6ba898134f5a';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 195.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '2aca2a35-421c-5d34-a191-7e7edce75fdb';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 420.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '300fcc50-4c8f-53a1-bc95-4fbf0383477c';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 2850.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '6ad34522-39b5-511f-aa89-6c1f30e8b40a';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 1814.40
    WHERE ServiceCenterId = v_main_center AND ProductId = 'd06891f9-e556-52fd-8653-18f095bbaf8d';
    UPDATE public.ServiceCenterInventory
    SET ReservedQuantity = 0, TotalInventoryValue = 360.00
    WHERE ServiceCenterId = v_main_center AND ProductId = '938be949-fcb4-57df-9bfc-1bfef556ee6c';
END $$;
COMMIT;
