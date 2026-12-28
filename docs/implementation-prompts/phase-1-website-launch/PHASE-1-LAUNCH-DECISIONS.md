# FreeWheel Factory — Phase 1 Launch Decision Register

**Recorded:** 25 December 2026 (IST)  
**Target public launch:** 01 January 2027 (IST)  
**Source:** Project owner’s latest explicit decisions after Launch 01 audit  
**Status:** Nine decisions approved; staff notification mechanism pending client discussion  
**Applies to:** Launch 02–08 and their implementation prompts

## 1. Controlling instructions

Read this register alongside `PHASE-1-LAUNCH-ROADMAP.md`, the Launch 01 audit results, approved specifications and `implementation-prompts/IMPLEMENTATION-ROADMAP.md` before each launch phase. This register controls where its approved decisions differ from earlier provisional roadmap recommendations. Preserve the original roadmap and historical records; append or reference this decision register in the next authorized documentation update rather than rewriting history.

The most recent instruction supersedes the earlier suggested 30-second notification refresh. **No notification channel, polling interval, read/unread model or storage choice is approved at this time.**

## 2. Approved decisions

| ID | Decision | Status | Implementation implications |
|---|---|---|---|
| D01 | Separate `ServiceBookingRequests` table | APPROVED | Additive guest booking intake within existing PostgreSQL/SCMS. Preserve the four-field `DemoRequests` contract and existing `Appointments.CustomerId` integrity constraint. No parallel application. Exact columns, constraints, API names and migration script require design/implementation review in Launch 03. |
| D02 | Exact preferred appointment time | APPROVED | Collect a preferred calendar date and exact time; use Asia/Kolkata for their meaning. Preference is not a reserved slot. No time-window substitution or automatic confirmation. Workshop hours, holidays, permitted time increments and lead time remain open. |
| D03 | Additional issues/complaints optional | APPROVED | Accept blank/omitted notes; validate length and sanitize/display safely. |
| D04 | Email and address both optional | APPROVED | Do not reject otherwise valid bookings for absent email or address; validate when supplied. |
| D05 | Existing 17 website packages with validated identifiers and name snapshots | APPROVED | Preserve current customer-facing package catalog. Verify actual IDs/labels from `bookingPackages.js` and service data. Server validates identifiers against a trusted canonical mapping and derives/stores the corresponding name snapshot; never trust client-supplied display labels as authoritative or assume they equal SCMS `Services.Id`. |
| D06 | Admin and Manager staff booking permissions | APPROVED | Both roles can review, manage and confirm/cancel/link bookings according to approved transitions and existing service-center authorization. Technician, Customer and anonymous callers cannot use these staff operations. Preserve existing ticket, financial and customer-role policies. Do not grant broader permissions by changing global role policies. |
| D07 | Staff notification mechanism | PENDING CLIENT DISCUSSION | Requirement for notifying staff of new website bookings remains mandatory. No implementation decision about channel, recipients by channel, timing, polling interval, read/unread state, storage or live push is approved. Do not assume 30-second polling, SignalR, automatic WhatsApp or a new notification table. |
| D08 | Hide navigation and redirect deferred direct routes to Home | APPROVED | Keep Home, Services and required booking flow accessible; remove deferred navigation/CTAs and map deferred public paths, including nested routes, to Home. Preserve their source code. Protect necessary technical/legal endpoints separately. Do not alter existing Angular staff applications or disable their APIs. |
| D09 | Prepare existing photo slots, add client photos when supplied | APPROVED | Retain existing layout, slots and safe fallbacks where approved photos are absent. Integrate real client-supplied workshop, bicycle and service photos only when received, approved and rights confirmed. No invented real photographs or placeholder redesign. Asset readiness is a separate final-launch gate. |
| D10 | Phone call or manual WhatsApp confirmation by staff | APPROVED | Staff contacts customer after reviewing the request and then records confirmation in SCMS. No automatic confirmation, automated outbound message dependency or OTP requirement. Manual WhatsApp link must be initiated by staff, addressed to customer, with encoded appropriate content; no real messages in engineering tests. |

## 3. Cross-phase requirements

The public booking submission is a guest request; name, mobile, bicycle type, required service, preferred date and exact preferred time are mandatory under the client brief. Issues, email and address are explicitly optional. Brand/model was discussed but not expressly approved as mandatory; preserve optional capture if compatible with the agreed contract, otherwise seek clarification. Do not collect extra personal data without a purpose. Server generates the reference, source and status; do not accept them from the guest as authoritative.

Booking status as observed by staff should be Pending, Confirmed, In Progress, Completed and Cancelled, with mapping to canonical appointment/ticket states rather than duplicative operational status where feasible. Do not automatically register a customer or bicycle from guest input. Staff verify identity and create/link existing customer, bicycle, appointment and ticket records as appropriate. Confirm precise conversion workflow, transition rules and cancellation behavior before implementing them. Do not make up a status or overwrite existing history.

Keep all existing React visual design outside approved minimal navigation, CTA and image substitutions. Preserve existing Angular SCMS design and backend contracts. Postpone client portal routes, WhatsApp/SMS OTP, shop, customization, manufacturing, online payments and automatic availability/confirmation from public Phase 1 launch; retain their source code and existing authorized consumers.

## 4. Pending client/owner decisions

| Topic | Needed decision | Impact / next step |
|---|---|---|
| Staff notification mechanism (D07) | In-app/dashboard, email, automated WhatsApp, or combination; desired recipients, latency, read/acknowledgement, retry/failure expectations | Discuss with client before Launch 06 and before any notification-specific schema/API work. Durable booking and staff queue can proceed independently. |
| Exact time rules | Actual workshop hours, closed days, minimum lead time, permitted increments | Confirm before finalizing Launch 03/05 validation; do not invent business hours or promise slot availability. |
| Booking linkage and status | Confirm when staff verifies customer/bicycle and creates appointment/ticket; cancellation rules/reason and status derivation | Resolve with existing SCMS rules before state-changing operations are finalized. |
| Photography | Actual approved images with usage rights, relevant service/category assignment | Prepare slots now. Integrate assets when supplied; no final photo-complete verdict before real images are checked. |
| Privacy and public access | Existing privacy notice/contact policy; any legal/technical route required beyond Home/Services/booking | Reuse existing approved content or request owner guidance. |
| Production and UAT | Deployment details, approvers, test data cleanup, release/rollback and client acceptance | Separate approval for Launch 08; no production actions implied. |

### Notification discussion guide (nonbinding options)

The client’s original requirement is that the service centre receives a notification whenever a new booking is submitted. Ask whether staff need it only while using SCMS or also when the application is closed. Ask which authorized staff should receive it, acceptable delay, how to identify new/acknowledged bookings, whether offline delivery or an external channel is needed, and what happens when delivery fails. Compare a persistent in-app feed (refresh/poll), live push, and external messaging without treating any as approved or introducing provider costs. A reliable pending-booking queue is baseline staff functionality, but it is not by itself proof that the client's intended notification requirement is satisfied. Confirm the decision in writing, append a dated amendment to this register and update the master execution log before implementing notification-specific changes.

## 5. Phase-by-phase carry-forward

| Phase | Binding requirements and stop gates |
|---|---|
| Launch 02 | D08–D09, existing design preservation, appropriate CTA. Guest form can be prepared/previewed but must not claim complete booking persistence via the legacy inquiry endpoint. No real API submission before Launch 03/05. Document unavailable assets; do not invent photographs. D07 pending does not block this work. |
| Launch 03 | D01–D06: design/build only the approved guest booking model and necessary staff API in isolated local PostgreSQL. Validate all required fields, optionality, canonical package IDs/name snapshots, secure reference/idempotency and staff role scope. Preserve earlier contracts. Propose migrations, obtain required schema approval and rehearse on disposable PG16. Do not implement unapproved notification storage/channel; identify extension point and keep booking independent of messaging. |
| Launch 04 | D06, D10: existing Angular staff queue/detail/filtering, authorized actions and verified customer/bicycle/ticket linking. Reuse existing SCMS design and permissions. Keep booking status and ticket state consistent. Queue does not certify notification delivery. |
| Launch 05 | D02–D05, D08: integrate existing React form with the real approved booking API; exact preferred time, validated package, accurate pending confirmation copy and reference, safe retries. No OTP. |
| Launch 06 | Resolve D07 with client before implementation. Implement only approved notification mechanism and manual call/WhatsApp action; verify booking survives any notification failure. No automated confirmation. No unapproved messaging or provider cost. |
| Launch 07 | Real isolated stack verification with synthetic data, client UAT, photo completion, route gating, all booking fields, staff permissions and statuses, selected notification behavior, manual contact flow and existing regression tests. Notification remains a launch acceptance blocker if unresolved. |
| Launch 08 | Client UAT approval, approved photos and stable real booking workflow, final notification sign-off, explicit production authorization, backups, migration/deployment plan, smoke checks and rollback. No production action based solely on this register. |

## 6. Mandatory roadmap maintenance and audit integrity

For each authorized implementation phase read the existing master roadmap, launch baseline, this register and prior audit/execution records before edits. Append a dated execution log including approved scope, actual files/work, decisions (cite IDs), validation, blockers, security/design impact, approvals and next action. Preserve baseline and prior entries. Verify the update and report exact actual path. During Launch 02, also append the proposed Launch 01 read-only audit entry if available and not already present, accurately marked as an offline source audit; do not represent earlier audits as runtime verification or invent source evidence. Reuse the actual proposed entry and record its provenance. If documentation access or authorization is absent, report a proposed entry rather than writing. Never falsely claim updates were saved.

This file records decisions, not implementation completion. It does not authorize a schema migration against production, live messages, external provider configuration, Git commits/pushes or deployment. Future changes must be recorded as dated amendments with owner approval, preserving this original record.

---

## 7. Dated Amendment — Decisions D11–D15 (26 December 2026 IST)

**Source:** Owner-approved Launch 03 prompt (`launch-03-backend-booking-and-database-integration.md`).  
**Note:** `D07` (staff notification mechanism) remains **PENDING CLIENT DISCUSSION** (no 30-second polling, SignalR, external messaging, or notification table/API approved). All `D01`–`D10` records above are preserved unchanged.

| ID | Decision | Status | Binding Rule / Convention |
|---|---|---|---|
| D11 | Allow future date/time preferences; staff manually checks availability | APPROVED | Combined local preferred date + exact time (`Asia/Kolkata`) must be strictly after current local instant. No unapproved workshop hours, holidays, time increments, lead-time limits, slot capacity, or automatic reservation. Resolves the earlier open time-rule note. |
| D12 | Cancellation reason mandatory | APPROVED | Every accepted staff cancellation must include a nonblank bounded reason (`<= 500` chars), persisted with actor and UTC timestamp in immutable booking history. |
| D13 | Staff manually registers or links customer | APPROVED | Public submission and manual confirmation never auto-create `CustomerProfiles` or `Cycles`. Staff use existing authorized CRUD, then explicitly link verified records with ownership and service-center checks. |
| D14 | Staff manually creates ticket when bicycle arrives | APPROVED | No automatic ticket on submit or confirmation. Staff create tickets via existing ticket intake lifecycle, then explicitly link; effective `In Progress`/`Completed` state derives from linked canonical ticket status. |
| D15 | Reference format `FWF-YYYYMMDD-XXXX` | APPROVED (Convention Proposed) | Globally unique server-generated daily sequence using atomic DB counter (`ServiceBookingDailyCounters`), failing safely at `9999`/day without wrapping/reusing. **Proposed convention:** `YYYYMMDD` is creation date in `Asia/Kolkata` (not preferred appointment date; e.g., `FWF-20270101-0001`). Confirm if owner prefers preferred-date prefix instead. |

---

## 8. Dated Amendment — D15 Clarification & UI Decisions D16–D20 (26 December 2026 IST)

**Source:** Owner-approved Launch 04 prompt (`launch-04-angular-scms-booking-management.md`).  
**Note:** `D07` (staff notification mechanism) remains **PENDING CLIENT DISCUSSION**. Previous provisional 30-second polling suggestion remains explicitly superseded; no notification channel, polling interval, unread model, SignalR, or notification table/API is approved. All `D01`–`D15` history above is preserved unchanged.

| ID | Decision | Status | Binding Rule / Implementation |
|---|---|---|---|
| D15 (Clarification) | `FWF-YYYYMMDD-XXXX` prefix date | APPROVED | `YYYYMMDD` is confirmed as **booking creation date in `Asia/Kolkata` (IST)**, not preferred appointment date. Preserves Launch 03 atomic four-digit daily counter (`ServiceBookingDailyCounters`); zero backend change needed. |
| D16 | Navigation label: `Service Bookings` | APPROVED | Internal SCMS navigation entry labeled **Service Bookings** inside **Operations** (`app.topbar.ts` desktop menubar, mobile drawer, and menu search), visible and route-guarded (`workshopManagerGuard`) for `Admin` and `Manager` only. |
| D17 | Status summary cards and paginated booking list | APPROVED | Genuine server-derived counts via bounded `pageSize=1` queries (`Pending`, `Confirmed`, `Cancelled`, `All Requests`; reusing active tab total = `4` GETs on initial load). Because `GET /api/service-bookings` filters on stored status only, `In Progress` and `Completed` cards honestly render `—` (`Needs aggregate API`) rather than fabricated `0`s. |
| D18 | Default list: `Pending` bookings first | APPROVED | Default filter is `status = 'Pending'` (newest first from server) with explicit `Confirmed`, `Cancelled`, and `All` filter pills/cards. No misleading client-only page reordering. |
| D19 | Dedicated booking detail page | APPROVED | Direct route `/service-bookings/:id` using SCMS breadcrumb/card layout (not a drawer/dialog), displaying full contact/service details, requested vs confirmed IST schedule, linked records, and normalized immutable history. |
| D20 | Reuse existing customer and bicycle registration screens and link records | APPROVED | Explicit navigation to `/customers?openCreate=1&returnBookingId=<uuid>`, `/bicycles?openCreate=1&customerId=<uuid>&returnBookingId=<uuid>`, and `/services/new?customerId=<uuid>&cycleId=<uuid>&returnBookingId=<uuid>` with validated UUID return targets and zero raw PII in URLs. No duplicate CRUD forms or auto-registration. |

---

## 9. Dated Amendment — D07 Approved (27 December 2026 IST)

**Source:** Owner-approved Launch 06 prompt (`launch-06-booking-notifications-and-whatsapp-confirmation.md`).  
**Note:** Preserves former `D07 PENDING CLIENT DISCUSSION` records above as historical audit trail. Previous provisional 30-second polling suggestion remains superseded and unapproved. All `D01`–`D06` and `D08`–`D20` decisions remain binding unchanged.

| Aspect | Status | Binding Rule / Technical Convention |
|---|---|---|
| D07 Overall | **APPROVED** | Post-commit live-only ASP.NET Core SignalR notifications for new website bookings + customer-initiated WhatsApp click-to-chat handoff after verified receipt. |
| Recipients & Scope | APPROVED | All authenticated workshop staff roles (`Admin`, `Manager`, `Technician`, `Employee`) within authorized service center(s). No anonymous, `Customer`, or cross-center broadcasts. Mutually exclusive role groups (`center:{id}:mgmt` vs `center:{id}:staff`) prevent duplicate delivery. |
| Booking Management Access | APPROVED | Receiving a live alert does **not** grant management access. `Admin`/`Manager`-only rules (`D06`, `D16`–`D20`) remain strictly enforced. `Technician`/`Employee` receive generic events only (no `bookingId`/`bookingReference`). |
| Storage & History | APPROVED | **Live-only session memory** (bounded cap: `20` recent alerts, `100` dedupe `eventId`s). Zero new database tables, migrations, persistent notification history, unread DB tracking, outbox, or polling. |
| Presentation & Sound | APPROVED | PrimeNG topbar bell with session unseen badge, toast on new unique event, optional sound (**default OFF**, explicit user opt-in/mute toggle; neutral Web Audio chime). |
| Trigger & Ordering | APPROVED | Emitted **strictly after durable DB commit** and **strictly on new booking creation (`201`)** — never on replay (`200`), conflict (`409`), validation failure (`400`), status/link mutations, or legacy `DemoRequests`. Best-effort publish (`3s` timeout); failure never rolls back or fails the booking. |
| Customer WhatsApp Handoff | APPROVED | After verified `201` (or first-seen `200` replay) receipt, React attempts `window.open` once to `https://wa.me/<VITE_WORKSHOP_WHATSAPP_NUMBER>?text=<encoded>` with reference, service name, and IST preference (**omits guest PII**). Customer must press Send. Explicit fallback button remains visible if blocked/unavailable. |
| Staff Manual Contact (`D10`) | APPROVED | Authorized `Admin`/`Manager` booking detail exposes user-initiated `tel:` and `https://wa.me/<customer>` links; clicking never sends messages or mutates status. |
| Scoped Technical Conventions | DOCUMENTED | Hub route `/hubs/workshop-notifications`, event `NewServiceBooking`, `access_token` query extraction restricted to exact hub path, single-instance in-memory groups (scale-out requires separately approved backplane/sticky-session plan). |
| Accepted Limitations | DOCUMENTED | Disconnected/reloading staff miss live alerts (no offline replay); popup blockers may require clicking the fallback `Open WhatsApp` button; signed-in WhatsApp sender may differ from form mobile. |

---

## 10. Dated Amendment — Launch 07 Summary Endpoint & Effective-Status Filtering (27 December 2026 IST)

**Source:** Owner-approved Launch 07 prompt (`launch-07-end-to-end-testing-and-client-uat.md`).  
**Note:** Preserves all `D01`–`D20` decisions and historical amendments unchanged.

| Aspect | Status | Binding Rule / Technical Convention |
|---|---|---|
| Summary Endpoint (`D17`) | **APPROVED** | `GET /api/service-bookings/summary` (`Admin`/`Manager`, center-scoped) returning mutually exclusive `{ total, pending, confirmed, inProgress, completed, cancelled }` in one bounded SQL aggregate query via shared `ServiceBookingCatalog.EffectiveStatusSqlExpr`. |
| Compatible Effective Filter (`D17`/`D18`) | **APPROVED** | Added `effectiveStatus` query param on `GET /api/service-bookings` while preserving legacy stored `status` param unchanged. Supplying both returns `400`. |
| Photography Fallbacks (`D09`) | **TESTING CONTINUED** | Launch 07 testing completed with safe blueprint fallbacks; real client-approved photos remain **PENDING CLIENT ASSETS** prior to public release. |
| Active-Connection Revocation (`D07` Note) | DOCUMENTED LIMITATION | `WorkshopNotificationsHub` enforces JWT, active-user, `TokenVersion`, role, and DB center checks at connect/handshake. Mid-connection DB revocation re-check is not implemented. |
