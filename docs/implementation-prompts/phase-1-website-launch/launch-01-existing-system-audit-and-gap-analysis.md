Launch 01 — Existing System Audit and Gap Analysis
FreeWheel Factory — Phase 1 Website Launch
Target: 01 January 2027 (IST)
Prompt type: Strictly read-only discovery, architecture reconciliation and implementation planning
Companion baseline: PHASE-1-LAUNCH-ROADMAP.md
Agent instruction: Execute only Launch 01. Do not implement Launch 02–08 or perform deployment.

1. Objective
   Determine precisely which parts of the new client-approved public service booking workflow are present, reusable, partial or missing across the existing workspace. Produce an evidence-based gap analysis and minimal, sequenced implementation plan for the 01 January launch. Prefer integration with existing SCMS architecture over creating another booking system.

The deliverable is an audit report in the response, not a code change. A historical GO verdict or an existing UI component does not establish that a complete real-backend flow works. Treat claims from Phase 18/18.1 as leads; verify against current source and permitted offline artifacts. 2. Approved business requirements and scope revision

1. Only Home and Services (plus the necessary booking flow and required legal/technical routes) should be accessible on the public React website at launch.
2. Preserve existing React design, branding, typography, layouts, animation and responsive behavior. Replace relevant images with client-approved actual workshop, service and bicycle photos; identify unavailable assets.
3. Services page must feature prominent Book a Service CTA, integrated into the existing design.
4. Guest customer booking captures name, mobile, bicycle type, required service, preferred date/time and additional issues. Verify existing fields; email, address and brand/model are proposed optional additions pending approval.
5. A successful request must persist all required booking details via the existing .NET API and PostgreSQL, produce a safe reference, and appear in the existing Angular SCMS.
6. New bookings start Pending (or equivalent) and staff receive a new-booking notification. Preferred date/time is not a reservation or guaranteed slot.
7. Staff manually review availability, contact customers through WhatsApp and record confirmation/cancellation in SCMS. Automatic confirmation is deferred.
8. Support Pending, Confirmed, In Progress, Completed and Cancelled through existing appointment/status/ticket mechanisms; map current statuses before proposing changes. Prefer deriving service progress from linked ticket state.
9. Staff verify/link or register customers and bicycles as appropriate and continue existing service ticket lifecycle. Do not silently create customers/bicycles from guest data.
10. Client login/dashboard, WhatsApp OTP, shop, online payments and other unfinished public features are deferred. Keep existing code and staff workflows intact; hiding nav links alone is insufficient.
11. The existing four-field POST /api/demo-requests inquiry path from Phase 18/18.1 does not satisfy the new full booking requirement if extra fields are discarded. Preserve its existing contract and evaluate reuse of appointment infrastructure or the smallest justified additive change.
12. Non-negotiable read-only boundary
    No modifications of any kind to the existing workspace or environment during Launch 01. This includes source, CSS, assets, project manifests/lockfiles, configs, secrets, tests, migrations, database data/schema, documentation and the master roadmap. Do not generate files in the repository. Report findings and proposed documentation entries in the response. Do not create local DBs, install dependencies, start servers, run builds/tests that can create outputs, seed data, apply migrations or send network requests to APIs. Do not run scripts with uncertain side effects. Use safe offline source inspection tools only (e.g., ls, rg, git --no-optional-locks status, git log, git diff, sed, cat with redaction). Avoid commands that print secrets. No Git checkout/reset/clean, commits, pushes, remote fetch/pull, deployments or external configuration changes.

No production or Neon access whatsoever, including read-only SQL, psql, DNS/connection tests, pg_dump, production API calls, hosting dashboards, live credentials or live message sending. Inspect local migration/schema files and already-available sanitized reports only. Do not connect to any database for this phase; actual local integration verification is planned for later phases. If a requirement cannot be verified offline, mark it UNKNOWN/BLOCKED and specify next approved verification step.

Do not use private keys, connection strings, tokens or real customer records in output. Report config keys and origin categories, never secrets or actual customer data. Avoid reading sensitive local secrets files or printing environment variables/remote URLs with credentials.

At start and end compare repository status/diff summaries using nonmutating commands. Do not alter or revert existing user changes. A pre-existing dirty tree is not permission to edit. If a project is inaccessible, document the blocked inspection rather than inventing paths or results. 4. Workspace discovery and evidence discipline
Locate CycleMaintenance.code-workspace (case/spelling may differ). Read workspace folder mappings, repository-level agent instructions, approved specifications, relevant prompts and execution logs before inspecting implementation details. Resolve real paths and project roots; reported roots are hints:

- React public target: freewheel-development/freewheel-frontend-demo (or actual spelling/path).
- Angular internal SCMS: cycle or equivalent existing workspace folder.
- Existing Angular appointment reference: bicycle-service.
- .NET API: Cycle Maintenance Application / Cycle App.
- PostgreSQL schema/migrations and test fixtures in existing repositories.
- Roadmap: implementation-prompts/IMPLEMENTATION-ROADMAP.md.
- Earlier Phase 18 and 18.1 implementation prompts/reports/setup guide, including 18.1-whatsapp-cloud-api-inquiry-notification-and-client-otp-integration.md if present.
- Companion Phase 1 launch baseline: PHASE-1-LAUNCH-ROADMAP.md.
  For each project report actual root, manifest/framework/version, branch/HEAD, baseline dirty paths (names only), routing/config conventions, dependency and test framework, deployment artifacts and relevant documentation. If a file is missing, search the permitted workspace by filename and report missing evidence.

Use file path and line range/symbol for every material conclusion, with relevant commit/version where available. Classify evidence as SOURCE VERIFIED, HISTORICALLY REPORTED, TEST CODE PRESENT (not executed), UNKNOWN or CONTRADICTORY. A source-level assessment is not runtime or production certification.

Earlier reports mention React client portal, 17 public service packages, four-field demo-request endpoint, authenticated customer appointments, a shared Meta provider adapter and notification infrastructure. They also report an isolated schema snapshot of 60 tables / 12 migrations and a repeat-run Phase 14 appointment idempotency collision. Reconcile these against local evidence; do not present them as current live facts. 5. React public website audit
Inspect routing, layouts, navigation, account/shop buttons, CTAs, footer links, deep links, deployment SPA fallbacks, route guards, lazy loading, service cards/package data, booking form, login/dashboard and configuration. Identify exact files and symbols (historical hints: App.jsx, navbar.jsx, services.js, Appointment.jsx, appointmentService.js, ClientLogin.jsx, apiClient.js, clientAuthStore.js).

Deliver:

- Current route/access matrix: path, component, entry point, direct-access behavior, Phase 1 allow/hide/restrict decision, necessary change and potential cross-consumer impact.
- Identify best existing Book a Service entry point and preselection behavior without redesign.
- Trace every input field, required/optional validation, data transformation, date/time selections, service IDs, form states, submission endpoint, duplicate prevention, receipt/error behavior and guest/authenticated handling.
- Determine which fields are currently sent, accepted and persisted; flag any misleading success or confirmation language and reference-only fields.
- Identify minimal feature gating approach for deferred routes, keeping source code and authorized staff interfaces intact.
- Inventory existing design tokens, style boundaries, image assets, placeholders, dimensions/aspect ratios and image usage paths. Identify client-approved assets only when evidence exists; list required assets, rights/approval and proposed replacements. No image generation or asset edits.
- Assess responsive breakpoints and existing test/screenshot evidence; propose visual regression capture for Launch 02. Do not assert pixel parity or responsiveness without execution evidence.
- Inspect API URL handling, production/local mode, CORS assumptions, environment examples and static hosting config; no live requests. Check if loopback URLs are blocked by frontend config during local development, but verify actual current implementation before making claims.

6. Angular SCMS and public Angular reference audit
   A. Internal Angular SCMS
   Locate existing appointment/booking routes, navigation, list/detail/create/edit components, services, models, forms, filters, paging, cache behavior, status selectors, dashboard cards, notification UI and role guards.

Verify source support for:

- Staff listing website-origin bookings vs customer-only appointments; full details, pending queue, search/filter and paging.
- New request visibility and refresh/invalidation after changes.
- Existing customer lookup, duplicate phone handling, registration and optional guest-to-customer linking.
- Existing bicycle creation/linking and required attributes (e.g. serial number) that may be unavailable during guest booking.
- Confirmation/cancellation, status change history, actor, timestamp, reason and transition rules.
- Existing service ticket creation/linking, source appointment relation, ticket state and completion handling.
- Staff role permissions and service-center scoping (Admin/Manager/Technician as actually implemented).
- Notification recipients, unread state, links and authorization.
- Manual WhatsApp contact action with correctly normalized customer number and encoded message (no auto-send).
- Existing UI patterns, reuse opportunities and regression risks; avoid parallel dashboard.
  B. bicycle-service read-only functional reference
  Trace public three-step booking form, service/package identifiers, validation, date/time field semantics, API configuration, inquiry payload and confirmation behavior. Map differences against React and new client scope. Do not treat old Angular form as canonical if it conflicts with verified backend contracts or latest client instructions.

7. .NET backend contract, authorization and behavior audit
   Locate actual endpoint files, routes, verbs, DTOs, validators, services, repositories, database access, transactions, error contracts, authorization and DI. Trace source end-to-end for:
1. Public POST /api/demo-requests (BookDemoEndpoint, validator, response, persisted columns, notification handling).
1. Existing public and authenticated appointment/booking endpoints (including GET/POST /api/client/appointments where present).
1. Authorized staff appointment list/detail/create/status update, customer linkage, ticket linkage, cancellation and lookup endpoints.
1. Customers, bicycles, services/catalogue, tickets and existing status history.
1. Dashboard and notification endpoints/services, recipient resolution and delivery semantics.
1. Shared Phase 18.1 transport and OTP configuration: WhatsAppSettings, WhatsAppCloudApiClient, WhatsAppCloudApiOtpSender, existing disabled defaults and side effects. Verify coexistence; do not enable messaging.
1. Security: role policies, current user/customer identity, service-center scope, IDOR protections, validation, rate limiting, idempotency, error/PII redaction, CORS, token requirements, safe public response and anti-spam/abuse.
1. Config and startup behavior: local/test/production guards, PORT/host binding, CORS origins and environment conventions (keys only), hosting/Docker settings.
   Determine whether guest booking is natively supported, if registered customer/bicycle IDs or appointment slots are required, whether pending status exists, and if staff can see the request. Evaluate safe reuse before proposing a new endpoint/model. Do not overload a four-field demo request without an explicit compatibility plan. Preserve authenticated client workflows and existing consumers.

Trace booking transaction boundaries: what happens if DB write fails, notification fails, user retries after ambiguity, duplicate idempotency key is used, or service lookup is invalid. Determine whether notification is atomic/durable, deduplicated and visible to the correct staff; identify gap if only customer-facing notifications exist. Do not claim delivered WhatsApp or real-time notification from source alone. 8. PostgreSQL schema and migration audit — offline only
Read existing SQL migrations, schema baseline, indexes, triggers, functions, constraints and sanitized previous schema reports. Verify migration ordering and dependencies from files; do not query actual applied production state.

Candidate objects (discover actual names and case): appointments, appointmentstatushistory, customers, cycles, services, tickets, notificationlogs, demo requests, users, servicecenters and schema versions. Include all actual linked objects found.

For each relevant table/view/function report:

- Source file and migration, columns and types, nullability/defaults, primary/foreign keys, uniqueness/checks, service-center scope, indexes and relevant triggers.
- How each required booking field could be persisted and retrieved; preferred date/time and timezone representation.
- Customer and bicycle linkage constraints and behavior for unverified guests.
- Appointment state and history rules; linked ticket semantics.
- Reference generation, idempotency/duplicate detection, notification durability, recipient/seen state.
- Whether existing schema can support full website booking unchanged, or precisely what additive delta may be needed.
  Propose alternatives only, with tradeoffs, compatibility, migration/rollback rehearsal and owner approval needs:
  A. Reuse existing appointment structures if they safely represent pending guest requests.
  B. Reuse with minimal additive fields/relations if necessary and supported by existing semantics.
  C. Use a minimal pending request staging model only if mandatory customer/bicycle relationships preclude safe reuse; link to existing appointments/tickets after staff verifies. This is not a parallel SCMS.
  Do not create fake customer records, silently relax integrity constraints, write SQL migrations or apply them in Launch 01.

9. Required report tables and mappings
   Populate all tables with actual evidence, not placeholders presented as facts. Use N/A or UNKNOWN with reasons if inaccessible.
   A. Requirement-to-feature coverage
   | Requirement | React/Angular evidence | .NET/DB evidence | Status (Existing/Partial/Missing/Unknown) | Gap | Severity | Minimal next change | Target phase |

Include all launch requirements and explicitly deferred features. Source/test evidence must not imply runtime verification.
B. API contract and consumer mapping
| Business operation | Consumer and file | HTTP method / actual route | Request DTO and key fields | Response/status/errors | Authentication/roles | Handler/service file | Tables/transaction | Reuse/change/unknown |

Include guest inquiry vs authenticated appointment, staff list/detail/status, customer/bicycle/ticket links, notifications and any required service lookups. Document deprecated/unused endpoints where relevant. Give existing and proposed mappings separately.
C. Field-level persistence matrix
| Field | React form source | Current transmitted field/type | DTO accepted? | Validation | Persisted table.column? | Staff displayed? | Required or optional decision | Proposed mapping |

At minimum cover name, mobile, bicycle type, required service (including service-ID mapping), preferred date/time, additional issues, optional email/address/brand/model, booking reference, source, status, timestamps and customer/bicycle/ticket linkage. Clearly mark server-generated fields; never let guest set internal state or ownership.
D. Status transition and role matrix
| Existing status | Client label mapping | Allowed next state | Authorized roles | History/audit | Ticket linkage | Gaps |

Separate current vs proposed transitions. Identify whether In Progress/Completed are appointment states, ticket states or derived labels. Do not create duplicate state machines if existing logic suffices.
E. Notification and WhatsApp matrix
| Event | Existing trigger | Recipient | Storage/durability | UI visibility | Retry/deduplication | Phase 1 action |

Include submission, review/confirmation and failure/retry. Distinguish in-app staff notification, manual staff contact via WhatsApp, automated provider messages and deferred OTP; do not make automatic WhatsApp a launch dependency.
F. Route/asset and deployment matrices
| Public route | Existing component | Direct access today | Desired launch access | Required action | Regression risk |
| Asset slot | Existing file | Real/placeholder/unknown | Requested replacement | Dimensions/aspect ratio | Approval needed |
| Environment/config key | Consumer | Local/production behavior observed from source | Required next action | Approval needed |

No credentials, actual customer numbers or production host connection strings in output.
G. Test inventory and risk register
| Area/scenario | Existing test file/symbol | Coverage observed | Missing verification | Later phase |
| Risk/blocker | Evidence | Severity | Impact | Dependency | Mitigation/decision | Owner |

Include backend repeat-run isolation, booking payload/persistence, CORS, failure/retry, duplicate/abuse, identity and staff authorization, status/race conditions, notifications, visual regression, public hidden routes and UAT. Report tests not executed during this audit. 10. Proposed implementation work packages
For each Launch 02–08, return an evidence-informed work package with:

- Goal, dependency, explicit scope and exclusion.
- Existing reusable files/components/services and likely minimal files to modify (actual paths, not invented).
- Proposed API/DTO/schema changes only if justified; list compatibility risks and needed approvals.
- Security and design preservation steps.
- Validation commands/scenarios to execute in later isolated environment (not now), acceptance criteria and stop gates.
- Estimated effort/risk range and critical path to 01 January; flag impossibility or missing information early.
  Prioritize complete booking persistence, SCMS visibility and notification over deferred portal/OTP work. Avoid unrelated redesign/refactor, parallel backend, or changing existing role/financial rules. Schedule asset work independently where safe, contract approval before backend/frontend integration, end-to-end local verification before client UAT and production approval.

11. Owner/client decision register
    Return only unresolved decisions, each with recommendation, alternatives, rationale, impact of delay and what can proceed without it. Do not choose unapproved business rules. Check:

- Required/optional contact and bicycle fields; consent/privacy copy and retention.
- Exact date/time vs preferred window, timezone, business hours, holidays and validation limits.
- Service package/customer-facing labels vs canonical catalogue identifiers.
- Guest identity/linking workflow; whether existing appointment model is safe or a minimal stage is necessary.
- Who can review, confirm, cancel and convert to ticket; state mapping and audit.
- Notification recipients, unread behavior and latency expectation (refresh/poll/live); manual WhatsApp workflow.
- Actual photography assets, permission, existing visual placement and approved content.
- Deployment domains, environment, UAT tester, release approver and rollback owner (do not access production).
- Whether any post-launch portal remains available to another existing consumer, and route gating scope.

12. Mandatory master roadmap maintenance — no writes in this phase
    Read implementation-prompts/IMPLEMENTATION-ROADMAP.md and approved specs at start. Preserve baseline and all prior execution records. This supersedes the normal append requirement for Launch 01 only because the audit is strictly read-only. Do not edit or append any file. Return a ready-to-append proposed dated entry, using actual execution date/time IST, with:

- Phase ID/title and approved scope.
- Source projects, branches/HEAD, audited paths and evidence.
- Actual work completed and files changed (none).
- API/schema/feature findings and reuse decisions (proposed vs approved).
- Validation performed and explicitly not performed.
- Design/security assessment, blockers, owner decisions and next actions.
- Source/config/database/production/messaging/Git boundaries observed.
- Proposed next phase and prerequisites.
  Report exact discovered master roadmap path and whether read succeeded. If not found, report attempted safe lookup and explicitly mark unresolved location. A later authorized documentation phase can append the entry and verify it; do not claim it has already been written.

13. Final audit report format
    Return one complete Markdown-formatted response with:
1. Executive summary and observed state (no fictional completion claims).
1. Source inventory, branches, baseline working-tree state and documents read.
1. Findings for React, Angular SCMS, Angular reference, backend and offline schema.
1. Required matrices A–G and annotated source call flows (request to durable persistence to SCMS and notification).
1. Minimal recommended architecture and compatibility tradeoffs; clearly mark proposals.
1. Critical/blocking gaps and owner decisions, sorted by launch impact.
1. Revised implementation sequence, estimates, dependencies, and proposed prompts 02–08.
1. Proposed testing/UAT and deployment gates.
1. Proposed master roadmap execution entry.
1. End-of-audit working tree comparison, no-change and no-production-access confirmation.
1. Gate table and next action.
   For gates use VERIFIED IN SOURCE, PARTIAL, MISSING, UNKNOWN/BLOCKED, or DEFERRED. Separately give planning GO / CONDITIONAL GO / NO-GO for Launch 02, 03, 04, 05, 06, 07 and 08, with exact prerequisites. Runtime and production readiness remain NOT CERTIFIED in Launch 01. No claim of full security or release readiness without executed tests in later phases.
1. Definition of done and mandatory stop
   The audit is done when all accessible relevant source areas have been examined, required matrices completed with citations, minimum launch path and decisions identified, uncertainty honestly recorded, and unchanged workspace verified to the extent possible. Return the report even if some projects are inaccessible; label incomplete coverage and required access.

STOP after reporting. Do not implement changes, save source, add migrations, change route/config/imagery, call live APIs, send messages, connect to any DB, deploy, commit, push, or begin subsequent phases automatically. Request owner approval of the proposed implementation scope and necessary business decisions before Launch 02/03. Production actions always require separate explicit authorization.
