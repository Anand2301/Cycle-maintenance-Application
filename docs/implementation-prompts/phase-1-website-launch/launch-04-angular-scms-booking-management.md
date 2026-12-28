# Launch 04 — Angular SCMS Service Booking Management

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 26 December 2026 (IST)  
**Target launch:** 01 January 2027 (IST)  
**Execution type:** Scoped Angular / PrimeNG implementation with real isolated .NET / PostgreSQL integration verification  
**Prerequisites:** Launch 01 audit, Launch 02 public website preparation, Launch 03 backend implementation report, approved owner authorization for Launch 04  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md, launch-03-api-contract-handoff.md, Launch 01–03 reports, existing approved specifications and master IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 04 only. Do not proceed to Launch 05, Launch 06, production migration, commits, pushes or deployment automatically.

## 1. Objective

Integrate the existing five Launch 03 service booking APIs into the existing internal Angular Service Centre Management System (SCMS). Authorized Admin and Manager staff must be able to view persisted website service requests, review complete details and history, manually confirm or cancel requests, and explicitly link existing, verified customers, bicycles, optional appointments and manually created service tickets.

Implement a navigation entry labeled **Service Bookings**, status summary cards with a server-paginated list, default Pending-first view and a dedicated booking detail page. Reuse existing Angular registration and ticket intake screens instead of building duplicate CRUD workflows. Preserve the existing Angular/PrimeNG design, role rules and all existing application functionality. React public website and its interim disabled submission remain unchanged until Launch 05.

Booking requests are not automatically confirmed appointments. Do not create customers, bicycles, appointments or tickets on guest submission or confirmation. Staff review availability, communicate manually by phone/WhatsApp, verify customer and bicycle, and manually create ticket only when bicycle arrives. Launch 06 owns the approved notification mechanism and final manual contact action integration; D07 is explicitly pending client discussion.

## 2. Approved decisions and dated amendment

Read the actual existing decision register in the workspace first. Preserve D01–D15 and append only dated decisions/amendments; do not overwrite prior records.

| ID | Binding approved decision |
|---|---|
| D01 | Separate ServiceBookingRequests intake table; preserve DemoRequests and existing Appointments integrity. |
| D02 | Exact preferred appointment date/time, interpreted in Asia/Kolkata; not a reserved slot. |
| D03 | Additional issues/complaints optional. |
| D04 | Email and address both optional. |
| D05 | Existing 17 website package identifiers; server-derived persisted name snapshot. |
| D06 | Staff booking operations available to Admin and Manager only, subject to actual backend service-center scope and authorization. |
| D07 | **PENDING CLIENT DISCUSSION.** No approved notification channel, polling interval, live push, unread/read model, notification storage or provider. |
| D08 | Public React Home / Services / booking flow only; deferred navigation hidden and direct routes redirect to Home. Preserve Launch 02. |
| D09 | Prepare existing public photo slots and integrate approved client photos later. No image work in this phase. |
| D10 | Phone call or manual WhatsApp confirmation by staff; no automatic confirmation or messages. |
| D11 | Future preferred date/time only; staff manually checks availability. No invented business-hour, holiday, lead-time, increment or slot-capacity policies. |
| D12 | Cancellation reason mandatory, nonblank and bounded (Launch 03 reports <= 500 characters); backend audit actor/time and history preserved. |
| D13 | Staff manually registers or links customer; no automatic registration from guest details. Reuse existing bicycle workflows as applicable. |
| D14 | Staff manually creates ticket when bicycle arrives; existing ticket lifecycle determines effective In Progress / Completed status. |
| D15 | **Approved clarification:** FWF-YYYYMMDD-XXXX uses booking creation date in IST, not preferred appointment date. Preserve existing Launch 03 atomic four-digit daily counter, no hardcoded date. |

Record the following additional owner-approved UI decisions dated 26 December 2026 (IST) as D16–D20 (if IDs are already occupied in the actual register, preserve numbering/history and use nonconflicting dated IDs with cross-reference).

| ID | Approved decision | Implementation consequence |
|---|---|---|
| D16 | Navigation label: Service Bookings | Reuse SCMS sidebar/menu conventions; Admin and Manager only. |
| D17 | Status summary cards and paginated booking list | Use genuine authorized server-derived counts and bounded pagination. Never fabricate counts or aggregate only a loaded page as global totals. |
| D18 | Default list: Pending bookings first | Start with Pending filter/queue if existing server contract cannot sort Pending first across all records. Provide explicit All/other status filters. Do not pretend a client page-only reorder is global pending-first sorting. |
| D19 | Dedicated booking detail page | Reuse existing page/header/breadcrumb layout and direct route; not a drawer/dialog replacing details. |
| D20 | Reuse existing customer and bicycle registration screens and link records | Explicit staff navigation and linking with verified existing IDs; no new duplicate forms or auto-registration. |

These decisions supersede earlier provisional UI suggestions. Backend reference format clarification requires no code/schema change if actual Launch 03 implementation already matches it. No production authorization is granted.

## 3. Mandatory workspace discovery and baseline

Before any code edits:
1. Locate actual CycleMaintenance.code-workspace, repository instructions and project roots. SCMS historically /Users/shyamsv/Desktop/cycle, branch resetpassword, HEAD fc90d0c; React freewheel-development/freewheel-frontend-demo; Angular bicycle-service reference; .NET Cycle-maintenance-Application. Verify current branches, HEADs and existing dirty/untracked work. Do not assume paths/versions are unchanged. Preserve all owner changes including uncommitted Launch 03 and Phase 18.1 code.
2. Read the master roadmap (historically docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md in backend repository), launch baseline, updated decision register, Launch 01–03 reports, actual launch-03-api-contract-handoff.md, approved specifications, relevant Phase 03.2/03.3/09.x/14/16/17 records. If handoff missing, trace real backend endpoint DTOs and report missing artifact. Never invent request properties or response shapes.
3. Inspect Angular version/package manager (historically Angular 20 / PrimeNG 20 / Tailwind), routing, standalone component conventions, shell/sidebar/topbar, auth guards/role constants, CurrentUser/Auth services, HttpClient interceptors, runtime /config.json and AppConfigService, existing services/types, paging/search/filter patterns, SessionCacheService, error/toast/confirmation components, testing conventions and styles.
4. Inspect previously reported mock appointment UI: app.routes.ts commented /appointments and /appointments/new, appointments-list.component.ts using CycleDataService, unused DemoService. Verify actual current use. Do not wire fake appointments or legacy demo requests to website bookings. Assess reuse of presentation only where compatible. Preserve mock/reference code if still used elsewhere; do not re-enable unsupported mock create page.
5. Inspect real existing customer and bicycle create/list/detail/edit/lookup screens and their route parameters, validation including mandatory bicycle serial number, customer/bicycle ownership and soft deactivation. Inspect existing ticket create/intake/detail and actual role restrictions. Identify whether existing appointment staff creation is available (Launch 01 reported no real staff appointment endpoints). Do not fabricate a workflow around unavailable backend operations.
6. Read backend ServiceBookingCatalog.cs, ServiceBookingEndpoints.cs, migration 20261226_01_R631_ServiceBookingRequests.sql, xUnit Launch03ServiceBookingTests.cs and actual OpenAPI/DTOs from isolated runtime. Verify current real types, paging metadata, status filtering semantics (stored vs effective), sort, RowVersion, link invariants, confirmation fields, error codes, role/center scope and counts capability. Record actual source paths and line references.
7. Establish baseline Angular lint/type-check/test/build using actual installed project commands. Capture representative current SCMS screenshots (dashboard, customer/bicycle/ticket list/details and sidebar) at desktop/tablet/mobile sizes. No production API requests. Verify safe local configuration before starting any application that can make network requests.

Produce a concise baseline inventory, mapping of navigation/route files, UI component reuse, existing API/DTO fields, allowed role/scope rules and expected changes. Report conflicts and stop affected work if integration would require breaking a backend contract or unrelated role/security change.

## 4. Implementation boundaries

### Authorized
- Existing internal Angular SCMS source code: narrowly scoped service booking module/components, route/guard/nav additions, typed API client, view models, shared components only when necessary, explicit reuse of existing registration/ticket screens and safe return navigation, Angular tests and scoped local test configuration.
- Read-only source inspection of actual .NET API, PostgreSQL migrations and React/Angular public references.
- Disposable loopback PostgreSQL 16 and local .NET/Angular runtime for integration testing. Apply existing approved Launch 03 migration only to disposable database using actual migration tracking. No new schema design or migration in this phase.
- Scoped handoff/testing documentation, dated decision register amendment and mandatory master roadmap updates.

### Prohibited
- Production/Neon access or connection/DNS tests, real DB backup/query/mutation, production API traffic, hosted config changes, live customer data, real email/SMS/WhatsApp/phone calls, provider activation, commits, pushes, deployments and destructive Git actions.
- Modifications to .NET backend source, existing migration files, database schema, React public application, bicycle-service reference, customer portal, auth policy, accounting/inventory/billing logic or global CSS/design. Backend contract gap must be reported for owner approval, not silently patched.
- New parallel dashboard/application, duplicate customer/bicycle/ticket registration logic, automatic creation/confirmation, automatic appointment slot booking, booking deletion, unsupported cancellation or reopening, new notification mechanism or recurring polling. Do not add signalr, badges implying unread notifications, external provider or notification table/API.
- Unrelated refactoring, dependency upgrades, global formatting, bypassing guards or injecting fabricated user identities in production source. Synthetic fixtures only in local tests.

If meaningful implementation cannot proceed without a backend change (for example global status counts unavailable), isolate the affected feature, report exact gap with minimal proposed compatible solution, ask for separate approval and continue independent work safely. No fake API or fabricated success.

## 5. Actual Launch 03 API contract reconciliation

The supplied Launch 03 report states the following contracts. Use actual handoff/source and isolated Swagger/runtime as authority for exact field names, enums, shapes, error wrappers, version type, request/response status codes and optionality.

| Method | Implemented route | Behavior reported |
|---|---|---|
| POST | /api/service-bookings | Guest creation, InquiryPolicy 10/15m/IP, Idempotency-Key 8..100 chars; 201 new, 200 identical replay, 409 conflict; resolves active MAIN center server-side. For isolated test fixtures only in Launch 04. |
| GET | /api/service-bookings | Admin/Manager scoped paginated list, pageSize <= 100, status/serviceCenterId/fromDate/toDate/search filters; returns effectiveStatus. |
| GET | /api/service-bookings/{id} | Scoped detail incl. linked IDs and chronological history; cross-center 404 as reported. |
| PATCH | /api/service-bookings/{id}/status | Admin/Manager, expectedRowVersion, manual Confirmed/Cancelled; nonblank reason <=500 on cancellation; stale version and active-ticket cancellation conflict. |
| POST | /api/service-bookings/{id}/link | Admin/Manager, expectedRowVersion, explicit verified customerId/cycleId/appointmentId/ticketId; ownership consistency and idempotency. |

Do not implement a separate history endpoint: detail already returns history. Do not invent dashboard counts, slot availability, appointment create, notification or status transition endpoints. Preserve the old /api/demo-requests and /api/client/appointments contracts. Staff create customer/bicycle/ticket through existing separately authorized APIs, not POST /api/service-bookings. Public submit is fixture-only in this phase; UI is not another public booking form.

Build typed interfaces from actual DTOs rather than copying guessed JSON. Document actual list paging fields, response metadata, status filter behavior, sort, all effective status values, exact TimeOnly format (report indicated HH:mm:ss), nullable optional fields, history event structure, link request and status/confirmation fields from source. Check whether serviceCenterId filter requests scope within authorized access, not unrestricted tenant selection. Preserve enum labels and canonical IDs (UUID vs string as actual); use expectedRowVersion without converting to a different type or deriving locally.

For D15, show the reference exactly as returned; do not generate/parse it to determine preferred date or regenerate on UI. A reference prefix date is creation date IST. Use server-generated snapshot package name rather than recomputing with current catalogue.

## 6. Angular architecture and typed integration

Use existing Angular standalone component, routing and state conventions. Suggested feature organization (adapt actual conventions, do not create parallel layers):
- Service booking models/DTO and typed ServiceBookingService (inject HttpClient and existing AppConfigService/API base helper).
- List component and dedicated detail component; optional small scoped presentation/filter component only where useful.
- Feature route definitions, role guard integration and sidebar/menu metadata.
- Focused Vitest/Angular specs and Playwright integration scenarios using actual existing test harness.

Use existing interceptor/auth/401 logout handling and runtime config; no hardcoded API URL/credentials, new token store, separate JWT parser or duplicative HttpClient architecture. Normalize base URL using current project conventions, avoid double /api/trailing slash issues; use HttpParams with proper encoding for filters/route params. Cancellation of superseded list/search/route requests (e.g., switchMap or existing equivalent), takeUntilDestroyed or existing lifecycle approach, bounded debounce and page reset on filter/search change. Avoid NG0100, stale race condition, subscription leaks and unnecessary repeated GETs. Preserve existing loading/error state conventions, retries only for safe reads; mutations must not be blindly auto-retried.

Use one actual service per feature, avoid duplicating contract logic across list/detail. Reuse existing auth/session scoped cache where appropriate, but booking list/detail are operational data; ensure invalidation after mutations/registration or logout/center/identity change. Do not persist guest PII, booking notes or auth data in localStorage/sessionStorage beyond existing auth mechanisms. Avoid unbounded caches and cross-user shared replay. If existing cache is used, scope keys to identity, role/center/filter/paging and invalidate correctly. Manual refresh must fetch fresh data. Clear stale data on 401/403 or cross-center identity switch.

## 7. Navigation, routes and access

Implement internal sidebar/menu label **Service Bookings** in the appropriate workshop operations section using existing menu, icon, typography and responsive behavior. Only users with actual Admin/Manager role and backend authorized workshop scope should see it. Preserve existing client portal, staff roles, dashboard/accounting permissions and unrelated routes.

Proposed paths: /service-bookings and /service-bookings/:id under existing protected layout (or actual existing route convention). Use current route guards and role metadata consistently for parent and direct detail child paths. If /appointments is currently a commented mock, reuse its presentation only if appropriate; do not expose a competing mock list, fake new appointment route or duplicate navigation. Choose stable actual route paths and document them. Do not redirect or break an existing live staff route without approval. No public access or route bypass via browser refresh, direct URL, manual query params or role change. UI guards supplement, never replace, backend access checks.

Support direct details deep links, browser refresh, back navigation, breadcrumbs and mobile menu. If role/center scope changes while viewing a detail, clear old sensitive data and rely on backend check. Treat 404/not accessible uniformly without leaking booking existence. Use safe internal routing and allowlisted return target when navigating to existing registration/ticket workflows; do not accept arbitrary external return URL.

## 8. Service Bookings overview — summary cards and paginated list

### 8.1 Required overview
Use the existing SCMS design system (PrimeNG cards, table, toolbar, paginator, form fields, badge severity, spacing and responsive patterns), not a new dashboard style.

- Title Service Bookings; status summary cards Pending, Confirmed, In Progress, Completed and Cancelled where supported by actual effective status semantics.
- Default Pending view, newest first within Pending according to documented server ordering. Pending must be the first queue/filter shown. All and other statuses accessible with clear active filter. If backend supports globally pending-first order, use it; otherwise default status=Pending, offer All, and document semantics. Never reorder a single page as though entire dataset is sorted.
- Paged list columns: booking reference, customer name, mobile where authorized/appropriate, website package snapshot, requested date/time, effective status and action View Details. Optional agreed date/time/source/creation time only where useful. Do not clutter table with address/notes; detail owns complete information.
- Use existing responsive table/card pattern; compact mobile layout with readable labels, clear actions and usable paging. Do not redesign global shell.
- Empty states distinguish no bookings vs no matching filter; loading skeleton/spinner and meaningful error retry. No test placeholder or mocked demo data in runtime.

### 8.2 Accurate status summary counts — mandatory contract gate
Inspect actual API response and existing staff dashboard/query endpoints for scoped aggregate counts. Prefer one supported response with real counts. Do not claim status counts from page length, local guesses, static sample data or fetching an unbounded list. Cards must show exact semantics (overall authorized center scope or clearly labeled current filter/date/search scope).

If no aggregate response exists, evaluate existing GET /api/service-bookings with supported status filter and pageSize=1 and real total metadata for each count; only if semantics include effective In Progress/Completed and bounded counts are correct. Prefer reuse of default Pending total where possible, a small bounded parallel fetch only as justified, no double fetch per change, no recurring polling, no N+1 per row, and cache/invalidate only within current authorized identity/center. Report measured number of requests and trade-off; user's earlier preference is avoiding excessive GET calls for small cards. Do not treat an unsupported status filter as a valid zero count. If trustworthy counts cannot be obtained using existing contracts (especially stored vs effective state), show honest unavailable state, document specific backend gap and proposed minimal aggregate enhancement, request owner approval before backend work. Summary-card completion remains CONDITIONAL until real counts verified. Do not silently implement backend changes.

Cards can select supported status filter if it improves navigation; keep active state accessible and avoid duplicate state changes. A count is operational queue data, not unread notification or automatic alert.

### 8.3 Filters, search and paging
Use actual server list filter field names and types: status, serviceCenterId if within permitted scope, fromDate, toDate, search, page/pageSize as verified. Use canonical default page size 20 if contract/UI convention matches; never exceed actual backend max 100. Filter statuses must map real semantics; show only supported filter operations. If effective states cannot be filtered globally, disclose limitation rather than locally filtering one page. Search supported reference/name/phone per actual backend, bounded input/debounce; encode properly; do not put PII search terms into browser URL/shareable links unless existing approved convention explicitly permits it, prefer in-memory state. Validate date range per actual backend rules, explain whether filters apply to created/preferred date, do not invent meaning. Keep page stable when returning from detail when practical; reset on filter changes; handle last-page shrink after status change. Cancel stale requests, ignore out-of-order results. Manual refresh only, no 30-second interval or automatic polling. Initial navigation and post-mutation refresh permitted and expected.

## 9. Dedicated booking detail page

Use existing detail-page shell, breadcrumbs/header, cards/sections, responsive form styles and buttons. Fetch detail from actual GET /api/service-bookings/{id}; no list-derived fake detail. Show loading, not-found/forbidden (according to actual API), transient failure/retry and error handling. Do not render stale detail after route ID changes.

Display:
- Booking reference, source, stored/effective status, creation time and last update if supported.
- Full contact fields: name, normalized phone, optional email/address; absent optional values shown as not provided, not malformed placeholders.
- Bicycle type, optional brand/model, package code and trusted name snapshot, optional additional issues (render plain text safely; do not use unsafe innerHTML).
- Original preferred date and exact time, and manually agreed date/time if backend provides it. Label as requested vs confirmed clearly. Preferred time does not represent reserved capacity. Do not replace original preference with confirmation.
- Linked customer, cycle/bicycle, optional appointment and ticket IDs/details/navigation using actual authorized lookup APIs/screens. Avoid N+1 detail requests or unbounded lookups; show IDs/reference from detail if names require unsupported lookups. Do not expose linked data outside staff authorization.
- Chronological immutable status/link history returned from detail; actor, time, event, old/new values and cancellation reason where provided. Preserve server order or safe chronological display; do not invent audit data. Do not build separate history endpoint or mutate history.
- State-aware actions: Refresh, Confirm, Cancel, Link verified records, navigate to existing registration/intake as allowed. Terminal/locked/incompatible conditions reflect backend rules; never let UI override.

Use date formatting that respects DATE/TIME without interpreting local preferred times as UTC. Parse dates/times as local calendar/time components per contract (Launch 03 reported TimeOnly HH:mm:ss), format to user-friendly IST display. Convert actual UTC timestamps to Asia/Kolkata explicitly; avoid browser-dependent offset or date shift. Confirm D15 reference date is creation IST even if preferred date differs.

Do not perform automatic contact on entering details or clicking Confirm. Display existing contact details so staff can manually call/WhatsApp outside application. A copy-phone action may reuse existing safe UI if available. The final staff-initiated contact integration is Launch 06; no real calls/messages, automatic opening, new outbound transport or notification mechanism in this phase. If an existing staff contact link is reused without new messaging behavior, verify it is user initiated and test only generated target, intercept navigation, never send.

## 10. Manual confirmation/cancellation and concurrency

Use actual PATCH /api/service-bookings/{id}/status DTO. Include expectedRowVersion from most recent server detail, not hardcoded or generated client-side. Verify exact casing/allowed fields, including agreed date/time if supported. Do not invent fields or require unsupported state.
- Confirm only explicit staff action after staff has reviewed availability and contacted customer manually. Show clear confirmation dialog/form using existing PrimeNG patterns; no automatic confirm, no reservation claim, no guest creation and no ticket/appointment creation as side effect. Preserve original preference; use actual contract to capture agreed date/time if supported. Respect backend validation and do not add unapproved business-hour restrictions.
- Cancel only allowed states according to backend. Require trimmed nonblank reason <=500 characters as verified; disable invalid submission, enforce form validation and server validation. Show confirmation before cancellation; display cancelled state and reason/history after success. Never cancel a linked active ticket by bypassing backend conflict.
- In Progress / Completed are effective service states derived from linked canonical ticket status, not arbitrary buttons/status dropdown. Do not allow direct PATCH to those states or staff UI changes to ticket status from booking detail. No reopen, delete, forced status, automatic conversion or financial operations.
- Disable mutation buttons while in flight, prevent double submissions, preserve input on recoverable validation/error, do not report success before response. On success refetch actual detail and invalidate/refetch relevant list/count state. Avoid optimistic terminal status or manual RowVersion increments.
- On 409 stale row version/state conflict, present informative message, reload latest detail, preserve entered reason only as draft where safe, require explicit review and resubmission; no automatic replay. On linked active ticket conflict, display backend safe reason and retain existing state. Handle 400 validation, 401/403, 404, 429, network, 5xx without losing appropriate form state or leaking SQL/PII.
- For concurrency/effective-state changes, backend remains authority. UI hides/disables invalid actions as convenience, never security boundary. Test direct unauthorized calls separately through isolated harness.

## 11. Manual customer, bicycle, appointment and ticket linkage

**D13/D14/D20:** use existing registration screens and existing authorized API flows; do not create new embedded customer/bicycle CRUD forms, duplicate models or automatically create records from guest booking data.

### 11.1 Customer selection/registration
- Provide explicit Link Existing Customer action using existing authorized customer search/list or bounded typeahead if already available. Reuse current API/search components, do not download entire customer catalogue. Name/phone matching is only a suggestion and staff must verify identity; never auto-link by phone or silently merge.
- Provide explicit Register Customer navigation to existing customer create screen. Pass only safe booking ID context via approved internal routing/state; avoid raw PII in URL/query string and persistent storage. If existing create screen supports optional authorized prefill, show staff-editable fields and verify before user saves, never auto-submit or bypass validation. Do not force UX redesign; manual entry is acceptable.
- Return to authorized original booking detail after explicit save/cancel, retain context safely, refresh latest detail and let staff select or explicitly link created customer ID. If existing screen cannot return ID, use existing search/select workflow rather than changing contract or duplicating form. Avoid redirect loops/open redirects. Confirm staff role may use existing creation endpoint; if Manager is not permitted, report gap rather than widening global permission.
- Use actual POST /api/service-bookings/{id}/link request and expectedRowVersion. Repeated identical link safe per backend. Handle existing different link conflict; no silent replacement/unlink policy approved. Do not create fake customer to enable required relationships.

### 11.2 Bicycle selection/registration
- After verified customer association, show only matching authorized customer bicycle records using existing endpoint/list. Use existing bicycle registration screen with verified customer context if supported. Respect mandatory brand/model/serial number and existing business rules; guest bicycle type/model are not enough to invent serial number. Staff enters required details when available and explicitly saves.
- Return to booking and explicitly link correct cycleId with backend ownership/center checks. No creation on guest submit, confirm or while merely viewing. Reject mismatches and already linked conflicts; refresh details. Never loosen bicycle validation or expose other customer's bikes.

### 11.3 Operational appointment
- Guest booking request confirmation is not an operational Appointments row. If actual existing appointment route/API supports staff-created appointment and its reuse is authorized, allow navigation/link to already-existing valid appointment via explicit staff decision. Verify matching customer/cycle/center and actual ownership/status rules. No automatic appointment creation, no slot guarantee, no fake appointment row or reactivation of commented mock appointments UI.
- Launch 01 reported no staff appointment management endpoint. If still missing, report precise dependency/limitations; do not implement a new appointment endpoint in Launch 04. Booking confirmation and customer/bicycle/ticket workflow should proceed without dummy appointment, subject to actual backend requirements. Ask owner before changing operational relationship semantics.

### 11.4 Ticket intake and linking
- Staff manually creates service ticket only when bicycle physically arrives, through existing ticket creation/intake route and validation. Allow navigation with verified customer/cycle context if actual screen safely supports it. Reuse existing ticket flow, assignment, inspection and pricing rules; no service package automatically mapped to invoice/service charges, no ticket creation when clicking Confirm, no inferred catalogue ID.
- When ticket already created on arrival, staff explicitly selects/links it using allowed existing lookup/detail route and actual booking link endpoint, with latest expectedRowVersion. Check existing permissions, ownership and center consistency; no access to unrelated tickets. Do not offer silent replacement/unlink.
- Ticket workflow remains authority for actual service state. After staff uses existing ticket start/completion workflow, on return or manual refresh show backend effectiveStatus In Progress/Completed when provided. Do not manually mutate booking status to mimic ticket state. Preserve completion locks, service history, financial records and existing ticket permissions.
- Test explicit registration/linking and return paths end-to-end with synthetic data. If existing APIs prohibit required role action, expose honest limitation and request approval for separate change, never bypass roles.

### 11.5 Linking UX and security
Separate selection from commit; show chosen entity and require explicit action. Use existing authorized lookups; no unsupported backend search or cross-center list. Confirm expectedRowVersion and previous linked IDs before POST. On success reload actual detail/history and list/counts; on conflict present safe message, reload and reselect if needed. Repeated link must not create extra records. Avoid local optimistic linkage, unsafe URL interpolation or exposing unrelated IDs/data.

## 12. Notifications, security, reliability and design preservation

D07 is pending client discussion. Do not add notification polling, SignalR, unread indicators, alert badges based on pending count, notification API or provider messages. Status summary cards are queue metrics only. Manual refresh, normal navigation/reload and post-mutation invalidation are allowed. Preserve existing notification infrastructure unrelated to this module. No external communication or client OTP.

Security:
- Verify UI navigation and direct guards for Admin/Manager only; backend authorizes all calls and scoped entity lookups. Test unauthenticated, Technician, Customer and unauthorized center cases. Do not modify global auth policy, expiry, token versions, role management or use fake sessions in production code.
- Never log PII, bearer tokens, full HTTP payloads or guest notes. Safe error display. No unsafe HTML, arbitrary external redirects, persistent guest PII, unsafe clipboard feedback or exposing cross-tenant data. Use existing redaction/HTTP interceptor behavior; don't change it globally.
- Runtime /config.json or existing API base conventions must point to actual isolated local host during testing. Preserve existing CORS and production config, no wildcard origins or credentials bypass. If local CORS blocked, use approved isolated override only or document separate backend/config prerequisite; no production edits.
- Do not persist guest data in shared cache or use unbounded lists. Abort out-of-date requests, clear scope data on logout and identity/service-center changes, prevent stale mutation. Record actual request counts rather than unverified performance claims.

Visual preservation:
- Reuse existing Angular 20/PrimeNG 20 patterns after verifying versions; use existing layout, typography, brand palette, spacing, status badges, buttons, responsive breakpoints, breadcrumbs, forms, toast/confirm dialog. No new UI library, global theme change, redesigned dashboard/sidebar or global CSS reset.
- Existing SCMS pages and sidebar unchanged apart from scoped new nav and return context integration. Test desktop/tablet/mobile, keyboard/tab order, labels, dialog focus, table scrolling, mobile navigation and no unintended layout shift. Capture matched before/after screenshots of existing pages and new booking overview/detail at 1440x900, 768x1024 and 390x844 or actual comparable breakpoints, no real data. Verify no NG0100, uncaught JS errors or unrelated regression.
- Preserve React Launch 02 scope and existing reference app design; no frontend edits outside SCMS. Services horizontal overflow (previously 2px desktop/tablet, 13px mobile) remains Launch 05, actual client photography remains pending.

## 13. Isolated local integration and test plan

### 13.1 Environment setup
Use dedicated disposable local PostgreSQL 16 instance bound only to loopback with unique port/database and synthetic staff, centers, customer/bicycle/ticket fixtures. Reconstruct canonical local baseline and actual ordered migration set including 20261226_01_R631_ServiceBookingRequests.sql using real schema tracking; Launch 03 rehearsed 63 tables/13 migrations/19 protected accounts, verify actual local counts and schema versions rather than assuming live production state. Do not modify migrations, use production dumps, reuse real database or connect remotely. Confirm actual host/port/db/env before any start/test; preserve existing guards. No production access including read-only queries. Use actual .NET application on separate local port with disabled messaging providers and isolated Angular app/proxy/runtime config. Verify CORS and API base local only. Capture redacted environment evidence, test fixture strategy and cleanup only resources created in this phase.

Use public POST /api/service-bookings through actual local backend with synthetic data and unique idempotency keys to seed Pending bookings; do not require public React UI or bypass persistence. Prepare fixtures for Pending/Confirmed/Cancelled and linked ticket effective In Progress/Completed through authorized real service workflows or controlled database fixtures only when necessary; identify which is which. Use at least two authorized staff roles and two service centers for RBAC/IDOR tests, multiple pages and realistic date filters. Keep existing data/fixtures unaffected.

### 13.2 Angular automated tests
Use actual installed Angular test framework (historically Vitest; verify commands), add feature unit/component tests and integration coverage consistent with existing architecture. Test real DTO mapping/HttpParams, page defaults, filters, cancellation reason, rowVersion propagation, state/action rules, route guards, cache/refresh/identity safety, search cancellation, date/time display, null handling, failure/conflict behavior and navigation context. Mock only where appropriate for unit tests; real local HTTP/DB for E2E. Do not certify integration from mocks alone.

| Scenario | Required evidence |
|---|---|
| Public booking → persisted staff queue | Actual local POST, DB round-trip and Angular list/detail; display booking reference, all fields and Pending correctly |
| Navigation / RBAC | Admin and Manager allowed; Technician/Customer/anonymous blocked; direct list/detail and refresh; hidden nav not sole guard |
| Center scope / IDOR | Cross-center details, filters, confirm/cancel/link refused according to backend; no stale leaked data on role/scope/logout |
| Default queue and pagination | Pending default, All/status filters, correct server counts/ordering, pages >1, search/date boundaries, empty/error and stale requests |
| Summary cards | Verified server aggregate or bounded valid total metadata, accurate totals across multiple pages and effective status transitions; no invented totals |
| Detail and history | All required/optional fields, package snapshot, preferred/confirmed time, cancellation reason, null links, immutable ordered history and actual timezone handling |
| Confirmation | Explicit Admin/Manager action, current rowVersion, server persistence and history, no auto customer/bicycle/appointment/ticket or WhatsApp |
| Cancellation | Blank/whitespace/overlength reason rejected; valid cancel persisted; invalid/terminal or active linked-ticket conflicts handled without false success |
| Concurrency | Two authorized sessions load same version; one mutation succeeds, stale version rejected; refresh and explicit review; no auto replay |
| Manual customer/bicycle flow | Existing search/register routes, required serial validation, explicit selection/link after save, back/cancel context, owner/center mismatch rejected |
| Manual ticket flow | Create existing ticket on simulated arrival, explicitly link, effective state follows real existing ticket lifecycle, no automatic ticket/financial changes |
| Failures | 400/401/403/404/409/429/5xx/network as supported, safe messages, loading cleared, no false success; no real provider calls |
| Regression | Existing dashboard/customers/bicycles/tickets/menu/auth/accounting access unaffected, full applicable Angular suite, build/lint/type checks |
| Desktop/mobile | Direct navigation/reload, sidebar, overview/table/filter/paging, detail/actions/dialogs, no clipping/unintended visual regressions, no NG0100 |
| Security/performance | Bounded requests, no unbounded list/N+1/polling, no PII/token logs/storage, zero real messaging, measured actual request count where feasible |

Run full Angular regression suite, production build, applicable lint/type checks and Playwright or existing browser harness against live local stack. Rerun behavior where previously known flaky. Record commands, exit codes, counts/results/warnings, isolated configuration and actual observed browser/network evidence. Backend existing xUnit is reported 169/169 twice in Launch 03; do not claim rerun if not executed. Run scoped backend/local verification if necessary without source mods (safe only); reserve full cross-stack release suite and remaining Launch 03 coverage gaps (counter exhaustion, 429 exhaustion, DB restart persistence, repeat-run appointment test isolation) for Launch 07 or verify now if feasible without scope expansion. Report actual test status PASS / FAIL / NOT RUN / BLOCKED.

Verify no Angular tests were bypassed, no fixture-dependent mocks in production source, and no real messaging/notifications. Preserve screenshots and redacted evidence, clean only disposable resources created for test. Full production release remains NO-GO.

## 14. Deliverable and handoff requirements

Return an evidence-based report in Markdown:
1. Summary, approved D01–D20 decisions and D15 clarification, separate scope/release verdicts.
2. Actual workspace roots, branches/HEAD, baseline dirty state, source files and actual API/DTO mapping (including paging/status semantics, RowVersion, time formats, history/link fields).
3. Actual route/nav/guard setup, UI component reuse, list/count design and request count, any backend gap (especially aggregate counts or staff appointment operations) with exact proposed minimal follow-up and approval required.
4. Detail page, manual status/cancellation UX, concurrency behavior and actual API evidence.
5. Customer/bicycle registration, linking, manual ticket intake/link and effective status workflow; actual existing screens/endpoints reused, role limitations, no automatic entity creation.
6. Design screenshots and responsive regression, known limitations.
7. Local migration/runtime evidence (only existing approved migrations), synthetic fixtures, real backend/DB E2E and Angular test/build results.
8. All files created/modified, existing apps/backend/schema untouched, no notification implementation, real messages or production operations; verify end-of-phase working trees and preserve pre-existing changes.
9. Decision register and master roadmap update paths/readback, outstanding decisions and blockers.
10. Launch 05 handoff: actual guest endpoint shape from Launch 03, idempotency contract and reference, verified persisted record becomes visible via SCMS, React interim gate still disabled, exact date/time, optional contact/issues/model, server package snapshot, CORS/local origin, Services horizontal overflow and photo blockers. No React changes here.
11. Launch 06 handoff: D07 still pending client discussion, actual notification extension opportunities only, manual phone/WhatsApp contact workflow and necessary safe UI follow-up. No polling/read counts or channel assumed.
12. Launch 07/08 carried verification gaps and acceptance/deployment gates.

Use separate GO / CONDITIONAL GO / NO-GO verdicts with evidence for route/nav/security, status count accuracy, paginated list, detail/history, manual confirmation/cancellation, existing customer/bicycle navigation and explicit linking, existing ticket intake/link/effective status, existing design preservation, isolated real-backend integration, Angular regression/build and roadmap maintenance. If status aggregate/filter unsupported and not resolved, mark appropriate gate CONDITIONAL/PENDING, do not claim completed coverage. Overall public booking integration remains pending Launch 05, D07 pending client discussion, photo assets pending, production NO-GO / not authorized.

## 15. Mandatory master roadmap and decision register maintenance

Read before implementation actual master roadmap, decision register, launch baseline, approved spec and Launch 01–03 execution logs. Preserve previous entries, original baseline and amendments.

Append a dated decision amendment to PHASE-1-LAUNCH-DECISIONS.md: D15 creation-date prefix in IST explicitly approved; D16–D20 UI decisions with actual names/paths/semantics (if numbering differs, record cross-reference). Preserve D07 as PENDING CLIENT DISCUSSION and explicitly state previous 30-second polling suggestion remains superseded. Do not rewrite D01–D15 history, remove deferred items or imply notification/production approval.

Append dated Launch 04 execution log to actual IMPLEMENTATION-ROADMAP.md:
- Approved scope and decisions; actual branches/HEAD and evidence.
- Actual implementation files/route/nav/API mapping, counts approach, data security and state/linking choices.
- Local environment/migration verification, test/build results, screenshot paths and regression outcomes.
- Existing design preservation, untouched .NET/React/reference app and schema, no notification mechanism, external messages or production effects.
- Known blockers, D07/photography, current pending API enhancements (if any), carried Launch 03 gaps and next action (Launch 05 only after owner approval).

Read back both updates, verify entries and report exact paths. If documentation access or write permission is blocked, return proposed append-ready amendments instead. Never claim saved changes/tests that did not occur.

## 16. Definition of done and mandatory stop

Launch 04 is complete at its approved scope when real persisted bookings are visible through existing Angular SCMS to authorized staff; navigation, status summary cards and paginated Pending-first queue are accurate under actual contracts; dedicated detail displays all relevant fields/history; staff can manually confirm/cancel with mandatory reason and correct concurrency handling; existing customer/bicycle registration and ticket intake screens are reused with explicit verified linking; canonical ticket state drives effective service status; no automatic side effects, fake data or security shortcuts; responsive design and regressions verified; decision register/roadmap maintenance and handoff completed.

Any unresolved aggregate/operational appointment/API/role gap must be reported with precise evidence and separate approval need rather than silently changing backend contracts. Do not certify feature completion if required behavior is unverified or blocked. Missing photograph assets and D07 pending do not block core Launch 04 work but remain overall launch acceptance requirements.

STOP after reporting. No React integration, notification implementation, production/Neon access, real contact, commits, pushes or deployment. Obtain owner authorization before proceeding to Launch 05. The target date does not override the required release gates.
