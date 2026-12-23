-- =============================================================================
-- 07-customers-and-bicycles.sql: 10 Customers, 10 Addresses, 25 Bicycles (5x2 + 5x3)
-- =============================================================================

BEGIN;

INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'CUST-SEED-001', 'Raghavan Iyer', '+919000020001', 'raghavan.iyer@example.com', '14 Luz Church Road, Mylapore, Chennai, TN 600004', 'WhatsApp', TRUE, '2026-06-25T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('b1456992-012a-5da5-9445-a353e512296b', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '14 Luz Church Road', 'Chennai', 'Tamil Nadu', 'India', '600004', 'Home', TRUE, '2026-06-25T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('324e6db8-efa1-5770-8e67-6f534dfe495e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'Trek', 'Marlin 7 Gen 3', 'MTB', 'FF-SN-2024-0001', 'Matte Black', '2025-12-22'::date, TRUE, '2026-06-25T10:00:00+05:30'::timestamptz, '2026-12-21'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('d4063a13-1e46-5eae-b27d-26f5791f069e', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'Trek', 'Domane AL 3', 'Road', 'FF-SN-2025-0002', 'Alpine Blue', '2025-11-27'::date, TRUE, '2026-06-25T10:00:00+05:30'::timestamptz, '2026-12-22'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('d822cdf9-7e52-5041-98d3-923eb19c585c', '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'Giant', 'Talon 1', 'MTB', 'FF-SN-2026-0003', 'Amber Glow', '2025-11-02'::date, TRUE, '2026-06-25T10:00:00+05:30'::timestamptz, '2026-12-23'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'CUST-SEED-002', 'Meenakshi Sundaram', '+919000020002', 'meenakshi.s@example.com', '22 Race Course Road, Coimbatore, TN 641018', 'SMS', TRUE, '2026-07-05T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('750b8ea0-b1c9-5186-8a55-f76bc16acf9d', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '22 Race Course Road', 'TN 641018', 'Tamil Nadu', 'India', '641018', 'Home', TRUE, '2026-07-05T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('aa3ebe20-1758-51d9-8a97-432fab782ba2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'Giant', 'Escape 2 Disc', 'Hybrid', 'FF-SN-2024-0004', 'Charcoal', '2025-10-08'::date, TRUE, '2026-07-05T10:00:00+05:30'::timestamptz, '2026-12-24'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('d0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'Marin', 'Four Corners', 'Gravel', 'FF-SN-2025-0005', 'Satin Green', '2025-09-13'::date, TRUE, '2026-07-05T10:00:00+05:30'::timestamptz, '2026-12-25'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('917560db-0cf1-5188-b761-c04b2eaaa311', '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'Marin', 'Fairfax 1', 'Hybrid', 'FF-SN-2026-0006', 'Gloss Silver', '2025-08-19'::date, TRUE, '2026-07-05T10:00:00+05:30'::timestamptz, '2026-12-26'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'CUST-SEED-003', 'Anandhakrishnan Pillai', '+919000020003', 'anand.pillai@example.com', '8 Anna Nagar East, Madurai, TN 625020', 'WhatsApp', TRUE, '2026-07-15T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('5e153d1f-1a41-58ba-8918-581c2c551e22', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '8 Anna Nagar East', 'TN 625020', 'Tamil Nadu', 'India', '625020', 'Home', TRUE, '2026-07-15T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'Scott', 'Aspect 940', 'MTB', 'FF-SN-2024-0007', 'Granite Black', '2025-07-25'::date, TRUE, '2026-07-15T10:00:00+05:30'::timestamptz, '2026-12-27'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('e276643c-5edb-513d-8400-c7ce2c933e64', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'Scott', 'Speedster 30', 'Road', 'FF-SN-2025-0008', 'Dark Grey', '2025-06-30'::date, TRUE, '2026-07-15T10:00:00+05:30'::timestamptz, '2026-12-21'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('67d91232-1628-5220-a7b6-612654c12870', '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'Merida', 'Big Nine 300', 'MTB', 'FF-SN-2026-0009', 'Silk Anthracite', '2025-06-05'::date, TRUE, '2026-07-15T10:00:00+05:30'::timestamptz, '2026-12-22'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('f9f1273d-e868-53e8-a423-d318c71b7bac', 'CUST-SEED-004', 'Priyadharshini Mohan', '+919000020004', 'priya.mohan@example.com', '45 Besant Avenue, Adyar, Chennai, TN 600020', 'Email', TRUE, '2026-07-25T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('07f7d765-3201-521e-8d4d-52d95e4d9d5d', 'f9f1273d-e868-53e8-a423-d318c71b7bac', '45 Besant Avenue', 'Chennai', 'Tamil Nadu', 'India', '600020', 'Home', TRUE, '2026-07-25T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('02ed8515-0934-5707-8802-e836d9a50ec2', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'Merida', 'Crossway 100', 'Hybrid', 'FF-SN-2024-0010', 'Metallic Blue', '2025-05-11'::date, TRUE, '2026-07-25T10:00:00+05:30'::timestamptz, '2026-12-23'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('742eff8e-abc5-51c5-bb88-89148bb1d79f', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'Polygon', 'Path 3', 'Hybrid', 'FF-SN-2025-0011', 'Olive Green', '2025-04-16'::date, TRUE, '2026-07-25T10:00:00+05:30'::timestamptz, '2026-12-24'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('e095a92b-252c-5053-9b0e-2d7588b17047', 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'Polygon', 'Bend R2', 'Gravel', 'FF-SN-2026-0012', 'Sand', '2025-03-22'::date, TRUE, '2026-07-25T10:00:00+05:30'::timestamptz, '2026-12-25'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('65c5a851-86db-562d-ae79-121047a7746c', 'CUST-SEED-005', 'Suresh Babu', '+919000020005', 'suresh.babu@example.com', '19 Thillai Nagar, Tiruchirappalli, TN 620018', 'Phone', TRUE, '2026-08-04T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('14b923a5-f558-54ff-a6cb-b03924f56307', '65c5a851-86db-562d-ae79-121047a7746c', '19 Thillai Nagar', 'TN 620018', 'Tamil Nadu', 'India', '620018', 'Home', TRUE, '2026-08-04T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('25a9c59f-1e74-5d73-b8c7-c173bbca053f', '65c5a851-86db-562d-ae79-121047a7746c', 'Firefox', 'Bad Attitude 8', 'MTB', 'FF-SN-2024-0013', 'Crimson Red', '2025-02-25'::date, TRUE, '2026-08-04T10:00:00+05:30'::timestamptz, '2026-12-26'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('ca806925-0477-55f5-bc44-2eac29d04ac4', '65c5a851-86db-562d-ae79-121047a7746c', 'Firefox', 'Rapide 21S', 'Hybrid', 'FF-SN-2025-0014', 'Matte Grey', '2025-01-31'::date, TRUE, '2026-08-04T10:00:00+05:30'::timestamptz, '2026-12-27'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('280deaa6-4f8d-518d-b734-357c0b357e62', '65c5a851-86db-562d-ae79-121047a7746c', 'Rockrider', 'ST 530', 'MTB', 'FF-SN-2026-0015', 'Yellow Black', '2025-01-06'::date, TRUE, '2026-08-04T10:00:00+05:30'::timestamptz, '2026-12-21'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('763754b3-0e47-597d-b76f-fab229bd1477', 'CUST-SEED-006', 'Kavitha Balasubramanian', '+919000020006', 'kavitha.b@example.com', '7 Fairlands Main Road, Salem, TN 636016', 'WhatsApp', TRUE, '2026-08-14T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('5c5760d0-3636-5567-801c-8d799c366188', '763754b3-0e47-597d-b76f-fab229bd1477', '7 Fairlands Main Road', 'TN 636016', 'Tamil Nadu', 'India', '636016', 'Home', TRUE, '2026-08-14T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('77d0aec2-24f1-5936-8606-d94179a42079', '763754b3-0e47-597d-b76f-fab229bd1477', 'Rockrider', 'Triban RC 120', 'Road', 'FF-SN-2024-0016', 'Abyss Blue', '2024-12-12'::date, TRUE, '2026-08-14T10:00:00+05:30'::timestamptz, '2026-12-22'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('7335b48e-706b-5cd7-95ab-8c45d875fe8c', '763754b3-0e47-597d-b76f-fab229bd1477', 'Cannondale', 'Trail 6', 'MTB', 'FF-SN-2025-0017', 'Graphite', '2024-11-17'::date, TRUE, '2026-08-14T10:00:00+05:30'::timestamptz, '2026-12-23'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('f85c3328-b719-54de-8031-5974c928d885', 'CUST-SEED-007', 'Nithin Rajagopal', '+919000020007', 'nithin.r@example.com', '88 ECR Road, Neelankarai, Chennai, TN 600115', 'WhatsApp', TRUE, '2026-08-24T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('466ada22-3883-5686-866c-d301d56241b9', 'f85c3328-b719-54de-8031-5974c928d885', '88 ECR Road', 'Chennai', 'Tamil Nadu', 'India', '600115', 'Home', TRUE, '2026-08-24T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('bbfe5837-5c60-51e9-bc14-4e7e2075d786', 'f85c3328-b719-54de-8031-5974c928d885', 'Cannondale', 'Topstone 4', 'Gravel', 'FF-SN-2026-0018', 'Mango', '2024-10-23'::date, TRUE, '2026-08-24T10:00:00+05:30'::timestamptz, '2026-12-24'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('f506a373-7210-5963-b012-06b993dbcd92', 'f85c3328-b719-54de-8031-5974c928d885', 'Specialized', 'Rockhopper Comp', 'MTB', 'FF-SN-2024-0019', 'Satin Oak', '2024-09-28'::date, TRUE, '2026-08-24T10:00:00+05:30'::timestamptz, '2026-12-25'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'CUST-SEED-008', 'Deepika Venkatesan', '+919000020008', 'deepika.v@example.com', '31 Perundurai Road, Erode, TN 638011', 'SMS', TRUE, '2026-09-03T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('780f1933-a2bd-554f-9475-3bca9d190401', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '31 Perundurai Road', 'TN 638011', 'Tamil Nadu', 'India', '638011', 'Home', TRUE, '2026-09-03T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('62a0991f-d1d9-5700-8691-c91f070c40b4', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'Specialized', 'Sirrus X 2.0', 'Hybrid', 'FF-SN-2025-0020', 'Cast Battleship', '2024-09-03'::date, TRUE, '2026-09-03T10:00:00+05:30'::timestamptz, '2026-12-26'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('a18c5fa5-71ae-5831-b362-4377a5537983', 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'Trek', 'FX 2 Disc', 'Hybrid', 'FF-SN-2026-0021', 'Quicksilver', '2024-08-09'::date, TRUE, '2026-09-03T10:00:00+05:30'::timestamptz, '2026-12-27'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'CUST-SEED-009', 'Gokulakrishnan S', '+919000020009', 'gokul.s@example.com', '12 Palayamkottai High Rd, Tirunelveli, TN 627002', 'Phone', TRUE, '2026-09-13T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('16a597a2-5654-5a05-a301-f0f24e500bf2', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '12 Palayamkottai High Rd', 'TN 627002', 'Tamil Nadu', 'India', '627002', 'Home', TRUE, '2026-09-13T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('5008e38a-dea3-53c0-bed1-d7b7249a5586', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'Giant', 'Contend AR 4', 'Road', 'FF-SN-2024-0022', 'Black Chrome', '2024-07-15'::date, TRUE, '2026-09-13T10:00:00+05:30'::timestamptz, '2026-12-21'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('91ac5970-7914-5cff-ac8f-4651391f047a', '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', 'Marin', 'Nicasio', 'Gravel', 'FF-SN-2025-0023', 'Gloss Black', '2024-06-20'::date, TRUE, '2026-09-13T10:00:00+05:30'::timestamptz, '2026-12-22'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.CustomerProfiles (Id, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, IsActive, CreatedAt, TokenVersion, NotificationOptIn)
VALUES ('eb015660-48de-5cf9-8a71-db8e063245d2', 'CUST-SEED-010', 'Swathi Narayanan', '+919000020010', 'swathi.n@example.com', '5 Boat Club Road, RA Puram, Chennai, TN 600028', 'WhatsApp', TRUE, '2026-09-23T10:00:00+05:30'::timestamptz, 1, TRUE)
ON CONFLICT (Id) DO NOTHING;

INSERT INTO public.CustomerAddresses (Id, CustomerId, AddressLine1, City, State, Country, PostalCode, AddressType, IsDefault, CreatedAt)
VALUES ('4f8b8d09-3152-5ac8-ade3-9e10b7ababaa', 'eb015660-48de-5cf9-8a71-db8e063245d2', '5 Boat Club Road', 'Chennai', 'Tamil Nadu', 'India', '600028', 'Home', TRUE, '2026-09-23T10:00:00+05:30'::timestamptz)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'Polygon', 'Siskiu D5', 'MTB', 'FF-SN-2026-0024', 'Teal', '2024-05-26'::date, TRUE, '2026-09-23T10:00:00+05:30'::timestamptz, '2026-12-23'::date)
ON CONFLICT (Id) DO NOTHING;
INSERT INTO public.Cycles (Id, CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, IsActive, CreatedAt, NextServiceDueDate)
VALUES ('02ba34b3-5c73-5064-99e4-001df7b2b67c', 'eb015660-48de-5cf9-8a71-db8e063245d2', 'Cannondale', 'Quick 4', 'Hybrid', 'FF-SN-2024-0025', 'Midnight', '2024-05-01'::date, TRUE, '2026-09-23T10:00:00+05:30'::timestamptz, '2026-12-24'::date)
ON CONFLICT (Id) DO NOTHING;

COMMIT;
