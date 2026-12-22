-- =============================================================================
-- Rollback: 20261219_01_R631_Rollback_ManagerRoleDiscountApprovalAndDualOtp.sql
-- Reverses 20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql (pre-traffic only)
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

ALTER TABLE public.CustomerOtpChallenges
    DROP COLUMN IF EXISTS Channel;

ALTER TABLE public.Invoices
    DROP COLUMN IF EXISTS DiscountApprovedSnapshotHash,
    DROP COLUMN IF EXISTS DiscountApprovedAt,
    DROP COLUMN IF EXISTS DiscountApprovedByUserId;

DELETE FROM public.Roles
WHERE Name = 'Manager'
  AND NOT EXISTS (SELECT 1 FROM public.UserRoles ur WHERE ur.RoleId = public.Roles.Id);

DELETE FROM public.schemaversions
WHERE scriptname = '20261219_01_R631_ManagerRoleDiscountApprovalAndDualOtp.sql';

COMMIT;
