# Launch 07 — Release Readiness Certificate & Launch 08 Handoff

**Date:** 27 December 2026 (IST)  
**Target Public Launch:** 01 January 2027 (IST) — *does not override release, security, UAT, or owner approval gates*  
**Production Access Executed:** **NONE** (strictly local isolated verification only)

---

## 1. Repository State (No Commits, Pushes, or Tags Executed)

| Repository | Branch @ HEAD | Scope Status |
|---|---|---|
| `Cycle-maintenance-Application` (`.NET 10` Backend + Docs) | `feature/phase-03-canonical-backend` @ `1108fac` | Dirty (uncommitted Phase 18/18.1 + Launch 03/06/07 changes preserved) |
| `cycle` (Angular 21 / PrimeNG 21 SCMS) | `resetpassword` @ `fc90d0c` | Dirty (uncommitted Launch 04/06/07 changes preserved) |
| `freewheel-development` (React / Vite Public Website) | `main` @ `61ef621` | Dirty (uncommitted Launch 02/05/06 changes preserved) |
| `bicycle-service` (Read-Only Reference) | Unchanged | Untouched |

**Proposed Release Commit/Tag Order (DO NOT execute until authorized):**
1. Backend migration + `.NET 10` API (`20261226_01_R631_ServiceBookingRequests.sql` + Launch 03/06/07 code).
2. Angular SCMS (`cycle`) pointing to deployed API URL.
3. React Public Website (`freewheel-development`) built with owner-supplied `VITE_API_BASE_URL` and `VITE_WORKSHOP_WHATSAPP_NUMBER`.

---

## 2. Database Migration & Rollback Plan (Documentation Only)

- **Pending Additive Migration (local verified; NOT applied to production):**
  - `Cycle App/Cycle App/Data/Migrations/20261226_01_R631_ServiceBookingRequests.sql`
  - **SHA-256:** `3fe32a8044de049afac2ce6de5b1d9c1b3d63482e144da6e1515e5c541b6947c`
  - **Tables Added:** `ServiceBookingDailyCounters`, `ServiceBookingRequests`, `ServiceBookingRequestStatusHistory` (`60|12|19` → `63|13|19`)
- **Pre-Migration Safety (Launch 08):** Verify exact Neon target, take fresh quiesced `pg_dump -Fc`, rehearse restore + forward migration + duplicate guard locally, confirm checksum tracking.
- **Rollback Strategy:**
  - **WARNING:** `20261226_01_R631_ServiceBookingRequests_Rollback.sql` drops all 3 booking tables and is **destructive to any production bookings created after launch**. Never run it against live data containing bookings.
  - Prefer **application rollback / forward-compatible schema** or authorized point-in-time recovery restore only under explicit owner approval.

---

## 3. Required Environment Keys (Redacted — Supply in Launch 08)

### `.NET 10` API (Render / Hosting)
- `ConnectionStrings__DefaultConnection` — production PostgreSQL 16 (SSL required)
- `Jwt__Secret`, `Jwt__Issuer`, `Jwt__Audience`, `Jwt__ExpirationMinutes`
- `Cors__AllowedOrigins__0` (Angular SCMS HTTPS origin), `Cors__AllowedOrigins__1` (React public HTTPS origin) — **no wildcards**
- `Frontend__BaseUrl` — Angular SCMS HTTPS URL
- `WhatsApp__Enabled=false`, `WhatsApp__Mode=Disabled` (keep Meta Cloud API disabled for Phase 1 launch)
- `PORT` — host-assigned listening port

### Angular SCMS (`public/config.json` runtime)
- `AuthUrl` / `ApiUrl` — deployed HTTPS `.NET 10` API origin

### React Public Website (Vite build-time)
- `VITE_API_BASE_URL` — deployed HTTPS `.NET 10` API origin (no trailing slash)
- `VITE_WORKSHOP_WHATSAPP_NUMBER` — **owner-supplied approved business WhatsApp digits** (country code + number, e.g., `91XXXXXXXXXX`)

---

## 4. SignalR Hosting & Topology Notes

- Hub route: `/hubs/workshop-notifications` (WebSockets/SSE/LongPolling).
- Requires HTTPS/WSS support and WebSocket pass-through on the hosting reverse proxy.
- **Single-instance assumption:** SignalR groups (`center:{id}:mgmt` / `center:{id}:staff`) are held in process memory. Scaling beyond 1 API instance requires a separately approved backplane (e.g., Redis / Azure SignalR) or sticky sessions.
- **Live-only:** Offline/reloading staff do not receive replayed alerts; the SCMS **Service Bookings** queue (`GET /api/service-bookings` + `/summary`) is the authoritative record.

---

## 5. Known Limitations & Pending Owner Items

1. **Photography (`D09`):** 20 service slots prepared with safe blueprint fallbacks; **real approved client photos pending**.
2. **Client UAT Sign-Off:** Checklist ready (`launch-07-client-uat-checklist.md`); **awaiting actual client execution & signature**.
3. **Production WhatsApp Business Number:** `VITE_WORKSHOP_WHATSAPP_NUMBER` must be supplied by the owner for Launch 08.
4. **Live-Only Notifications (`D07`):** No persistent notification history, outbox, or offline replay; single-instance in-memory groups.
5. **WhatsApp Handoff:** Browser popup blockers may require clicking the `Open WhatsApp` fallback button; customer must press **Send**; signed-in WhatsApp account may differ from form mobile.
6. **In-Memory Idempotency Retry:** Retry state does not survive a full browser refresh (intentional to avoid storing guest PII in browser storage).
7. **Manager Role Boundaries:** Existing Admin-only linked pages (`/customers/:id`, `/bicycles/:id`, `/services/:id/edit`) remain Admin-only; Manager sees booking detail safely without those deep links.
8. **No Staff Appointments Endpoint:** Optional appointment linking accepts an existing valid UUID only.
9. **Production Database State:** **UNKNOWN** in Launch 07 (zero Neon/production access performed).

---

## 6. Release Readiness Gate Verdicts

| Gate | Verdict | Notes |
|---|---|---|
| Effective-status summary & filtering (`D17`) | **GO** | `GET /api/service-bookings/summary` + `effectiveStatus` verified (`52+16+10+4+6=88`, `2` initial GETs, legacy `status` preserved) |
| Backend migration / edge / regression | **GO** | `173/173` xUnit ×2, `9999`/day overflow + next-day rollover, HTTP `429` (`10`×`201`, `11th`=`429`) |
| Real 4-tier booking & PG16 restart persistence | **GO** | Summary & bookings survived PG16 stop/start (`88` intact; `/health/ready` recovered) |
| SignalR security, active auth & lifecycle | **GO** *(Launch 07.1)* | Dispatch-time batched DB revalidation (`WorkshopConnectionRegistry`), `CloseOnAuthenticationExpiration`, live 7-client WebSocket revocation proof (`deact`/`revoke`/`demote`/`center` = `0`) |
| WhatsApp / call manual handoff | **GO (link only)** | Real send/call **NOT AUTHORIZED / NOT TESTED** |
| Visual / accessibility & fallback design | **GO (fallbacks)** | `0px` mobile overflow; actual client photos **PENDING CLIENT ASSETS (`D09`)** |
| Client UAT | **PENDING CLIENT SIGN-OFF** | `launch-07-client-uat-checklist.md` ready |
| Production deployment | **NO-GO / NOT AUTHORIZED** | Requires separate explicit Launch 08 approval |
