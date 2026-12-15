# Phase 02 — Database Foundation (Analysis & Migration Planning)

## Project Context

Continue in the existing Antigravity workspace.

Backend:
`/Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/Cycle App/Cycle App`

Frontend:
`/Users/shyamsv/Desktop/cycle`

Database: Existing Neon PostgreSQL database.

Previous phases:

- Phase 00 — Schema Verification
- Phase 01 — Authentication & Security
- Phase 01.1 — Authentication Runtime Verification
- Phase 01.2 — Security Hardening

## Objective

Prepare a safe database foundation implementation plan for the Cycle Maintenance application.

This phase is strictly for inspection, analysis, and migration planning.

Do not execute migrations or modify the database.

## 1. Inspect the Actual Database

Connect using the existing configured development connection.

Inspect:

- All existing tables and columns.
- PostgreSQL data types.
- Primary keys and foreign keys.
- Unique constraints.
- Indexes.
- Default values.
- Nullable and non-nullable columns.
- Existing database functions and triggers.
- Existing table relationships.
- Existing row counts.

Previously identified tables included:

Users, UserTokens, Roles, UserRoles, Groups, UserGroups, Customers, Cycles, Tickets, Statuses, Priorities, DemoRequests, AuditHistory, ServiceCenters, ServiceCenterUsers, ServiceHistory.

Treat this as a reference list only. Verify the actual database.

Never expose credentials or sensitive user data in the report.

## 2. Inspect Existing Backend Database Usage

Review:

- Dapper SQL queries.
- Repository and service classes.
- FastEndpoints.
- DTOs and request/response models.
- Existing transaction handling.
- Existing ticket status workflows.
- Customer and bicycle relationships.
- Audit logging.
- Service history implementation.

Identify dependencies on existing tables and columns.

## 3. Apply Approved Business Requirements

Use these established decisions:

### Customers

- Support walk-in and appointment customers.
- Create, view, edit and deactivate.
- Never permanently delete customers.

### Bicycles

- Brand, Model and SerialNumber are mandatory.
- Other specifications are optional.
- Support customer ownership.
- Never permanently delete bicycles.

### Tickets

- One assigned technician per ticket.
- Use existing Employee database role for technicians.
- Store only the manually entered final service amount.
- Completed tickets must be permanently locked.
- No reopen functionality.
- Preserve ticket status history.

### Service History

- Create a permanent snapshot when a ticket is completed.
- Completion and service-history creation must be transactional.
- Prevent duplicate service-history records for the same completed ticket.

### Service Catalogue

- Database-backed catalogue.
- Admin-managed services and categories.
- No automatic service-charge calculations.

### Future Features

- Appointments and payments are future functionality.
- Prepare the database architecture where appropriate, but do not implement those features.

## 4. Database Foundation Plan

Inspect whether the current database requires:

1. Baseline schema documentation.
2. Customer and bicycle relationship improvements.
3. Ticket schema improvements.
4. Ticket status history.
5. Service history structure.
6. Service catalogue tables.
7. Soft-deactivation support.
8. Audit logging improvements.
9. Foreign-key and unique constraints.
10. Performance indexes.

For every proposed change, explain:

- Current schema.
- Proposed schema.
- Why the change is required.
- Existing data impact.
- Foreign-key impact.
- Backward compatibility.
- Migration order.
- Rollback strategy.

Do not propose duplicate tables or columns without first checking existing structures.

## 5. Migration Strategy

Recommend a safe migration approach suitable for the existing Neon PostgreSQL database.

Consider:

- Existing production-like data must be preserved.
- Migration scripts must be version-controlled.
- Migrations must be repeatable and traceable.
- Avoid destructive changes.
- Add constraints only after checking existing data.
- Include rollback or recovery guidance.
- Avoid automatic schema synchronization.

Do not execute any SQL that changes the database.

## 6. Security and Configuration

- Use existing .NET User Secrets for local database credentials.
- Do not print connection strings or credentials.
- Do not modify appsettings.json.
- Do not expose personal customer or user data.

## 7. Required Report

Save the report as:

`docs/audit-reports/02-database-foundation-analysis.md`

Include:

1. Actual database schema inventory.
2. Existing entity relationships.
3. Existing backend database dependencies.
4. Data integrity findings.
5. Approved requirements comparison.
6. Proposed database changes.
7. Migration sequence.
8. Data preservation risks.
9. Rollback strategy.
10. Recommended implementation phases.
11. Unverified items and blockers.

## Strict Restrictions

- No database modifications.
- No migrations.
- No table or column creation.
- No data insertion, updates or deletion.
- No source-code modifications.
- No credential changes.
- No deployment.
- No new workspace or duplicate project.

## Final Instruction

Complete the inspection and migration plan only.

Do not implement anything.

Wait for approval before proceeding to the database migration implementation phase.
