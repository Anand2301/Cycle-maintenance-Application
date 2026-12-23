-- =============================================================================
-- 13-accounts-and-expenses.sql: 36 Workshop Expenses & Double-Entry Journals
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
    v_acc_cash UUID; v_acc_upi UUID;
    v_cat_id UUID; v_exp_acc_id UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';
    SELECT Id INTO STRICT v_acc_cash FROM public.Accounts WHERE Code = '1100';
    SELECT Id INTO STRICT v_acc_upi FROM public.Accounts WHERE Code = '1110';

    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('572ef676-c3f6-537a-82c6-bab4544a0851', v_main_center, 'JE-EXP-0001', '2026-07-21'::date, 'ManualExpense', '09d6d944-5b78-5e68-84ff-fe8ad37b6fff', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('d025e0d9-4d7d-54f0-a3a1-b69b07f4128a', '572ef676-c3f6-537a-82c6-bab4544a0851', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48cddfc0-7930-5b39-b0e4-5c7a186561ca', '572ef676-c3f6-537a-82c6-bab4544a0851', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('09d6d944-5b78-5e68-84ff-fe8ad37b6fff', v_main_center, 'EXP-SEED-0001', '2026-07-21'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-1', 'Posted', '572ef676-c3f6-537a-82c6-bab4544a0851', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8a5b32d8-9ba5-57fb-9493-0767d2541ba1', v_main_center, 'JE-EXP-0002', '2026-07-22'::date, 'ManualExpense', 'd1e721c2-a612-5ad6-8e94-0243cde28786', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('b2a8f04b-0e72-5747-89d3-edc103a735d9', '8a5b32d8-9ba5-57fb-9493-0767d2541ba1', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('993014a6-721b-5952-ba23-61211b169bb8', '8a5b32d8-9ba5-57fb-9493-0767d2541ba1', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('d1e721c2-a612-5ad6-8e94-0243cde28786', v_main_center, 'EXP-SEED-0002', '2026-07-22'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-2', 'Posted', '8a5b32d8-9ba5-57fb-9493-0767d2541ba1', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('0ecf600b-4096-5923-bf52-c06feb63633b', v_main_center, 'JE-EXP-0003', '2026-07-23'::date, 'ManualExpense', '80806852-b573-5ef2-aefb-9a5018dad9bb', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-23T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fae8f2f3-3747-5d3f-9faf-c4f8187a4a08', '0ecf600b-4096-5923-bf52-c06feb63633b', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8d7b33c9-87d2-5aa6-a4d5-52c2777dd5d1', '0ecf600b-4096-5923-bf52-c06feb63633b', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('80806852-b573-5ef2-aefb-9a5018dad9bb', v_main_center, 'EXP-SEED-0003', '2026-07-23'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-3', 'Posted', '0ecf600b-4096-5923-bf52-c06feb63633b', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-23T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c09c2134-c640-5a01-aff8-a8ec9ec0638c', v_main_center, 'JE-EXP-0004', '2026-07-24'::date, 'ManualExpense', '01daa32c-97fb-5d0f-9bc7-ad4157bc1e0a', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-24T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f06b9709-f81d-57a1-ba85-a69bdcaae00b', 'c09c2134-c640-5a01-aff8-a8ec9ec0638c', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('08f40112-383a-5c5f-a1cf-0c50dda8b7fe', 'c09c2134-c640-5a01-aff8-a8ec9ec0638c', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('01daa32c-97fb-5d0f-9bc7-ad4157bc1e0a', v_main_center, 'EXP-SEED-0004', '2026-07-24'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-4', 'Posted', 'c09c2134-c640-5a01-aff8-a8ec9ec0638c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-24T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fdb950b4-e019-5fd8-8311-1eae857fc601', v_main_center, 'JE-EXP-0005', '2026-07-20'::date, 'ManualExpense', 'c83b3647-e182-51d2-8990-c4ced091f4c7', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7c93f850-5cfb-52e5-80b8-92169b03f6f2', 'fdb950b4-e019-5fd8-8311-1eae857fc601', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a3239b74-2057-5f3b-8559-4db4903141a4', 'fdb950b4-e019-5fd8-8311-1eae857fc601', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('c83b3647-e182-51d2-8990-c4ced091f4c7', v_main_center, 'EXP-SEED-0005', '2026-07-20'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-5', 'Posted', 'fdb950b4-e019-5fd8-8311-1eae857fc601', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('a0d6c941-e777-5724-8a53-87445ac27d6e', v_main_center, 'JE-EXP-0006', '2026-07-21'::date, 'ManualExpense', 'edafa3d7-65a3-5089-822e-cbe3dd64455c', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('08016e60-0282-5128-9904-349b2d55b1e2', 'a0d6c941-e777-5724-8a53-87445ac27d6e', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ea0269a1-774b-528d-927b-7eb02ac61fd6', 'a0d6c941-e777-5724-8a53-87445ac27d6e', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('edafa3d7-65a3-5089-822e-cbe3dd64455c', v_main_center, 'EXP-SEED-0006', '2026-07-21'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-6', 'Posted', 'a0d6c941-e777-5724-8a53-87445ac27d6e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d69dc4db-ddcf-5ae2-bdfd-62c36930e48d', v_main_center, 'JE-EXP-0007', '2026-08-21'::date, 'ManualExpense', '07f77b90-0e05-5811-981c-143569ce8de0', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4091563b-4157-560e-85f9-0e9d99d5bb22', 'd69dc4db-ddcf-5ae2-bdfd-62c36930e48d', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('52d0ee36-fd16-5173-8cb8-2c567fe6bd91', 'd69dc4db-ddcf-5ae2-bdfd-62c36930e48d', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('07f77b90-0e05-5811-981c-143569ce8de0', v_main_center, 'EXP-SEED-0007', '2026-08-21'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-7', 'Posted', 'd69dc4db-ddcf-5ae2-bdfd-62c36930e48d', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('533b6484-55ef-5daf-8eb7-72e0d2b9aacb', v_main_center, 'JE-EXP-0008', '2026-08-22'::date, 'ManualExpense', 'b8a556f1-195d-5fe9-866c-9ae929983c17', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('233bd395-6e22-51c5-a3c8-6439aa684a1f', '533b6484-55ef-5daf-8eb7-72e0d2b9aacb', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('02d1066d-15d3-53f4-af55-64402ec280e0', '533b6484-55ef-5daf-8eb7-72e0d2b9aacb', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('b8a556f1-195d-5fe9-866c-9ae929983c17', v_main_center, 'EXP-SEED-0008', '2026-08-22'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-8', 'Posted', '533b6484-55ef-5daf-8eb7-72e0d2b9aacb', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f2faff42-2a06-5ed0-b42c-b64be4d786b0', v_main_center, 'JE-EXP-0009', '2026-08-23'::date, 'ManualExpense', 'dc7afde3-81d7-55f1-bdf2-d4c7e8f0be42', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-23T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9a560248-bbcf-513a-89e3-895a25c9351e', 'f2faff42-2a06-5ed0-b42c-b64be4d786b0', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e5491207-e3d3-5468-a8d7-1342fbcf1602', 'f2faff42-2a06-5ed0-b42c-b64be4d786b0', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('dc7afde3-81d7-55f1-bdf2-d4c7e8f0be42', v_main_center, 'EXP-SEED-0009', '2026-08-23'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-9', 'Posted', 'f2faff42-2a06-5ed0-b42c-b64be4d786b0', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-23T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('bb5df0aa-9384-5b3d-b00a-2610796d0cec', v_main_center, 'JE-EXP-0010', '2026-08-19'::date, 'ManualExpense', '07850cd0-1687-5c8a-b17c-96e8c3223151', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f8f8347b-e4d2-576b-ac44-bb33f7d373da', 'bb5df0aa-9384-5b3d-b00a-2610796d0cec', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ea7ec574-7141-5fc3-8f9c-ed30bc286e4e', 'bb5df0aa-9384-5b3d-b00a-2610796d0cec', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('07850cd0-1687-5c8a-b17c-96e8c3223151', v_main_center, 'EXP-SEED-0010', '2026-08-19'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-10', 'Posted', 'bb5df0aa-9384-5b3d-b00a-2610796d0cec', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c316d6e1-8c28-5625-b607-c0b2237e9901', v_main_center, 'JE-EXP-0011', '2026-08-20'::date, 'ManualExpense', '4d880cc2-2fd8-5517-96b0-2afdcedcae94', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('463d936e-cc20-5eee-90b1-d49bb0cc26f2', 'c316d6e1-8c28-5625-b607-c0b2237e9901', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('739bea39-dd0c-591e-9b8f-be12be02d9d7', 'c316d6e1-8c28-5625-b607-c0b2237e9901', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('4d880cc2-2fd8-5517-96b0-2afdcedcae94', v_main_center, 'EXP-SEED-0011', '2026-08-20'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-11', 'Posted', 'c316d6e1-8c28-5625-b607-c0b2237e9901', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('5fc07bd9-84f8-5261-8773-b35b7e29e0d2', v_main_center, 'JE-EXP-0012', '2026-08-21'::date, 'ManualExpense', 'e7ad1627-aeb3-5d2c-96bb-d7f84888d4cf', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1458ea80-ea59-58e0-a8a8-b5b5892dece7', '5fc07bd9-84f8-5261-8773-b35b7e29e0d2', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3439e21f-348e-53cf-af41-34d37ea17605', '5fc07bd9-84f8-5261-8773-b35b7e29e0d2', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('e7ad1627-aeb3-5d2c-96bb-d7f84888d4cf', v_main_center, 'EXP-SEED-0012', '2026-08-21'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-12', 'Posted', '5fc07bd9-84f8-5261-8773-b35b7e29e0d2', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('23618075-18b1-525b-aa6a-71eede09ce2c', v_main_center, 'JE-EXP-0013', '2026-09-21'::date, 'ManualExpense', '06e74cb3-c9b6-5c8e-bdcd-75b0aaa8ed1a', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('7d670f6b-7e2c-50ba-a80f-d80b3f6cecae', '23618075-18b1-525b-aa6a-71eede09ce2c', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('392eb0d4-708b-58e5-bcc4-ebf935659c47', '23618075-18b1-525b-aa6a-71eede09ce2c', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('06e74cb3-c9b6-5c8e-bdcd-75b0aaa8ed1a', v_main_center, 'EXP-SEED-0013', '2026-09-21'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-13', 'Posted', '23618075-18b1-525b-aa6a-71eede09ce2c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('732b9a5d-23e8-5c8f-8d1e-ab83830fb7cd', v_main_center, 'JE-EXP-0014', '2026-09-22'::date, 'ManualExpense', 'd5ee6e46-da1e-5461-9020-68ffe2ac4e24', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('2995b0e4-bf19-5f16-8e34-1042d23fd040', '732b9a5d-23e8-5c8f-8d1e-ab83830fb7cd', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('f8a9135d-9ec1-554d-9fe8-c6bc77ccd381', '732b9a5d-23e8-5c8f-8d1e-ab83830fb7cd', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('d5ee6e46-da1e-5461-9020-68ffe2ac4e24', v_main_center, 'EXP-SEED-0014', '2026-09-22'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-14', 'Posted', '732b9a5d-23e8-5c8f-8d1e-ab83830fb7cd', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('2c0a68a3-efa1-524c-a15a-a5edc354f455', v_main_center, 'JE-EXP-0015', '2026-09-18'::date, 'ManualExpense', 'cf92d0ef-b9fe-5ee6-808e-e427428b35eb', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('accc5f4c-5974-515f-9494-893305ec557c', '2c0a68a3-efa1-524c-a15a-a5edc354f455', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('0949f5af-e69a-5ee9-81e4-74bc94c8a166', '2c0a68a3-efa1-524c-a15a-a5edc354f455', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('cf92d0ef-b9fe-5ee6-808e-e427428b35eb', v_main_center, 'EXP-SEED-0015', '2026-09-18'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-15', 'Posted', '2c0a68a3-efa1-524c-a15a-a5edc354f455', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('11a005fe-2e46-529f-a009-db3f645b4c5c', v_main_center, 'JE-EXP-0016', '2026-09-19'::date, 'ManualExpense', '654b3626-f6e4-5140-812c-ae4699ca2dd3', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('53ef2bd6-5c7e-5d37-9bae-487fba88df6b', '11a005fe-2e46-529f-a009-db3f645b4c5c', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('3e0ccdbb-2115-532a-a8be-a575e1e0bb47', '11a005fe-2e46-529f-a009-db3f645b4c5c', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('654b3626-f6e4-5140-812c-ae4699ca2dd3', v_main_center, 'EXP-SEED-0016', '2026-09-19'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-16', 'Posted', '11a005fe-2e46-529f-a009-db3f645b4c5c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d9f90a09-c95c-5a16-a4ae-e3afe4b8889c', v_main_center, 'JE-EXP-0017', '2026-09-20'::date, 'ManualExpense', '650c82d1-5544-5ee4-a3c4-895252f97728', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ac8e82ff-7611-5a78-8bdb-51deb9c1fd29', 'd9f90a09-c95c-5a16-a4ae-e3afe4b8889c', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4a3303d3-69e5-5530-aa55-c1cd6f4c7129', 'd9f90a09-c95c-5a16-a4ae-e3afe4b8889c', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('650c82d1-5544-5ee4-a3c4-895252f97728', v_main_center, 'EXP-SEED-0017', '2026-09-20'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-17', 'Posted', 'd9f90a09-c95c-5a16-a4ae-e3afe4b8889c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8543a58c-44f1-5f0d-879d-7cf80ea32a1e', v_main_center, 'JE-EXP-0018', '2026-09-21'::date, 'ManualExpense', '1bb618b0-017e-5fc4-8aaf-29cf61e23cd8', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('9fbdf41a-ded1-5afd-b1cb-afaca49a0ff5', '8543a58c-44f1-5f0d-879d-7cf80ea32a1e', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ab90389f-041f-5968-a000-9a6980c2ab8d', '8543a58c-44f1-5f0d-879d-7cf80ea32a1e', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('1bb618b0-017e-5fc4-8aaf-29cf61e23cd8', v_main_center, 'EXP-SEED-0018', '2026-09-21'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-18', 'Posted', '8543a58c-44f1-5f0d-879d-7cf80ea32a1e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c89d2312-8ff6-5a6e-b260-79a2ba78095f', v_main_center, 'JE-EXP-0019', '2026-10-22'::date, 'ManualExpense', 'a12d0a23-8d79-53f8-85dc-f1ce29573c81', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('edfdd0e7-6103-5193-8bcb-f05194f21750', 'c89d2312-8ff6-5a6e-b260-79a2ba78095f', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('e3651ed6-123b-59b2-96f8-e05d463825d6', 'c89d2312-8ff6-5a6e-b260-79a2ba78095f', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('a12d0a23-8d79-53f8-85dc-f1ce29573c81', v_main_center, 'EXP-SEED-0019', '2026-10-22'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-19', 'Posted', 'c89d2312-8ff6-5a6e-b260-79a2ba78095f', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d205be93-9310-5d0a-af81-30ef08b9d8e8', v_main_center, 'JE-EXP-0020', '2026-10-18'::date, 'ManualExpense', '7cae033c-b4e2-54b5-a65e-124c32737441', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('08261d03-0f01-5021-910d-1abcea77f034', 'd205be93-9310-5d0a-af81-30ef08b9d8e8', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a39dd430-ea7e-5506-8612-ac1fbdb2f03b', 'd205be93-9310-5d0a-af81-30ef08b9d8e8', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('7cae033c-b4e2-54b5-a65e-124c32737441', v_main_center, 'EXP-SEED-0020', '2026-10-18'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-20', 'Posted', 'd205be93-9310-5d0a-af81-30ef08b9d8e8', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6106d583-ce7f-5833-8f23-79a53449a68b', v_main_center, 'JE-EXP-0021', '2026-10-19'::date, 'ManualExpense', 'f6596171-ab5d-5e2f-80d5-a227f3707aa9', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('57a772ab-bfb1-5a22-84ad-94c5c326186b', '6106d583-ce7f-5833-8f23-79a53449a68b', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('fe9b8ffe-6c55-5792-8587-e53e92653d49', '6106d583-ce7f-5833-8f23-79a53449a68b', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('f6596171-ab5d-5e2f-80d5-a227f3707aa9', v_main_center, 'EXP-SEED-0021', '2026-10-19'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-21', 'Posted', '6106d583-ce7f-5833-8f23-79a53449a68b', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('b555f505-a462-5035-8a8f-b62be2cb2ba5', v_main_center, 'JE-EXP-0022', '2026-10-20'::date, 'ManualExpense', '43ecf0b9-4803-5b11-9814-4f9696be1319', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('4a36b6ba-c9a1-5980-a5c7-678862618b50', 'b555f505-a462-5035-8a8f-b62be2cb2ba5', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('abd38972-63e0-57c8-8918-e6d9dfc8d7eb', 'b555f505-a462-5035-8a8f-b62be2cb2ba5', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('43ecf0b9-4803-5b11-9814-4f9696be1319', v_main_center, 'EXP-SEED-0022', '2026-10-20'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-22', 'Posted', 'b555f505-a462-5035-8a8f-b62be2cb2ba5', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('6647d9c0-e0e2-5428-b72e-8370734562a3', v_main_center, 'JE-EXP-0023', '2026-10-21'::date, 'ManualExpense', 'bdd8ea40-74ed-5c66-89d7-de0b0df457da', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6d22aa50-41e0-59a9-8e20-9e6b328c0520', '6647d9c0-e0e2-5428-b72e-8370734562a3', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('afe33d9f-7ee1-56a2-8581-62b73d2c201b', '6647d9c0-e0e2-5428-b72e-8370734562a3', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('bdd8ea40-74ed-5c66-89d7-de0b0df457da', v_main_center, 'EXP-SEED-0023', '2026-10-21'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-23', 'Posted', '6647d9c0-e0e2-5428-b72e-8370734562a3', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('61d152cb-2bf0-54e9-bb48-f1f8475a58d1', v_main_center, 'JE-EXP-0024', '2026-10-22'::date, 'ManualExpense', 'f65b772d-b8ae-522f-ad92-6fa9e633dce6', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('00ff4363-c97d-5ae0-8c65-926e0000868a', '61d152cb-2bf0-54e9-bb48-f1f8475a58d1', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ded6807f-b1ce-59dd-9487-b3de6ae9428f', '61d152cb-2bf0-54e9-bb48-f1f8475a58d1', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('f65b772d-b8ae-522f-ad92-6fa9e633dce6', v_main_center, 'EXP-SEED-0024', '2026-10-22'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-24', 'Posted', '61d152cb-2bf0-54e9-bb48-f1f8475a58d1', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-22T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('f393815a-98f7-5bca-a5c7-64892bcb019f', v_main_center, 'JE-EXP-0025', '2026-11-17'::date, 'ManualExpense', 'bbe33914-f2c2-57cc-bdfc-51a9e55df875', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a7a2ab10-cbf1-5f13-bf8d-9ba85c828753', 'f393815a-98f7-5bca-a5c7-64892bcb019f', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('48770c56-9bdf-5d90-bb7d-e0459f351c85', 'f393815a-98f7-5bca-a5c7-64892bcb019f', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('bbe33914-f2c2-57cc-bdfc-51a9e55df875', v_main_center, 'EXP-SEED-0025', '2026-11-17'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-25', 'Posted', 'f393815a-98f7-5bca-a5c7-64892bcb019f', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('fe9ac3cf-646f-5437-b814-c3eb33d3d608', v_main_center, 'JE-EXP-0026', '2026-11-18'::date, 'ManualExpense', '93741843-69c2-579d-884b-1d33f3d918e9', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('61e473bf-f27b-52ae-981b-b0a4ac251592', 'fe9ac3cf-646f-5437-b814-c3eb33d3d608', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('ed687463-8955-5829-beba-30c61f0b795b', 'fe9ac3cf-646f-5437-b814-c3eb33d3d608', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('93741843-69c2-579d-884b-1d33f3d918e9', v_main_center, 'EXP-SEED-0026', '2026-11-18'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-26', 'Posted', 'fe9ac3cf-646f-5437-b814-c3eb33d3d608', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('45a5b3c9-fbcb-578b-80f6-2ae7a3e581fa', v_main_center, 'JE-EXP-0027', '2026-11-19'::date, 'ManualExpense', 'f8ff5778-3e89-5192-a33a-839a98cd0ca4', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a0efe0ad-d08b-5a2b-b1fa-5c75027eea0c', '45a5b3c9-fbcb-578b-80f6-2ae7a3e581fa', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('cd43a4d2-c77c-5e65-bf5b-f810469cbdb0', '45a5b3c9-fbcb-578b-80f6-2ae7a3e581fa', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('f8ff5778-3e89-5192-a33a-839a98cd0ca4', v_main_center, 'EXP-SEED-0027', '2026-11-19'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-27', 'Posted', '45a5b3c9-fbcb-578b-80f6-2ae7a3e581fa', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('88eec2f5-633e-5332-996e-2b8bb185bcaa', v_main_center, 'JE-EXP-0028', '2026-11-20'::date, 'ManualExpense', '93d63f8a-fd42-59e9-b52e-fbe1db6d5be8', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1f4fdff6-3abb-50f1-9ae3-f574a036b861', '88eec2f5-633e-5332-996e-2b8bb185bcaa', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('8945256a-1ebd-5c2c-99af-bad8d4b0dfd2', '88eec2f5-633e-5332-996e-2b8bb185bcaa', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('93d63f8a-fd42-59e9-b52e-fbe1db6d5be8', v_main_center, 'EXP-SEED-0028', '2026-11-20'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-28', 'Posted', '88eec2f5-633e-5332-996e-2b8bb185bcaa', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('35ca4fdd-4061-541e-b57e-ca260a7adbf2', v_main_center, 'JE-EXP-0029', '2026-11-21'::date, 'ManualExpense', '6ec50532-47ab-5de0-bbaa-2a4affedcb62', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('5ffad9dd-931d-5e7f-9f41-48e574a97f3d', '35ca4fdd-4061-541e-b57e-ca260a7adbf2', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c43ca573-abb1-568c-80e7-6e13f784b80c', '35ca4fdd-4061-541e-b57e-ca260a7adbf2', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('6ec50532-47ab-5de0-bbaa-2a4affedcb62', v_main_center, 'EXP-SEED-0029', '2026-11-21'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-29', 'Posted', '35ca4fdd-4061-541e-b57e-ca260a7adbf2', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('d8b1cb74-ed81-50f3-81ed-c34c83ac7ea7', v_main_center, 'JE-EXP-0030', '2026-11-17'::date, 'ManualExpense', '18e4a6d0-c436-5af2-ba89-2886768a7e77', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eb3d60a7-b90f-545c-95fc-2f691ccdb707', 'd8b1cb74-ed81-50f3-81ed-c34c83ac7ea7', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('18844470-b2e3-5af7-b223-5318add86aae', 'd8b1cb74-ed81-50f3-81ed-c34c83ac7ea7', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('18e4a6d0-c436-5af2-ba89-2886768a7e77', v_main_center, 'EXP-SEED-0030', '2026-11-17'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-30', 'Posted', 'd8b1cb74-ed81-50f3-81ed-c34c83ac7ea7', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-11-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'RENT';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('3ffc2cd7-a81b-5679-837c-45932532c72c', v_main_center, 'JE-EXP-0031', '2026-12-18'::date, 'ManualExpense', '4d6c315c-65d9-5482-9665-5cbc7a752b19', 'Monthly Workshop Rent', 28000.00, 28000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1bb987bc-9618-58c4-a2e3-92cc34c17bba', '3ffc2cd7-a81b-5679-837c-45932532c72c', 1, v_exp_acc_id, 28000.00, 0.00, 'Monthly Workshop Rent') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6fccd4f6-c2d5-5ef9-8711-029f3f59450a', '3ffc2cd7-a81b-5679-837c-45932532c72c', 2, v_acc_upi, 0.00, 28000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('4d6c315c-65d9-5482-9665-5cbc7a752b19', v_main_center, 'EXP-SEED-0031', '2026-12-18'::date, v_cat_id, 'Monthly Workshop Rent', 28000.00, 'UPI', 'EXP-REF-31', 'Posted', '3ffc2cd7-a81b-5679-837c-45932532c72c', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'WAGES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('c0817c15-6579-5ddd-af93-0a787228444b', v_main_center, 'JE-EXP-0032', '2026-12-19'::date, 'ManualExpense', 'ee6d43f1-0375-5b1f-8e9f-e4c78b63405a', 'Technician & Staff Monthly Payroll', 62000.00, 62000.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('c4d80bf8-65a2-5f60-bf0b-072fb9bdf52b', 'c0817c15-6579-5ddd-af93-0a787228444b', 1, v_exp_acc_id, 62000.00, 0.00, 'Technician & Staff Monthly Payroll') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6bca6e20-5da4-5032-a198-f888c6c89b8d', 'c0817c15-6579-5ddd-af93-0a787228444b', 2, v_acc_upi, 0.00, 62000.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('ee6d43f1-0375-5b1f-8e9f-e4c78b63405a', v_main_center, 'EXP-SEED-0032', '2026-12-19'::date, v_cat_id, 'Technician & Staff Monthly Payroll', 62000.00, 'UPI', 'EXP-REF-32', 'Posted', 'c0817c15-6579-5ddd-af93-0a787228444b', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-19T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'UTILITIES';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('95979b6f-b4b7-5a96-b5c2-ba6f2feecc7e', v_main_center, 'JE-EXP-0033', '2026-12-20'::date, 'ManualExpense', '8fb9ada2-af51-5f0d-ba20-8e4c7f102574', 'Electricity & High-Speed Fibre Internet', 4800.00, 4800.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('810ee71b-6725-5c79-9717-423a33e0f087', '95979b6f-b4b7-5a96-b5c2-ba6f2feecc7e', 1, v_exp_acc_id, 4800.00, 0.00, 'Electricity & High-Speed Fibre Internet') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('a4a95402-7b38-533e-a8e8-9f68d3773abc', '95979b6f-b4b7-5a96-b5c2-ba6f2feecc7e', 2, v_acc_upi, 0.00, 4800.00, 'Paid via UPI') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('8fb9ada2-af51-5f0d-ba20-8e4c7f102574', v_main_center, 'EXP-SEED-0033', '2026-12-20'::date, v_cat_id, 'Electricity & High-Speed Fibre Internet', 4800.00, 'UPI', 'EXP-REF-33', 'Posted', '95979b6f-b4b7-5a96-b5c2-ba6f2feecc7e', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'TOOLS';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('8200e556-2a07-5c5f-b62b-5a796bcc9f89', v_main_center, 'JE-EXP-0034', '2026-12-21'::date, 'ManualExpense', '1c098ca4-63a8-514b-8fa7-b2d78ecf71c1', 'Park Tool Consumables & Torque Calibration', 3200.00, 3200.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('049b7b07-8dfe-587c-b960-4442d9060444', '8200e556-2a07-5c5f-b62b-5a796bcc9f89', 1, v_exp_acc_id, 3200.00, 0.00, 'Park Tool Consumables & Torque Calibration') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('17650a0b-38f9-5f45-be21-2134ba649e52', '8200e556-2a07-5c5f-b62b-5a796bcc9f89', 2, v_acc_cash, 0.00, 3200.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('1c098ca4-63a8-514b-8fa7-b2d78ecf71c1', v_main_center, 'EXP-SEED-0034', '2026-12-21'::date, v_cat_id, 'Park Tool Consumables & Torque Calibration', 3200.00, 'Cash', 'EXP-REF-34', 'Posted', '8200e556-2a07-5c5f-b62b-5a796bcc9f89', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'GENERAL';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('135da990-f12d-50b7-9b1c-1ee927d43541', v_main_center, 'JE-EXP-0035', '2026-12-17'::date, 'ManualExpense', '97749b54-babb-54ac-9933-0345ead637f6', 'Shop Cleaning, Stationery & Packaging', 1850.00, 1850.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('edaa27d8-b4ab-59bb-9d40-f1b4cf26b063', '135da990-f12d-50b7-9b1c-1ee927d43541', 1, v_exp_acc_id, 1850.00, 0.00, 'Shop Cleaning, Stationery & Packaging') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('eaaf2df5-bd40-5121-935b-579ed40d3a2c', '135da990-f12d-50b7-9b1c-1ee927d43541', 2, v_acc_cash, 0.00, 1850.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('97749b54-babb-54ac-9933-0345ead637f6', v_main_center, 'EXP-SEED-0035', '2026-12-17'::date, v_cat_id, 'Shop Cleaning, Stationery & Packaging', 1850.00, 'Cash', 'EXP-REF-35', 'Posted', '135da990-f12d-50b7-9b1c-1ee927d43541', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-17T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    SELECT Id, AccountId INTO STRICT v_cat_id, v_exp_acc_id FROM public.ExpenseCategories WHERE Code = 'OTHER';
    INSERT INTO public.JournalEntries (Id, ServiceCenterId, EntryNumber, EntryDate, SourceType, SourceId, Description, TotalDebit, TotalCredit, Status, CreatedBy, CreatedAt)
    VALUES ('7cad1864-6884-5e84-a4a7-a9cdc14332ea', v_main_center, 'JE-EXP-0036', '2026-12-18'::date, 'ManualExpense', '13ed136b-568e-50d5-96ad-aee063104e59', 'Local Marketing & Courier Charges', 2400.00, 2400.00, 'Posted', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('1cea44e0-964e-5a09-8426-581ab39a5443', '7cad1864-6884-5e84-a4a7-a9cdc14332ea', 1, v_exp_acc_id, 2400.00, 0.00, 'Local Marketing & Courier Charges') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.JournalEntryLines (Id, JournalEntryId, LineNumber, AccountId, DebitAmount, CreditAmount, Description) VALUES ('6348b19e-50ec-5dfe-a349-39950bc7fd91', '7cad1864-6884-5e84-a4a7-a9cdc14332ea', 2, v_acc_cash, 0.00, 2400.00, 'Paid via Cash') ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Expenses (Id, ServiceCenterId, ExpenseNumber, ExpenseDate, CategoryId, Description, Amount, PaymentMethod, PaymentReference, Status, JournalEntryId, CreatedBy, CreatedAt)
    VALUES ('13ed136b-568e-50d5-96ad-aee063104e59', v_main_center, 'EXP-SEED-0036', '2026-12-18'::date, v_cat_id, 'Local Marketing & Courier Charges', 2400.00, 'Cash', 'EXP-REF-36', 'Posted', '7cad1864-6884-5e84-a4a7-a9cdc14332ea', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-18T17:00:00+05:30'::timestamptz)
    ON CONFLICT (Id) DO NOTHING;
END $$;
COMMIT;
