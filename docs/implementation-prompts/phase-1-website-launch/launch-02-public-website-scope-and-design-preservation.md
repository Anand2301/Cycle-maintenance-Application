# Launch 02 — Public Website Scope and Design Preservation

**Project:** FreeWheel Factory — Phase 1 Website Launch  
**Target:** 01 January 2027 (IST)  
**Execution type:** Scoped React implementation, local visual/functional verification and roadmap maintenance  
**Prerequisite:** Launch 01 source audit completed; latest owner decisions approved except notification mechanism  
**Controlling documents:** PHASE-1-LAUNCH-ROADMAP.md and PHASE-1-LAUNCH-DECISIONS.md  
**Mandatory stop:** Complete Launch 02 only, then report and await approval for Launch 03.

## 1. Objective and success criteria

Prepare the existing `freewheel-development/freewheel-frontend-demo` React/Vite website for public Phase 1: Home and Services accessible, a prominent Book a Service CTA connected to the existing booking flow, deferred navigation hidden and direct deferred routes redirected to Home. Prepare actual photo slots and incorporate supplied approved real workshop/service/bicycle photos only when available. Preserve the existing design and code of deferred features. Do not redesign the website.

Launch 02 is not a public release and does not implement the full booking backend. The old four-field demo-request API is insufficient for the newly approved full booking workflow. Do not falsely represent the current booking flow as functional or create real requests during this phase.

## 2. Controlling scope and approved decisions

Read the full decision register before changes. Summary for this prompt:
- Separate `ServiceBookingRequests` table will be implemented in Launch 03 after approved design/migration review. Existing demo-request and appointment contracts remain intact.
- Guest booking will require name, mobile, bicycle type, one of the existing 17 validated website service packages, preferred date and exact preferred time. Issues, email and address are optional. Service package name snapshots are derived from validated IDs server-side. Exact appointment preference is subject to staff confirmation.
- Admin and Manager manage bookings. Phone call or manual WhatsApp confirmation by staff. No automatic booking confirmation, OTP or separate management application.
- **Staff notification mechanism is pending client discussion.** The previous 30-second polling proposal is superseded; no polling, SignalR, external messaging or notification-specific table/API choice is approved.
- Hide deferred navigation and redirect direct deferred public routes to Home. Keep underlying code for later releases.
- Prepare existing image slots now; add approved client photos when supplied. Lack of photos must be reported and is not a reason to redesign or block other Launch 02 tasks; final public photo readiness still requires real approved assets.

The new client brief and decision register supersede any earlier Phase 18/18.1 suggestion that a four-field inquiry is a complete appointment booking or that OTP must be enabled for launch.

## 3. Mandatory workspace discovery and pre-change baseline

1. Open the existing `CycleMaintenance.code-workspace`; verify actual casing, root paths and repository instructions. Identify React target, Angular SCMS (`cycle`), Angular reference (`bicycle-service`), .NET API and database migration sources. Do not assume historical paths are still correct.
2. Read `implementation-prompts/IMPLEMENTATION-ROADMAP.md` (Launch 01 reported an actual path under `docs/implementation-prompts/`), approved specifications, launch baseline, decision register and Launch 01 audit. Review Phase 18/18.1 relevant source/execution notes.
3. Inspect current branches, HEAD, status, working diffs and untracked work. Preserve all existing owner changes, including unfinished Phase 18/18.1 files and local Angular edits. No destructive Git operations, mass formatting or hidden overwrite.
4. Inspect React package manifest/lockfile, route definitions, layout, navbar (desktop/mobile), footer, service data and cards, Home/Services components, Appointment form, client portal guards, CTA/link helpers, styling rules, asset directory, SEO metadata, SPA fallback and environment conventions. Historical hints: `src/App.jsx`, `src/components/layout/navbar.jsx`, `src/data/services.js`, `src/data/bookingPackages.js`, `src/pages/Appointment.jsx`, `src/services/appointmentService.js`, `src/services/apiClient.js`, `public/_redirects`. Resolve actual locations before any changes.
5. Create a baseline route/navigation/CTA inventory, visual asset slot inventory and baseline screenshots. Use existing local toolchain and an isolated browser; prevent requests to production endpoints or messaging services. If existing config points to production, use safe local-only overrides or browser request interception first. Do not change committed production config.
6. Run available baseline lint/type-check/test/build commands in a safe local environment, with existing package manager and installed dependencies. If prerequisites missing, report exact blockers; do not replace framework, add unnecessary dependencies or alter lockfiles without scoped justification.

Capture representative baseline screenshots of Home and Services at desktop (1440×900), tablet (768×1024), mobile (390×844) and any existing breakpoints relevant to navigation. Capture booking entry and form if accessible. Record viewport, route, animation handling and screenshot paths; wait for fonts/media and compare equivalent stable states. Do not claim visual parity without evidence.

## 4. Implementation boundaries

Allowed changes:
- Existing React target source, narrowly scoped route/navigation/link/CTA/image configuration, relevant local page metadata and scoped tests.
- Minimal safe interim booking availability handling, only as described in Section 6.
- Approved supplied image assets and local test evidence.
- Scoped launch documentation and mandatory master roadmap maintenance.

Read-only: other Angular applications, .NET API, PostgreSQL schema/migration files and existing reference contracts. No changes to their source or runtime configuration.

Prohibited: redesign; framework migration; new booking backend/database migration; real public submission; adding/activating notification or OTP provider; client portal removal; real customer contact or messaging; production API/database/Neon access; deployment, external account/configuration changes; commits, pushes, destructive Git commands; unrelated refactoring or new features. Use synthetic data and isolated test mocks where needed. Do not send any request to live backend or production even if supplied credentials/config exist.

## 5. Public route scope and navigation gating

### 5.1 Route matrix and behavior
Audit actual router definitions, aliases, nested routes, catch-all behavior and navigation consumers. Implement an explicit Phase 1 allowed-route policy consistent with existing router conventions; preserve any required technical/legal routes only with verified requirement.

| Route/feature (historical paths; verify) | Phase 1 expected behavior |
|---|---|
| / | Home accessible |
| /services | Services accessible |
| /appointment | Existing booking entry/preview accessible; actual submission gated until full flow integrated |
| /shop and /shop/:handle | Redirect to / |
| /customization | Redirect to / |
| /manufacturing | Redirect to / |
| /client/login, /client/dashboard and all /client/* | Redirect to / |
| Other unfinished public routes and aliases | Redirect to / if part of deferred scope |
| Required legal/technical paths, static assets and hosting fallback | Preserve where justified; report actual behavior |

Use existing React Router conventions (e.g., redirect with replace navigation) for deferred routes, including direct URL entry, browser refresh and nested variants. Avoid redirect loops, flashing deferred content, transient data fetching or unauthorized client dashboard network calls. An existing client session must not bypass Phase 1 route policy. Do not redirect legitimate static assets or break public links. Retain working SPA fallback (historically Netlify `public/_redirects`) and check local preview behavior. Do not change deployment provider settings.

Prefer a minimal centralized launch-scope mechanism if supported by codebase; default Phase 1 gating must actually apply in intended release build. Do not introduce an unnecessarily complex feature-flag framework, public query-string bypass, unapproved production override or authentication weakening. If a future-release configuration is needed, keep it explicit and non-publicly toggleable, and document it. Hide rather than delete deferred components and their relevant tests. Route gating is a release visibility choice, not a replacement for backend authorization.

### 5.2 Navigation and entry points
- Keep Home and Services navigation accessible in desktop and mobile.
- Hide Account/client portal, Shop, Customization, Manufacturing and other deferred links from desktop/mobile navbar, menus/drawers, footer, Home/Services CTAs and any visible links. Audit internal links, image links and brand logo navigation.
- Keep existing layout, logo, header/footer shell, typography, style tokens, animation timing and interactions; only remove/adjust deferred items and necessary resulting spacing to keep visual integrity.
- Do not leave empty menu dividers, broken CTA targets or a navigation element that redirects unexpectedly merely because it was hidden somewhere else.
- Retain genuinely necessary external contact/social/legal links only where appropriate and approved; ensure no auto-popup or real messages.
- If existing marketing sections promote disabled features, preserve structure and content unless it creates misleading actionable promises; report any minimal approved change separately. Never change service packages, pricing or promotional copy without approval.
- Provide accessible keyboard focus, semantic links/buttons, usable mobile menu and no new horizontal overflow.

## 6. Book a Service CTA and interim booking safety

Prominently display Book a Service on Services page using existing CTA component/style (e.g. existing `.svc-btn--primary` if verified). Reuse existing booking URL helper and package-specific preselection. If current CTA already meets the requirement, preserve it and verify prominence rather than duplicating it. Add a top-of-page CTA only if needed, without altering hero design or unrelated sections.

Ensure package CTAs correctly route to existing `/appointment` or existing equivalent and preserve validated preselection value. Audit all 17 existing public packages (actual identifiers and names) and document their source mapping for Launch 03/05. Do not invent IDs, change labels/prices or equate static identifiers with DB IDs. Produce a mapping deliverable using the verified catalogue; if multiple sources disagree, record conflict for approval.

The audited existing `Appointment.jsx` sends only four fields to `POST /api/demo-requests`; before Launch 05 that path cannot honestly be advertised as complete booking. Do not wire new API endpoints, persist fake records, auto-open WhatsApp, send messages, or simulate production success. In Phase 1 mode before integration, allow the form/entry to be previewed safely but disable/block the legacy submission for the new service-booking flow and use concise accurate interim feedback (e.g. 'Online booking is being prepared. Please contact the workshop for assistance.'). Do not require login or OTP to view the form. Avoid requiring a new fake backend. Keep existing legacy inquiry service contract/source intact for any separately authorized consumer. If the actual route has already been converted safely to the new approved API by owner changes, do not overwrite it; report evidence and coordinate approval before modifying it.

Launch 05 is responsible for full form and endpoint integration: exact preferred time, required/optional rules, idempotency, validation, true pending booking receipt and reference. Record known form gaps for Launch 05; do not implement backend business logic now. Public deployment is NO-GO until the real booking journey and notification requirement are delivered and accepted. Preview gating is not final launch functionality.

## 7. Photography preparation and integration

The owner approved preparing existing image slots while awaiting actual client photos. Do not generate stock or AI imagery and describe it as a real workshop. Do not source third-party imagery, fabricate client assets, alter branding, remove layout media or use external remote image URLs without approval.

### 7.1 Asset manifest
Inspect actual Home and Services image/media references, data-driven slots and fallbacks. Launch 01 reported service data slots with `image: null` and blueprint fallbacks; verify actual source. Record:
- Component/data property and page.
- Existing file or placeholder and asset dimensions/aspect ratio if known.
- Intended real photograph (workshop exterior/interior, servicing, bicycle detail or relevant service category).
- Suggested crop/orientation, responsive sizing/loading priority, useful alt text and file naming.
- Whether asset is supplied, rights approved, mapped, integrated or pending.
- Mobile crop and contrast behavior to check.

Prepare a straightforward local asset path/slot mapping following existing project conventions and reusable configuration. Keep safe existing placeholder/fallback when no approved photograph is available. Avoid broken imports or references to nonexistent assets; do not create artificial filler photographs. Do not force one image into unrelated slots just to mark them complete.

### 7.2 If approved photos are available
Integrate into existing image slots only, preserve overlays, aspect ratio, rounded treatments, stacking, video/hero animation behavior, typography, spacing, color and section structure. Optimize appropriate local formats/sizes using existing workflow; retain originals if available/authorized. Use descriptive alt text for meaningful photographs and appropriate decorative alt treatment. Prevent layout shift, unnecessary huge downloads and blur/cropping of relevant details. Lazy load noncritical images where compatible; prioritize existing hero based on current loading design. Check image load errors and nonvisual fallback.

If photos are missing or approval unclear, report exact outstanding asset requirements and leave a working original fallback. Separate 'slots ready' from 'actual photography completed'; final launch photo gate remains conditional until assets are approved and verified. Do not block route/CTA preparation on absent photos.

## 8. Visual design preservation

The current website is the design authority. Preserve:
- Existing layout, section sequence, logo, colors, typefaces, design tokens, backgrounds, gradients, video/animation timing, interactions, responsive breakpoints and component styling.
- Existing Home and Services marketing content and service package presentation except explicit necessary changes.
- Footer and navbar visual identity; navigation item removal is an intentional scope change, not permission to redesign.
- Existing booking page presentation, deferred pages and client portal code.

Do not introduce new global styles, new framework/component library, replacement hero, new page template, decorative elements, global CSS reset, unrelated performance refactor or mass formatting. Reuse existing styling mechanisms. If scoped CSS is needed for navigation/CTA or image-slot fit, isolate it and explain exact reason.

Perform before/after visual comparison at matched viewports/state, including hero/header/footer, Services catalogue, package buttons, mobile nav open/closed and booking route. Account for intentional navigation/CTA/image changes. Inspect full-page screenshots and interactions; verify no clipping, overflow, layout shift, unreadable text, broken media or unintended component changes. Pixel comparison may exclude intentionally changed regions only with documented scope. Do not claim byte-identical images if animations/fonts differ; provide meaningful evidence.

## 9. Local verification and release gate

Use existing React/Vite commands from manifest. Verify isolated local dev and production preview as feasible, without any production API calls. Use Playwright or existing browser tests where available; keep test additions minimal and avoid introducing unsupported dependencies. Intercept external calls or configure a safe local stub for rendering only. Do not generate actual customer PII or persist bookings. No real messages.

| Required validation | Expected result |
|---|---|
| Home, Services direct URL and refresh | Render correctly |
| Booking CTA and each existing package CTA | Correct local route and preselection; no duplicate CTA confusion |
| Deferred paths including nested/deep links | Redirect to Home; no content flash/portal fetch |
| Desktop/mobile navbar, footer, Home and Services links | No deferred entry, broken links or blank navigation artifacts |
| Active authenticated client session in test fixture | Does not bypass release gate; no secrets or real auth calls |
| Back/forward history and unknown route behavior | No redirect loops; existing expected fallback preserved |
| Booking preview | Accessible without OTP; no misleading success or legacy mutation |
| Existing media slots | No broken imports/load errors; approved photos shown accurately if available |
| Visual regression | Existing design preserved apart from approved intentional changes |
| Accessibility and responsiveness | Keyboard navigation, focus, image text alternatives, no horizontal overflow |
| API/messaging safety | No live API requests, writes, WhatsApp auto-popup or provider credentials in bundle |
| Build/lint/type/test commands present in project | Run and record exit status, errors/warnings and limitations |
| Unchanged Angular/.NET/database references | End-of-phase status/diff evidence; no changes |

Run actual commands where feasible and record outputs/paths. Separate PASS, FAIL, NOT RUN and BLOCKED. A missing test framework is not a passing test. No need to rerun historical full .NET/Angular suites during React-only scope unless a genuine compatibility reason requires it and it can be performed safely without writes to read-only projects. Later Launch 07 owns actual cross-stack certification. Do not infer runtime or production compatibility from build alone.

## 10. Deliverables

Return a report containing:
1. Executive summary and goal completion.
2. Actual workspace roots/branches/HEAD and baseline/current working-tree status, with existing dirty changes distinguished.
3. Route matrix before/after including direct-access tests and link cleanup.
4. CTA and 17-package mapping (actual package ID, name, source, preselection route; no invented database IDs).
5. Asset manifest and pending client-photo list (slots prepared vs photos integrated).
6. Actual files created/modified, scoped design decisions and rationale.
7. Matched desktop/tablet/mobile screenshots and visual comparison results; intentional changes separated from regressions.
8. Build/lint/test/browser validation and safety evidence; blocked tests honestly recorded.
9. Confirmation no backend/Angular/database edits, production access, real messages, Git commits/pushes or deployments.
10. Launch 03 handoff: approved separate ServiceBookingRequests architecture, required/optional fields, exact time, package mapping, Admin/Manager permissions, manual phone/WhatsApp confirmation, pending notification mechanism, current form gaps, unresolved client decisions and required approvals.
11. Roadmap/decision register update verification and final gate verdicts.

Use these independent verdicts:
- Public route scope: GO / CONDITIONAL GO / NO-GO.
- Navigation/CTA: GO / CONDITIONAL GO / NO-GO.
- Existing design preservation: GO / CONDITIONAL GO / NO-GO.
- Photo slot preparation: GO / CONDITIONAL GO / NO-GO.
- Actual photo integration: GO if verified or CONDITIONAL/PENDING if assets absent.
- Local React build/testing: GO / CONDITIONAL GO / NO-GO.
- Booking integration readiness: PENDING Launch 03/05 unless existing verified implementation is separately evidenced and approved.
- Staff notification: PENDING CLIENT DECISION (D07).
- Overall public production release: NO-GO pending Launch 03–08 and explicit approval.

## 11. Mandatory master roadmap maintenance

Before changing code, read the actual master roadmap and all controlling documents. Preserve existing baseline and prior execution entries; do not rewrite plans or mark actual implementation complete prematurely.

If the Launch 01 audit's proposed entry has not been appended and its exact contents are available, append it as a historical offline/read-only audit, noting actual audit date and that no tests/production access occurred. Do not fabricate the missing entry if not available. Record the latest decision register as a dated decision event or add its path/reference; explicitly state D07 supersedes prior polling suggestion and remains pending client discussion. Keep all nine approved decisions intact. If the register isn't yet in workspace launch folder, place the provided companion file there as an approved documentation artifact; preserve any existing version and reconcile conflicts rather than overwrite.

Append a dated Launch 02 execution log with approved scope, actual work, files changed, source mapping, tests and screenshots, asset status, decisions, blockers, design/security impact, boundaries, gate results and next actions. Read back the updated portion and report the actual file path. If documentation writes are prohibited or files inaccessible, return a proposed log and decision reference instead; do not falsely claim completion.

## 12. Definition of done and mandatory stop

Launch 02 is complete at its own scope when all approved route/navigation/CTA changes are implemented and verified, existing design remains stable, photo slots are prepared with safe fallbacks (actual photos integrated if supplied and approved), booking preview is safe and honest, applicable local checks pass or blockers are transparent, reference apps remain untouched, and master roadmap/decision maintenance is completed or proposed if blocked.

Photo availability is not a prerequisite for finishing route/CTA preparation, but actual approved imagery must be checked before final release. The unresolved notification mechanism does not block Launch 02, but must be resolved before notification-specific implementation and final release. No automatic confirmation or OTP shall be enabled.

STOP after reporting. Do not implement Launch 03–08, create schema changes, connect to PostgreSQL/Neon, send actual messages, create live bookings, commit, push or deploy. Obtain owner approval before proceeding to backend booking design/implementation. The target date does not override a NO-GO release gate.
