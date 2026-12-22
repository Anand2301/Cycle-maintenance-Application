# Phase 13 --- Accounts, Finance and GST implementation

## Mission and authority

Execute in the existing Cycle Maintenance .NET
10/FastEndpoints/Dapper/PostgreSQL and Angular/PrimeNG workspace. Target
five hours, not a waiver of correctness. Implement, test and report
actual evidence; do not merely plan. No production access, migration,
commits, pushes or deployment. Use disposable loopback PostgreSQL only.
Preserve existing work and API contracts. Do not create a new workspace.
Read implementation-prompts/IMPLEMENTATION-ROADMAP.md, approved
requirements and Phase 11/12 prompts before edits. Inspect git status
and actual code/schema; do not discard unrelated changes. Parallelize
independent work only with nonoverlapping ownership. Stop for
destructive changes, unresolved financial semantics or security
blockers; continue independent safe work.

## A --- Baseline and contract audit

Reproduce Phase 12 baseline: 54 tables, 13 protected accounts, 7
SchemaVersions, 120 xUnit and 104 Vitest tests, clean builds. Verify
SHA256 of 20261218_01_R631_PurchasesSuppliersAndAccounting.sql =
e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a and
20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql =
c109d396291acc87c5fc14a08a9c7d597c802e9e6f0a32f4206fb081a13dd7af.
Inspect actual Accounts, JournalEntries, JournalEntryLines, Purchases,
PurchaseItems, PurchasePayments, Invoices, InvoiceItems, Payments,
TicketAdvances, ServiceCenterInventory, InventoryTransactions, AuditLogs
and existing reporting endpoints. Map actual account types, normal
balances, posting dates, center attribution, currency, status and
immutability. Inspect JournalPostingService, BillingJournalService,
InventoryValuationService and SessionCacheService. Do not alter prior
migration checksums. Verify journal header totals against actual lines,
source uniqueness, transaction boundaries and historical cost flags.
Report any discrepancy before relying on data. Verify existing ticket
completion stock consumption and invoice issue do not double deduct.
Verify invoice issuance before completion cannot silently omit later
work; surface policy gap rather than unlocking issued invoices.

## B --- Financial foundation and migration

Reuse existing ledger as single source of truth. Add only missing schema
through a new versioned forward and rollback migration (candidate
20261218_03_R631_AccountsExpensesAndReporting.sql; verify sequence). Add
protected expense accounts and minimal expense categories/expense
records only if absent; support manual paid expenses, date, category,
description, amount, Cash or UPI, center, actor, reference and
idempotency. No attachments, unpaid expenses, supplier credit, payroll
or bank connectivity. Optional expense entry is needed for meaningful
net profit; do not invent historical expenses. Post expense debit and
cash/UPI credit atomically with audit, immutable posted records and
duplicate protection. Zero/negative amounts rejected; decimal INR paise
rounding, no floats. Corrections/refunds remain gated pending accountant
policy; no destructive editing or deletion of posted records. Use
explicit financial period boundaries (April--March, Asia/Kolkata);
period locking and opening balances are unconfirmed, do not fabricate
them or silently implement irreversible closure. Provide read-only
completeness status and documented future opening-balance pathway.
Preserve existing system account codes and classifications, including
provisional tax and UPI clearing; never imply UPI clearing equals bank
balance. Rehearse apply/rollback/reapply on disposable database with
schema counts, checksums, constraints, seeded accounts and migration
tracking; rollback only on disposable data, document dependencies and
data-loss risk. Add indexes only with query evidence.

## C --- Backend reporting and API

Use Admin authorization server-side for every finance endpoint and
export; enforce service-center scope consistently, reject unauthorized
center IDs, protect costs/profit from all other roles including
customer. Use parameterized SQL, bounded pagination, stable sorting,
cancellation and consistent read snapshot for multi-query report totals.
Use existing response/error conventions. Proposed routes (adapt to
existing conventions, avoid duplicates): GET /api/accounts/dashboard,
/ledger, /trial-balance, /profit-loss, /balance-sheet, /cash-flow,
/purchase-register, /sales-register, /stock-valuation,
/product-profitability, /customer-dues, /supplier-dues, /gst-summary,
/expenses; POST /api/accounts/expenses; GET /api/accounts/expenses/{id};
report export endpoint with allowlisted report and format. Document
final contracts and DTOs. Dashboard uses one consolidated request;
reports loaded on demand. Filters weekly/monthly/FY/custom with explicit
IST inclusive start/exclusive end, bounded ranges or paginated/export
limits; historical as-of balances must not use current stock or future
entries. All amounts INR decimal. Return filter metadata, as-of
timestamp, completeness flags and reasons. Never aggregate different
centers incorrectly.

### Report semantics

-   Ledger: opening movement/balance, chronological debit/credit,
    running balance, closing balance, source references; no invented
    opening balance. Trial balance: account-level opening, period
    movements, closing debit/credit and equality; reconcile actual
    journal lines and flag discrepancies.
-   P&L: posted revenue excluding tax, posted COGS and expenses;
    distinguish gross and net recorded profit. Do not use cash receipts
    as revenue or purchases as COGS. If relevant unknown cost exists,
    authoritative gross/net profit and margin must be null/blocked; show
    known components and reasons, not fictitious zero cost. Missing
    expense coverage also marks net result incomplete.
-   Balance sheet: as-of assets, liabilities, equity including
    accumulated earnings without double counting; customer advances
    liability, inventory asset, receivable and provisional tax accounts
    properly classified. Label recorded-only until opening
    assets/liabilities/equity confirmed. Unknown inventory valuation
    blocks authoritative totals. Never plug discrepancies with
    fabricated equity.
-   Cash flow: actual cash/UPI movements, operating/investing/financing
    classification where supported; distinguish advances, settlement and
    purchases; exclude noncash invoice issuance, advance allocation and
    COGS; no double counting transfers. Reconcile opening plus movements
    to closing recorded balance. No bank balance claims.
-   Purchase/sales registers: posted purchases/issued invoices only,
    snapshots, net/tax/gross, payment status, source identifiers; drafts
    excluded. Customer dues as-of from invoice and allocations/payments;
    advances separately; supplier full-payment policy means normally
    zero dues, do not add credit workflow or infer debts. Distinguish
    outstanding settlement from credit sales.
-   Stock valuation: current WAC and quantity, unknown stock explicitly
    separated, known subtotal; historical report only if transaction
    history supports reconstruction, otherwise clearly unsupported.
    Product profitability from issued invoice item net revenue and
    historical cost snapshots, allocate invoice discounts consistently
    and reconcile to revenue; unknown costs block affected margin. No
    direct parts sales.
-   GST: purchase input and sales output percentages and amounts,
    separate eligible/ineligible/unknown purchase tax; no automatic ITC
    eligibility or statutory payable claim. Provisional net difference
    clearly labeled, not tax return or compliant GST invoice. No GSTIN
    input. Preserve tax snapshots and rounding. GST registration/ITC
    remain accountant decisions.

## D --- Angular integration

Reuse PrimeNG, existing design tokens, adminGuard, topbar/navigation and
SessionCacheService. Add Admin Accounts overview, reports and expense
entry routes; cards for recorded sales, purchases, expenses, known
stock, outstanding invoice balances, input/output tax, profit only when
supported. Show prominent completeness warnings and null as unavailable,
not zero. Report tabs or child routes, server pagination, date/center
filters, loading/error/empty states, accessible labels, mobile
responsive tables and export actions. No eager request per card; cache
keys include identity, center and filters; invalidate on purchase,
invoice issue, advance, settlement and expense mutations; clear on
logout/role change, prevent stale cross-user data. Do not expose cost
data in staff/customer DTOs or caches. Keep existing routes working.
Implement actual XLSX and PDF downloads using suitable existing
libraries or approved compatible dependencies, no CSV disguised as XLSX;
verify file signatures, report totals, filters, pagination completeness
and safe spreadsheet text (formula injection). Export authorization same
as report, bound resource usage, no sensitive bank details.

## E --- Verification and reconciliation

Add meaningful xUnit integration and Vitest coverage; reproduce full
suites and builds, no skipped failures. Test Admin vs
Technician/Employee/Customer/anonymous and cross-center access including
exports. Test expense posting, idempotency, concurrent duplicate,
rollback on injected failure, immutable records, invalid amounts and
dates. Test IST boundaries, FY rollover, filters, pagination, historical
balances, empty data, unknown cost, tax eligibility, draft exclusion,
advance allocation, no double count and export contents. Reproduce Phase
12 fixture: purchase 10 @150 =1500 inventory (verify tax treatment),
advance 200 UPI, invoice service 500 +90 tax and parts 500 +60 tax
=1150, COGS 300, remaining inventory 1200, final cash 950. Expected
revenue 1000, gross recorded profit 700 before expenses, output tax 150,
receivable and advance liability zero after settlement; cash/UPI
combined net movement -350 assuming purchase paid 1500 and no other
transactions. Add expense 100 and verify recorded net profit 600, net
cash movement -450, balanced trial balance and balance sheet with
explicit recorded-only caveat. Adjust fixture expectations only for
explicitly documented actual tax treatment. Test unknown cost variant
blocks authoritative profit. Test line/header journal reconciliation and
report totals across exports. Check PDF rendering and XLSX openability.
Run desktop/mobile smoke if browser available; if missing, document
exact blocker and safe installation plan for Phase 15, do not claim
PASS. Verify Phase 12 role discrepancy: earlier invoice generation by
staff and Manager discount authorization versus current Admin-only
endpoints; do not broaden access silently. Document exact policy/role
gaps for Phase 15 or conditional correction; preserve Admin-only finance
and ticket-detail restrictions. Check earlier ticket UDF/inspection
requirements only for regression, not new scope.

## F --- Roadmap and completion gate

Append dated execution entry to existing
implementation-prompts/IMPLEMENTATION-ROADMAP.md preserving baseline and
prior entries: scope, actual changes, files, migration names/checksums,
API contracts, validation commands/results, decisions, blockers, next
action and Phase 14 dependencies. Verify file path and entry. If writes
prohibited return proposed entry. Report git status, no
commits/push/deployment/production access, schema counts and rollback
evidence, actual test totals, build warnings, browser status, sample
reconciliations, report completeness limitations and endpoint
authorization. Provide GO/NO-GO separately for local implementation,
Phase 14 readiness and production readiness. Phase 14 must reuse
invoice/payment records through ownership-scoped customer DTOs, never
expose ledger/cost/profit. OTP provider credentials and appointment
readiness remain pending. Do not claim statutory compliance, complete
historical accounting or release readiness without evidence. No extra
prompt unless genuine blocker; retain Phase 14 and 15 sequence and
maximum two conditional corrections.
