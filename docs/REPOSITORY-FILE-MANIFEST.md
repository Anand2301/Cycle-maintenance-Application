# Repository File Classification Manifest (Phase 07)

Generated for technical handover across both Cycle Maintenance repositories.

---

## 1. Backend Repository (`/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application`, branch `feature/phase-03-canonical-backend`)

### COMMIT (Source, Canonical DB, Migrations, Docs & Secret-Free Templates)
- `.gitignore` — updated to allow `docs/`, `dbcreation/`, `api-error-response-analysis.md` while ignoring `.DS_Store`, `*.log`, `docs/audit-reports/logs/`, local secrets, and DB dumps.
- `README.md` — root technical onboarding and clean-clone setup guide.
- `Accelerated-Implementation-Protocol.md`, `api-error-response-analysis.md`
- `Cycle App/Cycle App/**` — `.NET 10` API source, including `Data/Migrations/20261214_01..04`, `Data/Migrations/Rollback/*`, `Data/Migrations/README.md`, `Data/Migrations/run-r631-neon-dryrun.sh`, `Data/Migrations/apply-r631-04-local-tokenversion.sh`, `Data/Validation/R631_*`, `Data/Validation/verify-r631-neon-readonly.sh`.
- `Cycle App/Cycle App.Tests/**` — `90` automated integration tests.
- `dbcreation/Revision_6.3.1_Final_Schema.sql` (authoritative canonical schema, SHA-256 `e1192d5769d2ddb4e0cf50d6617f3e2d33556d6c062e51929cec30f62da23892`) and `dbcreation/Revision_6.3.1_Changelog.md` / `Revision_6.3.1_Backend_Compatibility_Report.md` / `Revision_6.3.1_Test_Report.md`.
- `docs/README.md`, `docs/CLIENT-DEMO-GUIDE.md`, `docs/REPOSITORY-FILE-MANIFEST.md`, `docs/PROJECT-IMPLEMENTATION-LOG.md`, `docs/implementation.md`, `docs/implementation-specification/*`, `docs/implementation-prompts/*`, `docs/audit-reports/*.md`, `docs/release/*`.

### IGNORE (Excluded via `.gitignore` — Never Commit)
- `Cycle App/Cycle App/Data/.DS_Store`, `Cycle App/Cycle App/Data/Migrations/.DS_Store`
- `docs/audit-reports/logs/*.log` (raw terminal execution logs)
- `bin/`, `obj/`, `TestResults/`, `secrets.json`, `*connection*.txt`, `e2e_accounts*.json`, `*.bak`, `*.dump`

### ARCHIVE (Historical / Duplicate `dbcreation/` Material — Keep Untracked or Archive Outside Active Schema Path)
- `dbcreation/cycle_maintenance_revision_6_3_1.sql` (byte-identical duplicate of `Revision_6.3.1_Final_Schema.sql`, SHA-256 `e1192d5769d2ddb4e0cf50d6617f3e2d33556d6c062e51929cec30f62da23892`)
- `dbcreation/DATABASE_SCHEMA_PROPOSAL*.sql`, `cycle_maintenance_final_schema.sql`, `new.sql`, `REVISION_5/6/6_1/6_2/6_3*`, `eqeqrq.md`, `final.md`, `final1.md`, `ftftf.md`, `ghj.md`, `qwer.md`, `qwerfvbhj.txt`, `r1r1.md`, `revision_6_3.md`, `*.py`, `*.log`, `*.txt` (historical schema evolution drafts and scratch notes)
- `Cycle App/Cycle App/Data/Migrations/000_*.sql` through `008_*.sql` & `20261129_*.sql` (already tracked historical legacy scripts; documented as DO NOT EXECUTE)

### REVIEW REQUIRED (Operator Decision Before Staging)
- 7 `.cs` files with UTF-8 BOM removal only (`CreateCustomerRequest.cs`, `CreateCustomerResponse.cs`, `CreateCustomerValidator.cs`, `CreateCycleRequest.cs`, `CreateCycleResponse.cs`, `CreateCycleValidator.cs`, `GetCycleServiceInfoResponse.cs`) — preserved untouched.

---

## 2. Frontend Repository (`/Users/shyamsv/Desktop/cycle`, branch `resetpassword`)

### COMMIT
- `.gitignore` — updated to ignore `Library/`, `*.log`, `*.local.json`, `.env*`.
- All committed source & tests up to `95158d8`.

### IGNORE
- `Library/Application Support/Microsoft/DeveloperTools/deviceid` (local IDE artifact)
- `dist/`, `node_modules/`, `.angular/cache/`, `.DS_Store`

### REVIEW REQUIRED (Preserved Uncommitted Working Tree)
- `public/config.json` — currently modified locally to `http://localhost:5277` for local demo (committed version is `https://c-api-7x7e.onrender.com/`). Keep uncommitted for local demo; restore production URL when building for Netlify.
- `src/app/pages/bicycles/bicycle-detail.component.ts` — uncommitted signal refactor; verify/review before committing.
- `ROUTES-PAGES-API-AUDIT.md` — untracked audit note; operator can choose to commit or archive.
