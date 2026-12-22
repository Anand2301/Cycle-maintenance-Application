# Phase 16 — Operation-by-Role Matrix, Opening Balance Checklist & Policy Decision Register

**Date:** 18 December 2026  
**Project:** Freewheel Factory — Cycle Maintenance Application

---

## 1. Current & Proposed Operation-by-Role Matrix (Stage C)

`Manager` is **not** currently seeded in `Roles` (`Admin`, `Employee`, `Technician`, `Customer` only) and conflicts with restrictive `Admin`-only rules in `cycle-maintenance-reconstructed-spec.md`. Restrictive `Admin`-only permissions are preserved (`POLICY BLOCKED`) pending explicit client sign-off.

| Operation | Admin | Manager (Proposed — POLICY BLOCKED) | Employee | Technician | Customer | Anonymous |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Create Invoice Draft | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| View Scoped Billing | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Own Issued PDF (`404` foreign) | Deny (`401`) |
| Edit Draft Pricing | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Apply / Remove Discount | **Allow** | Pending Approval | Deny (`403`) | **Deny (`403`)** | Deny (`403`) | Deny (`401`) |
| Issue Invoice | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Record Advance | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Final Settlement | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Invoice PDF / Thermal Receipt | **Allow** | Pending Approval | Deny (`403`) | Deny (`403`) | Own Issued PDF Only | Deny (`401`) |
| Correction / Credit Note / Refund | **Blocked (Immutable)** | Blocked | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Catalogue Create | **Allow** | Pending Add-Only Approval | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| Catalogue Edit / Deactivate | **Allow** | **Deny (if Add-Only approved)** | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| View Inventory Costs / WAC | **Allow** | **Deny (`403` / Redacted)** | Redacted | Redacted | Deny (`403`) | Deny (`401`) |
| Finance Reports & Exports | **Allow** | **Deny (`403`)** | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`401`) |
| View Ticket Detail | **Allow (All)** | Pending Approval | Assigned Only (`403` else) | Assigned Only (`403` else) | Own Active Status (`404` else) | Deny (`401`) |

---

## 2. Opening Balance & Completeness Checklist (Stage E — For Accountant / Client)

No opening stock, opening Cash/UPI balances, or historical equity have been fabricated. Before relying on live Balance Sheet, P&L, or Stock Valuation figures:
1. **Cut-Off Date & Financial Year:** Confirm accounting commencement date (`Q05`).
2. **Per-Center Physical Stock Count & Cost Evidence:** Provide physical counts and unit acquisition cost invoices for legacy parts currently marked `UnknownCost` / `HasUnknownCost`.
3. **GST & ITC Eligibility:** Confirm whether the workshop is GST-registered (`Q02`) and default purchase tax eligibility (`Eligible` vs `Ineligible` capitalized into inventory cost).
4. **Opening Cash / UPI Clearing Balances:** Confirm Cash (`1010`) and UPI Clearing (`1020`) balances at cut-off (`Q33`, `Q43`).
5. **Customer Advances & Receivables at Cut-Off:** Confirm any pre-existing unapplied advances or unpaid invoices.
6. **Controlled Future Import Design (Not Executed):** If approved, post via a single idempotent, balanced opening journal against `Opening Balance Equity (3900)` with immutable snapshot and Admin/Accountant dual sign-off; never overwrite posted history.

---

## 3. Policy Decision Register

| ID | Topic | Current State | Options / Proposed Impact | Responsible Owner |
| :--- | :--- | :--- | :--- | :--- |
| **PD-01** | `Manager` Role & Catalogue Add-Only (`R01`, `R02`) | Role does not exist; all catalogue/billing is `Admin` only | Seed `Manager` role, restrict catalogue edit/delete, configure Admin email notification recipient | Client + Product Owner |
| **PD-02** | Technician Billing & Discount Authority (`R03`, `R04`, `Q21`) | `Admin` only; Technician blocked (`403`) | Define if/when Technician may create/issue non-discounted drafts; never grant discount/cost/finance access | Client |
| **PD-03** | GST Registration, Rates & ITC Eligibility (`Q02`, `Q06`, `Q38`) | Percentage-only provisional tracking; `Eligible` / `Ineligible` / `Unknown` | Confirm GST registration status, HSN/SAC tax treatment, and ITC eligibility | Accountant + Client |
| **PD-04** | Invoice Numbering & Terms/Warranty Text (`Q01`, `Q22`, `Q24`) | Internal `INV-...` sequence and configured placeholders | Supply legal business name, address, contact, FY prefix/sequence, and terms/warranty text | Client + Accountant |
| **PD-05** | Issued Invoice Correction & Refunds (`Q25`, `Q30`) | Issued invoices immutable (`trg_prevent_issued_invoice_tamper`); `PaymentRefunds` schema only | Approve credit note / void / refund workflow and authorized role | Accountant + Client |
| **PD-06** | Accounting Commencement, Opening Balances & Period Lock (`Q05`, `Q42`, `Q43`) | Completeness warnings displayed; no fake equity or period lock | Supply opening balances and approve period lock rules | Accountant |
| **PD-07** | SMS / WhatsApp OTP & Notification Provider (`Q26`, `Q45`, `Q52`) | `DisabledCustomerOtpSender` returns `503`; in-portal `NotificationLogs` queued | Select provider, configure credentials/templates, and define explicit `NotificationOptIn` consent rules | Client + Ops |


---

## 4. Phase 17 Implemented Role Matrix Addendum (2026-12-19)

| Operation | Admin | Manager (Implemented — Scoped) | Technician (Implemented — Scoped) | Employee (Unchanged) | Customer |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Workshop Dashboard / Overview | **Allow (All)** | **Allow (Center-Scoped)** | Deny (`403`) | Deny (`403`) | Deny (`401`/`403`) |
| Tickets (List/Create/Update/Complete) | **Allow (All)** | **Allow (Center-Scoped)** | Assigned Only | Assigned Only | Own Status Only |
| Catalogue Create (`POST /api/parts`, `/api/services`) | **Allow** | **Allow (Add-Only + `ManagerAction` Audit)** | Deny (`403`) | Deny (`403`) | Deny (`403`) |
| Catalogue Update / Deactivate | **Allow** | **Deny (`403`)** | Deny (`403`) | Deny (`403`) | Deny (`403`) |
| Generate & Issue Workshop Invoice | **Allow (All)** | **Allow (Center-Scoped)** | **Allow (Assigned + Center-Scoped)** | **Deny (`403`)** | Deny (`403`) |
| Apply / Override Discounts & Prices | **Allow** | **Allow (Sets `DiscountApprovedSnapshotHash`)** | **Deny (`403`)** (Can issue unchanged approved draft) | Deny (`403`) | Deny (`403`) |
| Record Advance / Collect Payment Settlement | **Allow** | **Deny (`403`)** | **Deny (`403`)** | Deny (`403`) | Deny (`403`) |
| Inventory Costs, Accounts, Purchases, Suppliers | **Allow** | **Deny (`403` / Redacted)** | **Deny (`403` / Redacted)** | **Deny (`403` / Redacted)** | Deny (`403`) |


---

## 5. Phase 17.5 Catalogue & Incoming Goods Policy Addendum (2026-12-20)

| Operation | Admin | Manager (Policy-Blocked on Codes) | Technician | Employee | Customer |
| :--- | :--- | :--- | :--- | :--- | :--- |
| Create Part with Mandatory SKU & HSN (`POST /api/parts`) | **Allow** | **Deny (`403`)** (pending client confirmation) | Deny (`403`) | Deny (`403`) | Deny (`403`) |
| Single / Multi-Vendor Incoming Goods Batch (`POST /api/purchases/batch`, `/batch/post`) | **Allow** | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`403`) |
| Optional-Supplier Purchase Entry (`SupplierId = NULL`) | **Allow** | Deny (`403`) | Deny (`403`) | Deny (`403`) | Deny (`403`) |


---

## 6. Phase 17.6 Pending Pre-Release Decisions (2026-12-20)

| ID | Topic | Current Local Behavior | Required Decision Before Production Release |
| :--- | :--- | :--- | :--- |
| **PD-17.6-01** | Manager Catalogue Creation vs Mandatory Codes | `POST /api/parts` returns `403` for `Manager` (Admin-only manual SKU/HSN). | Confirm whether `Manager` should remain blocked from product creation or submit draft requests for Admin SKU/HSN approval. |
| **PD-17.6-02** | Account `1250` WIP Clearing Treatment | `ConfirmPartUse` posts `Dr 1250 / Cr 1200`; `IssueInvoice` posts `Dr 5100 / Cr 1250`. | Accountant/client confirmation of `1250 Workshop Job Cost / WIP Clearing` ledger treatment. |
| **PD-17.6-03** | Legacy SKU/HSN Remediation | `20261220_02` preserves legacy `NULL`/blank SKU/HSN rows (`uq_products_sku_normalized` partial index) and blocks new receipts until Admin assigns real codes. | After authorized Gate 2 preflight, Admin supplies real SKUs and HSNs for any legacy products (and resolves any normalized SKU collisions if present). |


---

## 7. Phase 17.6 Gate 2 Confirmed & Pending Decisions (2026-12-20)

- **`PD-17.6-01` (CONFIRMED):** Only `Admin` may create products and manually assign SKU and HSN codes. `Manager` product creation is not permitted (`403 Forbidden`).
- **`PD-17.6-02` (PENDING ACCOUNTANT APPROVAL):** Account `1250 Workshop Job Cost / WIP Clearing` remains pending accountant approval before Gate 4 production migration.


---

## 8. Phase 17.6 Gate 3 Final Decision & Gate 4 Hold Status (2026-12-20)

- **`PD-17.6-01`:** Admin-only product creation and SKU/HSN assignment — **CONFIRMED**.
- **`PD-17.6-02`:** Account `1250 Workshop Job Cost / WIP Clearing` — **PENDING ACCOUNTANT APPROVAL**.
- **Gate 3 Technical Backup, Restoration & Migration Rehearsal:** **PASS** (backup `3631319e2e78616d5e2e10723c629981556ffd127256b43ab252a12247a915ac`, `60|11|19` → `60|12|19` on isolated PG16 clone).
- **Gate 4 Production Migration:** **ON HOLD** pending accountant approval of `PD-17.6-02`, maintenance window / writer quiescence, fresh quiesced backup, and explicit Gate 4 approval.


---

## 9. Phase 17.6 Gate 4 Final Policy Status (2026-12-22)

- **`PD-17.6-01`:** Admin-only product creation and manual SKU/HSN assignment — **CONFIRMED**.
- **`PD-17.6-02`:** Method A (`Workshop Job Cost / WIP Clearing`, Account `1250`) — **APPROVED BY USER** *(independent accountant review has not been completed)*.
- **Gate 4 Production Migration:** **EXECUTED & PASSED** (`57|10|18` → `60|11|19` → `60|12|19`).


---

## 10. Phase 17.6 Gate 5 Final Policy & Operational Closure (2026-12-22)

- `PD-17.6-01` **CONFIRMED** (Admin-only product creation & manual SKU/HSN); `PD-17.6-02` **USER APPROVED** (Method A, Account `1250`; independent accountant review pending); `DisabledCustomerOtpSender` verified fail-closed (`Program.cs:53`); live loopback app startup against Neon **BLOCKED / NOT RUN** due to `ServiceReminderHostedService` (`Program.cs:56`).
