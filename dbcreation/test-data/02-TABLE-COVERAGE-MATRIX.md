# 02 — Complete 60-Table Coverage Matrix

Every public base table (`60` total) in the effective schema (`Revision_6.3.1` + `20261214_01`–`20261220_02`) is accounted for below.

| # | Table | Classification | Purpose | Dependencies | Existing Seed | Proposed Seed | Method | Reason |
| :-: | :--- | :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| 1 | `schemaversions` | System-managed | Tracks applied migrations & SHA-256 | None | 12 | 0 | Preserved | Never fabricate migration history |
| 2 | `applicationsettings` | Reference | System configuration key/values | None | 6 | 0 | Preserved | Already seeded by schema |
| 3 | `roles` | Reference | RBAC roles (`Admin`, `Manager`, `Technician`, `Employee`, `Customer`) | None | 5 | 0 | Preserved | Do not alter RBAC roles |
| 4 | `servicecenters` | Master | Workshop locations (`MAIN`) | None | 1 | 0 | Reuse `MAIN` | Reuse existing central workshop |
| 5 | `statuses` | Reference | Ticket workflow statuses (9) | None | 9 | 0 | Preserved | Canonical workflow statuses |
| 6 | `priorities` | Reference | Ticket priority levels (4) | None | 4 | 0 | Preserved | Canonical priorities |
| 7 | `groups` | Reference | Staff functional groups (4) | None | 4 | 0 | Preserved | Canonical staff groups |
| 8 | `accounts` | Reference | Chart of Accounts (19 system accounts) | `accounts` | 19 | 0 | Preserved | 19 protected system accounts |
| 9 | `expensecategories` | Reference | Expense categories (6) | `accounts` | 6 | 0 | Preserved | Already seeded by `20261218_03` |
| 10 | `servicecategories` | Reference | Service catalogue categories (5) | None | 5 | 0 | Preserved | Reuse existing 5 categories |
| 11 | `demorequeststatuses` | Reference | Demo request statuses (6) | None | 6 | 0 | Preserved | Reference only |
| 12 | `users` | Security / Master | Staff user accounts | None | 0+ | 8 | Direct SQL (`06`) | 1 Admin, 2 Managers, 5 Technicians |
| 13 | `employeeprofiles` | Master | Staff HR/designation details | `users` | 0+ | 8 (trigger) | Trigger + SQL `UPDATE` (`06`) | Auto-created by `trg_auto_create_employee_profile` |
| 14 | `userroles` | Security / Master | User-to-Role mapping | `users`, `roles` | 0+ | 8 | Direct SQL (`06`) | Assigns Admin/Manager/Technician |
| 15 | `userservicecenters` | Master | Staff-to-ServiceCenter scoping | `users`, `servicecenters` | 0+ | 8 | Direct SQL (`06`) | Scopes staff to `MAIN` |
| 16 | `usergroups` | Master | Staff-to-Group mapping | `users`, `groups` | 0+ | 5 | Direct SQL (`06`) | Maps technicians to workshop groups |
| 17 | `usertokens` | Security-sensitive | Password reset/activation tokens | `users` | 0 | 0 | Empty | Never seed active auth tokens |
| 18 | `usersessions` | Security-sensitive | Active JWT/refresh sessions | `users` | 0 | 0 | Empty | Never seed active sessions |
| 19 | `loginhistory` | Security / Audit | Login audit trail | `users` | 0 | 0 | Empty | Populated only by real auth events |
| 20 | `services` | Master | Service catalogue items | `servicecategories` | 5 | 30 (35 total) | Direct SQL (`06`) | Reuse 5 + add 30 realistic services |
| 21 | `products` | Master | Parts & consumables with SKU/HSN | None | 5 | 55 (60 total) | Direct SQL (`06`) | Reuse 5 + add 55 parts (varying GST) |
| 22 | `suppliers` | Master | Vendor master records | `users` | 0 | 8 | Direct SQL (`08`) | 8 realistic TN/Indian cycle suppliers |
| 23 | `customerprofiles` | Master | Customer directory | `users` | 0 | 10 | Direct SQL (`07`) | Exactly 10 fictional customers |
| 24 | `customeraddresses` | Master | Customer delivery/home addresses | `customerprofiles` | 0 | 10 | Direct SQL (`07`) | 1 address per customer |
| 25 | `customerotpchallenges` | Security-sensitive | Portal OTP challenges | `customerprofiles` | 0 | 0 | Empty | OTP/customer login postponed |
| 26 | `cycles` | Master | Customer bicycles | `customerprofiles` | 0 | 25 | Direct SQL (`07`) | 5×2 + 5×3 = 25 bicycles |
| 27 | `cycleownershiphistory` | Audit | Bicycle ownership transfer log | `cycles`, `customerprofiles` | 0 | 0 | Empty | No ownership transfers in fixture |
| 28 | `purchases` | Transactional | Supplier purchase headers | `servicecenters`, `suppliers`, `users` | 0 | 35 | Direct SQL (`08`) | 35 Posted full-paid purchases (incl. anonymous) |
| 29 | `purchaseitems` | Transactional | Purchase line items & cost snapshots | `purchases`, `products` | 0 | ~90 | Direct SQL (`08`) | Multi-line, repeat WAC, inclusive/exclusive GST |
| 30 | `purchasepayments` | Financial | Supplier full-payment records | `purchases`, `users` | 0 | 35 | Direct SQL (`08`) | Cash/UPI full settlement per posted purchase |
| 31 | `inventorytransactions` | Financial / Ledger | Immutable stock movement ledger | `servicecenters`, `products`, `purchases`, `tickets` | 0 | ~290 | Direct SQL (`09`, `11`) | Receipts + Ticket consumption; triggers update `ServiceCenterInventory` |
| 32 | `servicecenterinventory` | Operational / Derived | On-hand, reserved, WAC, valuation | `servicecenters`, `products` | 0 | ~56 | Trigger + SQL (`09`, `11`) | Trigger-updated qty + WAC/valuation + 4 out-of-stock |
| 33 | `stocktransfers` | Operational | Inter-center stock transfers | `servicecenters` | 0 | 0 | Empty | Single active center (`MAIN`) |
| 34 | `stocktransferitems` | Operational | Inter-center transfer lines | `stocktransfers`, `products` | 0 | 0 | Empty | Single active center (`MAIN`) |
| 35 | `appointments` | Operational | Scheduled workshop appointments | `customerprofiles`, `cycles`, `servicecenters`, `tickets` | 0 | 35 | Direct SQL (`10`) | Booked, Confirmed, TicketCreated, Completed, Cancelled, NoShow |
| 36 | `appointmentstatushistory` | Derived / Audit | Appointment status audit | `appointments` | 0 | ~70 (trigger) | Trigger (`10`) | Auto-created by `trg_auto_log_appointment_history` |
| 37 | `tickets` | Operational | Workshop service tickets | `customerprofiles`, `cycles`, `servicecenters`, `statuses`, `priorities`, `users`, `appointments` | 0 | 150 | Direct SQL (`11`) | 6 per bicycle across 6 months (120 Completed, 30 Active/Cancelled) |
| 38 | `ticketassignments` | Derived / Audit | Technician assignment log | `tickets`, `users` | 0 | ~150 (trigger) | Trigger (`11`) | Auto-created by `trg_sync_primary_assignee_to_assignment` |
| 39 | `ticketstatushistory` | Derived / Audit | Ticket status transition log | `tickets`, `statuses` | 0 | ~300 (trigger) | Trigger (`11`) | Auto-created by `trg_auto_log_ticket_status_history` |
| 40 | `ticketservices` | Operational | Catalogue services per ticket | `tickets`, `services` | 0 | ~240 | Direct SQL (`11`) | 1–2 services per ticket |
| 41 | `ticketparts` | Operational | Parts reserved/used per ticket | `tickets`, `products` | 0 | ~200 | Direct SQL (`11`) | Used (`Completed`) + Reserved (`In Progress`) |
| 42 | `ticketpartreservationevents` | Audit | Reservation delta events | `ticketparts`, `tickets`, `servicecenters`, `products` | 0 | ~200 | Direct SQL (`11`) | `Reserved` / `ReleasedOnCancel` |
| 43 | `ticketpartusageevents` | Financial / Audit | Technician confirmed usage & WIP journal link | `ticketparts`, `tickets`, `inventorytransactions`, `journalentries` | 0 | ~180 | Direct SQL (`11`) | Links physical deduction to WIP `1250` |
| 44 | `ticketnotes` | Operational | Complaints, diagnosis, tech notes | `tickets`, `users` | 0 | 150 | Direct SQL (`11`) | Realistic workshop notes |
| 45 | `ticketadvances` | Financial | Pre-invoice customer advances | `tickets`, `users` | 0 | 0 | Empty | Full settlement at invoice used |
| 46 | `ticketfeedback` | Operational | Customer post-service ratings | `tickets`, `customerprofiles` | 0 | 30 | Direct SQL (`14`) | Ratings on completed tickets |
| 47 | `attachments` | Operational | Photos/docs on tickets/cycles | `tickets`, `cycles` | 0 | 0 | Empty | No binary file objects in SQL seed |
| 48 | `servicehistory` | Derived / Audit | Immutable completed service history | `tickets`, `cycles`, `customerprofiles` | 0 | 120 | Direct SQL (`11`) | 1 per completed ticket |
| 49 | `servicecenterinvoicesequences` | System-managed | Per-center FY invoice counter | `servicecenters` | 0 | 1 | Direct SQL (`12`) | `MAIN` sequence synced to `120` |
| 50 | `invoices` | Financial | Customer invoices (`TicketConsumption`) | `tickets`, `servicecenters`, `customerprofiles` | 0 | 120 | Direct SQL (`12`) | 1 per completed ticket (Admin/Mgr discounts + Tech no-discount) |
| 51 | `invoiceitems` | Financial | Immutable invoice line snapshots | `invoices`, `services`, `products` | 0 | ~420 | Direct SQL (`12`) | Services + Parts with GST & COGS snapshots |
| 52 | `invoiceitemconsumptionlinks` | Financial | Links `InvoiceItems` to `TicketPartUsageEvents` | `invoices`, `invoiceitems`, `ticketpartusageevents`, `journalentries` | 0 | ~180 | Direct SQL (`12`) | Reconciles COGS (`Dr 5100 / Cr 1250`) |
| 53 | `payments` | Financial | Customer Cash/UPI settlements | `invoices`, `users` | 0 | 120 | Direct SQL (`12`) | Full Cash/UPI payment per issued invoice |
| 54 | `paymentrefunds` | Reserved | Refund records | `payments` | 0 | 0 | Empty | Refunds policy deferred (`PD-05`) |
| 55 | `expenses` | Financial | Workshop operating expenses | `servicecenters`, `expensecategories`, `journalentries` | 0 | 36 | Direct SQL (`13`) | 6 months of rent, wages, utilities, tools |
| 56 | `journalentries` | Financial | Double-entry journal headers | `servicecenters`, `users` | 0 | ~391 | Direct SQL (`08`,`11`,`12`,`13`) | Purchase, WIP, Revenue, COGS, Payment, Expense |
| 57 | `journalentrylines` | Financial | Balanced debit/credit lines | `journalentries`, `accounts` | 0 | ~1050 | Direct SQL (`08`,`11`,`12`,`13`) | Every journal balanced (`TotalDebit = TotalCredit`) |
| 58 | `notificationlogs` | Operational | In-portal notifications & 3-day reminders | `customerprofiles`, `tickets` | 0 | 60 | Direct SQL (`14`) | `PushNotification` / in-portal only; no real SMS/WA |
| 59 | `auditlogs` | Audit | Entity action audit trail | `users` | 0 | 40 | Direct SQL (`14`) | Representative Admin/Manager/Tech actions |
| 60 | `demorequests` | Reserved | Public website demo requests | `demorequeststatuses` | 0 | 0 | Empty | Not part of workshop operations |
