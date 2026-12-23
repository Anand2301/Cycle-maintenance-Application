Phase 18 — Render Docker Deployment and Production Readiness
Project: Freewheel Factory — Cycle Maintenance / Cycle Service Centre Management System
Target: .NET 10 + FastEndpoints + Dapper + Npgsql + Neon PostgreSQL 16 + Angular 20
Execution agent: Antigravity, using the existing Cycle Maintenance workspace
Mode: Local implementation, isolated verification and release preparation only
Prepared: 2026-12-23 (IST)

1. Mission and authority
   Act as a senior .NET/Angular engineer, DevOps engineer and release verification lead. Inspect the actual code and implementation history first. Prepare the existing backend for Render's Docker Web Service runtime and the existing Angular frontend for HTTPS API integration from its approved Netlify/Vercel host. Keep Neon PostgreSQL as the eventual database provider; do not create another database architecture or rewrite the application.

Implement the necessary deployment files, narrowly scoped backend/frontend configuration changes, automated tests, deployment instructions and reproducible local rehearsals. Deliver evidence-based readiness decisions, not merely a suggested Dockerfile.

This prompt is NOT authorization to deploy, access production, or change cloud resources. Local changes and disposable local tests are authorized. No new workspace, project scaffold, application rewrite, or replacement repository.
Non-negotiable boundaries

- Do not connect to, resolve/test credentials for, query, dump, migrate, seed, or modify Neon production or any other remote database. This prohibition includes read-only queries and startup checks. Do not run psql, pg_dump, database tools, health probes, application launch profiles or tests against a remote DB.
- No Git pushes, force pushes, PRs, branch publication, fork synchronization, remote repository changes, Git commits or tags without separately supplied explicit approval. Inspect local Git references and status only; do not fetch/pull unless authorized. Do not switch branches, reset, stash, clean or discard user changes. Do not write unrelated files.
- No Render service creation, Blueprint sync, deployment, environment-variable changes, API calls, CLI changes, container registry pushes, frontend deployments, DNS changes or paid resource provisioning. Do not open a deployment wizard that automatically deploys on confirmation.
- Do not use real email, WhatsApp, SMS, OTP, payment, invoice delivery or notification providers. Use deterministic fake providers and synthetic recipients; block external delivery and inspect outbox logs locally.
- Do not expose passwords, signing keys, connection strings, customer data, test tokens, provider credentials or secrets in source, Docker history/layers, build arguments, reports, screenshots, HAR files, terminal output or logs. Do not copy production data to local. Official documentation and base image/package retrieval may be used when necessary; application and DB test traffic must remain isolated.
- Do not relax DB host restrictions, authentication, authorization, locking, validation, financial integrity, migrations, audit, TLS or other safeguards merely to make the container start.
- Do not use production environment credentials for a local launch. Require independent, explicit approval for each subsequent production access, migration, push, service creation/deployment, frontend rollout, and destructive operation. Approval of this prompt authorizes none of these.
- Stop on conflicting instructions, unidentified DB target, missing critical source, leaked credentials, unsafe deployment defaults, destructive schema changes, missing trusted-proxy design, or inability to guarantee isolation. Report the issue; continue only genuinely safe independent work.

2. Existing project context — verify, do not assume
   Use actual repository contents as the source of truth. Context from prior phases is a guide, not proof of the current branch state.

- Backend may reside at Cycle-maintenance-Application/Cycle App/Cycle App/, with its .csproj, Program.cs, settings, endpoint and service files in that nested directory. Determine actual solution/project references and assembly name. Paths contain spaces; quote commands.
- Frontend uses Angular 20 and PrimeNG, with runtime URL configuration previously implemented (possibly public/config.json). Verify source and generated assets before touching configuration.
- Backend previously used .NET 10, FastEndpoints, Dapper and Npgsql; retain supported versions unless a demonstrated blocking compatibility/security issue requires an approved isolated fix.
- Development/Testing DB host guard previously blocked remote/Neon connections. NeonProduction was a custom launch/configuration profile. A launch profile is not automatically loaded by a published Docker app. Inspect exact host-environment selection, config precedence and production-only branches, including any checks relying on IsProduction().
- Previously reported production baseline: PostgreSQL 16.16, 60 public base tables, 3 views, 12 migrations through 20261220_02_R631_ProductCodesHsnOptionalSuppliersIncomingBatches.sql. Treat these as historical user-reported figures only. Do not contact Neon to confirm. Establish actual local migration chain from approved files; account for later changes.
- Previously verified business areas: workshop dashboard, staff/customers/bicycles, tickets and completion lock, service/parts catalogue, purchases/suppliers/inventory and weighted cost, invoice/payment/GST and accounting, reports, customer portal/notifications and OTP. Check what is implemented on this branch. Preserve existing contracts and role constraints, including Admin-only accounts, Admin/Manager discount permission, Admin/Manager/Technician invoice generation, Manager workshop operations except accounts, no negative stock, customer soft deactivation, immutable completed-ticket history. Where policy or implementation diverges, report rather than invent rules.
- Earlier reports had passing backend/frontend suites; use the current test totals and current baseline, never copy historical PASS results.
- No phase for opening balances, refunds, period locking, new messaging integrations or unrelated business redesign is implied.

3. Mandatory kickoff: inspect roadmap, specifications and worktrees
   Before implementation:
1. Read implementation-prompts/IMPLEMENTATION-ROADMAP.md in full plus the approved project specification, relevant phase prompts and existing execution reports (including recent migration, accounts and customer portal phases). Locate authoritative files rather than inventing paths. If missing, report blocker and ask for the correct location before roadmap/spec-dependent changes.
1. Identify existing backend/frontend repository roots and use the already established workspace. Capture for each: current directory, git status --short, git branch --show-current, git rev-parse HEAD, short local log, sanitized remotes, existing Docker/CI configuration and relevant changed files. Do not output credential-bearing URLs. No remote network Git operations.
1. Inspect solution and csproj files, project references, target frameworks, SDK/global.json, Directory.Build.\*, NuGet config, lock files, actual output assembly, runtime identifiers, native libraries, content copy settings, Linux case-sensitive paths, startup code, DI, route prefix, API versioning and test projects.
1. Inspect Program.cs middleware ordering; DB factory, migration runner, startup tasks, seed/bootstrap; config providers, appsettings\*.json, options classes, environment checks, User Secrets binding; auth/JWT/rate limits; CORS/proxy/host header handling; logging/error responses; PDF/Excel/storage; Angular runtime config, interceptors and routing.
1. Build a redacted configuration inventory: exact key, source file/line, type, default, required/optional, sensitive/non-sensitive, production behavior, local test value description, validation and deployment owner. Never extract actual secret values.
1. Identify local Docker/Compose availability, OS architecture and DB test tooling. Establish clean baseline using safe local config, current migration artifacts and disposable DB. Run existing builds and full suites; if prerequisites are absent, mark BLOCKED rather than misrepresent PASS. Preserve evidence from pre-existing failures.
1. Produce a short implementation plan mapping requirement to existing files and proposed changes. Keep scope narrow. If unrelated defects are found, log them; fix only directly blocking, low-risk deployment defects and regression-test them. Do not silently expand business scope.
1. Docker implementation
   4.1 Dockerfile
   Add a Dockerfile at the appropriate build-context root or project path. Determine whether the .NET project is standalone or references sibling projects. If sibling sources, central package configuration or solution-level files are needed, use repository-root context and a correctly resolved nested Dockerfile. Do not use COPY ../ to escape the context.

Use official .NET 10 SDK and ASP.NET Core runtime images from Microsoft Container Registry. Multi-stage build: restore, Release publish, minimal runtime. Pin supported distro/version tags or digests according to the repository's dependency policy; document update process. Use a glibc-based Linux runtime if PDF/native dependencies require it; do not switch to Alpine without proof.

Example only for a self-contained project with the Dockerfile/context adjacent to the verified project file. Replace every placeholder with inspected facts; do not paste the unverified example into source.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY ["<actual-project>.csproj", "./"]

# Copy required central files/project references before restore if applicable.

RUN dotnet restore "<actual-project>.csproj"
COPY . .
RUN dotnet publish "<actual-project>.csproj" -c Release -o /app/publish --no-restore /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app

# If verified necessary, install only required Linux runtime libraries/fonts here.

COPY --from=build /app/publish/ ./
ENV ASPNETCORE_HTTP_PORTS=10000
EXPOSE 10000
USER app
ENTRYPOINT ["dotnet", "<actual-assembly>.dll"]
Required:

- Restore with appropriate NuGet feeds and lock-file enforcement if already in use. No embedded auth secrets; use approved secret mounts where privately authenticated restore is necessary, otherwise report blocker.
- Copy only needed source/config/build assets. No SDK/compiler/test fixtures in final image. Verify final DLL/dependency files, settings and intentional PDF assets. Never package production config containing actual secrets.
- Production image runs as non-root (verify base image user, UID and permissions). Only approved scratch/temp directories writable. No broad chmod/chown to bypass failures. Use exec-form entrypoint; graceful SIGTERM, clean request shutdown, no privileged container.
- Bind on 0.0.0.0, internal HTTP port 10000 by default, honor valid Render PORT runtime variable. Avoid hardcoded HTTPS certs, localhost-only binds, conflicting URL settings or literal shell variables in JSON entrypoint. Inspect actual publish platform; validate Render-supported Linux architecture, including linux/amd64 if required, rather than assuming Apple Silicon builds are deployable.
- Do not add migrations, seeds, Admin bootstrap, development servers or background messaging as entrypoint steps. No remote DB access during image build, restore or publish.
- If native dependencies require root installation, perform installation at build time before dropping privileges. Keep packages minimal and remove package caches.
- Inspect image history/configuration/files without printing secrets; record image ID, architecture, size, non-root identity, base tags/digests, build time, and known dependency vulnerabilities. Use available scanner if authorized, or report unavailable explicitly; do not publish image.
- Provide a reproducible build command from the actual context (with quoted paths), a local run command using synthetic config, and troubleshooting for path/assembly, architecture and native dependency errors.
  4.2 .dockerignore and Git hygiene
  Create or update .dockerignore at the actual Docker build context. Adapt to actual files; do not exclude required publish content or central build metadata. Consider:
  **/bin/
  **/obj/
  **/.git/
  **/.vs/
  **/.idea/
  **/.vscode/
  **/node_modules/
  **/.angular/
  **/TestResults/
  **/coverage/
  **/.DS_Store
  **/_.user
  \*\*/_.pfx
  **/\*.key
  **/.env
  **/.env.\*
  **/secrets.json
  **/\*.dump
  **/_.backup
  \*\*/_.bak
  Exclude verified private settings/credentials, local backups, test DB storage, local reports/HAR, any other sensitive paths and unnecessary frontend artifacts (only if not needed by build). Decide how safe example files are retained without admitting secrets. Review existing .gitignore. Ensure sample config contains placeholders only. Evaluate existing tracked files for potential credential exposure using a redacting scanner; never echo a value. If exposure exists, stop release clearance and propose owner-led rotation/remediation; no Git history rewrite.

5. Environment configuration and fail-closed startup
   Preserve existing valid local behavior and the DB security guard. Audit actual configuration before changing code.

- Select and document the correct ASP.NET Core environment for Render based on the implementation. Decide whether existing NeonProduction can be safely used or whether a minimal explicit production-mode refactor is needed. Verify DOTNET_ENVIRONMENT/ ASPNETCORE_ENVIRONMENT precedence under actual host builder; don't set conflicting values. Ensure custom names do not accidentally skip production security paths or load development Swagger/settings.
- Read Render's PORT at runtime; validate integer 1–65535 and reject reserved/invalid values for Render as appropriate. Use a single binding mechanism compatible with existing Kestrel settings. With PORT absent, define safe documented defaults without breaking local profiles.
- Configuration from environment variables must override safe checked-in defaults. Validate required options at startup without leaking credentials. A missing/invalid production-required secret must fail closed instead of falling back to development values or a privileged default.
- Keep actual production DB settings out of code and Docker layers. Use TLS with appropriate hostname/certificate validation per supported Npgsql version and approved Neon connection parameters; no certificate trust-all workaround. Assess connection pooling limits, timeouts, transient failures and pooled vs direct endpoint suitability without contacting Neon. Avoid logging full connection strings. Propose least-privilege app DB role and separate migration role; do not create either.
- Local rehearsal of production-equivalent configuration must use disposable PostgreSQL and synthetic secrets. If existing policy only permits remote Neon hosts in production mode, design a strictly isolated test harness/approved local rehearsal environment that exercises equivalent security without creating a general-purpose production bypass. Do not loosen Development/Testing guard or permit arbitrary host overrides. Verify guard rejection using configuration-only or fake factory tests before any network call.
- Disable any database migration/seed/admin-bootstrap execution at ordinary startup when such behavior could mutate an unapproved database; use an explicitly approved separate migration workflow later.
- Validate auth signing, issuer/audience, token lifecycle and token-version revocation according to prior policy; do not change TTL, hash algorithm or privileges as a deployment shortcut.
  Environment-variable matrix to produce
  Populate exact verified config names in the final report and a safe local example file (never actual values). The nested names below are candidate examples, not assumptions.
  Setting / key to verify Render setting / intent Local rehearsal
  ASPNETCORE_ENVIRONMENT or DOTNET_ENVIRONMENT Exact verified production-mode name Approved isolated mode
  PORT Render-supplied; usually 10000 10000 and alternate test port
  ASPNETCORE_HTTP_PORTS / URL config One binding strategy; avoid conflict All-interface container bind
  ConnectionStrings**... Secret, actual key Disposable local DB, random credentials
  Jwt**... Exact key(s), strong signing material, issuer/audience Synthetic signing material
  CORS origin list (actual config) Exact HTTPS frontend origin(s) Explicit localhost test origin
  Forwarded headers settings Verified proxy trust configuration Test proxy only
  AllowedHosts (if applicable) Approved Render/custom host(s) Explicit test hosts
  Swagger, bootstrap, seed, migration flags Fail-closed disabled in production Only isolated test overrides as appropriate
  SMTP/OTP/SMS/WhatsApp settings Optional or required by verified feature policy; no live integration now Fake providers, delivery disabled
  PDF/asset/temp/storage settings Verified writable temporary locations Container scratch directory
  Logging and rate limits Production-safe levels and policies Diagnostic test config (redacted)
  Document array binding format (e.g. double underscore numeric indices) if used. Do not rely on launchSettings.json, .NET User Secrets or developer machine paths inside the published container.

6. Secure middleware, CORS and reverse proxy
   6.1 CORS and Angular integration

- Reuse existing CORS mechanism. Read exact allowed origins from validated environment configuration rather than hard-coding speculative domains.
- Production permits only approved HTTPS origins for frontend(s); no wildcard, broad regex, origin reflection, arbitrary subdomains, or wildcard plus credentials. Credentials only if the current auth architecture requires them. Preserve token/header behavior and any cookie settings; do not convert auth schemes.
- Confirm middleware ordering: forwarded headers early, routing and CORS before authorization/endpoints as required, authentication then authorization; retain existing error handling/rate limit dependencies. Do not add duplicate middleware.
- Test valid origin, malicious origin, disallowed localhost in production-mode config, preflight OPTIONS with Authorization and Content-Type, expected headers and no CORS bypass of authorization. Verify SPA calls through actual browser.
- Inspect runtime config loading, fetch/cache settings, environment files, service URL builder and route prefix. Use a placeholder production API URL and actual locally running API for rehearsal. Avoid duplicate /api, HTTP mixed content, accidental localhost fallback, and leaked backend secrets. A production build must not embed production secrets. Netlify/Vercel SPA routing fallback must continue to work for deep links, never rewrite API paths accidentally. Only make frontend changes needed for compatible configuration; no deployment.
  6.2 Forwarded headers and HTTPS
- Render terminates public TLS and forwards HTTP internally. Establish a documented trust boundary from current Render documentation; inspect actual ASP.NET Core 10 forwarded-header behavior. Handle scheme and client IP only when needed; do not trust arbitrary clients or spoofed headers.
- Configure trusted immediate proxy/network ranges only from verified deployment architecture, with appropriate forward limits. Do not clear KnownProxies/KnownIPNetworks to trust everyone, enable blanket forwarded-header trust, or guess proxy IPs. If platform trust range cannot be established locally, document a safe conditional design and mark live proxy verification pending; do not claim final production readiness.
- Run forwarded header middleware before HSTS/HTTPS redirection and consumers of scheme/IP. Align HTTPS redirect behavior with proxy termination and HTTP health probes; prevent redirect loops, scheme downgrade, bogus host redirects and spoofed rate-limit identity. Keep public HTTPS mandatory; do not disable TLS to solve local issues.
- Verify legitimate forwarded HTTPS, untrusted/spoofed headers, malicious Host/X-Forwarded-Host, redirect target safety, HSTS policy where appropriate, and stable origin/client-IP security with a local trusted reverse-proxy fixture. Actual Render termination still requires separately authorized validation.
  6.3 Production security audit
- Swagger/OpenAPI UI and JSON, developer exception pages, diagnostic/test endpoints, Admin bootstrap, seed endpoints, unsafe password reset paths and feature-specific debug bypasses must be disabled or appropriately authorized under exact production-mode configuration; no new public data exposure.
- Preserve existing JWT/Argon2id, role and token version checks; test missing, malformed, expired (where lifetime is enforced), wrong issuer/audience, revoked credentials, disabled users and unauthorized operations. Do not manufacture role drift or reimplement existing security.
- Rate-limit login/OTP/reset/expensive endpoints as already designed, document any deployment-related in-memory limits and multi-instance implications. Do not store tokens or user-specific responses in shared cache.
- Ensure consistent sanitized exception response, request/trace correlation and no stack trace/SQL/internal configuration leakage. Avoid logging authorization headers, request bodies containing secrets, real PII or provider payloads. Verify production logging configuration using synthetic input.
- Review security dependencies and open findings; do not run exploit tests against remote/public systems. Record unresolved release blockers.

7. Health endpoints and availability
   Implement or reuse minimal unauthenticated health endpoints with no business data, credentials, version details or exception traces. Preserve existing endpoint namespaces/contracts.

- /health/live: process-only liveness; no database or provider dependency; fast.
- /health/ready: readiness including bounded cheap PostgreSQL check (e.g. SELECT 1) only through verified local DB configuration during Phase 18; return 200 when ready and 503 when unavailable. Do not run migrations or heavy schema scans on every probe. Use timeout and cancellation. Optionally perform one-time schema expectation checks if already supported and safe.
- Select documented Render health path (normally /health/ready because DB is essential); account for Render periodic health evaluation and transient restart risk and document rationale. Return direct HTTP status without redirects/auth challenges. Use a compatibility alias /health only if existing consumers require it.
- Clearly separate readiness failure from liveness. Test healthy, database stopped/unreachable, recover after restart, startup invalid config, repeated bounded probes and no real provider traffic. Verify correct status codes/body and no sensitive data. Render dashboard probe itself remains untested until approval.
- Assess graceful shutdown, connection disposal, startup duration and resource limitations.

8. Linux PDF, thermal printing, reports and ephemeral storage
   Find actual invoice PDF/render library, versions, renderer strategy, fonts, embedded logos, native binaries, licensing and export implementation. Do not replace the renderer merely for convenience.

- Evaluate Linux support for existing library and architecture. Look for Windows-only APIs (System.Drawing.Common/GDI, COM, hardcoded Windows fonts), case-sensitive assets, local relative paths, file access, Skia/native assets, ICU/globalization, rendering libraries and libc dependencies. Install minimal verified native packages/fonts in image if needed. Respect licensing; only use approved redistributable fonts/assets. Do not assume any particular PDF package.
- Preserve A4 invoice and thermal receipt formatting, rupee symbol, currency/date formatting, GST/tax breakdown, quantity/price, totals, discount, logos and Unicode (including Tamil if supported/required). Use deterministic fake customer, bicycle, service, part and financial data. Do not change financial calculation logic to work around output issues.
- Validate PDF generation inside the final Linux runtime container (not only Windows/macOS host or SDK container). Verify HTTP status, content type/disposition, PDF signature/openability, page layout and extracted text/numeric values, font visibility and printable size. Compare against expected fixtures; visually inspect at least A4 and thermal if implemented. If formats are not implemented, report clearly rather than invent functionality.
- Verify Excel exports and representative ledger/purchase/sales/stock reports using synthetic data; check file opens, expected columns, totals and no leakage.
- Render instance filesystem is not assumed persistent. Use memory/streams or bounded temporary storage, cleanup, unique paths, no customer data in public directories. Detect dependence on durable local uploads/invoice files, log files, Data Protection keys or job state. Propose approved external/durable storage design if needed; do not provision resources. Document restart implications for cookies/keys and background jobs.
- Test concurrent representative document requests, memory use, cleanup, non-root writes and container restart; flag out-of-memory or missing runtime dependencies. If required PDF rendering is blocked, release readiness is NO-GO.

9. Isolated PostgreSQL and Docker rehearsal
   All tests must use synthetic data and a disposable PostgreSQL 16 instance, with no connection path to remote DBs or providers.
1. Create uniquely named isolated local DB/container/network (e.g. phase18-test with per-run suffix). Bind any published DB port to loopback only, choose unused port, no broad host exposure. Ideally use an internal Docker network with no outbound route for backend+DB after required image/package retrieval; use a dedicated test browser/host port as needed. Use only randomly generated test credentials and explicit test configuration. Never mount host secrets or Docker socket into app.
1. Before starting API, inspect effective configuration safely: process environment name, redacted database target, database name, port, DNS resolution for isolated container only, provider fake flags and no external endpoints. Assert allowlist and stop before startup if target cannot be proved local/disposable. Support container DNS in a tightly controlled test harness without undermining remote host guard.
1. Apply canonical baseline plus existing ordered local migrations from repository, including SchemaVersions/checksum tracking if used. No new migration unless demonstrably needed and approved; deployment preparation should normally require none. Verify fresh install and existing-version upgrade where prior local fixtures exist. Compare local schema counts, columns, keys/triggers/views/functions and expected version rows; don't equate historical reported production counts with proof of current production.
1. Seed only deterministic synthetic users, customers, bicycles, tickets, catalogue items, inventory/purchases/invoices/payments/expenses as needed. Ensure test role policy and DB isolation guards. Use fake contact addresses and non-real provider interfaces. No reuse of customer data.
1. Build final image, run backend with isolated config on test port, verify readiness, then run Angular against it. Example commands, replace placeholders with verified paths and local settings:docker build --file "<verified-Dockerfile-path>" --tag cycle-maintenance-api:phase18 "<verified-context>"
   docker run --rm --name cycle-api-phase18 --network "<isolated-network>" \
    --env-file "<gitignored-local-synthetic-config>" -p 127.0.0.1:10000:10000 \
    cycle-maintenance-api:phase18
   curl --fail http://127.0.0.1:10000/health/ready
   The env file must be confirmed synthetic before run; the command is never a production launch. Expose only needed loopback ports. Test with non-default PORT as well. Confirm output DLL, startup and shutdown, restart and data persistence in DB, bounded health check during DB downtime and recovery.
1. Use local proxy fixture to simulate public HTTPS headers without claiming actual Render validation. Test browser with runtime config and CORS. Use Playwright or existing E2E harness; sanitize screenshots/HAR. No real webhooks/notifications/payments.
1. Clean up only resources created and identified in this run, never other containers, networks, volumes or user DB. Preserve safe reports and sanitized logs, remove temporary credentials. No global Docker prune.
1. Regression verification and release rehearsal
   Run baseline and post-change verification from actual project roots. Use existing commands, CI conventions and test projects; capture exact commands, exits, totals and failures. No filtering/skipping failing tests to obtain green status.
   Area Mandatory evidence
   Backend restore/build Release build, no newly introduced warning/error; record pre-existing warnings
   Backend xUnit Full suite using isolated DB; pass/fail/skip counts, regression gaps and targeted new tests
   Frontend install/build Existing lockfile-compatible install, production Angular build, correct runtime config assets
   Frontend unit tests Full Vitest/Karma/actual suite; counts and failures
   Docker Image build, architecture, non-root, port 10000 and alternate PORT, published app start/stop/restart
   Config isolation Invalid/missing config rejected; Production-like flags accurate; remote DB rejected in local mode without network
   HTTP security CORS preflight, auth and role matrix, forwarded header spoofing, host validation, no debug leakage
   Health Liveness/readiness OK, readiness 503 during isolated DB outage, recovery, no redirects
   Functional API Document endpoints and verify success/failure status, DTOs, authorization, pagination as applicable
   Document/report exports Linux runtime PDF/receipt/Excel behavior and resource usage
   DB integrity Migration/fixture evidence, rollback on failed transactions, no negative stock, consistent ledger/tax totals
   Browser UAT Desktop and mobile, login/logout, authorized navigation, main workflows, deep-link reload, no new console errors
   Cache/security Runtime-config caching, user/role isolation, mutation refresh/invalidation and logout clearing
   Performance Cold start, warm health/API response, representative local workloads, RSS/CPU, concurrent PDF generation; clearly labeled local measurements
   Suggested commands (verify supported project scripts/frameworks):

- dotnet restore "<solution>", dotnet build "<solution>" -c Release --no-restore, dotnet test "<solution>" -c Release --no-build.
- npm ci if appropriate for actual lockfile, npm run build, existing non-interactive test command, existing Playwright commands. No arbitrary dependency upgrade.
- docker build, docker inspect, docker logs with redaction, docker stats --no-stream, HTTP probes and PDF export tests.
  Minimum business smoke and negative paths (existing implemented functionality)
  Use actual endpoints/views discovered from source; do not invent endpoint names to satisfy this list. Exercise roles and enforce previously approved permissions. For each flow, assert API response, UI behavior and relevant DB invariants.
- Admin and staff authentication; blocked anonymous/protected endpoints; role and token revocation; Manager/Technician restrictions.
- Dashboard aggregates/filters, customer and bicycle create/view/edit/soft deactivate, ticket intake/assignment/inspection/completion with permanent lock, service history, authorization and no reopen.
- Parts/services catalogue and lookup consistency; incoming purchase, optional supplier according to actual contract, GST-inclusive/exclusive pricing, received quantity, weighted cost, inventory transaction and visibility in ticket parts. No stock underflow, duplicate application or stale cache.
- Invoice creation by permitted roles, discount denial for Technician, correct GST/totals snapshots, duplicate prevention and invoice numbering under existing policy, permitted payment paths; accounting screens and reports for Admin only, balanced journal entries and no unintended mutations on failures. Test rollback of stock/accounting changes when a related operation fails.
- Customer portal OTP with fake providers only, session isolation, permitted customer records only, reminders/notification dedup, no SMS/WhatsApp/email sending. Do not introduce new OTP features.
- A4/thermal and other implemented exports; no unintended external communications.
- Direct frontend reload on deployed-style local SPA routes; API base URL loaded once according to current design; auth interceptor and CORS; error states when backend unavailable.
- Representative concurrent requests and safe idempotency checks where implemented. Record before/after local metrics, test machine/architecture, sample counts and limitations. Do not equate local metrics to Render latency or service plan capacity.
  Document each scenario as PASS, FAIL, BLOCKED or NOT APPLICABLE (with proof why). Never claim browser, runtime or database verification based on code inspection alone.

11. Render configuration deliverable (instructions only)
    Prepare an exact dashboard field matrix from verified repository structure. Render Docker Web Service builds from the approved Git branch or image; for this phase do not create or change anything in Render. Explain that a branch missing from a fork must be intentionally published to that fork by the owner before selection; do not sync/push it yourself.
    Dashboard field Proposed value / rule
    Service type Web Service
    Name Proposed: cycle-maintenance-api (availability unverified)
    Repository Owner-approved fork/repo; exact local verified origin sanitized; actual Render connection pending
    Branch Exact approved release branch; no automatic upstream sync
    Language/runtime Docker
    Region Assess proximity to eventual Neon region and user latency; actual availability/selection pending
    Root Directory Verified relative path; may be empty for repository-root build context
    Dockerfile Path Verified path relative to Render's selected root
    Docker Build Context Verified context relative to selected root; includes project references
    Docker Command Default image entrypoint; blank unless justified
    Build/start commands Not required separately for Docker
    Instance type Free for demonstration only if suitable; evaluate paid always-on plan for live workshop, no purchase
    Health Check Path Verified /health/ready or approved equivalent
    Auto-Deploy Off initially; no accidental deploy on branch push
    Env vars Exact verified redacted matrix; owner supplies secrets through dashboard later
    Persistent disk Not required unless verified durable file dependency; decision pending
    Public URL Placeholder https://<service-name>.onrender.com, not an issued URL
    Optional: provide a valid render.yaml example only if useful; keep it un-applied and named clearly as an example (e.g. render.yaml.example), no credentials, no auto-deploy, no DB provisioning, no destructive defaults. Validate syntax/field names against current documentation; do not enable Blueprint sync or apply it. Prefer manual dashboard runbook for first rollout.

Document exact UI steps: connect approved repository, select approved branch and Docker, set verified fields, enter secrets, set health check, review instance cost, and stop before service creation/deploy. Service creation may immediately initiate deployment, so it requires approval too.

Consider free-service idle spin-down/cold start, limited RAM/CPU, ephemeral files, Neon connection limits, background reminder timing, and concurrent invoice generation. Do not promise always-on behavior, uptime or price; verify currently available plans before approval. No external keep-alive workaround.

Official docs for confirmation (read current versions when executing):

- https://render.com/docs/docker
- https://render.com/docs/web-services
- https://render.com/docs/health-checks
- https://render.com/docs/environment-variables
- https://render.com/docs/monorepo-support
- https://render.com/docs/blueprint-spec
- https://render.com/docs/free
- https://learn.microsoft.com/en-us/aspnet/core/host-and-deploy/proxy-load-balancer?view=aspnetcore-10.0
- https://learn.microsoft.com/en-us/aspnet/core/host-and-deploy/health-checks?view=aspnetcore-10.0
- https://learn.microsoft.com/en-us/aspnet/core/fundamentals/configuration/?view=aspnetcore-10.0
- https://learn.microsoft.com/en-us/dotnet/core/docker/container-images
- https://www.npgsql.org/doc/security.html

12. Future rollout and rollback runbook — do not execute
    Write owner-executable steps and explicit prerequisites, with no actual production commands executed in Phase 18:
1. Review source diff, test results and unresolved blockers. Confirm exact release commit/branch, cloud account, repository access, security rules, trusted proxy design, service plan and approved frontend origins.
1. Obtain distinct approval for code commit/push. Until then keep all changes local. No use of force push or accidental auto deploy.
1. Obtain separate approval for production DB preflight and migration if needed. Confirm database identity in controlled access session, verified backup/restore and schema/version compatibility, permissions, maintenance window and recovery plan. No production migration is assumed necessary for Phase 18; if schema mismatch is discovered later, stop and handle separately.
1. Obtain approval for Render service creation/deployment and environment values. Use secret management; confirm correct DB endpoint and TLS, production profile, CORS and health before proceeding. Capture deployed immutable SHA/image and deployment logs with redaction.
1. Validate live HTTPS/proxy behavior, health, safe approved smoke and logs after separate authorization. Production read/write tests and real notifications require their own approval and synthetic/test-account design. Never silently seed or alter live business records. Verify DB compatibility before enabling business traffic.
1. Obtain approval for Angular publish and switch API base URL only after backend validation. Validate CORS, auth and runtime config cache, preserve rollback frontend artifact/config.
1. Define rollback trigger: startup/health failure, auth/CORS regressions, PDF/billing failure, DB/schema mismatch, leaking secrets, bad performance or data-integrity failure. Prefer previous verified compatible image/commit and frontend config, retain prior versions and disable auto deploy. If no previous Render release exists, describe safe initial-release recovery, not an invented rollback version.
1. Schema rollback is separate and may be destructive or incompatible. No automatic destructive rollback/data restore. Escalate and obtain approval based on verified backup, evidence and data-impact assessment. Include provider traffic disable/credential rotation escalation if required.
   For each future action list approving owner, exact scope, evidence required, stop condition and post-action check.
1. Mandatory outputs and master roadmap maintenance
   Use existing implementation-report conventions. At minimum create/update these deliverables in the established workspace (resolve real paths from repo first):

- Verified Dockerfile and .dockerignore; minimal code/config changes as required.
- Safe local/example config and, if useful, isolated Compose/test harness files with synthetic values only. Do not include production credentials, actual remote connection values or dumps.
- Deployment runbook covering exact Render fields, environment key matrix, start/build commands, local rehearsal and troubleshooting.
- Phase 18 implementation and verification report (suggest implementation-prompts/18-render-docker-deployment-and-production-readiness-report.md if consistent with project convention), including baseline/final Git state, exact touched files and rationale, build and test counts, scenario status matrix, image/security/PDF evidence, migration rehearsal, issues, live approval gates and recommended next actions.
- Targeted automated tests and reproducible commands for newly modified deployment/security paths. Where a test cannot run, record command attempted, missing prerequisite and what would unblock it; no fabricated logs.
  Master roadmap maintenance is mandatory even if work is incomplete:
- Read implementation-prompts/IMPLEMENTATION-ROADMAP.md and approved specification before work as specified in Section 3.
- Append a dated Phase 18 execution log to the existing roadmap, preserving baseline plan and all prior entries; do not rewrite earlier phase history. Use actual execution date/time in IST.
- Include scope, actual work performed (not planned work as completed), exact files, commands/validation, test counts, blockers and unresolved risks, decisions and approval boundaries, next action and owner.
- If local writes are prohibited by a later instruction, produce the proposed append-only entry instead and explain why it was not written. If file missing/conflicted, report it rather than create or overwrite an unverified master.
- Reopen the roadmap after editing, confirm prior content remains intact and new log matches evidence; report exact path and verification result. No commit/push/deploy for roadmap changes.

14. Acceptance criteria and mandatory stop
    Return these separate verdicts with explicit evidence and a reason for any NO-GO/BLOCKED/PENDING:
    Gate GO means
    Scoped Phase 18 implementation Required files and safe configuration implemented, no unrelated changes
    Local Docker runtime readiness Correct build, Linux runtime, non-root, ports, health and shutdown verified
    Isolated database/configuration DB isolation proven, migration rehearsal and safety guards pass
    Security readiness (local) Auth/RBAC, CORS, proxy test fixture, secret handling and production-mode protection pass
    Linux invoice/report compatibility Required implemented output formats validated in final container
    Full local regression readiness Current complete suites, business smoke/UAT and integrity checks pass; no material unresolved regressions
    Git release preparation Reviewed diff, correct branch/context, roadmap update and owner-ready instructions; no push/commit assumed
    Render production deployment NOT AUTHORIZED / PENDING throughout Phase 18; real service deployment and live checks not performed
    Neon production connectivity/migration NOT AUTHORIZED / NOT TESTED throughout Phase 18
    Frontend production rollout NOT AUTHORIZED / PENDING throughout Phase 18
    Only issue GO for local release preparation if all material local gates pass. Do not call the entire production system certified, deployed, or live based on local tests. Missing full regression, unverified isolation, failed security, invoice rendering failure, migration incompatibility, or unavailable Docker runtime is a blocker; not an automatic GO. Live proxy, DB connectivity, resource sizing and rollout remain separately gated even if local preparation passes.

Final response format:

1. Executive summary and exact verdicts.
2. Baseline and current branch/HEAD for backend/frontend (sanitized).
3. Change list with actual paths, rationale and configuration keys.
4. Docker build/run evidence and isolated database verification.
5. Full test summary (baseline and final counts), security/PDF/browser verification matrix, known pre-existing failures and local metric limitations.
6. Render dashboard field table and safe environment-variable checklist.
7. Roadmap update confirmation with exact path.
8. Blockers, risks, assumptions, and required owner decisions.
9. Explicit confirmation of no production DB access, no real provider messages, no commit/push and no cloud deployment or state change; disclose any violation immediately rather than hide it.
10. Recommended next step and exact approval(s) needed.
    MANDATORY STOP: Finish after local verification and documentation, even if everything is green. Present the report and wait for the user's explicit next instruction. Do not automatically execute the rollout runbook, publish a branch or initiate any production activity.
    End of Phase 18 prompt.
