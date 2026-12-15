-- =============================================================================
-- Cycle Maintenance Platform – Complete PostgreSQL Database Schema Proposal
-- Target: Neon PostgreSQL (Free Tier) / PostgreSQL 15+
-- Revision: 5 (Finalization Decisions Incorporated)
-- Mode: PROPOSAL ONLY (Do not execute without explicit user approval)
-- =============================================================================

-- Enable standard cryptographic extension for UUID generation
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- =============================================================================
-- MODULE 1: INDEPENDENT LOOKUPS & REFERENCE DATA
-- =============================================================================

-- Table: Roles (1/42)
-- Description: System roles for role-based authorization.
CREATE TABLE IF NOT EXISTS Roles (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(50) NOT NULL UNIQUE,
    Description VARCHAR(255) NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE Roles IS 'Role definitions for FastEndpoints / ASP.NET Core authorization.';


-- Table: Groups (2/42)
-- Description: Functional employee work groups (e.g., Mechanics, Inspection, Delivery).
CREATE TABLE IF NOT EXISTS Groups (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(100) NOT NULL UNIQUE,
    Description VARCHAR(255) NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE Groups IS 'Operational employee groups for workshop departments.';


-- Table: Statuses (3/42)
-- Description: Lookup of bicycle maintenance ticket statuses with exact UUIDs for existing codebase compatibility.
CREATE TABLE IF NOT EXISTS Statuses (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(50) NOT NULL UNIQUE,
    Description VARCHAR(255) NULL,
    DisplayOrder INT NOT NULL DEFAULT 0,
    IsTerminal BOOLEAN NOT NULL DEFAULT FALSE,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE
);

COMMENT ON TABLE Statuses IS 'Ticket lifecycle statuses. Pre-seeded with existing hardcoded UUIDs for 100% backward compatibility.';


-- Table: Priorities (4/42)
-- Description: Urgency levels (Low, Medium, High, Urgent).
CREATE TABLE IF NOT EXISTS Priorities (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(50) NOT NULL UNIQUE,
    DisplayOrder INT NOT NULL DEFAULT 0,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE
);


-- Table: ServiceCategories (5/42)
-- Description: Grouping for service catalog (e.g. Periodic Maintenance, Overhaul, Brake Service).
CREATE TABLE IF NOT EXISTS ServiceCategories (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(100) NOT NULL UNIQUE,
    Description TEXT NULL,
    DisplayOrder INT NOT NULL DEFAULT 0,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- Table: DemoRequestStatuses (6/42)
-- Description: Dedicated lifecycle statuses for marketing demo requests, isolated from service ticket statuses.
CREATE TABLE IF NOT EXISTS DemoRequestStatuses (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Code VARCHAR(50) NOT NULL UNIQUE,
    Name VARCHAR(100) NOT NULL UNIQUE,
    Description VARCHAR(255) NULL,
    DisplayOrder INT NOT NULL DEFAULT 0,
    IsTerminal BOOLEAN NOT NULL DEFAULT FALSE,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE DemoRequestStatuses IS 'Dedicated lead lifecycle statuses for marketing and demo requests.';


-- =============================================================================
-- MODULE 2: USERS, AUTHENTICATION & ACCESS CONTROL
-- =============================================================================

-- Table: Users (7/42)
-- Description: Central authentication identity for staff and customers.
CREATE TABLE IF NOT EXISTS Users (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Email VARCHAR(255) NULL,
    PhoneNumber VARCHAR(20) NOT NULL,
    PasswordHash TEXT NULL,
    FirstName VARCHAR(100) NOT NULL,
    LastName VARCHAR(100) NULL,
    UserType VARCHAR(50) NOT NULL DEFAULT 'Staff' CHECK (UserType IN ('Staff', 'Customer', 'SystemAdmin')),
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    EmailVerifiedAt TIMESTAMPTZ NULL,
    PhoneVerifiedAt TIMESTAMPTZ NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    DeletedAt TIMESTAMPTZ NULL,
    -- Email is mandatory for staff accounts
    CONSTRAINT chk_users_staff_email CHECK (UserType <> 'Staff' OR Email IS NOT NULL)
);

COMMENT ON TABLE Users IS 'Core user identities and authentication credentials for both workshop staff and self-registered customers.';
COMMENT ON COLUMN Users.PasswordHash IS 'Argon2id password hash string formatted self-describing string.';
COMMENT ON COLUMN Users.DeletedAt IS 'Soft delete timestamp. If populated, the user is logically deleted; authentication and active-user queries must exclude this row.';

-- Physical deletion is prohibited. Retain the identity row for historical ticket, invoice, audit, and assignment references.
CREATE OR REPLACE FUNCTION trg_prevent_user_hard_delete()
RETURNS TRIGGER AS $$
BEGIN
    RAISE EXCEPTION 'Users cannot be physically deleted. Set DeletedAt and IsActive = FALSE instead.';
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_prevent_user_hard_delete_trigger
BEFORE DELETE ON Users
FOR EACH ROW EXECUTE FUNCTION trg_prevent_user_hard_delete();

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email_unique 
    ON Users (LOWER(TRIM(Email))) 
    WHERE Email IS NOT NULL AND DeletedAt IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_phone_unique 
    ON Users (TRIM(PhoneNumber)) 
    WHERE DeletedAt IS NULL;

CREATE INDEX IF NOT EXISTS idx_users_isactive ON Users (IsActive) WHERE DeletedAt IS NULL;


-- Table: ApplicationSettings (8/42)
-- Description: Non-sensitive business settings (operating hours, default GST rates, booking slots).
CREATE TABLE IF NOT EXISTS ApplicationSettings (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    SettingKey VARCHAR(100) NOT NULL UNIQUE,
    SettingValue TEXT NOT NULL,
    DataType VARCHAR(50) NOT NULL DEFAULT 'String' CHECK (DataType IN ('String', 'Boolean', 'Integer', 'Decimal', 'Json')),
    Category VARCHAR(100) NOT NULL DEFAULT 'General',
    Description TEXT NULL,
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedByUserId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL
);


-- Table: EmployeeProfiles (9/42)
-- Description: Additional employment details for staff members linked 1:1 to Users.
CREATE TABLE IF NOT EXISTS EmployeeProfiles (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL UNIQUE REFERENCES Users(Id) ON DELETE CASCADE,
    EmployeeCode VARCHAR(50) NULL UNIQUE,
    JobTitle VARCHAR(100) NULL,
    Department VARCHAR(100) NULL,
    EmergencyContactPhone VARCHAR(20) NULL,
    DateOfJoining DATE NULL,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE EmployeeProfiles IS 'Staff-specific metadata linked 1:1 with Users.';

-- Trigger Function: Automatically provision EmployeeProfiles for Staff and SystemAdmin accounts
CREATE OR REPLACE FUNCTION trg_auto_create_employee_profile()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.UserType IN ('Staff', 'SystemAdmin') AND NEW.DeletedAt IS NULL THEN
        INSERT INTO EmployeeProfiles (UserId, CreatedAt)
        VALUES (NEW.Id, NOW())
        ON CONFLICT (UserId) DO NOTHING;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_auto_create_employee_profile_trigger
AFTER INSERT ON Users
FOR EACH ROW EXECUTE FUNCTION trg_auto_create_employee_profile();


-- Table: UserRoles (10/42)
-- Description: Many-to-many junction mapping users to roles.
CREATE TABLE IF NOT EXISTS UserRoles (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    RoleId UUID NOT NULL REFERENCES Roles(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (UserId, RoleId)
);

CREATE INDEX IF NOT EXISTS idx_userroles_userid ON UserRoles(UserId);
CREATE INDEX IF NOT EXISTS idx_userroles_roleid ON UserRoles(RoleId);


-- Table: UserGroups (11/42)
-- Description: Many-to-many junction mapping users to groups.
CREATE TABLE IF NOT EXISTS UserGroups (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    GroupId UUID NOT NULL REFERENCES Groups(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (UserId, GroupId)
);

CREATE INDEX IF NOT EXISTS idx_usergroups_userid ON UserGroups(UserId);
CREATE INDEX IF NOT EXISTS idx_usergroups_groupid ON UserGroups(GroupId);


-- Table: ServiceCenters (12/42)
-- Description: Physical workshop facilities, contact info, and tax registration.
CREATE TABLE IF NOT EXISTS ServiceCenters (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Code VARCHAR(20) NOT NULL UNIQUE,
    Name VARCHAR(150) NOT NULL,
    Address TEXT NOT NULL,
    City VARCHAR(100) NOT NULL,
    State VARCHAR(100) NOT NULL,
    PostalCode VARCHAR(20) NOT NULL,
    Country VARCHAR(100) NOT NULL DEFAULT 'India',
    PhoneNumber VARCHAR(20) NOT NULL,
    Email VARCHAR(255) NULL,
    Gstin VARCHAR(15) NULL,
    TimeZone VARCHAR(50) NOT NULL DEFAULT 'Asia/Kolkata',
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE ServiceCenters IS 'Multi-centre workshop branches with localized tax and contact details.';

-- Default centre resolver used by new ticket inserts that omit ServiceCenterId.
-- The MAIN centre is seeded near the end of this script; the function is evaluated only when a ticket is inserted.
CREATE OR REPLACE FUNCTION get_default_service_center_id()
RETURNS UUID AS $$
DECLARE
    v_service_center_id UUID;
BEGIN
    SELECT Id INTO v_service_center_id
    FROM ServiceCenters
    WHERE Code = 'MAIN' AND IsActive = TRUE;

    IF v_service_center_id IS NULL THEN
        RAISE EXCEPTION 'Default service centre MAIN is missing or inactive. Configure an active default service centre before creating tickets.';
    END IF;

    RETURN v_service_center_id;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION get_default_service_center_id() IS 'Returns the active MAIN service centre for transitional ticket creation when ServiceCenterId is omitted.';


-- Table: UserServiceCenters (13/42)
-- Description: Many-to-many mapping of employees to service centres with at most one primary branch.
CREATE TABLE IF NOT EXISTS UserServiceCenters (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    ServiceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    IsPrimary BOOLEAN NOT NULL DEFAULT FALSE,
    AssignedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (UserId, ServiceCenterId)
);

CREATE INDEX IF NOT EXISTS idx_userservicecenters_user ON UserServiceCenters (UserId);
CREATE INDEX IF NOT EXISTS idx_userservicecenters_center ON UserServiceCenters (ServiceCenterId);

-- Enforce at most one primary service centre per employee
CREATE UNIQUE INDEX IF NOT EXISTS idx_userservicecenters_single_primary 
    ON UserServiceCenters (UserId) 
    WHERE IsPrimary = TRUE;


-- =============================================================================
-- MODULE 3: SESSIONS, SECURITY TOKENS & AUDITING
-- =============================================================================

-- Table: UserTokens (14/42)
-- Description: Hashed single-use tokens for 48h account activation and 30m password reset.
CREATE TABLE IF NOT EXISTS UserTokens (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    TokenHash VARCHAR(255) NOT NULL,
    TokenType VARCHAR(50) NOT NULL CHECK (TokenType IN ('AccountActivation', 'PasswordReset', 'EmailVerification')),
    ExpiresAt TIMESTAMPTZ NOT NULL,
    UsedAt TIMESTAMPTZ NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE UserTokens IS 'Hashed verification and activation tokens with strict single-use and expiration enforcement.';
CREATE INDEX IF NOT EXISTS idx_usertokens_lookup ON UserTokens (TokenHash, TokenType) WHERE UsedAt IS NULL;
CREATE INDEX IF NOT EXISTS idx_usertokens_userid ON UserTokens (UserId);


-- Table: UserSessions (15/42)
-- Description: Active refresh tokens and device management for mobile (Flutter) and web.
CREATE TABLE IF NOT EXISTS UserSessions (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE CASCADE,
    RefreshTokenHash VARCHAR(255) NOT NULL UNIQUE,
    DeviceId VARCHAR(255) NULL,
    DeviceName VARCHAR(150) NULL,
    Platform VARCHAR(50) NULL CHECK (Platform IN ('iOS', 'Android', 'Web', 'Desktop', 'Other')),
    IpAddress VARCHAR(50) NULL,
    UserAgent TEXT NULL,
    ExpiresAt TIMESTAMPTZ NOT NULL,
    RevokedAt TIMESTAMPTZ NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    LastRefreshedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE UserSessions IS 'Persistent mobile and web sessions supporting background token refresh and remote logout.';
CREATE INDEX IF NOT EXISTS idx_usersessions_lookup ON UserSessions (RefreshTokenHash) WHERE RevokedAt IS NULL;
CREATE INDEX IF NOT EXISTS idx_usersessions_userid ON UserSessions (UserId);


-- Table: LoginHistory (16/42)
-- Description: Security audit log of all authentication attempts.
CREATE TABLE IF NOT EXISTS LoginHistory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL,
    LoginIdentifier VARCHAR(255) NOT NULL,
    IpAddress VARCHAR(50) NULL,
    UserAgent TEXT NULL,
    IsSuccessful BOOLEAN NOT NULL,
    FailureReason VARCHAR(255) NULL,
    AttemptedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_loginhistory_userid ON LoginHistory (UserId);
CREATE INDEX IF NOT EXISTS idx_loginhistory_time ON LoginHistory (AttemptedAt DESC);


-- Table: AuditLogs (17/42)
-- Description: System-wide entity modification log tracking changes.
CREATE TABLE IF NOT EXISTS AuditLogs (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TableName VARCHAR(100) NOT NULL,
    RecordId UUID NOT NULL,
    Action VARCHAR(50) NOT NULL CHECK (Action IN ('INSERT', 'UPDATE', 'DELETE', 'STATUS_CHANGE')),
    ChangedByUserId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL,
    OldValues JSONB NULL,
    NewValues JSONB NULL,
    Timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_auditlogs_table_record ON AuditLogs (TableName, RecordId);
CREATE INDEX IF NOT EXISTS idx_auditlogs_timestamp ON AuditLogs (Timestamp DESC);


-- =============================================================================
-- MODULE 4: CUSTOMERS, ADDRESSES & BICYCLES
-- =============================================================================

-- Table: CustomerProfiles (18/42)
-- Description: Physical table for workshop customer profiles (walk-ins have UserId = NULL).
CREATE TABLE IF NOT EXISTS CustomerProfiles (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NULL UNIQUE REFERENCES Users(Id) ON DELETE SET NULL,
    CustomerCode VARCHAR(50) NULL UNIQUE,
    Name VARCHAR(200) NOT NULL,
    PhoneNumber VARCHAR(20) NOT NULL,
    Email VARCHAR(255) NULL,
    Address TEXT NULL,
    PreferredContactChannel VARCHAR(50) NOT NULL DEFAULT 'WhatsApp' CHECK (PreferredContactChannel IN ('WhatsApp', 'SMS', 'Email', 'Phone')),
    Notes TEXT NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    DeletedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE CustomerProfiles IS 'Core customer profiles. Walk-in customers have UserId = NULL. Authenticated app users link to Users(Id).';

CREATE UNIQUE INDEX IF NOT EXISTS idx_customerprofiles_phone_unique 
    ON CustomerProfiles (TRIM(PhoneNumber)) 
    WHERE DeletedAt IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS idx_customerprofiles_email_unique 
    ON CustomerProfiles (LOWER(TRIM(Email))) 
    WHERE Email IS NOT NULL AND TRIM(Email) <> '' AND DeletedAt IS NULL;

CREATE INDEX IF NOT EXISTS idx_customerprofiles_name ON CustomerProfiles (Name);
CREATE INDEX IF NOT EXISTS idx_customerprofiles_userid ON CustomerProfiles (UserId) WHERE UserId IS NOT NULL;


-- Compatibility View: Customers (Seamless drop-in for existing .NET Dapper queries)
-- Note: Exposes ALL customers (including soft-deleted) so historical ticket joins never drop data.
CREATE OR REPLACE VIEW Customers AS
SELECT 
    Id,
    UserId,
    CustomerCode,
    Name,
    PhoneNumber,
    Email,
    Address,
    PreferredContactChannel,
    Notes,
    IsActive,
    CreatedAt,
    UpdatedAt,
    DeletedAt
FROM CustomerProfiles;

-- Trigger Function handling INSERT ... RETURNING on Customers view
CREATE OR REPLACE FUNCTION trg_customers_view_insert()
RETURNS TRIGGER AS $$
DECLARE
    v_profile CustomerProfiles%ROWTYPE;
BEGIN
    INSERT INTO CustomerProfiles (
        UserId, CustomerCode, Name, PhoneNumber, Email, Address, PreferredContactChannel, Notes, IsActive
    ) VALUES (
        NEW.UserId, NEW.CustomerCode, NEW.Name, NEW.PhoneNumber, NEW.Email, NEW.Address, 
        COALESCE(NEW.PreferredContactChannel, 'WhatsApp'), NEW.Notes, COALESCE(NEW.IsActive, TRUE)
    )
    RETURNING * INTO v_profile;

    NEW.Id := v_profile.Id;
    NEW.CreatedAt := v_profile.CreatedAt;
    NEW.UpdatedAt := v_profile.UpdatedAt;
    NEW.DeletedAt := v_profile.DeletedAt;
    NEW.IsActive := v_profile.IsActive;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_customers_insert
INSTEAD OF INSERT ON Customers
FOR EACH ROW EXECUTE FUNCTION trg_customers_view_insert();

-- Trigger Function handling UPDATE on Customers view
CREATE OR REPLACE FUNCTION trg_customers_view_update()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE CustomerProfiles SET
        Name = NEW.Name,
        PhoneNumber = NEW.PhoneNumber,
        Email = NEW.Email,
        Address = NEW.Address,
        Notes = NEW.Notes,
        IsActive = NEW.IsActive,
        UpdatedAt = NOW()
    WHERE Id = OLD.Id;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_customers_update
INSTEAD OF UPDATE ON Customers
FOR EACH ROW EXECUTE FUNCTION trg_customers_view_update();

-- Trigger Function handling DELETE on Customers view (soft delete)
CREATE OR REPLACE FUNCTION trg_customers_view_delete()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE CustomerProfiles SET
        IsActive = FALSE,
        DeletedAt = NOW()
    WHERE Id = OLD.Id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_customers_delete
INSTEAD OF DELETE ON Customers
FOR EACH ROW EXECUTE FUNCTION trg_customers_view_delete();


-- Table: CustomerAddresses (19/42)
-- Description: Multiple customer addresses supporting doorstep pickup and delivery.
CREATE TABLE IF NOT EXISTS CustomerAddresses (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    CustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE CASCADE,
    AddressLine1 VARCHAR(255) NOT NULL,
    AddressLine2 VARCHAR(255) NULL,
    City VARCHAR(100) NOT NULL,
    State VARCHAR(100) NOT NULL,
    Country VARCHAR(100) NOT NULL DEFAULT 'India',
    PostalCode VARCHAR(20) NOT NULL,
    AddressType VARCHAR(50) NOT NULL DEFAULT 'Home' CHECK (AddressType IN ('Home', 'Work', 'Billing', 'Other')),
    IsDefault BOOLEAN NOT NULL DEFAULT FALSE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_customeraddresses_customerid ON CustomerAddresses (CustomerId);
CREATE UNIQUE INDEX IF NOT EXISTS idx_customer_single_default_address 
    ON CustomerAddresses (CustomerId) 
    WHERE IsDefault = TRUE;


-- Table: Cycles (20/42)
-- Description: Bicycle registry with brand, type, serial number, and deep-link QrToken.
CREATE TABLE IF NOT EXISTS Cycles (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    CustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT,
    Brand VARCHAR(100) NULL,
    Model VARCHAR(150) NOT NULL,
    BicycleType VARCHAR(50) NOT NULL DEFAULT 'Other' CHECK (BicycleType IN ('Road', 'MTB', 'Hybrid', 'Gravel', 'Electric', 'Kids', 'Other')),
    SerialNumber VARCHAR(100) NULL,
    Colour VARCHAR(50) NULL,
    PurchaseDate DATE NULL,
    QrToken UUID NOT NULL UNIQUE DEFAULT gen_random_uuid(),
    Notes TEXT NULL,
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    DeletedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE Cycles IS 'Bicycle registry. QrToken stores the secure unguessable identifier scanned by technicians and customers.';

CREATE UNIQUE INDEX IF NOT EXISTS idx_cycles_serial_unique 
    ON Cycles (UPPER(TRIM(SerialNumber))) 
    WHERE SerialNumber IS NOT NULL AND TRIM(SerialNumber) <> '' AND DeletedAt IS NULL;

CREATE INDEX IF NOT EXISTS idx_cycles_customerid ON Cycles (CustomerId) WHERE DeletedAt IS NULL;
CREATE INDEX IF NOT EXISTS idx_cycles_qrtoken ON Cycles (QrToken);
CREATE INDEX IF NOT EXISTS idx_cycles_isactive ON Cycles (IsActive) WHERE DeletedAt IS NULL;


-- Table: CycleOwnershipHistory (21/42)
-- Description: Audit trail of bicycle ownership transfers.
CREATE TABLE IF NOT EXISTS CycleOwnershipHistory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    CycleId UUID NOT NULL REFERENCES Cycles(Id) ON DELETE CASCADE,
    PreviousCustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT,
    NewCustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT,
    TransferDate TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    TransferReason TEXT NULL,
    RecordedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_cycleownership_cycleid ON CycleOwnershipHistory (CycleId);


-- Table: DemoRequests (22/42)
-- Description: Public website lead generation for cycle/service demonstrations with dedicated status.
CREATE TABLE IF NOT EXISTS DemoRequests (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Name VARCHAR(200) NOT NULL,
    PhoneNumber VARCHAR(20) NOT NULL,
    Email VARCHAR(255) NULL,
    Address TEXT NULL,
    ServiceCenterId UUID NULL REFERENCES ServiceCenters(Id) ON DELETE SET NULL,
    StatusId UUID NULL REFERENCES DemoRequestStatuses(Id) ON DELETE SET NULL,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_demorequests_status ON DemoRequests (StatusId);
CREATE INDEX IF NOT EXISTS idx_demorequests_createdat ON DemoRequests (CreatedAt DESC);


-- =============================================================================
-- MODULE 5: SERVICE CATALOG & MULTI-CENTRE INVENTORY
-- =============================================================================

-- Table: Services (23/42)
-- Description: Labor services offered by the workshop with base prices and estimated times.
CREATE TABLE IF NOT EXISTS Services (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    CategoryId UUID NULL REFERENCES ServiceCategories(Id) ON DELETE SET NULL,
    Code VARCHAR(50) NULL UNIQUE,
    Name VARCHAR(150) NOT NULL,
    Description TEXT NULL,
    BasePrice NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (BasePrice >= 0),
    EstimatedDurationMinutes INT NOT NULL DEFAULT 60 CHECK (EstimatedDurationMinutes > 0),
    HsnSacCode VARCHAR(20) NOT NULL DEFAULT '998729',
    GstRate NUMERIC(5, 2) NOT NULL DEFAULT 18.00 CHECK (GstRate >= 0),
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE Services IS 'Service catalog for technician labor. HsnSacCode 998729 is the Indian SAC code for bicycle maintenance.';


-- Table: Products (24/42)
-- Description: Spare parts and consumables catalog (tubes, tires, chains, brake pads).
CREATE TABLE IF NOT EXISTS Products (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    Sku VARCHAR(50) NULL UNIQUE,
    Name VARCHAR(150) NOT NULL,
    Category VARCHAR(100) NULL,
    Description TEXT NULL,
    UnitPrice NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (UnitPrice >= 0),
    CostPrice NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (CostPrice >= 0),
    HsnSacCode VARCHAR(20) NOT NULL DEFAULT '8714',
    GstRate NUMERIC(5, 2) NOT NULL DEFAULT 12.00 CHECK (GstRate >= 0),
    IsActive BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE Products IS 'Spare parts and consumable materials. HsnSacCode 8714 is the standard HSN for bicycle parts.';


-- Table: ServiceCenterInventory (25/42)
-- Description: Live on-hand stock levels per service centre facility.
CREATE TABLE IF NOT EXISTS ServiceCenterInventory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ServiceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    ProductId UUID NOT NULL REFERENCES Products(Id) ON DELETE RESTRICT,
    QuantityOnHand INT NOT NULL DEFAULT 0 CHECK (QuantityOnHand >= 0),
    ReorderThreshold INT NOT NULL DEFAULT 5 CHECK (ReorderThreshold >= 0),
    LastRestockedAt TIMESTAMPTZ NULL,
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (ServiceCenterId, ProductId)
);

CREATE INDEX IF NOT EXISTS idx_inventory_center ON ServiceCenterInventory (ServiceCenterId);


-- Table: StockTransfers (26/42)
-- Description: Master inter-branch stock movement orders between workshop locations.
CREATE TABLE IF NOT EXISTS StockTransfers (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TransferNumber VARCHAR(50) NOT NULL UNIQUE,
    SourceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    DestinationCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    Status VARCHAR(50) NOT NULL DEFAULT 'Pending' CHECK (Status IN ('Draft', 'Pending', 'Dispatched', 'PartiallyReceived', 'Completed', 'Cancelled')),
    RequestedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    DispatchedByUserId UUID NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    ReceivedByUserId UUID NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    DispatchedAt TIMESTAMPTZ NULL,
    ReceivedAt TIMESTAMPTZ NULL,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    -- Prevent transfers to the same workshop facility
    CONSTRAINT chk_stocktransfers_distinct_centers CHECK (SourceCenterId <> DestinationCenterId)
);


-- Table: StockTransferItems (27/42)
-- Description: Detail lines supporting multiple products and quantities per stock transfer order.
CREATE TABLE IF NOT EXISTS StockTransferItems (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    StockTransferId UUID NOT NULL REFERENCES StockTransfers(Id) ON DELETE CASCADE,
    ProductId UUID NOT NULL REFERENCES Products(Id) ON DELETE RESTRICT,
    QuantityRequested INT NOT NULL CHECK (QuantityRequested > 0),
    QuantityDispatched INT NOT NULL DEFAULT 0 CHECK (QuantityDispatched >= 0),
    QuantityReceived INT NOT NULL DEFAULT 0 CHECK (QuantityReceived >= 0),
    Status VARCHAR(50) NOT NULL DEFAULT 'Pending' CHECK (Status IN ('Pending', 'Dispatched', 'Received', 'Cancelled')),
    Notes TEXT NULL,
    CONSTRAINT chk_transferitems_dispatched_lte_requested CHECK (QuantityDispatched <= QuantityRequested),
    CONSTRAINT chk_transferitems_received_lte_dispatched CHECK (QuantityReceived <= QuantityDispatched),
    UNIQUE (StockTransferId, ProductId)
);

CREATE INDEX IF NOT EXISTS idx_stocktransferitems_transfer ON StockTransferItems (StockTransferId);
CREATE INDEX IF NOT EXISTS idx_stocktransferitems_product ON StockTransferItems (ProductId);


-- =============================================================================
-- MODULE 6: SERVICE TICKETS & WORKFLOW MANAGEMENT
-- =============================================================================

-- Table: Tickets (28/42)
-- Description: Central service orders with scheduling, milestones, legacy UDFs, and JSONB metadata.
CREATE TABLE IF NOT EXISTS Tickets (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketNumber VARCHAR(50) NULL UNIQUE,
    ServiceCenterId UUID NOT NULL DEFAULT get_default_service_center_id() REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    CustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT,
    CycleId UUID NOT NULL REFERENCES Cycles(Id) ON DELETE RESTRICT,
    CompanyName VARCHAR(200) NULL,
    StatusId UUID NOT NULL REFERENCES Statuses(Id) ON DELETE RESTRICT,
    PriorityId UUID NOT NULL REFERENCES Priorities(Id) ON DELETE RESTRICT,
    AssigneeId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL, -- Convenience / primary technician
    ContactPhone VARCHAR(20) NOT NULL,
    ContactEmail VARCHAR(255) NULL,
    Description TEXT NULL,
    FulfillmentType VARCHAR(50) NOT NULL DEFAULT 'WalkIn' CHECK (FulfillmentType IN ('WalkIn', 'DropOff', 'HomePickupAndDelivery')),
    -- Workshop Milestones (Decoupling repair completion from customer delivery)
    ScheduledAt TIMESTAMPTZ NULL,
    EstimatedCompletionDate TIMESTAMPTZ NULL,
    StartedAt TIMESTAMPTZ NULL,
    RepairedAt TIMESTAMPTZ NULL,
    InspectedAt TIMESTAMPTZ NULL,
    ReadyForCollectionAt TIMESTAMPTZ NULL,
    DeliveredAt TIMESTAMPTZ NULL,
    CompletedAt TIMESTAMPTZ NULL,
    -- Appointment/ticket cancellation audit metadata (admin-only operation)
    CancelledAt TIMESTAMPTZ NULL,
    CancelledByUserId UUID NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CancellationReason TEXT NULL,
    PickupAddressId UUID NULL REFERENCES CustomerAddresses(Id) ON DELETE SET NULL,
    DeliveryAddressId UUID NULL REFERENCES CustomerAddresses(Id) ON DELETE SET NULL,
    PickupAddressSnapshot TEXT NULL,
    DeliveryAddressSnapshot TEXT NULL,
    -- Legacy User-Defined Fields preserved for 100% backward compatibility
    UDF1 TEXT NULL,
    UDF2 TEXT NULL,
    UDF3 TEXT NULL,
    UDF4 TEXT NULL,
    UDF5 TEXT NULL,
    UDF6 TEXT NULL,
    UDF7 TEXT NULL,
    UDF8 TEXT NULL,
    UDF9 TEXT NULL,
    UDF10 TEXT NULL,
    -- Modern extensible structured metadata
    Metadata JSONB NOT NULL DEFAULT '{}'::jsonb,
    CreatedBy UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedBy UUID NULL REFERENCES Users(Id) ON DELETE SET NULL,
    UpdatedAt TIMESTAMPTZ NULL,
    DeletedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE Tickets IS 'Central service orders. Retains AssigneeId, ContactPhone, Description, and UDF1-UDF10 for backward compatibility.';

CREATE INDEX IF NOT EXISTS idx_tickets_customerid ON Tickets (CustomerId);
CREATE INDEX IF NOT EXISTS idx_tickets_cycleid ON Tickets (CycleId);
CREATE INDEX IF NOT EXISTS idx_tickets_statusid ON Tickets (StatusId);
CREATE INDEX IF NOT EXISTS idx_tickets_priorityid ON Tickets (PriorityId);
CREATE INDEX IF NOT EXISTS idx_tickets_assigneeid ON Tickets (AssigneeId);
CREATE INDEX IF NOT EXISTS idx_tickets_centerid ON Tickets (ServiceCenterId);
CREATE INDEX IF NOT EXISTS idx_tickets_createdat ON Tickets (CreatedAt DESC);

-- Trigger Function: Validate bicycle belongs to customer at booking time, while preserving historical tickets after ownership transfers
CREATE OR REPLACE FUNCTION trg_validate_ticket_cycle_ownership()
RETURNS TRIGGER AS $$
BEGIN
    -- For new bookings, or if customer/bicycle selection is being changed on an existing ticket:
    IF (TG_OP = 'INSERT') OR (NEW.CycleId IS DISTINCT FROM OLD.CycleId) OR (NEW.CustomerId IS DISTINCT FROM OLD.CustomerId) THEN
        IF NOT EXISTS (
            SELECT 1 FROM Cycles 
            WHERE Id = NEW.CycleId 
              AND CustomerId = NEW.CustomerId 
              AND DeletedAt IS NULL
        ) THEN
            RAISE EXCEPTION 'The selected bicycle does not belong to the selected customer.';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_validate_ticket_cycle_ownership_trigger
BEFORE INSERT OR UPDATE ON Tickets
FOR EACH ROW EXECUTE FUNCTION trg_validate_ticket_cycle_ownership();

-- Enforce that only a user assigned the Admin role can cancel a ticket/appointment.
-- The API must set UpdatedBy to the authenticated actor in the same transaction.
CREATE OR REPLACE FUNCTION trg_enforce_admin_ticket_cancellation()
RETURNS TRIGGER AS $$
DECLARE
    v_cancelled_status_id UUID;
    v_is_admin BOOLEAN;
BEGIN
    SELECT Id INTO v_cancelled_status_id
    FROM Statuses
    WHERE Name = 'Cancelled' AND IsActive = TRUE;

    IF NEW.StatusId = v_cancelled_status_id
       AND (TG_OP = 'INSERT' OR OLD.StatusId IS DISTINCT FROM NEW.StatusId) THEN

        IF NEW.UpdatedBy IS NULL THEN
            RAISE EXCEPTION 'An authenticated administrator is required to cancel an appointment.';
        END IF;

        SELECT EXISTS (
            SELECT 1
            FROM UserRoles ur
            INNER JOIN Roles r ON r.Id = ur.RoleId
            WHERE ur.UserId = NEW.UpdatedBy
              AND r.Name = 'Admin'
              AND r.IsActive = TRUE
        ) INTO v_is_admin;

        IF NOT v_is_admin THEN
            RAISE EXCEPTION 'Only users with the Admin role can cancel appointments.';
        END IF;

        IF NEW.CancellationReason IS NULL OR TRIM(NEW.CancellationReason) = '' THEN
            RAISE EXCEPTION 'A cancellation reason is required.';
        END IF;

        NEW.CancelledAt := COALESCE(NEW.CancelledAt, NOW());
        NEW.CancelledByUserId := NEW.UpdatedBy;
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.StatusId = v_cancelled_status_id
       AND NEW.StatusId IS DISTINCT FROM OLD.StatusId THEN
        RAISE EXCEPTION 'A cancelled appointment cannot be reopened by changing its status.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_enforce_admin_ticket_cancellation_trigger
BEFORE INSERT OR UPDATE OF StatusId ON Tickets
FOR EACH ROW EXECUTE FUNCTION trg_enforce_admin_ticket_cancellation();


-- Table: TicketStatusHistory (29/42)
-- Description: State transition history tracking who changed status and reasons.
CREATE TABLE IF NOT EXISTS TicketStatusHistory (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE CASCADE,
    OldStatusId UUID NULL REFERENCES Statuses(Id) ON DELETE RESTRICT,
    NewStatusId UUID NOT NULL REFERENCES Statuses(Id) ON DELETE RESTRICT,
    ChangedByUserId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL,
    ChangedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    Notes TEXT NULL,
    CancellationReason TEXT NULL
);

COMMENT ON COLUMN TicketStatusHistory.ChangedByUserId IS 'Nullable actor: NULL is permitted for system/customer-originated transitions or when the actor identity is unavailable; backend must populate it for authenticated staff actions.';

CREATE INDEX IF NOT EXISTS idx_ticketstatushistory_ticketid ON TicketStatusHistory (TicketId);

-- Trigger Function: Automatically record state transition in TicketStatusHistory when Tickets.StatusId changes
CREATE OR REPLACE FUNCTION trg_auto_log_ticket_status_history()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO TicketStatusHistory (TicketId, OldStatusId, NewStatusId, ChangedByUserId, ChangedAt, Notes)
        VALUES (NEW.Id, NULL, NEW.StatusId, NEW.CreatedBy, NEW.CreatedAt, 'Initial ticket booking');
    ELSIF (TG_OP = 'UPDATE' AND NEW.StatusId IS DISTINCT FROM OLD.StatusId) THEN
        INSERT INTO TicketStatusHistory (
            TicketId, OldStatusId, NewStatusId, ChangedByUserId, ChangedAt, Notes, CancellationReason
        )
        VALUES (
            NEW.Id, OLD.StatusId, NEW.StatusId,
            COALESCE(NEW.UpdatedBy, NEW.CreatedBy), NOW(),
            CASE WHEN NEW.CancellationReason IS NOT NULL THEN 'Appointment/ticket cancelled' ELSE 'Status transition' END,
            CASE WHEN NEW.CancellationReason IS NOT NULL THEN NEW.CancellationReason ELSE NULL END
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_auto_log_ticket_status_history_trigger
AFTER INSERT OR UPDATE OF StatusId ON Tickets
FOR EACH ROW EXECUTE FUNCTION trg_auto_log_ticket_status_history();


-- Table: TicketAssignments (30/42)
-- Description: Authoritative multi-technician assignments per ticket with unique active lead mechanic.
CREATE TABLE IF NOT EXISTS TicketAssignments (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE CASCADE,
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    AssignmentRole VARCHAR(50) NOT NULL DEFAULT 'LeadMechanic' CHECK (AssignmentRole IN ('LeadMechanic', 'AssistantMechanic', 'QualityInspector')),
    Status VARCHAR(50) NOT NULL DEFAULT 'Active' CHECK (Status IN ('Active', 'Reassigned', 'Completed')),
    AssignedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    AssignedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CompletedAt TIMESTAMPTZ NULL,
    Notes TEXT NULL
);

CREATE INDEX IF NOT EXISTS idx_ticketassignments_ticket ON TicketAssignments (TicketId);
CREATE INDEX IF NOT EXISTS idx_ticketassignments_user ON TicketAssignments (UserId);

-- Enforce at most one active LeadMechanic per ticket
CREATE UNIQUE INDEX IF NOT EXISTS idx_ticketassignments_single_active_lead 
    ON TicketAssignments (TicketId) 
    WHERE AssignmentRole = 'LeadMechanic' AND Status = 'Active';

-- Trigger Function: Bidirectional synchronization: TicketAssignments -> Tickets.AssigneeId
CREATE OR REPLACE FUNCTION trg_sync_ticket_lead_mechanic()
RETURNS TRIGGER AS $$
BEGIN
    -- Prevent infinite trigger recursion
    IF pg_trigger_depth() > 1 THEN
        RETURN NEW;
    END IF;

    IF (TG_OP = 'INSERT' OR TG_OP = 'UPDATE') THEN
        IF (NEW.AssignmentRole = 'LeadMechanic' AND NEW.Status = 'Active') THEN
            UPDATE Tickets SET AssigneeId = NEW.UserId WHERE Id = NEW.TicketId;
        ELSIF (OLD.AssignmentRole = 'LeadMechanic' AND OLD.Status = 'Active' AND (NEW.Status <> 'Active' OR NEW.AssignmentRole <> 'LeadMechanic')) THEN
            -- If active LeadMechanic was decommissioned, check if another active lead exists, else clear AssigneeId
            UPDATE Tickets SET AssigneeId = (
                SELECT UserId FROM TicketAssignments 
                WHERE TicketId = NEW.TicketId AND AssignmentRole = 'LeadMechanic' AND Status = 'Active' 
                LIMIT 1
            ) WHERE Id = NEW.TicketId;
        END IF;
        RETURN NEW;
    ELSIF (TG_OP = 'DELETE') THEN
        IF (OLD.AssignmentRole = 'LeadMechanic' AND OLD.Status = 'Active') THEN
            UPDATE Tickets SET AssigneeId = (
                SELECT UserId FROM TicketAssignments 
                WHERE TicketId = OLD.TicketId AND AssignmentRole = 'LeadMechanic' AND Status = 'Active' AND Id <> OLD.Id
                LIMIT 1
            ) WHERE Id = OLD.TicketId;
        END IF;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_sync_ticket_lead_mechanic_trigger
AFTER INSERT OR UPDATE OR DELETE ON TicketAssignments
FOR EACH ROW EXECUTE FUNCTION trg_sync_ticket_lead_mechanic();

-- Trigger Function: Reverse synchronization: Tickets.AssigneeId (legacy update) -> TicketAssignments
CREATE OR REPLACE FUNCTION trg_sync_primary_assignee_to_assignment()
RETURNS TRIGGER AS $$
BEGIN
    -- Prevent infinite trigger recursion
    IF pg_trigger_depth() > 1 THEN
        RETURN NEW;
    END IF;

    IF (NEW.AssigneeId IS DISTINCT FROM OLD.AssigneeId) THEN
        IF NEW.AssigneeId IS NOT NULL THEN
            -- Mark any existing active LeadMechanic as Reassigned
            UPDATE TicketAssignments 
            SET Status = 'Reassigned', CompletedAt = NOW() 
            WHERE TicketId = NEW.Id AND AssignmentRole = 'LeadMechanic' AND Status = 'Active';

            -- Insert new active LeadMechanic
            INSERT INTO TicketAssignments (
                TicketId, UserId, AssignmentRole, Status, AssignedByUserId, AssignedAt, Notes
            ) VALUES (
                NEW.Id, NEW.AssigneeId, 'LeadMechanic', 'Active', 
                COALESCE(NEW.UpdatedBy, NEW.CreatedBy, NEW.AssigneeId), NOW(), 'Assigned via primary assignee update'
            );
        ELSE
            -- Assignee removed
            UPDATE TicketAssignments 
            SET Status = 'Reassigned', CompletedAt = NOW() 
            WHERE TicketId = NEW.Id AND AssignmentRole = 'LeadMechanic' AND Status = 'Active';
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_sync_primary_assignee_to_assignment_trigger
AFTER UPDATE OF AssigneeId ON Tickets
FOR EACH ROW EXECUTE FUNCTION trg_sync_primary_assignee_to_assignment();


-- Table: TicketServices (31/42)
-- Description: Itemized labor services on a ticket with immutable price snapshots.
CREATE TABLE IF NOT EXISTS TicketServices (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE CASCADE,
    ServiceId UUID NOT NULL REFERENCES Services(Id) ON DELETE RESTRICT,
    ServiceName VARCHAR(150) NOT NULL,
    UnitPrice NUMERIC(12, 2) NOT NULL CHECK (UnitPrice >= 0),
    Quantity INT NOT NULL DEFAULT 1 CHECK (Quantity > 0),
    DiscountAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (DiscountAmount >= 0),
    TotalPrice NUMERIC(12, 2) NOT NULL CHECK (TotalPrice >= 0),
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ticketservices_ticketid ON TicketServices (TicketId);


-- Table: TicketParts (32/42)
-- Description: Itemized spare parts and consumables used on a ticket.
CREATE TABLE IF NOT EXISTS TicketParts (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE CASCADE,
    ProductId UUID NOT NULL REFERENCES Products(Id) ON DELETE RESTRICT,
    ProductName VARCHAR(150) NOT NULL,
    UnitPrice NUMERIC(12, 2) NOT NULL CHECK (UnitPrice >= 0),
    Quantity INT NOT NULL DEFAULT 1 CHECK (Quantity > 0),
    DiscountAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (DiscountAmount >= 0),
    TotalPrice NUMERIC(12, 2) NOT NULL CHECK (TotalPrice >= 0),
    InventoryTransactionId UUID NULL,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_ticketparts_ticketid ON TicketParts (TicketId);


-- Table: InventoryTransactions (33/42)
-- Description: Complete ledger of stock receipts, ticket consumption, and manual adjustments.
CREATE TABLE IF NOT EXISTS InventoryTransactions (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    ServiceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    ProductId UUID NOT NULL REFERENCES Products(Id) ON DELETE RESTRICT,
    TransactionType VARCHAR(50) NOT NULL CHECK (TransactionType IN (
        'Received', 'ConsumedInTicket', 'InterCenterTransferIn', 
        'InterCenterTransferOut', 'Damaged', 'Return', 'ManualAdjustment'
    )),
    QuantityChange INT NOT NULL,
    QuantityAfter INT NOT NULL CHECK (QuantityAfter >= 0),
    TicketId UUID NULL REFERENCES Tickets(Id) ON DELETE SET NULL,
    TicketPartId UUID NULL REFERENCES TicketParts(Id) ON DELETE SET NULL,
    ReferenceNumber VARCHAR(100) NULL,
    Notes TEXT NULL,
    CreatedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_invtrans_center_product ON InventoryTransactions (ServiceCenterId, ProductId);
CREATE INDEX IF NOT EXISTS idx_invtrans_ticketid ON InventoryTransactions (TicketId);

-- Link TicketParts.InventoryTransactionId foreign key
ALTER TABLE TicketParts 
    ADD CONSTRAINT fk_ticketparts_invtrans 
    FOREIGN KEY (InventoryTransactionId) REFERENCES InventoryTransactions(Id) ON DELETE SET NULL;


-- Table: TicketNotes (34/42)
-- Description: Work notes with staff-only vs. customer-visible access control.
CREATE TABLE IF NOT EXISTS TicketNotes (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE CASCADE,
    UserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    Note TEXT NOT NULL,
    IsInternal BOOLEAN NOT NULL DEFAULT TRUE,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

COMMENT ON TABLE TicketNotes IS 'Communication log. IsInternal = TRUE marks notes accessible only to workshop employees.';
CREATE INDEX IF NOT EXISTS idx_ticketnotes_ticketid ON TicketNotes (TicketId);


-- =============================================================================
-- MODULE 7: INVOICING, GST & PAYMENT PROCESSING
-- =============================================================================

-- Table: ServiceCenterInvoiceSequences (35/42)
-- Description: Independent, concurrency-safe invoice counter for each service centre.
CREATE TABLE IF NOT EXISTS ServiceCenterInvoiceSequences (
    ServiceCenterId UUID PRIMARY KEY REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    LastNumber BIGINT NOT NULL DEFAULT 0 CHECK (LastNumber >= 0),
    UpdatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Allocate an invoice number atomically. Call this from the API in the same
-- transaction that creates the invoice. Format: <centre-code>-<six-digit sequence>.
-- The sequence is centre-specific and numbers are not reused after allocation.
CREATE OR REPLACE FUNCTION generate_service_center_invoice_number(p_service_center_id UUID)
RETURNS VARCHAR(50) AS $$
DECLARE
    v_center_code VARCHAR(20);
    v_next_number BIGINT;
BEGIN
    SELECT Code INTO v_center_code
    FROM ServiceCenters
    WHERE Id = p_service_center_id AND IsActive = TRUE;

    IF v_center_code IS NULL THEN
        RAISE EXCEPTION 'Active service centre % was not found.', p_service_center_id;
    END IF;

    INSERT INTO ServiceCenterInvoiceSequences (ServiceCenterId, LastNumber, UpdatedAt)
    VALUES (p_service_center_id, 1, NOW())
    ON CONFLICT (ServiceCenterId)
    DO UPDATE SET
        LastNumber = ServiceCenterInvoiceSequences.LastNumber + 1,
        UpdatedAt = NOW()
    RETURNING LastNumber INTO v_next_number;

    RETURN v_center_code || '-' || LPAD(v_next_number::TEXT, 6, '0');
END;
$$ LANGUAGE plpgsql;

-- Table: Invoices (36/42)
-- Description: Indian GST-compliant invoices with immutable legal snapshots and strict state control.
CREATE TABLE IF NOT EXISTS Invoices (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL REFERENCES Tickets(Id) ON DELETE RESTRICT,
    ServiceCenterId UUID NOT NULL REFERENCES ServiceCenters(Id) ON DELETE RESTRICT,
    InvoiceNumber VARCHAR(50) NOT NULL,
    -- Immutable Legal Snapshots
    CustomerName VARCHAR(200) NOT NULL,
    CustomerPhone VARCHAR(20) NOT NULL,
    CustomerEmail VARCHAR(255) NULL,
    CustomerAddress TEXT NULL,
    CustomerGstin VARCHAR(15) NULL,
    ServiceCenterName VARCHAR(150) NOT NULL,
    ServiceCenterAddress TEXT NOT NULL,
    ServiceCenterPhone VARCHAR(20) NOT NULL,
    ServiceCenterGstin VARCHAR(15) NULL,
    ServiceCenterStateCode VARCHAR(5) NULL,
    -- Financials (Enforcing internal consistency)
    SubTotal NUMERIC(12, 2) NOT NULL CHECK (SubTotal >= 0),
    DiscountAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (DiscountAmount >= 0),
    TaxableAmount NUMERIC(12, 2) NOT NULL CHECK (TaxableAmount >= 0),
    CgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (CgstAmount >= 0),
    SgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (SgstAmount >= 0),
    IgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (IgstAmount >= 0),
    TotalTaxAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (TotalTaxAmount >= 0),
    GrandTotal NUMERIC(12, 2) NOT NULL CHECK (GrandTotal >= 0),
    PaidAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (PaidAmount >= 0),
    DueAmount NUMERIC(12, 2) NOT NULL CHECK (DueAmount >= 0),
    InvoiceStatus VARCHAR(50) NOT NULL DEFAULT 'Draft' CHECK (InvoiceStatus IN ('Draft', 'Issued', 'PartiallyPaid', 'Paid', 'Cancelled', 'Refunded')),
    PaymentStatus VARCHAR(50) NOT NULL DEFAULT 'Unpaid' CHECK (PaymentStatus IN ('Unpaid', 'PartiallyPaid', 'Paid', 'Refunded')),
    IsLocked BOOLEAN NOT NULL DEFAULT FALSE,
    IssuedAt TIMESTAMPTZ NULL, -- Populated strictly when invoice moves to Issued
    DueDate TIMESTAMPTZ NULL,
    CancelledAt TIMESTAMPTZ NULL,
    CancelledByUserId UUID NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CancellationReason TEXT NULL,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL,
    -- Consistency Checks
    CONSTRAINT chk_invoices_taxable_calc CHECK (TaxableAmount = (SubTotal - DiscountAmount)),
    CONSTRAINT chk_invoices_tax_calc CHECK (TotalTaxAmount = (CgstAmount + SgstAmount + IgstAmount)),
    CONSTRAINT chk_invoices_grand_total CHECK (GrandTotal = (TaxableAmount + TotalTaxAmount)),
    CONSTRAINT chk_invoices_due_calc CHECK (DueAmount = (GrandTotal - PaidAmount)),
    CONSTRAINT uq_invoices_center_number UNIQUE (ServiceCenterId, InvoiceNumber)
);

COMMENT ON TABLE Invoices IS 'Indian GST-compliant tax invoices with immutable legal snapshots and automated balance tracking.';
CREATE INDEX IF NOT EXISTS idx_invoices_ticketid ON Invoices (TicketId);
CREATE INDEX IF NOT EXISTS idx_invoices_status ON Invoices (InvoiceStatus);
CREATE INDEX IF NOT EXISTS idx_invoices_paymentstatus ON Invoices (PaymentStatus);

-- Trigger Function: Enforce immutability and cancellation rules on Invoices
CREATE OR REPLACE FUNCTION trg_enforce_invoice_immutability()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'UPDATE') THEN
        -- If invoice is moving to Issued for the first time, record IssuedAt and lock
        IF OLD.InvoiceStatus = 'Draft' AND NEW.InvoiceStatus = 'Issued' THEN
            NEW.IssuedAt := COALESCE(NEW.IssuedAt, NOW());
            NEW.IsLocked := TRUE;
        END IF;

        -- If invoice is already Issued or Locked, disallow modification to legal snapshots and total amounts
        IF OLD.IsLocked = TRUE OR OLD.InvoiceStatus IN ('Issued', 'PartiallyPaid', 'Paid', 'Cancelled', 'Refunded') THEN
            IF (NEW.CustomerName IS DISTINCT FROM OLD.CustomerName) OR
               (NEW.CustomerPhone IS DISTINCT FROM OLD.CustomerPhone) OR
               (NEW.CustomerGstin IS DISTINCT FROM OLD.CustomerGstin) OR
               (NEW.ServiceCenterName IS DISTINCT FROM OLD.ServiceCenterName) OR
               (NEW.ServiceCenterGstin IS DISTINCT FROM OLD.ServiceCenterGstin) OR
               (NEW.SubTotal IS DISTINCT FROM OLD.SubTotal) OR
               (NEW.TaxableAmount IS DISTINCT FROM OLD.TaxableAmount) OR
               (NEW.TotalTaxAmount IS DISTINCT FROM OLD.TotalTaxAmount) OR
               (NEW.GrandTotal IS DISTINCT FROM OLD.GrandTotal) THEN
                RAISE EXCEPTION 'Issued invoices are legally immutable. Snapshots and totals cannot be modified.';
            END IF;

            -- If invoice is being Cancelled, enforce cancellation metadata
            IF NEW.InvoiceStatus = 'Cancelled' AND OLD.InvoiceStatus <> 'Cancelled' THEN
                NEW.CancelledAt := COALESCE(NEW.CancelledAt, NOW());
                IF NEW.CancellationReason IS NULL OR TRIM(NEW.CancellationReason) = '' THEN
                    RAISE EXCEPTION 'A cancellation reason is mandatory when cancelling an issued invoice.';
                END IF;
            END IF;
        END IF;
        NEW.UpdatedAt := NOW();
        RETURN NEW;

    ELSIF (TG_OP = 'DELETE') THEN
        IF OLD.IsLocked = TRUE OR OLD.InvoiceStatus <> 'Draft' THEN
            RAISE EXCEPTION 'Issued or locked invoices cannot be deleted. Use formal invoice cancellation instead.';
        END IF;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_enforce_invoice_immutability_trigger
BEFORE UPDATE OR DELETE ON Invoices
FOR EACH ROW EXECUTE FUNCTION trg_enforce_invoice_immutability();


-- Table: InvoiceItems (37/42)
-- Description: Immutable line item snapshot captured when invoice is generated.
CREATE TABLE IF NOT EXISTS InvoiceItems (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    InvoiceId UUID NOT NULL REFERENCES Invoices(Id) ON DELETE CASCADE,
    ItemType VARCHAR(50) NOT NULL CHECK (ItemType IN ('Service', 'Part', 'Fee', 'Other')),
    Description VARCHAR(255) NOT NULL,
    HsnSacCode VARCHAR(20) NULL,
    Quantity INT NOT NULL DEFAULT 1 CHECK (Quantity > 0),
    UnitPrice NUMERIC(12, 2) NOT NULL CHECK (UnitPrice >= 0),
    DiscountAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (DiscountAmount >= 0),
    TaxableValue NUMERIC(12, 2) NOT NULL CHECK (TaxableValue >= 0),
    GstRate NUMERIC(5, 2) NOT NULL DEFAULT 18.00 CHECK (GstRate >= 0),
    CgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (CgstAmount >= 0),
    SgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (SgstAmount >= 0),
    IgstAmount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (IgstAmount >= 0),
    TotalAmount NUMERIC(12, 2) NOT NULL CHECK (TotalAmount >= 0),
    CONSTRAINT chk_invoiceitems_taxable_calc CHECK (TaxableValue = ((UnitPrice * Quantity) - DiscountAmount)),
    CONSTRAINT chk_invoiceitems_total_calc CHECK (TotalAmount = (TaxableValue + CgstAmount + SgstAmount + IgstAmount))
);

CREATE INDEX IF NOT EXISTS idx_invoiceitems_invoiceid ON InvoiceItems (InvoiceId);

-- Trigger Function: Disallow modifying invoice items if parent invoice is issued or locked
CREATE OR REPLACE FUNCTION trg_enforce_invoice_items_immutability()
RETURNS TRIGGER AS $$
DECLARE
    v_status VARCHAR(50);
    v_locked BOOLEAN;
    v_inv_id UUID;
BEGIN
    v_inv_id := CASE WHEN TG_OP = 'DELETE' THEN OLD.InvoiceId ELSE NEW.InvoiceId END;
    
    SELECT InvoiceStatus, IsLocked INTO v_status, v_locked 
    FROM Invoices WHERE Id = v_inv_id;

    IF v_locked = TRUE OR v_status IN ('Issued', 'PartiallyPaid', 'Paid', 'Cancelled', 'Refunded') THEN
        RAISE EXCEPTION 'Invoice items cannot be inserted, updated or deleted on issued or locked invoices.';
    END IF;

    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_enforce_invoice_items_immutability_trigger
BEFORE INSERT OR UPDATE OR DELETE ON InvoiceItems
FOR EACH ROW EXECUTE FUNCTION trg_enforce_invoice_items_immutability();


-- Table: Payments (38/42)
-- Description: Payment transaction records supporting cash, UPI, card, and gateways.
CREATE TABLE IF NOT EXISTS Payments (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    InvoiceId UUID NOT NULL REFERENCES Invoices(Id) ON DELETE RESTRICT,
    PaymentMethod VARCHAR(50) NOT NULL CHECK (PaymentMethod IN ('Cash', 'UPI', 'CreditCard', 'DebitCard', 'BankTransfer', 'OnlineGateway')),
    TransactionReference VARCHAR(100) NULL,
    GatewayProvider VARCHAR(50) NULL,
    Amount NUMERIC(12, 2) NOT NULL CHECK (Amount > 0),
    PaymentStatus VARCHAR(50) NOT NULL DEFAULT 'Completed' CHECK (PaymentStatus IN ('Pending', 'Completed', 'Failed', 'Refunded')),
    PaidAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    RecordedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    Notes TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_payments_invoiceid ON Payments (InvoiceId);

-- Trigger Function: Safely update Invoice PaidAmount, DueAmount and PaymentStatus upon completed payment
CREATE OR REPLACE FUNCTION trg_sync_invoice_payments()
RETURNS TRIGGER AS $$
DECLARE
    v_grand_total NUMERIC(12, 2);
    v_new_paid NUMERIC(12, 2);
BEGIN
    IF (NEW.PaymentStatus = 'Completed') THEN
        -- Lock parent invoice row to serialize concurrent payments
        SELECT GrandTotal INTO v_grand_total 
        FROM Invoices WHERE Id = NEW.InvoiceId FOR UPDATE;

        -- Sum all completed payments for this invoice
        SELECT COALESCE(SUM(Amount), 0) INTO v_new_paid 
        FROM Payments 
        WHERE InvoiceId = NEW.InvoiceId AND PaymentStatus = 'Completed';

        -- Update invoice financials safely
        UPDATE Invoices SET
            PaidAmount = v_new_paid,
            DueAmount = GREATEST(0.00, v_grand_total - v_new_paid),
            PaymentStatus = CASE 
                WHEN v_new_paid >= v_grand_total THEN 'Paid'
                WHEN v_new_paid > 0 THEN 'PartiallyPaid'
                ELSE 'Unpaid'
            END,
            InvoiceStatus = CASE
                WHEN v_new_paid >= v_grand_total THEN 'Paid'
                WHEN v_new_paid > 0 THEN 'PartiallyPaid'
                ELSE InvoiceStatus
            END,
            UpdatedAt = NOW()
        WHERE Id = NEW.InvoiceId;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_sync_invoice_payments_trigger
AFTER INSERT OR UPDATE OF PaymentStatus, Amount ON Payments
FOR EACH ROW EXECUTE FUNCTION trg_sync_invoice_payments();


-- Table: PaymentRefunds (39/42)
-- Description: Formal refund and payment adjustment records preventing over-refunds.
CREATE TABLE IF NOT EXISTS PaymentRefunds (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    PaymentId UUID NOT NULL REFERENCES Payments(Id) ON DELETE RESTRICT,
    InvoiceId UUID NOT NULL REFERENCES Invoices(Id) ON DELETE RESTRICT,
    RefundAmount NUMERIC(12, 2) NOT NULL CHECK (RefundAmount > 0),
    RefundReason TEXT NOT NULL,
    TransactionReference VARCHAR(100) NULL,
    RefundedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    RecordedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_paymentrefunds_paymentid ON PaymentRefunds (PaymentId);
CREATE INDEX IF NOT EXISTS idx_paymentrefunds_invoiceid ON PaymentRefunds (InvoiceId);

-- Trigger Function: Validate refund does not exceed original payment amount and update invoice balance
CREATE OR REPLACE FUNCTION trg_validate_payment_refund()
RETURNS TRIGGER AS $$
DECLARE
    v_payment_amount NUMERIC(12, 2);
    v_total_refunded NUMERIC(12, 2);
    v_grand_total NUMERIC(12, 2);
    v_current_paid NUMERIC(12, 2);
BEGIN
    -- Lock target payment record
    SELECT Amount INTO v_payment_amount FROM Payments WHERE Id = NEW.PaymentId FOR UPDATE;
    
    -- Calculate total refunds including this one
    SELECT COALESCE(SUM(RefundAmount), 0) INTO v_total_refunded 
    FROM PaymentRefunds WHERE PaymentId = NEW.PaymentId;

    IF (v_total_refunded + NEW.RefundAmount) > v_payment_amount THEN
        RAISE EXCEPTION 'Total refund amount (%) exceeds original payment amount (%).', 
            (v_total_refunded + NEW.RefundAmount), v_payment_amount;
    END IF;

    -- Adjust Invoice PaidAmount and DueAmount
    SELECT GrandTotal, PaidAmount INTO v_grand_total, v_current_paid 
    FROM Invoices WHERE Id = NEW.InvoiceId FOR UPDATE;

    UPDATE Invoices SET
        PaidAmount = GREATEST(0.00, PaidAmount - NEW.RefundAmount),
        DueAmount = LEAST(v_grand_total, DueAmount + NEW.RefundAmount),
        PaymentStatus = CASE
            WHEN (PaidAmount - NEW.RefundAmount) <= 0 THEN 'Refunded'
            ELSE 'PartiallyPaid'
        END,
        InvoiceStatus = CASE
            WHEN (PaidAmount - NEW.RefundAmount) <= 0 THEN 'Refunded'
            ELSE 'PartiallyPaid'
        END,
        UpdatedAt = NOW()
    WHERE Id = NEW.InvoiceId;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_validate_payment_refund_trigger
BEFORE INSERT ON PaymentRefunds
FOR EACH ROW EXECUTE FUNCTION trg_validate_payment_refund();


-- =============================================================================
-- MODULE 8: CUSTOMER EXPERIENCE, MEDIA & COMMUNICATIONS
-- =============================================================================

-- Table: TicketFeedback (40/42)
-- Description: Customer satisfaction rating (1–5) and review submitted after service delivery.
CREATE TABLE IF NOT EXISTS TicketFeedback (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    TicketId UUID NOT NULL UNIQUE REFERENCES Tickets(Id) ON DELETE CASCADE,
    CustomerId UUID NOT NULL REFERENCES CustomerProfiles(Id) ON DELETE RESTRICT,
    OverallRating INT NOT NULL CHECK (OverallRating BETWEEN 1 AND 5),
    TechnicianRating INT NULL CHECK (TechnicianRating BETWEEN 1 AND 5),
    Comments TEXT NULL,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UpdatedAt TIMESTAMPTZ NULL
);

-- Trigger Function: Ensure feedback is submitted only by the ticket customer and only after delivery/completion
CREATE OR REPLACE FUNCTION trg_validate_ticket_feedback_eligibility()
RETURNS TRIGGER AS $$
DECLARE
    v_ticket_customer_id UUID;
    v_is_terminal BOOLEAN;
    v_status_name VARCHAR(50);
BEGIN
    SELECT t.CustomerId, s.IsTerminal, s.Name INTO v_ticket_customer_id, v_is_terminal, v_status_name
    FROM Tickets t
    INNER JOIN Statuses s ON t.StatusId = s.Id
    WHERE t.Id = NEW.TicketId;

    IF v_ticket_customer_id IS DISTINCT FROM NEW.CustomerId THEN
        RAISE EXCEPTION 'Feedback can only be submitted by the customer associated with the ticket.';
    END IF;

    IF v_is_terminal = FALSE AND v_status_name NOT IN ('Delivered', 'Completed') THEN
        RAISE EXCEPTION 'Feedback can only be submitted after bicycle service is completed or delivered.';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER trg_validate_ticket_feedback_eligibility_trigger
BEFORE INSERT ON TicketFeedback
FOR EACH ROW EXECUTE FUNCTION trg_validate_ticket_feedback_eligibility();


-- Table: Attachments (41/42)
-- Description: S3 metadata for cycle intake condition, damage photos, and proof of work.
CREATE TABLE IF NOT EXISTS Attachments (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    CycleId UUID NULL REFERENCES Cycles(Id) ON DELETE SET NULL, -- Retain repair evidence if cycle deleted
    TicketId UUID NULL REFERENCES Tickets(Id) ON DELETE SET NULL, -- Retain repair evidence if ticket deleted
    S3Key VARCHAR(500) NOT NULL,
    FileUrl VARCHAR(1000) NOT NULL,
    FileName VARCHAR(255) NOT NULL,
    FileType VARCHAR(100) NOT NULL,
    FileSizeBytes BIGINT NOT NULL CHECK (FileSizeBytes > 0),
    AttachmentType VARCHAR(50) NOT NULL DEFAULT 'General' CHECK (AttachmentType IN (
        'IntakeCondition', 'Damage', 'BeforeRepair', 'AfterRepair', 
        'WorkEvidence', 'InvoiceDoc', 'General'
    )),
    UploadedByUserId UUID NOT NULL REFERENCES Users(Id) ON DELETE RESTRICT,
    UploadedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    -- Enforce that attachment is bound to at least one parent entity
    CONSTRAINT chk_attachments_parent_required CHECK (CycleId IS NOT NULL OR TicketId IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS idx_attachments_ticketid ON Attachments (TicketId);
CREATE INDEX IF NOT EXISTS idx_attachments_cycleid ON Attachments (CycleId);


-- Table: NotificationLogs (42/42)
-- Description: Multi-channel delivery tracking with direct customer, ticket, and user references.
CREATE TABLE IF NOT EXISTS NotificationLogs (
    Id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    UserId UUID NULL REFERENCES Users(Id) ON DELETE SET NULL,
    CustomerId UUID NULL REFERENCES CustomerProfiles(Id) ON DELETE SET NULL,
    TicketId UUID NULL REFERENCES Tickets(Id) ON DELETE SET NULL,
    Recipient VARCHAR(255) NOT NULL, -- Email address, phone number or push token
    Channel VARCHAR(50) NOT NULL CHECK (Channel IN ('Email', 'WhatsApp', 'SMS', 'PushNotification')),
    NotificationType VARCHAR(50) NOT NULL,
    Subject VARCHAR(255) NULL,
    BodyPreview TEXT NULL,
    Status VARCHAR(50) NOT NULL DEFAULT 'Queued' CHECK (Status IN ('Queued', 'Sent', 'Delivered', 'Failed')),
    ProviderMessageId VARCHAR(255) NULL,
    ErrorMessage TEXT NULL,
    RetryCount INT NOT NULL DEFAULT 0,
    CreatedAt TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    SentAt TIMESTAMPTZ NULL,
    DeliveredAt TIMESTAMPTZ NULL
);

CREATE INDEX IF NOT EXISTS idx_notificationlogs_status ON NotificationLogs (Status);
CREATE INDEX IF NOT EXISTS idx_notificationlogs_customer ON NotificationLogs (CustomerId);
CREATE INDEX IF NOT EXISTS idx_notificationlogs_ticket ON NotificationLogs (TicketId);
CREATE INDEX IF NOT EXISTS idx_notificationlogs_createdat ON NotificationLogs (CreatedAt DESC);


-- =============================================================================
-- SEED DATA & LOOKUPS
-- =============================================================================

-- Seed: Statuses (Bicycle Service Tickets)
-- CRITICAL: Includes exact UUIDs hardcoded in GetCycleServiceInfoEndpoint.cs
INSERT INTO Statuses (Id, Name, Description, DisplayOrder, IsTerminal, IsActive) VALUES
    ('056cddda-c5fe-423d-82ef-8283b00ecaea', 'New', 'Ticket created or booked by customer', 1, FALSE, TRUE),
    ('b873703b-0c37-4f01-9016-d254b826836b', 'Assigned', 'Ticket assigned to workshop bay or mechanic', 2, FALSE, TRUE),
    ('5e865e00-dd28-4d64-b535-981fe310e0cf', 'In Progress', 'Cycle is currently on repair stand', 3, FALSE, TRUE),
    ('a1111111-2222-3333-4444-555555555555', 'On Hold', 'Waiting for customer approval or spare parts arrival', 4, FALSE, TRUE),
    ('b2222222-3333-4444-5555-666666666666', 'Quality Check', 'Service complete; undergoing test ride and inspection', 5, FALSE, TRUE),
    ('c3333333-4444-5555-6666-777777777777', 'Ready for Collection', 'Service completed; customer notified for pickup', 6, FALSE, TRUE),
    ('f6666666-7777-8888-9999-000000000000', 'Delivered', 'Cycle handed over to customer or delivery van dispatched', 7, FALSE, TRUE),
    ('d4444444-5555-6666-7777-888888888888', 'Completed', 'Cycle delivered to customer and payment settled', 8, TRUE, TRUE),
    ('e5555555-6666-7777-8888-999999999999', 'Cancelled', 'Service booking cancelled before work started', 9, TRUE, TRUE)
ON CONFLICT (Id) DO UPDATE SET 
    Name = EXCLUDED.Name, 
    Description = EXCLUDED.Description,
    DisplayOrder = EXCLUDED.DisplayOrder;


-- Seed: DemoRequestStatuses
INSERT INTO DemoRequestStatuses (Code, Name, Description, DisplayOrder, IsTerminal, IsActive) VALUES
    ('NEW', 'New', 'Lead captured from public website form', 1, FALSE, TRUE),
    ('CONTACTED', 'Contacted', 'Initial outreach made via phone or WhatsApp', 2, FALSE, TRUE),
    ('QUALIFIED', 'Qualified', 'Customer needs assessed and demo appointment scheduled', 3, FALSE, TRUE),
    ('CONVERTED', 'Converted', 'Customer completed demo and registered or purchased', 4, TRUE, TRUE),
    ('REJECTED', 'Rejected', 'Spam, invalid contact, or out of service area', 5, TRUE, TRUE),
    ('CLOSED', 'Closed', 'Demo request completed and archived', 6, TRUE, TRUE)
ON CONFLICT (Code) DO NOTHING;


-- Seed: Priorities
INSERT INTO Priorities (Name, DisplayOrder, IsActive) VALUES
    ('Low', 1, TRUE),
    ('Medium', 2, TRUE),
    ('High', 3, TRUE),
    ('Urgent', 4, TRUE)
ON CONFLICT (Name) DO NOTHING;


-- Seed: Roles
INSERT INTO Roles (Name, Description, IsActive) VALUES
    ('Admin', 'Full administrative access across all service centres', TRUE),
    ('Employee', 'General workshop staff access', TRUE),
    ('Technician', 'Service mechanic with assigned ticket access', TRUE),
    ('Customer', 'Self-service customer portal access', TRUE)
ON CONFLICT (Name) DO NOTHING;


-- Seed: Groups
INSERT INTO Groups (Name, Description, IsActive) VALUES
    ('General', 'General workshop staff', TRUE),
    ('Mechanics', 'Cycle technicians and mechanics', TRUE),
    ('Inspection', 'Quality control and diagnostic specialists', TRUE),
    ('DeliveryBay', 'Pickup and delivery coordinators', TRUE)
ON CONFLICT (Name) DO NOTHING;


-- Seed: Default Central Service Centre
INSERT INTO ServiceCenters (Code, Name, Address, City, State, PostalCode, Country, PhoneNumber, Email, TimeZone, IsActive) VALUES
    ('MAIN', 'Freewheel Central Workshop', '100 Cycling Boulevard, Indiranagar', 'Bengaluru', 'Karnataka', '560038', 'India', '+919677673738', 'service@freewheel.app', 'Asia/Kolkata', TRUE)
ON CONFLICT (Code) DO NOTHING;


-- Seed: Service Categories
INSERT INTO ServiceCategories (Name, Description, DisplayOrder, IsActive) VALUES
    ('Periodic Maintenance', 'Routine check-ups, tune-ups, and safety adjustments', 1, TRUE),
    ('Drivetrain & Gears', 'Chain, cassette, derailleur tuning and replacements', 2, TRUE),
    ('Braking Systems', 'Brake pad replacement, cable tuning, and hydraulic bleeding', 3, TRUE),
    ('Wheels & Tires', 'Puncture repair, tire replacement, wheel truing, hub overhaul', 4, TRUE),
    ('Suspension & Frame', 'Fork service, headset adjustment, frame alignment', 5, TRUE)
ON CONFLICT (Name) DO NOTHING;


-- Seed: Core Services Catalog
INSERT INTO Services (Name, Code, Description, BasePrice, EstimatedDurationMinutes, HsnSacCode, GstRate, IsActive) VALUES
    ('General Tune-Up', 'SVC-GEN-01', 'Complete inspection, gear tuning, brake adjustment, chain lube, tire pressure', 499.00, 60, '998729', 18.00, TRUE),
    ('Comprehensive Overhaul', 'SVC-OVR-01', 'Complete teardown, degreasing, ultrasonic cleaning, repacking all bearings, full rebuild', 1999.00, 180, '998729', 18.00, TRUE),
    ('Hydraulic Brake Bleed', 'SVC-BRK-01', 'Complete mineral oil/DOT fluid flush and air bubble removal per caliper', 350.00, 45, '998729', 18.00, TRUE),
    ('Wheel Truing', 'SVC-WHL-01', 'Spoke tension balancing and lateral/radial truing per wheel', 250.00, 30, '998729', 18.00, TRUE),
    ('Drivetrain Deep Clean', 'SVC-DRV-01', 'Chain, cassette, chainrings off-bike solvent degreasing and hot waxing/lubrication', 599.00, 60, '998729', 18.00, TRUE)
ON CONFLICT (Name) DO NOTHING;


-- Seed: Essential Spare Parts
INSERT INTO Products (Sku, Name, Category, Description, UnitPrice, CostPrice, HsnSacCode, GstRate, IsActive) VALUES
    ('PRT-TUB-700C', 'Inner Tube 700x25-32c Presta', 'Tubes', 'Butyl rubber inner tube with 48mm Presta valve', 250.00, 140.00, '8714', 12.00, TRUE),
    ('PRT-TUB-29MTB', 'Inner Tube 29x2.1-2.4 Schrader', 'Tubes', 'Heavy-duty MTB inner tube with Schrader valve', 280.00, 160.00, '8714', 12.00, TRUE),
    ('PRT-PAD-DISC', 'Organic Disc Brake Pads (Shimano Compatible)', 'Brakes', 'High-modulation resin disc brake pads with spring', 450.00, 220.00, '8714', 12.00, TRUE),
    ('PRT-CHN-9SPD', '9-Speed Bicycle Chain with Quick Link', 'Drivetrain', 'Anti-rust treated 116-link chain with reusable master link', 850.00, 480.00, '8714', 12.00, TRUE),
    ('PRT-LUB-DRY', 'PTFE Dry Chain Lube (120ml)', 'Consumables', 'Long-lasting dust-shedding bicycle chain lubricant', 399.00, 210.00, '8714', 18.00, TRUE)
ON CONFLICT (Sku) DO NOTHING;


-- Seed: Initial Application Settings
INSERT INTO ApplicationSettings (SettingKey, SettingValue, DataType, Category, Description) VALUES
    ('Business.DefaultGstRate', '18.00', 'Decimal', 'Billing', 'Default GST rate percentage for general maintenance labor'),
    ('Business.WorkingHoursStart', '09:00', 'String', 'Operations', 'Daily workshop opening time in service center local timezone'),
    ('Business.WorkingHoursEnd', '19:00', 'String', 'Operations', 'Daily workshop closing time in service center local timezone'),
    ('Business.MaxDailyBookingSlots', '20', 'Integer', 'Operations', 'Maximum allowed self-booked customer appointments per day per centre'),
    ('Notifications.WhatsAppEnabled', 'true', 'Boolean', 'Notifications', 'Master switch for automated WhatsApp messaging'),
    ('Notifications.EmailEnabled', 'true', 'Boolean', 'Notifications', 'Master switch for AWS SES transactional emails')
ON CONFLICT (SettingKey) DO NOTHING;

-- =============================================================================
-- END OF REVISED DATABASE SCHEMA PROPOSAL (REVISION 5)
-- =============================================================================
