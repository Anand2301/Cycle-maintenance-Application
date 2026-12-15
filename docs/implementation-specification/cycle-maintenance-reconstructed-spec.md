# Cycle Maintenance — Reconstructed Implementation Specification (Phase 03.4+)

> **Provenance Notice:** The original `docs/implementation-specification/cycle-maintenance-final-spec.md` is `0` bytes on disk with no prior version in Git history. This document is a **reconstructed specification** derived exclusively from:
> - `docs/audit-reports/03.0-api-compatibility-and-implementation-matrix.md`
> - `docs/audit-reports/03.0-backend-implementation-roadmap.md`
> - `docs/implementation-prompts/IMPLEMENTATION-ROADMAP.md`
> - Canonical Revision 6.3.1 + frozen delta (`20261214_01..03`) database schema, constraints, and triggers
> - Existing Angular contracts (`/Users/shyamsv/Desktop/cycle/src/app/{models/api.models.ts,services/ticket.service.ts}`)
> - Explicit user decisions approved in Phase 03.1–03.4.

---

## 1. Canonical Schema Constraints (Tickets, Assignments, Status History)

- **`Tickets`:** `Id` (`uuid`), `ServiceCenterId` (`uuid NOT NULL`, defaults to active `'MAIN'`), `CustomerId` (`uuid NOT NULL`), `CycleId` (`uuid NOT NULL`), `StatusId` (`uuid NOT NULL`), `PriorityId` (`uuid NOT NULL`), `AssigneeId` (`uuid NULL`), `ContactPhone` (`varchar(20) NOT NULL`, E.164 normalized), `ContactEmail` (`varchar(255) NULL`), `Description` (`text NULL`), `IsLocked` (`boolean NOT NULL DEFAULT false`), `FinalAmount` (`numeric NULL >= 0`), `CompletedAt`/`CompletedBy`/`Diagnosis`/`WorkPerformed`/`CompletionNotes`, `CancelledAt`/`CancelledByUserId`/`CancellationReason`, `CreatedBy` (`uuid NOT NULL`), `UpdatedBy`, `DeletedAt`.
- **Canonical Triggers:**
  - `trg_auto_log_ticket_status_history`: Automatically logs `TicketStatusHistory` on `INSERT` and on `StatusId` change using `app.current_user_id` (or `NEW.UpdatedBy`). Backend must **never** insert duplicate history rows.
  - `trg_enforce_admin_ticket_cancellation`: Requires `app.current_user_id` to be an active non-deleted `Admin`, requires non-blank `CancellationReason`, sets cancellation metadata, and blocks reopening or altering cancellation metadata.
  - `trg_enforce_ticket_completion_lock`: Blocks modifying/reopening `IsLocked = TRUE` or `Status = 'Completed'` tickets; blocks setting `Completed` without `IsLocked = TRUE`, `AssigneeId`, `FinalAmount`, `CompletedAt`, and `CompletedBy`.
  - `trg_sync_primary_assignee_to_assignment`: Validates `AssigneeId` and maintains single active `LeadMechanic` row in `TicketAssignments`, marking prior `LeadMechanic` rows `'Reassigned'`.
  - `trg_validate_ticket_cycle_ownership`: Enforces `Cycles.CustomerId = Tickets.CustomerId AND Cycles.DeletedAt IS NULL`.
  - `trg_prevent_ticket_hard_delete`: Blocks `DELETE FROM Tickets`.

---

## 2. Endpoint Authorization Matrix (Phases 03.3 Reconciliation + 03.4)

| Route | Method | Allowed Roles | Notes |
|---|---|---|---|
| `/api/customers/{id}` | `DELETE` | `Admin` only | Reconciled in Phase 03.4; `Employee`/`Technician` receive `403`. |
| `/api/cycles/{id}` | `DELETE` | `Admin` only | Reconciled in Phase 03.4; `Employee`/`Technician` receive `403`. |
| `/api/tickets` | `POST` | `Admin, Employee, Technician` | Non-Admin cannot assign another technician; self-assignment allowed if eligible. |
| `/api/tickets` | `GET` | `Admin, Employee, Technician` | Admin sees all non-deleted; `Employee`/`Technician` see only `AssigneeId = UserId`. |
| `/api/tickets/{TicketId}` | `GET` | `Admin, Employee, Technician` | Admin sees any non-deleted; `Employee`/`Technician` see only assigned (`403` otherwise). |
| `/api/tickets/assigned` | `GET` | `Admin, Employee, Technician` | Returns non-deleted tickets where `AssigneeId = UserId`. |
| `/api/tickets/{TicketId}` | `PUT` | `Admin, Employee, Technician` | Admin can reassign; `Employee`/`Technician` can update only assigned tickets and cannot reassign (`403`). |
| `/api/tickets/{id}/cancel` | `POST` | `Admin` only | Dedicated cancellation endpoint; non-Admin receives `403`. |

---

## 3. Ticket Status Transition Matrix

| From Status | Allowed `PUT /api/tickets/{TicketId}` Targets | Notes |
|---|---|---|
| `New` | `New`, `Assigned` | Transition to `Assigned` requires an eligible active `AssigneeId`. |
| `Assigned` | `Assigned`, `In Progress` | Same-status updates allowed without duplicate `TicketStatusHistory`. |
| `In Progress` | `In Progress`, `On Hold`, `Quality Check` | — |
| `On Hold` | `On Hold`, `In Progress` | — |
| `Quality Check` | `Quality Check`, `In Progress`, `Ready for Collection` | — |
| `Ready for Collection` | `Ready for Collection`, `Quality Check` | Corrective inspection loop. |
| `Completed`, `Delivered`, `Cancelled` | **None (`409 Conflict`)** | Terminal/locked states cannot be modified or reopened via `PUT`. |

- Transitions **to** `Completed`, `Delivered`, or `Cancelled` via generic `PUT /api/tickets/{TicketId}` are rejected (`409 Conflict`).
- `POST /api/tickets` defaults `StatusId` to `New` when omitted, allows `Assigned` only with an eligible assignee, and rejects all other initial statuses (`400 BadRequest`).
- `POST /api/tickets/{id}/cancel` transitions non-terminal, unlocked tickets (`New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`) to `Cancelled` with mandatory non-blank `CancellationReason` (max `1000` chars).

---

## 4. Global Transaction Lock Order

`CustomerProfiles` → `Cycles` → `Users` (sorted deterministically by `Guid` when multiple) → Admin Advisory Lock (`pg_advisory_xact_lock(7303201)`) → `Tickets` → `TicketAssignments` / `UserTokens`.

---

## 5. Deferred & Unresolved Requirements

- **Phase 03.5:** Atomic ticket completion (`POST /api/tickets/{id}/complete`), `IsLocked = TRUE`, `FinalAmount`, `ServiceHistory` snapshot creation.
- **Phase 03.6:** Read-only `ServiceHistory` APIs and `GetCycleServiceInfoEndpoint` snapshot migration.
- **Phase 03.8:** JWT invalidation after password reset/role restoration; activation resend/recovery workflow.
- **Phase 04 / 05:** Angular activation UI and E2E verification.
