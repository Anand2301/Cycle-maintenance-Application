# Launch 07.1 — Security Gap Closure and Final Regression

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 27 December 2026 (IST)  
**Target public launch:** 01 January 2027 (IST)  
**Execution type:** Focused active SignalR authorization remediation, real four-tier regression and final local engineering certification  
**Prerequisites:** Launch 01–07 implementation reports, approved D01–D20 including D07's live-only amendment, actual current workspace source, and owner authorization for Launch 07.1  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md, launch-03-api-contract-handoff.md, Launch 06/07 execution reports, launch-07-client-uat-checklist.md, launch-07-release-readiness-report.md, approved specifications and IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 07.1 only. No Launch 08, production access, actual messages/calls, commits, pushes or deployment.

## 1. Objective and reason for this phase

Close the explicit security gap reported by Launch 07:

> Connect-time JWT, active user, TokenVersion, role and DB service-center authorization were verified, but mid-connection database revocation re-check was not implemented.

An already connected SignalR client must not continue to receive unauthorized workshop booking events after its account is deactivated, JWT expires, token is revoked, role changes or authorized service-center membership changes. Connect-time authentication alone is not sufficient evidence of safety. Fix the server-side dispatch boundary and connection lifecycle using the existing canonical authorization services and actual project architecture, with a narrow fail-closed implementation and real local proof.

Re-run the complete React → .NET → PostgreSQL → Angular SCMS journey after Launch 07's summary/effective-status changes and this security correction. Preserve verified prior behavior, all approved decisions, existing API contracts, UI design, schema and live-only notification policy. No new features, broad auth redesign, notification persistence or production work.

Complete local engineering certification only when the security gap and critical final regression cases pass. Client UAT sign-off, actual workshop photos, production business WhatsApp configuration and production release remain separately gated.

## 2. Approved requirements and scope freeze

Read the actual latest PHASE-1-LAUNCH-DECISIONS.md including dated amendments. Preserve D01–D20 and all execution history.

| Decision | Binding requirement |
|---|---|
| D01 | Separate ServiceBookingRequests table; preserve existing DemoRequests and Appointments constraints. |
| D02 | Exact preferred date/time in Asia/Kolkata; preference, not a reservation. |
| D03 | Additional issues optional. |
| D04 | Email and address optional; brand/model optional per contract. |
| D05 | Existing 17 website packages; server-validated code and name snapshot. |
| D06 | Admin/Manager-only booking management within actual authorized service centers. |
| D07 | Approved live-only SignalR notifications for all authenticated *authorized workshop staff* in booking center. New booking only, post-commit, no idempotent-replay duplicates, session-memory bell/toast/optional sound, no notification history/polling. React WhatsApp handoff after verified receipt; customer manually presses Send. |
| D08 | React Home, Services and booking accessible; deferred routes hidden/redirect Home; source preserved. |
| D09 | Existing photo slots prepared, actual client-approved photography pending; continue with fallbacks. |
| D10 | Manual staff phone/WhatsApp communication, then explicit staff confirmation. |
| D11 | Future exact date/time preferences; availability manually reviewed, no unapproved hours/slots/lead-time rules. |
| D12 | Mandatory nonblank bounded cancellation reason; preserve actual contract (reported <=500). |
| D13 | Staff manually registers/links verified customer/bicycle. |
| D14 | Staff manually creates ticket upon arrival; effective status derived from canonical existing ticket lifecycle. |
| D15 | FWF-YYYYMMDD-XXXX, creation date IST, atomic daily four-digit sequence. |
| D16 | Existing SCMS Service Bookings navigation. |
| D17 | Accurate mutually exclusive effective-status summary and paged list; Launch 07 approved summary endpoint/effectiveStatus filter. Preserve backward-compatible legacy stored status filter. |
| D18 | Pending-first default queue. |
| D19 | Dedicated booking detail. |
| D20 | Reuse existing registration screens and explicitly link records. |

Launch 07.1 authorizes only security-gap closure and final regression, with targeted fixes to verified existing launch requirements. No new business decisions, database migrations, roles, notification event types, polling, backplane or unrelated changes. Technical conventions must be separately documented, not represented as owner-approved new product features.

## 3. Mandatory discovery and baseline

Before modifying anything:
1. Open actual CycleMaintenance.code-workspace, inspect repository instructions, actual roots, branches/HEAD, Git status/diff and untracked work. Historical hints: backend Cycle-maintenance-Application / Cycle App (feature/phase-03-canonical-backend @ 1108fac); Angular SCMS cycle (resetpassword @ fc90d0c); React freewheel-development/freewheel-frontend-demo (main @ 61ef621); bicycle-service reference. Verify current state, preserve all owner changes and uncommitted Launch 01–07/Phase 18/18.1 work. No reset/clean/checkout or destructive Git commands.
2. Read master roadmap (historically docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md), launch baseline, decision register, approved specifications and actual launch-03-api-contract-handoff.md, Launch 06/07 reports, UAT checklist and release-readiness report. Do not fabricate missing files/paths.
3. Inspect actual WorkshopNotificationsHub.cs, IServiceBookingLiveNotifier and SignalRServiceBookingLiveNotifier, Program.cs (JWT event handling, TokenVersion validation, exact-path access_token extraction, AddSignalR, WorkshopStaffNotifications policy, CORS and MapHub), existing identity/current-user/WorkshopScopeHelper and user lifecycle/role/service-center assignment operations. Trace all authentication and revocation paths: active flag, soft deactivation, actual TokenVersion changes, password reset/logout semantics, role grants/removals and center membership updates. Distinguish current DB authority from token claims and cached state.
4. Inspect ServiceBookingEndpoints.cs transaction/creation vs replay branch, publisher timeout/error handling, actual event DTOs, management/staff group dispatch, ServiceBookingCatalog.cs shared EffectiveStatusSqlExpr, GET /api/service-bookings/summary and effectiveStatus filter. Verify post-commit and existing stored-status compatibility.
5. Inspect Angular app.layout.ts, app.topbar.ts, workshop-notifications.service.ts/spec, auth/session/interceptor/role/center helpers, booking models/service/list/detail, navigation and registration return flows. Reported stack Angular 21.2, PrimeNG 21.1.9 and @microsoft/signalr; verify actual versions/config. Trace lifecycle from startup/auth to connect, reconnect, logout, expiry and identity change.
6. Inspect React Appointment.jsx, appointmentService.js, apiClient.js, bookingPackages.js, route gating, idempotency/receipt state, VITE_API_BASE_URL and VITE_WORKSHOP_WHATSAPP_NUMBER, WhatsApp fallback, Services overflow fix and photo asset manifest. Read only unless a verified regression needs narrow correction.
7. Baseline actual full .NET/Angular/React builds and available test suites on safe isolated environment. Prior report 173/173 xUnit twice, 127/127 Angular Vitest across 25 files, two summary/list initial GETs and schema 63 tables/13 migrations/19 protected accounts are historical reports, not new verified results. Record actual baseline counts, warnings and existing failures.
8. Reproduce the active-connection authorization gap using synthetic same-center staff, real SignalR transport and post-connect existing authorization changes in disposable PostgreSQL. Capture redacted evidence before patch: actual mutation succeeds, existing live connection, later new booking committed, observed unauthorized event (or actual reason reproduction differs). Do not perform this test on production.

Produce source-level root-cause analysis, actual auth/scope/connection map, baseline and proposed minimal correction with relevant file paths and symbols. If actual code already safely handles some scenarios, verify those without unnecessary changes. If discovered auth semantics are ambiguous or require a breaking change, stop affected work and obtain approval.

## 4. Authorized modifications and strict safety boundaries

Allowed:
- Narrow .NET SignalR server-side authorization/connection tracking/dispatch and existing JWT integration changes necessary to fix active connection security; focused tests, existing compatible shared auth/scope helper reuse.
- Narrow Angular notification connection lifecycle/auth handling or safe UI error-state correction needed for the gap; tests. React and other SCMS features read-only unless a reproducible Phase 1 regression is fixed within approved scope.
- Disposable loopback PostgreSQL 16 with actual existing migrations, local .NET/React/Angular builds/runtimes and synthetic test users/bookings, redacted evidence and regression/UAT/release documentation.
- Append master roadmap and update release-readiness/defect evidence.

Prohibited:
- Production/Neon access including read-only queries, DNS/connection tests, production backups, migration, hosting dashboards/config, API traffic, production data or credentials. No new migration or DB schema changes.
- Real email/SMS/WhatsApp/phone calls, external WhatsApp navigation, provider activation, disabled OTP changes, automatic sending/confirmation or billing.
- New notifications/history/unread API, application polling, push/SignalR backplane, Redis/managed services, new event types or features, new public routes, broader roles, generalized auth redesign, changed JWT lifetimes or token semantics, existing ticket/appointment/accounting/inventory changes, fake customer/appointment/ticket creation.
- Design redesign/global CSS, dependency/framework upgrades except a justified unavoidable scoped compatible change with approval, modifying bicycle-service reference, unbounded network work, destructive Git operations, commits, pushes or deployment.

Existing approved migration files/schema remain read-only. Apply existing migrations only to a confirmed disposable loopback database. Use existing project architecture. If actual required security correction exceeds authorized scope, stop affected work, report exact dependency and ask for separate approval; do not present unsafe workaround as complete.

## 5. Required security model and correction

### 5.1 Security invariants

- An authenticated connection at time of negotiation is not ongoing authorization. Current canonical staff account state, TokenVersion/session validity, JWT expiry, actual staff role and actual authorized service-center scope must govern future event delivery.
- A booking event published after an authorization change has been durably committed must not be delivered to a connection that is no longer authorized for that recipient/center or management payload. Establish and document the authorization-check/dispatch ordering and race boundary. Do not claim that payload already dispatched before revocation can be recalled. Test changes committed before a new booking/publish and before dispatch; where check/send overlap with concurrent mutation, analyze the race and use appropriately narrow synchronization/revalidation if needed. If strict required boundary cannot be guaranteed, describe residual exposure and gate security NO-GO, not an unqualified promise of instant invalidation.
- Public/Customer/unauthorized roles never receive staff hub events. Technician and other notification-only authorized roles receive generic alerts only, not management reference/booking-ID/deep-link fields. Admin/Manager management role still requires actual same-center authorization. Do not widen role permissions or allow group membership self-selection.
- A stale connection/token must not gain newly granted privileges automatically. For role/center changes, invalidate obsolete membership/connection state and require current authenticated authorization/fresh token/reconnect as dictated by existing policy. Newly authorized access must be validated against current DB state; revoked roles/centers stop receiving events. Never trust stale JWT role claims alone or client-supplied role/center.
- No authorization snapshot persisted as a new DB feature; use minimal in-process connection metadata only. Live-only/no durable replay remains approved. Fail closed on unknown/missing identity, DB/scope validation error, expiry, inconsistent state or uncertain recipient authorization. Booking persistence remains independent of live delivery.

### 5.2 Inspect and select the narrowest safe server-side architecture

Use actual .NET 10 / ASP.NET Core SignalR and existing auth services. Verify official Microsoft documentation for selected methods and actual installed versions during implementation. Do not assume an unsupported API can abort an arbitrary client via IHubContext. Do not rely on UI logout/client disconnect, periodic refresh, group membership at connect, or a static in-memory group to enforce revocation.

Recommended safe design to evaluate against actual project:
1. On authenticated staff connection, validate existing JWT, current account active state, TokenVersion/session and authorized role/center from canonical DB policy. Register minimal server-controlled per-connection metadata: connection ID, validated user ID, token version/session identifier as existing contract supports, expiry instant from authenticated claims, current authorized scope/role fingerprint or equivalent. Never store raw bearer token or guest payload. Thread-safe, bounded by live connection count, cleanup OnDisconnectedAsync and on invalidation; avoid duplicate or orphan entries.
2. Reuse canonical existing authorization checks for current user/account/TokenVersion/role/center, not new independent permission rules or custom token verification. Validate expiry using trusted server time and actual JWT lifetime/clock-skew policy; do not extend lifetime. Set supported hub close-on-auth-expiration behavior where available without altering global JWT semantics, and still enforce dispatch-time expiry. Document actual effective deadline.
3. Before new-booking publication to recipients, identify live candidate connections for that center, revalidate current authority and connection credential freshness as close to sending as possible. Batch DB checks by distinct relevant user IDs using actual allowed queries/policy where feasible; avoid unbounded N+1 per connection, but never substitute stale cache/TTL-only validation for safety. Expired/revoked/inactive/removed/scope-mismatched connections excluded and invalidated. On authority check failure, skip affected/all unvalidated recipients, sanitized log, no fallback group broadcast.
4. Dispatch only to validated connection IDs or equally safe server-controlled targets. Avoid unrestricted Clients.All, Clients.User (if it could include stale token connections) or blind group sends once membership may be stale. Same user can have multiple connections with old and current token versions: validate each credential independently. Preserve existing center/role grouping semantics only as an optimization, not sole authorization boundary. Management payload and generic staff payload sent to mutually exclusive eligible targets; a multi-role active user/connection receives one role-appropriate event. Technician should not receive management fields even during downgrade/race.
5. Remove/disable invalid targets and use supported reauthentication/disconnect mechanism if available. If immediate server transport termination is unsupported, server-side dispatch exclusion must still prevent future unauthorized payloads, and client lifecycle should handle safe invalidation without exposing booking details. Do not fabricate successful disconnect. No client-callable arbitrary join/publish/reauth, and no new business event types. If a narrow internal auth-control mechanism is necessary, keep it generic/non-PII and document why; do not add notification features.
6. Current role/center/account mutation hooks may be reused to invalidate process-local connections where safe, but they do not replace dispatch-time checks when changes occur outside current instance/through existing pathways. If synchronization required to ensure committed revocation before publish, use a narrowly scoped shared existing mechanism and explain concurrency semantics; do not introduce broad locks on unrelated booking/financial flows or new schema. No new application polling or durable storage.

Publish a short architectural decision record in report: candidate approaches, selected actual mechanism, exact current/auth DB checks, per-connection scope, expiry/deactivation/revocation behavior, race boundary, query count and failure/cleanup limits. Do not add broad new infrastructure, global auth rules, backplane or persistent notification model. If canonical auth has no server-side revocation primitive for logout, distinguish client-side logout closing its own session from actual TokenVersion/server revocation; do not silently make logout revoke every user token unless existing contract does so. Test actual supported behavior and report limitations. Any necessary change outside existing auth semantics needs separate approval.

### 5.3 Preserve post-commit booking behavior

Existing Launch 06 new-booking branch publishes after successful tx.CommitAsync and reported best-effort 3s timeout. Retain actual existing bounded timeout/failure behavior where safe, no DB transaction held open while notifying. Creation 201 and replay 200 receipt/409 conflict must remain unchanged. Do not emit for replay, validation/rate-limit rejection, failed/rolled-back write, status/link/ticket changes or old demo inquiry. No blind retry/duplicate event or infinite work.

Reauthorization failure or hub outage never rolls back/deletes committed booking, changes accepted receipt to a false failure or triggers automatic resubmission. Fail closed for notification only, report sanitized diagnostic (no token/PII or raw full payload). Event remains best-effort; disconnected/closed tabs miss notifications and existing authorized queue remains authoritative. No outbox, offline delivery, persistent notification history, unread DB records or message provider.

Keep stable opaque eventId and per-connection role-appropriate payload, client dedupe. Verify independent database read after commit (before/at authorized receipt) and no events on unsuccessful transaction.

### 5.4 Transport and logging security

Retain exact staff hub endpoint (reported /hubs/workshop-notifications), authenticated negotiation and transport, existing explicit allowed CORS origins/credentials; verify WebSocket Origin handling and local direct preflight. Accept access_token query only on exact intended hub path as actual supported transport requires, never general API authentication, never log raw query/token. No wildcard credentialed CORS, anonymous hub, global policy bypass or hardcoded tokens/production hosts. Ensure invalid/expired/revoked tokens cannot negotiate or reconnect, customer/unknown role blocked, scope derived server-side. Test actual transport, not only HTTP negotiate, using real local clients.

## 6. Angular auth and reconnect correction

Inspect actual notification service and app shell. Make minimal lifecycle changes only if needed to support safe server behavior.
- Connect only after valid authenticated workshop staff session and runtime config ready. One connection per authenticated shell/tab; no duplicate handlers on route change or reconnect. Use current token accessor on reconnect, avoid stale closures/token, preserve existing auth interceptor and logout/expiry behavior.
- On logout, expiry, account invalidation, role/center/identity change or failed reauth, stop/cleanup connection, unregister handlers, clear session-memory bell/recent alerts/dedupe and any role-sensitive context before another identity uses it. Cancel outstanding retry timers/promises. Do not show stale management payload from previous role/scope. On reconnect, require current valid identity and actual server policy; no blind retry using expired/revoked token, use bounded existing backoff/no tight loops. Distinguish unauthorized from transient disconnect; no repeated authentication prompt or automatic broad logout not supported by existing policy. If actual supported server invalidation closes/denies connection, display safe status; do not rely on client-side status as security.
- Preserve live-only bell, toast, optional sound default off, actual cap/dedupe behavior (historically cap 20/dedupe 100), role-safe actions and no persisted PII/notifications. Do not auto-replay alerts, add background polling or imply offline delivery. Connected staff receives one event; reconnect alone no toast/sound; manual refresh/navigate existing authorized queue.
- Keep existing SCMS topbar/layout/design, PrimeNG components, current guards/roles, customer/bicycle/ticket screens and all unrelated routes. No new token store, new auth UI, global CSS or new notification feature.
- Existing stored-status/effective-status summary and filter behavior unchanged; no extra per-event list fetch or recurring polling. Any existing approved refresh on navigation/mutation preserved.

## 7. Mandatory real active-connection security tests

Add focused xUnit and real SignalR transport/Playwright integration tests in actual existing test infrastructure. Use disposable local PostgreSQL, actual auth endpoints/valid JWTs, controlled synthetic account mutation through existing authorized operations wherever available. If no existing operation for certain test state, use clearly documented local synthetic DB fixture mutation ONLY in isolated test database to represent committed real-world changes; never add production endpoints or bypass runtime auth. Verify mutation committed before triggering booking. Test transport event receipt/network payload, not UI visibility alone.

| ID | Scenario | Required evidence |
|---|---|---|
| SEC-01 | Baseline valid staff | Connected same-center Admin, Manager, Technician receive one appropriate event from actual newly committed booking; Technician no reference/detail/PII. Other-center/public/Customer/unauthorized role gets no event. |
| SEC-02 | Account deactivation while connected | Establish live connection, deactivate actual synthetic user, confirm DB mutation committed, create new booking; old connection receives zero booking events/payloads, other valid connected users still receive. Reconnect denied. |
| SEC-03 | TokenVersion/server revocation | Old token connected, revoke using actual canonical operation (or isolated fixture), verify old connection gets no post-revocation event. Fresh token if legitimately issued can reconnect/receive. No broad unauthorized token policy changes. |
| SEC-04 | JWT expiry while connected | Valid short-lived synthetic token using existing test infrastructure/auth policy, wait/control test clock as supported, ensure effective validated expiry reached, publish after expiry; zero delivery. Expired reconnect denied, fresh valid token allowed. Do not change live JWT TTL/clock skew. |
| SEC-05 | Role demotion/removal | Connected Manager/Admin loses management role or all staff eligibility; old connection cannot receive management payload or any unauthorized event; new reauthenticated Technician may receive generic only if actual current role allows. |
| SEC-06 | Role elevation | Existing lower-privilege token/connection does not silently gain management payload. Fresh authorized token/reconnect permitted only under actual current policies. |
| SEC-07 | Service-center removal/reassignment | Connected staff loses MAIN access or moves to SECONDARY; after committed change receives no MAIN events. Legitimate fresh connection receives only currently authorized centers, no leakage through old groups. Multi-center role behavior matches existing policy. |
| SEC-08 | Multiple tokens/tabs for same user | One stale/revoked token connection and one current valid connection; dispatch excludes stale connection, valid authorized connection gets one correct event. No blanket Clients.User leak, duplicate or stale group delivery. |
| SEC-09 | Logout, identity change and reconnect | Actual UI logout stops its connection/clears session state, no stale reconnect; identity/scope change closes old context, current fresh authorized session connects safely. Distinguish client logout from canonical server revocation. |
| SEC-10 | Offline/transport loss | Disconnect authorized staff, create booking; no offline replay after reconnect (approved). Authorized queue/detail/summary still shows persisted booking. No duplicate handlers, toast or sound after reconnect. |
| SEC-11 | Auth/scope/DB validation failure at dispatch | Simulate failure only at relevant test boundary; no unchecked group fallback or event to unvalidated recipient. Booking remains persisted with true 201 receipt; safe diagnostic, no token/PII. |
| SEC-12 | Unauthorized handshake/origin/client actions | Anonymous, Customer, invalid/expired/revoked token, unauthorized origin, forged group/center/join/publish, exact-path token extraction; rejected according to actual contract, no arbitrary recipient control. |
| SEC-13 | Commit and duplicate semantics | New 201 event after actual commit, replay 200 and conflicting 409 zero additional publish, invalid/429/rollback/status/link/ticket changes no event; one per eligible connected client. |
| SEC-14 | Concurrency boundary | Concurrent publication and committed role/token/center change, deterministic test ordering where possible; verify when revocation commits before recipient authorization/dispatch, no unauthorized event. Document possible in-flight pre-revocation delivery boundary, measure and address residual race; do not assert guarantees not implemented. |
| SEC-15 | Cleanup and resource bounds | Repeated connect/disconnect/reconnect, invalidation cleanup, bounded registry/dedupe, no stale connection metadata, no unbounded queries/handlers/logging, actual per-event authorization query count/latency measured where feasible. |

Use at least two independent centers and all actual authorized roles, real anonymous/Customer and restricted contexts. Assert negative results over a reasonable bounded observation period **after an independently verified positive event to another eligible connected client**, not only after timeout with no publisher activity. Ensure test event correlation IDs and actual prior/next state distinguish expected from stale events. Test both JSON payload received on wire and rendered UI. If supported, hold/control dispatch to prove ordering for SEC-14; do not claim deterministic race test merely by sleeping. Use synthetic test identities/unique keys/time and rate-limit-aware separate isolated runs; never disable auth/rates for convenience.

If any revoked, expired, inactive or cross-center connection receives unauthorized new event, mark security NO-GO, fix within scope and retest. If test blocked or existing auth semantics cannot safely support desired guarantee, report precise blocker and approval required. UI hiding alone or unit mock proof is insufficient. No false claim of instant revocation or durable offline delivery.

## 8. Real isolated four-tier environment and database protection

Create dedicated disposable PostgreSQL 16 cluster/database bound only to verified loopback, unique port/DB, no shared developer/production DB, no production dump or real customer data. Reconstruct from actual local canonical schema plus existing ordered migrations including 20261226_01_R631_ServiceBookingRequests.sql. Verify local environment/host/port/db/user/schema tracking/checksum and actual table/protected-account counts (historical 63|13|19 not live claim). Confirm effective connection configuration before any startup/test/build that may access DB. Existing Development/Testing remote host guard remains active. Stop on uncertainty.

Run actual .NET 10 local API, React local website and Angular local SCMS via safe isolated config copies/overrides. Preserve committed production configs/env secrets; no hardcoded production URL. Disable WhatsApp/OTP/other external senders per existing config, block external origins before runtime/browser (WhatsApp, fonts where appropriate, PostHog, analytics, SMS/email/tel navigation). Use actual local CORS/SignalR origins and separate browser contexts for guest/staff roles. Do not send messages/calls, only intercept link/open attempts. Use actual local JWT login/auth for synthetic identities; do not insert fake auth bypass in production source.

Record actual runtime ports, migration identity and counts, synthetic fixture strategy, commands and redacted API/SignalR/SQL/browser evidence. Preserve existing migration files/checksums. No new migration, no deleting user files or shared data. Repeat-run fixtures scoped and unique. Clean up only newly created disposable resources after verification. Prior Launch 03/07 local migration/restore and restart proofs remain historical; reverify current schema and application compatibility; rerun related tests as needed without accessing production.

## 9. Final full four-tier regression (mandatory, not only summary screen)

The Launch 07 report demonstrated backend tests/summary and PostgreSQL restart; it did not explicitly establish full React-to-SCMS journey after latest changes. Execute real browser end-to-end again after security patch and summary implementation. Use actual public React POST → .NET → PostgreSQL → live authorized Angular staff, no mocked booking persistence or SignalR success.

| Area | Required final verification |
|---|---|
| Public scope | Home, Services and booking accessible; all deferred nested/client/shop/customization/manufacturing and unknown routes redirect Home, no portal data fetch even stale client session, refresh/back-forward. |
| Service CTA/catalogue | Hero/category CTA preselection, all actual 17 srv codes/names verified against server, unknown slug safe; preserve package labels/prices/design. |
| Form | Existing three-step booking, required fields and optional email/address/brand/model/issues, valid mobile/bike type and exact date/time, no OTP, accessible mobile form, correct validation. |
| IST rules/reference | Future date/time, past/current rejected, device non-IST timezone and midnight handling, exact actual TimeOnly format; actual FWF creation-date IST receipt, no UI reference generation or slot promise. |
| Full/minimal submission | Real 201 full and minimal booking persisted with all normalized fields, server snapshot/history and Pending; optional null when omitted; no auto customer/bicycle/appointment/ticket creation. |
| Idempotency | Rapid click/Enter, actual commit then dropped response, same key payload retry returns 200 original ref, exactly one row/history and event; conflict 409 changed payload, safe error/uncertain state, no legacy POST/demo fallback. In-memory attempt does not survive refresh; document warning and no automatic re-post. |
| Angular Service Bookings | Actual Admin/Manager queue and dedicated detail/history reflect real persisted reference/full fields, pending first, server paged/global effective filters and mutually exclusive summary counts. Stored status= legacy filter unchanged. Actual two initial GETs as measured or justified difference, no unnecessary fan-out/polling. |
| Manual contact/status | Existing Admin/Manager detail tel:/wa.me controls target validated synthetic phone, no auto-send/status change. Explicit manual Confirm, Cancel with mandatory reason/history, rowVersion stale conflict handling, linked active-ticket cancellation blocked, no unauthorized mutations. |
| Registration/linking | Existing customer/bicycle screens, required attributes/serial validation, explicit verified links/ownership/center, no fake entities, Manager Admin-only screen restrictions preserved. Staff appointment linking only actually existing valid entity; no new mock/staff endpoint. |
| Manual ticket lifecycle | Simulate arrival, use existing manual ticket creation and link, canonical ticket state derives effective In Progress and Completed, no independent fake booking status, preserve completion locks/service history/financial rules. |
| SignalR | Real new booking reaches connected authorized staff only; SEC-01–15 scenarios, no unauthorized active-connection delivery, reconnect/live-only/optional sound and memory behavior, no replay or duplicate alert. |
| WhatsApp | Only after actual verified receipt, configured synthetic business destination and encoded minimal message/reference, no guest PII or spoofed sender, popup blocker fallback and missing config safe, no auto-repeat/open on failed request, no actual external navigation/message/call. |
| Runtime and security | Direct local CORS OPTIONS/POST including Idempotency-Key, real hub transport/origin/JWT, no tokens/PII in logs/storage/URLs, scoped staff list/detail/summary/mutations/links, no cross-center IDOR or global policy weakening. |
| Failure/recovery | Invalid input, 400/401/403/404/409/429/5xx/network/timeout/unknown receipt where applicable, safe UI and persisted status, no false success/error after commit, no repeated POST. |
| Existing systems | Staff login/user roles/dashboard, customer/bicycle, services, ticket intake/inspection/completion locks/history, invoices, inventory, accounts/report restrictions, existing demo-request/client appointment/portal and disabled OTP/messaging contracts unchanged. |

Repeat full suite on clean fixture and repeat-run where meaningful. Test legitimate roles/cases under actual rate-limit policy (reported 10/15m/IP); use separate isolated test instances/fixtures as needed without weakening production policy. Do not fake success because rate budget exhausted.

Reverify Launch 07 edge test evidence against final source:
- 9999 daily counter exhaustion/concurrency, safe rejection, same-key replay at exhaustion and next IST day rollover, no partial row/event.
- Actual HTTP 429 after allowed requests using real rate policy, no accepted DB row/event from rejected request; no bypass/auto retry.
- Disposable database stop/start and persisted bookings/history/ref/summary and original receipt replay, readiness recovers; live alerts not persisted.
Run existing tests and real local probes as feasible; if a previous scenario not rerun, clearly mark historical vs final verified evidence. If security patch changes booking/publisher paths, re-run affected edge checks explicitly. Record exact commands, output and observed results, no certifying from historical counts.

## 10. Build, tests, visual and performance evidence

Execute actual project commands:
- .NET Release build, focused security tests and full xUnit regression at least twice consecutively on same confirmed disposable DB or actual documented fixture-reset approach that proves repeat-run safety. Historical 173/173 is baseline, not final total; add tests for actual security scenarios. Preserve prior test behavior, deterministic unique keys/time and scoped cleanup. No skipped/mocked-only claim.
- Angular full Vitest/regression, focused notification lifecycle/token/scope/cleanup specs, production build, applicable lint/type checks. Historical 127/127 is not new evidence; report actual counts/warnings and regressions, no NG0100/new console errors.
- React actual available test/lint/type/build and full real browser four-tier journey. Do not add unnecessary test frameworks or dependency upgrades. Record commands/exit codes/timing, actual test totals and missing/blocked tests. No invented pass.
- Playwright or existing browser harness full positive/negative real local flows, distinct browser contexts/transport clients as needed. Measure actual per-event authorization query count/candidate recipients and latency, bounded timeout, no unbounded per-connection query or extra initial list GET. Prior observed delivery window ~1.83s was historical isolated result, no production SLA. Prefer reasonable batch validation without sacrificing current-authority check; explain tradeoff.
- Capture matched screenshots React Home/Services/booking/actual receipt and SCMS dashboard, topbar bell/toast/notification state/detail/summary/list and responsive behavior at 1440x900, 768x1024, 390x844 and 320px where relevant. Verify no 0px-root-overflow regression, hidden/deferred routes remain gated, existing style/animations/fonts/service content preserved. Avoid global overflow hiding, UI redesign or fabricated real photos. Check keyboard/focus/labels, audio default off opt-in and error states.

Keep existing 20 photo slots/fallbacks, actual photographs PENDING CLIENT ASSETS (D09). No client asset generation or unapproved replacement. If owner supplies photos in separate phase, reverify visual acceptance before release.

All individual results PASS / FAIL / NOT RUN / BLOCKED. Reproduce and fix only in-scope issues, retest affected and full relevant regression. If a necessary fix extends scope, stop affected work and request approval. Do not reduce assertions, relax security, hide failure, alter schema or treat UI-only success as authorization proof.

## 11. Client UAT and release readiness handoff

Read existing launch-07-client-uat-checklist.md and launch-07-release-readiness-report.md. Preserve actual client signoff fields and prior notes; append a dated Launch 07.1 technical verification amendment with evidence, not fictitious approval. Maintain separate engineering validation vs client acceptance. If UAT has not been performed, status PENDING CLIENT SIGN-OFF; use actual owner supplied signoff only when available. No client screenshots/credentials or real data in logs.

Carry forward UAT requirements: Home/Services/booking scope and approved photo assets, full form/receipt, live connected staff alerts and same-center limits, Technician generic, offline no replay, manual customer Send and staff phone/WhatsApp, summary/effective filters, manual confirmation/cancel/register/link/ticket, responsive design and existing operations. No actual messaging/call without separate explicit authorization; link verification only. Supply updated defect log and client test cases for security gap as technical supplement, not require client to perform security attacks.

Document final Launch 08 prerequisites without executing them:
- Approved actual workshop photography, actual client UAT/signoff and final owner review.
- Owner-supplied approved production VITE_WORKSHOP_WHATSAPP_NUMBER and actual production origins/API URLs/config; do not guess numbers/URLs or reveal secrets. Meta/OTP remain disabled; actual external send/call NOT AUTHORIZED/NOT TESTED.
- Production baseline/migration verification (existing approved migration still pending production unless separately evidence), backup/restore/release sequencing and rollback plan. Reverse migration dropping booking tables is destructive once real data exists. No production action, including read-only query, before explicit authorization.
- Existing single-instance SignalR connection registry/group assumption; if deployment multiple instances, need separately approved compatible topology/scale-out/security review. Do not claim production topology verified or implement backplane. WSS/HTTPS, origin policy, reverse-proxy WebSocket support and existing hosting constraints to verify in authorized Launch 08.
- Live-only best-effort offline/restart limitation; popup blocker fallback; user's actual WhatsApp account may differ from entered phone; in-memory idempotency across refresh limitation; Manager linked Admin-only links; no staff appointment endpoint; existing service-center restrictions. Preserve scope and disclose any residual race/security gap, do not waive security because launch date.

## 12. Mandatory roadmap maintenance and report artifacts

Read actual master IMPLEMENTATION-ROADMAP.md, launch baseline, latest approved decision register and Launch 01–07 records before changes. Preserve all historical logs and baseline.

Append a dated Launch 07.1 execution log (actual date/time IST):
- Approved scope, actual source roots/branches/HEAD/pre-existing changes and root-cause evidence.
- Actual server-side authorization/dispatch correction, existing canonical checks reused, per-connection expiry/TokenVersion/role/center lifecycle, race/connection invalidation/failure behavior, file/test changes. Mark technical implementation choices, no new product decisions.
- Actual isolated DB/transport/browser evidence for SEC-01–15, post-commit/no replay, query count/latency and failure/cleanup behavior, full four-tier regression and edge test commands/counts/results.
- Existing contracts/schema/design/D01–D20 and D07 live-only preserved, no new features, no production/Neon access, no actual messages/calls, no commits/pushes/deployment.
- Actual limitations/blockers, client UAT/photo/business number pending, final engineering/security verdict and Launch 08 prerequisites/next action.

Append technical follow-up to decision register only if necessary to record scope authorization/conventions, preserving D01–D20 and earlier amendments. Do not invent new D-number business approvals. Update actual Launch 07 release-readiness report with dated evidence/amendment and client UAT checklist status; do not rewrite historical results or blank signoff as accepted. Save a focused Launch 07.1 security and final regression report under actual launch docs directory using existing conventions (suggested launch-07.1-security-and-regression-report.md), redacted evidence paths and actual defect/retest register. Verify appended master roadmap and relevant docs by reading back; report exact paths. If access/write blocked, return proposed append-ready records rather than falsely claim update.

## 13. Final gate verdicts and definition of done

Return complete evidence-based Markdown report with independent verdicts:
1. Executive summary and source/root-cause analysis, actual scope/branches/HEAD/working tree before and after.
2. Actual canonical authorization model and correction, exact connection metadata/validation/dispatch/lifecycle/expiry and race-boundary explanation; role/center payload and failure semantics.
3. SEC-01–15 real test evidence (including negative wire receipts and positive control, not merely UI), before/after gap reproduction, real local environment/cleanup.
4. Actual full four-tier regression, status summary/filter compatibility, remaining backend edge verification, React/Angular/.NET build/test totals/commands/results, visual evidence and request counts.
5. Files changed and all preserved contracts, schema and D01–D20, no notification persistence/new features, no unauthorized external or production action.
6. Actual documentation/roadmap updates, client UAT/photo/number/production prerequisites, residual risk and next action.

| Gate | GO evidence / failure requirement |
|---|---|
| Active account deactivation and TokenVersion revocation | Actual previously connected stale client receives no unauthorized event after change committed, positive authorized control receives; otherwise security NO-GO. |
| JWT expiry | Real active expired client suppressed, stale reconnect rejected, canonical auth policy preserved. |
|Role and center changes | Real downgrade/reassignment removes old access; no unauthorized management fields or cross-center leak; legitimate fresh access only. |
| Reconnect/logout/multiple sessions | Actual lifecycle, old token/scope excluded, no duplicate handlers, safe cleanup, no offline history replay. |
| Post-commit/idempotency/failure | Existing booking durability/status/ref unchanged; new event only, replay/rollback/failure no unauthorized duplicate, safe receipt after notification failure. |
| Four-tier final regression | Real React to .NET to PostgreSQL to Angular including SignalR, actual post-change evidence; no mock-only certification. |
| Existing contracts/design/schema/build/tests | No breaking change or new migration, full applicable regression and builds pass, approved design preserved; disclose pre-existing warnings. |
| Roadmap and readiness docs | Actual verified append/readback; client signoff not fabricated. |
| Photography | PENDING CLIENT ASSETS unless separately supplied/approved and verified. |
| Client UAT | PENDING CLIENT SIGN-OFF if not actually completed. |
| Manual WhatsApp/phone | Link behavior verified; real send/call NOT AUTHORIZED / NOT TESTED absent separate approval. |
| Production readiness | NO-GO / NOT AUTHORIZED for production operations. |

Use GO / CONDITIONAL GO / NO-GO with actual evidence and PASS / FAIL / NOT RUN / BLOCKED per test. Local engineering GO requires all critical security states and full final regression successfully verified; unresolved authorization leak or untested critical active-connection scenario is not a security GO. Do not hide residual concurrent/in-flight revocation limitation or claim exactly-once live delivery; explain actual boundary and escalate if it prevents safe release. Local engineering GO does not equal client/production GO.

**STOP before Launch 08.** Do not access Neon or any production resource, send actual call/message, run migration on production, commit, push or deploy. Obtain explicit separate owner authorization for production steps after security closure, actual client UAT, approved photography and remaining release prerequisites. The 01 January 2027 target does not override security, data integrity, client signoff or deployment approval.
