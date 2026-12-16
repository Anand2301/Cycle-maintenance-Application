# Phase 09.1 — Frontend Page & Route Inventory

**Repository:** `/Users/shyamsv/Desktop/cycle` (`resetpassword`, HEAD `186ef06`)  
**Source of Truth:** [`src/app/app.routes.ts`](file:///Users/shyamsv/Desktop/cycle/src/app/app.routes.ts#L24-L125)

## 1. Summary Counts
- **Registered Route Entries in `app.routes.ts`:** `32` (`1` layout shell `''`, `30` leaf/alias/redirect routes, `1` wildcard `**`).
- **Unique Routed Page Components:** `19` (excluding aliases and `service-jobs` redirect).
  - **Public Pages:** `7` (`AdminLoginComponent`, `ForgotPasswordComponent`, `ResetPasswordComponent`, `ActivateAccountComponent`, `Access`, `Error`, `NotFoundComponent`).
  - **Authenticated Pages (`authGuard`):** `5` (`ServicesListComponent`, `ServiceFormComponent`, `ServiceHistoryListComponent`, `CustomersListComponent`, `BicyclesListComponent`).
  - **Admin-Only Pages (`authGuard` + `adminGuard`):** `7` (`ServiceDashboardComponent`, `CustomerDetailComponent`, `BicycleDetailComponent`, `TechniciansListComponent`, `TechnicianDetailComponent`, `Documentation`, `Crud`, `Empty` — `8` components including `Empty`; `Documentation`/`Crud`/`Empty` are template demo pages).
- **Commented-Out / Unmounted Routes:** `appointments`, `appointments/new`, `settings` in `app.routes.ts` (lines 78–79, 102); unmounted `auth.routes.ts`, `pages.routes.ts`, `uikit.routes.ts`; absent modules (`Inventory`, `Payments`, `Reports`) exist only as unrouted files.

## 2. Complete Route & Page Matrix

| # | Route(s) | Component | Access / Guard | Purpose & Widgets | Data Sources | Loading Triggers |
|---|---|---|---|---|---|---|
| 1 | `/admin/login`, `/auth/login` | `AdminLoginComponent` | Public | Staff/Admin sign-in form | `POST /api/auth/login` | Form submit |
| 2 | `/forgot-password` | `ForgotPasswordComponent` | Public | Password reset request | `POST /api/auth/forgot-password` | Form submit |
| 3 | `/resetpassword`, `/resetpassword/:token` | `ResetPasswordComponent` | Public | One-time password reset | `POST /api/auth/reset-password/{token}` | Form submit |
| 4 | `/activate`, `/activate/:token` | `ActivateAccountComponent` | Public | Pending account activation | `POST /api/auth/activate`, `POST /api/auth/resend-activation` | Form submit |
| 5 | `/auth/access`, `/auth/error`, `/notfound`, `/pages/notfound`, `**` | `Access`, `Error`, `NotFoundComponent` | Public / Auth | Static error & 404 pages | None | Static |
| 6 | `/`, `/admin`, `/dashboard` | `ServiceDashboardComponent` + `StatsWidget`, `ServiceTodayJobsWidget`, `ServiceActivityWidget`, `TodayScheduleWidget` | Admin | Operational KPIs, summary strip, recent jobs table, 7-day activity chart, intake queue | `GET /api/dashboard/summary`, `GET /api/tickets`, `GET /api/misc/customers`, `GET /api/misc/users`, `GET /api/misc/statuses`, `GET /api/misc/priorities` | `ngOnInit`, Refresh button |
| 7 | `/services` | `ServicesListComponent` | Auth | Service ticket list, filters, quick-edit, assign, status, complete, cancel | `GET /api/tickets`, `GET /api/misc/*` (6 calls) + `FreewheelCatalogService` (static) | `ngOnInit`, Refresh, every mutation |
| 8 | `/services/new`, `/services/create`, `/services/:id/edit`, `/services/edit/:id` | `ServiceFormComponent` | Auth | Ticket intake & edit form | `GET /api/misc/*` (6 calls), `GET /api/misc/customers/{id}/cycles`, `GET /api/tickets/{id}` (edit) | `ngOnInit`, customer change |
| 9 | `/service-jobs` | Redirect → `/services` | Auth | Legacy alias redirect | None | Router redirect |
| 10 | `/service-history` | `ServiceHistoryListComponent` | Auth | Server-paginated immutable service history | `GET /api/service-history` (server-paged), `GET /api/customers/{id}/service-history`, `GET /api/cycles/{id}/service-history` | `ngOnInit`, filter, page change |
| 11 | `/customers` | `CustomersListComponent` | Auth | Customer directory, create, edit, deactivate | `GET /api/misc/customers`, `POST/PUT/DELETE /api/customers` | `ngOnInit`, Refresh, mutation |
| 12 | `/customers/:id` | `CustomerDetailComponent` | Admin | Customer profile, registered bicycles, ticket list | `GET /api/misc/customers` (if uncached), `GET /api/misc/customers/{id}/cycles`, `GET /api/tickets` | `ngOnInit` |
| 13 | `/bicycles` | `BicyclesListComponent` | Auth | Bicycle fleet list, QR code, create, edit, deactivate | `GET /api/cycles`, `GET /api/misc/customers`, `POST/PUT/DELETE /api/cycles` | `ngOnInit`, Refresh, mutation |
| 14 | `/bicycles/:id` | `BicycleDetailComponent` | Admin | Bicycle profile, service info, ticket history | `GET /api/cycles/{id}/service-info`, `GET /api/tickets` | `ngOnInit` |
| 15 | `/technicians` | `TechniciansListComponent` | Admin | Staff lifecycle management, status filters, workload counts | `GET /api/users`, `GET /api/tickets`, `GET /api/misc/roles`, `GET /api/misc/groups` | `ngOnInit`, Refresh; `refreshUsersOnly()` after create/edit/deactivate/reactivate |
| 16 | `/technicians/:id` | `TechnicianDetailComponent` | Admin | Staff profile & assigned tickets queue | `GET /api/users` / `GET /api/misc/users` (if uncached), `GET /api/tickets` | `ngOnInit` |
| 17 | `/documentation`, `/crud`, `/pages/crud`, `/empty`, `/pages/empty` | Template demo pages | Admin | PrimeNG template demos (static/demo) | None (or PrimeNG demo service) | Static |
