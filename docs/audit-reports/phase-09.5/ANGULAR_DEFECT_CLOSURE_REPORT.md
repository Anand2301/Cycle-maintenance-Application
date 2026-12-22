# Phase 09.5 — Angular Defect Closure Report

## 1. Resolved Defects
1. **`ServiceFormComponent` `NG0100` (`src/app/pages/services-mgmt/service-form.component.ts`):**
   - **Root Cause:** `customerOptions` and `isLoadingCustomers` were plain mutable fields updated inside async RxJS subscriptions after Angular's initial change detection pass.
   - **Fix:** Converted both `isLoadingCustomers = signal<boolean>(false)` and `customerOptions = signal<...[]>([])`, updated template bindings to `customerOptions()` / `isLoadingCustomers()`, and added `finalize(() => this.isLoadingCustomers.set(false))` inside `switchMap` (preserving `debounceTime(300)` and bounded `limit=50`).
   - **Verification:** Chrome DevTools CDP (`4201`) logged **`0` `NG0100` errors** on `/services/new` route load and dropdown open (`GET /api/misc/customers?search=&limit=50`).
2. **`ServicesListComponent` & Detail Routes Re-Verification:**
   - **Verification:** Confirmed **`0` `NG0100` errors** across all 10 iterations on `/services`, `/customers/:id`, `/bicycles/:id`, and `/technicians/:id` (baseline `186ef06` logged `10/10` `NG0100` errors on each of the 3 detail pages).
3. **Mobile Topbar / Header Clearance (`src/app/layout/component/app.layout.ts`):**
   - **Root Cause:** Fixed `.topbar` height is `68px`, while `.layout-main-container` had `padding: 5rem 1rem 1rem 1rem` (`75px` at `15px` root font-size), leaving only `7px` separation on mobile.
   - **Fix:** Updated `.layout-main-container` padding to `calc(68px + 1.25rem) 1.5rem 1.5rem 1.5rem` (desktop) and `calc(68px + 1rem) 1rem 1rem 1rem` (`@media (max-width: 768px)`).
   - **Verification:** Measured `topbarClearancePx: 19px` on `1440×900` / `1024×768` and `15px` on `768×1024` / `390×844` / `360×800` with zero horizontal overflow.
