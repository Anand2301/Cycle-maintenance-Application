# Phase 17 — Final policy implementation, integration and release readiness

**Project:** Freewheel Factory — Cycle Maintenance Application  
**Stack:** Angular / PrimeNG, .NET 10 / FastEndpoints / Dapper, PostgreSQL 16  
**Date:** 19 December 2026  
**Execution:** Existing Antigravity workspace; final consolidated local implementation phase following Phase 16.  
**Production authorization:** NONE. Production migration and deployment are separate future operations requiring explicit approval.

## 1. Mission and mandatory boundaries

Act as an implementation agent, not merely a planner. Reproduce Phase 16, implement the confirmed Phase 17 operational authorization and customer communication policies, close remaining demonstrated verification gaps and certify the resulting local application. Use the current source, actual schema, approved specifications and test evidence as authoritative technical context. Do not declare a feature working based on its name, a stub, a rendered route or a passing unrelated test.

- Never access production or Neon, even read-only. Never use production connection strings, customer data, tokens, secrets, live messaging/email gateways, or real recipient numbers. Never execute production migrations or deployment scripts. Prohibit real SMS, WhatsApp and email delivery.
- Use only disposable loopback PostgreSQL 16 with synthetic data, isolated Testing configuration, guarded local provider fakes and isolated SPA/API ports. Verify actual effective environment, host, DB name and connection target before database access, migration, test and server startup. Fail closed if remote or production configuration is detected. No fallback to remote hosts.
- Continue in existing frontend/backend repositories. No new workspace, commits (including local commits), pushes, deployment, branch switching, reset, clean, stash or discard. Preserve all pre-existing uncommitted work. Inspect diffs and isolate your changes.
- Preserve existing API contracts and response envelopes, staff authentication, service-center scoping, completed ticket locking, soft-deactivation, accounting and stock invariants, historical snapshots and immutable posted records. Only explicitly approved authorization additions are allowed. Keep unrelated dependencies and refactoring outside scope.
- Use actual repository conventions; names and routes below are verification targets, not permission to duplicate equivalents. Prefer shared services and minimal additive changes.
- Do not invent business rules, financial policies, provider selection, tax registration, legal claims, discount caps, invoice numbering, payment authority or reminder consent. When approval for a privileged operation is missing, preserve existing restrictive authorization and record the exact decision needed. Do independent confirmed work without waiting for unrelated approval.
- No opening balance entry, correction/credit-note/refund features or financial-period locking implementation in this phase. No bank credentials, actual bank access, online customer payments, standalone spare-parts sales, general installment/credit sales, supplier credit or mandatory GSTIN input.
- Run full automated and live browser verification after last edit. Retain sanitized evidence, not secrets, OTPs or PII. Report what is actually implemented, what is tested, and what is blocked separately. Do not waive a critical gate due to time.

## 2. Authoritative Phase 17 decision register

The latest user decisions take precedence over conflicting older proposals, but do not imply unmentioned privileged access.

| ID | Confirmed decision | Implementation requirement |
|---|---|---|
| P17-01 | Admin, Manager and Technician can generate workshop invoices | Shared scoped invoice creation and issuance; audit actual actor; no duplicate posting. |
| P17-02 | Admin and Manager only can provide discounts | Explicit server-side authorization and prevention of indirect discount manipulation; Technician cannot alter discounts. |
| P17-03 | Manager manages workshop operations except Accounts | Enable ordinary workshop management, respecting service-center scope and independent sensitive-operation authorization. |
| P17-04 | OTP via both WhatsApp and SMS | Both channels supported; customer chooses one per request. Provider selection/credentials still pending unless verified in approved spec. |
| P17-05 | Service reminder three days before due date | Automatic in-portal generation on authorized due date minus three calendar days in Asia/Kolkata; no duplicate events; external dispatch separately gated. |
| P17-06 | Opening stock and financial balances: decide later | No new entry/import workflow; preserve Unknown valuation and recorded-only reporting. |
| P17-07 | Invoice corrections and refunds: decide later | No new workflow or privilege. Preserve immutability and current approved behavior; flag unresolved correction/refund use cases. |
| P17-08 | Financial period locking: not required initially | No new closing/locking feature; preserve posted financial immutability and existing legitimate settings. |

Technical defaults proposed in the preceding scope: customer selects one OTP channel per request (not automatic double delivery); Manager catalogue ability remains add-only, no update/deactivation after creation, unless explicit later authorization in approved specifications overrides this; Manager/Technician invoice access is narrowly scoped, and invoice generation does not grant payment collection, reversal, refund, user administration, purchase costs or accounting access. Record these interpretations, do not represent them as new client approvals. If conflicts cannot be resolved from source/specification, keep sensitive operations restricted and report the precise approval needed.

## 3. Stage A — Baseline reproduction and repository audit

### Preflight

1. Locate actual repositories, inspect branches/HEAD and git status/diff without altering history. Last reported locations and references (verify, do not force):
   - Backend: /Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application, branch feature/phase-03-canonical-backend, HEAD e41af8d59d395ce7bde5a32b5d6eeccd596bb997.
   - Frontend: /Users/shyamsv/Desktop/cycle, branch resetpassword, HEAD be1ea4258d747d281da868eb39685208ed4b7ced.
2. Read the actual existing IMPLEMENTATION-ROADMAP.md, approved client requirements, Phase 11–16 prompts and reports, 16-client-requirements-traceability.md, 16-phase16-policy-decision-and-role-matrix.md, and 15-production-migration-and-release-runbook.md. Resolve whether paths are docs/implementation-prompts/ or implementation-prompts/; do not create duplicate roadmap or overwrite prior execution records.
3. Inspect actual Roles/Users/customer identity/employee profile tables, role seeds and constraints; CurrentUserService, JwtService, TokenUserValidationService, auth policies/interceptors, service-center relationships, staff/customer DTOs and caches. Inspect inventory, product, service, tickets, invoice, advance, payment, journal, accounts, notification, appointment and OTP schema/API/UI.
4. Reproduce Phase 16 baseline on disposable PostgreSQL 16 using local schema and migrations; seed required legitimate fixture roles and service centers (including Employee, Customer, TEST_SECONDARY where required by tests) as synthetic test data, not production seed changes. Verify repeated test execution is deterministic; avoid fixed appointment date collisions.
5. Reproduce full backend build/xUnit, frontend typecheck/Vitest/build. Report actual results. Do not force matching counts, hide discrepancies or proceed past a critical failing baseline without diagnosis.

### Expected baseline (reported, not assumed)

| Item | Phase 16 report |
|---|---|
| Base tables | 57 |
| Protected system accounts | 18 |
| SchemaVersions rows | 9 |
| Backend xUnit | 129/129 passed |
| Frontend Vitest | 110/110 passed, 20 files |
| Frontend typecheck and build | Passed |
| Phase 16 DDL | None |
| Accounts tabs | 12 |
| Browser viewports | 1440x900, 768x1024, 390x844, 320x568 |
| Actual external delivery | Blocked, DisabledCustomerOtpSender |
| Portal auth browser test limitation | Injected isolated test-signed JWT, not complete OTP UI login |

Verify Phase 15 optional nullable-filter PostgreSQL 42P08 fixes in GetPurchasesEndpoint.cs and GetInvoicesEndpoint.cs, Phase 16 public.Statuses reference and DateOnly mapping fixes, OTP failed-send invalidation and notification deduplication, and all six added report tabs. Preserve existing test coverage.

### Verified prior migration checksums

Check actual file bytes SHA-256 before use.

| Forward migration | Expected SHA-256 |
|---|---|
| 20261218_01_R631_PurchasesSuppliersAndAccounting.sql | e9cc93fda9828339d12ce8b03da2a363144316e1baab219874b511d7d05a833a |
| 20261218_02_R631_WorkshopBillingInvoicesAndAdvances.sql | c109d396291acc87c5fc14a08a9c7d597c802e9e6f0a32f4206fb081a13dd7af |
| 20261218_03_R631_AccountsExpensesAndReporting.sql | f60cd5fe51ae68e0b3b063d0565e2ba831b723168b1bbeff2a49ef278c60930c |
| 20261218_04_R631_CustomerPortalAndOtp.sql | 80dc4bed772e7de0937bcd8e2214fd8d4bb8d6b3a8ff199d2c98220418997efd |

Rehearse the four files and reverse rollback/reapply on disposable fixtures: 46 -> 53 -> 54 -> 56 -> 57 -> 56 -> 54 -> 53 -> 46 -> 57. Never edit previous approved migration bytes to make tests pass. If Phase 17 needs DDL or reference data migration (e.g., Manager role seed, invoice discount approval or notification idempotency), use verified next sequence, additive forward/rollback scripts with checksums and schema version tracking. Do not put role seeds exclusively into test setup if an actual release migration requires them. Avoid unnecessary migrations. Document rollback limitations for posted financial data; never represent a destructive rollback as production-safe.

## 4. Stage B — Manager role and workshop operation authorization

### Authorization matrix (minimum approved behavior and boundaries)

Use explicit capabilities/policies and resource-level guards, not wide global IsAdmin replacements. Preserve Employee rights exactly unless already approved; no new Employee invoice issuance rights are implied. The following matrix is target scope, subject to verified existing operational center/assignment constraints; unchanged means existing independently authorized access only.

| Action | Admin | Manager | Technician | Employee | Customer |
|---|---|---|---|---|---|
| Workshop overview and operational dashboard | Yes | Yes, scoped | Existing scoped | Unchanged | No |
| Ordinary customer/bicycle management | Existing | Yes, scoped, existing validation/soft lifecycle rules | Unchanged | Unchanged | Own read-only |
| Ticket intake, assignment, progress, inspection, completion | Existing | Ordinary workshop management, scoped | Existing assigned scope | Unchanged | Own current status/history |
| Appointment operations | Existing | Yes, scoped | Unchanged | Unchanged | Own booking/read |
| Technician/workload directory | Existing | Operational view/assignment only | Unchanged | Unchanged | No |
| Catalogue services/parts creation | Existing | Add-only per documented earlier restriction, no confidential cost disclosure | Unchanged | Unchanged | No |
| Catalogue editing/deactivation | Existing | Denied unless separately expressly approved | Unchanged | Unchanged | No |
| Inventory quantity, operational stock alerts | Existing | Scoped, redacted | Existing scoped/redacted | Unchanged/redacted | No |
| Supplier/purchase/cost valuation and financial posting tools | Existing | No new access | No | No | No |
| Generate workshop invoice/draft & issue | Yes | Yes, scoped | Yes, assigned/scoped | No new access | No |
| Discounts | Yes | Yes, scoped | No | No new access | No |
| Invoice preview/list/detail and PDF/receipt | Existing | Scoped billing projection | Assigned/scoped billing projection | Unchanged | Own issued invoice only |
| Advance/payment collection or settlement | Existing | Preserve independent existing authorization unless further explicit approval | Same | Unchanged | Own recorded payments only |
| Refund/correction/void of issued invoice | Existing approved behavior only | No new authority | No new authority | No new authority | No |
| Accounts and report exports, COGS, profit, purchase prices/journals | Admin only | Deny | Deny | Deny | Deny |
| Create/change roles, privileges, employees' authentication or system settings/secrets | Existing privileged access only | No new authority | No | No new authority | No |

Anonymous never receives protected data. Manager's operational scope is not equivalent to global Admin. Do not expose financial cost input/output via catalogue creation when prior add-only policy conflicts with mandatory purchase cost fields: reuse an approved safe create path with redacted read responses, or preserve blocked cost-sensitive part creation and explicitly request clarification. Do not invent default costs. Do not infer full customer database export or access to unrelated service centers.

### Backend and frontend work

- Introduce/complete Manager role through existing role seed/migration and authorization mechanisms; use stable role identity and existing single-role assignment conventions, no duplicate/case-different role records. Preserve existing users and role semantics.
- Inspect all token issuance/refresh/revocation code, TokenVersion and current role checks. Prevent stale permissions after downgrade/deactivation, forged role claims, user-supplied actor/center IDs, self-promotion, unauthorized role assignment, bootstrap bypass and multi-role privilege escalation. Do not change existing customer audience. Staff who may have multiple centers must obey the actual authorized scope. If relation missing, deny rather than assume all centers.
- Implement Manager ordinary workshop operations via reusable policy/capability checks. Update corresponding DTO projections, validators and resource filtering. Do not change blanket Admin-only ticket detail endpoint contract unless specifically approved; provide a minimal billing-specific scoped projection if needed. Separate management access to ordinary ticket operations from confidential administrative details. Do not leak internal data across other endpoints, query filters, error details or caching.
- Update Angular single-role selection where authorized, session claims/guards/navigation, role-aware layouts and scoped actions. Manager should be able to manage approved workflow without Accounts links. Technician receives limited billing navigation/action, independent of Admin-only billing entrypoints; reuse existing component where safe but avoid loading admin-only costs/registers. Backend authorization remains mandatory if UI hidden controls are bypassed.
- Log actual Manager and staff actor via authenticated principal, resource, center, action and timestamp using existing audit framework. Preserve prior requirement for important Manager actions to notify Admin by email where documented; verify existing trigger/notification policy, use local queued/test notification only, no external email or invented recipient.
- Test all roles (Admin, Manager, Technician, Employee, Customer, anonymous), permitted and forbidden endpoints, alternate methods/direct calls, cross-center and unassigned ticket access, role assignment, deactivation/revocation, sensitive DTO redaction and identity/filter-scoped cache invalidation. No regression of Admin behavior or existing staff contracts.

## 5. Stage C — Shared workshop invoice generation and discount protection

### Required workflow

Admin, Manager and Technician can generate and issue **workshop** invoices through one authoritative billing engine. Technician may proceed without waiting for Admin/Manager; do not require a fabricated availability detector or infer broader authority. Registered customer and bicycle/ticket linkage, valid service center, actual scope/assignment and authenticated actor must be validated. Do not alter completed ticket records to bill them.

1. Inspect current Create/Update/IssueInvoice, GetInvoices/GetInvoice, TicketAdvances, PayInvoice, PDF/receipt, JournalPostingService/BillingJournalService, InventoryValuationService, snapshot and sequence constraints. Verify actual routes, transactional behavior and every path that can mutate billing state.
2. Add explicit invoice generation/read policies independent of payment/advance/correction/role/accounting policies, and a minimal scoped resource authorization layer. Scope Manager to authorized workshop/center; Technician to legitimately assigned/authorized tickets and their invoices. Never allow arbitrary invoice/ticket IDs or other center data. Keep Admin API payloads compatible; redact non-Admin cost, valuation and journal fields with safe projections (including lists, details, downloads, error responses).
3. Reuse current issue transaction, authoritative decimal arithmetic and idempotency. Verify one active invoice per ticket, official internal sequence concurrency, immutable issued snapshots, source-event uniqueness and one stock deduction/COGS posting. Invoice preparation before service completion must not silently drop later work; preserve safe final charge reconciliation and block inconsistent changes. No reopen of completed tickets.
4. Enforce explicit discount authority **server-side** on draft creation/update and issue, all item/header discounts and equivalent price changes. Admin and Manager may explicitly enter approved discounts within existing validation. Technician must not create/modify/remove a discount through forged payloads, manual price override, negative lines, deleting/adding substitutes, hidden input, untrusted totals, quantity manipulation or alternate endpoint. Resolve authorised customer charge from validated service/part snapshots and legitimate ticket quantities, not arbitrary client value. If legacy editable-price endpoint could bypass this, constrain Technician to authorized snapshot or request authorized re-pricing; do not restrict legitimate Admin/Manager pricing beyond existing policy.
5. Technician may issue an already authorized discounted draft only if its approved line/quantity/price/tax/discount snapshot is unchanged and authorization is retrievable and verified. If existing records cannot establish valid approval, fail closed for the discounted issue and require Admin/Manager review; allow ordinary valid undiscounted invoice generation. Use existing audit/snapshot data if sufficient; add minimal audited approval provenance only if necessary and document it. No invented discount caps or additional approval hierarchy. Preserve historical actor of discount separately from issuance actor.
6. No change to full-payment-with-advance rules, Cash/UPI only, overpayment rejection, no credit/installment workflow. Generation permission does **not** grant advance entry, payment recording, settlement, refund, cancellation of posted financial records or credit-note posting. Keep these separately authorized at current restrictive policy until explicit authority is verified. Draft editing/cancellation preserves existing safe rules; no new refund/credit-note workflow. Do not invent customer receipt or refund policy.
7. Generate/print/download A4 and thermal receipts for authorized scope; retain configured logo/contact, customer/bicycle, itemization, taxes, discounts, advances, paid/balance, terms/warranty. Tax percentage tracking only; no statutory GSTIN or compliance claim. Verify existing user-initiated WhatsApp share/download action without external delivery or publicly accessible invoice links. Long names/items/page breaks must render correctly. Do not silently expose internal note/cost fields.
8. Angular actions reflect explicit capabilities and authorized invoice context; show clear no-discount state, server validation errors, loading/empty state, prevent duplicate submits, invalidate authorized source caches. Manager and Technician must be able to reach allowed generation directly from permitted ticket workflow, without unlocking Admin-only financial dashboard or exposing admin DTOs.

### Required tests

- Positive Admin/Manager/Technician draft and issue in valid scoped ticket; unauthorized Employee/customer/anonymous denied; foreign/unassigned ticket, invoice and PDF blocked. Verify scope on list filters and detail/direct URL.
- Admin/Manager discount positive and audited; Technician explicit discount, modified unit price, negative adjustment, payload tampering, untrusted total, modified approved snapshot and alternate-route attempts denied or safely rejected. Legitimate unchanged approved discounted draft tested; unauthorized discounted legacy data cannot silently issue.
- Payment and privileged-action denial for roles without independent authority; no accidental exposure of finance reports, exports, supplier/purchase details or sensitive costs.
- Concurrent duplicate issue/number generation, failure rollback, same stock movement reused, correct COGS known/unknown, advance application and final settlement with existing authorized actor. Persisted actor audit actual, not hardcoded Admin. Test existing issued invoice immutability and completed-ticket lock.

## 6. Stage D — Dual-channel OTP and provider readiness

### Functional contract

Customer login remains passwordless phone OTP. Both SMS and WhatsApp are supported, selected individually by the customer for each request. Do not send to both automatically; on channel change preserve shared limits and supersede previous challenge only according to secure resend flow. Preserve compatibility with existing request shape (reported phone field) and legacy clients: optional channel only if safe and supported existing default is explicitly documented; missing/unsupported channel must be validated without leaking account existence. Do not silently deliver through an unauthorized fallback channel.

### Implementation

- Inspect CustomerOtpService, ICustomerOtpSender/DisabledCustomerOtpSender, CustomerOtpChallenges, ClientAuthEndpoints, JwtService/TokenUserValidationService and auth UI. Implement explicit allowlisted channel model, provider-neutral channel routing and validated per-channel configuration. Reuse existing sender contract via backward-compatible adapter or overload where necessary. Keep external delivery disabled by default for each channel. Do not choose a provider on behalf of the user. If an approved provider adapter exists, test via local mock/contract tests; if none, deliver provider-ready abstractions, test adapters and configuration documentation for both. Do not claim real gateway integration from stubs.
- External provider readiness report must list channel, actual implemented adapter, config keys/placeholder values (never secrets), disabled mode, supported provider requirements, WhatsApp template/sender setup, SMS sender/gateway prerequisites, timeout/failure mapping and remaining client/provider approval. Avoid vendor-specific speculative API calls. No production credential inspection or real provider endpoint traffic.
- Preserve current normalized phone unique active customer mapping, HMAC keyed hash with secret outside source, 5-minute expiry, 60-second resend cooldown, 5 attempts, existing reported 5 requests/15 minutes and safe IP throttling; inspect actual behavior and document discrepancies. Rate limits aggregate across SMS and WhatsApp and cannot be reset by channel switch, parallel request or spoofed forwarded IP; use existing trusted proxy configuration. New challenge lifecycle/verification must remain atomic, single use, supersede prior challenge securely; no plaintext persistence/logs or return of OTP.
- Phase 16 failed send superseding must cover failure result, exception, timeout and cancellation safely; ensure no challenge is usable when send was not confirmed, including race where verify runs during in-flight send and stale send completion after a newer request. Use existing transaction/state patterns or minimal additive state only if needed. Do not hold database transaction open through network I/O. Do not accidentally invalidate a later challenge with an earlier failed send. Bound resource usage and retries; no duplicate external sending.
- Return identity-neutral responses for known/unknown, inactive/ambiguous numbers, disabled channel and provider errors; compare status/body and reasonable timing for enumeration leaks. Service unavailable should not reveal registered identities. Preserve fail-closed behavior (503 when channel/provider unavailable, consistent policy). Maintain customer-specific audience/scope/TokenVersion checks and scoped identity projection, bounded sessions and logout.
- Angular OTP form: registered mobile number, accessible SMS/WhatsApp choices, server-confirmed request state, resend countdown, verification and error/unavailable handling. Channel switching uses same cooldown, no client bypass. No password fallback, no test toggle, no public fake token path. Keep existing login route and compatible request handling; verify mobile usability and keyboard access.
- Test provider fakes for both channels, legacy request compatibility, invalid channel, cross-channel throttle, supersession, expiry, wrong code/attempt limits, replay/concurrent verify, concurrent requests, failure exception/cancellation, disabled channel and known/unknown/inactive/duplicate phone behavior. Test logout/revocation and staff/customer token segregation.

**Test-only OTP access:** Use synthetic customers with an isolated in-process capture sink or local test harness guarded by Testing environment and verified disposable loopback connections. Do not return OTP via application HTTP endpoints, headers, query params, DOM or logs. A production process cannot enable fake delivery through environment/options alone; use test-only dependency injection from test host/harness, not generally accessible runtime bypass. Browser tests read code through the test harness out-of-band only. No real messages. Report external SMS and WhatsApp independently as PROVIDER BLOCKED / NOT RUN unless a separate later authorized live test occurs (never in Phase 17).

## 7. Stage E — Automatic three-day service reminders and status notifications

Phase 16 reportedly added CustomerNotificationService with queued in-portal NotificationLogs for status changes and due dates up to CURRENT_DATE + 7. Replace unapproved seven-day behavior with actual approved three-day lead time.

- Inspect notification generation hooks in UpdateTicketEndpoint, CompleteTicketEndpoint, CancelTicketEndpoint, ClientAppointmentsFeedbackNotificationsEndpoints, CustomerNotificationService, NextServiceDueDate and existing background workers/outbox. Ensure status event represents a committed actual transition; no false notification on no-op or rolled-back update. Use existing atomic outbox/transaction patterns, recoverability and idempotency. Preserve appointment/feedback behavior.
- Implement or complete automatic scheduled generation independent of customers opening the portal, staff interactions or request-driven polling. Reuse existing hosted service/job infrastructure; otherwise minimal bounded non-overlapping hosted scheduler with injected time provider, cancellation, isolated failures, stable pagination/batch size, startup/restart processing and multi-instance concurrency protection. No external dispatch from this phase.
- Evaluate business dates in Asia/Kolkata, not server timezone or raw CURRENT_DATE unless database session timezone proven. Eligible reminder date = authorized NextServiceDueDate minus 3 calendar days. Example due 23 Dec -> reminder 20 Dec. No due date, inactive/invalid customer or invalid bicycle ownership means no reminder. No fabricated service intervals or automatic arbitrary due dates. For downtime or late-added due dates, proposed conservative recovery: generate only during remaining future due window after scheduled date and before/on due date if not already generated, label late catch-up; never generate prematurely or for overdue dates. Record this as technical default; if approved specification prohibits catch-up, use exact date and document missed jobs. No extra repeated reminders or overdue campaign.
- Use durable unique logical key including customer, bicycle, authorized due date and reminder type; changing due date invalidates stale pending reminder when appropriate without rewriting historical notifications, and enables distinct event for new authorized due date. Handle null/removal, rollback, duplicate job execution, parallel workers and restart. Prevent multiple queued records for the same transition/event. Use actual DB uniqueness or safe transactional deduplication; no in-memory-only guard as sole guarantee.
- In-portal notification generation and visibility is distinct from external delivery. Inspect actual queued/read status semantics; ensure customer can view own generated notifications without incorrectly labelling as delivered. Preserve prior status/reminder history. Do not retroactively delete legitimate historical seven-day notifications; stop generating new ones too early and review stale pending synthetic fixture behavior.
- NotificationOptIn defaults are not proof of external consent. Separate transactional OTP from optional external reminders/status notifications. External SMS/WhatsApp/email requires verified consent/channel/template/provider policy and separately approved execution. Keep disabled/no-send state and bounded retry/outbox readiness; do not mark sent from local queue generation. No automatic external delivery in Phase 17.
- Test with deterministic clock: due minus 4 no reminder, minus 3 exactly one, repeated invocation/restart/concurrent workers no duplicate, modified due date, removed date, no due date, inactive owner, midnight IST boundary, rollback/no-op status, actual transition, customer ownership, catch-up behavior if chosen and disabled provider. Browser: customer sees only its own status/reminder notifications generated automatically by worker without portal access.

## 8. Stage F — Financial integrity and deferred policies

Do not implement opening stock/financial balance workflow, refund/correction feature or financial period locks. Preserve existing approved workflows only. Do not unlock historical records in the name of deferring period locking. Keep accountant/client decisions for GST registration/ITC eligibility, commencement date, opening quantities/costs/balances, invoice numbering and corrections unresolved until explicit authorization.

- Inspect and preserve all 12 report tabs: Trial Balance, Profit & Loss, Balance Sheet, Cash Flow, GST Summary, Expenses, General Ledger, Purchase Register, Sales Register, Stock Valuation, Product Profitability, Customer & Supplier Dues. Verify dashboard consolidated request, on-demand report data, weekly/monthly/FY/custom filters (IST and end-exclusive boundaries), service-center scope, pagination, error/empty/completeness states and export parity.
- Opening equity account existence does not establish opening balances. Retain Phase 16 assessment/checklist, Unknown cost valuation, recorded-only balance/cash movement caveats and incomplete expense coverage. Never fabricate opening cash/stock, historical expenses, ITC or zero COGS. Do not create opening balance entry or arbitrary equity postings. Authoritative unknown-cost margin/profit must be null or blocked; known components may be labelled appropriately. No statutory GST payable or GST invoice compliance claim.
- Verify Admin-only reports, expense entry, journals and export for all alternate paths and new Manager/Technician capabilities; financial staff billing list projection must not show supplier amounts, WAC, valuation, journals or margins. Maintain existing cost-redacted inventory and catalog lookups.
- Check actual XLSX sheet/cell content and formulas (safe text escaping), PDF rendering/text, filters, page breaks, totals and scope, not just signatures/magic bytes or file size. No silent truncation or hidden confidential columns. Use isolated fixture data.

### Reconciliation fixture (Phase 12–16 regression)

Use independently seeded, isolated tax assumptions. Purchase 10 units at 150 known value = 1,500 paid Cash; customer advance 200 UPI; invoice service 500 + 90 tax and parts 500 + 60 tax = 1,150; deduct 2 units at WAC 150 = 300 COGS; remaining 8 units value 1,200; allocate advance once; full remaining settlement 950 Cash via authorized payment actor; expense 100 Cash. Expected:

| Measure | Expected INR |
|---|---:|
| Revenue excluding tax | 1,000 |
| COGS | 300 |
| Gross profit | 700 |
| Expense | 100 |
| Recorded net profit | 600 |
| Remaining inventory | 1,200 |
| Output tracked tax | 150 |
| Net combined Cash/UPI movement | -450 |
| Settled customer due and advance liability | 0 |

Verify journal debit/credit line and header reconciliation, one source per event, actual database stock, payment/advance balances, immutable cost/price/tax snapshots and no duplicate deduction under Manager/Technician billing. Ensure discount test fixtures independently reconcile, inclusive/exclusive/custom/zero tax, paise rounding and invalid totals. Verify unknown legacy valuation variant blocks authoritative profit instead of supplying fictitious zero cost. Test failed posting rollback, concurrent stock/numbering, duplicate retries, no payment as revenue, and no reallocation. Verify report display and export contents match fixture after dates/filters applied.

## 9. Stage G — Complete browser, migration and regression verification

### Mandatory live E2E

Previous Phase 16 browser portal used a test-signed JWT. Do not repeat that shortcut as proof of authenticated OTP. Use actual built Angular SPA, actual .NET API with isolated Testing host, disposable PG16 and guarded test OTP sink. Reuse/install permitted pinned Playwright Chromium tooling in temporary directory, not broad dependency upgrades. Verify effective runtime config.json API URL is loopback. Use no real data or external messaging. Record sanitized screenshot, test logs and network evidence before cleaning up.

Perform these browser flows using actual controls/endpoints, not mock responses or injected JWT as replacement:
1. Admin creates supplier, posts manual full-paid inclusive/exclusive purchase, low-stock alerts/negative stock checks, creates workshop ticket and completes workflow. Manager logs in via normal staff auth, manages approved operations, creates authorized catalogue items only when safe, generates/discounts scoped invoice. Technician logs in and generates valid scoped invoice; discount manipulation blocked via UI and API. Admin can apply discount and settle payment. Ensure each authorized role can generate distinct valid invoices and existing ticket completion lock remains.
2. Test Manager/Technician direct navigation/API authorization, another center/unassigned records, role switch/logout, cost redaction and absence of admin finance data in DOM/network/cache/exports. Verify Employee existing permissions and anonymous denial. Use separate browser contexts and clean synthetic fixtures.
3. Generate A4 and thermal invoices, read/print/download and verify real content, tax and branding fields; validate user-initiated WhatsApp sharing control without opening real gateway or sending. Verify failed and duplicate submissions. Complete reconciliation fixture with actual UI actions for purchases, ticket, invoice, advances, settlement and expense. Validate report filters and real XLSX/PDF contents for all 12 views (not just one export).
4. Two unrelated synthetic customers: enter registered phone, select SMS, request OTP through actual form, read code through secure harness only, enter code and verify API response establishes real scoped session, render dashboard. Logout, repeat through WhatsApp using separate fixture/channel; confirm shared cooldown behavior without using production bypass. Test actual provider-disabled UI separately; no fake success. Assert JWT is issued by real verify flow, not manually injected.
5. Customer after login: own bicycles/details, active current service status, completed history, issued invoice details/PDF, payment/advance history, appointment booking and staff-side visibility, slot collision, completed-service feedback, notifications/reminders and read-only profile. No online payment/edit profile; no draft invoices. Test all object endpoints and foreign IDs incl PDF, payment, appointment, notification and feedback, logout/revocation, Back/refresh/direct URL and staff/customer audience isolation. No internal costs/journals in DTO/cache/downloads.
6. Multi-viewport 1440x900, 768x1024, 390x844 and 320x568. Verify login, forms, role navigation, tables, dropdowns, dialogs, accessible labels/keyboard, download controls, no unintended horizontal overflow or clipping (intentional internal table scroll permitted), no uncaught pageErrors, NG0100 or unexpected 5xx/404. Distinguish expected denied/provider-disabled responses from errors. Capture sanitized screenshots and actual route/workflow outcomes. Measure cold/warm request counts and load times for dashboard/accounts/portal/billing/inventory; compare with previous measured observations only where comparable; no invented benchmarks or forced speed claims.

### Backend/frontend regression

Run actual repo build/test commands after last change:
- dotnet build and full dotnet test "Cycle App.sln" --verbosity minimal (adjust verified solution path).
- npx tsc --noEmit; npm test -- --watch=false; npm run build (use actual project commands).
- Add focused Phase 17 xUnit and Vitest coverage for role matrix and privilege boundaries, discount bypass, shared OTP limits and provider failure, exact three-day scheduler/idempotency, cache guards and UI compatibility. Use durable test fixtures and repeat flaky/concurrent cases. Never reduce assertions or skip failures to make counts green.
- Regress previous phases 00–16: authentication/bootstrap/password flow, customer/bicycle soft deactivation, staff/technician directory, tickets and inspections, assignment/status/completion locking, service/part catalogue, Misc lookup projection, dashboard pagination/caching, supplier/purchase/stock, billing/ledger, all accounts reports, customer appointment/feedback/notifications. Verify optional nullable SQL filters and DateOnly handling, export content and unknown valuations.
- Verify unchanged old endpoint DTO contracts and authorized legacy callers; document intentional extensions and restricted new access, not broad breakage. Every authorization addition gets positive and negative resource/role tests.
- Report exact commands, exit codes, durations, counts, failures/skips/warnings, browser evidence and actual paths. If any critical browser workflow cannot run, mark NOT RUN and readiness NO-GO/conditional as appropriate; a signed test token or integration-only coverage is not OTP browser PASS.

### Migration rehearsal and cleanup

If new migration required, rehearse full ordered chain through Phase 17 on disposable baseline, verify reference seeds, constraints/FKs/indices/triggers, schema counts, account/journal invariants, version tracking, checksums and data preservation. Rollback/reapply only disposable data; validate dependencies and explicitly identify limitations with posted records. Update non-executed release runbook to include exact order, checksum, pre/post checks, backup/restore rehearsal and application compatibility. Do not access Neon or any production branch to collect evidence. If no DDL needed, still verify prior checksums and full local migration rehearsal. Clean up only owned test servers/processes, disposable DB and temporary artifacts after retaining sanitized evidence. Preserve user data/work.

## 10. Stage H — Traceability, roadmap and separate certification gates

### Client traceability

Read the Phase 16 traceability matrix (Q01–Q58 plus R01–R07) and policy decision register (PD-01..PD-07) before work. Reconcile every row against actual changed behavior and evidence. Append Phase 17 decisions and state changes (P17-01..08), source, exact requirement, DB/API/UI paths and test/browser evidence. Preserve all 58 questionnaire rows and earlier audit history; create a dated Phase 17 addendum or update status with preserved historical entries. Do not silently mark unanswered questions verified. Use VERIFIED, IMPLEMENTED BUT NOT VERIFIED, PARTIAL, MISSING, OUT OF SCOPE, DEFERRED, POLICY BLOCKED and PROVIDER BLOCKED with reasons. Distinguish opening balances/refunds/period locks deferred by decision from genuine implementation defects; unknown tax/numbering/consent remains pending. Mark prior Manager invoice/discount blocker resolved only for implemented authorized operations; identify remaining payment/privileged/catalogue decisions separately. Report provider readiness and actual external delivery separately. If traceability file missing, reconstruct only from verified approved inputs/Phase 16 prompt and explain absence; do not invent answers.

### Required documents and reports

Use actual existing documentation paths and naming; create a Phase 17 execution report (suggested 17-final-policy-implementation-and-release-report.md), updated traceability/addendum, updated role/policy decision register, and updated non-executed production release runbook. Include:
- Baseline and final repo status/diffs, affected files, authorization matrix and decisions/source/remaining ambiguity; new/extended endpoints and payloads, provider config placeholders, scheduler semantics, migration files and SHA-256.
- Complete automated and browser results, actual authenticated OTP flows for both channels, screenshots/sanitized evidence paths, financial fixture and report/export comparisons, security negative tests, measured performance and unresolved defects with severity/reproduction/owner/next action.
- A client-facing checklist for remaining provider choice/configuration and separately authorized external verification, accountant GST/ITC, opening data if later requested, numbering/correction policy and independent payment permissions where not settled. No live customer phone/account information, provider credentials or secrets in docs.
- Separate GO/NO-GO and gate statuses for local implementation, full client functional coverage, local browser readiness, financial completeness, SMS and WhatsApp provider readiness individually, actual external delivery, migration rehearsal, production migration authorization and production release. Pending approvals are not PASS.

| Mandatory gate | Evidence to report |
|---|---|
| Prior baseline | Actual Phase 16 reproduction and four original checksums |
| Manager operational capabilities | Scoped operation tests and deny Accounts/privileges |
| Workshop invoice authorization | Admin/Manager/Technician successful generation, cross-resource denial, actor audit |
| Discount security | Admin/Manager-only; Technician cannot manipulate prices/discount or approved snapshots |
| Independent payment/privileged actions | No implicit authorization expansion |
| OTP SMS and WhatsApp local | Actual provider-fake + real browser request/verify for each, no token injection |
| OTP external delivery | PROVIDER BLOCKED/NOT RUN; no external call |
| Three-day reminders | Actual automatic scheduler, IST boundary, dedupe/restart/catch-up tests |
| Notifications external | No sends; separate approval/provider gate |
| Financial safeguards | Reconciliation, unknown cost, recorded-only completeness and deferred policies |
| All 12 reports | UI + meaningful export data verification |
| Browser E2E | Actual scope, viewports, runtime/network evidence, no fabricated success |
| Automated regression | Final full suites and builds, no waived failures |
| Migration | Checksums, disposable rehearsal, actual delta or no new DDL |
| Client traceability | 58 questions + prior requirements + eight decisions accounted for |
| Master roadmap | Verified dated append, prior entries preserved |
| Production/Neon | NOT ACCESSED, migration and deployment NOT EXECUTED |

Use PASS, FAIL, NOT RUN, CONDITIONAL, DEFERRED, POLICY BLOCKED or PROVIDER BLOCKED. A critical defect/untested required local flow prevents unconditional local GO; provider/financial completeness blockers remain separate, not hidden by local GO. Do not claim production readiness merely because local tests pass. No new discretionary code phases automatically; identify concrete remaining work with owner. Production migration/release requires separate explicit approval after all applicable critical gates.

## 11. Mandatory master roadmap maintenance

Read the existing IMPLEMENTATION-ROADMAP.md and approved specification before work. Preserve original baseline and all previous execution entries. Append a dated Phase 17 execution log including scope, actual completed work, file paths in both repos, confirmed decisions, explicit defaults/permission limitations, migrations/checksums/rehearsal, commands and test counts, browser evidence, financial results, traceability status counts, deferred policies, blockers, verdicts and next action. Verify exact saved path and appended content through readback/diff. If writes prohibited, return proposed entry rather than claim it was saved. Do not overwrite prior entries, create a parallel roadmap, or mark planned/deferred work as verified.

Final statement must explicitly confirm zero production/Neon access, zero real message delivery (SMS/WhatsApp/email), zero Git commits, zero pushes and zero deployments, or accurately disclose any deviation. Do not stop at a plan: execute approved local implementation and testing, then return the evidence-based report. Do not execute the release runbook.
