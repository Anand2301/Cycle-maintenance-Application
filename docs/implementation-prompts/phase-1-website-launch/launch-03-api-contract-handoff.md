# Launch 03 — Service Bookings API Contract & Handoff (Launch 04 / 05)

**Date:** 26 December 2026 (IST)  
**Migration:** `Cycle App/Cycle App/Data/Migrations/20261226_01_R631_ServiceBookingRequests.sql`  
**SHA-256:** `3fe32a8044de049afac2ce6de5b1d9c1b3d63482e144da6e1515e5c541b6947c`  
**Companion Rollback (DISPOSABLE LOCAL ONLY):** `20261226_01_R631_ServiceBookingRequests_Rollback.sql`  
**Schema Delta:** `60|12|19` → `63|13|19` (additive only: `ServiceBookingDailyCounters`, `ServiceBookingRequests`, `ServiceBookingRequestStatusHistory`). Zero changes to `Appointments`, `DemoRequests`, `NotificationLogs`, or accounting/inventory tables.

---

## 1. Endpoints

| Method | Route | Auth / Rate Limit | Purpose |
|---|---|---|---|
| `POST` | `/api/service-bookings` | Anonymous, `InquiryPolicy` (`10/15m` per IP), **requires `Idempotency-Key` header** (`8..100` chars `[A-Za-z0-9._:-]+`) | Create guest website booking (`201 Created` or `200 OK` on identical replay; `409` on conflicting payload reuse) |
| `GET` | `/api/service-bookings` | `Admin`, `Manager` (center-scoped for Manager) | Paged staff queue (`page`, `pageSize<=100`, `status`, `serviceCenterId`, `fromDate`, `toDate`, `search`) |
| `GET` | `/api/service-bookings/{id}` | `Admin`, `Manager` (`404` on cross-center) | Full persisted request, effective status, linked IDs, chronological immutable `history` |
| `PATCH` | `/api/service-bookings/{id}/status` | `Admin`, `Manager` (`expectedRowVersion` required) | Manual `Confirmed` (optional `confirmedDate`/`confirmedTime`) or `Cancelled` (mandatory nonblank `reason <= 500`) |
| `POST` | `/api/service-bookings/{id}/link` | `Admin`, `Manager` (`expectedRowVersion` required) | Explicitly link verified existing `customerId`, `cycleId`, `appointmentId`, `ticketId` (idempotent; rejects conflicting replacement or ownership mismatch) |

> **D07 Deferred:** NO notification table, polling endpoint, SignalR hub, unread/read API, or automated outbound WhatsApp/SMS/email exists in Launch 03. Resolve `D07` with the client before Launch 06.

---

## 2. Public Request & Safe Receipt (Synthetic Examples)

```http
POST /api/service-bookings
Idempotency-Key: 9b7c2d6e-f1a2-4c3b-8e9f-001122334455
Content-Type: application/json
```
```json
{
  "name": "Synthetic Test Rider",
  "phoneNumber": "9876543210",
  "bicycleType": "Mountain Bike (MTB)",
  "servicePackageCode": "srv-04",
  "preferredDate": "2027-01-03",
  "preferredTime": "10:30",
  "email": null,
  "address": null,
  "bicycleModel": null,
  "issueNotes": "Rear brake feels soft"
}
```
**Receipt (`201 Created` / `200 OK` replay):**
```json
{
  "bookingReference": "FWF-20270101-0001",
  "status": "Pending",
  "message": "Your service request has been received. Our workshop will contact you to confirm."
}
```
- **Required fields:** `name`, `phoneNumber`, `bicycleType`, `servicePackageCode`, `preferredDate` (`YYYY-MM-DD`), `preferredTime` (`HH:mm` or `HH:mm:ss`, strictly in future `Asia/Kolkata` per `D11`).
- **Optional fields:** `email`, `address`, `bicycleModel`, `issueNotes` (`D03`, `D04`).
- **Server-derived only:** `bookingReference` (`FWF-YYYYMMDD-XXXX` using `Asia/Kolkata` creation date per `D15` convention), `serviceCenterId` (active `MAIN`), `servicePackageName` snapshot (`D05`), `source = 'Website'`, `status = 'Pending'`, timestamps.
- **No PII, staff IDs, or WhatsApp URLs** are returned in the public receipt.

---

## 3. Canonical `bicycleType` & 17 `servicePackageCode` Values

- **Bicycle Types (7):** `Road Bike`, `Mountain Bike (MTB)`, `Gravel / Adventure`, `Hybrid / Commuter`, `E-Bike / Electric`, `Triathlon / TT`, `BMX / Kids Bike`.
- **Service Packages (17):** `srv-01`..`srv-17` verbatim from `freewheel-frontend-demo/src/data/bookingPackages.js` and `ServiceBookingCatalog.cs`.

---

## 4. Handoff Notes

- **Launch 04 (Angular SCMS):** Reuse existing `/appointments` route (currently commented out in `cycle/src/app/app.routes.ts`); replace `CycleDataService` mock list with `GET/PATCH/POST /api/service-bookings`. Display `effectiveStatus` (`In Progress`/`Completed` derived from linked ticket). Pass `expectedRowVersion` on mutations. Require nonblank cancellation reason (`D12`). Use existing customer/bicycle/ticket CRUD then explicit `/link` (`D13`, `D14`). Add manual customer-directed WhatsApp button only in Launch 06.
- **Launch 05 (React):** Enable `Appointment.jsx` submit against `POST /api/service-bookings` with a stable per-submission `Idempotency-Key` (reused on retry, regenerated for new booking), exact `preferredTime` input, optional fields, accurate pending receipt showing `bookingReference`, and local CORS origin configured on `.NET` (`Cors__AllowedOrigins__0=http://localhost:5173`). Carry forward Launch 02 pre-existing `/services` horizontal overflow (`2px` desktop/tablet, `13px` mobile) and pending client photos (`D09`).
- **Pending Owner Items:** `D07` (staff notification mechanism), confirm `D15` creation-date prefix convention, supply real approved photos (`D09`), and separate production rollout approvals.
