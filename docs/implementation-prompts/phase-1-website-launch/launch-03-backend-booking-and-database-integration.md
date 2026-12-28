# Launch 03 — Backend Booking and Database Integration

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Prepared:** 26 December 2026 (IST)  
**Target launch:** 01 January 2027 (IST)  
**Execution:** Scoped .NET 10 / PostgreSQL implementation, isolated migration rehearsal, xUnit verification, and contract handoff  
**Prerequisites:** Launch 01 read-only audit and Launch 02 scoped React work completed; approved decision register D01–D10 plus the latest D11–D15 decisions below  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md, PHASE-1-LAUNCH-DECISIONS.md, Launch 01/02 findings, existing approved specifications, and the master IMPLEMENTATION-ROADMAP.md  
**Mandatory stop:** Complete Launch 03 only. No production access, commits, pushes, deployment, or automatic progression to Launch 04.

## 1. Objective

Implement the minimum reliable backend and additive database changes for full guest service booking intake from the existing React public website. Enable authorized Admin/Manager staff to retrieve and manage requests through the existing SCMS and link verified existing customer, bicycle, appointment (where applicable) and ticket records. Actual Angular and React UI integration will occur in Launch 04 and Launch 05.

Every accepted request must durably retain the complete required booking payload, have a unique human-readable booking reference and initially be Pending. A preferred date/time is a request, not a guaranteed slot. Staff manually check availability, contact the customer by phone or WhatsApp, and record their decision. They manually register or link customers and create service tickets only when bicycles arrive. Never automatically create customers, bicycles, operational appointments or tickets as side effects of public submission or confirmation.

Keep the existing demo-request and authenticated appointment flows intact. Staff notification remains a mandatory overall launch requirement but its mechanism is explicitly pending client discussion; it is not part of the implementation scope of Launch 03.

## 2. Approved decisions and dated amendment

Read the original decision register rather than overwriting it. These are the binding decisions, with the additional owner-approved amendment recorded 26 December 2026 IST. Where older provisional instructions differ, follow this latest amendment.

### D01–D10 (existing decision register)

| ID  | Decision                                                       | Binding implementation consequence                                                                                                                                                                       |
| --- | -------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D01 | Separate ServiceBookingRequests table                          | No relaxation of Appointments.CustomerId or replacement of DemoRequests; additive intake model only.                                                                                                     |
| D02 | Exact preferred appointment time                               | DATE + exact TIME in Asia/Kolkata meaning; not a morning/afternoon window or reserved slot.                                                                                                              |
| D03 | Additional issues optional                                     | Absent, null or blank optional notes permitted, with bounded validation when supplied.                                                                                                                   |
| D04 | Email and address both optional                                | Do not require either; validate supplied values.                                                                                                                                                         |
| D05 | Existing 17 website service packages                           | Validate trusted package identifier server-side; derive/store immutable name snapshot; no invented DB service IDs.                                                                                       |
| D06 | Admin and Manager staff permissions                            | Both roles can manage booking intake within authorized service-center scope; no technician, customer or anonymous management access. Preserve other role policies.                                       |
| D07 | Staff notification mechanism pending client discussion         | Do not implement polling, SignalR, automated messages, unread/read tracking, notification storage, notification endpoints or new channel. Pending queue is not a certification of notification delivery. |
| D08 | Hide deferred public navigation; redirect routes to Home       | Preserve Launch 02 changes; no React routing edits in Launch 03.                                                                                                                                         |
| D09 | Prepare existing photo slots; add approved client photos later | Preserve Launch 02 work; actual photos remain pending; no image changes here.                                                                                                                            |
| D10 | Phone call or manual WhatsApp confirmation by staff            | No automatic messaging or automatic confirmation; no OTP required for public booking.                                                                                                                    |

### D11–D15 (new owner decisions)

| ID  | Approved decision                                                      | Implementation consequence                                                                                                                                                                                                   |
| --- | ---------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D11 | Allow future date/time preferences; staff manually checks availability | Validate the combined preferred local date/time strictly after current time, using Asia/Kolkata. Do not impose unapproved working hours, holidays, time intervals, lead-time limits, slot capacity or automatic reservation. |
| D12 | Cancellation reason mandatory                                          | Every accepted cancellation must have a nonblank, bounded reason; persist it with actor/time in booking history.                                                                                                             |
| D13 | Staff manually registers or links customer                             | Public submit and manual confirmation do not create CustomerProfiles/Cycles records automatically. Use existing authorized customer/bicycle operations, then explicit linking, with ownership and service-center checks.     |
| D14 | Staff manually creates ticket when bicycle arrives                     | No automatic ticket on submit or confirmation. Use existing ticket lifecycle and explicitly link the matching existing ticket when created at intake; never bypass ticket authorization or locking.                          |
| D15 | Reference format FWF-20270101-XXXX                                     | Use FWF-YYYYMMDD-XXXX, generated server-side and unique under concurrent submissions; date/suffix interpretation below. Do not hardcode launch date.                                                                         |

For D15, the **proposed implementation convention** is creation date in Asia/Kolkata (not the preferred appointment date) plus a four-digit zero-padded daily sequence, e.g. FWF-20270101-0001. The sample 20270101 is an example date, not a fixed date. Confirm if project conventions/owner interpretation differ before selecting an incompatible design. Do not silently change the agreed prefix, date pattern, suffix width or uniqueness rules. Document this convention in the contract and roadmap. At capacity, fail safely without wrapping or reusing references; propose a format revision only with owner approval.

Brand/model remains optional as reflected in the Launch 02 handoff. Name, phone, bicycle type, package code, preferred date and exact preferred time are required. Cancellation applies to the staff booking workflow, not to guest submissions. Existing service prices and accounting rules are unaffected.

## 3. Mandatory discovery and baseline

Before changes:

1. Locate and read the actual CycleMaintenance.code-workspace, repository-level instructions and current Git state for every project. Historical roots/branches are hints only: .NET Cycle-maintenance-Application / Cycle App, React freewheel-development/freewheel-frontend-demo, Angular cycle and bicycle-service. Preserve existing dirty/untracked Phase 18/18.1 and launch work. No destructive operations or automatic cleanup of owner changes.
2. Locate the actual master roadmap (historically docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md), launch baseline, decision register, approved specifications and Launch 01/02 reports. Read relevant Phase 14, 16, 18, 18.1 implementation records. Record real paths and HEADs.
3. Inspect actual .NET target framework and dependencies (historical .NET 10, FastEndpoints 8.2.0, Dapper 2.1.79, Npgsql 10.0.3). Reuse existing endpoint/feature organization, DI, IDbConnectionFactory, validators, errors, JWT role/current-user service, audit utilities, pagination conventions, rate limiting, local DB guards and test fixture tooling.
4. Trace existing BookDemoEndpoint, GetDemoRequestsEndpoint, client appointment endpoints, appointment/ticket/customer/cycle/service endpoints, customer OTP sender, notification services, service-center resolution and actual migrations. Identify exact current routes, DTOs and error formats. Do not rely on historical reports alone.
5. Verify cumulative schema from canonical baseline plus every subsequent local migration in dependency order (not just Revision_6.3.1_Final_Schema.sql). Historical 60 tables/12 migrations is not a current live assertion. Identify migration tracking, transaction and rollback conventions. Check appointment/customer/cycle/ticket linkage constraints and existing state checks.
6. Inspect React bookingPackages.js, existing service data, Appointment.jsx and Launch 02 17-package mapping read-only. Inspect Angular staff appointment mocks read-only. Record existing values and conflicts; verify exact package IDs/labels and bike types from authoritative current source. No frontend modifications.
7. Baseline build and xUnit suite on confirmed disposable local PostgreSQL using synthetic fixtures. Record baseline repeat-run failures, warnings and environmental constraints rather than treating existing failures as new or ignoring them.

Produce an evidence-based source/contract map and proposed schema/API delta before applying local migration. Owner has approved separate intake model and local implementation/rehearsal through this prompt; additive dependent support objects such as booking history/reference counter may be proposed where needed. Stop affected work and ask for approval if actual findings require breaking contracts, changing existing table constraints, unrelated schema changes, a new notification model or broader permissions.

## 4. Strict environment, data and modification boundaries

### 4.1 Allowed

- Scoped .NET backend source, booking-specific domain/DTO/validator/service/endpoint code and minimal necessary dependency registration.
- Additive booking-specific PostgreSQL migration and companion rollback using existing local migration conventions; local isolated application only.
- Backend xUnit integration/unit tests, narrowly scoped test-isolation corrections, synthetic local fixtures, redacted API contract/handoff docs, decision register amendment and mandatory roadmap execution records.
- Safe local configuration examples needed for later frontend integration; no changing production configuration.

### 4.2 Prohibited

- Any production or Neon access, including read queries, connection/DNS tests, pg_dump, migration, production APIs or hosting dashboards. No remote DB connections.
- Changes to existing React or Angular source, routing, design, services, images or local config. Those remain read-only references.
- Automatic customer/bicycle/appointment/ticket creation, automatic slot locking or confirmation, new SCMS application, changes to accounting/billing/inventory, provider activation, notification-system implementation, messages, OTP changes or auth bypasses.
- DDL changes to existing Appointments, DemoRequests or other operational constraints unless separately approved; no fake customers or deletion of existing history.
- Real email/SMS/WhatsApp, production credentials, commits, pushes, deployments, destructive Git operations, external configuration changes or unrelated refactoring.

Use a disposable PostgreSQL 16 instance bound to loopback only with a dedicated database/unique port and synthetic users/customers. Confirm effective connection host, port, database, environment and isolation guard before any build/test/startup that could connect. Do not print passwords or secrets. Reject non-loopback endpoints and any uncertainty about environment. Do not use an existing shared developer database for destructive rehearsal. Stop if isolation cannot be verified. Disable messaging senders and external calls; use mocks only at external boundaries. Preserve existing Development/Testing host protections.

## 5. Database model and integrity design

### 5.1 ServiceBookingRequests (proposed additive schema)

Choose actual names, types, collation/casing, FK targets and lengths consistent with existing schema. The following is a contract proposal, not pre-generated SQL. The required business data and rules are binding; additional columns must be justified.

| Logical column                                 | Suggested type                 | Constraints / intent                                                                                                                                                  |
| ---------------------------------------------- | ------------------------------ | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Id                                             | UUID                           | PK; generated server-side                                                                                                                                             |
| BookingReference                               | VARCHAR(17)                    | FWF-YYYYMMDD-XXXX; globally UNIQUE; immutable                                                                                                                         |
| ServiceCenterId                                | UUID                           | NOT NULL, actual FK; resolved server-side                                                                                                                             |
| Source                                         | bounded VARCHAR                | Website; default/server-managed, not guest input                                                                                                                      |
| Name                                           | VARCHAR(200)                   | NOT NULL; trimmed nonblank                                                                                                                                            |
| PhoneNumber                                    | bounded VARCHAR                | NOT NULL; normalized E.164 using canonical existing logic                                                                                                             |
| Email                                          | VARCHAR(254)                   | NULL; validated when provided                                                                                                                                         |
| Address                                        | bounded TEXT/VARCHAR           | NULL; validated length                                                                                                                                                |
| BicycleType                                    | bounded VARCHAR                | NOT NULL; trusted allowed type mapping                                                                                                                                |
| BicycleModel                                   | bounded VARCHAR                | NULL; optional brand/model combined field if consistent                                                                                                               |
| ServicePackageCode                             | bounded VARCHAR                | NOT NULL; trusted website code                                                                                                                                        |
| ServicePackageName                             | bounded VARCHAR                | NOT NULL; immutable server-derived snapshot                                                                                                                           |
| PreferredDate                                  | DATE                           | NOT NULL; local calendar date                                                                                                                                         |
| PreferredTime                                  | TIME WITHOUT TIME ZONE         | NOT NULL; exact local time (document accepted precision)                                                                                                              |
| Status                                         | bounded VARCHAR                | Pending by default; constrained stored intake states; see section 8                                                                                                   |
| ConfirmedDate / ConfirmedTime                  | DATE / TIME, nullable          | Recommended distinct manually agreed date/time; retain original preference. Use only if needed to record staff confirmation without forcing a registered appointment. |
| LinkedCustomerId                               | UUID NULL                      | FK to actual CustomerProfiles key                                                                                                                                     |
| LinkedCycleId                                  | UUID NULL                      | FK to actual Cycles key                                                                                                                                               |
| LinkedAppointmentId                            | UUID NULL                      | FK to actual Appointments key, if supported/needed                                                                                                                    |
| LinkedTicketId                                 | UUID NULL                      | FK to actual Tickets key                                                                                                                                              |
| IdempotencyKey                                 | bounded VARCHAR                | Required for proposed new public contract or canonical equivalent; server-enforced uniqueness scope                                                                   |
| RequestFingerprint                             | bounded hash/bytea, as needed  | Canonical normalized public request digest to detect conflicting key reuse; no raw duplicate PII storage                                                              |
| CreatedAt / UpdatedAt                          | TIMESTAMPTZ                    | Server managed, UTC instants                                                                                                                                          |
| ConfirmedBy / ConfirmedAt                      | FK / TIMESTAMPTZ NULL          | If not derivable from immutable audit history                                                                                                                         |
| CancelledBy / CancelledAt / CancellationReason | nullable FK/time/text          | If not derivable from immutable audit history; mandatory reason on cancellation                                                                                       |
| Version / concurrency marker                   | appropriate existing mechanism | Prevent stale concurrent staff mutations; avoid introducing unnecessary version scheme                                                                                |

Correct the suggested reference length to the exact implementation pattern (FWF + hyphens + 8 date digits + 4 suffix digits = 17 characters). Do not truncate or store PII in references. Use canonical PostgreSQL checks for row-level integrity and safe bounds; time-dependent validation belongs in application logic, not a volatile CHECK that makes old rows invalid. Enforce valid nullable combinations, linked record ownership/service-center and status invariants via appropriate DB constraints and transactional application checks. Intentionally avoid a fake FK from static srv codes to existing Services.Id. No global unique customer phone constraint on guest bookings: a legitimate customer may submit multiple distinct requests.

Index staff queries efficiently: service-center/status/created-time ordering with deterministic tie-breaker, reference unique lookup, normalized phone lookup (restricted authorized staff only), and necessary FKs/idempotency scope. Prefer existing comparable indexing conventions. Define appropriate unique links for operational records where one booking maps to one ticket/appointment; do not assume cardinality if canonical business rules contradict it. Prevent deletion/audit loss; avoid cascade deletion of bookings via linked records. Use existing deactivation semantics. No new public hard delete operation.

### 5.2 Booking history

Reuse a suitable existing immutable generic audit history if it can accurately record booking-specific events, old/new state, actor, timestamp, mandatory cancellation reason and linkage without leaking customer data. If not, propose/add the minimal booking-specific ServiceBookingRequestStatusHistory or event history table as an additive dependent object. Record creation (system actor), confirmation, cancellation and relevant linkage changes with timestamp, actor and meaningful event. For status changes record old/new values, reason and actual persisted result. Log within the same transaction as state mutation. Do not misuse AppointmentStatusHistory for unregistered guest requests. Do not add a notification table.

### 5.3 Reference allocation

Use an atomic DB-backed allocation compatible with current project conventions (e.g. booking-specific daily counter allocated under row lock/upsert in same transaction). Derive local date once per booking from a trusted clock in Asia/Kolkata and generate FWF-YYYYMMDD-0001 through FWF-YYYYMMDD-9999. Enforce global unique reference constraint; if service-center scoping is used, ensure format still cannot collide across centers (use a shared daily sequence unless another globally unique scheme is approved). Do not use MAX+1 outside a safe concurrency mechanism, application-memory counters, random small suffix without unique retry, or raw customer identifiers. Never return a reference before commit. Gaps may be acceptable; never reuse a committed reference. At exhaustion return compatible temporary failure and log safely; seek owner approval for format expansion. Verify midnight/timezone boundary, concurrency and retry behavior.

### 5.4 Idempotency and transactional integrity

Propose an explicit stable guest-generated high-entropy Idempotency-Key (header or DTO field according to existing conventions; choose one and document) with bounded size/format and per-service-center/website-operation scope. React must reuse the key for retries of the same logical submission in Launch 05; new submission uses a new key. Prefer requiring key for this new contract. Normalize and fingerprint all semantically relevant request fields deterministically so same key/same payload returns the original safe receipt without new record, audit event or reference; same key/different payload returns a safe conflict. Uniqueness must be enforced by PostgreSQL even across concurrent API instances; no process-only cache or check-then-insert race. Treat lost response after commit as recoverable via same key. Do not collapse two legitimate requests solely by phone/date/service. Apply existing rate limits without creating unbounded storage; report actual tradeoff. Do not leak original request/PII on conflict, and do not expose public ID lookup/list endpoints.

Persist the booking, creation history and reference allocation atomically. No success on partial writes; if an error occurs, rollback and return appropriate safe API error. Verify DB state and receipt consistency. Notification infrastructure is not included in this transaction until D07 is approved.

## 6. Server-side catalogue and field validation

### 6.1 Website package mapping

Read the verified current React catalogue and Launch 02 mapping. The supplied report identified the following 17 packages; confirm actual labels and IDs before implementation, reporting any discrepancy.

| Code   | Canonical reported website name             |
| ------ | ------------------------------------------- |
| srv-01 | General Bicycle Service                     |
| srv-02 | Premium Complete Service                    |
| srv-03 | Drivetrain Deep Clean & Tune                |
| srv-04 | Hydraulic & Mechanical Brake Service        |
| srv-05 | Bicycle Eco-Wash & Detailing                |
| srv-06 | Performance & Race Service                  |
| srv-07 | Suspension Fork & Shock Service             |
| srv-08 | Professional 3D Bike Fitting                |
| srv-09 | Cleat Alignment & Fitting                   |
| srv-10 | Wheel Truing & Hub Overhaul                 |
| srv-11 | Tyre, Tube & Tubeless Conversion            |
| srv-12 | E-Bike Diagnostics & Electrical Service     |
| srv-13 | Custom Component & Accessories Installation |
| srv-14 | Comprehensive Bicycle Health Audit          |
| srv-15 | Pre-Owned / Used Bike Inspection            |
| srv-16 | Box Bike Unboxing & Pro Assembly            |
| srv-17 | Emergency Roadside / Doorstep Assistance    |

Use a trusted server-side canonical mapping in the existing .NET architecture, with a deterministic verification test and a contract document for future React synchronization. Do not rely on a client-supplied name, price or arbitrary service ID; derive name snapshot from recognized code and do not mutate past snapshots when labels later change. A static website package is not necessarily one SCMS catalogue service. Do not create/change Services rows or prices or map package to a false service FK. If the project already has a suitable source of truth use it after verifying equivalence; do not add unnecessary CRUD or catalogue endpoint. Document actual bicycle type identifiers from the source as well. Reject unsupported codes/types; handle casing consistently and explicitly.

### 6.2 Public input validation

- Name required, trimmed, non-whitespace; maintain bounded input length and support human names without overly restrictive character patterns.
- Mobile required; reuse existing normalization/validation for Indian local numbers and E.164 as permitted by current policy. Avoid accepting malformed numbers or silently changing country prefix.
- Bicycle type and service package code required, from verified allowed mapping. Model/brand optional.
- Date/time both required (proposed JSON ISO local date YYYY-MM-DD and time HH:mm or HH:mm:ss as exact agreed precision). Parse strictly using invariant conventions; reject impossible/ambiguous formats, invalid calendar/time values and offsets or inconsistent formats if contract uses separate local fields.
- Compute current local instant from a testable clock plus Asia/Kolkata timezone; validate combined date/time strictly in the future. Allow later time today and future dates, reject past/current time. No unapproved business-hour/weekday/lead-time/slot restrictions and no booking collision check for mere preferences. If an operational appointment is subsequently created, existing appointment slot checks remain in force. Do not apply preferred-time validation again to old records simply being viewed/linked.
- Email/address/notes/model provided only optionally; normalize blank optional values consistently (e.g. NULL) and validate type/length and email syntax when supplied. Do not require empty strings.
- Bound request size, use parameterized SQL, safe output encoding on clients and existing error format. Reject/ignore unknown fields per canonical contract without allowing mass assignment. Guest cannot choose service center, status, booking reference, linked IDs, amounts, staff actor or notification channel.
- Staff cancellation reason required, trimmed/nonblank, bounded, history preserved; reject missing/whitespace reasons even on direct API call.
- Do not introduce unsupported price/date availability promises, payment or OTP validation.

## 7. Endpoint and API contract implementation

Reuse existing FastEndpoints pattern and standard response/error conventions. The route names below are the proposed minimal API surface. Verify conflicts and actual conventions; if adapting names, preserve semantics and publish exact final mapping. Avoid duplicated implementations for equivalent routes. Do not modify existing endpoints except an absolutely necessary narrowly scoped shared helper with backward compatibility verified.

| Method | Proposed route                                      | Access                  | Purpose                                                                 |
| ------ | --------------------------------------------------- | ----------------------- | ----------------------------------------------------------------------- |
| POST   | /api/service-bookings                               | Anonymous, rate-limited | Submit complete website guest request                                   |
| GET    | /api/service-bookings                               | Admin, Manager          | Scoped paged staff booking list                                         |
| GET    | /api/service-bookings/{id}                          | Admin, Manager          | Scoped full details and lifecycle/link information                      |
| PATCH  | /api/service-bookings/{id}/status                   | Admin, Manager          | Authorized confirmation/cancellation, not arbitrary ticket progress     |
| POST   | /api/service-bookings/{id}/link                     | Admin, Manager          | Explicitly link manually verified existing entities                     |
| GET    | /api/service-bookings/{id}/history (only if needed) | Admin, Manager          | Scoped bounded history, or include in detail using existing conventions |

Do not require a separate UI app, public GET by reference, public lookup by phone, delete API, unrestricted staff export, notification API, customer OTP endpoint change or appointment availability API.

### 7.1 Proposed public request/receipt

Document final DTO, casing and HTTP status in OpenAPI and handoff; do not treat this illustrative JSON as an already-existing contract.

```json
{
  "name": "Synthetic Test Customer",
  "phoneNumber": "+919000000000",
  "bicycleType": "<verified-bike-type-code>",
  "servicePackageCode": "srv-04",
  "preferredDate": "2027-01-03",
  "preferredTime": "10:30",
  "email": null,
  "address": null,
  "bicycleModel": null,
  "issueNotes": "Synthetic brake check"
}
```

Use stable Idempotency-Key according to selected documented contract. Example receipt after commit:

```json
{
  "bookingReference": "FWF-20270101-0001",
  "status": "Pending",
  "message": "Your service request has been received. Our workshop will contact you to confirm."
}
```

Example reference date is submission date under the proposed convention. Prefer 201 on first successful creation, equivalent safe receipt on idempotent replay (document 200/201 consistency), validation errors (400 or existing equivalent), conflict (409), unauthorized/forbidden (401/403), inaccessible record (404 per existing security policy), rate limits (429) and sanitized server/DB failure responses. Never include customer data, internal staff IDs, SQL errors, WhatsApp URLs, access credentials or a false confirmed appointment in the public receipt. Do not auto-contact anyone.

### 7.2 Staff list/detail

Scope service-center from actual authenticated staff identity/authorization. Preserve established role and cross-center rules. No guest-provided center trust. Never widen global policy for Manager; use endpoint-specific authorization consistent with existing roles.

- Support bounded server-side pagination (reuse canonical list convention/default 20 where verified, enforce max), deterministic sort newest-first with stable tie-breaker, status filters, date range and reasonable search by reference/name/normalized phone if needed. Parameterize search, bound length and date span; prefer index-compatible queries. Avoid N+1/unbounded results and broad PII exposure.
- Include reference, required public details, requested/confirmed date/time, source, status or derived lifecycle, nullable link IDs, timestamps, and necessary permissions-safe history/link details. Keep cancellation reason staff-only. List may use summary; detail provides full persisted fields. Do not expose unrelated customer/bicycle records or private tokens.
- Ensure records submitted by the guest endpoint are visible without any notification dependency, including after API restart. Document list/paging fields and refresh semantics for Launch 04. No automatic polling cadence approved.
- Mutation API must validate actor, scope, state and concurrency marker within transaction (not only frontend). Use row locks/conditional updates or existing optimistic concurrency convention to avoid stale confirmations, cancellations and links. Return a conflict when stale; do not overwrite terminal states. Record actor and actual timestamps. Use staff role and ticket policies separately.

## 8. State machine, manual confirmation and linking

Keep separate guest request intake from canonical operational appointment and ticket lifecycle. The preferred minimal stored booking states are Pending, Confirmed, Cancelled; derive In Progress and Completed from canonical linked ticket states if compatible. Do not force new values into the existing Appointments enum, alter ticket status constraints or allow arbitrary status strings. Inspect current ticket statuses, assignment/start/completion rules, locked tickets and appointment status history; publish exact mapping and any necessary proposal before implementing incompatible transitions.

| Staff-visible state | Proposed source                                                             | Allowed operation                                                                                                                                                                                                                       |
| ------------------- | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Pending             | New persisted request                                                       | Authorized staff manually confirms or cancels with reason; may link verified existing customer/bicycle if needed                                                                                                                        |
| Confirmed           | Staff explicitly confirms after contact                                     | Retain original preference; record actually agreed date/time separately if changed. No automatic customer/bicycle/appointment/ticket creation. Staff may explicitly link valid existing records; cancel only if canonical state permits |
| In Progress         | Derived from linked existing ticket when canonical service work has started | Change through existing ticket lifecycle, not guest booking status endpoint                                                                                                                                                             |
| Completed           | Derived from linked completed ticket                                        | Terminal for booking progress; preserve locked ticket/service history and billing                                                                                                                                                       |
| Cancelled           | Authorized cancellation with mandatory reason                               | Terminal; no reopen or automatic side effects                                                                                                                                                                                           |

Manual status PATCH accepts only allowed intake transition (e.g. Confirmed or Cancelled), confirmation details as needed and concurrency guard; never let staff directly set In Progress/Completed through this endpoint, bypass ticket lifecycle, or set arbitrary actor. Enforce transition with current effective state. If linked ticket/appointment is active, completed, locked or otherwise incompatible, refuse conflicting cancellation instead of modifying/deleting canonical records or creating inconsistent states; exact cancellation behavior after linked appointment must be mapped to existing policies, and unresolved business cases escalated. A canonical cancellation path may be used only if safely authorized and explicitly designed; do not invent cascading cancellation. Confirmation does not claim to reserve workshop capacity.

Manual identity/linking:

- Staff uses current customer/bicycle workflows to search existing records, register if required and verify ownership. Link only actual active or policy-allowed customer/cycle entries; customer association of bicycle must match existing ownership rules. Validate same authorized service center where entities are scoped. Do not assume matching guest phone is sufficient proof of identity or auto-link by phone.
- Operational appointment is optional until the staff workflow requires one. Link only an already-existing, valid appointment consistent with customer/bicycle/center and confirmed booking; respect original Appointments.CustomerId NOT NULL, slot validation and statuses. Do not create a dummy appointment to mark request confirmed. If no suitable existing staff appointment creation endpoint exists, report exact gap for Launch 04 rather than silently adding automatic creation.
- Explicitly link an already-created existing service ticket only once bicycle arrives and staff has performed existing ticket intake. Check verified customer/bicycle, ticket/center/link ownership, canonical state, and linkage consistency with any appointment. Never create a ticket in the guest booking service, change FinalAmount, lock/unlock, invoice or mark a ticket complete.
- Link operations should be atomic and idempotent for identical link values, reject inconsistent/mismatched/duplicate links and prevent silent replacement of a different already linked record. No reassignment/unlink policy is approved; escalate cases instead of destructive unlinking. Record staff actor/time. Do not allow terminal cancelled/completed mutations that contradict history or canonical rules.
- For UI handoff, distinguish intake state vs effective displayed service state, allow staff action availability to be determined by backend constraints, and avoid duplicate operational state machines. If canonical behavior prevents the proposed minimal design, stop the affected mutation and request owner decision. No unsupported operations disguised as success.

## 9. Security, notification deferral and compatibility

### Security controls

- Only public create is anonymous, using existing safe anonymous endpoint/rate-limit pattern; other routes require valid staff JWT and endpoint-specific Admin/Manager roles. Test actual Manager role, customer JWT, Technician, other-center staff and expired/invalid token cases. Preserve JWT lifetime and token version behavior.
- Prevent object-level access bypass for details, state, history and linking; authorize linked entity access independently. A human reference is not a secret or proof of ownership.
- Resolve center from existing trusted configuration or server-side selection. If multiple service centers require an explicit selection rule, ask; do not hardcode a production ID or default to unverified first row. Isolated tests use synthetic authorized centers.
- Reuse validated IP/rate-limiting mechanisms. Be careful with reverse-proxy forwarded header trust; do not weaken global rate limits. Provide bounded limits and 429 handling using established patterns. Avoid logging full phones, email/address, notes or access tokens, and sanitize error output. Parameterized SQL and bounded pagination.
- Preserve existing React/Angular CORS origins; do not add wildcard CORS, disable auth or change production deployment/env configuration. Local test-origin config only if needed under isolated test override; publish required Launch 05 local origin verification.
- No production secrets or test OTPs printed; no real customer data. Do not expose new guest data to existing client portal or analytics without approved scope. Document retention/privacy decisions still open rather than implementing an unapproved policy.

### D07 — deliberately not implemented

Do not create notification channels/tables, unread/read or acknowledge endpoints, polling jobs, SignalR hubs, external provider integrations, outbox for a speculative provider, automated calls or messages. Preserve existing Phase 18.1 and customer notification infrastructure unchanged. Do not invoke existing WhatsApp inquiry sender from new booking code. Record the durable booking and creation event as potential source for a later approved notification mechanism; provide a clear handoff of where Launch 06 can consume new persisted requests without altering acceptance semantics. Booking success is independent of any future notification delivery. Staff pending queue is supported but not notification acceptance. D07 must be resolved with the client before Launch 06 and before overall production GO.

### Compatibility

Preserve old POST/GET /api/demo-requests, authenticated GET/POST /api/client/appointments, customer OTP/login/profile/dashboard, existing staff customer/bicycle/ticket CRUD, ticket completion locks, invoice/accounting/inventory and status history behavior. Do not change old request/response DTOs, authorization policy, route names, fallback messages or schema constraints. Maintain Phase 18.1 disabled defaults. Reuse services without creating a parallel backend. If a shared utility change is necessary, test old consumers explicitly and report it.

## 10. Isolated PostgreSQL migration rehearsal

Create an additive migration following the repository's actual naming, version/checksum and transaction conventions; do not assume current migration number or edit an already applied baseline. Include rollback script or existing rollback mechanism. Scope new objects to booking table and justified history/reference allocation constraints/indexes/functions; no notification changes. Provide dependency graph, forward/reverse scripts, schema diff and compatibility report.

### Mandatory isolation and rehearsal sequence

1. Identify an available dedicated loopback port and unique disposable DB; verify local PostgreSQL version 16, actual host/port/db/user and Development/Testing configuration. Do not reuse a real DB name/connection string or use Neon. If guard fails, stop.
2. Build the baseline from the actual local canonical schema plus all ordered local migrations; avoid applying historic migrations twice. Verify all dependencies, schema version rows/checksums, relevant constraints/indexes/functions, table/view counts and seed synthetic staff, two centers, existing customers/cycles/appointments/tickets, service data as needed. Record baseline identity and structural/object counts without secrets. No production dump or copied customer PII.
3. Create a local-only pg_dump backup and verify pg_restore to a separate disposable DB; confirm relevant baseline records/constraints. Use redacted commands and isolated credentials. Compare schema/data checks using deterministic synthetic fixtures, not merely table counts.
4. Apply new migration once using current migration tracking and checksum guard, with transaction semantics consistent with conventions. Verify only planned changes, keys/FKs/checks/indexes, exact migration tracking row, reference/history objects, all prior schema versions and unchanged pre-existing synthetic records.
5. Test duplicate application guard (no duplicate rows or object creation; actual existing convention), transactional failure/rollback with synthetic test scenario where feasible, constraints and data round-trip. Confirm failure cannot leave partial tracking row. Verify forward migration works both fresh/full and incremental from reconstructed baseline as appropriate.
6. Rehearse reverse migration **only on disposable database**. Capture booking data/backup first; reverse is destructive to newly created booking records if table drops, and must never be treated as safe production rollback once bookings exist. Remove only new objects in dependency order and corresponding tracking entry per convention. Verify all baseline schema/seed data remain, restore backup and verify sample records, then reapply migration and reverify. If existing convention forbids down migrations, prove staged recovery via local restore and explain why rather than inventing destructive production command.
7. Verify new migrated database through actual local .NET API (not only SQL): accepted guest request and staff retrieval, validation/authorization, links/status, idempotent replay, persistence through restart. Use synthetic data and disabled external senders.
8. Record exact local port/database, baseline→applied→rollback/restored→reapplied object counts, relevant migration versions, checksums, commands, outputs, failures, whether rollback rehearsal succeeded and cleanup. Stop/remove only newly created disposable resources, never user files/databases. Provide hypothetical production migration/rollback prerequisites as documentation only; no production connection or command execution.

If the local baseline cannot be reconstructed exactly or test data do not support required FKs, report blocked prerequisite; do not paper over with fake schema or use a production dump. If a proposed migration requires destructive or non-additive changes outside scope, pause before applying and request approval.

## 11. Backend xUnit and local integration verification

Use actual existing test project/fixture conventions. Add focused Launch03ServiceBookingTests or equivalent, mixing pure validation/contract tests and real PostgreSQL integration tests. Mock only external boundaries where necessary; do not simulate persistence or authorization as a substitute for exercising them. Use injectable clock and deterministic test dates where supported. Each test/run uses unique synthetic identifiers/keys, deterministic cleanup/isolated fixture state; no random fixed appointment slot/idempotency collisions or deletion of unrelated records. No logging real secrets/PII. Ensure tests fail if actual DB integration is bypassed.

| Area                  | Required cases                                                                                                                                                                                                                                                                               |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Full persistence      | All required and optional fields round-trip exactly after normalization; snapshot from trusted code; server source/center/reference/state; receipt after commit; list/detail visibility; persistence survives restart                                                                        |
| Optionality           | Omitted, null and blank optional email/address/model/notes; invalid supplied email; overlong fields; no required email/address                                                                                                                                                               |
| Package mapping       | All 17 canonical codes and names; invalid code/type; spoofed labels/prices/IDs/status rejected or ignored safely; historical snapshots immutable                                                                                                                                             |
| Date/time             | Future same-day and future date, past date/time, now boundary, invalid date/time, leap date, local midnight/UTC rollover, exact time precision; no unapproved hours/slot restriction                                                                                                         |
| Reference             | FWF-YYYYMMDD-XXXX pattern, IST creation date, zero padding, global uniqueness concurrent writers, different days, overflow/exhaustion safe failure; no reference exposure for rolled back request                                                                                            |
| Idempotency           | Same key/same normalized payload returns same receipt/reference; changed payload conflict; distinct legitimate requests same phone/time accepted with different keys; concurrent same key only one row/history; failure/retry no partial state; different centers scope verified             |
| Validation/errors     | Missing required fields; whitespace name/reason; bad mobile/E.164; oversized malformed body; safe error redaction; DB failure transactional rollback                                                                                                                                         |
| Auth/role             | Public POST only; authorized Admin and Manager list/detail/status/link/history; anonymous, Customer, Technician, expired/malformed tokens blocked; cross-center IDOR on each staff route and target link; no public lookup                                                                   |
| Staff queries         | Bounded pagination, stable sort, status/filter/search constraints, no unbounded result/N+1, view correct center; correct optional/null and linked fields                                                                                                                                     |
| State                 | Pending default; explicit manual confirmation; mandatory cancellation reason incl blank/whitespace/length; actor/time/history atomic; invalid transition/terminal mutations rejected; stale concurrent confirm/cancel deterministically handled                                              |
| Linking               | Explicit verified customer/cycle/appointment links; existing ownership and center consistency; missing/inactive/mismatched links; repeated same link idempotent; duplicate or conflicting assignment rejected; no staff link to unrelated ticket                                             |
| Ticket lifecycle      | No automatic ticket/appointment/customer/bicycle on submit or confirmation; manual existing ticket creation then link; effective In Progress/Completed from actual canonical states; cancellation after incompatible linked state rejected; no reopening locked ticket or modifying finances |
| Rate limit / security | Apply documented anonymous rate limits, safe 429; parameterization; public receipt no PII; no unauthorized error leak; no notification/WhatsApp/SMS/OTP side effects                                                                                                                         |
| Migration             | Baseline, forward, duplicate guard, rollback/restore, reapply, synthetic data preserved (except planned new objects in reverse), constraints/indexes/version consistency                                                                                                                     |
| Compatibility         | Old demo request and authenticated appointments contract, existing customer/bicycle/ticket and invoice/accounting/Phase 18.1 paths unaffected                                                                                                                                                |

Run focused tests, full Release build and full xUnit regression suite using project commands and actual local DB configuration. Verify full suite twice including repeat-run safety on same isolated DB (or explicit per-test fixture reset without masking persistence), and a fresh schema where appropriate. Prior reports identified a Phase14CustomerPortalTests repeat-run appointment collision involving static idempotencyKey appt-1/date choice; inspect actual cause. If it recurs, fix test isolation (unique keys/controlled time and scoped cleanup) only, preserving business rules; never relax production constraints or delete arbitrary records to make tests pass. Report initial vs final suite totals, failures and fix evidence. If unrelated failure cannot be resolved within scope, report precise blocker; no GO on unresolved unexplained regression.

Verify local HTTP/Swagger where safe with HTTP client or existing integration harness: exact routes, request/response contracts, staff JWT auth with synthetic identities, status codes, SQL round-trip and logs. No production traffic. Record latency/query count for representative paged staff list only if measured; avoid unverified performance certification. Build warning/error counts, test command/exit codes, coverage gaps, actual environment and artifacts. No React/Angular builds required since read-only; frontend and full browser integration belong to Launch 04/05/07.

## 12. Handoff documentation for Launch 04 and 05

Create a concise versioned contract map under existing launch documentation directory (verify actual path and conventions):

- Actual migration filename, schema decisions, approved/additive objects and rollback warning, status and linkage rules.
- Actual public and staff route/method, auth/rate limit, request/response DTOs, fields/types/required/optional, status codes, error shape, idempotency token location/format/replay behavior, reference algorithm, timezone/time precision and validated 17 package/bike-type values with source paths.
- Example synthetic JSON for submission, receipt, staff list/detail, status confirmation/cancellation and explicit link; label examples as examples. Document required server-generated fields and prohibited client-supplied values.
- Staff view uses existing SCMS, pending queue and server-side list, manual contact/confirm/cancel, verified identity linking and manual ticket intake; indicate exact existing APIs to use and any missing operational appointment/staff API dependency requiring separate approval. No automatic customer/ticket creation.
- React existing interim disabled booking preview will be connected in Launch 05; preserve D08 route gating, all existing styling, client portal deferral and existing 17 package labels. Explain exact preferred time input, optional fields, idempotency retry key, accurate pending reference receipt and error states. Carry forward Launch 02 horizontal overflow findings (2 px desktop/tablet, 13 px mobile as reported; verify in Launch 05), photo assets still pending. No frontend edits now.
- D07 pending: durable intake and potential event/source for future notification, but no notification endpoint/polling/storage design or real delivery. Client discussion before Launch 06. Manual phone/WhatsApp button in later approved UI scope.
- Explicit test evidence and outstanding owner decisions, no production GO.

## 13. Mandatory master roadmap and decision register maintenance

Read before implementation the existing master roadmap, launch baseline, approved decision register, relevant prior prompts and actual audit/Launch 02 execution logs. Preserve all prior records and baseline. Do not mark earlier phases rerun.

Append a dated amendment to the existing PHASE-1-LAUNCH-DECISIONS.md recording owner-approved D11–D15 verbatim meaning, with implementation conventions (reference date/digits as proposed interpretation, exact future local time, cancellation reason, staff manual identity and ticket actions). Explicitly resolve older open time-rule suggestions: future exact time only; no invented business hours/holiday/lead-time increments. Preserve D07 as PENDING CLIENT DISCUSSION (no 30-second polling). Preserve D01–D10, earlier history and unresolved photo/UAT decisions. If the reference interpretation or any other rule needs owner confirmation, mark proposed separately from approved. Do not treat notification or production as approved.

Append dated Launch 03 execution log to actual IMPLEMENTATION-ROADMAP.md including:

- Approved scope and decision IDs D01–D15, actual branches/HEAD and source evidence.
- Actual code, migration, rollback, test and document files changed; contracts, endpoint mappings and schema rationale.
- Isolation proof, migration apply/duplicate guard/reverse/restore/reapply results and counts/checksums, tests/builds with actual results, failures/fixes and security controls.
- Design/Angular/React preservation, compatibility and no external messaging/production confirmation.
- Any deferred blockers: D07, approved photos, open state/link edge cases, Launch 05 horizontal overflow, local integration and UAT.
- Gate verdicts and next action (Launch 04 only after owner approval).

Verify decision amendment and roadmap by reading back actual changes; report exact paths. If documentation access/write blocked, return ready-to-append records instead. Never overwrite prior logs or claim writes/tests not performed.

## 14. Final report and release gates

Return one evidence-based Markdown report:

1. Executive summary and separate implementation/release verdicts.
2. Workspace discovery, branches, baseline dirty state and source mapping.
3. Approved decisions, actual implementation conventions and deviations requiring review.
4. Actual schema/migration object and field mapping; constraints, reference allocation, audit/history, linkage and status mapping.
5. Actual API contracts and compatibility proof, request/response examples and error/rate-limit behavior.
6. Before/after local migration, rollback/restore/reapply evidence, schema version/checksum, data integrity and local cleanup.
7. Security, roles, IDOR, validation, concurrency/idempotency and state-machine evidence.
8. Test/build results and baseline/repeat-run regressions/fixes, blocked scenarios and exact test commands.
9. Files created/modified and unchanged reference applications; no production/Neon access, real messaging, commits/pushes/deployment.
10. Decision register and master roadmap verified paths; Launch 04/05 handoff and D07 blockers.
11. Gate verdicts and mandatory stop.

Use GO / CONDITIONAL GO / NO-GO with actual evidence for: additive migration design, isolated migration rehearsal, full guest persistence, reference/idempotency, staff list/detail/auth, status/history/cancellation, manual linking and effective ticket lifecycle, existing contract compatibility, full xUnit regressions and local backend readiness. Mark React/Angular integration PENDING Launch 04/05, D07 PENDING CLIENT DECISION, photography PENDING CLIENT ASSETS, production release NO-GO/NOT AUTHORIZED. A blocked or skipped test is not PASS. Do not certify runtime or security based solely on a build, source inspection or mocked DB.

## 15. Definition of done and mandatory stop

Launch 03 is done at scope when:

- Real local PostgreSQL migration and recovery rehearsal succeed, existing data/schema and old contracts preserved.
- Complete website booking accepted safely without login, durable fields and unique reference returned, correct preferred time semantics, secure idempotency and no auto confirmation.
- Admin/Manager can safely list, retrieve, confirm/cancel with mandatory reason and explicitly link verified existing operational entities; guest/customer/technician/cross-center access denied as applicable.
- Existing ticket workflow unchanged; no automatic customer/bicycle/appointment/ticket creation or financial changes.
- Full applicable xUnit/build integration evidence is satisfactory, repeat-run behavior verified and known limitations honestly reported.
- No frontend/notification-specific changes, real messaging, production/Neon access, commits, pushes or deployments.
- Decision register amendment, master roadmap, and API/SCMS/React handoff are provided and verified.

STOP after reporting. Obtain owner approval before Launch 04. Do not begin frontend integration, implement notification mechanism, contact customers, migrate production or deploy. The 01 January 2027 target does not override any safety or release gate.
