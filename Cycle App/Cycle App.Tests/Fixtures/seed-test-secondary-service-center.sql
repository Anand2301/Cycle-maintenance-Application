-- Idempotent test-only fixture for Phase 03.2 Stage A.4
-- Target ONLY: cycle_maintenance_test on 127.0.0.1:5435 as cycle_pg_admin.
-- Do NOT execute against cycle_maintenance_dev or Neon.

DO $$
BEGIN
    IF current_database() <> 'cycle_maintenance_test' THEN
        RAISE EXCEPTION 'Refusing to seed test fixture into unexpected database: %', current_database();
    END IF;
END $$;

INSERT INTO public.servicecenters (
    code,
    name,
    address,
    city,
    state,
    postalcode,
    country,
    phonenumber,
    email,
    timezone,
    isactive
)
VALUES (
    'TEST_SECONDARY',
    'Test Secondary Service Centre',
    '200 Test Workshop Avenue, Koramangala',
    'Bengaluru',
    'Karnataka',
    '560034',
    'India',
    '+919677673739',
    'secondary-test@freewheel.app',
    'Asia/Kolkata',
    TRUE
)
ON CONFLICT (code) DO NOTHING;
