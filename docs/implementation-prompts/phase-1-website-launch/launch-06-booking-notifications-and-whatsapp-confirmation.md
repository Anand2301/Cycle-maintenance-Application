# Launch 06 — Booking Notifications and WhatsApp Confirmation

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 27 December 2026 (IST)  
**Target public launch:** 01 January 2027 (IST)  
**Execution type:** Scoped .NET 10 SignalR integration, Angular SCMS live notification UI, React post-booking WhatsApp handoff and manual staff contact actions, isolated end-to-end verification  
**Prerequisites:** Launch 01–05 reports, approved D01–D20 decisions and the D07 amendment in this prompt  
**Controlling references:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md, launch-03-api-contract-handoff.md, actual Launch 01–05 reports, approved specifications and IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 06 only. Do not start Launch 07, perform production access, commits, pushes or deployment.

## 1. Objective and approved outcome

Extend the implemented React → .NET → PostgreSQL → Angular booking workflow with exactly the following capabilities:

1. Persist a valid guest booking first through the existing POST /api/service-bookings endpoint and existing PostgreSQL transaction. A saved booking remains Pending; successful submission never depends on WhatsApp or SignalR.
2. After the React website has verified an actual successful booking receipt, attempt to open WhatsApp addressed to the configured FreeWheel Factory business number with a concise prefilled service-request message. The customer must press Send in their own WhatsApp application/account. If the browser blocks the opening or WhatsApp is unavailable, show a user-initiated fallback button while keeping the receipt and reference visible.
3. Emit a real-time new-booking event via ASP.NET Core SignalR to all authenticated, authorized workshop staff roles within the booking's service center (including Admin, Manager and Technician where the actual roles and center membership permit). No public visitor/customer connections or cross-center broadcast.
4. Display a toast notification and topbar notification bell in the existing Angular SCMS, with optional user-enabled sound. Notifications are live-only and held in current authenticated UI-session memory. No persistent notification history, new notification tables, unread database tracking, notification API, outbox, polling or automatic outbound WhatsApp integration.
5. Authorized Admin/Manager staff use existing booking details to contact the customer manually by phone or WhatsApp, then explicitly confirm or cancel in SCMS. Do not change staff management permissions or create customers, bicycles, appointments or tickets automatically.

The launch target is a locally verified live alert and manual contact workflow, not guaranteed durable external notification delivery. Disconnected staff can miss live alerts; saved booking requests are always discoverable by authorized Admin/Manager staff in the existing queue. An alert does not prove that WhatsApp was opened, sent, received or read.

## 2. Approved D07 amendment and existing decisions

Read actual workspace decision register and prior amendments before editing. Record the owner's latest decision dated 27 December 2026 (IST) as a dated D07 amendment. Preserve former pending status as history; do not erase D01–D20 or rewrite prior execution logs.

### 2.1 D07 — now approved

| Decision | Binding implementation requirement |
|---|---|
| Customer WhatsApp behavior | Open WhatsApp after successful real booking; customer presses Send. |
| Real-time technology | ASP.NET Core SignalR within existing .NET API; Angular authenticated staff shell connects. |
| Notification recipients | All actual authenticated workshop staff roles within authorized service center, including Admin, Manager, Technician; no anonymous, Customer or other unauthorized role. |
| Booking management authorization | Preserve Admin/Manager-only access and existing center/linked entity permission rules. Receiving an alert does not grant booking access. |
| Storage/history | Live notifications without persistent notification history. Use bounded in-memory UI-session state only. No new notification persistence or schema. |
| Presentation | Toast notification, notification bell, optional sound. |
| Trigger events | New booking creation only. No confirmation, cancellation, ticket status, link update, idempotent replay or failed booking events. |
| Ordering | Commit durable booking and creation history before emitting event or offering WhatsApp handoff. |
| Reliability | Best-effort live delivery; duplicate emission prevention for idempotent replay, client-side event deduplication, graceful degradation when disconnected. No claim of exactly-once network delivery or replay after offline/restart. |

D10 remains manual phone or WhatsApp contact/confirmation by staff. The customer-to-workshop WhatsApp handoff is not the staff confirmation action and must not set booking state.

### 2.2 Existing D01–D20 remain binding

- D01 separate ServiceBookingRequests table; existing DemoRequests and Appointments contracts and constraints preserved.
- D02 exact preferred date/time in Asia/Kolkata; D11 future preferences, staff manually checks availability; no invented opening hours, time-window/slot capacity or auto-confirmation.
- D03 issues/complaints optional; D04 email/address optional; D05 all 17 existing validated website package IDs and server name snapshots; brand/model optional per existing handoff.
- D06 Admin/Manager booking management only, authorized center scope; D07 supersedes older pending notification decision and old 30-second polling proposal remains unapproved.
- D08 React Home/Services/booking only; deferred nav hidden and direct routes redirect Home; D09 photo slots prepared, photos when supplied.
- D10 manual phone/WhatsApp confirmation; D12 mandatory cancellation reason (existing backend bound reported <=500).
- D13 staff manually registers/links customer/bicycle; D14 ticket manually created on bicycle arrival, effective In Progress/Completed derived from existing ticket.
- D15 actual reference FWF-YYYYMMDD-XXXX using creation date in IST, four-digit daily counter; never generate UI reference.
- D16 Service Bookings nav; D17 status cards/paginated list; D18 Pending-first; D19 dedicated detail; D20 reuse existing registration screens and explicit linkage.
- Preserve existing role restrictions on linked Admin-only pages, status/history/RowVersion contracts and Phase 18/18.1 messaging/OTP disabled defaults.

Any implementation conventions not expressly approved (event name, hub route, session-memory cap, sound default-off, recipient payload and fallback text) must be documented as scoped technical decisions, not new business policy. Do not add unrelated features.

## 3. Mandatory workspace discovery and baseline

Before changes:
1. Locate actual CycleMaintenance.code-workspace and project-level instructions. Verify actual roots/branches/HEADs, local dirty/untracked files and pre-existing changes. Historical hints: React freewheel-development/freewheel-frontend-demo (main @ 61ef621); Angular SCMS cycle (resetpassword @ fc90d0c); Angular reference bicycle-service; backend Cycle-maintenance-Application (feature/phase-03-canonical-backend @ 1108fac). Preserve all owner work, including uncommitted Phase 18/18.1 and Launch 01–05 changes. No destructive Git commands.
2. Read actual master roadmap (historically docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md), launch baseline, decision register, approved specs, Launch 01–05 reports and launch-03-api-contract-handoff.md. Verify actual source; historical reports are not proof of current code. Do not invent field names, endpoints or role claims.
3. Inspect backend Program.cs / DI / FastEndpoints / JWT and TokenVersion checks, current-user/center authorization (WorkshopScopeHelper or actual equivalent), CORS, configuration, existing hubs if any, ServiceBookingEndpoints.cs / ServiceBookingCatalog.cs, transaction/locking/idempotency branches, booking status history, migration 20261226_01_R631_ServiceBookingRequests.sql, existing notification and WhatsApp/OTP infrastructure. Identify the exact commit point and newly-created vs replay response path.
4. Inspect Angular SCMS actual package versions (Launch 04 reported Angular 21.2, PrimeNG 21.1.9, Tailwind 4.3.3, Vitest 4.0.8), app.topbar.ts / app shell, auth/session lifecycle, existing role guards, root providers/interceptors, toast/overlay components, service-booking models/service/list/detail, status count/cache behavior, runtime /config.json, notification infrastructure already present. Verify actual staff roles and center membership semantics, including multi-center Admin and Manager scope; do not broaden privileges.
5. Inspect React Appointment.jsx, appointmentService.js, apiClient.js, router, receipt/uncertain state, safe retry behavior, existing VITE_API_BASE_URL and VITE_WORKSHOP_WHATSAPP_NUMBER configurations (verify current names), existing WhatsApp links and consent copy, client-portal.css, services.css and deferred route gating. Locate existing workshop phone configuration; do not assume historical hardcoded numbers are authorized. No real target number required for engineering tests.
6. Verify installed dependencies/framework and compatible official SignalR client/server conventions; use official Microsoft ASP.NET Core guidance matching actual .NET 10 and Angular package context. Record selected client package/version (e.g. @microsoft/signalr if needed) and justification; no unrelated dependency upgrades. Inspect existing notification sound or accessibility conventions before adding any asset.
7. Capture baseline build/test status and visual screenshots of React booking/receipt/Services and Angular topbar/booking detail/overview across desktop/tablet/mobile. Isolate all network traffic before runtime; block third-party telemetry, messaging and external navigation. Record exact actual source paths, contracts, scope and planned changes. If prerequisites missing, report blockers, do not fake implementation.

## 4. Authorized scope and prohibited operations

Allowed:
- Scoped .NET SignalR registration/hub/auth integration and post-commit best-effort new-booking publisher; focused xUnit tests and local-only configuration examples.
- Scoped Angular SCMS authenticated notification service, topbar bell/overlay/toast/sound and staff manual contact actions within existing booking detail; relevant tests and minimal official SignalR client dependency/lockfile change if necessary.
- Scoped React post-receipt WhatsApp handoff and user-initiated fallback/consent messaging; relevant tests, existing config example and minimal styling consistent with original design.
- Disposable local PostgreSQL 16 with existing migrations, local .NET/React/Angular runtime, synthetic fixtures, test evidence, decision amendment and master roadmap maintenance.

Prohibited:
- Any production/Neon access, including reads, connection checks, DNS probes, backup, SQL, migration, production API calls, hosting configuration/deployment; no actual customer data.
- Real messages, calls or external WhatsApp navigation during automated tests. No real SMS/email/WhatsApp/phone without separate explicit owner approval (no such approval in this prompt).
- Meta Cloud API activation, WhatsApp OTP integration, automated WhatsApp delivery, impersonating customer sender, unofficial WhatsApp Web browser automation, account/billing changes or provider secrets in frontend.
- New DB migration/table, persistent notification history, outbox, notification read/unread API, periodic refresh/polling, SignalR for public React customers, push/service worker notification, new status events, new role/permission grants, aggregate-count backend enhancement, unrelated DB/finance/ticket refactor.
- Changes to old DemoRequests/client appointments/authenticated customer portal contracts, new parallel booking system, automatic registrations/tickets/appointments, booking slot reservation or confirmation.
- Redesign, global CSS reset, package/framework upgrades outside necessary SignalR dependency, destructive Git, commits, pushes or deployment.

Existing migration files and database schema are read-only; applying already approved existing migrations to a confirmed disposable local DB is allowed. If a necessary fix exceeds scope, stop affected work, document exact gap and request approval. Do not loosen JWT/CORS, role or tenant security to get live alerts working.

## 5. Transaction and event architecture

Desired execution order:

```text
React guest submission with Idempotency-Key
  -> existing validation / rate limit / center resolution
  -> existing locked transaction: booking + daily reference + immutable creation history
  -> COMMIT durably
  -> only newly created branch publishes NewServiceBooking to authorized center staff
  -> existing 201 receipt unchanged
  -> React verifies receipt and offers/attempts WhatsApp handoff

Identical-key replay -> 200 original receipt -> NO new booking/event/history
Changed payload same key -> 409 -> NO event or WhatsApp handoff
Failed validation/rollback -> existing error -> NO event or WhatsApp handoff
```

Do not move DB commit or notification publication into React. The backend is the only authoritative event source. Emit exactly once per successful *new creation branch* under normal single-process execution; no emission from old demo inquiry, GET, status/link mutations, duplicate replay, conflict, validation failure or rolled-back transactions. Maintain current atomic reference/idempotency behavior and history. The backend response schema/status codes must remain 201 new, 200 identical replay, 409 conflicting replay and existing validation/rate errors, as verified in Launch 03/05.

Implement a small injectable publisher abstraction (e.g. IServiceBookingLiveNotifier / equivalent) backed by IHubContext with a strongly typed event contract if compatible. Keep booking domain/transaction isolated from presentation transport. Invoke only after successful commit, not before or inside DB transaction. Best-effort publish with bounded lifetime and sanitized failure logging; do not hold the DB lock while sending. A canceled HTTP request after commit must not undo saved data or cause a false error solely because the live event cannot be sent. If using a bounded post-commit publish, use appropriate independent bounded cancellation after durable commit rather than request cancellation alone; do not launch unobserved fire-and-forget work or unbounded tasks. Capture exception and timeouts explicitly; preserve accepted receipt even if event delivery fails. Do not retry uncertain broadcast blindly or promise exactly-once network delivery. If a process crashes after commit, event may be missed; no durable outbox or replay is authorized. Document limitation and keep queue authoritative. Avoid a failure path that returns a false failed booking and prompts duplicate resubmission.

Use a stable opaque event identifier for client deduplication, generated from new creation event or random server identifier as appropriate. Do not expose idempotency key, PII, DB internal details or restricted booking identity to unauthorized roles. Reuse same event ID if same notification is observed more than once in transport; do not generate a new event on replay. If multiple service instances are deployed later, SignalR in-memory connection groups may be process-local. Document single-instance assumption and need for separately approved backplane/scale-out/sticky-session plan if hosting requires it; no new Redis/managed SignalR/backplane or deployment config in this phase.

## 6. SignalR hub, authorization and event contract

### 6.1 Hub setup
Use existing ASP.NET Core hosting/DI/middleware ordering; register SignalR and map one scoped authenticated staff hub (proposed /hubs/workshop-notifications, verify route conventions and collisions). Reuse existing JWT bearer authentication and authorization policies; create narrow staff-only policy as needed for notification access without modifying global role/booking permissions. No public hub or Customer role. Do not expose generic arbitrary client broadcast, subscribe to arbitrary center or publish method.

Validate actual staff identity, active status, token version and authorized service-center membership using existing canonical auth/scope services. Server assigns group membership from trusted identity and actual DB/policy authorization, not URL/query payload/role passed by client. Include all actual authorized workshop staff roles; no unknown role access simply because authentication succeeds. If Admin has multi-center authority, derive authorized centers using existing policy, not blanket broadcast to all. Avoid sending cross-center events or duplicate group deliveries. Test same-center Admin/Manager/Technician and other-center staff, customer, anonymous, invalid/expired/revoked token, inactive staff, mismatched center claim or forged join request. Treat access to notifications separately from staff management.

Use secure WebSocket/SSE/long-poll transport negotiation only as supported by official SignalR; SignalR's internal fallback/heartbeat is not prohibited application-level periodic booking polling. Preserve existing allowed React/Angular HTTP origins, add only necessary scoped local/test origin compatibility; never wildcard credentialed CORS or disable auth. Validate WebSocket Origin as appropriate and prevent cross-site connections. For browser transport access_token query if needed, accept only on exact hub path, only existing token validation, redact URLs/query/headers in logs and no arbitrary bearer query authentication across API. Do not weaken existing JWT expiry, active user/token-version controls, role policy, global CORS or staff auth. Close on auth expiration where supported; explicitly address logout, token expiry/rotation, revocation, role/center changes, reconnect and stale group membership. If existing auth architecture cannot safely invalidate active long-lived connections when scope changes, implement a narrow supported reauthorization/disconnect mechanism or stop/mark security conditional and escalate. Never broadcast sensitive data on stale membership; no client-chosen groups. No production credentials/config edits.

### 6.2 Minimal event content and role separation
Proposed event name NewServiceBooking (adapt conventions), payload for all authorized staff: stable opaque eventId, generic type new-booking, UTC occurredAt, generic "New service booking received" text. If additional role-appropriate payload needed, keep strict separation:
- Admin/Manager may receive booking reference and booking ID/deep-link target only when authorized for same-center detail. Fetch full data through existing protected API when explicitly navigating. Never embed name, phone, address, email, notes, customer IDs, raw payload, token, idempotency key, provider secret or full booking object in live event.
- Technician and other authorized notification-only staff receive generic event; no booking ID/reference/detail link or restricted customer data. Bell item cannot route to Admin/Manager-only page.
- Prefer a generic common payload for every role with authorized Admin/Manager link to existing pending queue (no direct detail ID required). If role-specific direct detail is implemented, use mutually exclusive role-scoped trusted groups or safe user-targeted dispatch; ensure staff with multiple roles receive one appropriate event, not duplicate toasts. Do not leak hidden fields by only hiding UI; ensure restricted fields are absent from network payload.
- Document final exact hub route, event name, payload, role matrix, scope/auth behavior, timestamp display and failure limits. Do not create new public lookup, staff alert persistence endpoint or unread API.

## 7. Angular SCMS real-time notification integration

### 7.1 Authenticated lifecycle and connection service
Use existing Angular architecture, PrimeNG, RxJS/signals, auth service and runtime config. Add minimal official compatible SignalR client via existing package manager if absent. Reuse existing API base URL, normalize hub URL (do not append double /api), token accessor/current session and secure transport. Do not hardcode localhost/production host, create a new auth store or put tokens/PII in browser storage. No React public SignalR client.

One active connection per authenticated SCMS shell/session/tab; start only for valid allowed staff after config/auth initialization, including Technician. Avoid duplicate connections/handlers on route change, re-render or reconnect. Use bounded retry/reconnect/backoff consistent with client library; no infinite tight loops, no periodic list refresh. Handle initial connect failure separately, reconnect with current token/authorization, handle logout/session expiration/role/center change by disconnecting, removing handlers and clearing state. Do not reconnect with stale identity or after logout. Record auth/connection status for UI as appropriate (connected/reconnecting/unavailable, no misleading guarantees). No reconnect event-history replay; missed alerts are not reconstructed. Existing queue can be manually refreshed by authorized staff; optionally refresh once on successful reconnect only if already viewing authorized booking list and behavior is justified, not periodic polling. Ensure no NG0100, subscription leaks or unbounded memory.

### 7.2 Live-only notification state and bell
Implement a small bounded in-memory recent live-alert list per authenticated UI session (proposed cap 20 or existing reasonable limit; document). Badge counts unseen live alerts for that session only; do not label as persisted unread history, all pending bookings or globally shared count. Opening bell or explicit clear/mark-seen may reset session badge only; no server read/unread tracking, no history persistence, no local/sessionStorage/IndexedDB for notifications, no cross-device sync. Clear on logout or identity/scope change; full reload resets list and badge. Document that disconnected/closed tabs receive no live alerts and no past event reconstruction. A visible badge does not guarantee delivery.

Deduplicate by opaque eventId within bounded session memory; duplicate event does not increment bell or toast/sound again. Avoid N+1 per-event fetch; if Admin/Manager clicks View Service Bookings navigate to existing protected route, optionally direct authorized detail if actual role-specific event provides safe ID. Technician item generic/no unauthorized link. Manual refresh or fetch once on explicit navigation, not continuous polling. Do not modify existing status summary effective-count contract or treat bell as pending count.

### 7.3 Presentation and accessibility
Reuse actual existing app.topbar.ts/PrimeNG menubar/mobile drawer/topbar layout and existing toast/overlay services. Add a notification bell visible to all allowed workshop staff, clear accessible label and badge for current session new/unseen alerts; show lightweight recent alerts overlay with time in IST, generic wording and authorized action if applicable. No new global theme/CSS, no redesign of navigation, do not displace existing role menus/controls. Ensure desktop/tablet/mobile, keyboard/tab/focus behavior, reasonable max overlay height, screen-reader-friendly nonblocking toast (avoid repeated announcements), no overflow/clipping. Toast once on newly received event; no toasts for reconnect, old list or ordinary mutations. Use actual existing PrimeNG patterns rather than duplicate global toast providers.

Optional sound: default disabled until explicit user opt-in (browser autoplay policies); provide enable/disable/mute control using existing preferences pattern, with accessible label. Use only a short unobtrusive original neutral notification chime or authorized existing sound asset; no music or third-party audio. Sound on actual new event only when opted in and browser allows; failure to play never blocks receipt/bell/toast. Do not play on login/base load/reconnect/duplicate event. Keep preference in-memory where reasonable; if existing approved preference persistence is reused, store only non-sensitive preference, never event/PII; document behavior. No background OS notification/push, permission prompts or auto-opening audio/WhatsApp from SCMS notification.

## 8. React post-success WhatsApp handoff

### 8.1 Sender and semantics
A web form cannot send from the entered customer phone number; WhatsApp's click-to-chat uses the customer's currently signed-in WhatsApp account, and the customer must manually press Send. Do not claim supplied phone is verified or equals actual WhatsApp sender. Do not use Cloud API sender, unofficial automation, QR/session scraping or attempt to impersonate a customer. No provider token, SMS/OTP or backend send. The button creates a link to configured business recipient only; it does not send a message or confirm delivery.

### 8.2 Configuration and safe message
Reuse actual VITE_WORKSHOP_WHATSAPP_NUMBER or existing equivalent; owner supplies approved FreeWheel Factory business number in deployment configuration later. Normalize digits-only international WhatsApp destination, validate bounds and country prefix following actual configuration; do not hardcode historical number or use guest-entered phone as destination. Public business phone is not a secret but must be owner-approved. Provide redacted/synthetic local example; no live testing of real target. If unset/invalid, keep valid booking receipt, show safe "WhatsApp contact unavailable" and appropriate existing approved manual contact guidance; no broken links or fallback to unverified number.

Generate safe encoded URL: https://wa.me/<configured-business-digits>?text=<encoded-message>. Construct with safe URL encoding, not raw concatenation of untrusted text. Use minimum useful context:
- Actual server-generated booking reference.
- Verified/current selected website service label and preferred date/time in IST if useful and available (clearly preference, not confirmed slot); avoid client-supplied fake reference/package name and use actual validated mapping/receipt as appropriate.
- Short message asking FreeWheel Factory to confirm availability.

Example (synthetic):
"Hi FreeWheel Factory, I submitted a service request through your website. Reference: FWF-20270101-0001. Service: General Bicycle Service. Preferred: 02 January 2027, 10:30 AM IST. Please confirm availability."

Prefer omitting name, mobile, email, address, bicycle details and issue notes from WhatsApp URL because these are already stored in SCMS, and URLs may be exposed to browser history/logs/external apps. Any inclusion of customer PII beyond user-approved minimal message requires separate explicit decision/consent. Do not send idempotency key, internal UUID, auth/center ID, amount or sensitive fields. Inform customer on existing form/receipt that after successful booking WhatsApp may open with prepared reference message, and they choose whether to send. Reuse approved privacy/consent wording where available; do not invent data policy or consent to marketing.

### 8.3 Post-receipt activation and browser fallback
Preserve Launch 05 submission and stable idempotency state machine, actual required 10-field mapping, anonymous call, 201/200 receipt parsing, exact IST time, response ambiguity handling and no legacy demo request fallback.
- Only after actual verified positive receipt (201 new or 200 replay that is first successful receipt seen for that logical attempt), transition to existing Pending confirmation UI and attempt WhatsApp opening once for that logical booking/reference while keeping receipt intact. No opening before commit, during submit, on validation/409/4xx/5xx/uncertain outcome or page mount/re-render/reload. Do not open automatically again on identical replay if handoff already attempted for current completed booking; explicit fallback button may be clicked if user chooses.
- Browser popup blockers can reject asynchronous window.open after server response; do not open WhatsApp or blank popup pre-submit, circumvent popup policy, navigate away before receipt visible, or claim automatic opening always succeeds. Prefer safe new tab/window attempt using existing conventions and isolation (noopener/noreferrer or safe equivalent) after receipt; preserve receipt/reference. If popup opening is blocked/unavailable or cannot be detected reliably, always provide explicit Open WhatsApp / Continue on WhatsApp button/link following current UI so a user gesture can open it. Don't rely on window return value where noopener intentionally yields null; no delivery status inference.
- Customer must manually send. Closing/skipping WhatsApp, unavailable app/number or user cancellation does not change booking success or Pending state, does not retry backend, does not mark confirmed and does not suppress SignalR alert.
- Show accurate receipt text: "Service request received. Pending confirmation. Reference: [actual reference]. You can send a message to FreeWheel Factory on WhatsApp; our workshop will contact you to confirm availability." Use existing styling, no redesign, no marketing claim that WhatsApp sent. Preserve homepage/services links and optional copy-reference.
- No automatic launch on browser back/reload or repeat post, retain existing in-memory no-PII policy and beforeunload warning for in-flight/uncertain requests. New distinct booking has new key. Do not add persistent payload or raw PII in browser storage/query string.
- Unit/browser tests intercept attempted URL/open and assert only generated safe target/text; block actual wa.me/WhatsApp Web/app navigation, network and external messaging. Do not send message or contact test/real number. Simulate blocked popup and missing config; confirm saved booking unaffected. If manual live demonstration requested later, obtain explicit separate approval and verified recipient.

## 9. Manual staff confirmation contact actions

Add or reuse scoped explicit contact actions on existing Angular /service-bookings/:id dedicated page for authorized Admin/Manager staff only:
- Call customer: user-clicked tel: link/action from actual validated booking phone, normalized per existing contract; do not auto-dial or use untrusted URL.
- WhatsApp customer: user-clicked wa.me link directed to actual customer phone, with minimal correctly encoded template referencing actual booking and asking/confirming availability as appropriate. Use existing verified phone normalization; no unsupported number, auto-send, provider call or auto-confirm.
- Expose only authorized customer details; Technician notification-only staff cannot access contact action or booking management. Missing/invalid phone disables action with clear message; do not expose unsafe external URL.
- Contact action does not itself mark booking Confirmed, Cancelled, In Progress or Completed; staff explicitly uses existing status action after communication. Existing rowVersion, mandatory cancellation reason <=500 as actual, history, confirm details, linked ticket restrictions and manual registration/intake remain untouched.
- Keep existing detail layout, PrimeNG controls, copy-phone, role visibility and responsive behavior. Verify safe links through intercepted navigation/mock window open, do not initiate real call/message. Do not add audit record claiming message sent, read or customer confirmation from clicking link.

## 10. Existing contracts, design and deferred requirements

Preserve all actual prior endpoints, DTOs, error conventions, status codes, idempotency and booking reference generation, customer/bicycle/ticket/appointment relations, staff role/center checks and status history:
- POST /api/service-bookings existing anonymous policy/rate limit, 201 new, 200 replay, 409 conflict.
- GET /api/service-bookings (paged), GET /api/service-bookings/{id}, PATCH .../status, POST .../link unchanged.
- DemoRequests POST/GET, client appointments/customer portal, OTP/Meta integration (disabled default), invoices/inventory/accounts and existing staff workflows untouched.
- Existing D16–D20 SCMS and public D08 route restrictions intact. Angular notification-only roles receive alerts but no widened management. Do not introduce aggregate endpoint/effective status filtering enhancement (Launch 04 gap) here. Do not alter existing role-specific Admin-only details. No mock appointment routes or staff appointment APIs.
- Preserve Launch 05 0px root overflow fix at reported 1440/768/390/320 widths, existing React landing/Services/booking layout, three-step form and animation, service package labels, image fallbacks. D09 actual client photos still pending unless separately integrated under approved task; do not add stock imagery here.
- No new migration: actual local schema expected 63 tables/13 migrations/19 protected accounts based on previous reports; verify rather than assume. Booking status history remains durable, but is not live notification storage.
- Final public production release is NO-GO until client photos/UAT, outstanding backend coverage and approved production plan. Explicitly disclose live-only alerts' offline/restart and single-instance limitations; client approved live-only mechanism. No notification persistence may be added without further approval.

## 11. Isolated environment and verification setup

Use a unique disposable PostgreSQL 16 instance bound only to loopback with dedicated port/db and synthetic fixtures; no remote/Neon connection or production backup. Reconstruct canonical baseline plus actual ordered existing migrations including 20261226_01_R631_ServiceBookingRequests.sql using schema tracking. Verify local host, port, db, environment, schema versions and counts before any startup/test. No new schema changes or migration files. Keep messaging disabled (WhatsApp__Enabled=false or actual setting), existing external provider guards; no real credentials. Use separate local .NET backend, Angular SCMS and React frontend ports with local-only config overrides or isolated SPA copies; don't modify committed production configuration.

Use real local React → .NET → PostgreSQL → Angular SignalR connections. Use synthetic guest bookings and JWT-authenticated test users for Admin, Manager, Technician, other-center staff, Customer/unauthorized cases. Prepare actual allowed center mappings. Open genuine separate browser contexts or real SignalR clients with valid local tokens. No fake delivery claim from mocked hub; unit mock publisher where appropriate, actual real transport for E2E. Block external traffic (wa.me, WhatsApp Web, tel navigation, Google Fonts if not local, PostHog telemetry, messaging providers and other external origins) at test network boundary; intercept window/open/link calls safely. Do not click real external link or send message. Record attempted URL redacted/synthetic only. No external API or production traffic, report any accidental external traffic precisely.

Verify existing CORS direct origin, SignalR negotiation and actual transport/reconnect auth (not merely REST), public Idempotency-Key preflight, local hub origin policy and transport path. Measure real observed notification latency from committed creation to connected live UI where feasible; no unsupported performance/SLA claims. Record local ports/db, schema identity, actual event payload sanitized, connection behavior, screenshots and redacted network evidence. Clean up only isolated processes/resources created in this phase.

## 12. Mandatory backend xUnit tests and real integration checks

Use current .NET xUnit/test harness and actual source conventions. Add focused Launch06 tests including mock publisher failure at boundary and real local SignalR transport integration where feasible. Verify old 169/169 historical xUnit count is baseline, not current result. Run actual Release build and full applicable xUnit suite, repeat-run test isolation as appropriate; report actual commands/exit counts and warnings. Do not weaken production rate limit, authorization or DB constraints just to pass tests. If unavailable, document precise blocker.

| Scenario | Required evidence |
|---|---|
| New creation event | Real POST 201; DB row + history committed before any event (verify through independent local connection at receipt/event point); correct one event for new request |
| Identical replay / concurrency | Same-key identical 200 and concurrent requests create exactly one row/history/new-event publication; no duplicate broadcast attempt from replay |
| Conflicting or failed write | 409 changed payload, invalid fields, rate rejection and forced rollback -> no notification/event or WhatsApp trigger |
| Publish failure after commit | Mock failed/timeout publisher or disconnected hub; booking/ref/history durable, accepted response unchanged, no false failure/extra booking/automatic retry |
| Events only new booking | Existing status confirm/cancel/link/ticket transitions and legacy demo inquiry produce no new-booking alert |
| Role/center isolation | Actual Admin/Manager/Technician authorized center clients receive one appropriate event; other-center, anonymous, Customer, invalid/expired/revoked/inactive or unknown role excluded; no client forged center/join/publish |
| Minimal payload | No guest name/phone/email/address/notes/token/idempotency key/restricted identifiers sent to notification-only roles; role-appropriate target only |
| Transport security | Actual handshake/negotiate auth, origin policy, exact-path token extraction, no leaked tokens/PII, expiration/logout/role/center update handled safely; reconnect reauth |
| Existing contracts | Old endpoints/authorization/finance/ticket/OTP prior regression tests retain behavior; no notification schema/version changes |

Treat live delivery as best effort, not exactly-once network. Explicitly test expected **missed offline event**: disconnect authorized staff, create booking, verify database/queue; reconnect, no old notification replay; authorized staff manually sees saved booking. This is approved live-only behavior. No fabricated "offline delivery" gate.

## 13. Mandatory Angular/React browser verification

Run actual existing React build/lint/test commands, Angular full Vitest/regression and production build, applicable lint/type checks, Playwright live local tests. Do not introduce unrelated toolchain upgrades. Use synthetic data with independent contexts and bounded test timing; respect actual 10/15m IP rate limit across scenarios without weakening production logic. If only unit mocked behavior verified, mark real E2E missing. Verify full flow with actual server receipts and live SignalR network, not fake events.

| Scenario | Required result |
|---|---|
| Real cross-stack creation | React form actual POST 201 → persisted reference/history → connected Admin, Manager, Technician UI gets toast/bell; Angular Admin/Manager queue/details show booking |
| Replay after dropped response | Server actual commit then intercept/drop HTTP response → retry same key returns 200 original reference; exactly one publish/DB/history, no second toast, first observed receipt may attempt WhatsApp once |
| Multiple connected contexts | Same-center each staff role live alert; other-center/staff-only restrictions, public/client pages no connections or events; technician has no restricted detail action |
| New event only | Confirm/cancel/link existing booking no new-booking alert; no legacy inquiry alert |
| Bell session behavior | Counts live unseen events, opens/clears/marks viewed in memory only, bounded list, duplicate event ignored, reload/login/logout/scope change reset, no persisted notifications |
| Toast and sound | Toast once; sound off default, explicit opt-in/mute, permitted playback on new event only, blocked media safely ignored; no duplicate sound or autoplay on connect |
| Connection lifecycle | No connection before auth/config, one per shell/tab, route changes no duplicate handlers, reconnect with valid identity, logout/expiration/disconnect clear safely, offline event not replayed |
| React WhatsApp | Only attempted after verified 201 or first observed replay 200 real receipt; configured safe recipient/encoded reference message, user must send; no actual link navigation/network in test; missing config/blocked popup fallback keeps receipt |
| Invalid/uncertain booking | No WhatsApp auto-opening for 400/409/429/5xx/lost response until verified receipt, no new alert on failed persistence, no automatic duplicate request |
| Staff contact | Protected Admin/Manager detail shows call/WhatsApp actions, correct normalized target/minimal encoded text; intercept no actual call/send; no status change until existing explicit confirm/cancel with reason |
| Visual regression | React Home/Services/booking/receipt and SCMS topbar/overlay/detail at 1440/768/390 and 320px where feasible, preserve theme/animations/layout, no global masking/overflow/NG0100/console errors |
| Config/CORS/auth | Actual local origins, guest POST custom header, hub negotiate/transport with correct scoped token; unauthorized origin/role blocked; no wildcard/bearer leak |
| Safety | No production/Neon or third-party telemetry, no real call/messages, no provider activation, no PII/notification persistence, no schema changes |

Record actual test commands, exit codes, pass/fail counts, screenshot paths and observed network events; note pre-existing warnings. Inspect matched screenshots and measure root widths to verify no regression of prior 0px Services overflow. Existing historical results (Launch 03 169 xUnit twice, Launch 04 124 Angular/18 browser, Launch 05 4-tier E2E) are reported baselines only unless rerun. Carry forward uncovered counter exhaustion, real HTTP 429 exhaustion, DB restart persistence and status aggregate gap to Launch 07 if not verified/approved here. Do not modify unrelated schema/runtime rules to address them.

## 14. Required handoff and release constraints

Document actual hub route, chosen client/server packages, auth and center rules, minimal event DTO, notification memory lifecycle/sound behavior, post-commit publisher semantics, observed latency/failure limits, affected files and safe local config keys. Provide deploy planning note (documentation only) for WSS/HTTPS, CORS/origin, existing hosting reverse proxy/WebSocket support and single-instance assumption; verify actual production hosting capabilities only in later authorized release phase. No production connection/configuration/deployment, no subscription or new managed service.

Document business recipient configuration needed from owner, safe React link behavior and staff manual contact workflow; user signed-in WhatsApp account may differ from entered form mobile. Actual message sending/receipt verification requires separate approval; do not certify live WhatsApp delivered based on link generated/opened. Browser fallback and offline SCMS behavior are accepted limitations, not hidden defects.

Remaining Launch 07/08 review items:
- Client approved photographs (D09) still pending if not supplied, client UAT and safe production migration/release approval.
- Accurate globally effective In Progress/Completed summary counts and filtering require separate backend enhancement approval; stored Confirmed count may include derived states; preserve honest UI and no unbounded counts.
- Manager restricted Admin-only linked details unchanged; no staff appointment endpoints introduced.
- Full edge/regression tests not executed (counter 9999/day, actual 429 exhaustion, DB restart persistence and test fixture repeat-run) to close or document.
- Verify client acceptance of live-only/no offline notification replay, optional sound, WhatsApp manual Send and no automated confirmation; customer may skip WhatsApp, staff still use queue/alert when connected.
- Production release remains NO-GO / NOT AUTHORIZED; no date-driven override.

## 15. Mandatory master roadmap and decision register maintenance

Read actual IMPLEMENTATION-ROADMAP.md, launch baseline, approved decision register, prior specs and Launch 01–05 records before edits. Preserve prior baseline and all logs.

Append D07 dated amendment to actual PHASE-1-LAUNCH-DECISIONS.md:
- D07 now approved, live-only SignalR for all authorized workshop staff in same center, no persistent history, session-only bell/toast, optional sound, new booking only, post-commit and no replay duplicates.
- Customer WhatsApp opening after real receipt, customer presses Send, fallback user action, no direct send or sender spoofing; staff manual phone/WhatsApp D10 unchanged; no automatic confirmation.
- Existing D01–D06/D08–D20 preserved; Admin/Manager-only management unchanged; notification role scope explicitly separate.
- Document technical conventions and explicit live-only/offline/reconnect/single-instance and popup limitations, owner-approved vs implementation decisions separated. Former D07 pending entries preserved as historical.

Append dated Launch 06 execution log to actual master roadmap with actual execution date/time IST:
- Approved scope and D07 amendment, source roots/branches/HEAD and pre-existing changes.
- Actual code/files/dependencies changed, event/role/scope/transport contracts, post-commit/idempotency/failure behavior, no migration.
- React/customer WhatsApp handoff and staff contact behavior, actual configuration/dependency and privacy constraints.
- Local isolated stack evidence, real browser and test results, auth/cross-center/no duplicate/offline cases, screenshots and external network safety.
- Design preservation, existing contracts, reported limitations/blockers, no real message/call/production/Neon/Git/deployment.
- Next action Launch 07 only after owner approval, remaining UAT/photos/count/coverage/release items.

Read back and verify both append operations; report exact actual paths. If no write permission or document missing, return ready-to-append records, do not falsely claim update. Preserve baseline and prior entries; no unrelated documentation rewrites.

## 16. Final implementation report and gates

Provide complete evidence-based Markdown report:
1. Executive summary, approved D07 amendment and D01–D20 preservation.
2. Source discovery, actual paths/branches, baseline/final status and scope boundaries.
3. Architecture and actual hub/event/recipient authorization contract; post-commit publication and replay/no duplicate behavior; failure and live-only limitations.
4. Angular bell/toast/sound, auth lifecycle, role-safe UI and manual staff contact actions.
5. React receipt/WhatsApp attempt/fallback/configuration and privacy/wire behavior, no automatic send or confirmation.
6. Real isolated four-tier integration evidence with multiple staff roles and cross-center rejection, local migration baseline unchanged, code/tests/commands/exit results, screenshot evidence and runtime cleanup.
7. Existing contract/visual regression and no PII leakage, no schema/provider/OTP changes, no real external communication or production access, no commits/pushes/deployment.
8. Exact decision register/roadmap paths/readback and outstanding gap/Launch 07 handoff.

Use independent GO / CONDITIONAL GO / NO-GO gates for:
- Durable booking and post-commit event ordering.
- Replay/concurrency duplicate emission prevention.
- SignalR real transport, security, all authorized staff and center isolation.
- Live-only bell/toast and optional sound UX, reconnect/offline behavior.
- React WhatsApp link/after-success attempt and fallback, manual customer Send (link verification only; real send NOT AUTHORIZED/NOT TESTED).
- Staff manual call/WhatsApp controls (link verification only; real call/messages NOT AUTHORIZED).
- Existing contracts, unchanged schema, design, build/regression and real local E2E.
- Roadmap/decision maintenance.
- Production release NO-GO / NOT AUTHORIZED.

Individual tests marked PASS / FAIL / NOT RUN / BLOCKED, no unsupported certifications. If live delivery is missed on disconnect, record expected approved limitation, not durable notification GO. If unsafe auth scope or duplicate/missed events in normal connected case are unresolved, mark appropriate gate conditional/no-go.

## 17. Definition of done and mandatory stop

Launch 06 is complete at its scope when a real isolated new guest booking commits first, then connected authorized same-center staff receive one generic/role-safe live event through SignalR; same-key replay and invalid mutations never emit new alerts; bell/toast/optional sound and current session semantics work; authorization prevents cross-center/customer/public access and preserves Admin/Manager-only management; React displays actual Pending reference and attempts customer-initiated WhatsApp handoff only after verified receipt, with safe fallback and no effect on persistence; explicit staff call/WhatsApp controls remain manual; existing schema, contracts, routes/design and deferred functionality remain preserved; real local integration, regression, documentation and roadmap evidence are complete.

No durable notification history, offline replay, automatic sending or confirmation, polling, or production operations are authorized. STOP after reporting. Obtain owner authorization before Launch 07. No real messages or calls without separate explicit approval. Do not access Neon, commit, push or deploy. Target launch date does not override remaining release/UAT/security gates.
