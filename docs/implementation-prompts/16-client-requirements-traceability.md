# Phase 16 — Client Requirements Traceability Matrix (Q01–Q58 & R01–R07)

**Project:** Freewheel Factory — Cycle Maintenance Application  
**Date:** 18 December 2026  
**Scope:** Complete traceability audit against the 58-question client requirements register and previously recorded requirements (`R01–R07`).

---

## 1. Client Questionnaire Traceability (Q01–Q58)

| ID | Client Answer / Source | Target Behavior | DB Objects / Constraints | API / Service / Auth | Angular Route / Component | Automated Test / Evidence | Browser Evidence | Status | Gap / Remediation & Next Action |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Q01 | Legal business name/address/contact not supplied here | Use configured branding/contact; no invented values | `ServiceCenters`, `ApplicationSettings` | Invoice PDF / receipt branding | Invoice PDF/print views | `Phase12BillingInvoicesAndPaymentsTests` | `/billing` (4 viewports) | **CONDITIONAL** | Configured placeholders used; client must supply legal name/address/contact before go-live |
| Q02 | GST registration pending; percentage-only calculation | Percentage-based GST input/output without statutory filing | `Purchases`, `PurchaseItems`, `Invoices`, `InvoiceItems` | `PurchaseTaxCalculator`, `BillingTaxCalculator` | `/purchases`, `/billing`, `/accounts` | `Phase11..13`, `Phase16GapClosureTests` | Verified `/accounts` GST tab | **CONDITIONAL** | Technical calculation verified; awaiting accountant GST registration decision |
| Q03 | Explicitly no GST number input | Do not require or collect GSTIN | No mandatory `GSTIN` column | `CreateSupplier`, `CreatePurchase`, `CreateInvoice` | `/suppliers`, `/purchases`, `/billing` | `Phase11..13` | Verified `/suppliers` dialog | **VERIFIED** | Compliant; no GSTIN collection enforced |
| Q04 | Number of locations unconfirmed | Preserve multi-center model & scoping | `ServiceCenters`, `UserServiceCenters` | `ServiceCenterId` scoping across endpoints | Topbar/Center filter | `UserAndTechnicianLifecycleTests`, `Phase11` | Verified | **VERIFIED** | Existing service-center scoping preserved |
| Q05 | Accounting commencement date unconfirmed | Support date range filtering without fake opening date | `JournalEntries.EntryDate` | `AccountsCoreEndpoints`, `AccountsReportingService` | `/accounts` period/custom dates | `Phase13AccountsFinanceAndGstTests` | Verified `/accounts` | **POLICY BLOCKED** | Client/accountant must confirm commencement date |
| Q06 | Applicable rates/ITC/tax treatment need accountant confirmation | Support `Eligible`, `Ineligible`, `Unknown` tax eligibility | `Purchases.TaxEligibility` | `PurchaseTaxCalculator`, `AccountsRegisterEndpoints` | `/purchases`, `/accounts` GST tab | `Phase11`, `Phase13`, `Phase16GapClosureTests` | Verified | **POLICY BLOCKED** | Accountant sign-off required on default ITC treatment |
| Q07 | Interstate/online sales unconfirmed; workshop-only approved | Workshop-only billing; no interstate IGST/online sales | `Invoices`, `Tickets` | `CreateInvoiceEndpoint` | `/billing` | `Phase12BillingInvoicesAndPaymentsTests` | Verified `/billing` | **VERIFIED** | Workshop-only scope preserved |
| Q08 | E-invoicing / e-way bill / reverse charge unconfirmed | Do not implement or claim statutory compliance | None | None | None | N/A | N/A | **OUT OF SCOPE** | Explicitly excluded pending accountant confirmation |
| Q09 | Supplier name, phone, address | Supplier CRUD + soft deactivation | `Suppliers` (`uq_suppliers_name_ci`) | `Create/Get/Update/DeleteSupplier` (`Admin`) | `/suppliers` (`SuppliersListComponent`) | `Phase11PurchasesAndInventoryTests` | `/suppliers` dialog & 4 viewports | **VERIFIED** | Complete |
| Q10 | Full supplier payment only | Single full payment at purchase posting | `Purchases`, `PurchasePayments` | `PostPurchaseEndpoint` (`Admin`) | `/purchases` | `Phase11`, `Phase16GapClosureTests` | `/purchases` 4 viewports | **VERIFIED** | No supplier credit workflow |
| Q11 | Admin gives stock entry manually; posting updates stock once | Idempotent single stock increment on purchase post | `InventoryTransactions` (`uq_invtrans_purchase_item`) | `PostPurchaseEndpoint` (`Admin`) | `/purchases`, `/inventory` | `Phase11PurchasesAndInventoryTests` | Verified | **VERIFIED** | Atomic + idempotent |
| Q12 | Admin enters actual purchase cost; WAC internal default | Weighted average cost maintained on purchase post | `ServiceCenterInventory.AverageUnitCost` | `InventoryValuationService` | `/inventory` (`Admin` sees cost; Tech redacted) | `Phase11`, `Phase16GapClosureTests` | Verified Tech redaction | **CONDITIONAL** | Accountant to confirm WAC valuation acceptance |
| Q13 | Both GST-inclusive and GST-exclusive purchase entry | Support `Inclusive` and `Exclusive` tax modes | `PurchaseItems.TaxMode` | `PurchaseTaxCalculator` | `/purchases` | `Phase11PurchasesAndInventoryTests` | Verified | **VERIFIED** | Complete |
| Q14 | Manual selling price | Manual selling price on parts/services/invoice lines | `Products.UnitPrice`, `Services.BasePrice`, `InvoiceItems` | `CreatePart`, `CreateInvoice` | `/catalogue/parts`, `/billing` | `Phase10..12` | Verified | **VERIFIED** | Complete |
| Q15 | No new purchase return/damage/adjustment/transfer | Preserve existing functionality without new workflows | `StockTransfers` preserved | Existing endpoints untouched | No new UI | Regression suite | N/A | **OUT OF SCOPE** | Preserved as-is per client answer |
| Q16 | Low-stock alerts only; opening stock entry not requested | Low-stock threshold alerts; no unrestricted opening stock UI | `ServiceCenterInventory.ReorderLevel` | `GetInventoryEndpoint`, `UpdateInventoryThreshold` | `/inventory` | `Phase11PurchasesAndInventoryTests` | Verified `/inventory` | **VERIFIED** | Opening stock remains gated on accountant data |
| Q17 | No negative stock | Block negative stock deductions atomically | `ServiceCenterInventory` check + row lock | `InventoryValuationService`, `IssueInvoice` | `/inventory`, `/billing` | `Phase11`, `Phase12` | Verified | **VERIFIED** | Complete |
| Q18 | Workshop services only; no standalone parts sales | Invoices strictly linked to `Tickets` | `Invoices.TicketId NOT NULL` | `CreateInvoiceEndpoint` (`Admin`) | `/billing` | `Phase12BillingInvoicesAndPaymentsTests` | Verified `/billing` | **VERIFIED** | Standalone POS parts sales excluded |
| Q19 | Invoice at/before completion manually by Admin | Admin can draft/issue invoice at or before completion | `Invoices`, `Tickets` | `Create/IssueInvoiceEndpoint` (`Admin`) | `/billing` | `Phase12`, `Phase16GapClosureTests` | Verified `/billing` | **VERIFIED** | Manager/Technician expansion policy-blocked (Stage C) |
| Q20 | Walk-in registration unsure; preserve existing flow | Preserve existing customer + cycle creation flow | `CustomerProfiles`, `Cycles` | `Customers`, `Cycles` endpoints | `/customers`, `/bicycles` | `CustomerAndCycleTests` | Verified | **VERIFIED** | Existing flow preserved |
| Q21 | Editable prices and item/invoice discounts (role policy) | Admin can edit line price/discount before issuance | `InvoiceItems.DiscountAmount` | `Create/UpdateInvoiceEndpoint` (`Admin`) | `/billing` | `Phase12BillingInvoicesAndPaymentsTests` | Verified | **CONDITIONAL** | Non-Admin discount policy pending client approval |
| Q22 | Invoice numbering unsure; preserve internal sequence | Internal sequential `INV-...` numbers; no statutory claim | `Invoices.InvoiceNumber` | `CreateInvoiceEndpoint` | `/billing` | `Phase12` | Verified | **CONDITIONAL** | Client to confirm FY invoice numbering prefix/sequence |
| Q23 | A4 PDF, thermal receipt, printed & digital copies | A4 PDF + thermal receipt output | `Invoices`, `InvoiceItems` | `GetInvoicePdfEndpoint`, `GetInvoiceReceiptEndpoint` | `/billing` | `Phase12BillingInvoicesAndPaymentsTests` | Verified | **VERIFIED** | Complete |
| Q24 | Logo/contact, customer/bicycle, parts/services, tax, terms | Invoice renders configured workshop, bike, items, tax | `Invoices.BicycleSnapshot`, `InvoiceItems` | `GetInvoicePdfEndpoint` | `/billing` | `Phase12` | Verified | **CONDITIONAL** | Configured workshop contact/terms awaiting client text |
| Q25 | Invoice correction policy unsure | Issued invoices immutable; no silent overwrite | `trg_prevent_issued_invoice_tamper` | `UpdateInvoiceEndpoint` rejects issued (`409`) | `/billing` | `Phase12BillingInvoicesAndPaymentsTests` | Verified | **POLICY BLOCKED** | Client/accountant must approve credit note / void flow |
| Q26 | Download & WhatsApp (distinguish user share vs auto) | User-initiated PDF download / WhatsApp share; no auto send | `NotificationLogs` | `GetInvoicePdfEndpoint`, `CustomerNotificationService` | `/billing`, `/portal` | `Phase12`, `Phase14`, `Phase16GapClosureTests` | Verified PDF download | **PROVIDER BLOCKED** | Auto WhatsApp delivery blocked on provider & consent |
| Q27 | Cash and UPI | Cash and UPI payment methods only | `Payments.PaymentMethod`, `TicketAdvances` | `RecordTicketAdvance`, `PayInvoice` | `/billing` | `Phase12`, `Phase16GapClosureTests` | Verified | **VERIFIED** | Complete |
| Q28 | Full final payment only; no installments/credit sales | Reject partial or over-payment (`400`) | `Payments`, `Invoices.DueAmount` | `PayInvoiceEndpoint` | `/billing` | `Phase12`, `Phase16GapClosureTests` | Verified | **VERIFIED** | Complete |
| Q29 | Advances accepted, applied once to full settlement | Record advance on ticket; apply once at invoice issue | `TicketAdvances` | `RecordTicketAdvance`, `IssueInvoice` | `/billing` | `Phase12`, `Phase16GapClosureTests` | Verified | **VERIFIED** | Complete |
| Q30 | Refunds: ask accountant | Schema supports `PaymentRefunds`; no unrestricted refund UI | `PaymentRefunds` | No public refund UI workflow | None | Schema only | N/A | **POLICY BLOCKED** | Accountant refund policy required |
| Q31 | Expense tracking not yet in business process | Basic manual Cash/UPI paid expense entry + completeness notice | `Expenses`, `ExpenseCategories` | `AccountsExpenseEndpoints` (`Admin`) | `/accounts` Expenses tab | `Phase13`, `Phase16GapClosureTests` | Verified `/accounts` | **CONDITIONAL** | Incomplete historical expense coverage flagged in UI |
| Q32 | No unpaid expense or supplier due-date tracking | Paid expenses & full-pay purchases only | `Expenses`, `Purchases` | `AccountsExpenseEndpoints`, `SupplierDues` | `/accounts` | `Phase13` | Verified Dues tab | **VERIFIED** | Compliant |
| Q33 | No bank details/accounts; Cash & UPI clearing only | Internal Cash (`1010`) and UPI (`1020`) clearing accounts | `Accounts` (`1010`, `1020`) | `AccountsReportingService` | `/accounts` Cash Flow tab | `Phase13`, `Phase16GapClosureTests` | Verified Cash Flow tab | **VERIFIED** | No bank credentials collected |
| Q34 | No supplier invoice/expense attachments | No attachment requirement on purchases/expenses | N/A | `CreatePurchase`, `CreateExpense` | `/purchases`, `/accounts` | `Phase11`, `Phase13` | Verified | **VERIFIED** | Compliant |
| Q35 | Simple sales/expense summary + internal double-entry | Consolidated dashboard KPIs backed by double-entry journals | `JournalEntries`, `JournalEntryLines` | `GetAccountsDashboardEndpoint` | `/accounts` top summary | `Phase13` | Verified `/accounts` | **VERIFIED** | Complete |
| Q36 | P&L, balance sheet, cash flow, trial balance, ledger | All 5 core financial reports in API & UI | `Accounts`, `JournalEntries`, `JournalEntryLines` | `AccountsCoreEndpoints` (`Admin`) | `/accounts` (including new General Ledger tab) | `Phase13`, `phase16-accounts-reports.spec.ts` | Verified all tabs in Chromium | **VERIFIED** | Closed UI gap for General Ledger in Phase 16 |
| Q37 | Purchase/sales registers, stock valuation, profit, dues | All 5 register/analytics reports in API & UI | `Purchases`, `Invoices`, `ServiceCenterInventory` | `AccountsRegisterEndpoints` (`Admin`) | `/accounts` (5 new register/dues tabs added) | `Phase13`, `phase16-accounts-reports.spec.ts` | Verified all tabs in Chromium | **VERIFIED** | Closed UI gap for all 5 register views in Phase 16 |
| Q38 | Input/output GST only; no invented ITC or payable | Tracked input/output tax + provisional disclaimer | `Purchases`, `Invoices` | `GetGstSummaryEndpoint` (`Admin`) | `/accounts` GST Summary tab | `Phase13` | Verified GST tab | **VERIFIED** | Compliant |
| Q39 | Weekly, monthly, financial year + custom filter | Period presets (`weekly`, `monthly`, `fy`, `custom`) | `JournalEntries.EntryDate` | `AccountsFilterRequest` (IST boundaries) | `/accounts` filter bar | `Phase13` | Verified | **VERIFIED** | Complete |
| Q40 | Excel and PDF | Real XLSX (ClosedXML) & PDF (QuestPDF) exports | N/A | `AccountsExportEndpoint` (`Admin`) | `/accounts` Export XLSX/PDF buttons | `Phase13` | Verified genuine `PK` & `%PDF-` downloads | **VERIFIED** | Complete |
| Q41 | Accounts, cost and profit: Admin only | Strict `Roles("Admin")` + cost redaction for non-Admin | `Users`, `Roles` | `Accounts*`, `Purchases*`, `GetInventory` | `adminGuard` + `/inventory` redaction | `Phase11`, `Phase13` | Verified Tech blocked & cost redacted | **VERIFIED** | Complete |
| Q42 | Closed financial period locking not sure | Do not implement period locking without policy | None | None | None | N/A | N/A | **POLICY BLOCKED** | Client/accountant to confirm period lock rules |
| Q43 | Opening balances not sure | Flag unknown costs & missing opening balances; no fake equity | `ServiceCenterInventory.ValuationStatus` | `AccountsReportingService.CompletenessStatus` | `/accounts` Completeness warnings | `Phase11`, `Phase13` | Verified warnings banner | **POLICY BLOCKED** | Accountant opening balance checklist prepared |
| Q44 | All customers; verified active unique customer profile | Phone-normalized unique active `CustomerProfile` lookup | `CustomerProfiles` (`IsActive`, `DeletedAt`) | `CustomerOtpService` (fails closed on duplicates) | `/portal/login` | `Phase14CustomerPortalTests` | Verified | **VERIFIED** | No open self-registration |
| Q45 | OTP only via WhatsApp or SMS; no password fallback | Phone OTP only; `DisabledCustomerOtpSender` until configured | `CustomerOtpChallenges` | `ClientAuthEndpoints`, `CustomerOtpService` | `/portal/login` | `Phase14`, `Phase16GapClosureTests` | Verified `503` fail-closed | **PROVIDER BLOCKED** | Local OTP flow verified; external SMS/WhatsApp provider required |
| Q46 | My bicycles, active services, history, invoices, payments | Authenticated customer portal views scoped to `CustomerId` | `Cycles`, `Tickets`, `ServiceHistory`, `Invoices`, `Payments` | `ClientDashboardAndProfileEndpoints`, `ClientServicesAndBillingEndpoints` | `/portal` (`PortalDashboardComponent`) | `Phase14CustomerPortalTests` | Verified `/portal` authenticated (4 viewports) | **VERIFIED** | Complete |
| Q47 | Current service status only | Expose current status only; hide internal notes/costs | `Tickets`, `Statuses` | `ClientServicesAndBillingEndpoints` | `/portal` | `Phase14CustomerPortalTests` | Verified | **VERIFIED** | Complete |
| Q48 | Download own invoices | Customer-owned issued invoice PDF download (drafts hidden) | `Invoices` (`InvoiceStatus <> 'Draft'`) | `GetClientInvoicePdfEndpoint` | `/portal` | `Phase14CustomerPortalTests` | Verified in xUnit | **VERIFIED** | Cross-customer IDOR returns `404` |
| Q49 | Book appointments | Customer appointment booking with slot collision & idempotency | `Appointments` (`uq_appointments_client_idempotency`) | `CreateClientAppointmentEndpoint` | `/portal` | `Phase14CustomerPortalTests` | Verified in xUnit | **VERIFIED** | Complete |
| Q50 | No online payment | No payment gateway or Pay Now UI in customer portal | N/A | None | `/portal` | `Phase14CustomerPortalTests` | Verified no payment UI in Chromium | **VERIFIED** | Compliant |
| Q51 | Read-only profile | Customer profile endpoint/view is read-only | `CustomerProfiles` | `GetClientProfileEndpoint` (GET only) | `/portal` | `Phase14CustomerPortalTests` | Verified | **VERIFIED** | Complete |
| Q52 | Service reminders, status notifications, feedback | Deduplicated in-portal status notifications & due-date reminders + feedback | `NotificationLogs`, `Cycles.NextServiceDueDate`, `ServiceFeedback` | `CustomerNotificationService`, `ClientAppointmentsFeedbackNotificationsEndpoints` | `/portal` | `Phase14`, `Phase16GapClosureTests` | Verified | **CONDITIONAL** | In-portal generation fixed; external SMS/WhatsApp delivery **PROVIDER BLOCKED** |
| Q53 | Launch priorities: inventory, invoice, accounts, portal | Phases 11–14 implemented across DB/API/UI | All Phase 11–14 tables | All Phase 11–14 endpoints | All Phase 11–14 routes | `129/129` xUnit + `110/110` Vitest | Verified | **VERIFIED** | Operational/policy gates remain |
| Q54 | Deviations/deferrals require explicit documentation | Documented in roadmap, runbook, and policy register | N/A | N/A | N/A | Roadmap & Phase 16 deliverables | N/A | **VERIFIED** | Maintained |
| Q55 | Existing source records/samples not supplied | Do not fabricate historical records/opening balances | N/A | `CompletenessStatus` warnings | `/accounts` | Verified | Verified | **POLICY BLOCKED** | Client to supply historical records if needed |
| Q56 | Launch/report approver not confirmed | Accountant & client approval gates remain open | N/A | N/A | N/A | Policy Decision Register | N/A | **POLICY BLOCKED** | Pending client/accountant sign-off |
| Q57 | Prior role/ticket requirements | Audited in `R01–R07` below | `Roles`, `Tickets` | Auth & ticket endpoints | Guards & ticket UI | `TicketLifecycleTests`, `TicketCompletionTests` | Verified | **CONDITIONAL** | See `R01–R07` |
| Q58 | Launch date/approver unconfirmed | No production migration or deployment executed | N/A | N/A | N/A | Runbook not executed | N/A | **POLICY BLOCKED** | Hold for explicit release authorization |

---

## 2. Prior Recorded Requirements Audit (R01–R07)

| ID | Prior Requirement | Specification & Codebase Findings | Status | Resolution / Next Action |
| :--- | :--- | :--- | :--- | :--- |
| R01 | Introduce `Manager` role | Not present in `Roles` seed (`Admin`, `Employee`, `Technician`, `Customer`) or `cycle-maintenance-reconstructed-spec.md`. | **POLICY BLOCKED** | Restrictive `Admin`-only permissions preserved; requires explicit client approval of exact Manager scope before seeding role. |
| R02 | Manager may add parts/services but cannot edit after creation; notify Admin | All Parts/Services Catalogue CRUD endpoints currently require `Roles("Admin")`. | **POLICY BLOCKED** | Deferred until Manager role & email recipient policy are approved. |
| R03 | Only Admin/Manager can discount; Technician cannot | All invoice creation/update/discount endpoints require `Roles("Admin")`; Technician has zero billing/discount access. | **VERIFIED (RESTRICTIVE)** | Technician discount bypass impossible; Manager delegation awaits R01 approval. |
| R04 | Technician may generate invoice when Admin/Manager unavailable | Underspecified ("unavailable" undefined; conflicts with Q19 "manually by Admin" and Q41 "Admin only"). | **POLICY BLOCKED** | Preserved `Admin`-only billing (`Create/Issue/PayInvoice`); no presence bypass implemented. |
| R05 | Completed ticket remains locked | Enforced by DB trigger `trg_enforce_ticket_completion_lock` + `CompleteTicketEndpoint` (`IsLocked = TRUE`). | **VERIFIED** | Complete; tested in `TicketCompletionTests`. |
| R06 | Mandatory parts inspection/checklist before completion | Not in `cycle-maintenance-reconstructed-spec.md` or current `CompleteTicketEndpoint` schema. | **OUT OF SCOPE** | No speculative ticket redesign added per Stage B guardrails. |
| R07 | Dynamic rider fitting data / UDFs | Existing `Tickets.UDF1..UDF10` fields preserved in `UpdateTicketEndpoint`. | **VERIFIED** | Preserved without schema redesign. |


---

## 3. Phase 17 Addendum (`P17-01`–`P17-08` Implementation Reconciliation — 2026-12-19)

| ID | Confirmed Phase 17 Decision | Implemented Code / DB / UI | Verification | Status |
| :--- | :--- | :--- | :--- | :--- |
| **P17-01** | Admin, Manager & Technician can generate workshop invoices | `20261219_01`, `WorkshopScopeHelper`, `Create/Update/Issue/GetInvoice*`, `billingGuard`, `payments-list.component.ts` | `Phase17PolicyIntegrationTests` + Chromium E2E | **VERIFIED** |
| **P17-02** | Admin & Manager only can provide discounts | `BillingAuthorizationHelper`, `Invoices.DiscountApproved*` SHA-256 snapshot hash, UI `[disabled]="!authService.canApplyDiscounts()"` | `Phase17PolicyIntegrationTests` + Chromium E2E | **VERIFIED** |
| **P17-03** | Manager manages workshop operations except Accounts | `Manager` role seeded; scoped `DashBoards`, `Tickets`, `Customers`, `Cycles`, `Misc`, `ServiceHistory`, add-only `CreatePart`/`CreateService` + `ManagerAction` audit; `Accounts`/`Purchases`/`Suppliers` denied (`403`) | `Phase17PolicyIntegrationTests` + Chromium E2E | **VERIFIED** |
| **P17-04** | OTP via both WhatsApp & SMS | `CustomerOtpChallenges.Channel`, `ICustomerOtpSender` dual-channel contract, shared rate limits, `portal-login.component.ts` SMS/WhatsApp selector | `Phase17PolicyIntegrationTests` + Chromium E2E (`OtpTestStartup` sink); live gateway **PROVIDER BLOCKED** | **VERIFIED (LOCAL) / PROVIDER BLOCKED (EXTERNAL)** |
| **P17-05** | Service reminder 3 days before due date | `CustomerNotificationService` (`Asia/Kolkata`, `due - 3..0`), `ServiceReminderHostedService` (15m periodic + advisory lock) | `Phase17PolicyIntegrationTests` (`MutableFakeTimeProvider`) | **VERIFIED (IN-PORTAL) / PROVIDER BLOCKED (EXTERNAL)** |
| **P17-06** | Opening stock & financial balances: decide later | No workflow added; `UnknownCost` & `CompletenessStatus` preserved | `Phase16GapClosureTests` + `/accounts` | **DEFERRED** |
| **P17-07** | Invoice corrections & refunds: decide later | `trg_prevent_issued_invoice_tamper` & immutability preserved | `Phase12BillingInvoicesAndPaymentsTests` | **DEFERRED** |
| **P17-08** | Financial period locking: not required initially | No period lock added; posted immutability preserved | `Phase13AccountsFinanceAndGstTests` | **DEFERRED** |


---

## 4. Phase 17.1 Incident Cross-Reference (2026-12-19)

- Reported production/target HTTP `500`s (`42P01` `public.suppliers`, `public.purchases`; `42703` `servicecenterinventory.valuationstatus`, `invoices.bicyclesnapshot`, `cycles.nextserviceduedate`) traced to unapplied Phase 11–17 migrations (`20261218_01..04` + `20261219_01`) on a `46`-table / `5`-`schemaversions` baseline.
- Portal/SMS/WhatsApp rollout remains **POSTPONED** (`DisabledCustomerOtpSender` active, `503`); applying `20261218_04` and `20261219_01` reconciles required schema without enabling customer login or external messaging.


---

## 5. Phase 17.5 Addendum (`P17.5-01`–`P17.5-07` Implementation Reconciliation — 2026-12-20)

| ID | Confirmed Phase 17.5 Requirement | Implemented Code / DB / UI | Verification | Status |
| :--- | :--- | :--- | :--- | :--- |
| **P17.5-01** | Mandatory nonblank `Sku` (normalized unique) and `HsnSacCode` (shared allowed) | `20261220_02` (`uq_products_sku_normalized`, `idx_products_hsnsaccode`), `Create/UpdatePartEndpoint.cs`, `parts-catalogue.component.ts` | `Phase175MultiVendorPurchaseAndSkuTests` + Chromium E2E | **VERIFIED** |
| **P17.5-02** | Manual SKU entry by Admin; Manager creation with codes blocked (`403`) | `CreatePartEndpoint.cs` (`_currentUser.IsAdmin`), `parts-catalogue.component.ts` (`isAdmin()`) | `Phase175MultiVendorPurchaseAndSkuTests` | **VERIFIED** |
| **P17.5-03** | Optional supplier (`NULL` `SupplierId`) in Catalogue & Purchases | `20261220_02` (`DROP NOT NULL`), `Create/Post/GetPurchase*`, `AccountsRegisterEndpoints.cs` (`LEFT JOIN`), `purchases-list.component.ts` | `Phase175MultiVendorPurchaseAndSkuTests` + Vitest | **VERIFIED** |
| **P17.5-04** | Inline product creation from Purchase entry using shared `POST /api/parts` | `PurchasesListComponent` inline `+ New Product` modal → `PartsService.createPart()` | `phase175-incoming-goods.spec.ts` + Chromium E2E | **VERIFIED** |
| **P17.5-05** | Multi-vendor incoming-goods batch create & atomic post | `CreateIncomingBatchEndpoint.cs`, `PostIncomingBatchEndpoint.cs`, `PurchasesListComponent` multi-group UI | `Phase175MultiVendorPurchaseAndSkuTests` + Vitest + Chromium E2E | **VERIFIED** |
| **P17.5-06** | Different purchase costs update WAC; selling price unchanged | `InventoryValuationService` + `Products.UnitPrice` preserved (`168.00` WAC vs `250.00` selling price) | `Phase175MultiVendorPurchaseAndSkuTests` | **VERIFIED** |
| **P17.5-07** | Purchase GST defaults from `PurchaseTaxRate` / `GstRate` with per-line override (`0%` preserved) | `Misc/GetParts`, `PurchasesListComponent.onProductSelected()` | `phase175-incoming-goods.spec.ts` + `Phase175MultiVendorPurchaseAndSkuTests` | **VERIFIED** |


---

## 6. Phase 17.6 Combined Verification Addendum (2026-12-20)

- Independently reproduced `P17.4-01..05` and `P17.5-01..07` in isolated PG16 (`5436`/`5437`), Chromium E2E (`SV009`–`SV012`, `Vendor A` & `Vendor B`, `50` units received / `2` consumed / `5` released, `0` unbalanced journals), `144/144` xUnit, and `117/117` Vitest.
- Corrected multi-vendor batch post `IdempotencyKey` collision in `PostIncomingBatchEndpoint.cs` (`{idempotencyKey}:{purchase.Id:N}`).
- Open pre-release policy confirmation: Manager manual SKU/HSN creation (`403` vs older add-only policy) and Account `1250` WIP clearing accountant sign-off.


---

## 7. Phase 17.6 Gate 2 Production Preflight Cross-Reference (2026-12-20)

- Verified live Neon `cycle-maintenance` (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `ep-dark-wildflower-bdnohf8y`) read-only: PG `16.16`, `57` base tables, `10` `schemaversions`, `18` system accounts, `3` roles, `0` SKU collisions, `1` legacy product missing SKU (`Test Brake Pad`, `0` refs), `0` purchases/invoices/journals, `1` active ticket (`0` `TicketParts`).
- Policy `PD-17.6-01` confirmed (Admin-only product creation with manual SKU/HSN); `PD-17.6-02` (Account `1250`) remains pending accountant approval.


---

## 8. Phase 17.6 Gate 4 Production Migration Cross-Reference (2026-12-22)

- Executed `20261220_01` (`33b84724...`, `11s`) and `20261220_02` (`39b6121c...`, `6s`) on Neon `cycle-maintenance` (`cool-waterfall-29086461` / `br-crimson-heart-bd1eo6we` / `ep-dark-wildflower-bdnohf8y`), reaching `60` base tables, `12` `schemaversions`, `19` protected system accounts (`1250 Workshop Job Cost / WIP Clearing` approved by user; independent accountant review not completed).
- Business records preserved (`5|2|2|6|1|1|5`); Gate 5 application deployment awaits separate approval.


---

## 9. Phase 17.6 Gate 5 Closure Cross-Reference (2026-12-22)

- Staff application development roadmap (Phases 01–17.6) closed locally (`145/145` backend, `117/117` frontend, read-only Neon `60|12|19` verified); manual acceptance checklist (`U01`–`U26`) handed over (`Pending`). Customer login, SMS/WhatsApp OTP, opening balances, corrections/refunds, and period locks remain postponed/deferred.
