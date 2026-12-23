-- =============================================================================
-- 23-PRODUCTION-DEMO-CLEANUP.sql
-- Trigger-respecting partial cleanup for mutable demo rows ONLY.
--
-- IMPORTANT ARCHITECTURAL FINDING:
-- The production schema enforces 19 BEFORE DELETE immutability triggers on:
--   Appointments, AppointmentStatusHistory, CustomerProfiles, Cycles, Expenses,
--   InventoryTransactions, InvoiceItems, Invoices, JournalEntries,
--   JournalEntryLines, PaymentRefunds, Payments, PurchaseItems, Purchases,
--   ServiceHistory, TicketAdvances, TicketParts (locked), Tickets,
--   TicketServices (locked), TicketStatusHistory, and Users.
--
-- Because disabling triggers is strictly prohibited, an in-place SQL DELETE
-- CANNOT remove immutable financial, inventory, ticket, customer, or user rows.
--
-- TO FULLY REMOVE DEMO DATA AFTER THE CLIENT DEMONSTRATION WITHOUT VIOLATING
-- IMMUTABILITY TRIGGERS:
--   Restore the verified pre-demo backup into Neon (or reset to a pre-demo
--   Neon snapshot/branch):
--     Backup file: /Users/shyamsv/.gemini/antigravity/backups/neon_prod_pre_demo_20261223.dump
--     SHA-256:     061a8ff97db13f03a89d71274f93eb1e57d4f204d2a806e6b38f6df25720f63d
--
-- The SQL below safely removes ONLY the mutable/unlocked demo child records
-- without touching any existing production records or disabling any triggers.
-- =============================================================================

BEGIN;

-- 1. Mutable notification, feedback, and audit records belonging to demo dataset
DELETE FROM public.NotificationLogs
WHERE Recipient = 'in-portal' AND BodyPreview LIKE '%In-portal notification record%';

DELETE FROM public.TicketFeedback
WHERE TicketId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');

DELETE FROM public.AuditLogs
WHERE RecordId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');

-- 2. Mutable ticket child rows on UNLOCKED, non-terminal (active) demo tickets
DELETE FROM public.TicketPartReservationEvents
WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);

DELETE FROM public.TicketParts
WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);

DELETE FROM public.TicketServices
WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);

DELETE FROM public.TicketNotes
WHERE TicketId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');

-- 3. Mutable customer addresses & staff mappings (preserving all existing production rows)
DELETE FROM public.CustomerAddresses
WHERE CustomerId IN (SELECT Id FROM public.CustomerProfiles WHERE CustomerCode LIKE 'CUST-SEED-%');

DELETE FROM public.UserGroups
WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');

DELETE FROM public.UserServiceCenters
WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');

DELETE FROM public.UserRoles
WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');

COMMIT;
