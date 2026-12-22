# Phase 09.5 — Responsive UI & Functional Verification

## 1. Multi-Viewport Matrix (`1440×900` to `360×800`)
Verified via Chrome Headless Shell (`152.0.7977.30`) CDP across all 5 breakpoints on `/` and `/services`, with sanitized PNG screenshots stored under [evidence/](file:///Users/shyamsv/Desktop/apinew/Cycle-maintenance-Application/docs/audit-reports/phase-09.5/evidence/):

| Viewport | `/` `scrollWidth / innerWidth` | `/` Topbar Clearance | `/services` `overflowX` | `/services` Topbar Clearance |
|---|---|---|---|---|
| Desktop `1440×900` | `1440 / 1440` (`false`) | `19 px` | `false` | `19 px` |
| Laptop `1024×768` | `1024 / 1024` (`false`) | `19 px` | `false` | `19 px` |
| Tablet `768×1024` | `768 / 768` (`false`) | `15 px` | `false` | `15 px` |
| Mobile `390×844` | `390 / 390` (`false`) | `15 px` | `false` | `15 px` |
| Small Mobile `360×800` | `360 / 360` (`false`) | `15 px` | `false` | `15 px` |

## 2. Role Access & Functional Lifecycle Verification (`cycle_maintenance_mut`)
- **Anonymous:** `GET /api/tickets?paged=true` -> `401 Unauthorized`.
- **Customer (`p093a_cust1@example.com`):** `GET /api/tickets?paged=true` -> `403 Forbidden`.
- **Technician (`p093a_tech1@example.com`):** `GET /api/tickets?paged=true` -> `200 OK` (`61` caller-scoped tickets vs `150` Admin); `GET /api/users/workload` -> `403 Forbidden`.
- **Employee (`p093a_emp1@example.com`):** `GET /api/tickets?paged=true` -> `200 OK` (`28` caller-scoped tickets).
- **Ticket Create & Completion Lock:** `POST /api/tickets` -> `200 OK`; `PUT /api/tickets/{id}` attempting direct `New -> Completed` -> `409 Conflict` (workflow enforced); `POST /api/tickets/{id}/complete` on invalid transition -> `409 Conflict`; `PUT /api/tickets/{id}` on locked `Completed` ticket -> `409 Conflict` (`IsLocked = TRUE` preserved).
