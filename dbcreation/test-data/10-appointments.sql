-- =============================================================================
-- 10-appointments.sql: 35 Appointments across Booked, Confirmed, Completed, Cancelled, NoShow
-- =============================================================================

BEGIN;

DO $$
DECLARE
    v_main_center UUID;
BEGIN
    SELECT Id INTO STRICT v_main_center FROM public.ServiceCenters WHERE Code = 'MAIN';

    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '07190b37-410a-5b59-8a77-3d5fc388fecf', 'APT-SEED-0001', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', '2026-07-05'::date, '09:00:00'::time, '2026-07-05T09:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-03T09:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '3add453c-a879-5074-8ea1-52a36b452447', 'APT-SEED-0002', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '2026-07-10'::date, '10:30:00'::time, '2026-07-10T10:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-08T10:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'a3f97c69-1f0b-561b-b8e5-a22381984ba5', 'APT-SEED-0003', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '2026-07-15'::date, '11:00:00'::time, '2026-07-15T11:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-13T11:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '616ecd36-35ed-50e0-9164-7949e63e1142', 'APT-SEED-0004', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '2026-07-20'::date, '12:30:00'::time, '2026-07-20T12:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-18T12:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '2842a2af-46f1-5bd8-aef8-3cf22b9ee2b9', 'APT-SEED-0005', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '2026-07-25'::date, '13:00:00'::time, '2026-07-25T13:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-23T13:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'fafba57c-0248-56fd-86ae-60a885a8ca14', 'APT-SEED-0006', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', '2026-07-30'::date, '14:30:00'::time, '2026-07-30T14:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-07-28T14:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '0cad70bc-0b36-542a-9589-30f295c05ab1', 'APT-SEED-0007', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '2026-08-04'::date, '15:00:00'::time, '2026-08-04T15:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-02T15:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '4b40e919-b273-522d-84aa-40fbcd79e74e', 'APT-SEED-0008', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', '2026-08-09'::date, '16:30:00'::time, '2026-08-09T16:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-07T16:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'e3d1a583-7ab8-556a-848b-5710faad32a7', 'APT-SEED-0009', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', '2026-08-14'::date, '09:00:00'::time, '2026-08-14T09:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-12T09:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'c622b002-6251-5c5d-8b87-70ad3e00f1de', 'APT-SEED-0010', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', '2026-08-19'::date, '10:30:00'::time, '2026-08-19T10:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-17T10:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'c8f53146-e54d-5d3d-abdf-58195033ca3e', 'APT-SEED-0011', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '742eff8e-abc5-51c5-bb88-89148bb1d79f', '2026-08-24'::date, '11:00:00'::time, '2026-08-24T11:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-22T11:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'd14eadd1-8f17-5383-a436-a2960b374459', 'APT-SEED-0012', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', 'e095a92b-252c-5053-9b0e-2d7588b17047', '2026-08-29'::date, '12:30:00'::time, '2026-08-29T12:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-08-27T12:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'cad143b4-2f94-5d91-8db2-d15bce6b764f', 'APT-SEED-0013', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '25a9c59f-1e74-5d73-b8c7-c173bbca053f', '2026-09-03'::date, '13:00:00'::time, '2026-09-03T13:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-01T13:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'ce12dada-1e0f-51ec-9ae1-016ae7807149', 'APT-SEED-0014', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', 'ca806925-0477-55f5-bc44-2eac29d04ac4', '2026-09-08'::date, '14:30:00'::time, '2026-09-08T14:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-06T14:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'e15e7bc4-a2c3-528e-b77a-643e8dfa00b9', 'APT-SEED-0015', v_main_center, '65c5a851-86db-562d-ae79-121047a7746c', '280deaa6-4f8d-518d-b734-357c0b357e62', '2026-09-13'::date, '15:00:00'::time, '2026-09-13T15:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-11T15:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '489e01c9-6a9a-574c-a866-92a3b1dce3db', 'APT-SEED-0016', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '77d0aec2-24f1-5936-8606-d94179a42079', '2026-09-18'::date, '16:30:00'::time, '2026-09-18T16:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-16T16:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'dbc71a59-e619-541d-921d-cafe6f8af193', 'APT-SEED-0017', v_main_center, '763754b3-0e47-597d-b76f-fab229bd1477', '7335b48e-706b-5cd7-95ab-8c45d875fe8c', '2026-09-23'::date, '09:00:00'::time, '2026-09-23T09:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-21T09:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '58f3fe21-c236-584b-8cb6-3f20b2b5705c', 'APT-SEED-0018', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'bbfe5837-5c60-51e9-bc14-4e7e2075d786', '2026-09-28'::date, '10:30:00'::time, '2026-09-28T10:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Completed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-09-26T10:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'f269ff60-993c-544f-abcf-cb607a7ea939', 'APT-SEED-0019', v_main_center, 'f85c3328-b719-54de-8031-5974c928d885', 'f506a373-7210-5963-b012-06b993dbcd92', '2026-10-03'::date, '11:00:00'::time, '2026-10-03T11:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'TicketCreated', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-01T11:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'ab25eb5c-f99c-5d99-94de-895b2074973a', 'APT-SEED-0020', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', '62a0991f-d1d9-5700-8691-c91f070c40b4', '2026-10-08'::date, '12:30:00'::time, '2026-10-08T12:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'TicketCreated', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-06T12:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '7cc3a91e-7a92-5345-9617-48759812ea6c', 'APT-SEED-0021', v_main_center, 'f4f10776-98ab-5ac6-a52d-ae568fbe0991', 'a18c5fa5-71ae-5831-b362-4377a5537983', '2026-10-13'::date, '13:00:00'::time, '2026-10-13T13:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'TicketCreated', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-11T13:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '3ce0fb1b-702f-5174-82c8-0487f2e48d1a', 'APT-SEED-0022', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '5008e38a-dea3-53c0-bed1-d7b7249a5586', '2026-10-18'::date, '14:30:00'::time, '2026-10-18T14:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'TicketCreated', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-16T14:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'd79af47c-5a00-5b27-8e79-4481e5aa2b3b', 'APT-SEED-0023', v_main_center, '36e90864-5142-50f4-a2cd-e0cfad2a3b9d', '91ac5970-7914-5cff-ac8f-4651391f047a', '2026-10-23'::date, '15:00:00'::time, '2026-10-23T15:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'TicketCreated', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-10-21T15:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'ba9cf21b-5468-5594-ab76-e682315408b2', 'APT-SEED-0024', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', 'ca2cf27b-f723-5f51-b6a4-6a5a10a48f2d', '2026-12-25'::date, '16:30:00'::time, '2026-12-25T16:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Confirmed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-23T16:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'e588b20b-4634-53f6-ad21-6925e375390d', 'APT-SEED-0025', v_main_center, 'eb015660-48de-5cf9-8a71-db8e063245d2', '02ba34b3-5c73-5064-99e4-001df7b2b67c', '2026-12-26'::date, '09:00:00'::time, '2026-12-26T09:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Confirmed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-24T09:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'eb730f52-e8ef-53f3-8822-6bcbf76e5172', 'APT-SEED-0026', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', '324e6db8-efa1-5770-8e67-6f534dfe495e', '2026-12-27'::date, '10:30:00'::time, '2026-12-27T10:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Confirmed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-25T10:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '15257e0a-1fdf-51ea-9f50-f1ffecbc6e39', 'APT-SEED-0027', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd4063a13-1e46-5eae-b27d-26f5791f069e', '2026-12-28'::date, '11:00:00'::time, '2026-12-28T11:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Confirmed', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-26T11:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '61ad78e0-fce9-5d4c-952b-8eaf37980197', 'APT-SEED-0028', v_main_center, '4b3439d2-aec8-5bb1-9baf-11a76fc28d81', 'd822cdf9-7e52-5041-98d3-923eb19c585c', '2026-12-29'::date, '12:30:00'::time, '2026-12-29T12:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Booked', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-27T12:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'fa02f3e4-e132-5027-ab97-3dd36488d3c7', 'APT-SEED-0029', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'aa3ebe20-1758-51d9-8a97-432fab782ba2', '2026-12-23'::date, '13:00:00'::time, '2026-12-23T13:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Booked', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-21T13:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        'eaafdfe1-8883-5534-a163-cf8f4c91510d', 'APT-SEED-0030', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', 'd0d6b9b6-42f7-5756-9a80-48d6e94b11c2', '2026-12-24'::date, '14:30:00'::time, '2026-12-24T14:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Booked', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-22T14:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '187fd945-17b8-5a97-b8d8-90f15b7bfe3a', 'APT-SEED-0031', v_main_center, '1ecc1257-1ecd-5bca-9256-3e58b671f61a', '917560db-0cf1-5188-b761-c04b2eaaa311', '2026-12-25'::date, '15:00:00'::time, '2026-12-25T15:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Booked', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-23T15:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '9e3cedce-90cf-5a51-9d07-2487df04d285', 'APT-SEED-0032', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'ff277b2c-75db-5ebc-9a4f-e9394d5b8300', '2026-12-07'::date, '16:30:00'::time, '2026-12-07T16:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Cancelled', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-05T16:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '342a4c38-6917-5677-805f-7bfe3f1c8f96', 'APT-SEED-0033', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', 'e276643c-5edb-513d-8400-c7ce2c933e64', '2026-12-12'::date, '09:00:00'::time, '2026-12-12T09:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'Cancelled', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-10T09:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '0808560a-e525-5382-9d04-f1d111c6cd17', 'APT-SEED-0034', v_main_center, '1ee1a1d7-a25b-50e2-b5ab-9083464f0d84', '67d91232-1628-5220-a7b6-612654c12870', '2026-12-17'::date, '10:30:00'::time, '2026-12-17T10:30:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'NoShow', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-15T10:30:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
    INSERT INTO public.Appointments (
        Id, AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, ScheduledAt,
        ServiceDetails, Notes, Status, CreatedBy, CreatedAt
    ) VALUES (
        '55197c0f-c097-5a5b-88a5-4c828ac73606', 'APT-SEED-0035', v_main_center, 'f9f1273d-e868-53e8-a423-d318c71b7bac', '02ed8515-0934-5707-8802-e836d9a50ec2', '2026-12-22'::date, '11:00:00'::time, '2026-12-22T11:00:00+05:30'::timestamptz,
        'Periodic bicycle maintenance & safety check', 'Seeded appointment', 'NoShow', '7745ec40-f812-5749-99fe-08ad50991a8d', '2026-12-20T11:00:00+05:30'::timestamptz
    ) ON CONFLICT (Id) DO NOTHING;
END $$;
COMMIT;
