-- =============================================================================
-- Rollback: 20261218_03_R631_Rollback_AccountsExpensesAndReporting.sql
-- Target: Reverses 20261218_03_R631_AccountsExpensesAndReporting.sql
-- WARNING: Only for disposable/non-populated rollback rehearsal!
-- =============================================================================

BEGIN;

SELECT pg_advisory_xact_lock(hashtext('cycle_maintenance_r631_migrations'));

DROP TRIGGER IF EXISTS trg_prevent_expense_tamper_trigger ON public.Expenses;
DROP FUNCTION IF EXISTS public.trg_prevent_expense_tamper();
DROP INDEX IF EXISTS public.idx_journalentries_entrydate;
DROP INDEX IF EXISTS public.idx_expenses_center_date;
DROP INDEX IF EXISTS public.uq_expenses_idempotency;

DROP TABLE IF EXISTS public.Expenses;
DROP TABLE IF EXISTS public.ExpenseCategories;

DELETE FROM public.Accounts
WHERE Code IN ('5200', '5210', '5220', '5230', '5290')
  AND IsSystemAccount = TRUE;

DELETE FROM public.SchemaVersions
WHERE ScriptName = '20261218_03_R631_AccountsExpensesAndReporting.sql';

COMMIT;
