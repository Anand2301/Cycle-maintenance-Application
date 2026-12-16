# Phase 09.2 — Dashboard & Page-Wise Design Specification

*(All wireframe numbers are **fictional sample values**.)*

## 1. Public, Auth, Redirect & Template Pages (No KPI Changes)
- `/admin/login`, `/auth/login` (`AdminLoginComponent`), `/forgot-password` (`ForgotPasswordComponent`), `/resetpassword`, `/resetpassword/:token` (`ResetPasswordComponent`), `/activate`, `/activate/:token` (`ActivateAccountComponent`), `/auth/access`, `/auth/error`, `/notfound`, `/pages/notfound`, `**` (`NotFoundComponent`): Preserve existing UI and `0` initial GETs.
- `/service-jobs`: Redirects to `/services`.
- `/documentation`, `/crud`, `/pages/crud`, `/empty`, `/pages/empty`: Admin template demo pages; no KPI changes.
- Commented `appointments`, `appointments/new`, `settings` & unrouted `Inventory`/`Payments`/`Reports`: **Out of scope**.

## 2. Workshop Operations Dashboard (`/`, `/admin`, `/dashboard` — Admin)
- **Request Budget:** **`2–3` initial GETs** (`GET /api/dashboard/summary`, `GET /api/dashboard/tickets`, optional `activity` in summary or separate endpoint).
- **Desktop Wireframe:**
```text
+-------------------------------------------------------------------------------+
| Workshop Operations Dashboard      [Last 7 Days v] [Refresh] [+ Add Service]  |
+-------------------+-------------------+-------------------+-------------------+
| Total Tickets     | Open Queue        | Completed         | Fleet & Clients   |
| 148 (Lifetime)    | 23 (Non-Terminal) | 118 (Lifetime)    | 64 Cust / 92 Cyc  |
+-------------------+-------------------+-------------------+-------------------+
| Service Activity (Selected Period: IST)   | Current Intake Queue (New/Asg)    |
| [Chart: Created vs Completed by Day]      | #TKT-1042 Trek Marlin (New)       |
|                                           | #TKT-1041 Giant Escape (Assigned) |
+-------------------------------------------+-----------------------------------+
| Recent Service Tickets (Top 10 via GET /api/dashboard/tickets)                |
| #ID | Customer | Bicycle | Technician | Priority | Status | Action            |
+-------------------------------------------------------------------------------+
```
- **Mobile (`<768px`):** 2×2 KPI grid → stacked Activity Chart → Intake Queue → stacked card-table for Recent Tickets.
- **States:** Loading skeletons on cards/chart/table; empty states with `+ Add Service` CTA; error banner with `Retry` preserving last known summary on transient refresh error.

## 3. Services Management (`/services` — Auth)
- **Request Budget:** **`1` GET** (`GET /api/tickets?page=1&pageSize=20`) + cold cached lookups (`statuses`, `priorities`, `misc/users`).
- **UI:** Faceted server status pills (`All`, `New`, `Assigned`, `In Progress`, `On Hold`, `Quality Check`, `Ready for Collection`, `Delivered`, `Completed`, `Cancelled`) + Priority/Technician/Search filters + server-paginated table (`20/page`). Preserve Quick-Edit, Assign, Complete, and Cancel modals.

## 4. Service Form (`/services/new`, `/services/create`, `/services/:id/edit`, `/services/edit/:id` — Auth)
- **No KPI cards.** Cold lookup budget: **`0–4` GETs** (`statuses`, `priorities`, `misc/users`, bounded customer search) + `GET /api/misc/customers/{id}/cycles` on customer select + `GET /api/tickets/{id}` on edit.

## 5. Customers (`/customers` & `/customers/:id`)
- `/customers` (**Auth**, **`1` GET**): `GET /api/customers?page=1&pageSize=20`, header `TotalCount`, `All / Active / Inactive` filter, search, paged table (`20/page`).
- `/customers/:id` (**Admin**, **`2–3` initial GETs**): `GET /api/customers/{id}`, `GET /api/misc/customers/{id}/cycles`, `GET /api/tickets?customerId={id}&page=1&pageSize=20` + lazy `GET /api/customers/{id}/service-history?page=1&pageSize=20` tab.

## 6. Bicycles (`/bicycles` & `/bicycles/:id`)
- `/bicycles` (**Auth**, **`1` initial GET**): `GET /api/cycles?page=1&pageSize=20`, header `TotalCount`, `All / Active / Inactive` filter, search, QR modal, lazy customer lookup on Add/Edit modal open.
- `/bicycles/:id` (**Admin**, **`2` initial GETs**): `GET /api/cycles/{id}/service-info`, `GET /api/tickets?cycleId={id}&page=1&pageSize=20` + lazy `GET /api/cycles/{id}/service-history?page=1&pageSize=20` tab.

## 7. Technicians (`/technicians` & `/technicians/:id` — Admin)
- `/technicians` (**Admin**, **`2–4` GETs**): 4 lifecycle cards (`Total Non-Deleted`, `Active Staff`, `Pending Activation`, `Inactive`), `All / Active / Inactive / Pending Activation` filter, `GET /api/users` + `GET /api/users/workload` (per-user `activeJobs`/`completedJobs`), cached `roles`/`groups`.
- `/technicians/:id` (**Admin**, **`1–2` GETs**): Staff profile (`userService.users()` or `GET /api/users`) + `GET /api/tickets?assigneeId={id}&page=1&pageSize=20` (never `/api/tickets/assigned` which is caller-only).

## 8. Service History (`/service-history` — Auth)
- **`1` GET:** Existing `GET /api/service-history?page=1&pageSize=20` (align default `pageSize` to `20`).
