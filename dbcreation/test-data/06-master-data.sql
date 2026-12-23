-- =============================================================================
-- 06-master-data.sql: Staff (1 Admin, 2 Managers, 5 Technicians), 35 Services, 60 Products
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
    v_admin_role UUID;
    v_mgr_role UUID;
    v_tech_role UUID;
    v_grp_id UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';
    SELECT Id INTO STRICT v_admin_role FROM public.Roles WHERE Name = 'Admin';
    SELECT Id INTO STRICT v_mgr_role FROM public.Roles WHERE Name = 'Manager';
    SELECT Id INTO STRICT v_tech_role FROM public.Roles WHERE Name = 'Technician';
    SELECT Id INTO v_grp_id FROM public.Groups WHERE IsActive = TRUE ORDER BY Name LIMIT 1;

    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('7745ec40-f812-5749-99fe-08ad50991a8d', 'Aravind', 'Subramanian', 'seed.admin@example.com', '+919000010001', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-001', JobTitle = 'Workshop Director', Department = 'Management',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = '7745ec40-f812-5749-99fe-08ad50991a8d';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('7745ec40-f812-5749-99fe-08ad50991a8d', v_admin_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('7745ec40-f812-5749-99fe-08ad50991a8d', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', 'Karthik', 'Natarajan', 'seed.mgr1@example.com', '+919000010002', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-002', JobTitle = 'Service Manager', Department = 'Operations',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = '48fcb8bc-9b13-5ae8-8227-955a99a7f1bf';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', v_mgr_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('48fcb8bc-9b13-5ae8-8227-955a99a7f1bf', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('8e2b182c-3e7a-5d22-97d9-2c2dec221302', 'Divya', 'Venkatesh', 'seed.mgr2@example.com', '+919000010003', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-003', JobTitle = 'Floor Manager', Department = 'Operations',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = '8e2b182c-3e7a-5d22-97d9-2c2dec221302';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('8e2b182c-3e7a-5d22-97d9-2c2dec221302', v_mgr_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('8e2b182c-3e7a-5d22-97d9-2c2dec221302', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('be465642-17c7-5ab1-97a0-9edace362435', 'Senthil', 'Kumar', 'seed.tech1@example.com', '+919000010004', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-004', JobTitle = 'Senior Mechanic', Department = 'Workshop',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = 'be465642-17c7-5ab1-97a0-9edace362435';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('be465642-17c7-5ab1-97a0-9edace362435', v_tech_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('be465642-17c7-5ab1-97a0-9edace362435', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    IF v_grp_id IS NOT NULL THEN INSERT INTO public.UserGroups (UserId, GroupId) VALUES ('be465642-17c7-5ab1-97a0-9edace362435', v_grp_id) ON CONFLICT DO NOTHING; END IF;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('e95fc332-e261-5430-9786-84e8e0b6654d', 'Murugan', 'Selvam', 'seed.tech2@example.com', '+919000010005', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-005', JobTitle = 'Drivetrain Specialist', Department = 'Workshop',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = 'e95fc332-e261-5430-9786-84e8e0b6654d';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('e95fc332-e261-5430-9786-84e8e0b6654d', v_tech_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('e95fc332-e261-5430-9786-84e8e0b6654d', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    IF v_grp_id IS NOT NULL THEN INSERT INTO public.UserGroups (UserId, GroupId) VALUES ('e95fc332-e261-5430-9786-84e8e0b6654d', v_grp_id) ON CONFLICT DO NOTHING; END IF;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('5a1200dc-8829-517e-a041-c274654f6740', 'Prakash', 'Rajan', 'seed.tech3@example.com', '+919000010006', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-006', JobTitle = 'Hydraulic & Suspension Tech', Department = 'Workshop',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = '5a1200dc-8829-517e-a041-c274654f6740';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('5a1200dc-8829-517e-a041-c274654f6740', v_tech_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('5a1200dc-8829-517e-a041-c274654f6740', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    IF v_grp_id IS NOT NULL THEN INSERT INTO public.UserGroups (UserId, GroupId) VALUES ('5a1200dc-8829-517e-a041-c274654f6740', v_grp_id) ON CONFLICT DO NOTHING; END IF;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('92650f12-9a09-5f55-8a24-ab438897ba54', 'Vignesh', 'Balaji', 'seed.tech4@example.com', '+919000010007', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-007', JobTitle = 'Wheel & Frame Tech', Department = 'Workshop',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = '92650f12-9a09-5f55-8a24-ab438897ba54';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('92650f12-9a09-5f55-8a24-ab438897ba54', v_tech_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('92650f12-9a09-5f55-8a24-ab438897ba54', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    IF v_grp_id IS NOT NULL THEN INSERT INTO public.UserGroups (UserId, GroupId) VALUES ('92650f12-9a09-5f55-8a24-ab438897ba54', v_grp_id) ON CONFLICT DO NOTHING; END IF;
    INSERT INTO public.Users (Id, FirstName, LastName, Email, PhoneNumber, PasswordHash, UserType, IsActive, TokenVersion, CreatedAt)
    VALUES ('cdec8597-b68d-592e-9baf-77d91e92a34e', 'Harish', 'Kanna', 'seed.tech5@example.com', '+919000010008', 'argon2id$v=1$m=65536$t=3$p=4$3/vFIGgt9pnx47zUVq6W9A==$11Vv+MG2hZ9wD48xqdPgoiAPxyvQ9f1dUMegAeDG0ws=', 'Staff', TRUE, 1, '2026-06-01T09:00:00+05:30')
    ON CONFLICT (Id) DO NOTHING;

    UPDATE public.EmployeeProfiles
    SET EmployeeCode = 'EMP-SEED-008', JobTitle = 'Trainee Mechanic (Bench)', Department = 'Workshop',
        DateOfJoining = DATE '2026-06-01', UpdatedAt = NOW()
    WHERE UserId = 'cdec8597-b68d-592e-9baf-77d91e92a34e';

    INSERT INTO public.UserRoles (UserId, RoleId) VALUES ('cdec8597-b68d-592e-9baf-77d91e92a34e', v_tech_role) ON CONFLICT DO NOTHING;
    INSERT INTO public.UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES ('cdec8597-b68d-592e-9baf-77d91e92a34e', v_main_center, TRUE) ON CONFLICT DO NOTHING;
    IF v_grp_id IS NOT NULL THEN INSERT INTO public.UserGroups (UserId, GroupId) VALUES ('cdec8597-b68d-592e-9baf-77d91e92a34e', v_grp_id) ON CONFLICT DO NOTHING; END IF;

    -- 30 Additional Catalogue Services (35 total with 5 pre-seeded)
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c74c49a7-8c31-5a8b-8887-b1982fce7ec1',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BASIC-01', 'Basic Tune-Up', 'Gear indexing, brake check, chain lube & tyre inflation', 349.00, 40, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '97045b1d-ff9f-58ec-b273-4c8aa549828d',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-GEN-02', 'General Bicycle Service', 'Full safety check, wash, drivetrain lube & brake tune', 549.00, 60, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '4a101f91-beee-5d84-9646-12b6d2fa398c',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BRK-02', 'Mechanical Brake Adjustment', 'Cable tensioning, caliper centering & pad alignment', 220.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c8ff13c6-5125-5cf8-b00b-a344cb276391',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BRK-03', 'Brake Pad Replacement (Pair)', 'Install and bed-in new rim or disc brake pads', 180.00, 25, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '717421fa-dfc8-555e-ac75-4c56d29bf83b',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BRK-04', 'Brake Rotor Truing & Alignment', 'Straighten bent disc rotor and align caliper', 250.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'f5a22df8-fb82-5287-9466-2e5594459d57',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BRK-05', 'Brake Cable & Housing Replacement', 'Replace inner cable and outer housing with end caps', 280.00, 35, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '8a22b2cd-e816-5195-bcd8-0d92df55b9b9',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-GER-01', 'Gear Tuning & Derailleur Indexing', 'Front and rear derailleur limit & cable tension setup', 299.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '8b083442-a365-5bfc-94ce-24a0eb6bd591',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-GER-02', 'Derailleur Hanger Alignment', 'Precision gauge alignment of bent derailleur hanger', 320.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'ee01e6db-0ebf-5d41-a65b-115d26f693c9',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-GER-03', 'Gear Cable & Housing Replacement', 'Replace shifter inner wire and compressionless housing', 300.00, 40, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '57d4f2cb-34bc-5058-8c31-8bd3e8f271e9',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-CHN-01', 'Chain Cleaning & Lubrication', 'Degrease chain, cassette & jockey wheels, apply lube', 249.00, 25, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'bc551533-9f67-53a6-9172-b1132be93062',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-CHN-02', 'Chain & Cassette Replacement', 'Measure wear, size new chain and torque cassette', 350.00, 40, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '6a408db9-5a6b-5498-8070-a49666b6d1aa',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-WHL-02', 'Wheel Hub Overhaul (Per Wheel)', 'Disassemble, clean, grease & preload hub bearings', 400.00, 50, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '0056ef0f-f7a1-5f84-a8f3-7b481d2cc46a',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-WHL-03', 'Spoke Replacement & Re-Tension', 'Replace broken spoke and true wheel laterally/radially', 350.00, 45, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '7e5d42d0-8722-51cb-b9ef-53a03cc0ab08',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-WHL-04', 'Tubeless Tyre Setup (Per Wheel)', 'Tape rim, install valve, seat tyre & inject sealant', 450.00, 45, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '547dfee4-66a9-587a-9386-0f8439c1dfc6',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-WHL-05', 'Puncture Repair & Tube Replacement', 'Inspect tyre casing, patch or fit new inner tube', 150.00, 20, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '515de795-bbe5-53b5-a7a2-f29a1fba816f',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BB-01', 'Bottom Bracket Servicing', 'Remove crankset, clean shell, grease & torque BB', 450.00, 50, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '862d2e6a-8b5d-5e57-a694-6cbd16cbc47c',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BB-02', 'Bottom Bracket Replacement', 'Press-fit or threaded BB extraction and installation', 550.00, 60, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '162ceb69-f8c4-5089-8808-0dcf2b9998a8',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-HED-01', 'Headset Servicing & Bearing Grease', 'Strip fork steerer, clean races, pack waterproof grease', 399.00, 45, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'b0dbe750-93c1-534c-9d09-abc9dcc33338',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-SUS-01', 'Front Suspension Lower Leg Service', 'Clean wipers, foam rings and refresh bath oil', 950.00, 90, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '507c147f-5706-5c43-a271-5dc5e61c93e4',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-SUS-02', 'Air Fork Pressure & Rebound Setup', 'Set rider sag and rebound damping to rider weight', 250.00, 25, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '27a1cbb9-cf3d-5565-a19a-f75d7386e186',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-ASM-01', 'New Bicycle Assembly & Pre-Delivery', 'Unbox, torque all fasteners, true wheels & tune gears', 899.00, 90, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '1f55c815-a1d9-5132-8305-64ba190ab9a1',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-ASM-02', 'Custom Frame-Up Build', 'Complete component transfer or new frame assembly', 2499.00, 240, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '9939a502-7d3a-59ac-9201-29c13d2e58c7',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-SAF-01', 'Pre-Ride Safety Inspection', '20-point torque, brake, tyre and frame crack inspection', 199.00, 20, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '25cb1f1a-043c-5ac4-bd62-45b348e6f549',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-FIT-01', 'Basic Rider Fitting & Ergonomics', 'Saddle height, setback, cleat & stem reach adjustment', 750.00, 60, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '225df23e-e912-5068-a538-782805c95931',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-FIT-02', 'Pro Endurance Bike Fit', 'Full anatomical goniometer fit with follow-up check', 1800.00, 120, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '9dc3ebdc-4e4e-54a7-b462-c7c0057097f3',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-BAR-01', 'Handlebar Tape / Grip Replacement', 'Strip old wrap, clean bars and wrap new bar tape', 250.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '30793c1c-6a2a-56cb-8f87-f83e5cd6cf38',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-PED-01', 'Pedal & Cleat Servicing', 'Service pedal axle bearings and align shoe cleats', 220.00, 25, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c4831d53-269d-590e-9adf-94029a1022f6',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-WSH-01', 'Premium Foam Wash & Wax', 'pH-neutral wash, frame polish & matte/gloss protectant', 299.00, 30, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'b4df7a0a-7d6e-536a-823d-16aee91cdb70',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-ELC-01', 'E-Bike Firmware & Sensor Check', 'Diagnostic scan, battery health & torque sensor check', 650.00, 45, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Services (Id, CategoryId, Code, Name, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '3e211f14-7808-51b6-b132-4542cb63976b',
        (SELECT Id FROM public.ServiceCategories WHERE IsActive = TRUE ORDER BY Name LIMIT 1),
        'SVC-TRV-01', 'Travel Bike Box Packing', 'Disassemble, pad frame and pack into hard travel case', 799.00, 75, '998729', 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;

    -- 55 Additional Parts & Consumables (60 total with 5 pre-seeded)
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c42ac4f9-f2a5-51d1-ac6b-13d5d870cb13', 'FF-CHN-11S', '11-Speed Bicycle Chain (Shimano HG601)', 'Drivetrain', '11-Speed Bicycle Chain (Shimano HG601) — workshop standard spare part',
        1650.00, 980.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'bdeeb233-ce96-55dc-9f6d-bc7f3763f6c3', 'FF-CHN-10S', '10-Speed Bicycle Chain with Master Link', 'Drivetrain', '10-Speed Bicycle Chain with Master Link — workshop standard spare part',
        1250.00, 760.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '61eb4d2c-0755-524a-9879-a43690432645', 'FF-CHN-8S', '8-Speed Bicycle Chain (KMC Z8)', 'Drivetrain', '8-Speed Bicycle Chain (KMC Z8) — workshop standard spare part',
        590.00, 340.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '42451a74-1791-56ae-86d0-182750052a3c', 'FF-CHN-SS', 'Single-Speed Heavy Duty Chain', 'Drivetrain', 'Single-Speed Heavy Duty Chain — workshop standard spare part',
        340.00, 190.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'a5ae0317-bd66-5fda-9789-ed92f18cff17', 'FF-CAS-8S', '8-Speed Cassette 11-32T', 'Drivetrain', '8-Speed Cassette 11-32T — workshop standard spare part',
        1150.00, 680.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '49b3d96f-d118-5dc3-846a-1ee5a84562b7', 'FF-CAS-9S', '9-Speed Cassette 11-34T', 'Drivetrain', '9-Speed Cassette 11-34T — workshop standard spare part',
        1490.00, 890.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'b3659d0b-168c-5c87-89df-b08d66e7df76', 'FF-CAS-10S', '10-Speed Cassette 11-36T', 'Drivetrain', '10-Speed Cassette 11-36T — workshop standard spare part',
        2100.00, 1250.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '324e4106-e37f-57d1-9efb-3ec3dc184e78', 'FF-CAS-11S', '11-Speed Cassette 11-42T', 'Drivetrain', '11-Speed Cassette 11-42T — workshop standard spare part',
        3200.00, 1950.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '3a0bf342-311b-521c-a237-f3474de4fc29', 'FF-PAD-VBR', 'V-Brake Rubber Pads (Pair)', 'Brakes', 'V-Brake Rubber Pads (Pair) — workshop standard spare part',
        180.00, 90.00, '8714', 5.00, 5.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'cbe07411-9b63-5e84-951a-b9e52fe9eb94', 'FF-PAD-MET', 'Sintered Metallic Disc Brake Pads', 'Brakes', 'Sintered Metallic Disc Brake Pads — workshop standard spare part',
        650.00, 360.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '8caa126d-744d-543b-9d02-ad4e98cb7911', 'FF-PAD-ROAD', 'Road Caliper Cartridge Pads (Pair)', 'Brakes', 'Road Caliper Cartridge Pads (Pair) — workshop standard spare part',
        450.00, 240.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '016241b2-5c37-54f1-8573-28aa81d90b2a', 'FF-CBL-BRK', 'Stainless Brake Inner Cable', 'Cables', 'Stainless Brake Inner Cable — workshop standard spare part',
        110.00, 45.00, '8714', 5.00, 5.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'b1036509-82c8-5cf6-851d-a12c7d9de112', 'FF-CBL-GER', 'Stainless Shifter Inner Cable', 'Cables', 'Stainless Shifter Inner Cable — workshop standard spare part',
        130.00, 55.00, '8714', 5.00, 5.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '6f87c3a3-0b24-5f64-9a94-b376278a53ed', 'FF-HSG-BRK', 'Brake Outer Housing (2m Roll)', 'Cables', 'Brake Outer Housing (2m Roll) — workshop standard spare part',
        180.00, 85.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'd507c2cb-f729-5a8c-9c3c-d96ca1c84ece', 'FF-HSG-GER', 'Compressionless Shift Housing (2m)', 'Cables', 'Compressionless Shift Housing (2m) — workshop standard spare part',
        250.00, 120.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '72b874cd-b074-5bf9-849d-4514244df569', 'FF-TUB-26', 'Inner Tube 26x1.95-2.125 Schrader', 'Tubes', 'Inner Tube 26x1.95-2.125 Schrader — workshop standard spare part',
        260.00, 145.00, '4013', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c05d0962-740f-5c43-909f-4373da9e3b5f', 'FF-TUB-275', 'Inner Tube 27.5x2.1-2.35 Presta', 'Tubes', 'Inner Tube 27.5x2.1-2.35 Presta — workshop standard spare part',
        290.00, 165.00, '4013', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '5525922f-3a73-5733-bd5f-6e9e6650c9d6', 'FF-TUB-GRV', 'Inner Tube 700x35-45c Gravel Presta', 'Tubes', 'Inner Tube 700x35-45c Gravel Presta — workshop standard spare part',
        320.00, 180.00, '4013', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '96a89fab-96d1-56dd-a779-1772b0601268', 'FF-TYR-700', 'Road Endurance Tyre 700x28c', 'Tyres', 'Road Endurance Tyre 700x28c — workshop standard spare part',
        1950.00, 1150.00, '4011', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'a92e9603-8f84-53d2-8cea-69bd9f55ddbb', 'FF-TYR-29', 'MTB Trail Tyre 29x2.25 Folding', 'Tyres', 'MTB Trail Tyre 29x2.25 Folding — workshop standard spare part',
        2450.00, 1450.00, '4011', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '10baa4b3-114a-5446-9848-11c0276f3e55', 'FF-TYR-275', 'MTB Tyre 27.5x2.20 Wire Bead', 'Tyres', 'MTB Tyre 27.5x2.20 Wire Bead — workshop standard spare part',
        1490.00, 880.00, '4011', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'ae3abd61-a14c-5ac9-aff9-6eeb712dea4b', 'FF-TYR-HYB', 'Hybrid Puncture-Guard Tyre 700x38c', 'Tyres', 'Hybrid Puncture-Guard Tyre 700x38c — workshop standard spare part',
        1650.00, 980.00, '4011', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '746e1203-0c32-55f8-9582-5e3b9820f8b1', 'FF-DER-R9', '9-Speed Rear Derailleur (Alivio)', 'Drivetrain', '9-Speed Rear Derailleur (Alivio) — workshop standard spare part',
        2250.00, 1350.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'f4228fcf-45a3-5647-8e45-074218689bd7', 'FF-DER-R10', '10-Speed Clutch Rear Derailleur', 'Drivetrain', '10-Speed Clutch Rear Derailleur — workshop standard spare part',
        3450.00, 2100.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '35e193a9-67bd-5144-b0dd-cb67f56965c9', 'FF-DER-F3', '3x9 Front Derailleur Top-Swing', 'Drivetrain', '3x9 Front Derailleur Top-Swing — workshop standard spare part',
        1050.00, 620.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'ac13cda2-ade5-5591-bac4-7e80c79e4252', 'FF-BRG-HUB', 'Sealed Cartridge Hub Bearing 6000-2RS', 'Bearings', 'Sealed Cartridge Hub Bearing 6000-2RS — workshop standard spare part',
        220.00, 95.00, '8482', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'a2b94134-6b28-5db9-bf35-9c1f2d62f3b4', 'FF-BRG-HED', 'Integrated Headset Bearing 41.8mm', 'Bearings', 'Integrated Headset Bearing 41.8mm — workshop standard spare part',
        520.00, 280.00, '8482', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '3d9bff02-d106-52f0-9061-a19cce709ff0', 'FF-BB-SQ', 'Square Taper Bottom Bracket 68x122.5', 'Bearings', 'Square Taper Bottom Bracket 68x122.5 — workshop standard spare part',
        690.00, 390.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'e48a6805-d6d7-5a2b-95ae-42bc0fd7affb', 'FF-BB-HT2', 'Hollowtech II Threaded Bottom Bracket', 'Bearings', 'Hollowtech II Threaded Bottom Bracket — workshop standard spare part',
        1390.00, 820.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '0e68cf8c-a92e-55d8-b988-bf59058edef2', 'FF-PED-ALY', 'Alloy Platform Flat Pedals (Pair)', 'Cockpit', 'Alloy Platform Flat Pedals (Pair) — workshop standard spare part',
        850.00, 460.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'b5febd91-02c0-5383-ac21-18fa03423b50', 'FF-PED-SPD', 'Clipless SPD MTB Pedals (Pair)', 'Cockpit', 'Clipless SPD MTB Pedals (Pair) — workshop standard spare part',
        2750.00, 1650.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'e0fa9950-66cf-5faf-a80a-cd1c964bbb06', 'FF-GRP-LCK', 'Lock-On MTB Handlebar Grips', 'Cockpit', 'Lock-On MTB Handlebar Grips — workshop standard spare part',
        490.00, 240.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '869dc8b8-f976-573a-9d5d-dc5641d34b07', 'FF-TAP-EVA', 'EVA Cushion Road Handlebar Tape', 'Cockpit', 'EVA Cushion Road Handlebar Tape — workshop standard spare part',
        599.00, 310.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '841811d0-cc80-57d7-9519-170f22a77438', 'FF-ROT-160', '160mm 6-Bolt Stainless Brake Rotor', 'Brakes', '160mm 6-Bolt Stainless Brake Rotor — workshop standard spare part',
        850.00, 480.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c2e9399c-a833-5408-87fa-1ead4e7b8bb8', 'FF-ROT-180', '180mm Centerlock Brake Rotor', 'Brakes', '180mm Centerlock Brake Rotor — workshop standard spare part',
        1250.00, 720.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '95293448-aa67-53bc-9d84-6bb4a162197d', 'FF-LUB-WET', 'Wet Weather Ceramic Chain Lube 120ml', 'Consumables', 'Wet Weather Ceramic Chain Lube 120ml — workshop standard spare part',
        450.00, 230.00, '2710', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '40f6dc26-a83e-5119-8724-546e61894e95', 'FF-DEG-BIO', 'Bio Drivetrain Degreaser 500ml', 'Consumables', 'Bio Drivetrain Degreaser 500ml — workshop standard spare part',
        499.00, 260.00, '3402', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '3b5a01d6-ad07-5f4b-8d7c-241c6b167375', 'FF-GRS-WP', 'Waterproof Polyurea Bearing Grease 100g', 'Consumables', 'Waterproof Polyurea Bearing Grease 100g — workshop standard spare part',
        350.00, 180.00, '2710', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '282a52e2-2d32-5886-bd83-06cb00cb701d', 'FF-SLT-250', 'Tubeless Tyre Sealant 250ml', 'Consumables', 'Tubeless Tyre Sealant 250ml — workshop standard spare part',
        620.00, 340.00, '3824', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '54d130ba-80e7-5d43-ae89-09b2ad0baa04', 'FF-SLT-1L', 'Workshop Tubeless Sealant 1 Litre', 'Consumables', 'Workshop Tubeless Sealant 1 Litre — workshop standard spare part',
        1690.00, 980.00, '3824', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'c97f4d13-18bc-5dfe-b2ee-731fc6242550', 'FF-SPK-292', 'Stainless 14G J-Bend Spoke 292mm (Pack 10)', 'Wheels', 'Stainless 14G J-Bend Spoke 292mm (Pack 10) — workshop standard spare part',
        320.00, 160.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '5ec36ed8-76df-5aa9-b94f-4a40d8564021', 'FF-SPK-274', 'Stainless 14G J-Bend Spoke 274mm (Pack 10)', 'Wheels', 'Stainless 14G J-Bend Spoke 274mm (Pack 10) — workshop standard spare part',
        310.00, 155.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '2f4d3722-f0b6-5363-9d4c-3cd9a34502b0', 'FF-RIM-TP', 'Tubeless Rim Tape 25mm x 10m', 'Wheels', 'Tubeless Rim Tape 25mm x 10m — workshop standard spare part',
        580.00, 320.00, '3919', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '8a3d17e2-8918-524b-b36a-eb2abf418b60', 'FF-VLV-TL', 'Alloy Tubeless Presta Valves (Pair)', 'Wheels', 'Alloy Tubeless Presta Valves (Pair) — workshop standard spare part',
        450.00, 240.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '6ed6c400-8e18-5da4-8f7a-614628aff161', 'FF-FLD-MIN', 'Hydraulic Mineral Brake Oil 100ml', 'Consumables', 'Hydraulic Mineral Brake Oil 100ml — workshop standard spare part',
        550.00, 290.00, '2710', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '2fd901ae-cc3c-541c-81d7-6ba898134f5a', 'FF-FLD-DOT', 'DOT 5.1 Brake Fluid 250ml', 'Consumables', 'DOT 5.1 Brake Fluid 250ml — workshop standard spare part',
        590.00, 310.00, '3819', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '2aca2a35-421c-5d34-a191-7e7edce75fdb', 'FF-PTCH-KT', 'Glueless Tube Patch Kit', 'Consumables', 'Glueless Tube Patch Kit — workshop standard spare part',
        150.00, 65.00, '4016', 12.00, 0.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '300fcc50-4c8f-53a1-bc95-4fbf0383477c', 'FF-QLK-11S', '11-Speed Quick Link (Pair)', 'Drivetrain', '11-Speed Quick Link (Pair) — workshop standard spare part',
        280.00, 140.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '6ad34522-39b5-511f-aa89-6c1f30e8b40a', 'FF-CRK-3X', 'Triple Crankset 42/34/24T 170mm', 'Drivetrain', 'Triple Crankset 42/34/24T 170mm — workshop standard spare part',
        1650.00, 950.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'd06891f9-e556-52fd-8653-18f095bbaf8d', 'FF-SDL-GEL', 'Ergonomic Touring Gel Saddle', 'Cockpit', 'Ergonomic Touring Gel Saddle — workshop standard spare part',
        990.00, 540.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '938be949-fcb4-57df-9bfc-1bfef556ee6c', 'FF-CGE-ALY', 'Lightweight Alloy Bottle Cage', 'Accessories', 'Lightweight Alloy Bottle Cage — workshop standard spare part',
        250.00, 120.00, '8714', 12.00, 12.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '0d3dbe8f-222c-5e58-99c8-c05ecfbeae0a', 'FF-BEL-BRS', 'Classic Brass Handlebar Bell', 'Accessories', 'Classic Brass Handlebar Bell — workshop standard spare part',
        240.00, 110.00, '8306', 12.00, 0.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        '154a70bc-2498-5e42-8cff-d31ffc1b1fb3', 'FF-LGT-USB', 'USB Rechargeable Rear Safety Light', 'Accessories', 'USB Rechargeable Rear Safety Light — workshop standard spare part',
        550.00, 290.00, '8512', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'f973c4d3-6c62-53d3-a2f8-9fcf4bc435aa', 'FF-LCK-CBL', 'Coiled Combination Cable Lock 120cm', 'Accessories', 'Coiled Combination Cable Lock 120cm — workshop standard spare part',
        490.00, 260.00, '8301', 18.00, 18.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
    INSERT INTO public.Products (Id, Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, PurchaseTaxRate, IsActive, CreatedBy, CreatedAt)
    VALUES (
        'dbfc4134-b511-51bb-9904-b6ca30cc6bd5', 'FF-PMP-FLR', 'High-Pressure Floor Pump with Gauge', 'Accessories', 'High-Pressure Floor Pump with Gauge — workshop standard spare part',
        1450.00, 850.00, '8414', 28.00, 28.00, TRUE, '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-06-01T09:00:00+05:30'
    )
    ON CONFLICT DO NOTHING;
END $$;
COMMIT;
