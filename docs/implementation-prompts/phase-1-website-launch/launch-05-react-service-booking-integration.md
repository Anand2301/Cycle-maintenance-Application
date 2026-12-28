# Launch 05 — React Service Booking Integration

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 26 December 2026 (IST)  
**Target public launch:** 01 January 2027 (IST)  
**Execution type:** Scoped React implementation, existing design preservation, full isolated React → .NET → PostgreSQL → Angular SCMS integration verification  
**Prerequisites:** Launch 01 audit, Launch 02 route/CTA preparation, Launch 03 backend contract and local migration rehearsal, Launch 04 Angular SCMS integration  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md (D01–D20), launch-03-api-contract-handoff.md, actual Launch 01–04 reports, approved specifications and IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 05 only. Do not implement Launch 06 or perform any production actions.

## 1. Objective and completion target

Replace the safe interim disabled booking preview in the existing React website with a functional guest service request submission using the already implemented public POST /api/service-bookings endpoint. Preserve the existing FreeWheel Factory React design, three-step booking experience, public release route restrictions, service package content, animations, typography, colors and code for deferred features.

Every successful submission must durably store the complete booking in isolated PostgreSQL, return the actual server-generated FWF reference and Pending status, and be visible to authorized Admin/Manager staff on the existing Angular Service Bookings queue and dedicated detail page. Provide accurate receipt, stable idempotency and recoverable error handling, without customer login/OTP or automatic confirmation.

Fix the pre-existing Services page horizontal overflow through the smallest targeted layout correction, not a redesign or blanket overflow suppression. Complete real local cross-application verification; do not rely on mocked booking persistence. Notification mechanism remains D07 PENDING CLIENT DISCUSSION and is deferred to Launch 06; a visible staff queue is not proof of notification delivery.

## 2. Approved decisions (D01–D20)

Read the actual workspace decision register and amendments before implementation. Preserve all approved decisions and history; where old provisional requirements conflict, latest approved decisions control.

| Decision | Binding requirement |
|---|---|
| D01 | Separate ServiceBookingRequests table. Reuse Launch 03 additive migration; do not modify DemoRequests or Appointments integrity. |
| D02 | Exact preferred date and time, interpreted in Asia/Kolkata, not a time window or reserved slot. |
| D03 | Additional issues/complaints optional. |
| D04 | Email and address both optional. |
| D05 | Existing 17 website service packages; validate identifiers server-side and persist server-derived name snapshot. |
| D06 | Staff management Admin and Manager only, within authorized service-center scope. |
| D07 | Staff notification mechanism PENDING CLIENT DISCUSSION. No polling interval, SignalR, external messaging, unread model, notification storage/API or channel approved. |
| D08 | Public Home, Services and booking only; hidden deferred navigation and direct deferred routes redirect to Home. |
| D09 | Existing image slots prepared; real client-approved workshop photographs added when supplied. No invented photos. |
| D10 | Staff confirms availability manually via phone or WhatsApp; no automatic confirmation or messaging. |
| D11 | Allow future date/time preferences; staff manually checks availability. No invented working hours, holidays, slot capacity, time windows or lead-time rules. |
| D12 | Mandatory nonblank cancellation reason, as supported by backend (reported <= 500 characters). Staff-only existing behavior. |
| D13 | Staff manually registers/links customers and bicycles. No auto-registration from guest submission. |
| D14 | Staff manually creates and links service ticket on bicycle arrival. Effective status derived from existing ticket lifecycle. |
| D15 | Booking reference FWF-YYYYMMDD-XXXX, using booking creation date in IST, approved four-digit daily counter. Display actual server reference; never generate in browser. |
| D16 | SCMS navigation label Service Bookings. |
| D17 | Status summary cards and server-paginated booking list; real scoped counts only. |
| D18 | Pending-first default list. |
| D19 | Dedicated staff booking detail page. |
| D20 | Reuse existing customer and bicycle registration screens and link records. |

Required guest fields: name, mobile, bicycle type, service package identifier, preferred date, exact preferred time. Optional: email, address, bicycle brand/model and additional issues. Verify exact DTO naming/types and approved limits from actual Launch 03 endpoint/handoff. Do not add unrelated required fields, fake customer identity, price inputs, serial number requirement for guest (existing staff bicycle workflow remains separate), or public payment.

## 3. Mandatory discovery and baseline

Before changes:
1. Locate actual CycleMaintenance.code-workspace and repository-level instructions, actual roots, package versions, branches/HEAD and Git status. Historical hints: React freewheel-development/freewheel-frontend-demo (main @ 61ef621), Angular SCMS cycle (resetpassword @ fc90d0c), Angular reference bicycle-service (ssversion), backend Cycle-maintenance-Application (feature/phase-03-canonical-backend @ 1108fac). Current source is authoritative; preserve existing dirty/untracked user work, including uncommitted Phase 18/18.1 and Launch 01–04 changes. Do not reset/clean/checkout or overwrite.
2. Read actual master roadmap (historically backend docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md), launch baseline, updated D01–D20 register, approved specifications, Launch 01–04 reports and actual launch-03-api-contract-handoff.md. If handoff inaccessible, inspect endpoint DTOs and local Swagger/runtime; document missing evidence, do not guess fields.
3. Inspect React package manifest, existing Vite environment/runtime conventions, router, layout, navbar/footer, Home/Services, ServicesHero, CategoryPanel, CTA helpers and service data, bookingPackages.js, Appointment.jsx, appointmentService.js, apiClient.js, client-portal.css and services.css. Verify exact paths and actual form stages, validation, service preselection, safe disabled submit from Launch 02, global styles, breakpoints, asset slots/fallbacks and retained client portal code.
4. Inspect Launch 03 API and migration source (ServiceBookingCatalog.cs, ServiceBookingEndpoints.cs, 20261226_01_R631_ServiceBookingRequests.sql, tests and contract handoff); verify actual status codes, DTOs, header, TimeOnly parsing/serialization, allowed bicycle types (reported seven), 17-package mapping, idempotent replay, error format, rate policy and CORS configuration. Read only.
5. Inspect Launch 04 Angular typed booking models/service, overview/detail routes, guards, list filters/metadata, history formatting and link/state actions. Verify actual path (reported /service-bookings and /service-bookings/:id), actual Angular 21.2 / PrimeNG 21.1.9 / Tailwind 4.3.3 / Vitest 4.0.8 report and existing API base config. No Angular edits.
6. Verify baseline React build/checks and local browser behavior: public routes, booking disabled preview, all 14 reported category CTAs and 17 packages, desktop/tablet/mobile design. Use safe local overrides and block external requests before starting browser/apps; never hit production endpoint.
7. Capture matched baseline screenshots and overflow measurements at 1440x900, 768x1024, 390x844, plus relevant breakpoint neighbors and narrow mobile (e.g. 320px), after fonts/media stabilize. Record actual scrollWidth/clientWidth, offending elements and baseline route/access before implementation.

Prepare an evidence-based baseline and mapping of source files/forms → actual JSON/header → PostgreSQL → SCMS list/detail. If actual backend is not ready or contract conflicts with latest approved decisions, stop affected work, identify exact issue and request scoped approval; do not hide mismatch with fake receipts or legacy form.

## 4. Allowed modifications and safety boundaries

Allowed:
- Existing React target source, narrowly scoped guest booking form/validation/receipt/API integration and targeted Services overflow CSS, related tests and safe local configuration examples.
- Approved actual photographs only if owner has supplied them, explicitly confirms permission and integration is within requested scope; otherwise preserve ready slots/fallbacks and report pending. Do not delay core booking integration.
- Read-only inspection of existing Angular SCMS, .NET backend, database migrations and bicycle-service reference.
- Disposable local PostgreSQL 16 with existing migrations, local .NET/React/Angular runtime and synthetic fixtures for verification. No new migration.
- Scoped documentation, test evidence and mandatory roadmap updates.

Prohibited:
- Any production/Neon access (including reads, DNS/connection tests, backup, migrations, API calls, hosting or deployment), real customer data or real live bookings. Use synthetic data only.
- Actual WhatsApp/SMS/email/phone calls, provider activation, auto-popup wa.me, automatic notification/confirmation, OTP, new notification APIs/storage/polling/SignalR/unread indicators.
- Changes to Angular SCMS, bicycle-service, backend source, existing migrations, schema/constraints, routes/contracts/authorization, existing demo-request endpoint, service catalogue/ticket accounting/finance logic. If a backend issue blocks integration, report precise gap and request separate approval.
- React redesign, global CSS reset, new UI framework, replacing booking layout/hero, deleting deferred features, reactivating shop/portal, mass formatting/dependency upgrades, arbitrary refactor, hardcoded production API/credentials, Git commits/pushes/deployments/destructive operations.

Use existing project architecture, dependencies and package manager. Do not loosen security to make E2E pass. Do not change production or committed runtime settings; use isolated local environment overrides or sandbox copies. Preserve previous changes.

## 5. Actual backend contract and mapping

The Launch 03 report established:
- POST /api/service-bookings is anonymous with InquiryPolicy (10 requests/15 minutes/IP, verify actual source), requires Idempotency-Key header (8–100 characters), returns 201 for creation, 200 for identical replay, 409 for same key/different payload, resolves active MAIN service center server-side and allocates atomic IST daily reference.
- GET /api/service-bookings is authorized Admin/Manager, center-scoped, server paginated; GET /api/service-bookings/{id} returns full fields/history. Staff status PATCH and link POST require actual expectedRowVersion; not called by public React.
- Actual wire format, headers, API response/error shape and data field names must be read from launch-03-api-contract-handoff.md and source and verified against isolated runtime. Do not treat the illustrative JSON below as established DTO if actual contract differs.

### 5.1 Proposed mapping to verify (document final actual mapping)

| Field | Required | Mapping rule |
|---|---|---|
| name | Yes | Trim and validate using backend bounds. |
| phoneNumber | Yes | Actual normalization/validation per backend, support approved Indian/local and E.164 format. |
| bicycleType | Yes | Actual trusted bicycle-type code or label per contract, not arbitrary text. |
| servicePackageCode | Yes | Actual srv-01–srv-17 identifiers; server derives snapshot. |
| preferredDate | Yes | Local calendar date in invariant YYYY-MM-DD format, according to actual contract. |
| preferredTime | Yes | Exact IST local time in actual accepted TimeOnly format (verify HH:mm or HH:mm:ss, no timezone offset conversion). |
| email | No | Validate only if provided; normalize blanks according to actual contract. |
| address | No | Validate only if provided. |
| bicycleModel | No | Optional brand/model if actual contract supports it. |
| issueNotes | No | Optional bounded description, preserve user text safely. |

Example only (synthetic, verify actual field names and accepted formats):
```json
{
  "name": "Synthetic Booking Test",
  "phoneNumber": "+919000000000",
  "bicycleType": "<verified-bike-type-code>",
  "servicePackageCode": "srv-04",
  "preferredDate": "2027-01-03",
  "preferredTime": "10:30:00",
  "email": null,
  "address": null,
  "bicycleModel": null,
  "issueNotes": "Synthetic brake check"
}
```

Only transmit actual approved DTO fields. Do not send client-computed name snapshot, price, booking reference, status, source, serviceCenterId, customer/cycle/ticket/appointment IDs, auth role, notification channel, staff actor or availability claim. Server owns these values. Idempotency key is sent via exact required header, not guessed body field. Do not submit legacy 4-field POST /api/demo-requests, duplicate requests to both endpoints, or fallback to that endpoint on error.

### 5.2 Catalogue reconciliation
Validate current public catalogue against actual backend ServiceBookingCatalog mapping and Launch 02/03 handoff. Report full mapping including current website IDs, labels, expected backend accepted code and service-category CTA slug. Historical package list to verify:

| Code | Website package name reported |
|---|---|
| srv-01 | General Bicycle Service |
| srv-02 | Premium Complete Service |
| srv-03 | Drivetrain Deep Clean & Tune |
| srv-04 | Hydraulic & Mechanical Brake Service |
| srv-05 | Bicycle Eco-Wash & Detailing |
| srv-06 | Performance & Race Service |
| srv-07 | Suspension Fork & Shock Service |
| srv-08 | Professional 3D Bike Fitting |
| srv-09 | Cleat Alignment & Fitting |
| srv-10 | Wheel Truing & Hub Overhaul |
| srv-11 | Tyre, Tube & Tubeless Conversion |
| srv-12 | E-Bike Diagnostics & Electrical Service |
| srv-13 | Custom Component & Accessories Installation |
| srv-14 | Comprehensive Bicycle Health Audit |
| srv-15 | Pre-Owned / Used Bike Inspection |
| srv-16 | Box Bike Unboxing & Pro Assembly |
| srv-17 | Emergency Roadside / Doorstep Assistance |

Do not change package names, prices, catalogue membership or assign arbitrary DB Services.Id. Preserve service selection and existing ?service=<slug> links. Verify category slugs map to appropriate valid package IDs, including reported brake → srv-04; user can select any of all 17. Unknown/invalid query slug should fall back to unselected/valid explicit selection, not fabricated package. No raw query values sent as trusted package ID. Backend rejects unknown identifiers; server snapshot is authority. If real mappings conflict, report and resolve with owner before changing catalogue.

## 6. React API client and runtime configuration

Reuse existing apiClient.js / appointmentService.js or actual equivalent. Implement minimal scoped typed/documented booking request/receipt mapping consistent with current JS/TS architecture. Do not replace global API client, auth store, React Router, package manager or existing client portal services.

- Use existing VITE_API_BASE_URL / runtime conventions; normalize trailing slash and API prefix without double /api. If config absent/invalid, show safe booking unavailable message, prevent submission, no stale fallback to production or legacy endpoint.
- Guest submission is anonymous: do not attach a stale customer/staff bearer token from retained client portal store, do not redirect to login/OTP. If common interceptor injects token, add only necessary explicit anonymous path option without weakening other APIs.
- Set actual Content-Type and Idempotency-Key header; handle 201 and 200 replay per wire contract. Only show receipt after verified valid response including actual reference and Pending status/approved semantics. Treat malformed/unexpected 2xx as ambiguous, not a fabricated success.
- Handle CORS preflight for Content-Type and Idempotency-Key at actual local origin; verify existing backend allows them and preserve Angular origins. Do not add wildcard credentialed CORS, disable security, edit backend config or use a proxy to claim direct CORS pass when not tested. If blocked, document exact OPTIONS response and separately approved local override needed; safe local test override/proxy may be used transparently, real direct-origin compatibility remains conditional until verified.
- Use existing safe HTTP error convention, bounded timeout/cancellation if appropriate. An abort, timeout or browser network error does not prove server rollback. Do not automatically retry POST with new key or send real provider traffic.
- Do not expose credentials, WhatsApp tokens, DB connection strings or provider hostnames in newly added frontend bundle/config. Existing deferred code remains intact; verify no new sensitive data. Browser logs and test reports redact names/phone/address/notes, tokens and headers as appropriate; use synthetic fixtures.

## 7. Existing form activation and validation

Re-enable only the existing Phase 1 public appointment route/form when the new API configuration and contract are valid. Remove obsolete interim disabled-preview copy and reference-only field labels from actual submitted fields. Preserve current three-step layout and visual style, component hierarchy, typography, progress indicators, spacing, colors and animations. Do not create a second form, modal or new landing page. Add only exact preferred time field, validation messages, submit/receipt/error states or minimally necessary existing controls.

- Inspect the existing form order and reuse it: customer/contact, bicycle/service, scheduling/review as actually implemented. Preserve entered values when transitioning back/forward between steps. Validate step fields before progression and all required fields again before submission; use existing input conventions, labels, keyboard handling, focus and error styling.
- Required name/mobile/bicycle type/service/date/time. Optional email/address/model/issues: accept absent/blank consistently; validate only supplied data and match actual backend bounds. Do not require full address, email, serial number, OTP or an authenticated account.
- Use actual allowed bicycle types and packages. Preserve preselection from services category CTA and allow correction or explicit selection. Do not silently submit invalid default.
- Date and exact preferred time must combine to a future local IST instant. Allow later today, future dates; reject past or now per actual server precision. Use invariant local date/time representation and compute current IST from trusted browser clock for UX (server authoritative). Do not parse YYYY-MM-DD through UTC Date constructor and shift dates, assume device local timezone equals IST, or convert preferred time to UTC in request unless actual backend explicitly requires it. Test browser different timezone and IST midnight boundaries; backend remains authority if clocks differ.
- Clearly label time as "Preferred time (IST)" and schedule preference as subject to workshop confirmation. No availability check, slot reservation, morning/afternoon substitution, invented business-hour/holiday/lead-time/time increment restrictions beyond actual contract. Native or existing styled date/time input may be used; match exact accepted precision, accessibility and mobile behavior.
- Present concise appropriate consent/contact notice using existing approved wording if available (staff will contact customer about request). Do not fabricate a privacy policy, marketing consent or promise response time. If policy is missing, flag owner decision for release.
- Lock submit during in-flight request, prevent accidental multiple click/Enter submissions, show loading indicator, do not progress to success until server receipt; on errors keep recoverable inputs and focus relevant field. Support keyboard/mobile form and assistive labels. No automatic popup or outbound message.

## 8. Idempotency, duplicate prevention and ambiguous outcomes

Stable per-logical-submission idempotency is mandatory. UI locking alone is insufficient. Follow actual key requirement (8–100 chars reported). Use cryptographically random UUID/high-entropy token generated once for each logical valid request, through browser-supported secure generator (e.g. crypto.randomUUID in secure/local contexts; safe existing equivalent if needed). Do not use time-only/random small number/name/phone/date/service concatenation or hardcoded key.

Define and test a small explicit submission state machine: editing → submitting → success OR definite validation/rejection OR uncertain outcome → explicit retry/recovery.

1. Before first submission, normalize payload exactly per contract and capture a stable snapshot associated with key. Avoid generating key during render or for every click. Reuse the exact key and same logical normalized payload for every retry after timeout, network loss, 5xx/429 or unknown/malformed response when persistence may already have occurred. No parallel submits. No automatic retry unless existing contract and bounded behavior explicitly support same key; prefer user-initiated retry with backoff guidance.
2. On first valid 201 or verified 200 replay, show same returned reference, mark completed, disable repeat submit for that logical booking, present explicit "Book another service" only if existing UX supports it. New distinct booking requires deliberate new action and new key; no accidental re-post on re-render/refresh/back.
3. If backend returns definitive validation error before commit, preserve form, allow correction and use a new key only when logically different payload is intentionally submitted and safe per actual contract. Never reuse same key with changed payload. If previous outcome is uncertain, preserve original key/payload for retry, warn that original request may have been accepted, do not silently generate new key or modify/resubmit as a new booking. Provide safe explicit recovery path (retry unchanged, or contact workshop if cannot verify), not fake failure/success.
4. On idempotency conflict 409, do not silently generate another key or auto-resubmit. Explain possible prior request/payload conflict safely, retain appropriate context, guide user toward explicit recovery according to verified backend contract. No public reference lookup endpoint or guessed customer lookup.
5. Handle 429 honestly, respect supported Retry-After (if exposed) and do not loop retries; reuse key for same attempt. Treat browser cancellation/navigation as uncertain if request may have reached server. Distinguish aborted read response from transaction rollback. Do not promise duplicate prevention across unrelated new keys or devices.
6. Keep booking PII and normalized payload only in current form/attempt memory, not localStorage/sessionStorage/query strings/analytics/console/URLs. If existing safe approved mechanism can preserve only non-PII retry metadata across refresh without exposing secrets or replaying changed requests, evaluate and document exact tradeoffs; otherwise keep in-memory retry, warn about leaving/reload while in flight when appropriate, never claim recovery across refresh if not supported. No automatic re-submit on refresh. Do not persist a raw payload or a guessable PII-derived fingerprint in browser storage.
7. Verify actual server replay 200 same reference and same single DB row/history, conflict 409 on deliberately changed payload with same key (test harness only), distinct legitimate requests with different keys, repeated click and React rerenders, lost success response after actual commit, retry using same key/exact payload. Use local response interception only to simulate transport failure after real backend commit, not to fake successful persistence. Record actual evidence.

## 9. Receipt and error UX

On accepted server response, display actual booking reference and Pending status using existing booking confirmation visual conventions; no fake example reference in production UI. Example copy (adapt existing tone):
- Heading: "Service request received"
- Pending confirmation
- Booking reference: actual server value (FWF-YYYYMMDD-XXXX; creation date in IST)
- "Thank you for choosing FreeWheel Factory. Our workshop will contact you by phone or WhatsApp to confirm your preferred appointment."

Do not call the request "confirmed", promise the preferred time is available, claim notification/WhatsApp delivered, expose internal UUID/PII, automatically open WhatsApp, email or SMS, request payment, or direct to disabled client dashboard. Provide safe home/services navigation and optionally copy reference using existing UI, with honest copy feedback. Render no receipt until actual positive contract response. If server returns different status semantics than expected, validate real contract and present accurate state; report inconsistency instead of assuming.

Map real validation errors to appropriate fields (400 or actual code). Preserve form on recoverable errors. 401/403 from public endpoint indicates misconfiguration; do not redirect to login or retry unauthorized mutation. 404 indicates route/config mismatch, no fallback to demo requests. 409 distinct idempotency conflict handling as above. 429 safe wait message. 5xx/network/timeout/invalid receipt: outcome unknown if request may have been committed; offer retry with same key. Do not expose raw stack traces or SQL errors. No repeated retry loops, unsupported notification or hardcoded success. Test with actual real API where feasible; for forced negative network/UI cases intercept safely and distinguish real vs mocked responses in report.

## 10. Preserve public routes, design and fix Services overflow

### 10.1 Route and design preservation
Launch 02 approved Home (/), Services (/services), appointment (/appointment) only. Maintain existing direct-route redirects to Home (replace) for /shop and nested product, /customization, /manufacturing, /client and /client/* and deferred/unknown paths as implemented. Keep Home/Services/Book a Service desktop/mobile navigation and CTA wiring, no portals/OTP/shop visibility. No auth session bypass, no deferred content flash or data fetch. Preserve SPA fallback (reported public/_redirects), browser back/forward, deep link and refresh behavior. Keep source files of deferred features; no reactivation or deletion.

Preserve hero video, fonts, colors, gradients, logo, layout, styles, animations, media slots, service package content, responsive breakpoints and marketing copy apart from necessary booking labels/feedback and targeted overflow correction. Use current React style conventions. No global CSS reset, library replacement, new theme or redesign.

### 10.2 Horizontal overflow correction (explicitly approved)
Launch 02 reported /services:
- 1440px viewport, 1442px content (+2px).
- 768px viewport, 770px content (+2px).
- 390px viewport, 403px content (+13px).
Verify current reproduction and exact offending elements before patching; do not assume old numbers are unchanged. Use browser DOM/DevTools measurement (documentElement.scrollWidth/clientWidth, body and element bounding rectangles) at all target widths, inspect layout causes in services.css and actual components, including grid/flex min-width, width/padding/border, negative margins, viewport units, transformed decorative elements, SVG/media, long text and breakpoint behavior. Distinguish deliberate inner scroll region from root-page horizontal overflow.

Apply smallest scoped fix addressing actual cause (e.g. appropriate min-width:0, box-sizing, max-width, grid sizing or wrapped content as evidenced). Do not blanket body/html overflow-x:hidden/clip or hide overflowing content to make measurement pass; do not suppress purposeful inner scrolling, clip focus indicators, reposition arbitrary unrelated sections or change global theme. If an intentional decorative layer extends beyond viewport, scope safe overflow containment to that layer only with evidence that nothing necessary is clipped. Test mobile nav/open states and service buttons.

Re-measure root horizontal overflow: target document scrollWidth <= clientWidth (0px overflow) on /services at desktop/tablet/mobile and narrow widths. Check nested tables/cards/media and legibility. Ensure / and /appointment remain overflow-free. Capture before/after matched screenshots, isolate intentional changes, verify no hero/section redesign, no unrelated layout regressions. If root cause cannot be fixed within scope, report evidence and conditional gate, do not fake 0px by masking.

### 10.3 Photography
Launch 02 prepared 20 service photo slots, 0 real approved photos as reported. Preserve existing asset manifest README and safe blueprint fallbacks where actual assets absent. Do not generate stock/AI photos or claim real workshop photos. If explicitly approved client assets supplied for this phase, integrate only into existing slots following existing crop/alt/performance guidelines, report exact slots; otherwise leave D09 PENDING CLIENT ASSETS. Final public release remains conditional on approved imagery.

## 11. Real isolated cross-stack integration setup

Before starting any app that can connect, prove loopback-only configuration and environment. Use dedicated disposable PostgreSQL 16 on unique local port/database, separate local .NET backend, React frontend and Angular SCMS. Reconstruct actual canonical local schema and all existing ordered migrations including 20261226_01_R631_ServiceBookingRequests.sql, using migration tracking conventions. Earlier local report 63 tables / 13 migrations / 19 protected accounts is a baseline hypothesis only; verify actual local object counts/checksums. No new migration or SQL change, no production dump/real customer data, no reuse of real/shared DB. Seed only synthetic workshop MAIN/authorized staff identities/fixture data as supported. No real login provider, outbound messaging or notification activation; preserve disabled default.

Use app-specific safe local environment overrides or isolated static SPA copy for Angular config. Preserve committed public/config.json, React .env production config and backend config. Verify effective host/port/db/environment and local request routes; separate browsers/contexts for guest, Admin, Manager, restricted roles. Block third-party telemetry and messaging at network boundary before browser starts (Launch 04 reported PostHog outbound traffic; also block Google Fonts or use local baseline where possible, compare same rendering conditions). Allow only necessary local API/static resources for engineering verification; report any accidental external traffic as a limitation. Never send synthetic booking payloads to a third-party service. Do not alter unrelated analytics source code solely to pass tests; use test interception/isolated config.

Exercise actual public React form via real browser → actual POST → real .NET response → verify same persisted DB record/history/reference → authorized Angular list and detail using returned data (not mocked list). Verify status Pending and full fields, server package snapshot, exact IST time, optional null handling, no customer/cycle/appointment/ticket creation, no notification or external messages. Use synthetic staff accounts with existing JWT auth. Authorize local test mutation where needed to verify staff manually confirms/cancels in existing UI; no change to existing Angular/back-end code. No actual phone call or WhatsApp. Report whether DB query used local read-only verification after submission.

Record exact local host/port/db, schema version evidence, safe test fixture strategy, commands, observed network status (redact PII/tokens), screenshots and cleanup. Stop and remove only disposable resources created in this phase, not user databases/files.

## 12. Test plan and required evidence

Run actual React existing lint/type/test/build commands, use existing Playwright/browser tooling where feasible and no unnecessary dependencies. Add focused regression tests for mapping/validation/idempotency/errors/route and any existing framework conventions. If React has no unit harness, use focused existing browser E2E or minimal supported test tooling with justification; do not claim unexecuted test passed.

| Area | Required verification |
|---|---|
| Route regression | /, /services, /appointment direct/reload, back/forward; all deferred/unknown paths redirect Home incl. retained fake session; no portal requests |
| CTA and catalogue | Hero and all actual category CTAs, valid preselection, unknown slug safe fallback, all 17 packages selectable and mapped to actual server IDs; no price/name changes |
| Form UX | Existing steps, next/back preserves fields, required rules, optional blank/null, mobile keyboard/accessibility/focus, no OTP |
| Exact IST time | Later today, future date, past/current time rejection, invalid input, midnight/UTC rollover, browser timezone not IST, accepted actual time precision; no invented slot limits |
| Real full persistence | React submit actual valid complete payload, HTTP 201, server reference, persisted required/optional fields and snapshot, Pending, one history/booking; visible Angular admin/manager list/detail |
| Minimal optional payload | Real submit with all optional fields omitted/blank per actual contract; actual DB null/normalized values, no required email/address |
| Idempotency | Rapid clicks/Enter, rerender, delayed response, actual commit then lost response and same-key retry 200 same reference, count of records/history unchanged, 409 on altered payload same key, explicit new request new key |
| Errors | Actual API validation errors where feasible; controlled 400/401/403/404/409/429/5xx/network timeout/malformed receipt, accurate text, no false confirmation/fallback, form preserved, no unsafe auto retry |
| Config and CORS | Missing/invalid API URL blocked, loopback actual direct preflight including Idempotency-Key, actual POST; no production host calls or CORS weakening |
| Authorization | Guest POST only; staff list/detail protected, Admin/Manager visibility, Technician/Customer/anonymous denied as existing, no stale client token attached to public request |
| Staff lifecycle | Existing Angular pending queue and detail, manual confirm/cancel with reason for synthetic data as necessary, no auto entities/ticket/notification; correct history and visible state |
| Receipt | 201 and 200 use real server reference, Pending not Confirmed, no auto-popup/messaging, no exposed PII/IDs/tokens, refresh no re-post, explicit next action |
| Services overflow | Actual root cause and scoped fix; 0px root overflow at tested widths, no clipping global mask, no unrelated changes |
| Visual regression | Home/Services/booking/CTA/receipt, desktop/tablet/mobile and narrow width screenshots, existing visuals retained except approved fields/feedback/fix |
| Existing contracts | No legacy demo-requests submission for new React booking; no existing consumer/API change; .NET/Angular/bicycle-service source/migrations untouched |
| Safety | No production/Neon, external telemetry, real SMS/WhatsApp/email/phone, no notification mechanism; no secrets/PII in new browser storage/logging/built assets |

Verify real local tests include at least one full successful submission and one same-key replay after deliberately dropped response, both traced through PostgreSQL/SCMS; not solely stubbed API tests. Prefer unique test data and idempotency keys per test/run, use controlled future IST dates and avoid rate limit interference (respect real 10/15m policy, schedule or separate legitimate isolated test cases/reset disposable test context without weakening production rate-limit behavior; report exact limits). Do not inflate test counts. Real 429 exhaustion, counter overflow and DB restart persistence may be carried from Launch 03 to Launch 07 unless safely verified now with existing code. No full backend test modification required. If running existing xUnit/Vitest regression suites, report actual command/results; historical 169/169 xUnit twice and 124/124 Angular are previous reports, not newly executed.

## 13. Carry-forward and release constraints

- Launch 04 summary card counts for actual stored Pending/Confirmed/Cancelled/All reported accurate for stored states, but In Progress/Completed unavailable without backend aggregate/effective status filter. Confirmed stored count may include effective terminal/in-progress states. Preserve honest "— / Needs aggregate API" behavior, no guessed counts, no unbounded fetching. A proposed summary route or effective filtering enhancement requires separate owner approval (Launch 04.1 or Launch 07). Do not modify backend or SCMS in Launch 05.
- Manager cannot access certain existing Admin-only customer/bicycle/ticket detail deep links; preserve role restrictions. No staff /api/appointments endpoints reported; do not introduce or create fake appointments.
- D07 notification mechanism remains pending client discussion. Staff manual call/WhatsApp action and notification integration belong to Launch 06 only after decision. Booking success and staff queue visibility are independent of notifications; do not promise staff notification is delivered.
- D09 approved actual photos still pending if not supplied. Launch 07 client UAT and remaining backend coverage gaps (daily counter 9999 overflow, actual rate exhaustion, restart persistence, repeat-run fixture isolation) remain required before final release as appropriate.
- No production migration applied. Deployment is NO-GO/NOT AUTHORIZED; target date does not override acceptance.

## 14. Mandatory master roadmap maintenance

Before implementation, read actual IMPLEMENTATION-ROADMAP.md, approved launch roadmap, decision register D01–D20, approved specifications, Launch 01–04 execution records and API contract handoff. Preserve baseline and all prior entries; do not rewrite decision history or invent new approval.

Append a dated Launch 05 execution log using actual execution date/time IST:
- Approved scope and decisions; actual source roots/branches/HEAD and baseline changes.
- Actual React files changed, DTO/header mapping, route/CTA/package verification, idempotency retry strategy and limitations (incl. reload recovery), date/time and receipt behavior.
- Services overflow root cause, scoped patch, before/after dimensions and screenshots, design preservation and photography status.
- Local runtime/DB migration evidence (existing migration only), real React → API → DB → Angular reference/field/history evidence, test/build commands/counts/results and safety.
- Existing .NET/Angular/bicycle-service/migration source untouched, no production access, messages, telemetry or deployments; disclose accidental external traffic or test gaps precisely.
- D07 pending client decision, Launch 04 count gap, Manager limitations, remaining Launch 07 gaps and next action (Launch 06 only after owner approval and client notification decision).

Read back appended entry and report exact actual path. If file/access/permission cannot be verified, return proposed append-ready entry rather than claiming saved update. Do not overwrite previous logs or mark D07 resolved. Update launch handoff documentation as needed, with actual contract and receipt flow, never modifying old approved decisions.

## 15. Final implementation report and gate verdicts

Return a complete evidence-based Markdown report containing:
1. Executive summary, actual implementation status and approved decisions.
2. Workspace inventory, actual paths/branches/HEAD, baseline/final Git diff evidence; pre-existing changes preserved.
3. Verified Launch 03 API/DTO/header, actual package and bicycle-type mapping, validation/date/time and public route contract.
4. Actual form/steps, idempotency state and retry behavior incl. ambiguous responses/reload limitations, safe receipt/error states.
5. Real isolated end-to-end submission evidence: HTTP status, redacted request fields, same reference persisted, local PostgreSQL row/history and Angular list/detail visibility, duplicate replay proof, no auto-entities or messaging.
6. Services overflow diagnosis/fix, exact before/after dimensions, screenshot evidence at target viewports, existing design preservation and photo readiness.
7. Build/lint/test/browser commands, counts, results, warnings, limitations, runtime isolation and cleanup.
8. Actual files changed, no unauthorized reference app/backend/DB schema changes and no production access, real messages, commits/pushes/deployments.
9. Decision/roadmap maintenance verified path and remaining approvals/blockers.
10. Launch 06 handoff: D07 pending discussion and staff manual phone/WhatsApp confirmation; no notifications implemented. Launch 07/08 outstanding status-count enhancement, backend verification gaps, images, UAT, deployment/rollback.

Gate independently as GO / CONDITIONAL GO / NO-GO for:
- Route/CTA preservation and all 17 package mapping.
- Complete real guest booking submission and field persistence.
- Exact IST time/validation and optionality.
- Idempotency/recovery and true pending reference receipt.
- Real SCMS visibility/authorization (not fake list).
- Local CORS/config compatibility.
- Services overflow correction and visual preservation.
- Local React build/testing and real cross-stack verification.
- Roadmap maintenance.
- Photo slots ready vs actual photos integrated.
- D07 PENDING CLIENT DISCUSSION, aggregate status gap carried forward.
- Production release NO-GO / NOT AUTHORIZED.

Use PASS / FAIL / NOT RUN / BLOCKED for individual tests. A source-only review or mock-only result is not real-stack certification. Report all failures and actual limitations, no manufactured success.

## 16. Definition of done and mandatory stop

Launch 05 is complete at its approved core scope only when existing React booking flow submits full validated fields via new endpoint without OTP/legacy fallback, stable key prevents duplicate retries, true returned Pending reference is shown after commit, matching persisted booking is visible in existing Angular SCMS under authorized staff, actual local end-to-end tests demonstrate persistence and replay, Services root overflow is eliminated without redesign, Home/Services/booking scope and deferred source code remain intact, existing backend/SCMS/migrations untouched, appropriate tests/build and roadmap evidence complete. Outstanding photo, notification, summary aggregate and release requirements remain transparent; do not certify overall production readiness.

STOP after reporting. No Launch 06 automatic work, notification-specific code, WhatsApp/SMS/email/phone contact, production/Neon access, production migration, commits, pushes or deployment. Obtain owner authorization and client notification decision before further implementation. The 01 January 2027 target does not override release/security/data integrity gates.
