# Launch 07 — FreeWheel Factory Client UAT Checklist

**Version:** Phase 1 Website Launch (Launch 07 Candidate)  
**Prepared:** 27 December 2026 (IST)  
**Target Launch Date:** 01 January 2027 (IST) — *does not override release gates*  
**Status:** **PENDING CLIENT SIGN-OFF** (Engineering pre-checks executed separately; actual client results below must be filled in by the client/tester.)

---

## 1. Safe Local Demonstration Instructions

- Run ONLY against an isolated local stack (disposable PostgreSQL 16 + `.NET 10` API + React + Angular SCMS with synthetic data).
- **Never** connect UAT to Neon production.
- **Never** send real SMS, WhatsApp, email, or phone calls during UAT unless separately approved in writing.
- Intercept external `wa.me` / `tel:` targets or inspect link previews only.

---

## 2. Client UAT Scenarios (`UAT-01` – `UAT-16`)

| Case | Role / Person | Scenario & Expected Result | Actual Result | Status | Issue ID | Tester / Date | Retest |
|---|---|---|---|---|---|---|---|
| **UAT-01** | Public Visitor | Open Home & Services on desktop/tablet/mobile. Confirm brand design, logo, hero, fallbacks, and that deferred routes (`/shop`, `/customization`, `/manufacturing`, `/client`) redirect cleanly to Home. *(Real photos flagged pending `D09`.)* | | NOT RUN | | | |
| **UAT-02** | Public Visitor | Click Book a Service hero CTA and service category CTAs. Confirm `?service=brake` preselects `srv-04` and all 17 service packages (`srv-01`–`srv-17`) are selectable. | | NOT RUN | | | |
| **UAT-03** | Public Visitor | Submit a full guest booking (all required + optional fields) with exact future date/time (`IST`), no login/OTP. Expect safe `Pending confirmation` receipt and server-generated `FWF-YYYYMMDD-XXXX` reference. | | NOT RUN | | | |
| **UAT-04** | Public Visitor | Submit a minimal booking with email, address, model, and notes blank. Confirm accepted. Verify missing required fields and past IST time are rejected with clear messages. | | NOT RUN | | | |
| **UAT-05** | Public Visitor | Verify rapid clicks / uncertain retry guidance reuses the same logical request without creating duplicates; receipt remains accurate. | | NOT RUN | | | |
| **UAT-06** | Public Visitor | After verified booking receipt, confirm WhatsApp click-to-chat opens/attempts with configured business number, reference, package, and IST preference (no guest PII). Confirm fallback **Open WhatsApp** button works and customer must press **Send**. *(Real external sending NOT TESTED without authorization.)* | | NOT RUN | | | |
| **UAT-07** | Admin / Manager / Technician | With staff logged into SCMS, create a new website booking. Connected same-center staff receive a live bell/toast alert; Admin/Manager see reference & link, Technician sees generic alert only. Offline/reloading staff do not get replayed alerts, but queue retains saved booking. | | NOT RUN | | | |
| **UAT-08** | Admin / Manager | Open **Service Bookings**. Confirm `Pending` is default, all 6 effective-status summary cards (`Pending`, `Confirmed`, `In Progress`, `Completed`, `Cancelled`, `All Requests`) match actual bookings accurately, and search/date/paging/filters work. | | NOT RUN | | | |
| **UAT-09** | Admin / Manager | Open dedicated booking detail page (`/service-bookings/:id`). Verify contact, bicycle, service snapshot, requested vs agreed IST schedule, immutable history, and manual **Call Customer** / **WhatsApp Customer** buttons (no auto-send). | | NOT RUN | | | |
| **UAT-10** | Admin / Manager | Manually confirm a Pending booking and cancel another with a mandatory nonblank reason (`<= 500` chars). Confirm history and effective summary cards update. | | NOT RUN | | | |
| **UAT-11** | Admin / Manager | Use existing **Register Customer** / **Register Bicycle** screens from booking detail and explicitly link verified records. Confirm zero automatic entity creation and respected role boundaries. | | NOT RUN | | | |
| **UAT-12** | Admin / Manager | Simulate bicycle arrival: manually create a service ticket via existing intake, link to booking, advance ticket through `In Progress` and `Completed`, confirm booking effective status and summary cards update accordingly. | | NOT RUN | | | |
| **UAT-13** | All Staff Roles | Verify existing SCMS navigation, dashboard, customers, bicycles, tickets, billing, accounts, and center/role restrictions remain unaffected. | | NOT RUN | | | |
| **UAT-14** | Admin / Manager / Public | Test lost connection/reload, bell session reset, optional sound default OFF / opt-in toggle, popup blocker fallback, and safe error messages without false confirmation. | | NOT RUN | | | |
| **UAT-15** | Client / Owner | Replace safe blueprint fallbacks with approved, rights-confirmed workshop/bicycle photographs across all 20 slots and verify desktop/mobile rendering. | | BLOCKED (Assets Pending `D09`) | | | |
| **UAT-16** | Client / Owner | Confirm acceptance of: (a) live-only best-effort SignalR alerts with no offline replay, (b) single-instance SignalR assumption, (c) manual customer WhatsApp **Send** & differing sender account, (d) no automatic confirmation. | | NOT RUN | | | |

---

## 3. Defect Register

| Issue ID | Severity | Description / Steps | Requirement | Owner | Fix / Retest | Remaining Risk |
|---|---|---|---|---|---|---|
| *(None open from engineering verification — add any client UAT findings here.)* | — | — | — | — | — | — |

---

## 4. Client & Owner Sign-Off Block *(Blank — Do Not Self-Approve)*

- **Client / UAT Tester Name & Role:** _______________________________
- **Actual Test Date (IST) / Build Version:** _______________________________
- **Cases Covered:** _______________________________
- **Decision:** `[ ] ACCEPTED`  `[ ] ACCEPTED WITH CONDITIONS`  `[ ] REJECTED`
- **Photography (`D09`) Status:** `[ ] APPROVED`  `[ ] PENDING ASSETS`
- **Live-Only Alerts & Manual WhatsApp Limitations Acknowledged:** `[ ] YES`  `[ ] NO`
- **Unresolved Defects / Accepted Risks:** _______________________________
- **Client Signature:** _______________________________
- **Project Owner Approval:** _______________________________
- **Next Authorized Action:** _______________________________
