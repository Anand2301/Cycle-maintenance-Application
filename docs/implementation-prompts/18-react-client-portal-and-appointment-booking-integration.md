# Phase 18 — React Client Portal and Appointment Booking Integration

## 1. Objective

Implement the existing Client Authentication, Client Dashboard and Appointment Booking functionalities into the `freewheel-developement` React application within the existing `cyclemaintenance.code-workspace`.

Use the existing Angular applications and .NET backend as the canonical functional references.

The objective is functional integration, not website redesign, framework migration or backend redevelopment.

## 2. Mandatory workspace discovery

Before making any modifications:

1. Open and inspect `cyclemaintenance.code-workspace`.
2. Identify the actual root directories of:
   - `freewheel-developement` — React target application.
   - Angular frontend containing the existing client login and client dashboard.
   - `bicycle-service` — Angular appointment booking application.
   - Cycle Maintenance .NET backend.
3. Inspect Git status, current branches and existing uncommitted changes.
4. Read the existing implementation roadmap and approved specifications.
5. Identify the React framework, routing library, styling system, component library, state management, package manager and environment configuration.
6. Identify existing React navigation links, buttons and CTAs associated with client login and appointment booking.

Do not assume directory paths, API endpoints, DTOs or package versions. Discover them from the workspace.

Preserve all existing user changes.

## 3. Strict design preservation requirements

The existing `freewheel-developement` design must remain unchanged.

Do not modify existing:

- Landing page layout.
- Hero section.
- Navigation appearance.
- Footer appearance.
- Typography and font families.
- Brand colours.
- Backgrounds and gradients.
- Images and videos.
- Animations and transitions.
- Spacing and alignment.
- Responsive breakpoints.
- Existing marketing content.
- Existing component appearance.
- Service package presentation.
- Existing visual effects.

Do not copy the Angular or PrimeNG visual design into React.

Implement new screens using the existing React application's design language, reusable components, typography, colours and styling conventions.

Existing login and booking CTAs may be connected to functional routes or handlers without changing their appearance.

If no suitable entry point exists, report the proposed minimal navigation addition before implementing it.

Do not introduce global CSS changes that affect existing pages.

## 4. Stage A — Existing functionality audit

### A.1 Client authentication audit

Inspect the existing Angular client authentication implementation.

Identify:

- Login components and routes.
- Authentication services.
- OTP request and verification endpoints.
- Supported authentication channels.
- Request and response DTOs.
- Phone number validation.
- OTP validation and resend behaviour.
- Authentication token handling.
- Customer identity resolution.
- Session persistence.
- Route guards.
- Logout behaviour.
- Error handling.
- Session expiration behaviour.

Verify all identified contracts against the .NET backend.

### A.2 Client dashboard audit

Inspect the existing Angular client dashboard.

Identify all implemented screens, components, services and endpoints related to:

- Customer profile.
- Registered bicycles.
- Active service tickets.
- Ticket details and progress.
- Service history.
- Invoices.
- Payment information.
- Appointments.
- Notifications.
- Service reminders.
- Next service due dates.

Determine which features are currently supported by the backend.

Do not invent unsupported dashboard features.

### A.3 Appointment booking audit

Inspect the existing appointment booking implementation in `bicycle-service`.

Identify:

- Existing three-step booking workflow.
- Form fields.
- Required and optional fields.
- Service package selection.
- Customer information.
- Bicycle information.
- Date and time selection.
- Availability and slot validation, where supported.
- Form validation rules.
- Booking request construction.
- API integration.
- Success and failure handling.
- Confirmation workflow.
- Guest and authenticated booking behaviour, where supported.

Preserve the existing functional behaviour and business rules.

### A.4 Audit deliverable

Prepare a feature and API mapping containing:

- Source application.
- Source component or service.
- Source file path.
- Existing endpoint and HTTP method.
- Authentication requirement.
- Request and response contracts.
- Proposed React implementation location.
- Implementation dependencies.
- Known limitations.

## 5. Stage B — React integration foundation

Implement the minimum shared infrastructure required for the new functionality.

Reuse existing infrastructure wherever available.

Requirements:

- Environment-based API base URL.
- Centralised API request handling.
- Type-safe contracts where the project supports TypeScript.
- Authentication state management.
- Authorisation header handling.
- Consistent API error handling.
- Loading and empty states.
- Protected route handling.
- Session expiry handling.
- Request cancellation where appropriate.
- Duplicate submission prevention.

Do not introduce unnecessary dependencies or replace the existing React architecture.

Do not hardcode production API URLs, secrets, tokens or provider credentials.

Use the existing environment configuration conventions.

## 6. Stage C — Client login implementation

Reimplement the existing Angular client login functionality using React-native components and patterns.

Requirements:

- Reuse the existing backend authentication endpoints.
- Preserve existing phone number and OTP validation rules.
- Support existing configured authentication channels.
- Implement OTP request, verification and resend functionality according to the existing contracts.
- Display loading, success and error states.
- Prevent duplicate OTP requests.
- Handle invalid and expired OTPs.
- Handle authentication failures and rate limiting.
- Redirect authenticated customers to the client dashboard.
- Prevent unauthenticated access to protected client routes.
- Restore valid sessions after page refresh where supported.
- Implement logout and clear customer-specific session data.

Do not bypass backend authentication.

Do not implement hardcoded OTPs or fake authentication in production code.

Do not send real SMS or WhatsApp messages during implementation or testing without explicit approval.

If messaging providers are not configured, report the dependency and use isolated test mocks only.

## 7. Stage D — Client dashboard implementation

Implement the client dashboard within the React application using the existing Angular client portal as the functional reference.

Implement all verified, supported client-facing features, including:

- Customer profile.
- Registered bicycle listing and details.
- Active service tickets.
- Service status and progress.
- Service history.
- Invoice listing and details.
- Payment information.
- Appointment information.
- Notifications.
- Service reminders.
- Next service due dates.

Use real API responses rather than static demonstration data.

Implement appropriate loading, empty, error and retry states.

Ensure that customer-specific data is accessible only to the authenticated customer.

Do not expose administrative, manager, technician or accounting functionality.

Reuse existing API endpoints rather than creating duplicate endpoints.

Avoid unnecessary API requests, repeated fetches and unbounded data loading.

Clear customer-specific cached data when the authenticated identity changes or the user logs out.

Invoice downloads, appointment cancellation, profile editing and other mutations must only be implemented if supported by existing backend contracts.

## 8. Stage E — Appointment booking implementation

Reimplement the existing `bicycle-service` appointment booking workflow in React.

Preserve its existing functional steps, validation rules and backend contracts.

The React implementation must:

- Connect existing appointment booking CTAs.
- Preserve the existing service selection behaviour.
- Collect the required customer and bicycle information.
- Implement the existing date and time selection rules.
- Validate required fields.
- Preserve supported guest booking behaviour.
- Support authenticated customer booking where already supported.
- Submit the existing appointment request contract.
- Prevent duplicate submissions.
- Handle unavailable dates or slots where supported.
- Display successful booking confirmation.
- Display meaningful API validation errors.
- Preserve entered information when recoverable errors occur.

Reuse existing React service package data or components where appropriate, provided they remain consistent with backend requirements.

Do not create a second appointment booking backend.

Do not change service prices, service identifiers, appointment rules or availability logic.

Do not introduce unsupported booking features.

## 9. Stage F — Routing and navigation

Inspect the existing React routing configuration before adding routes.

Suggested routes, subject to existing conventions:

- `/client/login`
- `/client/dashboard`
- `/client/bicycles`
- `/client/services`
- `/client/invoices`
- `/client/appointments`
- `/appointment`

Reuse existing routes if equivalent routes already exist.

Requirements:

- Connect existing login and appointment CTAs.
- Support direct route navigation.
- Support browser refresh on newly implemented routes.
- Support browser back and forward navigation.
- Preserve all existing public routes.
- Implement authentication-based route protection.
- Ensure mobile navigation works correctly.
- Preserve existing navigation appearance.

Do not introduce routing changes that break existing landing pages or deployment configurations.

## 10. Stage G — Security and API compatibility

Verify:

- Existing authentication contracts.
- Customer-level authorisation.
- Session expiry and invalid-token behaviour.
- Cross-customer data isolation.
- Unauthorised API access handling.
- Existing CORS configuration.
- OTP abuse and rate-limiting behaviour.
- Sensitive data exposure.
- Environment configuration.
- Input validation.
- Duplicate appointment submission handling.

Do not weaken backend security to make the React integration work.

If CORS, authentication, API contracts or missing endpoints block integration, document the exact issue and proposed correction.

Do not modify the backend without explicit approval.

## 11. Stage H — Visual regression verification

Before implementation, capture baseline screenshots of the existing React website at representative desktop, tablet and mobile viewport sizes.

After implementation, capture equivalent screenshots.

Compare:

- Landing page.
- Hero section.
- Navigation.
- Service sections.
- Existing public pages.
- Footer.
- Mobile layout.
- Existing animations and interactions.

Verify that no unintended visual changes have occurred.

New client and appointment screens must visually match the existing React website.

Report any intentional or unavoidable visual differences separately.

Do not certify design preservation without performing visual verification.

## 12. Stage I — Functional testing

Use the existing project test framework and an isolated local or UAT environment.

Test:

- Existing public website navigation.
- Client login.
- OTP request and verification.
- Invalid and expired OTP handling.
- Session restoration.
- Protected route access.
- Logout.
- Customer dashboard loading.
- Bicycle details.
- Service history.
- Invoice access.
- Customer data isolation.
- Appointment form validation.
- Service selection.
- Appointment submission.
- Duplicate submission prevention.
- API failure handling.
- Mobile and desktop functionality.
- Direct route refresh.
- Existing website regression.

Run the applicable lint, type-check, test and production build commands.

Use Playwright or the existing browser testing framework for end-to-end verification where available.

Do not claim a test has passed unless it has actually been executed successfully.

## 13. Modification boundaries

Allowed:

- React application source code.
- React application tests.
- Necessary React environment configuration examples.
- Minimal React routing integration.
- React implementation documentation.
- Mandatory implementation roadmap maintenance.

Read-only references:

- Existing Angular frontend.
- `bicycle-service`.
- Existing .NET backend.
- Existing database schema and migration files.

Prohibited without explicit approval:

- Angular application modifications.
- Backend modifications.
- Database schema changes.
- Production database access.
- Production data mutations.
- Real SMS or WhatsApp messages.
- Production appointment creation.
- Production deployments.
- Git commits.
- Git pushes.
- Destructive Git operations.
- Unrelated refactoring.
- Existing React website redesign.

If implementation requires changes outside the approved scope, stop the affected work and report the dependency.

## 14. Mandatory master roadmap maintenance

Before implementation, read:

`implementation-prompts/IMPLEMENTATION-ROADMAP.md`

Also read the relevant approved specifications and previous implementation records.

Preserve the roadmap baseline and all existing execution entries.

Append a dated Phase 18 execution log containing:

- Approved scope.
- Actual implementation completed.
- Source applications inspected.
- Files created and modified.
- API endpoints reused.
- Functional decisions.
- Design preservation verification.
- Tests executed and results.
- Build results.
- Blockers and unresolved dependencies.
- Security findings.
- Remaining work.
- Recommended next action.

Verify that the roadmap update is present and report its exact path.

If roadmap writes are prohibited, return the proposed execution log instead.

## 15. Final implementation report

Provide a complete report containing:

1. Executive summary.
2. Workspace and architecture findings.
3. Existing Angular-to-React feature mapping.
4. Client authentication implementation status.
5. Client dashboard implementation status.
6. Appointment booking implementation status.
7. API integration mapping.
8. React files created and modified.
9. Environment variables required.
10. Desktop and mobile verification.
11. Before-and-after visual comparison.
12. Functional test results.
13. Security verification.
14. Build and lint results.
15. Confirmation of untouched source applications.
16. Roadmap maintenance confirmation.
17. Blockers and remaining dependencies.
18. Final release-readiness verdict.

Provide separate GO, CONDITIONAL GO or NO-GO verdicts for:

- Client authentication.
- Client dashboard.
- Appointment booking.
- API compatibility.
- Existing design preservation.
- Security.
- Local build readiness.
- Production deployment readiness.

Production deployment remains separately gated and must not be performed during this phase.

## 16. Definition of done

The phase is complete only when:

- The existing React website design is preserved.
- Client authentication works using the existing backend.
- The client dashboard displays authorised customer data.
- Appointment booking works using existing business rules.
- Existing React website functionality remains intact.
- Desktop and mobile verification is completed.
- Angular reference applications remain unchanged.
- Backend and database remain unchanged.
- Applicable tests and production builds pass.
- The master implementation roadmap is updated.
- All unresolved dependencies are explicitly documented.

The final objective is one unified Freewheel Factory React website that combines the existing public website, client portal and appointment booking functionality without redesigning the website or duplicating the backend.
