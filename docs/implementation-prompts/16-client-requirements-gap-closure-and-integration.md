# Phase 16 — Client requirements gap closure and integration

**Project:** Freewheel Factory — Cycle Maintenance Application  
**Execution environment:** Existing Angular/PrimeNG frontend, .NET 10/FastEndpoints/Dapper backend, PostgreSQL 16  
**Sequence:** First conditional corrective phase after Phases 11–15; Phase 17 remains reserved for separately authorized release/migration or further critical verification.  
**Planning date:** 18 December 2026

## 1. Mission, deliverables and non-negotiable boundaries

Execute this prompt as an implementation agent in the existing Antigravity workspace. Do not merely produce recommendations. Inspect the real repositories and database schema, build a client-requirement traceability matrix, correct confirmed implementation defects, integrate missing functionality where approved requirements and available configuration permit, and retest the complete application. Target one consolidated session; do not sacrifice integrity to meet a time estimate.

- **No production access, including read-only access.** Never connect to Neon, use production credentials, apply production migrations, send real SMS/WhatsApp messages, use real customer information, commit, push or deploy. A release runbook may be updated but never executed.
- Use disposable loopback PostgreSQL 16, isolated Testing configuration, synthetic accounts and synthetic phone numbers. Verify effective connection host, database name and environment before every migration/test startup. Fail closed on remote hosts or accidental production settings.
- Use the existing repositories; do not create another application/workspace, reset, clean, stash, discard or overwrite user changes. Preserve current branch and existing uncommitted work. Do not make any Git commits, even local ones.
- Preserve all established API contracts, staff auth, existing authorization and service-center scoping, completed-ticket lock, immutable posted financial records, stock and ledger invariants, soft-deactivation semantics and migration checksums. Add new interfaces only when necessary; prefer shared services.
- Do not invent client financial policies, taxes, discount limits, refund authorities, opening balances, statutory invoice numbers, retention intervals or messaging provider choices. Explicitly separate approved requirements, architectural defaults, contradictory requirements, and pending decisions. Continue independent safe work; ask for narrowly scoped clarification only when an irreversible, security-sensitive or financially material decision is needed.
- Do not introduce unrelated features, direct spare-parts sales, supplier credit, customer credit/installment workflows, bank connectivity, online payment gateways, mandatory GSTIN input, automatic GST filing, or advanced stock operations. Preserve any existing compatible functionality.
- Only use nonproduction dependencies/configuration. Do not hardcode secrets or test bypasses. Never expose personal information, OTP values, access tokens, purchase costs or secrets in artifacts/logs.
- Phase 15's reported pass is a baseline, not proof of feature-level verification. Retest gaps with actual behavior and preserve evidence. No claims of successful external delivery or production readiness based on mock tests.

## 2. Stage A — Preflight and baseline reproduction

1. Locate both existing repositories. Report paths, branches, HEAD, git status/diff and pre-existing changes. Earlier reports place the Angular project at `/Users/shyamsv/Desktop/cycle`; discover actual locations rather than assume.
2. Locate the **actual existing** master roadmap (reported under `docs/implementation-prompts/` or `implementation-prompts/`), approved specs, Phase 11–15 prompts/reports and the Phase 15 production runbook. Read them before edits. Do not create a second roadmap. Locate the client questionnaire and use the answer register below if the answered file is unavailable. Reconcile previous requirements rather than blindly follow obsolete plans.
3. Inspect actual schema, migrations, constraints, triggers, data access, DTOs, endpoint registrations, roles and policies, routes/guards/interceptors, shared services, caching, UI pages and tests. Inventory legacy and new code paths, including any endpoints reachable through alternate routes. Record exact file names, symbols, methods and SQL predicates, not just intended architecture.
4. Verify Phase 15 reported baseline on isolated PG16: 57 base tables, 18 protected accounting accounts, 9 SchemaVersions rows, 125/125 xUnit, 109/109 Vitest across 19 files, clean typecheck/build. Record discrepancies honestly; do not force counts.
5. Verify exact bytes of the four Phase 11–14 forward migrations:

| Migration | Expected SHA-256 |
|---|---|
| 20261218_01_R631_PurchasesSuppliersAndAccounting.sql | e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a |
| 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql | c109d396291acc87c5fc14a08a9c7d597c802e9e6f0a32f4206fb081a13dd7af |
| 20261218_03_R631_AccountsExpensesAndReporting.sql | f60cd5fe51ae68e0b3b063d0565e2ba831b723168b1bbeff2a49ef278c60930c |
| 20261218_04_R631_CustomerPortalAndOtp.sql | 80dc4bed772e7de0937bcd8e2214fd8d4bb8d6b3a8ff199d2c98220418997efd |

6. Confirm Phase 15 fixes are present: nullable filter casts in GetPurchasesEndpoint.cs and GetInvoicesEndpoint.cs (PostgreSQL 42P08), repeated appointment fixture handling in Phase14CustomerPortalTests.cs. Add focused regressions for null/optional filters and repeatable isolated appointments if absent. Check similar SQL for the same actual defect, not broad speculative refactoring.
7. Rehearse migrations on a fresh disposable 46-table prior baseline as available; verify 46 → 53 → 54 → 56 → 57 and reverse/reapply on disposable fixtures. Preserve historic migration bytes. Any necessary Phase 16 schema change must be additive and versioned (next verified sequence, with forward/rollback and checksums); rehearsal and data preservation required. Never imply destructive rollback is safe for real posted data.

## 3. Stage B — Mandatory client questionnaire traceability audit

Use the original 58-question Freewheel Factory Client Requirements Questionnaire and the client's latest explicit answers. The following register preserves the answered scope; earlier assumptions about credit purchases, direct sales and complete accounting UI are superseded.

For **each question Q01–Q58**, create an individual traceability row in a Markdown report next to the existing roadmap (suggested name `16-client-requirements-traceability.md`). Columns: ID, client answer/source, target behavior, DB objects/constraints, API/service/authorization, Angular route/component/action, automated test/evidence, browser evidence where relevant, status, gap/remediation and owner/next action. Use NOT APPLICABLE only with reason. Do not combine rows in a way that hides unanswered questions. Status vocabulary: VERIFIED, IMPLEMENTED BUT NOT VERIFIED, PARTIAL, MISSING, OUT OF SCOPE, POLICY BLOCKED, PROVIDER BLOCKED. An API without required UI is PARTIAL. A column or stub is not a working feature. Reassess statuses after fixes.

### Authoritative answer register

| ID | Latest answer or decision |
|---|---|
| 01 | Legal business name/address/contact not supplied here; use configured branding/contact, no invented values. |
| 02 | GST registration pending accountant/client; calculation by percentage only. |
| 03 | Explicitly no GST number input for current scope. Do not claim statutory GST compliance. |
| 04 | Number of locations not confirmed; preserve existing service-center model and scoping. |
| 05 | Accounting commencement date not confirmed. |
| 06 | Applicable rates/ITC/tax treatment need accountant confirmation. |
| 07 | Interstate/online sales not confirmed; workshop-only billing is approved. |
| 08 | Statutory e-invoicing/e-way bill/reverse charge applicability unconfirmed; do not implement or claim compliance. |
| 09 | Supplier name, phone, address. |
| 10 | Full supplier payment only. |
| 11 | Admin gives stock entry manually; posting updates stock exactly once. |
| 12 | Admin enters actual purchase cost manually; moving weighted average is previously proposed/implemented internal default, not a new client-selected policy. Verify and flag for accountant if needed. |
| 13 | Both GST-inclusive and GST-exclusive purchase entry. |
| 14 | Manual selling price. |
| 15 | No new purchase return/damage/adjustment/transfer workflow requested. Preserve existing functionality. |
| 16 | Low-stock alerts only; opening stock entry not requested. |
| 17 | No negative stock. |
| 18 | Workshop services only; no standalone parts sales. |
| 19 | Invoice at service completion, before completion if needed, manually by Admin. |
| 20 | Walk-in registration unsure; preserve existing customer flow. |
| 21 | Editable prices and item/invoice discounts, subject to approved role policy. |
| 22 | Invoice numbering unsure; preserve current internal sequence, no statutory claim. |
| 23 | A4 PDF, thermal receipt, printed and digital copies. |
| 24 | Logo/contact, customer/bicycle, parts/services, tax breakdown, terms/warranty. |
| 25 | Invoice correction policy unsure; issued invoices immutable pending approved correction procedure. |
| 26 | Download and WhatsApp. Distinguish user-initiated share from automated delivery; delivery mode/provider requires confirmation. |
| 27 | Cash and UPI. |
| 28 | Full final payment only, no installment/credit-sale workflow. |
| 29 | Advances accepted, applied once to remaining full settlement. |
| 30 | Refunds: ask accountant. |
| 31 | Expense tracking not yet in business process; preserve simple manual paid expense entry, flag incomplete coverage. |
| 32 | No unpaid expense or supplier due-date tracking. |
| 33 | No access to bank details/accounts; internal Cash and UPI clearing categories only. |
| 34 | No supplier invoice/expense attachments. |
| 35 | Simple sales/expense summary interface; existing double-entry ledger supports requested reports internally. |
| 36 | P&L, balance sheet, cash flow, trial balance, ledger. |
| 37 | Purchase/sales registers, stock valuation, product profit, customer/supplier dues. |
| 38 | Input/output GST only; no invented ITC or statutory payable. |
| 39 | Weekly, monthly, financial year (preserve existing custom filter). |
| 40 | Excel and PDF. |
| 41 | Accounts, cost and profit: Admin only. |
| 42 | Closed financial period locking not sure. |
| 43 | Opening balances not sure. |
| 44 | All customers; access via verified active unique customer profile. Do not invent open self-registration or link arbitrary phone records. |
| 45 | OTP only via WhatsApp or SMS. No password fallback for customer portal. |
| 46 | My bicycles, active services, service history, invoices, payments. |
| 47 | Current service status only. |
| 48 | Download own invoices. |
| 49 | Book appointments. |
| 50 | No online payment. |
| 51 | Read-only profile. |
| 52 | Service reminders, status notifications, feedback. |
| 53 | Launch priorities not separately answered; five-phase scope includes inventory, invoice, accounts and portal. |
| 54 | No separate client answer; deviations/deferrals require explicit documentation. |
| 55 | Existing source records/samples not supplied in answers; do not fabricate. |
| 56 | Launch/report approver not confirmed; accountant/client gates remain. |
| 57 | No separate answer; examine approved prior role/ticket requirements below. |
| 58 | Launch date/approver unconfirmed; no production authorization. |

Additional previously recorded requirements: introduce Manager role; Manager may add parts/services but cannot edit after creation; important Manager actions notify Admin by email; only Admin/Manager can discount, Technician cannot; invoice generation by authorized staff with actor audit, technician may proceed when Admin/Manager unavailable; completed ticket remains locked; mandatory parts inspection/checklist before completion; explicit parts/cost lines and dynamic rider fitting data were discussed. Verify which of these appear in approved specs and actual existing software. Do not treat every historical discussion as a current approved change; classify conflicts and missing acceptance criteria. Capture these as additional individually numbered traceability rows (R01 onward). No new ticket UDF, inspection or catalogue redesign merely because an older proposal exists; fix confirmed regressions within scope and document genuinely unimplemented approved requirements.

## 4. Stage C — Manager and technician invoice/discount policy

### Inspect and reconcile
- Inspect role definitions, claims, CurrentUserService, user/employee management, role assignment protection, bootstrap paths, FastEndpoints policies, ticket detail authorization, invoice/advance/payment/PDF endpoints, catalogue endpoints, Misc lookups, Angular role guards/navigation, all DTOs and audit behavior. Current reports show Admin-only invoices/accounts/ticket detail; this conflicts with earlier staff-invoice/Manager-discount requirements.
- Produce a proposed operation-by-role matrix with separate columns for Admin, Manager, Employee, Technician, Customer and anonymous: create draft, view scoped billing, edit draft pricing, apply/remove item or invoice discount, issue invoice, record advance, final settlement, PDF/receipt, correction/refund, catalogue create/edit/deactivate, costs, finance reports/exports, ticket detail. Include applicable service center and assigned-ticket scope, before/after rules and source of authority.
- Do not infer that technician invoice permission grants full ticket-detail access, global billing access, discount approval, payments, refund, purchase cost or accounting privileges. Keep Admin-only ticket detail contract unchanged unless explicitly approved; use a minimal scoped billing projection if authorized.
- Verify previously approved Manager role and discount requirements in current repository specs. If conflicting or underspecified, preserve restrictive permissions and request explicit clarification of exact operations, eligible staff/scope, discount policy, actor attribution and meaning of Admin/Manager unavailability. Continue other stages. Do not implement a presence detector or unrestricted bypass based on absence. If approved spec clearly authorizes a narrow action, implement only that action. Do not assume Employee permission from Technician permission.

### Implement authorized gap fixes only
- If Manager is approved, reuse role infrastructure and existing single-role UI; secure assignment to approved authorized actor, token issuance/revocation, prevent self-promotion. Manager catalogue add-only if confirmed; update/delete forbidden via direct API and UI; audit and notify Admin using existing notification infrastructure with no external sends in this phase. No invented recipient.
- Discount authority enforced server-side on every invoice mutation and issuance, not just hidden frontend field. Calculate explicit discounts and price edits independently. Prevent Technician bypass via changed unit price, item substitution, inherited discounts or alternate endpoints; approved discounted drafts may be issued only according to confirmed policy and immutable approval snapshot. Do not invent discount caps/approval rules. Record authorized actor, source ticket/center, change and timestamps; no confidential costs in staff billing DTOs.
- Use existing invoice services and ensure one issuance, single stock consumption, immutable financial snapshots, exact journals and audit attribution. Never unlock a completed ticket or make a second issuance path. Existing Admin behavior remains compatible. Preserve financial and payment permission boundaries until confirmed.
- Test authorized operations, forbidden attempts (direct API and UI), price manipulation, forged roles, alternate endpoints, center/assignment isolation, protected role assignment, token revocation, duplicate issuance, audit actor accuracy and regression. Unauthorized finance and cost access must stay denied for Manager/Technician/Employee/Customer. No role expansion based solely on this prompt if approval is ambiguous.

## 5. Stage D — OTP provider integration readiness and notification/reminder closure

### OTP
- Inspect CustomerOtpService, JwtService, TokenUserValidationService, Program.cs, CustomerOtpChallenges, ICustomerOtpSender and DisabledCustomerOtpSender, actual provider adapters/options and test fake. Verify current fail-closed 503 behavior, config validation and error mapping. Identify whether real carrier integration is absent, merely unconfigured or incomplete. Do not confuse OTP HMAC secret with gateway credentials.
- Keep phone OTP only. Preserve normalized unique active customer binding, five-minute expiry, 60-second cooldown, five attempts, reported 5/15m rate limits, single-use atomic verification, superseding challenges, HMAC protection, customer audience/scope, bounded session expiry and TokenVersion revocation. Verify these actual defaults; do not silently change them. Protect rate limiting under concurrent requests and trusted proxy rules. Compare known/unknown/inactive/ambiguous-phone responses and reasonable timing, including disabled provider, to prevent account enumeration; keep generic identity-neutral outcomes.
- No provider chosen in client answers. Implement/repair provider-neutral sender contracts, validated runtime options, explicit disabled mode and deterministic isolated test adapter if missing. Do not choose or install an arbitrary paid provider, invent credentials/templates, make external calls, or enable fake provider in any non-test environment. If provider already approved/configured in existing spec, implement or verify its adapter against local mock HTTP and contract tests only; validate timeouts, failure status, retry safety and secret handling. Do not read production credentials. Document required provider selection, sandbox approval, template/sender registration and configuration names with placeholder values only; actual delivery stays BLOCKED/NOT RUN.
- Confirm test-only OTP access uses an isolated test sink and cannot be enabled by public headers, client configuration, URL parameters or production environment toggles. No OTP returned by public API or logged. Ensure provider failures cannot leave an exploitable verified challenge. Test replay/concurrent verify, resend, expired attempts, invalid codes, duplicate phone, provider disabled/failure and logout.

### Notifications and reminders (Q26/Q52)
- Inspect actual NotificationLogs, NextServiceDueDate, NotificationOptIn, appointment/status history triggers, scheduler/hosted service/outbox, customer notifications API/UI, existing email and WhatsApp sharing. Determine whether reminders/status notifications are generated automatically or merely represented by fields and stubs.
- Close confirmed local functionality gaps using existing infrastructure: enqueue status-change notification on committed actual state transition; generate service reminder only for an actual authorized due date, no fabricated interval or frequency; verify recipient ownership, deduplicate by customer/source/event, maintain retry state and bounded attempts, preserve existing transactions. If no approved due-date management workflow exists, document policy/entry gap rather than arbitrarily scheduling services. Distinguish in-portal notification generation from external delivery; use synthetic time and fake sender for tests. Do not repeatedly enqueue same due event on restarts or across workers.
- Review NotificationOptIn default TRUE. It is not evidence of external communication consent. No automatic outreach without documented valid consent, channel preference and approved template/provider. Do not silently backfill consent, subscribe old users or mark provider delivery successful. Implement safe no-send gating and document any required consent policy/migration for confirmation. Preserve transactional OTP handling separately from optional reminders/marketing.
- If invoice WhatsApp workflow is user-initiated share/download, verify actual usability and safe attachment handling; don't claim automatic delivery or generate public invoice URLs. If client wants automatic delivery, gate on approved provider/consent. Existing terms/warranty or contact settings must be configured, not invented.
- Tests: duplicate status event, rollback before notification, concurrent scheduler, due/no due dates, disabled/unconsented recipient, failed dispatch and retry, customer ownership, correct visible status, feedback from owned completed ticket only, no real provider calls. Document what remains provider/policy blocked.

## 6. Stage E — Financial report UI coverage and opening balance assessment

### Complete approved report UI
Inspect actual AccountsReportingService, AccountsCoreEndpoints, AccountsRegisterEndpoints, AccountsExpenseEndpoints, AccountsExportEndpoint, accounts.service.ts, accounts-dashboard.component.ts, routes and cache. Phase 13 report shows six tabs but 18 endpoints; verify actual access to every approved report, not just endpoint availability. Implement missing lightweight report views using existing Angular/PrimeNG UI and backend APIs, pagination, shared date/center filters, consistent loading/empty/error states, drill-down to permitted source records and export actions.

| Required view | Verification |
|---|---|
| Dashboard sales/expense summary | One consolidated request, actual records and completeness warnings. |
| General ledger | Account filter, opening/period/running/closing recorded balances, source references. |
| Trial balance | Actual line/header reconciliation, equality and discrepancy display. |
| P&L | Revenue excluding tax, COGS, expenses, gross/net recorded profit; null/blocked for unknown costs. |
| Balance sheet | Correct as-of cut-off and recorded-only caveat. |
| Cash flow | Cash/UPI recorded movement only; no bank balance claims. |
| Purchase/sales registers | Posted purchases and issued invoices, tax/amount/status, no drafts. |
| Stock valuation | Known subtotal and unknown rows; history only if supported by movements. |
| Product profitability | Historical cost snapshots and discount allocation, unknown cost blocks affected margin. |
| Customer/supplier dues | Actual outstanding balance/advance, supplier full-pay means usually zero; no new credit process. |
| GST | Input/output tracked tax, eligible/ineligible/unknown separately if supported; no GSTIN collection or statutory claims. |
| Expenses | Existing basic manual Cash/UPI paid expense form/history; not payroll or unpaid expenses. |

Check each view via real browser, including date/center filter and XLSX/PDF download, compare actual report data to independent fixture expectations. Verify downloads are genuine and readable (XLSX cell values/headers, PDF rendered content, not just magic bytes); exports obey same date range, scope and authorization and do not silently truncate. Preserve server authoritative arithmetic, decimal precision and audit immutability. Avoid eager multi-GET fan-out; use on-demand report selection and identity/center/filter-scoped session cache, invalidate on relevant mutations and logout. Admin-only endpoints, routes, reports and exports, including hidden data and direct calls.

### Opening balances (assessment, no fabricated values)
- Inspect ServiceCenterInventory.AverageUnitCost, TotalInventoryValue, ValuationStatus, InventoryTransactions, Accounts, journal lines, Opening Balance Equity, existing imports/settings and report completeness flags. Identify exact affected products and categories on synthetic fixtures (legacy nonzero stock with Unknown cost, historical invoices with unknown COGS, missing commencement/opening amounts). Determine whether any actual safe opening-stock/balance entry workflow exists; report it separately from ledger account existence.
- Client requested low-stock alerts only, answered opening balances and period locking NOT SURE. Do not introduce an unrestricted opening-balance editor, change legacy valuations, post fake opening equity, assume zero opening cash/stock, invent historical expenses or enable period closure. Do not use a plug to make a balance sheet look balanced.
- Produce a practical accountant/admin data checklist: cut-off date/FY, per-center product quantities, supported unit acquisition costs and evidence, eligible/nonrecoverable tax treatment, Cash/UPI clearing, receivable/payable/advances, assets/liabilities/equity and reconciliation sign-off. No bank credentials or GSTIN form. Specify controlled one-time future import/posting design only if needed: validation/balanced journals, audit, unique source, immutable snapshot, approval, no rewriting posted history, discrepancy handling. Never execute it without policy and data approval.
- Correct only confirmed completeness/display defects: unknown cost and missing historical expense/opening coverage must propagate to report status. Authoritative profit/stock/balance must not be presented as complete; recorded-only components clearly labeled, unavailable rather than zero. A balanced test ledger is not proof of complete real-world accounts. Historical unknowns cannot be cured by a new purchase alone.

### Financial verification fixture
Reproduce purchase 10 @ 150 = 1,500 known inventory; advance 200 UPI; issue service 500 + 90 tax plus parts 500 + 60 tax = 1,150; COGS 300, 8 remaining at 1,200 value; final Cash settlement 950; expense 100 Cash. Expected revenue 1,000, gross profit 700, recorded net profit 600, output tracked tax 150, combined recorded Cash/UPI movement -450, receivable/advance liability zero. Explicitly document fixture tax assumptions. Verify balanced journal lines, stock and transaction invariants; unknown-cost variant blocks authoritative profit; correct duplicates, rounding and fault rollback. No extra journal revenue when payment/advance allocation occurs. Confirm historical report boundaries and IST week/month/FY date filters.

## 7. Stage F — Authenticated customer portal and complete business browser tests

Phase 15 verified route rendering, accounts tabs/export, supplier dialog, Technician cost redaction, unauthenticated portal redirect and disabled OTP messaging; it did not demonstrate successful authenticated portal browser use or all end-to-end UI transactions. Install or reuse compatible pinned Playwright/Chromium in an isolated temporary location as permitted (do not upgrade unrelated dependencies). Start actual built SPA + .NET API + disposable PG16 on unused loopback ports; verify config.json targets isolated API. No real gateway or customer data. Use test-only sender in a verified Testing host, capture code through secure in-process/test-only sink, not public API, and drive actual OTP form.

- Two synthetic customers with unrelated bicycles, tickets, issued/draft invoices, advances/payments, appointments and notifications. Login successfully with OTP through UI; dashboard, own bicycles/details, active current status only, completed history, own invoice PDF, payment history, booking, feedback, notifications, read-only profile, logout/re-login. Verify staff-side booking visibility/slot conflicts; valid dates and owned bicycle. Ensure no online payment or editable profile.
- Switch identities and attempt foreign object IDs on every customer route/API including PDF, payments, appointments, feedback, notifications and bicycles/tickets. Verify ownership in backend query, draft hiding, 404/denial, revoked token, cache clearing, staff/customer isolation and no costs/journals/internal notes in network/DOM/downloads. Test browser Back/refresh/direct URLs after logout. Test provider disabled in a separate isolated config; no simulated success.
- Execute actual Admin purchase to stock → workshop ticket → invoice draft/issue → advance and full settlement → rendered A4/thermal receipts → expense → accounts reports/exports; test low-stock and negative-stock rejection, duplicate click/retry, historical price snapshot, no duplicate deduction. Verify correct numbers and database state. Preserve fixture independence between repeated runs. Verify before-completion issue cannot silently omit later changes; block incompatible edits per approved semantics without reopening locked tickets.
- Exercise confirmed Manager/Technician permission matrix in UI and API, or report blocked if client approval missing. Test all finance reports and required filters/export views. Check actual invoice logo/contact, long line descriptions, tax breakdown, terms/warranty, print and WhatsApp share controls; no fabricated text or automatic external messaging.
- Run desktop 1440×900, tablet 768×1024, mobile 390×844 and narrow 320×568 viewport checks; capture screenshot evidence for core workflows, verify dialogs/select scrolling, navigation/accessibility, no unintended clipping/overflow, runtime console/NG0100, unexpected HTTP failures. Measure requests and cold/warm timings (dashboard, accounts, portal, billing, inventory) with method/environment documented; Phase 15 1636ms cold/944ms warm, 6/2 API calls are reference observations, not mandatory targets. Use sanitized HAR or equivalent; no credentials, OTPs or personal data in artifacts.
- Retain sanitized test scripts, summarized logs/screenshots and reproduction evidence in existing docs/test artifact location as appropriate before cleanup; do not delete all evidence. If browser cannot run, mark NOT RUN/NO-GO for this gate. Backend integration tests and mock UI alone are not browser proof.

## 8. Stage G — Regression, migration and safety certification

Run actual repository commands after the last edit: dotnet build, full dotnet test on solution, Angular npx tsc --noEmit, npm test -- --watch=false, npm run build. Report command, exit status, duration, counts and warnings, including skipped/failing tests. Repeat vulnerable/integrity tests with separate sessions: duplicate posting, concurrency stock, invoice sequence, advance allocation, payment, journal fault rollbacks and appointment collisions; no weakened assertions or skipped defects. Test optional SQL NULL filter regressions. Regress phases 00–10 customer/bicycle/technician/admin dashboard/catalogue/auth/ticket workflows and completed-ticket locking. Verify existing endpoints contract compatible and new roles, if approved, cannot escalate.

If additional migration is required, use next actual sequence and additive forward/rollback scripts: verify checksums, disposable apply → rollback → reapply with fixture data, all foreign keys/indexes/triggers/scoped uniqueness, accounting constraints, schema versions and data preservation. Update the non-executed Phase 15 production runbook for any new dependency or migration order; document backup/restore, rollback limitations and forward fixes. No production actions. Clean up only owned temporary servers, test databases and browser dependency artifacts after saving sanitized evidence.

## 9. Stage H — Required deliverables and verdicts

Produce these within existing docs/implementation-prompts location (use verified actual path, no duplicate directories):
1. Questionnaire traceability matrix (all 58 rows + prior requirements), before/after statuses with exact code/evidence.
2. Phase 16 implementation and verification report with repository status, actual files/changes, migrations/checksums, endpoint/permission table, provider and reminder readiness, report UI coverage, opening-balance assessment, automated and browser test outcomes, reconciliation, performance observations, screenshots/evidence paths, known issues and owners.
3. Policy decision register: specific unanswered/conflicting requirement, proposed options and impact, client/accountant/owner responsible; approval required before implementation or release. Include GST/ITC, invoice numbering, correction/refunds, period locking, opening balances, Manager/Technician scope, provider/consent/reminder timing and terms/warranty configuration as applicable.
4. Updated non-executed release runbook if needed, no production migration execution.

| Gate | Required evidence |
|---|---|
| Questionnaire traceability | 58/58 individually accounted for; no hidden partial requirements. |
| Scoped implementation | Confirmed defects fixed; no unauthorized scope expansion. |
| Invoice/Manager/Technician policy | Approved matrix + tested implementation, or POLICY BLOCKED with restrictive existing behavior. |
| OTP local security | Actual secure test auth with isolated fake + fail-closed disabled mode. |
| External OTP delivery | Separate PROVIDER BLOCKED/NOT RUN until configured and approved; never PASS from mock. |
| Notifications/reminders | Actual local generation/deduplication plus delivery/consent gates separated. |
| Report frontend | All approved views/filter/export workflows verified. |
| Opening balances | Assessment complete; actual balances/authority remain gated if unknown. |
| Customer browser | Successful authenticated browser and ownership checks, multi-viewport evidence. |
| Full business browser/regression | Live UI workflows, all builds/suites after edits, financial invariants. |
| Migration rehearsal | Verified applicable checksums and safe disposable rehearsal. |
| Roadmap | Existing roadmap updated, path and readback verified. |
| Production | NOT EXECUTED; release HOLD until explicit approvals and all critical gates. |

For each gate report PASS, FAIL, NOT RUN, CONDITIONAL, POLICY BLOCKED or PROVIDER BLOCKED as appropriate. Distinguish local code readiness from completed client requirements, browser readiness, financial completeness, provider readiness, migration readiness and production go-live. Never collapse into one optimistic verdict. Give exact evidence and blocking reason. Require Phase 17 only for remaining scoped work/verification or separately authorized production rollout; describe prerequisites, do not generate or execute it automatically. If critical work remains, report NO-GO for affected release scope.

## 10. Mandatory master roadmap maintenance

Before work read the existing IMPLEMENTATION-ROADMAP.md and approved specification. Append a dated Phase 16 execution log preserving baseline and all prior entries. Include scope, actual changes and file paths in both repos, decisions and authority, traceability status counts, migration/checksum evidence, tests/commands/results, browser artifacts, accounting reconciliation, unresolved policy/provider gates, deviations, local and release verdicts, and precise next action. Verify path and appended content by readback/diff. If writes are prohibited, provide proposed entry instead. Do not rewrite history or mark planned work as completed. End with explicit confirmation of no production/Neon access, no commits, no pushes, no deployment and no real messages, or accurately disclose any deviation.
