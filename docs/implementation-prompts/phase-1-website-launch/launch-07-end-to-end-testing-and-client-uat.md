# Launch 07 — End-to-End Testing, Client UAT and Release Certification

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 27 December 2026 (IST)  
**Target public launch:** 01 January 2027 (IST)  
**Execution type:** Approved effective-status summary enhancement, isolated full-stack release verification, defect closure, client UAT preparation and acceptance gates  
**Prerequisites:** Launch 01–06 implementation reports, actual workspace source and approved D01–D20 decisions including the approved D07 amendment  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md, launch-03-api-contract-handoff.md, Launch 01–06 execution records, approved specifications and IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 07 only; no Launch 08 execution, production access, commits, pushes or deployment.

## 1. Objective and scope

Certify the locally implemented Phase 1 website and existing SCMS booking workflow against a real, isolated four-tier environment:
React public website → .NET 10 API → PostgreSQL 16 → Angular SCMS, including authenticated ASP.NET Core SignalR and manual WhatsApp/phone handoffs.

Close the remaining authorized effective-status count/filter gap so Admin/Manager staff see genuine mutually exclusive summary counts and globally correct filters with bounded server-side requests. This is the only new feature authorized in Launch 07. Fix only reproducible launch-blocking defects within approved scope, preserve existing functionality, design, source code and contracts, and complete the remaining verification gaps from Launch 03–06.

Prepare a complete client UAT checklist, evidence package, defect register and production release readiness handoff. Continue testing with existing image fallbacks; client photos remain pending. Do not claim client acceptance or release readiness simply because automated verification passes. Never access production or Neon, send an actual message/call, commit, push or deploy.

## 2. Approved decisions and latest Launch 07 authorization

Read the actual decision register in the workspace, including dated D07 and D11–D20 amendments. Preserve all approved decisions; do not overwrite earlier records.

| ID | Binding decision |
|---|---|
| D01 | Separate ServiceBookingRequests table, existing DemoRequests/Appointment constraints preserved. |
| D02 | Exact preferred date and time in Asia/Kolkata, not a reserved slot. |
| D03 | Issues/complaints optional. |
| D04 | Email/address optional. Brand/model optional per actual contract. |
| D05 | Existing 17 website packages mapped by validated code; server-derived name snapshot. |
| D06 | Admin/Manager-only booking management, authorized service-center scope. |
| D07 | Approved amendment: post-commit new-booking-only, live-only SignalR for all authenticated authorized workshop staff; session-memory bell/toast/optional sound; no persistent notification history or polling. Customer WhatsApp opens after successful receipt, customer presses Send; no automatic sending. |
| D08 | React Home, Services, booking only; deferred routes hidden and redirected Home; retain source. |
| D09 | Existing photo slots prepared; real approved client photos when supplied. |
| D10 | Staff manual phone/WhatsApp confirmation; no automatic confirmation. |
| D11 | Future exact date/time preference; staff manually checks availability; no invented hours/holiday/slot/lead time rules. |
| D12 | Mandatory nonblank cancellation reason, existing backend bound (reported <=500). |
| D13 | Staff manually registers/links verified customer/bicycle. |
| D14 | Staff manually creates service ticket on bicycle arrival; effective service status derives from canonical ticket lifecycle. |
| D15 | Booking reference FWF-YYYYMMDD-XXXX, using creation date in IST and atomic daily sequence; no browser-generated reference. |
| D16 | SCMS navigation label Service Bookings. |
| D17 | Status summary cards and server-paginated list, accurate server-derived totals. |
| D18 | Pending-first default list. |
| D19 | Dedicated booking detail page. |
| D20 | Reuse existing customer/bicycle registration screens and explicitly link records. |

Record a dated Launch 07 owner-approved amendment/implementation decision referencing D17:
- Implement GET /api/service-bookings/summary (subject to actual route conventions) and global effective-status filtering.
- Preserve legacy stored-status filter semantics for existing consumers; add a compatible effective-status filter or equivalent explicit additive mechanism rather than silently changing contracts.
- Continue testing with existing safe photography fallbacks while actual client photos remain pending. This does not waive photo acceptance for public release.
- No expansion of D07, no durable notification history or automatic messaging, no new feature scope beyond status summary/filter and scoped verified defect closure.

Technical choices must be labeled separately from approved business rules. If a needed change requires new migration, new business rule, existing contract break, broadened role access or production operation, stop affected work and request explicit approval.

## 3. Workspace discovery, source reconciliation and baseline

Before editing:
1. Open actual CycleMaintenance.code-workspace and all applicable repository instructions. Resolve actual roots/branches/HEADs and working tree. Historical hints: React freewheel-development/freewheel-frontend-demo (main @ 61ef621); Angular SCMS cycle (resetpassword @ fc90d0c); backend Cycle-maintenance-Application (feature/phase-03-canonical-backend @ 1108fac); Angular bicycle-service reference. Verify current source, preserve all pre-existing dirty/untracked changes (Phase 18/18.1 and Launch 01–06). No destructive Git operations.
2. Read actual master roadmap (historically docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md), launch baseline, latest decision register, approved specs, Launch 01–06 reports, actual launch-03-api-contract-handoff.md and relevant earlier auth/customer/ticket/finance specs. Report missing/conflicting documentation, not invented evidence.
3. Inspect actual .NET 10 / FastEndpoints / Dapper / Npgsql sources, ServiceBookingCatalog.cs, ServiceBookingEndpoints.cs, WorkshopNotificationsHub.cs, Program.cs, existing auth/current user/scope and TokenVersion helpers, CORS, rate limiting, existing test fixtures, migrations and actual DB schema. Trace effectiveStatus computation and stored status query, linked ticket status, paging/order/filter parameters, history shape, reference counter, idempotency and post-commit publisher.
4. Inspect Angular SCMS actual versions (reported Angular 21.2, PrimeNG 21.1.9, Tailwind 4.3.3, Vitest 4.0.8), app.topbar/app.layout, service-booking service/models/list/detail, existing guards/role policies, runtime config, live notification lifecycle, search/filters/count fetching and customer/bicycle/ticket integration. Verify actual routes and DTO shape; do not assume historical names.
5. Inspect React router, Appointment.jsx, appointmentService.js, apiClient.js, VITE API/WhatsApp configuration, bookingPackages.js, CTA/service data, services.css, photo manifest and existing route/animation/overflow changes. Review Launch 05 idempotency state and Launch 06 WhatsApp attempt/fallback and minimal message.
6. Establish actual baseline builds, test results, local schema and visual state before new changes. Record pre-existing warnings/defects and scope. Prior reported results are leads, not new proof: Launch 06 .NET 171/171, Angular 126/126 in 25 test files, all three builds PASS, four-tier SignalR E2E, prior local schema 63 tables / 13 migrations / 19 protected system accounts. Verify current source and local counts.
7. Capture baseline screenshots of public Home/Services/booking/receipt, SCMS dashboard/topbar, Service Bookings list/detail and contact/notification overlay at meaningful desktop/tablet/mobile widths; block external requests before starting applications. Record actual commands, safe configuration, source evidence and work plan.

Create an evidence-based baseline matrix showing existing covered scenarios, newly approved aggregate/filter work, missing edge tests/security checks, UAT/photo prerequisites and blockers. No source mutation before scope reconciliation.

## 4. Modification and safety boundaries

Allowed:
- Scoped .NET backend summary endpoint and compatible effective-status filtering with shared canonical status projection, relevant DTO/query/test changes.
- Scoped Angular SCMS summary/list/filter integration, relevant UI/test changes using current design.
- Minimal verified bug/security fixes across existing React/.NET/Angular SCMS within approved Phase 1 requirements; record root cause and regression evidence. No unrelated feature work.
- Disposable loopback PostgreSQL 16 using only existing approved migrations, local .NET/React/Angular runtime, synthetic records, automated tests, redacted screenshots/contract docs/UAT checklist/release-preparation docs and mandatory roadmap updates.

Prohibited:
- Any production/Neon access including reads, schema queries, connection/DNS tests, backup, API calls, hosting configuration, production migration, deployment, actual customer data or production credentials.
- Actual phone calls, WhatsApp/SMS/email sends, external WhatsApp navigation or provider activation unless separately explicitly authorized. No such authorization in this prompt; intercept link/call attempts during tests.
- New database migration, schema/constraint changes, destructive operations on existing DBs, live data import. If performance/integrity issue requires migration, report proposal and request separate approval.
- New notification storage/read/unread APIs, polling, SignalR backplane, automated confirmation, OTP, customer portal activation, public shop/pages, new staff appointment system, broad permission changes, fake customers/tickets, new accounting/inventory/billing logic.
- React/SCMS redesign, global CSS reset, fake photography, unrelated refactor/dependency/framework upgrades, modifying bicycle-service reference, Git commits/pushes/deployments, destructive Git actions.

Preserve pre-existing user changes. Use only synthetic test records, no real PII. Never bypass or weaken production validation, lock, authorization, rate limit or CORS to achieve passing tests. Confirm isolation before any command that might connect. Stop immediately if environment, host or identity is uncertain.

## 5. Approved backend effective-status summary and filtering enhancement

### 5.1 Discover actual semantics before implementation

Launch 04 reported GET /api/service-bookings filters on stored r.Status (Pending, Confirmed, Cancelled), but effectiveStatus for In Progress/Completed derives from linked ticket. Existing Angular overview uses four initial GETs (active page + three bounded total-count queries) and honestly shows unavailable derived counts. Stored Confirmed may include rows effectively In Progress or Completed. Verify actual source, canonical ticket states, link/state invariants, center scope and query plan.

Define one canonical effective-status projection shared by the list, detail and new summary logic. Prefer extracting/reusing existing query projection/expression instead of duplicating divergent CASE conditions. Preserve all existing detail/effectiveStatus semantics; do not invent ticket status values. Document actual mapping with examples and source references:
- Pending: persisted Pending request (according to existing precedence).
- Confirmed: confirmed request not currently effectively In Progress/Completed.
- In Progress: linked canonical service underway according to verified existing mapping.
- Completed: linked canonical ticket completed according to verified existing mapping/lock.
- Cancelled: persisted cancelled request according to existing precedence.
If actual projection includes unexpected states/null values or conflicts with expected five states, reconcile with actual business rules, report gap, obtain approval before changing semantics. Do not double count, ignore or silently relabel rows. Existing guest request stored status and history remain unchanged; no new status column or duplicate state machine.

### 5.2 New summary endpoint

Proposed route: GET /api/service-bookings/summary (verify FastEndpoints route precedence vs /{id}; ensure literal route cannot be interpreted as UUID/detail). Reuse established DTO/error/pagination/scope conventions and actual auth helpers.

| Property | Required rule |
|---|---|
| Authorized roles | Admin and Manager only, same center scope as existing list/detail. No Technician/Customer/anonymous access. |
| Scope | Authorized service centers derived/validated server-side; same optional center selection semantics as list. Never trust arbitrary center filter or leak other center counts. |
| Filter compatibility | Summary counts should honor same center, search and preferred date range filters as list if applicable; do not apply selected effective-status filter to the category totals so cards retain meaningful global-in-scope counts. Label scope in UI and document exact behavior. |
| Query | One bounded server-side aggregate query using shared effective-status projection and actual existing tables/joins, no loading all bookings into memory, no one query per status, no N+1, no PII in summary. |
| Response | Total + mutually exclusive Pending, Confirmed, In Progress, Completed, Cancelled counts; nonnegative integers, zero where empty, sum of categories equals total, actual established response wrapper/naming. |

Illustrative JSON only; verify actual serializer/DTO convention:
```json
{
  "total": 20,
  "pending": 5,
  "confirmed": 4,
  "inProgress": 3,
  "completed": 6,
  "cancelled": 2
}
```

Use parameterized SQL; evaluate join cardinality to avoid duplicate counts, correct service-center filtering, null/optional link handling and existing index use. Verify SQL plan with EXPLAIN/EXPLAIN ANALYZE only on disposable synthetic DB if safe, representative paged data/indexes, no unsupported performance claim. No schema/index migration authorized; if needed, document and seek approval. Return correct zeros for empty scope, existing validation/error semantics for invalid filters. No notification or booking data exposure in summary.

### 5.3 Compatible effective-status list filtering

Implement a new explicit filter parameter (proposed effectiveStatus) on existing GET /api/service-bookings, rather than silently changing existing status= stored-status behavior used by prior consumers. Confirm actual aliases/DTO and document.
- Preserve existing status parameter, existing unfiltered API behavior, paging fields, order, response shape and stored/effective status properties. No destructive breaking change.
- New effective-status filter uses same canonical projection as summary/detail, applied globally in SQL before count, sorting, limit/offset. Filter supports exact actual five states. Invalid values rejected by standard validation. Define and document if both stored status and effectiveStatus are supplied: prefer reject ambiguous combination safely where supported without breaking old requests, or explicitly defined intersection if existing conventions require; test actual behavior. Existing legacy calls with only status continue unchanged.
- Server-side total metadata reflects filtered result count, deterministic order and bounded pageSize (reported <=100), existing default-order semantics. No client page-only filtering or globally sorting one page. Preserve Pending-first default through default effectiveStatus=Pending; All explicit filter.
- Preserve existing search/date/center parameters and exact verified range meaning, preferred date/time parsing and authorization. No widening permissions. History/link mutations and public POST not changed by aggregate work.

### 5.4 Angular integration

Update existing Service Booking service/models/list component and tests minimally:
- Replace count fan-out (reported four initial GETs) with one summary GET + one existing paginated list GET, target two initial requests where actual component lifecycle allows. No periodic polling or per-row fetch. Measure from real browser network; do not assert count until verified.
- Use actual summary response; all status cards meaningful, no hardcoded totals, no "Needs aggregate API" placeholders once supported. Clearly label current filter/date/center/search summary scope; if request fails, show unavailable/retry rather than fake zero. Distinguish zero real count.
- Status card/filter selection requests server effectiveStatus, default Pending and All/Confirmed/In Progress/Completed/Cancelled, preserve existing list semantics/design. Summary should not refetch unnecessarily per page or status selection if non-status scope unchanged; refresh scope changes, explicit manual refresh, relevant mutations or return/navigation consistent with existing invalidation. No D07 polling. Optional one-time event-driven refresh only if already existing/approved behavior; avoid adding background refresh policy.
- Reuse current role guards, cache identity/center scope, cancellation of superseded requests, search debounce, loading/error states, last-page shrink, valid date range, existing PrimeNG style. Avoid onLazyLoad duplicate fetch/NG0100, cross-user stale summaries. Do not change unrelated SCMS dashboard counts or staff permissions.
- Ensure effectiveStatus displayed, filter and card totals agree when dataset stable, with normal race awareness between separate reads. Do not promise transactionally identical two separate HTTP responses under concurrent writes; handle refresh coherently.

### 5.5 Mandatory feature-specific tests

Use synthetic fixtures across two or more centers with Pending, Confirmed unlinked, Confirmed linked non-started, linked In Progress, linked Completed and Cancelled as actual rules permit. Test:
1. Summary totals match independent local SQL/effective-status oracle and sum exactly; no overlap between confirmed/in-progress/completed. Include empty dataset and optional/unlinked cases.
2. Effective filters correct across multiple pages, status labels match detail, category totals unaffected by active status filter, other filters align.
3. Legacy stored status=Confirmed still behaves exactly as before; existing public create/status/link APIs unaffected. Route literal /summary does not conflict with detail route.
4. Admin/Manager same-center allowed, Technician/Customer/anonymous rejected, unauthorized center filter never leaks counts, multi-center scope follows existing policy.
5. Actual ticket start/completion changes effective category only, stored booking history/state rules unchanged; correct cancellation/locked ticket behavior.
6. Invalid filter/date inputs, deterministic ordering, page bounds, no N+1/unbounded fetch, no PII summary, safe error.
7. Angular real browser initial two GETs (or documented justified difference), correct filters, no redundant lazy-load count request, cache invalidation after mutations/identity switch, no fake status counts or design regression.

If exact effective-status mapping cannot be implemented compatibly or existing state includes unapproved ambiguity, stop affected feature and request owner decision. Do not resolve by changing operational statuses or adding migration.

## 6. Isolated four-tier stack and migration baseline

Use unique disposable PostgreSQL 16 cluster/database bound only to 127.0.0.1 or verified loopback, distinct test ports; no existing shared real DB, remote DB or production dump. Reconstruct canonical local baseline with all actual ordered migrations including 20261226_01_R631_ServiceBookingRequests.sql; verify current local schema tracking, checksum, expected objects and actual protected system accounts, not historical live claim. Record effective environment, host/port/db, sanitized config and isolation checks before any database/API runtime. Existing Development/Testing remote-host guard must remain effective. Disable real messaging/providers and external telemetry.

Run actual .NET backend with local config/ports, React isolated build/dev and Angular isolated build/SPA proxy or safe local runtime config; preserve committed config, no production URL calls. Use separate browser contexts/tokens for guest, Admin, Manager, Technician, other-center staff and Customer/unauthenticated. Synthetic fixtures only; verify actual MAIN center resolution as implemented, multiple center memberships, existing customer/bicycle/ticket record constraints. Use actual JWT authentication and current authorization checks, not fake production user. Test external boundary interception only for WhatsApp/call/popup/network failure; persistence, auth, SignalR and SCMS must be real.

Block all non-local origins/telemetry (PostHog, external fonts/assets where needed, WhatsApp, email/SMS, phone/open URL) before apps/browser run. Keep matched screenshot conditions; no real message/call. Report accidental traffic honestly. Redact tokens, connection credentials, OTPs and sensitive test payloads in logs/HAR/screenshots. Do not store real PII.

Validate local migration and backup/restore readiness: previous rehearsal Launch 03 reported 60|12|19 → 63|13|19 → rollback → reapply and checksum guard. Reverify current migration files and dependency order; on a separate isolated rehearsal database only, reproduce forward/incremental application, duplicate guard and pg_dump/pg_restore integrity as needed for final release handoff. Compare actual schema, tracking and synthetic rows. Reverse rehearsal only disposable, explicitly warn that rollback dropping booking tables after production bookings exist is destructive; prefer documented restore/forward-compatible release rollback plan where appropriate. No new migration or modifying existing migration checksums. Do not use rollback against any real data. Production baseline remains UNKNOWN until separately approved Launch 08 verification.

## 7. Remaining mandatory backend edge tests

Add focused xUnit tests and real local checks consistent with existing test architecture. Keep production behavior unchanged unless reproducible in-scope defect requires minimal fix. Use deterministic synthetic fixtures, testable clock when already supported, scoped cleanup, unique keys. Do not relax actual production policies to pass.

### 7.1 Reference counter exhaustion and rollover
- Use dedicated synthetic local date/counter fixture near limit rather than submitting 10,000 requests. Exercise actual booking endpoint/reference allocator transaction against the running disposable DB.
- Verify last available 9999 reference succeeds where expected, next new request fails safely with actual mapped status/error, no wrap/duplicate reference, no partial booking/history/counter change and no SignalR event for rejected request. Test simultaneous requests at boundary: at most one last valid reference, other safe failure.
- Replay existing successfully accepted same key at exhausted counter returns original receipt without new allocation/event; changed payload conflict remains safe. Next IST calendar day starts correct reference sequence under existing rule, verify actual creation date not preferred date, use controlled clock/appropriate synthetic fixture without changing host/system time or production rules; if clock testability inadequate, add narrow existing-compatible injection or report blocked evidence.
- Verify DB uniqueness, rollback atomicity, reference format and capacity warning/logging redacted.

### 7.2 Actual HTTP 429 rate-limit exhaustion
- Verify actual InquiryPolicy (reported 10 requests/15 minutes/IP), test against real isolated API with fresh legitimate test process/client context and controlled isolated IP, existing config. Execute enough requests to exhaust actual policy, assert real 429 and Retry-After behavior if provided. No spoofed forward headers, no production bypass or disabling rate limit. Avoid unintentionally consuming test budget for unrelated scenarios; separate isolated test runs where needed.
- Confirm rejected request does not create booking/history/reference/event or trigger WhatsApp; previously accepted rows remain. React displays safe wait message/recovery with same key when appropriate, no auto loops. Test release of budget using supported deterministic clock/provider/test mechanism or report actual waiting limitation; do not weaken live policy.

### 7.3 PostgreSQL restart persistence and recovery
- Submit valid bookings via real public API, record server reference and redacted normalized values/history/counts/idempotency state. Stop/restart only the dedicated local PostgreSQL instance; restart/reconnect local API as needed, preserve DB files. Verify same persistent bookings/history/reference counter/links remain, Angular authorized queue/detail and summary correct, same-key replay 200 original reference and no new alert; subsequent booking allocates correct unique reference. Live-only bell history is not persisted or reconstructed; test accordingly.
- Verify recovery from DB/network unavailable, safe API error and UI uncertain state, no false receipt or notification, recovery/retry semantics. Report observed downtime/behavior without claiming production SLA.

### 7.4 Repeat-run and regression isolation
Inspect historical Phase14CustomerPortalTests randomized slot/idempotency fix. Ensure deterministic unique synthetic fixture keys/time and scoped cleanup; do not rely on random collision avoidance, mutate production constraints or delete unrelated data. Run full xUnit Release suite at least twice with same isolated DB where possible (or documented intentional fixture reset with actual repeat-run safety), record actual totals and failures. Include all previous Phase 01–18.x/Launch tests; no test skipped silently. Validate actual build warning/error counts and baseline comparisons.

## 8. SignalR security, transport and lifecycle verification

Existing Launch 06 approved live-only mechanism. Read actual WorkshopNotificationsHub.cs / Program.cs / Angular notification service. Reported role groups center:{id}:mgmt and center:{id}:staff, exact /hubs/workshop-notifications route, post-commit best effort timeout 3s, memory cap 20/dedupe 100, optional sound default OFF. Verify actual source and runtime. No persistence or new notification events.

Mandatory real tests and evidence:
- New actual 201 booking commits first; independent local database verification at/before event receipt; one event to each authorized same-center connected Admin/Manager/Technician, generic Technician payload without reference/detail link, management payload only authorized. Other-center, Customer, anonymous, unauthorized roles/inactive staff rejected; no public React hub connection.
- Same-key 200 replay (including concurrent and dropped-response retry) no additional publish/toast/bell/sound; 409, invalid/429/failed transaction and status/link/ticket mutations no new-booking event. Publisher failure/timeout after commit preserves 201 receipt/durable data without false error; no outbox/retry guarantee.
- Actual JWT handshake/negotiate and transport, explicit allowed origins/credentials, exact hub path query-token extraction only when needed, no log leak of token. Unauthorized origins, forged membership, arbitrary join/publish, wrong role and center cannot connect/receive.
- **Active-connection security:** test token expiry, logout, token-version revocation, account deactivate, role change and center membership change while an authenticated hub connection is already established, then create another booking. Existing authorization on connection alone is insufficient to demonstrate revocation safety. Verify reauthorization/disconnect/recipient validation before another unauthorized event can be delivered, plus reconnect with fresh token. Preserve canonical auth policies and JWT expiry. If weakness reproduced, narrowly correct using existing identity/scope services or supported hub mechanism; no broad auth redesign, token lengthening, or bypass. If safe correction exceeds scope, declare security NO-GO and request approval. Do not call stale-group security passed without real evidence.
- Disconnect/close authorized staff, create booking, reconnect: no historical replay (approved live-only limitation), authorized queue/summary still shows saved request on manual refresh. Verify reconnect uses current token, no duplicate subscriptions/handlers/events, no tight retry loop, one connection per authenticated tab/shell, logout/identity change cleanup and session-memory reset. No periodic application polling.
- Bell/toast/sound: generic versus management role visibility, in-memory cap/dedupe/badge, Clear/view semantics current session only, reload resets, opt-in sound and browser autoplay failure safe, no replay or persisted guest data. Existing topbar/mobile design preserved.
- Record actual delivery observation window/transport, limitations of offline and single-instance process-local groups, no unsupported SLA/at-least-once/exactly-once guarantee. No backplane or external provider activation. Document Launch 08 need to confirm hosting topology/WebSocket/HTTPS/WSS and allowed origins; no live host access now.

## 9. Real React → .NET → PostgreSQL → Angular scenarios

Run full browser end-to-end against actual local applications, not mock persistence. Use Playwright or existing browser toolchain, actual safe runtime and synthetic data. Use separate role contexts, trace each test by actual unique booking ref and stored row/history. Test behavior, not screenshots alone.

| Scenario | Required evidence |
|---|---|
| Public route scope | Home, Services, booking accessible; deferred and unknown paths redirect Home, including nested shop/client route and fake prior session; no unauthorized portal data; refresh/back-forward works. |
| CTA/catalogue | Hero and actual 14 category CTAs, all 17 package codes/names against real server map, valid brake preselection, unknown slug safe, no changed prices/labels. |
| Guest form | Existing three steps; required name/mobile/bike type/package/date/exact time, optional email/address/model/issues; invalid/missing inputs blocked, user-friendly errors, mobile/keyboard navigation, no OTP. |
| IST rules | Future same-day/date accepted, past/current rejected, wrong browser timezone, midnight rollover and exact TimeOnly precision; no unapproved slot constraints. |
| Full/minimal submission | Real 201 receipt with actual FWF reference and Pending; all required/optional fields and snapshot persisted/normalized; optional blanks null where actual contract; history one; no auto customer/bicycle/appointment/ticket. |
| Idempotency and failure | Rapid click/Enter, lost response after actual commit, same key exact payload retry 200 same reference, DB/history single, no duplicate event; 409 changed payload, 429, 400/5xx/network/malformed receipt handling; no fake success/legacy fallback. In-memory retry does not survive full browser refresh; preserve warning and document limitation. |
| SCMS visibility | Admin/Manager authorized pending queue and dedicated detail/history, actual reference/all fields, center scoping, direct link/refresh, unauthorized role denied. Summary/effective filtering as section 5. |
| Manual confirmation | Staff manually checks availability; explicit confirmed status action with latest expectedRowVersion, original preferred vs agreed time preserved if actual contract; never auto-confirm. |
| Cancellation/conflict | Reason nonblank <=actual bound, invalid action blocked server-side, valid cancellation history actor/time, stale rowVersion 409 and reload, linked active/locked ticket restrictions, no re-open bypass. |
| Manual customer/bicycle | Reuse existing registration screens with synthetic required data, explicit link, matching verified ownership and center, no fake serial, cross-center/mismatch rejection; preserve existing Admin-only navigation restrictions for Manager. |
| Manual ticket lifecycle | Simulate bicycle arrival, staff manually creates through existing service intake, links ticket, effective In Progress/Completed as canonical lifecycle advances; service history/lock/invoicing/accounting unaffected. If full completion uses existing financial operations, only isolated synthetic fixtures and existing authorized flow. |
| Real-time | Actual connected staff alerts as section 8; no cross-center/PII/replay, offline behavior. |
| WhatsApp and call | React verified receipt then one opening attempt, valid configured synthetic business destination, minimal encoded reference/service preference, no guest PII or sender impersonation, manual Send required. Simulate blocked popup and missing config; fallback remains, receipt valid, no submit retry. Staff authorized manual tel:/wa.me links with safe normalized customer destination and encoded content, status unchanged until explicit action. Intercept navigation, no real call/message. |
| Runtime config | Safe missing/invalid API/WhatsApp number handling, direct CORS OPTIONS/POST including Idempotency-Key, hub transport allowed origins; no production API or secrets. |
| Security/data | IDOR and role checks, no PII/credentials in UI store/URLs/logs/event payload, parameterized queries/rate bounds, no XSS via notes/name, unauthorized mutation denied; no fake role/guard bypass. |

Capture actual request counts/status codes and redacted evidence; differentiate forced transport/UI error mocks from real backend negative responses. No unobserved claim that "all messages delivered". Correct in-scope reproducible issues and rerun affected plus full applicable regression suite.

## 10. Build, unit and regression gates

Run actual project commands based on current manifests/test projects:
- .NET Release build with actual warnings/errors, full xUnit suite twice where feasible, focused Launch07 aggregate/security/edge tests and prior critical auth/OTP/customer/ticket/financial regression scenarios.
- Angular SCMS full Vitest/unit suite, focused summary/filter and live lifecycle tests, actual production build, lint/type checks if available. Verify no new NG0100, no new warnings or auth/caching regressions, note existing NG8102/NG8107 if still present.
- React existing test/lint/type/build commands, focused idempotency/time/receipt/WhatsApp cases in supported test harness, actual production build and browser E2E. Do not add unrelated toolchains or claim non-existent tests passed.
- Full real four-tier browser journey, multi-role contexts, failure/retry, reconnect, mobile/desktop viewports and safety. Use current test architecture and report actual commands, execution times, exit codes, counts and failures. Prior counts are baseline history only.
- Existing unrelated internal workflows smoke/regression: staff login/roles/dashboard, customer/bicycle, service catalogue, ticket intake/inspection/completion/history/lock, invoice/parts/inventory/accounts/report access, existing portal/auth/OTP disabled behavior and old demo/appointment contracts. Use existing synthetic regression fixtures; no unrelated changes.

Individual results PASS / FAIL / NOT RUN / BLOCKED. Do not mark skipped tests as PASS, claim no errors if known warnings/external traffic, or declare security based on mocks/build only. For any failed test, record reproduction, root cause, approved scoped change, retest evidence and remaining impact. Do not bypass mandatory test by marking expected failure unless justified and owner approved; release-blocking gaps remain NO-GO.

## 11. Design, accessibility and photography verification

Preserve exact existing FreeWheel Factory React design, brand colors/type, hero media/animations, service package content, navigation style and booking steps, plus native Angular/PrimeNG layout/theme/status badges/screens. Changes limited to approved summary/filter and reproducible bug fixes; no redesign/global CSS reset. Verify existing route gating and deferred source retained.

Capture matched screenshots/screens at 1440x900, 768x1024, 390x844 and 320px/narrow breakpoint as meaningful:
- React Home, Services, mobile menu, booking steps/validation/loading, actual receipt/WhatsApp fallback.
- Angular dashboard/menu, new Service Bookings summary/paging/filter, detail/history/confirm/cancel, registration return flow, live bell/toast/sound control and manual contact buttons.
Inspect readability, keyboard/focus/label/dialog, touch target, scroll/overflow, image/media loading, no clipped controls or hero regression. Measure document root scrollWidth/clientWidth and preserve Launch 05 0px Services root overflow at all reported widths; no blanket html/body overflow masking. Distinguish intentional changes and pre-existing baseline from new regressions. Do not certify visual parity without matched evidence.

**Photography owner decision:** Continue testing with original fallbacks, photos pending. Verify 20 prepared slots/asset manifest (actual current inventory), no broken images/cropped placeholders or fake real workshop photos. Do not add stock/AI images or invent assets. Deliver pending approved asset list and integration instructions; actual photo completion and final client visual acceptance remain pending. Re-verify visuals after owner supplies approved photos before release.

## 12. Client UAT package — client must actually approve

Generate a practical Markdown UAT checklist/report under actual launch documentation folder (e.g. launch-07-client-uat-checklist.md), with version, date/time IST, isolated local environment/use instructions and synthetic test data guidance. Provide safe way for owner to demonstrate local stack without exposing credentials/PII. Do not deploy staging or open public network without approval. No actual messaging/call in UAT unless separately explicitly authorized; verify link destination/prepared message using intercepted/synthetic data otherwise.

Use checklist format with fields: case ID, role/person, test steps, expected result, actual result, PASS/FAIL/NOT RUN/BLOCKED, screenshot/evidence, issue ID, tester initials/date, retest status. Prefill expectations only; client actual result/approval fields remain blank until real sign-off.

| Case | Client UAT scenario and acceptance |
|---|---|
| UAT-01 | Home and Services on desktop/mobile; images/fallbacks, logo/layout, no deferred pages reachable. Actual photos flagged pending. |
| UAT-02 | Book a Service hero and package CTA, correct service preselection and all 17 choices. |
| UAT-03 | Full guest booking, exact date/time IST, no OTP, clear Pending receipt and correct reference. |
| UAT-04 | Optional email/address/model/issues can be omitted; invalid required inputs and past time handled. |
| UAT-05 | Repeat/uncertain submission guidance; retry same logical request not duplicate; actual receipt remains accurate. |
| UAT-06 | Prepared WhatsApp message opens/attempts after successful receipt, fallback button, customer must press Send; actual external sending NOT TESTED without authorization. |
| UAT-07 | Connected same-center staff see live alert; Admin/Manager details available, Technician generic only; offline alerts not replayed, queue still contains saved requests. |
| UAT-08 | Summary totals and filters, Pending default, paging/search/date; In Progress/Completed reflect actual service. |
| UAT-09 | Staff opens actual booking detail, sees contact/bicycle/service/date/time/history; manual call/WhatsApp controls verified without actual send. |
| UAT-10 | Staff manually confirms or cancels with mandatory reason; history and state update. |
| UAT-11 | Existing customer/bicycle registration/linking; no automatic fake entity creation; existing role restrictions respected. |
| UAT-12 | Manual ticket creation upon simulated bicycle arrival, link, existing progression and completed state; summary update. |
| UAT-13 | Existing SCMS navigation/workshop functions unaffected, staff roles and center restrictions honored. |
| UAT-14 | Lost connection/reload, notification/session sound behavior, popup blocker fallback, appropriate error messages and no false confirmation. |
| UAT-15 | Approved real photographs inserted and verified in final website (BLOCKED until client assets supplied). |
| UAT-16 | Client agrees live-only notification limitation/offline behavior, manual WhatsApp sender/account and Send, no automatic confirmation; final approval recorded. |

Create defect log with severity (critical/high/medium/low), reproducible steps, affected requirement, owner, fix, retest, remaining risk. Critical security/data loss/incorrect booking/cross-center/duplicate/false receipt/regression defects prevent release. High launch-blocking defects must be resolved; any remaining lower-risk item requires explicit documented client/owner acceptance and cannot override mandatory security/data integrity. No self-signoff, no fictional client names/dates or unverified acceptance.

Provide sign-off block: Client/UAT tester, actual test date/version, covered cases, acceptance or rejection, unresolved defects/risks accepted explicitly, photography approval, live-only/WhatsApp limitations acknowledged, project owner approval and next action. If client not yet tested, report UAT PENDING CLIENT SIGN-OFF and provide checklist ready to execute. Do not treat engineering test as UAT signoff. Do not delay technical verification waiting for assets.

## 13. Release readiness certification and Launch 08 handoff (documentation only)

Prepare a release-readiness report with separate verdicts for local engineering, client acceptance, asset readiness, deployment plan and production authorization. No production inspection/query, webhook, messaging or deployment. State actual local evidence and production unknowns.

Include:
- Current repository branches/HEAD/dirty status and exact launch scope changed files; propose release version/tag/commit sequence only, no commits/pushes/tags.
- Actual existing migration 20261226_01_R631_ServiceBookingRequests.sql and tracking/checksum, local forward/duplicate guard/restore evidence, production migration pending separately approved; no new migration authorized here.
- Redacted required environment keys for existing API/Angular/React, actual API base, CORS origins/HTTPS, JWT config, database config, PORT as relevant, VITE_WORKSHOP_WHATSAPP_NUMBER owner-supplied, WhatsApp/OTP disabled defaults; never secrets or guessed URLs. Document build-time vs runtime config and required origin values to confirm in Launch 08.
- SignalR hub WSS/HTTPS/transport, reverse-proxy/hosting compatibility, single-instance in-memory group assumption, actual hosting topology must be checked later with approval. No external managed backplane/paid service without explicit decision.
- Deployment ordering, migration compatibility, SPA redirects, environment separation, existing SCMS and React release scope, external telemetry/privacy considerations, controlled production smoke test proposal using synthetic approved request, safe cleanup and separate approval (not executed).
- Backup/restore and rollback plan with explicit warning reverse migration would delete new booking data; favor safe app rollback/forward-compatible schema and protected data, production restore only with authorized decision. Rollback triggers/owners and post-launch monitoring of errors, booking queue, notification connectivity, no unsupported offline alert guarantee.
- Actual approved business phone number and photo assets needed from owner (never configure a guessed number or share secrets); optional real WhatsApp/call smoke test requires separate approval and verified recipient. Client UAT signoff needed.
- Known limitations: memory-only idempotency retry across refresh, D07 offline/no replay and single-process assumption, popup blockers/manual Send, Manager Admin-only linked pages, no staff appointment endpoints, no automatic confirmation. If summary/effective filter gap remains unresolved, report explicit status/approval and release impact. Do not silently carry forward mandatory failing security or data integrity.

### Release gates

| Gate | Required verdict evidence |
|---|---|
| Effective-status summary/filter | GO if real aggregate, compatible old contract, scoped counts/filters and Angular integration verified; conditional/no-go if gaps. |
| Backend migration/edge/regression | GO only with real local current evidence, compatible schema and actual tests; production migration not executed. |
| Real cross-stack booking | GO if all critical persistence, duplicate, auth, manual lifecycle and error cases verified. |
| SignalR security & lifecycle | GO only with real connectivity/center/role and active-connection revocation/expiry tests; unresolved leak = NO-GO. |
| WhatsApp/phone handoff | GO link behavior only; actual message/call NOT AUTHORIZED/NOT TESTED unless separately approved. |
| Visual/accessibility | GO for tested existing fallbacks and design; actual photography PENDING CLIENT ASSETS. |
| Client UAT | GO only when actual client signoff/evidence available, otherwise PENDING CLIENT SIGN-OFF. |
| Local engineering readiness | GO / CONDITIONAL GO / NO-GO with scope and blockers. |
| Production deployment | NO-GO / NOT AUTHORIZED at Launch 07, even if all local tests pass. |

Do not use completion percentage or target date to imply release approval. Recommend Launch 08 planning only after owner has reviewed report and approvals/remaining blockers; no automatic prod operations.

## 14. Mandatory master roadmap and decision register maintenance

Read actual master IMPLEMENTATION-ROADMAP.md and all approved launch specs/decision register before work. Preserve baseline and prior execution entries. Append a dated decision amendment: owner authorizes summary endpoint/global effective-status filtering and continued fallback testing/photos pending, referencing D17/D09; preserve D07 approved live-only and D01–D20. Mark technical conventions/limitations separately.

Append dated Launch 07 execution log with:
- Approved scope, actual date/time IST, source roots/branches/HEAD, baseline and actual files changed.
- Actual summary/filter contract/mapping/query approach/request count and compatibility; any scoped bug fixes and evidence.
- Local environment/migration/checksum/restore, test commands/counts/results, counter/rate/restart/SignalR security edge results, real four-tier journey, visual measurements/screenshots and known limits.
- Client UAT checklist/report path, actual client testing status, photo asset gate, pending decisions and release readiness verdicts.
- No production/Neon access, real messages/calls, commits/pushes/deployment, preserved existing contracts/design.
- Next action Launch 08 only after owner approval, required prerequisites and rollback/deployment planning documentation.

Verify both append operations by reading back actual entries; report exact paths. If documentation access/write permission blocked, return ready-to-append text rather than falsely claim saved changes. No overwriting prior logs, no marking client/production as approved.

## 15. Final deliverable and mandatory stop

Return an evidence-based Markdown implementation/release report:
1. Executive summary and gate table, actual approved scope and latest decisions.
2. Actual workspace/source inventory, baseline state, API/DTO and effective-state mapping.
3. Summary endpoint/effective filtering implementation, SQL/paging/role/compatibility proof, Angular request-count and visual evidence.
4. Isolated DB/runtime and existing migration rehearsal/restore evidence, actual no-production safeguards.
5. Full backend/Angular/React builds/tests, real browser cross-stack scenarios, edge and repeat-run coverage, SignalR active-auth security and reconnect results, no duplicate events or fake success.
6. Visual/accessibility and photo status, before/after evidence, actual files changed and scoped defects fixed.
7. Client UAT checklist/report and defect register with actual vs pending sign-off (not fabricated).
8. Release readiness certificate, deployment prerequisites/rollback plan, known limitations and unresolved blockers, actual documentation paths.
9. Decision/roadmap maintenance readback, unchanged protected apps/contracts/schema and no unauthorized actions.
10. Explicit mandatory stop and recommended next action.

Deliverable artifacts may be saved in existing launch docs directory where authorized: actual implementation report, API contract handoff update, client UAT checklist/defect log, release-readiness/rollback preflight note and redacted test evidence. Do not overwrite prior historical reports.

STOP after reporting. Do not perform Launch 08, connect to production/Neon, send real messages/calls, activate billing/providers, commit, push or deploy. Launch 07 is locally complete only if required scoped implementation/tests and actual evidence are satisfactory; client acceptance/photography/production release may remain pending. If any critical gate fails, mark NO-GO and obtain owner direction rather than proceeding. The 01 January 2027 launch target does not override data integrity, security, UAT or release approvals.
