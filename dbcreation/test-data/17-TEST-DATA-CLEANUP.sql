-- =============================================================================
-- 17-TEST-DATA-CLEANUP.sql
-- Safe seed-only cleanup respecting ALL triggers & constraints (never disables triggers).
-- NOTE: Immutable financial/audit tables (Payments, Locked Invoices/InvoiceItems,
-- JournalEntries, JournalEntryLines, InventoryTransactions, Expenses, Posted
-- Purchases/PurchaseItems, ServiceHistory, Tickets, Cycles, CustomerProfiles, Users)
-- are protected by BEFORE DELETE immutability triggers. To fully reset a
-- disposable local test DB without disabling triggers, drop & recreate the DB.
-- =============================================================================

BEGIN;

-- 1. Mutable notification, feedback, and audit records belonging to seed dataset
DELETE FROM public.NotificationLogs WHERE Recipient = 'in-portal' AND BodyPreview LIKE '%In-portal notification record%';
DELETE FROM public.TicketFeedback WHERE TicketId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');
DELETE FROM public.AuditLogs WHERE RecordId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');

-- 2. Mutable ticket child rows on UNLOCKED, non-terminal (active) seeded tickets
DELETE FROM public.TicketPartReservationEvents WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);
DELETE FROM public.TicketParts WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);
DELETE FROM public.TicketServices WHERE TicketId IN (
    SELECT t.Id FROM public.Tickets t JOIN public.Statuses s ON s.Id = t.StatusId
    WHERE t.TicketNumber LIKE 'TKT-SEED-%' AND t.IsLocked = FALSE AND s.IsTerminal = FALSE
);
DELETE FROM public.TicketNotes WHERE TicketId IN (SELECT Id FROM public.Tickets WHERE TicketNumber LIKE 'TKT-SEED-%');

-- 3. Mutable customer addresses & staff mappings (preserving non-seed records)
DELETE FROM public.CustomerAddresses WHERE CustomerId IN (SELECT Id FROM public.CustomerProfiles WHERE CustomerCode LIKE 'CUST-SEED-%');
DELETE FROM public.UserGroups WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');
DELETE FROM public.UserServiceCenters WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');
DELETE FROM public.UserRoles WHERE UserId IN (SELECT Id FROM public.Users WHERE Email LIKE 'seed.%@example.com');

COMMIT;
