# Launch 07.1 — Active SignalR Security Closure & Final Regression Report

**Date:** 27 December 2026 (IST)  
**Target:** `.NET 10` Backend (`feature/phase-03-canonical-backend` @ `1108fac`)  
**Status:** **Security gap CLOSED locally — STOPPED before Launch 08**

---

## 1. Root Cause & Minimal Architecture Decision

**Gap found in Launch 07:** `WorkshopNotificationsHub` validated JWT, active status, `TokenVersion`, role, and service-center membership at connect time (`OnConnectedAsync`), but `SignalRServiceBookingLiveNotifier` dispatched blindly to static SignalR groups (`center:{id}:mgmt` / `center:{id}:staff`). Already-connected clients retained group delivery after mid-connection deactivation, `TokenVersion` revocation, expiry, role change, or center removal.

**Selected Fix (zero DB migrations, zero polling, zero new auth policy):**
1. **`WorkshopConnectionRegistry`** (thread-safe in-process `ConcurrentDictionary`) stores minimal non-sensitive metadata per active connection: `ConnectionId`, `UserId`, `TokenVersion`, `ExpiresAtUtc`, `JwtRoles` (zero raw tokens, zero PII). Cleaned up unconditionally on `OnDisconnectedAsync` and pruned lazily when invalid/expired.
2. **Batched canonical DB revalidation at dispatch time** in `SignalRServiceBookingLiveNotifier`:
   - If registry empty → `0` DB queries.
   - Prunes expired connections (`ExpiresAtUtc <= nowUtc`, `ClockSkew = Zero`).
   - Executes **one batched multi-result-set query** across all distinct candidate `UserId`s checking `ServiceCenters.IsActive`, `Users.IsActive`/`DeletedAt`/`TokenVersion`, active `UserRoles`/`Roles`, and `UserServiceCenters`.
   - Independently validates every connection (handles multi-tab old vs current `TokenVersion`), requires exact `SetEquals(dbRoles, jwtRoles)` (blocks both demotion and stale elevation), enforces current DB center membership, and dispatches strictly via `Clients.Clients(connectionIds)` (never `Clients.All`, `Clients.User`, or static groups).
   - **Fail closed:** any DB/revalidation error skips dispatch cleanly with sanitized warning; committed `201` booking is never rolled back.
3. **`CloseOnAuthenticationExpiration = true`** added on `MapHub("/hubs/workshop-notifications")`.

**Residual Race Boundary:** Revocations/changes committed before the dispatch-time batched DB query execute are strictly enforced (zero unauthorized payload sent). An event already serialized/sent before a concurrent revocation commits cannot be recalled. Registry remains single-instance process-local (multi-instance hosting still requires a separately approved backplane/sticky-session plan).

---

## 2. Live 7-Client WebSocket Proof (`@microsoft/signalr` → `.NET 10` → PG16)

- **Booking #1 (`FWF-20261227-0001`, BEFORE revocation):** `admin=1`, `deact=1`, `revoke=1`, `demote=1`, `center=1`, `tech=1` (**no `bookingReference`/`bookingId`**), `other=0`.
- **PostgreSQL mutations committed while all 7 WebSocket connections stayed open:** `deact` deactivated, `revoke` `TokenVersion=2`, `demote` `Manager → Technician`, `center` removed from `MAIN`.
- **Booking #2 (`FWF-20261227-0002`, AFTER revocation, SAME open connections):**
  - `admin=1` (positive control received `FWF-20261227-0002`)
  - `tech=1` (generic payload only)
  - **`deact=0`, `revoke=0`, `demote=0`, `center=0`, `other=0`**
- **Idempotent replay (`200`):** `afterReplayAdminCount=1` (zero duplicate event).
- **Revoked reconnect:** `revokedReconnectDenied=true`.

---

## 3. Regression & Build Evidence

- **`.NET 10` Release Build:** **`0 Warning(s), 0 Error(s)`** (`2.11s`).
- **Full `.NET 10` xUnit Suite (`127.0.0.1:5451`, `63|13|19`):**
  - Run 1: **`174 / 174 PASS`** (`RUN1_EXIT=0`)
  - Run 2 (repeat on same DB): **`174 / 174 PASS`** (`RUN2_EXIT=0`)
  - Includes `Launch071ActiveSignalRSecurityTests` (deactivation, `TokenVersion`, expiry, demotion, stale elevation, center removal, multi-tab old vs fresh token, registry pruning, fail-closed DB error).
- **Angular SCMS Vitest & React Build:** Re-verified unchanged after Launch 07 (`25/25` files, `127/127` tests; React `npm run build` PASS).
- **Note:** Zero changes to React, Angular SCMS, DB schema/migrations, `ServiceBookingEndpoints.cs`, or `D01`–`D20`.

---

## 4. Gate Verdicts

| Gate | Verdict |
|---|---|
| Active account deactivation & `TokenVersion` revocation | **GO** |
| JWT expiry (dispatch-time + `CloseOnAuthenticationExpiration`) | **GO** |
| Role demotion/elevation & center removal | **GO** |
| Multi-tab isolation, reconnect & cleanup | **GO** |
| Post-commit ordering, idempotency & fail-closed DB error | **GO** |
| Full `.NET` xUnit regression (`174/174` ×2) | **GO** |
| Photography (`D09`) | **PENDING CLIENT ASSETS** |
| Client UAT | **PENDING CLIENT SIGN-OFF** |
| WhatsApp / phone manual handoff | **GO (link only; real send/call NOT AUTHORIZED)** |
| Production deployment | **NO-GO / NOT AUTHORIZED** |
