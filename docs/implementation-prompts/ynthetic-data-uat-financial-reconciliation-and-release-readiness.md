# Cycle Maintenance — Synthetic Dataset Application UAT, Financial Reconciliation and Release Readiness Verification

## 1. Objective

Perform comprehensive end-to-end User Acceptance Testing (UAT) of the existing Cycle Maintenance application using the previously generated and verified six-month synthetic dataset.

Verify the complete integration between:

- Angular frontend
- PrimeNG components
- .NET 10 backend
- FastEndpoints
- Dapper
- PostgreSQL 16
- Authentication and authorization
- Inventory management
- Invoice generation
- Accounting and financial reporting
- Customer portal

The objective is to identify functional defects, integration gaps, financial inconsistencies, authorization weaknesses, responsive UI issues and release blockers.

This is primarily a verification and gap-analysis phase. Do not silently introduce new business policies or redesign existing modules.

## 2. Mandatory initial workspace inspection

Use the existing Cycle Maintenance workspace.

Before starting:

1. Read implementation-prompts/IMPLEMENTATION-ROADMAP.md.
2. Read the latest approved functional and technical specifications.
3. Inspect the current Git branch and working tree.
4. Record existing uncommitted changes without reverting them.
5. Inspect the latest Angular and .NET implementations.
6. Inspect the complete approved database migration chain.
7. Inspect existing backend and frontend test suites.
8. Read all existing synthetic dataset documentation.

Mandatory dataset references:

- dbcreation/test-data/00-README.md
- dbcreation/test-data/01-APPLICATION-AND-SCHEMA-ANALYSIS.md
- dbcreation/test-data/02-TABLE-COVERAGE-MATRIX.md
- dbcreation/test-data/04-BUSINESS-SCENARIO-MATRIX.md
- dbcreation/test-data/05-preflight-validation.sql
- dbcreation/test-data/15-COMPLETE-TEST-DATA.sql
- dbcreation/test-data/16-DATA-INTEGRITY-VERIFICATION.sql
- dbcreation/test-data/17-TEST-DATA-CLEANUP.sql
- dbcreation/test-data/18-EXPECTED-REPORT-RESULTS.md
- dbcreation/test-data/19-FINAL-VERIFICATION-REPORT.md

Treat the actual source code, approved requirements and verified database schema as the source of truth.

Do not assume the previously reported baseline remains unchanged.

## 3. Expected synthetic dataset baseline

Verify the following reported baseline before proceeding:

| Entity                       | Expected count |
| ---------------------------- | -------------: |
| Public base tables           |             60 |
| Database views               |              3 |
| Database triggers            |            103 |
| Database functions           |             97 |
| Foreign keys                 |            161 |
| Protected system accounts    |             19 |
| Staff                        |              8 |
| Admin                        |              1 |
| Managers                     |              2 |
| Technicians                  |              5 |
| Customers                    |             10 |
| Bicycles                     |             25 |
| Services                     |             35 |
| Products                     |             60 |
| Suppliers                    |              8 |
| Purchases                    |             35 |
| Appointments                 |             35 |
| Service tickets              |            150 |
| Completed and locked tickets |            120 |
| Active tickets               |             24 |
| Cancelled tickets            |              6 |
| Paid invoices                |            120 |
| Expenses                     |             36 |
| Feedback                     |             30 |
| Notifications                |             60 |
| Audit logs                   |             40 |

Expected financial baseline:

- Net sales: ₹220,149.00
- Cost of goods sold: ₹81,610.05
- Gross profit: ₹138,538.95
- Workshop expenses: ₹613,500.00
- Calculated net loss: ₹474,961.05
- Closing inventory quantity: 673
- Closing inventory valuation: ₹410,048.85
- Work-in-progress account 1250: ₹0.00
- Trial balance: Balanced

Reconcile these values against the actual expected-results document and current implementation.

If discrepancies exist, investigate before proceeding.

Do not alter seed data merely to force expected values to match.

## 4. Isolated UAT environment

Prepare a dedicated disposable PostgreSQL 16 environment.

Requirements:

- No Neon connectivity.
- No production database connectivity.
- No production credentials.
- No external messaging providers.
- Use isolated backend and frontend ports.
- Use the latest approved schema and migrations.
- Use the existing synthetic seed scripts.
- Prevent accidental connections to non-local database hosts.
- Record effective runtime configuration without exposing secrets.

Create or preserve two isolated database states:

### UAT Baseline

Contains the original verified synthetic dataset.

Use this environment for read-only verification, report reconciliation and baseline comparisons.

### UAT Mutation

A disposable copy of the baseline.

Use this environment for:

- Creating customers
- Creating bicycles
- Posting purchases
- Updating stock
- Creating tickets
- Completing tickets
- Generating invoices
- Recording payments
- Testing authorization
- Testing concurrent operations
- Testing rollback and failure scenarios

Do not modify the original baseline dataset during mutation testing.

Use database snapshots or equivalent supported backup and restore mechanisms.

## 5. Mandatory verification methodology

For every test case, record:

- Test case ID
- Module
- Requirement
- User role
- Preconditions
- Input data
- Expected result
- Actual result
- API request and response status
- Relevant database verification
- Browser verification
- PASS, FAIL, BLOCKED or NOT APPLICABLE
- Evidence reference
- Severity for failures

Where applicable, verify the complete chain:

Angular UI → API request → Backend validation → Database transaction → API response → UI update → Financial and operational reconciliation.

A successful HTTP response alone does not constitute a complete PASS.

Do not report tests as passed unless actual verification evidence exists.

## 6. Authentication and authorization

Verify all existing authentication mechanisms.

Test:

- Valid login
- Invalid credentials
- Missing token
- Invalid token
- Expired token, where expiry is implemented
- Token version invalidation
- Disabled user access
- Soft-deleted user access
- Session cache isolation
- Logout
- Role-based navigation
- Direct URL access
- Direct API access
- Unauthorized request handling

Verify Admin, Manager and Technician independently.

Expected approved policies:

### Admin

- Full authorized workshop management.
- Accounting and financial report access.
- User and role management.
- Catalogue management.
- Invoice generation.
- Discount authorization.

### Manager

- Workshop operations management.
- Invoice generation.
- Discount authorization.
- Catalogue creation and editing permissions according to the latest approved policy.
- No accounting module access.

### Technician

- Authorized workshop operations.
- Assigned ticket access according to the current approved policy.
- Invoice generation.
- No discount authorization.
- No accounting module access.

Build a complete endpoint-level authorization matrix.

Where earlier requirements conflict with newer approved policies, document the conflict and request a decision.

Do not silently expand user permissions.

## 7. Dashboard verification

Inspect every implemented dashboard route, widget and API integration.

Verify:

- Total customers
- Total bicycles
- Active service tickets
- Completed service tickets
- Pending service tickets
- Cancelled service tickets
- Technician workload
- Intake queue
- Appointment statistics
- Inventory alerts
- Revenue and financial widgets where authorized
- Recent activity
- Status charts
- Trend charts
- Service centre filters

Test date filters:

- Today
- Last 7 Days
- This Month
- Custom date range

Respect the existing maximum custom date range and Asia/Kolkata timezone.

Verify that all dashboard values reconcile with database queries.

Verify that Technician 5 appears correctly with zero assigned jobs.

Check:

- Empty states
- Loading states
- Error states
- Refresh behaviour
- Duplicate API calls
- Cache invalidation
- Stale values after mutations
- Unauthorized financial data exposure

Use the seed reference date of 2026-12-22 for baseline historical comparisons.

Where relative-date filters depend on the actual runtime date, use a supported test clock or explicitly calculated expectations.

Do not modify production date logic for testing.

## 8. Customer management

Using the 10 existing customers, verify:

- Customer listing
- Search by name
- Search by phone
- Search by email, where supported
- Pagination
- Filtering
- Customer details
- Bicycle relationships
- Service history
- Invoice history
- Customer feedback
- Customer notifications

Mutation tests:

- Create a new customer.
- Update customer details.
- Validate duplicate phone or email behaviour.
- Test missing mandatory fields.
- Deactivate a customer.
- Verify related historical records remain accessible according to policy.

Permanent customer deletion must remain prohibited.

Verify that customer mutations refresh relevant cached data and dashboard values.

## 9. Bicycle management

Verify all 25 seeded bicycles.

Confirm:

- Five customers own two bicycles each.
- Five customers own three bicycles each.
- Every bicycle has at least five service tickets.
- Every bicycle belongs to the correct customer.

Test:

- Bicycle listing
- Search and filters
- Customer-based filtering
- Bicycle detail page
- Service history
- Invoice history
- Bicycle specifications
- Next service due date

Mutation tests:

- Create a bicycle for an existing customer.
- Edit bicycle details.
- Test duplicate serial numbers.
- Test missing brand, model and serial number.
- Test optional specifications.
- Deactivate a bicycle.
- Verify historical records are preserved.

Do not introduce unsupported ownership transfer workflows.

## 10. Service catalogue verification

Verify all 35 existing services.

Test:

- Service categories
- Service listing
- Search
- Pagination
- Active and inactive filtering
- Service selection in tickets
- Service pricing
- GST configuration
- Historical price snapshots

Mutation tests:

- Create a new service.
- Update a service using an authorized role.
- Test duplicate service names.
- Test invalid prices.
- Test unsupported GST values.
- Deactivate a service.
- Verify inactive services cannot be selected for new transactions where prohibited.
- Verify historical tickets and invoices remain unchanged.

Verify Manager creation and editing permissions against the latest approved policy.

## 11. Parts catalogue verification

Verify all 60 products.

Test:

- Product listing
- SKU search
- Product name search
- HSN/SAC fields
- Purchase cost
- Selling price
- Purchase GST
- Sales GST
- Active and inactive status
- Product selection in purchases and tickets

Verify pricing modes:

- GST-inclusive purchase price
- GST-exclusive purchase price
- Configured GST percentage
- Custom GST percentage
- Manual selling price

Example pricing test:

Entered GST-inclusive purchase amount: ₹165.

GST: 10%.

Expected taxable purchase cost: ₹150.

Expected GST amount: ₹15.

Expected gross purchase amount: ₹165.

Manual selling price must remain independent according to the implemented policy.

Verify create and edit forms.

Verify historical purchase, inventory and invoice records remain unaffected by later catalogue price changes.

## 12. Supplier and purchase verification

Verify the 8 suppliers and 35 existing posted purchases.

Test:

- Supplier listing
- Supplier search
- Supplier creation
- Supplier editing
- Purchase listing
- Purchase details
- Purchase line items
- Existing product selection
- Inline new product creation
- Received quantity
- Purchase GST
- Purchase totals
- Anonymous supplier purchases where supported

Verify the existing inline Purchase → Product Catalogue → Inventory → Misc Parts integration.

Mutation tests:

1. Create a purchase using existing products.
2. Create a purchase containing a new inline product.
3. Add multiple purchase lines.
4. Post the purchase.
5. Verify stock quantities increase.
6. Verify inventory transactions are generated.
7. Verify product visibility in the parts catalogue.
8. Verify product availability in ticket selection.
9. Verify accounting journals.
10. Verify purchase register and supplier records.
11. Verify cache invalidation.

Test invalid quantities, invalid prices, duplicate posting and transaction failures.

### Mandatory supplier payment gap analysis

Investigate the database constraint:

chk_purchases_posted_paid

The previous dataset report identified supplier partial-payment and credit-purchase scenarios as unsupported.

Earlier approved requirements included:

- Full supplier payment
- Partial supplier payment
- Credit purchases

Inspect:

- Database constraints
- Purchase status models
- Purchase payment tables
- Backend validators
- Purchase posting endpoints
- Supplier payment endpoints
- Accounts payable logic
- Supplier dues report
- Angular purchase forms
- Existing tests

Determine whether the restriction is:

- An intentional later policy decision.
- A temporary implementation limitation.
- A database design defect.
- An incomplete backend workflow.
- An incomplete frontend workflow.

Produce a separate gap-analysis report containing the exact affected files, database objects, required migration changes, accounting implications and proposed implementation sequence.

Do not remove or modify the constraint during this UAT phase.

Do not implement supplier credit or partial-payment support without explicit approval.

## 13. Inventory verification

Verify the baseline:

- 673 closing inventory units.
- ₹410,048.85 closing inventory valuation.
- 51 inventory records reported by the API.
- Four out-of-stock catalogue products.
- Five pre-seeded products.

Reconcile differences between catalogue product counts and inventory row counts.

Test:

- Stock listing
- Product search
- Stock availability
- Low-stock alerts
- Out-of-stock behaviour
- Inventory transaction history
- Stock valuation
- Weighted-average costing

### Weighted-average costing scenario

Using a new isolated test product:

- Purchase 10 units at ₹100 per unit.
- Purchase another 10 units at ₹140 per unit.

Expected stock quantity: 20.

Expected weighted-average unit cost: ₹120.

Consume five units through a valid service workflow.

Expected remaining stock: 15.

Expected inventory consumption cost: ₹600.

Expected closing inventory value: ₹1,800.

Verify actual calculations according to implemented tax treatment and rounding rules.

Also test:

- Insufficient stock.
- Zero stock.
- Invalid negative quantities.
- Duplicate stock consumption.
- Concurrent consumption of the same stock.
- Purchase posting failures.
- Ticket completion failures.

Ensure negative stock cannot occur.

Verify atomicity of inventory and financial transactions.

## 14. Complete service ticket lifecycle

Verify all 150 seeded tickets:

- 120 completed and locked.
- 24 active.
- Six cancelled.

Verify:

- Ticket listing
- Ticket search
- Status filtering
- Date filtering
- Customer filtering
- Bicycle filtering
- Technician filtering
- Ticket details
- Assignment history
- Status history
- Inspection checklist
- Parts consumption
- Service selection
- Completion snapshot
- Service history

### New end-to-end service workflow

Using an existing seeded customer and bicycle:

1. Create a service ticket.
2. Enter customer complaints.
3. Assign a technician.
4. Select catalogue services.
5. Select replacement parts.
6. Complete required inspection checks.
7. Enter diagnosis.
8. Enter work performed.
9. Enter completion notes.
10. Enter final service charges according to the current policy.
11. Complete the service.
12. Verify the ticket completion snapshot.
13. Verify the ticket is permanently locked.
14. Verify inventory consumption.
15. Verify accounting entries.
16. Verify invoice eligibility.
17. Verify customer service history.
18. Verify customer notifications.
19. Verify dashboard updates.

Where supported, test:

- External purchase items.
- Explicit JSON items.
- Dynamic rider fitting measurements.
- Additional parts to inspect.
- Additional service notes.

Negative tests:

- Completion without mandatory inspection.
- Invalid technician assignment.
- Invalid status transition.
- Insufficient stock.
- Reopening a completed ticket.
- Editing a locked ticket.
- Duplicate completion requests.
- Concurrent completion requests.

All failed operations must preserve database consistency.

## 15. Appointment verification

Verify all 35 seeded appointments.

Test supported workflows:

- Appointment listing
- Customer and bicycle selection
- Upcoming appointments
- Appointment creation
- Rescheduling
- Cancellation
- Appointment-to-ticket conversion
- Appointment status history

Verify duplicate conversion prevention.

Verify that unsupported appointment functionality is marked as a gap rather than simulated.

## 16. Invoice verification

Verify all 120 existing paid TicketConsumption invoices.

Test:

- Invoice listing
- Invoice search
- Date filters
- Customer filters
- Invoice details
- Invoice item breakdown
- Customer snapshot
- Bicycle snapshot
- Service charges
- Parts charges
- GST calculations
- Discount calculations
- Invoice numbering
- Payment status
- Created-by actor

### Invoice generation tests

Generate invoices through valid workflows using:

- Admin
- Manager
- Technician

Verify that Technician-generated invoices cannot contain unauthorized discounts.

Test duplicate invoice generation and concurrent invoice requests.

Verify invoice numbering and sequence consistency.

Verify historical invoice snapshots after catalogue and customer details are updated.

### Invoice formats

Verify all implemented output formats:

- A4 PDF
- Thermal receipt
- Print layout
- Digital invoice view

For PDF output:

- Verify successful generation.
- Verify readable customer and bicycle information.
- Verify service and parts breakdown.
- Verify GST details.
- Verify totals.
- Verify branding.
- Verify page breaks.
- Verify long invoice item lists.
- Verify that PDF values match the stored invoice.

For thermal printing:

- Verify supported paper widths.
- Verify long product names.
- Verify alignment of quantities and amounts.
- Verify totals and GST breakdown.
- Verify print preview.

Do not claim physical printer compatibility without actual hardware testing.

Mark physical printing as pending when hardware is unavailable.

Do not invent invoice correction or refund functionality.

## 17. Payment verification

Verify existing invoice payment records.

Test:

- Cash payments
- UPI payments
- Full invoice payment
- Payment reference handling
- Payment status
- Invoice status
- Payment actor
- Payment timestamps

Negative tests:

- Duplicate payment
- Overpayment
- Negative payment
- Invalid payment method
- Payment against an invalid invoice
- Payment against an already paid invoice
- Concurrent payment requests

Respect the currently approved full-payment policy.

Do not introduce customer partial payments, refunds or invoice correction workflows without approval.

Verify payment accounting journals and invoice reconciliation.

## 18. Complete accounting verification

Verify that accounting functionality is restricted to authorized Admin users.

Inspect the actual chart of accounts, journal structure and posting rules.

Reconcile all financial source transactions against accounting records.

Verify:

- Accounts dashboard
- General Ledger
- Trial Balance
- Purchase Register
- Sales Register
- Stock Valuation
- Product Profitability
- Customer Dues
- Supplier Dues
- GST reports
- Expense reports
- Profit and Loss, where implemented

### Baseline reconciliation

Independently calculate:

Net sales = ₹220,149.00

Cost of goods sold = ₹81,610.05

Gross profit = ₹138,538.95

Workshop expenses = ₹613,500.00

Calculated net result = −₹474,961.05

Verify whether the implemented Profit and Loss calculation includes additional income, expenses or adjustments.

Document any legitimate differences.

Verify:

- Every journal balances.
- Trial balance debits equal credits.
- Inventory account agrees with stock valuation.
- Sales accounts agree with posted invoices.
- Purchase-related accounts agree with source transactions.
- Payment accounts agree with payment records.
- GST accounts agree with eligible tax transactions.
- Customer balances agree with invoice balances.
- Supplier balances agree with purchase and payment balances.
- WIP account agrees with unfinished and completed ticket workflows.

Do not treat a balanced trial balance alone as proof of accounting correctness.

### Profitable scenario

Using the disposable mutation database, generate a small, controlled set of valid transactions that produces a positive net result within an isolated reporting period.

Calculate expected revenue, COGS, expenses, GST and profit independently.

Do not modify historical baseline expenses or invoices.

### Loss-making scenario

Verify the existing six-month loss-making baseline.

Ensure negative financial results display correctly in the UI and exported reports.

### Zero-activity scenario

Verify a date range with no transactions.

Ensure reports display valid zero values and do not produce divide-by-zero errors, invalid percentages or misleading balances.

## 19. GST verification

Inspect actual tax calculation implementations.

Verify:

- Purchase GST-inclusive calculations.
- Purchase GST-exclusive calculations.
- Sales GST.
- Service GST.
- Custom GST percentages.
- Multiple GST rates within one invoice.
- Discounts and taxable value.
- Quantity-based tax calculations.
- Rounding.
- Invoice-level and line-level totals.
- Input GST.
- Output GST.
- Eligible input tax treatment.
- Net GST position.

Test scenarios where:

- Output GST exceeds eligible input GST.
- Eligible input GST exceeds output GST.
- Both are zero.

Verify accounting and report consistency.

Use configured application tax rates for software testing.

Do not certify statutory GST compliance or invent legally applicable tax rates.

Document any tax-policy decisions requiring client or accountant confirmation.

## 20. Financial report exports

Verify all implemented Excel and PDF export features.

For every supported report:

- Verify file generation.
- Verify file readability.
- Verify headers.
- Verify date range.
- Verify service centre filters.
- Verify row counts.
- Verify totals.
- Verify currency formatting.
- Verify negative values.
- Verify empty report handling.
- Verify access restrictions.

Compare exported values against UI values, API responses and independently calculated database values.

Do not report unsupported exports as implemented.

## 21. Customer portal verification

Verify the customer-facing dashboard using seeded customers.

Test:

- Customer identity isolation.
- Customer profile.
- Bicycle list.
- Service history.
- Active service status.
- Invoice history.
- Invoice access.
- Service reminders.
- Notifications.
- Feedback where supported.

Verify that one customer cannot access another customer's records by changing URL parameters or API identifiers.

### OTP and messaging restrictions

Customer OTP and external SMS/WhatsApp integration remain separately gated unless the latest approved implementation explicitly states otherwise.

Use only existing safe test authentication mechanisms or isolated provider mocks.

Do not:

- Send real OTP messages.
- Send real WhatsApp messages.
- Send real SMS.
- Send real emails.
- Introduce a production authentication bypass.

If customer portal authentication cannot be safely exercised, mark the affected browser tests BLOCKED and document the exact dependency.

## 22. Notifications and audit verification

Verify the 60 existing notifications and 40 audit logs.

Test applicable events:

- Ticket creation.
- Ticket status change.
- Service completion.
- Invoice availability.
- Service reminders.
- Catalogue changes.
- Purchase posting.
- Inventory changes.
- User actions.

Verify:

- Correct recipient.
- Correct entity reference.
- Correct actor.
- Correct timestamp.
- Duplicate prevention.
- Notification read/unread behaviour.
- Three-day service reminder policy.
- Audit history preservation.

Use safe in-portal or mocked mechanisms only.

## 23. Frontend responsiveness

Use Playwright or the existing supported browser automation framework.

Test representative viewport sizes:

| Device           | Viewport    |
| ---------------- | ----------- |
| Small mobile     | 360 × 800   |
| Mobile           | 390 × 844   |
| Tablet portrait  | 768 × 1024  |
| Tablet landscape | 1024 × 768  |
| Laptop           | 1366 × 768  |
| Desktop          | 1920 × 1080 |

Verify all major application routes.

Check:

- Sidebar and drawer navigation.
- Dashboard cards.
- Charts.
- Data tables.
- Pagination.
- Search fields.
- Dropdowns.
- Date pickers.
- Dialogs.
- Forms.
- Action buttons.
- Invoice previews.
- Financial reports.
- Customer portal.

Detect:

- Horizontal page overflow.
- Clipped buttons.
- Overlapping elements.
- Inaccessible actions.
- Broken dialogs.
- Incorrect table scrolling.
- Unreadable text.
- Layout shifts.
- Angular runtime errors.
- NG0100 errors.
- Unhandled promise rejections.

Capture screenshots for significant failures and representative successful layouts.

## 24. Performance and API efficiency

Measure actual application behaviour using the synthetic dataset.

Inspect:

- Initial page loading.
- Route navigation.
- Dashboard loading.
- Customer search.
- Bicycle search.
- Ticket filtering.
- Purchase loading.
- Invoice loading.
- Financial report generation.
- Cache hit behaviour.
- Cache invalidation after mutations.

Capture:

- API request count.
- Duplicate requests.
- HTTP response status.
- Response payload size.
- Response duration.
- Browser loading measurements.
- Relevant database query timings.

Use sanitized HAR captures where supported.

Verify:

- Server-side pagination.
- Bounded search/typeahead.
- Existing SessionCacheService behaviour.
- User identity cache isolation.
- Mutation-triggered cache invalidation.
- Absence of stale inventory and financial data.

Separate cold-cache and warm-cache measurements.

Do not invent performance measurements.

Do not claim production scalability from a dataset containing only 150 tickets.

## 25. Transaction safety and concurrency

Perform controlled tests in the disposable mutation environment.

Verify:

- Concurrent purchase posting.
- Concurrent ticket completion.
- Concurrent stock consumption.
- Concurrent invoice generation.
- Concurrent payment recording.
- Duplicate request submission.
- Database transaction rollback.
- Foreign key protection.
- Unique constraint protection.
- Completed ticket locking.
- Inventory negative-stock prevention.
- Financial journal atomicity.

After each failed transaction, verify that no partial inventory, invoice, payment or accounting records remain.

## 26. Backend and frontend regression suites

Run the complete existing backend xUnit suite.

Run the complete existing Angular Vitest suite.

Run the Angular production build.

Run the .NET build.

Record:

- Total tests.
- Passed tests.
- Failed tests.
- Skipped tests.
- Build warnings.
- Build errors.
- Runtime errors.

Identify pre-existing failures separately from newly discovered failures.

Add UAT automation scripts and test cases where necessary within the approved test-only scope.

Do not modify existing tests merely to hide defects.

Do not weaken assertions or skip failing tests to obtain a GO verdict.

## 27. Defect classification and remediation boundaries

Classify defects as:

### P0 — Critical

- Unauthorized data access.
- Financial corruption.
- Negative inventory.
- Data loss.
- Duplicate financial transactions.
- Broken accounting integrity.

### P1 — High

- Core workshop workflow failure.
- Incorrect invoice or GST calculation.
- Incorrect stock valuation.
- Broken customer or bicycle relationships.
- Major authorization failure.
- Incorrect financial reports.

### P2 — Medium

- Incorrect filters.
- Stale cache.
- Responsive UI defects.
- Incomplete validation.
- Non-critical integration problems.

### P3 — Low

- Minor visual issues.
- Formatting inconsistencies.
- Non-blocking usability improvements.

For every defect, provide:

- Reproduction steps.
- Expected behaviour.
- Actual behaviour.
- Evidence.
- Affected files.
- Affected database objects.
- Root cause, where verified.
- Proposed correction.
- Regression test requirements.
- Release impact.

Do not implement business-logic changes during this phase.

Do not introduce database migrations.

Do not modify production application files to force UAT success.

Prepare a separate remediation implementation plan for approval.

## 28. Required deliverables

Create a dedicated directory:

dbcreation/test-data/uat-verification/

Generate:

- 00-UAT-EXECUTION-PLAN.md
- 01-BASELINE-VERIFICATION.md
- 02-ENDPOINT-COVERAGE-MATRIX.md
- 03-ROLE-AUTHORIZATION-MATRIX.md
- 04-FUNCTIONAL-UAT-RESULTS.md
- 05-FINANCIAL-RECONCILIATION.md
- 06-INVENTORY-RECONCILIATION.md
- 07-GST-VERIFICATION.md
- 08-INVOICE-AND-PRINT-VERIFICATION.md
- 09-CUSTOMER-PORTAL-VERIFICATION.md
- 10-RESPONSIVE-UI-VERIFICATION.md
- 11-PERFORMANCE-AND-API-ANALYSIS.md
- 12-TRANSACTION-AND-CONCURRENCY-TESTS.md
- 13-SUPPLIER-PAYMENT-GAP-ANALYSIS.md
- 14-DEFECT-REGISTER.md
- 15-REGRESSION-TEST-RESULTS.md
- 16-REMEDIATION-IMPLEMENTATION-PLAN.md
- 17-FINAL-UAT-AND-RELEASE-READINESS.md

Also create appropriate subdirectories for:

- SQL verification queries.
- Playwright test scripts.
- Sanitized API evidence.
- Screenshots.
- Sanitized HAR captures.
- Generated test invoices.
- Generated report exports.

Reuse existing project testing conventions where appropriate.

## 29. Mandatory master roadmap maintenance

Read the existing:

implementation-prompts/IMPLEMENTATION-ROADMAP.md

Preserve all existing baseline plans and previous execution history.

Append a dated execution entry containing:

- Phase name.
- Approved scope.
- Dataset baseline.
- Environment configuration.
- Actual work completed.
- Files created or modified.
- Test execution results.
- Financial reconciliation results.
- Browser verification results.
- Discovered defects.
- Blockers.
- Decisions requiring approval.
- Unsupported scenarios.
- Final readiness verdicts.
- Recommended next action.

Verify the roadmap update and report its exact path.

## 30. Safety boundaries

Strictly prohibited:

- Neon access.
- Production database access.
- Production migrations.
- Production data modification.
- Production schema modification.
- Unapproved business-logic changes.
- Disabling triggers.
- Disabling database constraints.
- Removing security protections.
- Real SMS delivery.
- Real WhatsApp delivery.
- Real email delivery.
- Credential exposure.
- Git commits.
- Git pushes.
- Deployments.

All mutation and concurrency tests must execute only against the disposable local UAT mutation database.

Preserve the original verified synthetic dataset.

## 31. Final release-readiness certification

Provide separate verdicts for:

- Database integrity.
- Backend API integration.
- Angular frontend integration.
- Authentication.
- Role authorization.
- Customer management.
- Bicycle management.
- Service catalogue.
- Parts catalogue.
- Purchases.
- Inventory.
- Service ticket lifecycle.
- Invoice generation.
- Payments.
- GST calculation.
- Accounting.
- Financial reports.
- Report exports.
- Customer portal.
- Notifications.
- Responsive UI.
- Performance.
- Transaction safety.
- Regression testing.
- Production deployment readiness.

Use:

- GO
- CONDITIONAL GO
- NO-GO
- BLOCKED
- NOT APPLICABLE

Every verdict must include supporting evidence.

Any unresolved P0 or P1 defect affecting an essential workflow must prevent an unconditional release GO.

Do not certify unsupported or unverified functionality.

Production deployment remains separately gated.

## 32. Mandatory stopping point

After completing UAT, financial reconciliation, defect analysis and roadmap maintenance:

1. Present the complete execution summary.
2. Present the final verdict matrix.
3. Present the defect register.
4. Present the supplier payment gap analysis.
5. Present the proposed remediation sequence.
6. Identify all decisions requiring user approval.
7. Stop and wait for further instructions.

Do not begin remediation implementation, production migration or deployment.

Begin by inspecting the current workspace, approved specifications, roadmap and synthetic dataset verification documents.
