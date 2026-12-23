# 04 — Business Scenario Coverage Matrix

| Scenario | Status | Implementation in Seed Dataset |
| :--- | :---: | :--- |
| Repeat customers & multi-bicycle ownership | **COVERED** | 10 customers: 5 own 2 bicycles, 5 own 3 bicycles (25 total), 6 tickets per bike |
| Recent & 6-month historical tickets | **COVERED** | Chronological across `v_ref_date - 175 days` to `v_ref_date` (Today, 7d, Month, 6m) |
| Active, pending, completed & cancelled tickets | **COVERED** | 120 Completed/Locked (80%), 24 Active (`New`/`Assigned`/`In Progress`/`On Hold`/`Quality Check`/`Ready for Collection`), 6 Cancelled |
| Labour-only & parts-intensive jobs | **COVERED** | ~30 labour-only completed tickets; ~90 tickets with 1–3 replacement parts |
| Low-stock, out-of-stock & WAC multi-cost parts | **COVERED** | 60 parts: normal stock, low stock (`<= LowStockThreshold`), 4 out-of-stock, repeat purchases at varying costs |
| Optional/anonymous supplier purchases | **COVERED** | 32 named-supplier purchases + 3 `SupplierId = NULL` purchases |
| GST-inclusive & GST-exclusive purchases | **COVERED** | Mix of `Exclusive` and `Inclusive` purchase lines across 0%, 5%, 12%, 18%, 28% GST |
| Admin/Manager discounts vs Tech no-discount | **COVERED** | Discounts applied only by Admin/Manager; Technician-generated invoices have `DiscountAmount = 0` |
| Cash & UPI settlements | **COVERED** | Mix of Cash (`1100`) and UPI (`1110`) on purchases, invoices, and expenses |
| Workshop expenses (6 categories) | **COVERED** | 36 posted expenses across Rent, Wages, Utilities, Tools, General, Other |
| Technician with zero assigned jobs | **COVERED** | Technician #5 (`seed_tech5@...`) has 0 assigned tickets for workload testing |
| In-portal notifications & 3-day service reminders | **COVERED** | `PushNotification` records only; zero real SMS/WhatsApp/email |
| **Unsupported: Supplier credit / partial purchase payments** | **NOT SEEDED** | `chk_purchases_posted_paid` enforces `PaidAmount = GrandTotal` on all Posted purchases |
| **Unsupported: Opening financial/stock balances** | **NOT SEEDED** | Deferred by policy (`P17-06`) |
| **Unsupported: Refunds / issued invoice corrections** | **NOT SEEDED** | Deferred by policy (`P17-07`) |
| **Unsupported: Customer OTP / active auth tokens** | **NOT SEEDED** | Customer login & external OTP providers postponed |
