FreeWheel Factory — Phase 1 Website Launch Roadmap
Prepared: 25 December 2026 (IST)
Target public launch: Friday, 01 January 2027 (IST)
Status: Proposed execution baseline — subject to Launch 01 findings and client acceptance
Audience: Project owner, Antigravity implementation agent, workshop staff and client UAT owner

1. Objective and controlling requirements
   Launch a stable, professional customer-facing website with Home, Services and a functional service booking flow. Every accepted booking must be durably stored in PostgreSQL through the existing .NET API, visible to authorized staff in the existing Service Centre Management System (SCMS), and generate a new-booking notification. Staff review availability and contact customers manually through WhatsApp. A booking request is not a confirmed appointment.

This is a launch scope revision, not a replacement of the existing SCMS roadmap or a new system. Where the new client brief conflicts with Phase 18/18.1's four-field inquiry-only workflow, the new brief takes precedence for the public service booking flow. Preserve the existing demo-request contract and implemented WhatsApp and client portal code for future use. 2. Scope and non-goals
Must launch Deferred or excluded from launch
Home and Services public pages Shop, other standalone public pages and unfinished features
Approved actual workshop, bicycle and service photographs React client login and dashboard (retain code, restrict public routes)
Prominent Book a Service CTA and accessible booking form Customer OTP (SMS/WhatsApp), automatic confirmation and slot allocation
Guest booking without login Online payment and new e-commerce features
Durable complete booking request and unique reference New parallel booking management backend/dashboard
Existing Angular SCMS listing, detail, status and customer/ticket integration Unrelated refactoring, redesign and new accounting functions
In-app new-booking notification and clear pending queue Automated outbound WhatsApp notification as a launch dependency
Staff-initiated WhatsApp contact and manual confirmation Automatic customer/bicycle registration based on unverified guest input
Allow the booking route/modal and genuinely necessary legal/privacy or technical routes (if required), while hiding other navigation and preventing direct access to deferred routes. Preserve existing features in source, do not delete them. Do not disable internal SCMS routes or APIs used by staff; keep authorization in force. If other already-deployed consumers use the client portal, reconcile their rollout separately rather than unilaterally disabling their APIs. 3. Architecture and source-of-truth rules

- Public target: existing React/Vite FreeWheel Factory application in freewheel-development/freewheel-frontend-demo (verify actual spelling, root and package versions).
- Internal target: existing Angular/PrimeNG SCMS (previously reported as cycle).
- Functional reference: existing Angular bicycle-service public booking workflow; read-only unless separately approved.
- Backend: existing .NET 10 / FastEndpoints / Dapper API (Cycle Maintenance Application).
- Database: existing PostgreSQL 16 / Neon schema and migrations; use disposable local PostgreSQL for development/verification. No Neon or production access during Launch 01–07.
- Messaging: preserve existing Phase 18.1 Meta integration and OTP sender abstractions, disabled in launch environments unless separately approved. Manual contact can use a user-clicked, correctly encoded WhatsApp link addressed to the customer; staff sends the message manually.
  Discover actual workspace folders, versions, contracts and status enums. Earlier execution reports are evidence leads, not proof of current source state. Do not assume that all appointment infrastructure or notification features are already implemented.

```mermaid
flowchart TD
  R["React: Home / Services / Book a Service"] --> A["Existing .NET API: public booking"]
  A --> D[("PostgreSQL: booking + notification")]
  D --> S["Existing Angular SCMS: review queue"]
  S --> W["Staff-initiated WhatsApp contact"]
  W --> C["Manual confirmation / cancellation"]
  C --> T["Existing customer, bicycle and service ticket workflow"]
```

4. Target business workflow and data
1. Customer selects Book a Service, optionally preselecting a catalogue service.
1. Form captures name, mobile number, bicycle type, required service, preferred date/time and additional issues. Proposed optional email/address and brand/model must be confirmed against client intent and existing data contracts.
1. API validates, normalizes and saves a guest request with source Website and initial Pending status (or approved equivalent); returns a reference only after durable acceptance.
1. The existing SCMS retrieves the request and provides a persistent notification or reliably visible unread/new booking indicator. Staff see complete details.
1. Staff assess availability and contact the customer through WhatsApp. Preference is not a guaranteed slot.
1. Staff confirm or cancel in SCMS; actual appointment details are recorded using existing fields/rules where supported.
1. Staff verify customer identity and bicycle details, link existing records or register only as needed, and create/link a service ticket.
1. Existing workshop lifecycle, billing and service history continue unchanged.
   Proposed status mapping (validate in Launch 01)
   Client-facing status Intended meaning Implementation rule
   Pending Request received, awaiting staff review Default for website submissions
   Confirmed Staff agreed date/time with customer Authorized manual action
   In Progress Linked service ticket underway Prefer deriving from canonical ticket state
   Completed Associated service finished Prefer deriving from canonical ticket state
   Cancelled Request/appointment cancelled Authorized action with reason/history where supported
   Audit existing additional/terminal statuses, role permissions, legal transitions and historical data. Do not force these strings into the database without mapping. Record timestamps in a consistent canonical format (e.g., UTC) and display in Asia/Kolkata; validate local preferred dates/times explicitly. No assumption of exact slot availability.
   Contract principles

- Prefer existing appointment/request tables, APIs, services and status history. Inspect guest support and whether customer/bicycle IDs are mandatory. If existing schema cannot represent an unverified request without fake entities, propose a minimal additive request staging/persistence model for owner approval; do not silently fabricate customers or modify constraints.
- Preserve POST /api/demo-requests as the earlier four-field inquiry contract unless a separately approved compatibility plan exists. Do not discard extra booking details or claim success on partial persistence.
- Public endpoint accepts only intended input, never staff-controlled status, ownership, role, service-center assignment or internal costs. Resolve applicable service center and service identifiers server-side.
- Return a safe booking reference and receipt; do not expose staff data or enable unauthenticated booking enumeration.
- Enforce validation and server-side idempotency/duplicate handling, bounded rate limits and safe error responses. Prevent race conditions and avoid collapsing distinct legitimate bookings.
- Ensure accepted booking cannot be lost due to notification failure. Prefer transactional database-backed notifications or existing durable mechanism; reconcile failure/retry and deduplication. No guarantee of live push unless supported and verified.
- Record staff actions and status transitions through existing authorization/audit infrastructure.

5. Eight execution phases
   Dates below are compressed planning targets (IST), not guaranteed estimates. Launch 01 is the critical gate; revise schedule and scope if blockers arise. Development freeze target 29 December; protect UAT and deployment rehearsal.
   ID Prompt filename Proposed dates Dependencies Exit gate
   Launch 01 launch-01-existing-system-audit-and-gap-analysis.md 25 Dec None Evidence-backed maps, prioritized gaps, decisions, proposed roadmap entry; no writes/access to production
   Launch 02 launch-02-public-website-scope-and-design-preservation.md 25–26 Dec 01, approved imagery Only approved public routes accessible; Home/Services/booking design preserved; real photos verified
   Launch 03 launch-03-backend-booking-and-database-integration.md 26 Dec 01, contract/model approval Complete guest request persistence, reference, validation, authorization and isolated DB tests
   Launch 04 launch-04-angular-scms-booking-management.md 27 Dec 03 Authorized staff queue/detail, status lifecycle and customer/bicycle/ticket integration verified
   Launch 05 launch-05-react-service-booking-integration.md 27–28 Dec 02, 03 Real local API booking end-to-end; accurate receipt and error UX
   Launch 06 launch-06-booking-notifications-and-whatsapp-confirmation.md 28 Dec 03, 04, 05 Durable notification, pending/new booking visibility and manual WhatsApp workflow
   Launch 07 launch-07-end-to-end-testing-and-client-uat.md 29–30 Dec 02–06 Technical regression and client sign-off; blockers resolved
   Launch 08 launch-08-production-deployment-and-release-certification.md 31 Dec–01 Jan 07, explicit approvals Backup/rollback, staged release, smoke checks, final GO
   Launch 01 — Read-only system audit
   Inspect current workspace, roadmap, specs, Phase 18/18.1, routes, DTOs, authorization, DB schema/migrations, UI and tests. Trace existing inquiry and appointment call paths end-to-end. Map requirements to real files and APIs, inspect notification recipients and status handling. Assess real imagery availability, deploy configs and risks. Return owner decisions and minimal implementation plan. No source/config/DB/roadmap edits; return proposed log entry.
   Launch 02 — Public website scope and design preservation
   Keep existing Home/Services layout, colors, type, animation and responsive behavior; integrate approved real workshop/service/bicycle photos into existing slots with sensible crops, optimized sizes, alt text and no invented workshop imagery. Confirm ownership/permission. Reuse CTA styling and make booking prominent within existing design. Restrict deferred routes, remove broken navigation, update metadata/sitemap where present, test direct URL and refresh. Do not delete client portal or shop code. Capture visual baseline and compare existing sections at desktop/tablet/mobile sizes. Document deliberate image/navigation changes separately.
   Launch 03 — Backend and PostgreSQL
   Implement approved minimal delta. Discover exact DTOs, validators, appointment/source identifiers and mandatory relations. Preserve consumers, reject malformed data, prevent repeat submission/race conditions, protect staff operations, persist full request and maintain status history. Use disposable local PG16 with approved schema baseline, synthetic data and rollback/reapply rehearsal if a migration is approved. No production connection, migration or new parallel service. Test round-trip storage of every field and failure paths.
   Launch 04 — Existing Angular SCMS
   Reuse existing routes, guards, permissions, PrimeNG components, appointment list/detail and pagination. Add only missing staff capabilities: new/website request queue, full detail, status transitions, contact action, identity/bicycle linking and service ticket creation/linking. Verify existing customer/appointment/ticket workflows, audit actor, invalid transitions, concurrency, correct service-center scope and isolation. Preserve accounting and staff permissions; do not create a second dashboard.
   Launch 05 — React booking
   Reuse the existing booking page/modal and package selection, modify only required labels, fields and behavior. Connect to approved API and runtime environment config. Map service IDs explicitly (do not assume display package IDs are backend IDs). Include client and server validation, date/time preference, privacy notice, in-flight submission prevention, safe retry, error recovery, reference and pending confirmation copy. No OTP required. Verify CORS with actual local origins while preserving Angular origins. Never expose provider credentials or API secrets.
   Launch 06 — Notifications and manual confirmation
   Reuse notification infrastructure if suitable; otherwise implement minimum approved extension. Staff should see new booking notifications with booking reference, navigate to details, and distinguish pending from already reviewed. Specify whether refresh/polling/live capabilities are available; avoid misleading real-time claims. Verify notification survives session/refresh, is not exposed to other identities, and duplicate requests do not duplicate notifications. Manual WhatsApp contact from authorized booking detail, encoded safe message, no auto-send. Confirm in SCMS after staff interaction. Preserve Meta sender disabled by default. No real messaging during engineering tests.
   Launch 07 — E2E and client UAT
   Use real local React/Angular/.NET/disposable PostgreSQL with synthetic data; mock only external services where necessary. Run clean and repeat-run regression suites; investigate the reported Phase 14 repeat-run idempotency collision without changing business rules or weakening tests. Test all accepted fields, listing visibility, notification persistence, status/history, customer/bicycle links, service ticket integration, duplicate/invalid/failed requests, unauthorized access, rate limits, CORS, mobile and refresh. Check real image loading and hidden routes. Client tests separately and signs off; record evidence, defects and retests. Freeze scope; critical/high launch-blocking defects prevent GO.
   Launch 08 — Release and production gates
   Prepare environment/config and deployment plan for actual hosting, including API CORS, SPA fallbacks, HTTPS, secrets, database schema compatibility, backup and tested restore/rollback. Verify deployment ordering and migration compatibility. Require separately explicit owner approval for production access, backup, migration, deployment, commits/pushes and any real messaging as applicable. Do not expose unfinished routes or enable OTP. Verify live public routes, booking-to-SCMS visibility and notification with an explicitly approved test request; agree cleanup, no real customer data or unintended messages. Monitor errors and backlog after launch; defined rollback triggers and owners. If a safe booking workflow is unavailable, recommend postponing launch or expressly approved informational-only fallback, not pretending booking works.
6. Verification/acceptance matrix
   Acceptance criterion Evidence expected Owner
   Home and Services only plus approved booking/necessary routes Route tests, screenshots, refresh checks Developer + client
   Approved actual photos with usable mobile rendering Asset inventory, responsive screenshots Client supplies; developer integrates
   Complete guest booking saved Network/contract evidence, isolated DB round-trip, receipt Developer
   Staff see request and all fields Real local Angular/API end-to-end Developer + client
   New booking notification Persistent notification/queue evidence; dedupe/failure behavior Developer + client
   Manual WhatsApp and staff confirmation Generated contact link, verified state change, approved client test Client + developer
   Status history and ticket linkage Authorized transition tests, business-rule evidence Developer + client
   Security and reliability Unauthorized/IDOR, abuse, validation and recovery tests Developer
   Existing SCMS unaffected Regression tests, repeat runs and UAT Developer
   Release approval Signed-off known risks, config/backup/rollback checklist Owner/client
7. Risks and decisions

- Critical: guest booking persistence may require a schema delta if existing appointments require registered customer/bicycle IDs. Audit first; approve model before implementation.
- Critical: public service identifiers may not correspond to SCMS catalogue IDs; map rather than invent.
- Critical: notification mechanism might currently be customer-facing only. Verify staff recipient and durability.
- High: incomplete image assets or permissions; client to provide actual photos promptly.
- High: deployment origin/SPA configuration, backend cold start, DB migration mismatch; verify locally and gate production separately.
- High: ambiguous staff role permissions and status/ticket mappings; confirm before changing.
- High: hidden client portal routes remain directly accessible if only navbar links are removed; enforce release scope at route level.
- High: abandoned inquiries/duplicate submission and spam; test retry and rate limits.
- Schedule: seven days is tight. Defer optional features, not durable persistence/security/UAT.
  Questions for owner/client after audit: mandatory vs optional fields; preferred time (exact time or window), time zone, business hours/lead time and holiday rules; accepted service/bicycle options; authorized staff roles and notification recipients; desired notification latency/channel; how new guest requests are linked to verified customer/bicycle; cancellation/confirmation rules; approved imagery and service content; production hosts and UAT owner. Do not infer unapproved policies from older inquiry requirements.

8. Responsibilities and change control
   Client supplies actual approved assets, service details, availability rules and UAT acceptance. Developer implements scoped changes and technical checks. Project owner authorizes schema changes, production operations, messaging and release. Each phase must explicitly list allowed files, excluded work, validation and stop gates. No destructive Git actions; no commits/pushes/deployments without express approval. Preserve in-progress work and earlier implementation.
9. Mandatory roadmap maintenance
   Suggested placement: implementation-prompts/phase-1-website-launch/ under the existing workspace (resolve actual location). Keep implementation-prompts/IMPLEMENTATION-ROADMAP.md as the master, preserving baseline and prior logs. Before each phase read the master, this launch baseline, approved specs and relevant earlier logs. After each phase append dated execution record: scope, actual work, evidence, changed files, APIs/schema and decisions, tests/results, blockers, design/security impact, approval status and next action. Verify the entry and report exact path. Launch 01 is strictly read-only: return the proposed master roadmap entry in the audit report instead of editing it. Later phases may apply it only when documentation writes are approved. Do not overwrite either baseline or historical records.
10. GO / NO-GO criteria and future releases
    Launch GO requires all mandatory acceptance criteria, no unresolved critical launch blockers, client acceptance, approved production configuration, data/rollback readiness and owner authorization. Mock-only verification is insufficient. Production access is not implied by this document. Report separate verdicts for functional, security, UAT and deployment gates; if anything blocks the launch, surface it immediately.

Deferred functionality: client portal and WhatsApp OTP (existing Phase 18/18.1), automated confirmation/slot availability, online shop/payments, advanced reminders and customer self-service. Revisit after Phase 1 stabilizes; no new promise of release dates.

Next action: Execute Launch 01 only using its companion read-only prompt. Do not proceed to Launch 02–08 automatically.
