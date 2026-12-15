# Documentation Index — Cycle Maintenance

Senior-developer index of specifications, architecture, database baseline, audit reports, and deferred deployment plans.

## 1. Core Specifications & Roadmap
- **Master Roadmap:** [implementation-prompts/IMPLEMENTATION-ROADMAP.md](implementation-prompts/IMPLEMENTATION-ROADMAP.md)
- **Project Implementation Log:** [PROJECT-IMPLEMENTATION-LOG.md](PROJECT-IMPLEMENTATION-LOG.md)
- **Authoritative Specification (Reconstructed):** [implementation-specification/cycle-maintenance-reconstructed-spec.md](implementation-specification/cycle-maintenance-reconstructed-spec.md) *(supersedes the empty legacy `cycle-maintenance-final-spec.md`)*
- **API Compatibility Matrix:** [audit-reports/03.0-api-compatibility-and-implementation-matrix.md](audit-reports/03.0-api-compatibility-and-implementation-matrix.md)
- **Client Demo Guide:** [CLIENT-DEMO-GUIDE.md](CLIENT-DEMO-GUIDE.md)
- **Repository File Manifest:** [REPOSITORY-FILE-MANIFEST.md](REPOSITORY-FILE-MANIFEST.md)

## 2. Database Design & Canonical Migrations
- **Migration & Validation Guide:** [../Cycle App/Cycle App/Data/Migrations/README.md](../Cycle%20App/Cycle%20App/Data/Migrations/README.md)
- **Authoritative Baseline Schema:** `../dbcreation/Revision_6.3.1_Final_Schema.sql`
- **Database Foundation Analysis:** [audit-reports/02-database-foundation-analysis.md](audit-reports/02-database-foundation-analysis.md)
- **Phase 02.4E Acceptance:** [audit-reports/02.4E-post-migration-verification-and-acceptance-report.md](audit-reports/02.4E-post-migration-verification-and-acceptance-report.md)

## 3. Phase Implementation & Acceptance Reports (`audit-reports/`)
- **Phase 01 Security Hardening:** [01.2-security-hardening-report.md](audit-reports/01.2-security-hardening-report.md)
- **Phase 03.1–03.9 Backend Implementation:** [03.9-final-backend-acceptance-report.md](audit-reports/03.9-final-backend-acceptance-report.md)
- **Phase 04 Angular Integration:** [04-angular-frontend-integration-report.md](audit-reports/04-angular-frontend-integration-report.md)
- **Phase 05 & 05.6 E2E Acceptance Closure:** [05.6-acceptance-closure-report.md](audit-reports/05.6-acceptance-closure-report.md)
- **Phase 06A Readiness & 06B.1/06B.2 Deferred Deployment Gate:**
  - [06A-production-readiness-and-staging-preparation-report.md](audit-reports/06A-production-readiness-and-staging-preparation-report.md)
  - [06B.1-local-hardening-and-06B.2-gate-report.md](audit-reports/06B.1-local-hardening-and-06B.2-gate-report.md)
  - [06B.2-external-verification-and-gate-report.md](audit-reports/06B.2-external-verification-and-gate-report.md)

## 4. Deferred Deployment Templates & Checklists (`release/`)
- [release/06.2-database-rollout-and-recovery-plan.md](release/06.2-database-rollout-and-recovery-plan.md)
- [release/06.3-release-manifest-and-checklist.md](release/06.3-release-manifest-and-checklist.md)
- [release/06B.2-operator-production-prechecks.sql](release/06B.2-operator-production-prechecks.sql)
- [release/backend.env.production.template](release/backend.env.production.template)
- [release/frontend.config.production.template.json](release/frontend.config.production.template.json)
