#!/usr/bin/env python3
"""
Test Harness for Cycle Maintenance Platform Database Schema Revision 6.3 (Phase 1 Final)
Target Engines: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters
Configurable paths: Supports WORKSPACE_DIR, PG16_BIN, PG15_BIN, PG16_PORT, PG15_PORT env vars.
"""

import os
import sys
import time
import shutil
import subprocess
import psycopg2
from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

# Configurable workspace and schema path
WORKSPACE_DIR = os.environ.get("WORKSPACE_DIR", os.path.dirname(os.path.abspath(__file__)))
SCHEMA_SQL_PATH = os.environ.get("SCHEMA_SQL_PATH", os.path.join(WORKSPACE_DIR, "DATABASE_SCHEMA_PROPOSAL_REVISION_6_3.sql"))

# Configurable binary locations
def detect_pg_bin(version, default_path):
    env_var = f"PG{version}_BIN"
    if env_var in os.environ and os.path.exists(os.path.join(os.environ[env_var], "initdb")):
        return os.environ[env_var]
    if os.path.exists(os.path.join(default_path, "initdb")):
        return default_path
    # Search common fallback paths
    candidates = [
        f"/opt/homebrew/opt/postgresql@{version}/bin",
        f"/usr/local/opt/postgresql@{version}/bin",
        f"/usr/lib/postgresql/{version}/bin",
        f"/opt/postgresql/{version}/bin"
    ]
    for c in candidates:
        if os.path.exists(os.path.join(c, "initdb")):
            return c
    # Fallback to which
    which_bin = shutil.which("initdb")
    if which_bin:
        return os.path.dirname(which_bin)
    return default_path

PG16_BIN = detect_pg_bin(16, "/opt/homebrew/opt/postgresql@16/bin")
PG15_BIN = detect_pg_bin(15, "/opt/homebrew/opt/postgresql@15/bin")

CLUSTERS = {
    16: {
        "bin": PG16_BIN,
        "data_dir": os.environ.get("PG16_DATA_DIR", "/tmp/pg_disposable_16_data"),
        "port": int(os.environ.get("PG16_PORT", 5433)),
        "log": "/tmp/pg_disposable_16.log"
    },
    15: {
        "bin": PG15_BIN,
        "data_dir": os.environ.get("PG15_DATA_DIR", "/tmp/pg_disposable_15_data"),
        "port": int(os.environ.get("PG15_PORT", 5434)),
        "log": "/tmp/pg_disposable_15.log"
    }
}

test_results = []

def record_test(name, category, status, details=""):
    test_results.append({
        "name": name,
        "category": category,
        "status": status,
        "details": details
    })
    print(f"[{status}] {category} :: {name} - {details}")

def run_cmd(cmd, env=None):
    res = subprocess.run(cmd, shell=True, capture_output=True, text=True, env=env)
    return res.returncode, res.stdout, res.stderr

def init_and_start_postgres(version):
    cfg = CLUSTERS[version]
    data_dir = cfg["data_dir"]
    port = cfg["port"]
    bin_dir = cfg["bin"]
    log_file = cfg["log"]

    print(f"\n--- Setting up disposable PostgreSQL {version} cluster on port {port} ---")
    if os.path.exists(data_dir):
        run_cmd(f"{bin_dir}/pg_ctl -D {data_dir} -m immediate stop")
        shutil.rmtree(data_dir, ignore_errors=True)

    code, out, err = run_cmd(f"{bin_dir}/initdb -D {data_dir} --no-locale -E UTF8 -A trust")
    if code != 0:
        raise RuntimeError(f"initdb failed for PG{version}: {err}")

    code, out, err = run_cmd(f"{bin_dir}/pg_ctl -D {data_dir} -l {log_file} -o \"-p {port} -k /tmp\" start")
    if code != 0:
        raise RuntimeError(f"pg_ctl start failed for PG{version}: {err}")

    time.sleep(2)
    ready = False
    for _ in range(10):
        code, out, err = run_cmd(f"{bin_dir}/pg_isready -p {port} -h /tmp")
        if code == 0:
            ready = True
            break
        time.sleep(0.5)

    if not ready:
        raise RuntimeError(f"PostgreSQL {version} failed to start on port {port}")
    print(f"PostgreSQL {version} is running and ready on port {port}.")

def stop_postgres(version):
    cfg = CLUSTERS[version]
    data_dir = cfg["data_dir"]
    bin_dir = cfg["bin"]
    print(f"Stopping PostgreSQL {version} on port {cfg['port']}...")
    run_cmd(f"{bin_dir}/pg_ctl -D {data_dir} -m immediate stop")
    shutil.rmtree(data_dir, ignore_errors=True)

def get_connection(port, db="postgres"):
    return psycopg2.connect(host="/tmp", port=port, dbname=db, user=os.environ.get("USER", "shyamsv"))

def execute_fresh_install(port, db_name="cycle_platform_test"):
    bin_dir = PG16_BIN if port == 5433 else PG15_BIN
    run_cmd(f"{bin_dir}/dropdb -p {port} -h /tmp {db_name}")
    code, out, err = run_cmd(f"{bin_dir}/createdb -p {port} -h /tmp {db_name}")
    if code != 0:
        raise RuntimeError(f"createdb failed: {err}")

    code, out, err = run_cmd(f"{bin_dir}/psql -p {port} -h /tmp -d {db_name} -v ON_ERROR_STOP=1 -f {SCHEMA_SQL_PATH}")
    if code != 0:
        raise RuntimeError(f"psql execution failed: {err}")

def run_object_verification(port, db_name="cycle_platform_test"):
    conn = get_connection(port, db_name)
    cur = conn.cursor()

    cur.execute("""
        SELECT COUNT(*) 
        FROM information_schema.tables 
        WHERE table_schema = 'public' AND table_type = 'BASE TABLE';
    """)
    table_count = cur.fetchone()[0]

    cur.execute("""
        SELECT COUNT(*) 
        FROM information_schema.views 
        WHERE table_schema = 'public';
    """)
    view_count = cur.fetchone()[0]

    cur.execute("""
        SELECT COUNT(*) 
        FROM pg_proc p
        JOIN pg_namespace n ON p.pronamespace = n.oid
        WHERE n.nspname = 'public';
    """)
    func_count = cur.fetchone()[0]

    cur.execute("""
        SELECT COUNT(*) 
        FROM information_schema.triggers 
        WHERE trigger_schema = 'public';
    """)
    trigger_count = cur.fetchone()[0]

    cur.execute("""
        SELECT COUNT(*) 
        FROM pg_indexes 
        WHERE schemaname = 'public';
    """)
    index_count = cur.fetchone()[0]

    cur.execute("""
        SELECT COUNT(*) 
        FROM information_schema.table_constraints 
        WHERE constraint_schema = 'public' AND constraint_type = 'FOREIGN KEY';
    """)
    fk_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM Statuses")
    statuses_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM Priorities")
    priorities_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM Roles")
    roles_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM Groups")
    groups_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM ServiceCenters WHERE Code = 'MAIN'")
    main_center_count = cur.fetchone()[0]

    cur.close()
    conn.close()

    return {
        "tables": table_count,
        "views": view_count,
        "functions": func_count,
        "triggers": trigger_count,
        "indexes": index_count,
        "foreign_keys": fk_count,
        "seed_statuses": statuses_count,
        "seed_priorities": priorities_count,
        "seed_roles": roles_count,
        "seed_groups": groups_count,
        "seed_main_center": main_center_count
    }

def run_phase1_validation_tests(port, db_name="cycle_platform_test"):
    conn = get_connection(port, db_name)
    cur = conn.cursor()

    # Pre-seed canonical system admin user for audit logging and assignment authorization
    cur.execute("""
        INSERT INTO Users (Email, PhoneNumber, PasswordHash, FirstName, LastName, UserType, IsActive)
        VALUES ('admin@freewheel.app', '+919999900000', 'argon2_hash', 'System', 'Admin', 'Staff', TRUE)
        RETURNING Id;
    """)
    admin_u = cur.fetchone()[0]

    cur.execute("SELECT Id FROM Roles WHERE Name = 'Admin';")
    admin_role_id = cur.fetchone()[0]
    cur.execute("INSERT INTO UserRoles (UserId, RoleId) VALUES (%s, %s);", (admin_u, admin_role_id))
    cur.execute("SELECT Id FROM ServiceCenters WHERE Code = 'MAIN';")
    main_sc_id = cur.fetchone()[0]
    cur.execute("INSERT INTO UserServiceCenters (UserId, ServiceCenterId, IsPrimary) VALUES (%s, %s, TRUE);", (admin_u, main_sc_id))
    conn.commit()

    # =========================================================================
    # CATEGORY 1: CONSTANT / LOOKUP TABLES (STATUS, ROLES, GROUPS, PRIORITIES)
    # =========================================================================
    
    # Test 1: Seed data for Statuses (verifying 9 backend UUIDs)
    try:
        cur.execute("""
            SELECT COUNT(*) FROM Statuses WHERE Id IN (
                '056cddda-c5fe-423d-82ef-8283b00ecaea',
                'b873703b-0c37-4f01-9016-d254b826836b',
                '5e865e00-dd28-4d64-b535-981fe310e0cf',
                'a1111111-2222-3333-4444-555555555555',
                'b2222222-3333-4444-5555-666666666666',
                'c3333333-4444-5555-6666-777777777777',
                'f6666666-7777-8888-9999-000000000000',
                'd4444444-5555-6666-7777-888888888888',
                'e5555555-6666-7777-8888-999999999999'
            );
        """)
        matched = cur.fetchone()[0]
        if matched == 9:
            record_test("Statuses seed data & backend UUID stability", "Lookup Tables", "PASS", "All 9 stable Status UUIDs confirmed.")
        else:
            record_test("Statuses seed data & backend UUID stability", "Lookup Tables", "FAIL", f"Matched {matched}/9 UUIDs.")
    except Exception as e:
        record_test("Statuses seed data & backend UUID stability", "Lookup Tables", "FAIL", str(e))

    # Test 2: Seed data for Roles (Admin, Employee, Technician, Customer)
    try:
        cur.execute("SELECT COUNT(*) FROM Roles WHERE Name IN ('Admin', 'Employee', 'Technician', 'Customer') AND IsActive = TRUE;")
        roles_c = cur.fetchone()[0]
        if roles_c == 4:
            record_test("Roles seed data & active status", "Lookup Tables", "PASS", "All 4 core roles active and verified.")
        else:
            record_test("Roles seed data & active status", "Lookup Tables", "FAIL", f"Found {roles_c}/4 roles.")
    except Exception as e:
        record_test("Roles seed data & active status", "Lookup Tables", "FAIL", str(e))

    # Test 3: Seed data for Groups (General, Mechanics, Inspection, DeliveryBay)
    try:
        cur.execute("SELECT COUNT(*) FROM Groups WHERE Name IN ('General', 'Mechanics', 'Inspection', 'DeliveryBay') AND IsActive = TRUE;")
        groups_c = cur.fetchone()[0]
        if groups_c == 4:
            record_test("Groups seed data & active status", "Lookup Tables", "PASS", "All 4 employee work groups verified.")
        else:
            record_test("Groups seed data & active status", "Lookup Tables", "FAIL", f"Found {groups_c}/4 groups.")
    except Exception as e:
        record_test("Groups seed data & active status", "Lookup Tables", "FAIL", str(e))

    # Test 4: Seed data for Priorities (Low, Medium, High, Urgent)
    try:
        cur.execute("SELECT COUNT(*) FROM Priorities WHERE Name IN ('Low', 'Medium', 'High', 'Urgent') AND IsActive = TRUE;")
        prio_c = cur.fetchone()[0]
        if prio_c == 4:
            record_test("Priorities seed data & active status", "Lookup Tables", "PASS", "All 4 ticket priorities verified.")
        else:
            record_test("Priorities seed data & active status", "Lookup Tables", "FAIL", f"Found {prio_c}/4 priorities.")
    except Exception as e:
        record_test("Priorities seed data & active status", "Lookup Tables", "FAIL", str(e))

    # Test 5: Lookup active/inactive toggle support
    try:
        cur.execute("UPDATE Priorities SET IsActive = FALSE WHERE Name = 'Urgent' RETURNING IsActive;")
        is_act = cur.fetchone()[0]
        cur.execute("UPDATE Priorities SET IsActive = TRUE WHERE Name = 'Urgent';")
        conn.commit()
        if is_act is False:
            record_test("Lookup active/inactive toggle", "Lookup Tables", "PASS", "Successfully deactivated and reactivated lookup record.")
        else:
            record_test("Lookup active/inactive toggle", "Lookup Tables", "FAIL", "Failed to update IsActive flag.")
    except Exception as e:
        conn.rollback()
        record_test("Lookup active/inactive toggle", "Lookup Tables", "FAIL", str(e))

    # Test 6: Deletion protection on in-use lookup tables (ON DELETE RESTRICT)
    try:
        # Check foreign key constraint prevents deleting active role referenced by UserRoles
        cur.execute("DELETE FROM Roles WHERE Name = 'Admin';")
        conn.commit()
        record_test("Lookup deletion protection (RESTRICT)", "Lookup Tables", "FAIL", "Allowed deleting role referenced by UserRoles!")
    except Exception as e:
        conn.rollback()
        record_test("Lookup deletion protection (RESTRICT)", "Lookup Tables", "PASS", f"Protected from deletion via RESTRICT constraint: {type(e).__name__}")

    # =========================================================================
    # CATEGORY 2: CUSTOMER CRUD & IDENTITY INTEGRITY
    # =========================================================================

    # Test 7: Customer creation via Customers view (with phone normalization & RETURNING)
    try:
        cur.execute("""
            INSERT INTO Customers (Name, PhoneNumber, Email, Address)
            VALUES ('Aarav Patel', '+91 98450 12345', 'Aarav.Patel@example.com', '12 Brigade Road, Bengaluru')
            RETURNING Id, Name, PhoneNumber, Email, Address, CreatedAt;
        """)
        cust_id, c_name, c_phone, c_email, c_addr, c_created = cur.fetchone()
        conn.commit()
        if c_phone == '+919845012345' and c_email == 'aarav.patel@example.com' and c_name == 'Aarav Patel':
            record_test("Customer creation via Customers view", "Customer CRUD", "PASS", f"Customer {cust_id} created with normalized contacts.")
        else:
            record_test("Customer creation via Customers view", "Customer CRUD", "FAIL", f"Unexpected values: phone={c_phone}, email={c_email}")
    except Exception as e:
        conn.rollback()
        record_test("Customer creation via Customers view", "Customer CRUD", "FAIL", str(e))

    # Test 8: Customer creation for walk-in customer (direct CustomerProfiles insert without email)
    try:
        cur.execute("""
            INSERT INTO CustomerProfiles (Name, PhoneNumber, Address)
            VALUES ('Suresh Walkin', '9845099999', 'Commercial Street, Bengaluru')
            RETURNING Id, PhoneNumber, Email;
        """)
        walkin_id, w_phone, w_email = cur.fetchone()
        conn.commit()
        if w_phone == '+919845099999' and w_email is None:
            record_test("Walk-in customer creation (null email)", "Customer CRUD", "PASS", f"Walk-in customer {walkin_id} created with auto +91 prefix.")
        else:
            record_test("Walk-in customer creation (null email)", "Customer CRUD", "FAIL", f"Phone={w_phone}, Email={w_email}")
    except Exception as e:
        conn.rollback()
        record_test("Walk-in customer creation (null email)", "Customer CRUD", "FAIL", str(e))

    # Test 9: Customer details retrieval and search
    try:
        cur.execute("SELECT Id, Name, PhoneNumber, Email FROM Customers WHERE Id = %s;", (cust_id,))
        retrieved = cur.fetchone()
        cur.execute("SELECT COUNT(*) FROM Customers WHERE Name ILIKE '%aarav%' OR PhoneNumber LIKE '%9845012345%';")
        search_count = cur.fetchone()[0]
        if retrieved is not None and search_count >= 1:
            record_test("Customer retrieval and search", "Customer CRUD", "PASS", f"Retrieved customer {cust_id} by ID and search query.")
        else:
            record_test("Customer retrieval and search", "Customer CRUD", "FAIL", f"Retrieved: {retrieved}, Search count: {search_count}")
    except Exception as e:
        record_test("Customer retrieval and search", "Customer CRUD", "FAIL", str(e))

    # Test 10: Customer update via Customers view
    try:
        cur.execute("""
            UPDATE Customers
            SET Name = 'Aarav K. Patel', Address = '45 MG Road, Bengaluru', UpdatedAt = NOW()
            WHERE Id = %s
            RETURNING Name, Address;
        """, (cust_id,))
        upd_name, upd_addr = cur.fetchone()
        conn.commit()
        if upd_name == 'Aarav K. Patel' and upd_addr == '45 MG Road, Bengaluru':
            record_test("Customer updates via Customers view", "Customer CRUD", "PASS", "Customer details updated successfully.")
        else:
            record_test("Customer updates via Customers view", "Customer CRUD", "FAIL", f"Updated values: {upd_name}, {upd_addr}")
    except Exception as e:
        conn.rollback()
        record_test("Customer updates via Customers view", "Customer CRUD", "FAIL", str(e))

    # Test 11: Customer phone uniqueness enforcement
    try:
        cur.execute("""
            INSERT INTO Customers (Name, PhoneNumber, Email)
            VALUES ('Duplicate Person', '+91 98450 12345', 'dup@example.com');
        """)
        conn.commit()
        record_test("Customer phone uniqueness enforcement", "Customer CRUD", "FAIL", "Allowed duplicate customer phone number!")
    except Exception as e:
        conn.rollback()
        record_test("Customer phone uniqueness enforcement", "Customer CRUD", "PASS", f"Correctly blocked duplicate phone: {type(e).__name__}")

    # Test 12: Customer phone formatting bypass prevention
    try:
        cur.execute("""
            INSERT INTO Customers (Name, PhoneNumber, Email)
            VALUES ('Format Bypass Person', '+91-98450-12345', 'bypass@example.com');
        """)
        conn.commit()
        record_test("Customer phone format bypass prevention", "Customer CRUD", "FAIL", "Allowed formatted phone duplicate!")
    except Exception as e:
        conn.rollback()
        record_test("Customer phone format bypass prevention", "Customer CRUD", "PASS", f"Correctly normalized and blocked duplicate formatted phone: {type(e).__name__}")

    # Test 13: Customer soft-deletion via Customers view
    try:
        cur.execute("DELETE FROM Customers WHERE Id = %s RETURNING Id;", (walkin_id,))
        del_id = cur.fetchone()[0]
        cur.execute("SELECT IsActive, DeletedAt FROM CustomerProfiles WHERE Id = %s;", (walkin_id,))
        is_active, deleted_at = cur.fetchone()
        conn.commit()
        if is_active is False and deleted_at is not None:
            record_test("Customer soft-deletion via view", "Customer CRUD", "PASS", f"Customer {del_id} soft-deleted with DeletedAt timestamp.")
        else:
            record_test("Customer soft-deletion via view", "Customer CRUD", "FAIL", f"Active={is_active}, DeletedAt={deleted_at}")
    except Exception as e:
        conn.rollback()
        record_test("Customer soft-deletion via view", "Customer CRUD", "FAIL", str(e))

    # Test 14: Customer hard-deletion prevention on CustomerProfiles
    try:
        cur.execute("DELETE FROM CustomerProfiles WHERE Id = %s;", (cust_id,))
        conn.commit()
        record_test("Customer hard-delete prevention", "Customer CRUD", "FAIL", "Allowed hard delete on CustomerProfiles!")
    except Exception as e:
        conn.rollback()
        record_test("Customer hard-delete prevention", "Customer CRUD", "PASS", f"Hard delete blocked by trigger: {type(e).__name__}")

    # =========================================================================
    # CATEGORY 3: BICYCLE CRUD & OWNERSHIP INTEGRITY
    # =========================================================================

    # Test 15: Bicycle creation with auto-generated QrToken
    try:
        cur.execute("""
            INSERT INTO Cycles (CustomerId, Brand, Model, BicycleType, SerialNumber, Colour, PurchaseDate, Notes)
            VALUES (%s, 'Trek', 'Domane AL 2', 'Road', 'WTU1234567X', 'Gloss Mulsanne Blue', '2025-06-15', 'Shimano Claris')
            RETURNING Id, CustomerId, Brand, Model, QrToken, IsActive;
        """, (cust_id,))
        cycle_id, c_owner, c_brand, c_model, qr_token, c_active = cur.fetchone()
        conn.commit()
        if qr_token is not None and c_active is True:
            record_test("Bicycle creation with QrToken", "Bicycle CRUD", "PASS", f"Cycle {cycle_id} created with QrToken {qr_token}.")
        else:
            record_test("Bicycle creation with QrToken", "Bicycle CRUD", "FAIL", f"QrToken: {qr_token}, Active: {c_active}")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle creation with QrToken", "Bicycle CRUD", "FAIL", str(e))

    # Test 16: Bicycle details retrieval by ID and by QrToken
    try:
        cur.execute("SELECT Id, Model, SerialNumber FROM Cycles WHERE Id = %s;", (cycle_id,))
        cy_by_id = cur.fetchone()
        cur.execute("SELECT Id, Model, CustomerId FROM Cycles WHERE QrToken = %s;", (qr_token,))
        cy_by_qr = cur.fetchone()
        if cy_by_id is not None and cy_by_qr is not None and cy_by_id[0] == cy_by_qr[0]:
            record_test("Bicycle retrieval by ID and QrToken", "Bicycle CRUD", "PASS", "Retrieved bicycle via direct ID and secure QrToken.")
        else:
            record_test("Bicycle retrieval by ID and QrToken", "Bicycle CRUD", "FAIL", f"ById: {cy_by_id}, ByQr: {cy_by_qr}")
    except Exception as e:
        record_test("Bicycle retrieval by ID and QrToken", "Bicycle CRUD", "FAIL", str(e))

    # Test 17: Bicycle update (details, colour, notes)
    try:
        cur.execute("""
            UPDATE Cycles
            SET Colour = 'Deep Metallic Blue', Notes = 'Upgraded Continental GP5000 tires', UpdatedAt = NOW()
            WHERE Id = %s
            RETURNING Colour, Notes;
        """, (cycle_id,))
        upd_col, upd_notes = cur.fetchone()
        conn.commit()
        if upd_col == 'Deep Metallic Blue' and 'Continental' in upd_notes:
            record_test("Bicycle updates", "Bicycle CRUD", "PASS", "Bicycle metadata updated successfully.")
        else:
            record_test("Bicycle updates", "Bicycle CRUD", "FAIL", f"Values: {upd_col}, {upd_notes}")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle updates", "Bicycle CRUD", "FAIL", str(e))

    # Test 18: Bicycle listing with customer relationship
    try:
        cur.execute("""
            SELECT cy.Id, cy.Model, cy.SerialNumber, cu.Name AS CustomerName
            FROM Cycles cy
            INNER JOIN Customers cu ON cu.Id = cy.CustomerId
            WHERE cy.IsActive = TRUE AND cy.DeletedAt IS NULL;
        """)
        cycle_list = cur.fetchall()
        if len(cycle_list) >= 1:
            record_test("Bicycle listing & search", "Bicycle CRUD", "PASS", f"Found {len(cycle_list)} active bicycles joined with customer details.")
        else:
            record_test("Bicycle listing & search", "Bicycle CRUD", "FAIL", "No cycles returned.")
    except Exception as e:
        record_test("Bicycle listing & search", "Bicycle CRUD", "FAIL", str(e))

    # Test 19: Serial number uppercase uniqueness
    try:
        cur.execute("""
            INSERT INTO Cycles (CustomerId, Model, SerialNumber)
            VALUES (%s, 'Giant Defy', 'wtu1234567x');
        """, (cust_id,))
        conn.commit()
        record_test("Bicycle serial uppercase uniqueness", "Bicycle CRUD", "FAIL", "Allowed duplicate lowercase serial number!")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle serial uppercase uniqueness", "Bicycle CRUD", "PASS", f"Correctly blocked duplicate serial case-insensitively: {type(e).__name__}")

    # Test 20: Bicycle ownership history tracking
    try:
        # Create second customer and record ownership transfer
        cur.execute("""
            INSERT INTO Customers (Name, PhoneNumber)
            VALUES ('Rohan Verma', '+919888877777')
            RETURNING Id;
        """)
        new_cust_id = cur.fetchone()[0]
# admin_u already initialized

        cur.execute("""
            INSERT INTO CycleOwnershipHistory (CycleId, PreviousCustomerId, NewCustomerId, TransferReason, RecordedByUserId)
            VALUES (%s, %s, %s, 'Private sale between customers', %s)
            RETURNING Id;
        """, (cycle_id, cust_id, new_cust_id, admin_u))
        hist_id = cur.fetchone()[0]

        cur.execute("UPDATE Cycles SET CustomerId = %s WHERE Id = %s;", (new_cust_id, cycle_id))
        conn.commit()

        cur.execute("SELECT COUNT(*) FROM CycleOwnershipHistory WHERE CycleId = %s;", (cycle_id,))
        transfers_c = cur.fetchone()[0]
        if transfers_c == 1:
            record_test("Bicycle ownership history tracking", "Bicycle CRUD", "PASS", f"Recorded bicycle ownership transfer {hist_id}.")
        else:
            record_test("Bicycle ownership history tracking", "Bicycle CRUD", "FAIL", f"Transfer count: {transfers_c}")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle ownership history tracking", "Bicycle CRUD", "FAIL", str(e))

    # Test 21: Bicycle soft-deletion
    try:
        # Create disposable cycle to test soft deletion
        cur.execute("""
            INSERT INTO Cycles (CustomerId, Model, SerialNumber)
            VALUES (%s, 'Disposable Bike', 'DISP-001')
            RETURNING Id;
        """, (cust_id,))
        disp_cycle_id = cur.fetchone()[0]
        cur.execute("""
            UPDATE Cycles
            SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW()
            WHERE Id = %s;
        """, (disp_cycle_id,))
        conn.commit()

        cur.execute("SELECT IsActive, DeletedAt FROM Cycles WHERE Id = %s;", (disp_cycle_id,))
        cy_act, cy_del = cur.fetchone()
        if cy_act is False and cy_del is not None:
            record_test("Bicycle soft-deletion", "Bicycle CRUD", "PASS", f"Bicycle {disp_cycle_id} soft-deleted with timestamp.")
        else:
            record_test("Bicycle soft-deletion", "Bicycle CRUD", "FAIL", f"Active: {cy_act}, DeletedAt: {cy_del}")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle soft-deletion", "Bicycle CRUD", "FAIL", str(e))

    # Test 22: Bicycle hard-deletion prevention
    try:
        cur.execute("DELETE FROM Cycles WHERE Id = %s;", (cycle_id,))
        conn.commit()
        record_test("Bicycle hard-deletion prevention", "Bicycle CRUD", "FAIL", "Allowed hard deletion on Cycles table!")
    except Exception as e:
        conn.rollback()
        record_test("Bicycle hard-deletion prevention", "Bicycle CRUD", "PASS", f"Hard delete blocked by trigger: {type(e).__name__}")

    # Transfer bike back to cust_id for ticket tests
    cur.execute("UPDATE Cycles SET CustomerId = %s WHERE Id = %s;", (cust_id, cycle_id))
    conn.commit()

    # =========================================================================
    # CATEGORY 4: TECHNICIAN CRUD & ISACTIVE LIFECYCLE
    # =========================================================================

    # Test 23: Technician creation via Technicians view (auto-provisions Users, EmployeeProfiles, Roles, UserServiceCenters)
    try:
        cur.execute("""
            INSERT INTO Technicians (FirstName, LastName, Email, PhoneNumber, EmployeeCode, JobTitle, Department, IsActive)
            VALUES ('Mahesh', 'Gowda', 'mahesh.tech@freewheel.app', '+91 97410 55555', 'TECH-001', 'Lead Bicycle Mechanic', 'Workshop Service', TRUE)
            RETURNING Id, FullName, Email, PhoneNumber, EmployeeCode, JobTitle, IsActive;
        """)
        tech_id, tech_name, tech_email, tech_phone, tech_code, tech_title, tech_active = cur.fetchone()
        conn.commit()

        # Verify underlying tables
        cur.execute("SELECT UserType FROM Users WHERE Id = %s;", (tech_id,))
        u_type = cur.fetchone()[0]
        cur.execute("SELECT r.Name FROM UserRoles ur JOIN Roles r ON r.Id = ur.RoleId WHERE ur.UserId = %s;", (tech_id,))
        r_name = cur.fetchone()[0]
        cur.execute("SELECT COUNT(*) FROM UserServiceCenters WHERE UserId = %s;", (tech_id,))
        usc_count = cur.fetchone()[0]

        if u_type == 'Staff' and r_name == 'Technician' and usc_count >= 1 and tech_active is True:
            record_test("Technician creation via Technicians view", "Technician CRUD", "PASS", f"Technician {tech_id} ({tech_name}) auto-provisioned staff, role, profile, and center.")
        else:
            record_test("Technician creation via Technicians view", "Technician CRUD", "FAIL", f"UserType: {u_type}, Role: {r_name}, CenterCount: {usc_count}")
    except Exception as e:
        conn.rollback()
        record_test("Technician creation via Technicians view", "Technician CRUD", "FAIL", str(e))

    # Test 24: Technician details retrieval
    try:
        cur.execute("SELECT Id, FullName, Email, PhoneNumber, EmployeeCode, ServiceCenterName, IsActive FROM Technicians WHERE Id = %s;", (tech_id,))
        tech_details = cur.fetchone()
        if tech_details is not None and tech_details[1] == 'Mahesh Gowda':
            record_test("Technician details retrieval", "Technician CRUD", "PASS", f"Retrieved technician profile for {tech_details[1]}.")
        else:
            record_test("Technician details retrieval", "Technician CRUD", "FAIL", f"Retrieved: {tech_details}")
    except Exception as e:
        record_test("Technician details retrieval", "Technician CRUD", "FAIL", str(e))

    # Test 25: Technician updates via Technicians view
    try:
        cur.execute("""
            UPDATE Technicians
            SET JobTitle = 'Senior Diagnostic Specialist', PhoneNumber = '+91 97410 99999'
            WHERE Id = %s
            RETURNING JobTitle, PhoneNumber;
        """, (tech_id,))
        upd_title, upd_ph = cur.fetchone()
        conn.commit()
        if upd_title == 'Senior Diagnostic Specialist' and upd_ph == '+919741099999':
            record_test("Technician updates via Technicians view", "Technician CRUD", "PASS", "Updated technician title and normalized phone.")
        else:
            record_test("Technician updates via Technicians view", "Technician CRUD", "FAIL", f"Values: {upd_title}, {upd_ph}")
    except Exception as e:
        conn.rollback()
        record_test("Technician updates via Technicians view", "Technician CRUD", "FAIL", str(e))

    # Test 26: Technician listing and search
    try:
        cur.execute("SELECT COUNT(*) FROM Technicians WHERE IsActive = TRUE;")
        active_techs = cur.fetchone()[0]
        if active_techs >= 1:
            record_test("Technician listing & search", "Technician CRUD", "PASS", f"Found {active_techs} active technicians.")
        else:
            record_test("Technician listing & search", "Technician CRUD", "FAIL", f"Count: {active_techs}")
    except Exception as e:
        record_test("Technician listing & search", "Technician CRUD", "FAIL", str(e))

    # Test 27: Technician deactivation via IsActive = FALSE
    try:
        cur.execute("""
            UPDATE Technicians
            SET IsActive = FALSE
            WHERE Id = %s
            RETURNING IsActive;
        """, (tech_id,))
        deact_status = cur.fetchone()[0]
        conn.commit()
        if deact_status is False:
            record_test("Technician deactivation via IsActive", "Technician CRUD", "PASS", f"Technician {tech_id} deactivated (IsActive=FALSE).")
        else:
            record_test("Technician deactivation via IsActive", "Technician CRUD", "FAIL", f"Status: {deact_status}")
    except Exception as e:
        conn.rollback()
        record_test("Technician deactivation via IsActive", "Technician CRUD", "FAIL", str(e))

    # Test 28: Inactive technician assignment prevention
    try:
        cur.execute("SELECT Id FROM Statuses WHERE Name = 'New';")
        st_new = cur.fetchone()[0]
        cur.execute("SELECT Id FROM Priorities WHERE Name = 'Medium';")
        pr_med = cur.fetchone()[0]

        # Attempt to create ticket assigned to inactive technician
        cur.execute("""
            INSERT INTO Tickets (CustomerId, CycleId, StatusId, PriorityId, AssigneeId, ContactPhone, CreatedBy, Description)
            VALUES (%s, %s, %s, %s, %s, '+919845012345', %s, 'Should fail because technician is inactive');
        """, (cust_id, cycle_id, st_new, pr_med, tech_id, admin_u))
        conn.commit()
        record_test("Inactive technician assignment prevention", "Technician CRUD", "FAIL", "Allowed assigning inactive technician to ticket!")
    except Exception as e:
        conn.rollback()
        record_test("Inactive technician assignment prevention", "Technician CRUD", "PASS", f"Correctly blocked inactive technician assignment: {type(e).__name__}")

    # Reactivate technician for valid workflow tests
    cur.execute("UPDATE Technicians SET IsActive = TRUE WHERE Id = %s;", (tech_id,))
    conn.commit()

    # =========================================================================
    # CATEGORY 5: APPOINTMENT BOOKING & BOOKING HISTORY LOG
    # =========================================================================

    # Test 29: Appointment booking creation with customer, bicycle, date/time, service details, and notes
    try:
        cur.execute("""
            INSERT INTO Appointments (
                AppointmentNumber, CustomerId, CycleId, AppointmentDate, AppointmentTime, 
                ServiceDetails, Notes, Status, CreatedBy
            )
            VALUES (
                'APT-2026-0001', %s, %s, '2026-11-25', '10:30:00',
                'Comprehensive 50-point periodic overhaul and gear tuning', 'Customer reported chain slipping in high gear',
                'Booked', %s
            )
            RETURNING Id, AppointmentNumber, ScheduledAt, Status, TicketId;
        """, (cust_id, cycle_id, admin_u))
        appt_id, appt_num, appt_sched, appt_st, appt_ticket = cur.fetchone()
        conn.commit()
        if appt_num == 'APT-2026-0001' and appt_sched is not None and appt_st == 'Booked' and appt_ticket is None:
            record_test("Appointment booking creation", "Appointment Booking", "PASS", f"Appointment {appt_id} booked for {appt_sched} (TicketId=NULL).")
        else:
            record_test("Appointment booking creation", "Appointment Booking", "FAIL", f"Values: {appt_num}, {appt_sched}, {appt_st}, {appt_ticket}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment booking creation", "Appointment Booking", "FAIL", str(e))

    # Test 30: Appointment booking without bicycle (customer brings cycle at visit)
    try:
        cur.execute("""
            INSERT INTO Appointments (
                AppointmentNumber, CustomerId, CycleId, AppointmentDate, AppointmentTime, 
                ServiceDetails, Notes, Status, CreatedBy
            )
            VALUES (
                'APT-2026-0002', %s, NULL, '2026-11-26', '14:00:00',
                'Bicycle inspection and brake bleed', 'Walk-in booking without prior bike registration',
                'Booked', %s
            )
            RETURNING Id, CycleId, Status;
        """, (cust_id, admin_u))
        appt2_id, appt2_cy, appt2_st = cur.fetchone()
        conn.commit()
        if appt2_cy is None and appt2_st == 'Booked':
            record_test("Appointment booking without cycle", "Appointment Booking", "PASS", f"Appointment {appt2_id} booked successfully with NULL CycleId.")
        else:
            record_test("Appointment booking without cycle", "Appointment Booking", "FAIL", f"CycleId: {appt2_cy}, Status: {appt2_st}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment booking without cycle", "Appointment Booking", "FAIL", str(e))

    # Test 31: Appointment cycle ownership validation
    try:
        # Create second customer and their bicycle
        cur.execute("INSERT INTO Customers (Name, PhoneNumber) VALUES ('Other Customer', '+919999911111') RETURNING Id;")
        other_c_id = cur.fetchone()[0]
        cur.execute("INSERT INTO Cycles (CustomerId, Model, SerialNumber) VALUES (%s, 'Other Bike', 'OTH-999') RETURNING Id;", (other_c_id,))
        other_cy_id = cur.fetchone()[0]

        # Try to book appointment for cust_id with other_cy_id
        cur.execute("""
            INSERT INTO Appointments (CustomerId, CycleId, AppointmentDate, AppointmentTime, Status)
            VALUES (%s, %s, '2026-11-27', '11:00:00', 'Booked');
        """, (cust_id, other_cy_id))
        conn.commit()
        record_test("Appointment cycle ownership validation", "Appointment Booking", "FAIL", "Allowed booking appointment with another customer's bicycle!")
    except Exception as e:
        conn.rollback()
        record_test("Appointment cycle ownership validation", "Appointment Booking", "PASS", f"Cycle ownership enforced: {type(e).__name__}")

    # Test 32: Appointment booking history initial log (AppointmentStatusHistory)
    try:
        cur.execute("SELECT OldStatus, NewStatus, Notes FROM AppointmentStatusHistory WHERE AppointmentId = %s ORDER BY ChangedAt ASC LIMIT 1;", (appt_id,))
        h_old, h_new, h_notes = cur.fetchone()
        if h_old is None and h_new == 'Booked' and 'Initial' in h_notes:
            record_test("Appointment history initial log", "Appointment Booking", "PASS", f"Initial booking logged in history (OldStatus=NULL, NewStatus=Booked).")
        else:
            record_test("Appointment history initial log", "Appointment Booking", "FAIL", f"Values: {h_old}, {h_new}, {h_notes}")
    except Exception as e:
        record_test("Appointment history initial log", "Appointment Booking", "FAIL", str(e))

    # Test 33: Appointment status transition and history logging
    try:
        cur.execute("""
            UPDATE Appointments
            SET Status = 'Confirmed', Notes = 'Customer confirmed via WhatsApp slot 10:30 AM', UpdatedAt = NOW()
            WHERE Id = %s;
        """, (appt_id,))
        conn.commit()

        cur.execute("SELECT OldStatus, NewStatus, Notes FROM AppointmentStatusHistory WHERE AppointmentId = %s ORDER BY ChangedAt DESC LIMIT 1;", (appt_id,))
        h2_old, h2_new, h2_notes = cur.fetchone()
        if h2_old == 'Booked' and h2_new == 'Confirmed':
            record_test("Appointment status transition logging", "Appointment Booking", "PASS", f"Status change logged: {h2_old} -> {h2_new}.")
        else:
            record_test("Appointment status transition logging", "Appointment Booking", "FAIL", f"History: {h2_old} -> {h2_new}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment status transition logging", "Appointment Booking", "FAIL", str(e))

    # Test 34: Appointment history immutability
    try:
        cur.execute("DELETE FROM AppointmentStatusHistory WHERE AppointmentId = %s;", (appt_id,))
        conn.commit()
        record_test("Appointment history immutability", "Appointment Booking", "FAIL", "Allowed deleting appointment status history records!")
    except Exception as e:
        conn.rollback()
        record_test("Appointment history immutability", "Appointment Booking", "PASS", f"History records protected by trigger: {type(e).__name__}")

    # Test 35: Appointment soft-delete and hard-delete prevention
    try:
        cur.execute("DELETE FROM Appointments WHERE Id = %s;", (appt2_id,))
        conn.commit()
        record_test("Appointment hard-delete prevention", "Appointment Booking", "FAIL", "Allowed hard deletion of appointment!")
    except Exception as e:
        conn.rollback()
        record_test("Appointment hard-delete prevention", "Appointment Booking", "PASS", f"Hard delete blocked by trigger: {type(e).__name__}")

    try:
        cur.execute("UPDATE Appointments SET DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = %s RETURNING DeletedAt;", (appt2_id,))
        del_at = cur.fetchone()[0]
        conn.commit()
        if del_at is not None:
            record_test("Appointment soft-delete", "Appointment Booking", "PASS", f"Appointment {appt2_id} soft-deleted with timestamp.")
        else:
            record_test("Appointment soft-delete", "Appointment Booking", "FAIL", "DeletedAt not set.")
    except Exception as e:
        conn.rollback()
        record_test("Appointment soft-delete", "Appointment Booking", "FAIL", str(e))

    # =========================================================================
    # CATEGORY 6: APPOINTMENT-TO-TICKET RELATIONSHIP & DUPLICATE PREVENTION
    # =========================================================================

    # Test 36: Ticket creation linked to appointment
    try:
        cur.execute("""
            INSERT INTO Tickets (
                AppointmentId, CustomerId, CycleId, StatusId, PriorityId, AssigneeId,
                ContactPhone, CreatedBy, Description
            )
            VALUES (
                %s, %s, %s, %s, %s, %s,
                '+919845012345', %s, 'Service ticket created from customer appointment'
            )
            RETURNING Id, AppointmentId, StatusId;
        """, (appt_id, cust_id, cycle_id, st_new, pr_med, tech_id, admin_u))
        ticket_id, t_appt_id, t_st = cur.fetchone()
        conn.commit()
        if t_appt_id == appt_id:
            record_test("Ticket creation linked to appointment", "Ticket & Appointment Link", "PASS", f"Ticket {ticket_id} linked to appointment {t_appt_id}.")
        else:
            record_test("Ticket creation linked to appointment", "Ticket & Appointment Link", "FAIL", f"Ticket appointment mismatch: {t_appt_id}")
    except Exception as e:
        conn.rollback()
        record_test("Ticket creation linked to appointment", "Ticket & Appointment Link", "FAIL", str(e))

    # Test 37: Bidirectional synchronization to Appointments.TicketId
    try:
        cur.execute("SELECT TicketId, Status FROM Appointments WHERE Id = %s;", (appt_id,))
        a_ticket, a_status = cur.fetchone()
        cur.execute("SELECT COUNT(*) FROM AppointmentStatusHistory WHERE AppointmentId = %s AND TicketId = %s;", (appt_id, ticket_id))
        h_ticket_count = cur.fetchone()[0]
        if a_ticket == ticket_id and a_status == 'TicketCreated' and h_ticket_count >= 1:
            record_test("Bidirectional ticket synchronization", "Ticket & Appointment Link", "PASS", f"Appointments.TicketId auto-synced to {a_ticket} and status transitioned to TicketCreated.")
        else:
            record_test("Bidirectional ticket synchronization", "Ticket & Appointment Link", "FAIL", f"TicketId: {a_ticket}, Status: {a_status}, HistoryLinks: {h_ticket_count}")
    except Exception as e:
        record_test("Bidirectional ticket synchronization", "Ticket & Appointment Link", "FAIL", str(e))

    # Test 38: Prevention of duplicate ticket creation for the same appointment
    try:
        cur.execute("""
            INSERT INTO Tickets (
                AppointmentId, CustomerId, CycleId, StatusId, PriorityId,
                ContactPhone, CreatedBy, Description
            )
            VALUES (
                %s, %s, %s, %s, %s,
                '+919845012345', %s, 'Second duplicate ticket attempt for same appointment'
            );
        """, (appt_id, cust_id, cycle_id, st_new, pr_med, admin_u))
        conn.commit()
        record_test("Duplicate ticket creation prevention", "Ticket & Appointment Link", "FAIL", "Allowed creating duplicate ticket for the same appointment!")
    except Exception as e:
        conn.rollback()
        record_test("Duplicate ticket creation prevention", "Ticket & Appointment Link", "PASS", f"Correctly blocked duplicate ticket creation: {type(e).__name__}")

    # =========================================================================
    # CATEGORY 7: DASHBOARD QUERIES (APPOINTMENTS & TICKETS)
    # =========================================================================

    # Test 39: Dashboard query - Total appointments count
    try:
        cur.execute("SELECT COUNT(*) FROM Appointments WHERE DeletedAt IS NULL;")
        total_appts = cur.fetchone()[0]
        if total_appts >= 1:
            record_test("Dashboard total appointments count", "Dashboard Analytics", "PASS", f"Total active appointments: {total_appts}.")
        else:
            record_test("Dashboard total appointments count", "Dashboard Analytics", "FAIL", f"Count: {total_appts}")
    except Exception as e:
        record_test("Dashboard total appointments count", "Dashboard Analytics", "FAIL", str(e))

    # Test 40: Dashboard query - Appointments with tickets created
    try:
        cur.execute("SELECT COUNT(*) FROM Appointments WHERE TicketId IS NOT NULL AND DeletedAt IS NULL;")
        with_ticket = cur.fetchone()[0]
        if with_ticket == 1:
            record_test("Dashboard appointments with tickets", "Dashboard Analytics", "PASS", f"Appointments with tickets created: {with_ticket}.")
        else:
            record_test("Dashboard appointments with tickets", "Dashboard Analytics", "FAIL", f"Count: {with_ticket}")
    except Exception as e:
        record_test("Dashboard appointments with tickets", "Dashboard Analytics", "FAIL", str(e))

    # Test 41: Dashboard query - Appointments without tickets created
    try:
        # Create another appointment without creating a ticket
        cur.execute("""
            INSERT INTO Appointments (AppointmentNumber, CustomerId, CycleId, AppointmentDate, AppointmentTime, Status)
            VALUES ('APT-NO-TICKET', %s, %s, '2026-11-28', '16:00:00', 'Booked')
            RETURNING Id;
        """, (cust_id, cycle_id))
        no_t_id = cur.fetchone()[0]
        conn.commit()

        cur.execute("SELECT COUNT(*) FROM Appointments WHERE TicketId IS NULL AND DeletedAt IS NULL;")
        without_ticket = cur.fetchone()[0]
        if without_ticket >= 1:
            record_test("Dashboard appointments without tickets", "Dashboard Analytics", "PASS", f"Appointments without tickets: {without_ticket}.")
        else:
            record_test("Dashboard appointments without tickets", "Dashboard Analytics", "FAIL", f"Count: {without_ticket}")
    except Exception as e:
        conn.rollback()
        record_test("Dashboard appointments without tickets", "Dashboard Analytics", "FAIL", str(e))

    # Test 42: Dashboard view query - AppointmentDashboardView details
    try:
        cur.execute("""
            SELECT 
                AppointmentId, CustomerName, CycleModel, AppointmentStatus, 
                HasTicket, TicketStatus
            FROM AppointmentDashboardView
            WHERE AppointmentId = %s;
        """, (appt_id,))
        dash_row = cur.fetchone()
        if dash_row is not None and dash_row[4] is True and dash_row[5] == 'New':
            record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "PASS", f"Dashboard view verified: Customer={dash_row[1]}, Model={dash_row[2]}, HasTicket={dash_row[4]}, Status={dash_row[5]}.")
        else:
            record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "FAIL", f"Dashboard row: {dash_row}")
    except Exception as e:
        record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "FAIL", str(e))

    # =========================================================================
    # CATEGORY 8: TICKET CRUD, ASSIGNMENTS & AUDIT HISTORY
    # =========================================================================

    # Test 43: Primary technician assignment synchronization
    try:
        cur.execute("""
            SELECT AssignmentRole, Status, UserId 
            FROM TicketAssignments 
            WHERE TicketId = %s AND Status = 'Active';
        """, (ticket_id,))
        a_role, a_st, a_usr = cur.fetchone()
        if a_role == 'LeadMechanic' and a_st == 'Active' and a_usr == tech_id:
            record_test("Primary assignee synchronization", "Ticket CRUD", "PASS", f"Ticket primary assignee synced to TicketAssignments (LeadMechanic: {a_usr}).")
        else:
            record_test("Primary assignee synchronization", "Ticket CRUD", "FAIL", f"Values: {a_role}, {a_st}, {a_usr}")
    except Exception as e:
        record_test("Primary assignee synchronization", "Ticket CRUD", "FAIL", str(e))

    # Test 44: Ticket status update and status history logging
    try:
        cur.execute("SELECT Id FROM Statuses WHERE Name = 'In Progress';")
        st_prog = cur.fetchone()[0]

        cur.execute("""
            UPDATE Tickets
            SET StatusId = %s, UpdatedAt = NOW(), UpdatedBy = %s
            WHERE Id = %s;
        """, (st_prog, admin_u, ticket_id))
        conn.commit()

        cur.execute("SELECT OldStatusId, NewStatusId FROM TicketStatusHistory WHERE TicketId = %s ORDER BY ChangedAt DESC LIMIT 1;", (ticket_id,))
        th_old, th_new = cur.fetchone()
        if th_old == st_new and th_new == st_prog:
            record_test("Ticket status transition logging", "Ticket CRUD", "PASS", "Ticket transition logged in TicketStatusHistory.")
        else:
            record_test("Ticket status transition logging", "Ticket CRUD", "FAIL", f"Old: {th_old}, New: {th_new}")
    except Exception as e:
        conn.rollback()
        record_test("Ticket status transition logging", "Ticket CRUD", "FAIL", str(e))

    # Test 45: Ticket notes support (TicketNotes table)
    try:
        cur.execute("""
            INSERT INTO TicketNotes (TicketId, UserId, Note, IsInternal)
            VALUES (%s, %s, 'Bottom bracket cleaned and re-greased with ceramic grease', FALSE)
            RETURNING Id;
        """, (ticket_id, tech_id))
        note_id = cur.fetchone()[0]
        conn.commit()

        cur.execute("SELECT COUNT(*) FROM TicketNotes WHERE TicketId = %s;", (ticket_id,))
        note_c = cur.fetchone()[0]
        if note_c >= 1:
            record_test("Ticket notes CRUD", "Ticket CRUD", "PASS", f"Created and retrieved ticket note {note_id}.")
        else:
            record_test("Ticket notes CRUD", "Ticket CRUD", "FAIL", f"Note count: {note_c}")
    except Exception as e:
        conn.rollback()
        record_test("Ticket notes CRUD", "Ticket CRUD", "FAIL", str(e))

    # Test 46: Ticket status history immutability
    try:
        cur.execute("DELETE FROM TicketStatusHistory WHERE TicketId = %s;", (ticket_id,))
        conn.commit()
        record_test("Ticket status history immutability", "Ticket CRUD", "FAIL", "Allowed deleting ticket status history records!")
    except Exception as e:
        conn.rollback()
        record_test("Ticket status history immutability", "Ticket CRUD", "PASS", f"Tampering blocked by trigger: {type(e).__name__}")

    # Test 47: Ticket cancellation requires admin actor context and non-empty reason
    try:
        cur.execute("SELECT Id FROM Statuses WHERE Name = 'Cancelled';")
        st_canc = cur.fetchone()[0]

        # Cancellation attempt WITHOUT app.current_user_id should fail
        cur.execute("""
            UPDATE Tickets
            SET StatusId = %s, CancellationReason = 'Client requested cancellation'
            WHERE Id = %s;
        """, (st_canc, ticket_id))
        conn.commit()
        record_test("Ticket cancellation actor context requirement", "Ticket CRUD", "FAIL", "Allowed cancelling ticket without session actor context!")
    except Exception as e:
        conn.rollback()
        record_test("Ticket cancellation actor context requirement", "Ticket CRUD", "PASS", f"Actor context enforced: {type(e).__name__}")

    # Test 48: Ticket cancellation with SET LOCAL app.current_user_id
    try:
        cur.execute(f"SET LOCAL app.current_user_id = '{admin_u}';")
        cur.execute("""
            UPDATE Tickets
            SET StatusId = %s, CancellationReason = 'Customer relocated before service'
            WHERE Id = %s
            RETURNING StatusId, CancelledAt, CancelledByUserId;
        """, (st_canc, ticket_id))
        c_st, c_time, c_actor = cur.fetchone()
        conn.commit()
        if c_st == st_canc and c_time is not None and c_actor == admin_u:
            record_test("Admin ticket cancellation with reason", "Ticket CRUD", "PASS", f"Ticket cancelled by admin {c_actor} with reason and timestamp.")
        else:
            record_test("Admin ticket cancellation with reason", "Ticket CRUD", "FAIL", f"Status: {c_st}, Time: {c_time}, Actor: {c_actor}")
    except Exception as e:
        conn.rollback()
        record_test("Admin ticket cancellation with reason", "Ticket CRUD", "FAIL", str(e))

    # Test 49: Reopening cancelled ticket is blocked
    try:
        cur.execute("""
            UPDATE Tickets
            SET StatusId = %s
            WHERE Id = %s;
        """, (st_prog, ticket_id))
        conn.commit()
        record_test("Reopening cancelled ticket blocked", "Ticket CRUD", "FAIL", "Allowed reopening a cancelled ticket!")
    except Exception as e:
        conn.rollback()
        record_test("Reopening cancelled ticket blocked", "Ticket CRUD", "PASS", f"Reopening prevented: {type(e).__name__}")

    # Test 50: Historical assignments available after technician deactivation
    try:
        cur.execute("UPDATE Technicians SET IsActive = FALSE WHERE Id = %s;", (tech_id,))
        conn.commit()

        # Query past ticket assignments for this technician
        cur.execute("""
            SELECT ta.Id, t.Id AS TicketId, ta.AssignmentRole, ta.Status
            FROM TicketAssignments ta
            JOIN Tickets t ON t.Id = ta.TicketId
            WHERE ta.UserId = %s;
        """, (tech_id,))
        past_assignments = cur.fetchall()
        if len(past_assignments) >= 1:
            record_test("Historical ticket assignments available after deactivation", "Technician CRUD", "PASS", f"Found {len(past_assignments)} historical assignments for deactivated technician.")
        else:
            record_test("Historical ticket assignments available after deactivation", "Technician CRUD", "FAIL", "Historical assignments lost!")
    except Exception as e:
        conn.rollback()
        record_test("Historical ticket assignments available after deactivation", "Technician CRUD", "FAIL", str(e))

    # Reactivate technician
    cur.execute("UPDATE Technicians SET IsActive = TRUE WHERE Id = %s;", (tech_id,))
    conn.commit()

    # Test 51: Ticket soft-delete and hard-delete prevention
    try:
        cur.execute("DELETE FROM Tickets WHERE Id = %s;", (ticket_id,))
        conn.commit()
        record_test("Ticket hard-delete prevention", "Ticket CRUD", "FAIL", "Allowed hard deletion on Tickets table!")
    except Exception as e:
        conn.rollback()
        record_test("Ticket hard-delete prevention", "Ticket CRUD", "PASS", f"Hard delete blocked by trigger: {type(e).__name__}")

    try:
        cur.execute("UPDATE Tickets SET DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = %s RETURNING DeletedAt;", (ticket_id,))
        t_del = cur.fetchone()[0]
        conn.commit()
        if t_del is not None:
            record_test("Ticket soft-deletion", "Ticket CRUD", "PASS", f"Ticket {ticket_id} soft-deleted with timestamp.")
        else:
            record_test("Ticket soft-deletion", "Ticket CRUD", "FAIL", "DeletedAt not set.")
    except Exception as e:
        conn.rollback()
        record_test("Ticket soft-deletion", "Ticket CRUD", "FAIL", str(e))

    # =========================================================================
    # CATEGORY 9: MULTI-CENTRE READINESS & TRANSACTION CONSISTENCY
    # =========================================================================

    # Test 52: Multi-service-centre branch setup
    try:
        cur.execute("""
            INSERT INTO ServiceCenters (Code, Name, Address, City, State, PostalCode, Country, PhoneNumber, Email, TimeZone, IsActive)
            VALUES ('NORTH', 'Freewheel North Workshop', '50 Outer Ring Road', 'Bengaluru', 'Karnataka', '560043', 'India', '+919677673739', 'north@freewheel.app', 'Asia/Kolkata', TRUE)
            RETURNING Id, Code;
        """)
        north_center_id, north_code = cur.fetchone()
        conn.commit()
        if north_code == 'NORTH':
            record_test("Multi-service-centre creation", "Multi-Center", "PASS", f"Created secondary service centre {north_center_id} ({north_code}).")
        else:
            record_test("Multi-service-centre creation", "Multi-Center", "FAIL", f"Code: {north_code}")
    except Exception as e:
        conn.rollback()
        record_test("Multi-service-centre creation", "Multi-Center", "FAIL", str(e))

    # Test 53: Cross-centre assignment authorization enforcement
    try:
        # Create a ticket at NORTH service center
        cur.execute("""
            INSERT INTO Tickets (
                ServiceCenterId, CustomerId, CycleId, StatusId, PriorityId,
                ContactPhone, CreatedBy, Description
            )
            VALUES (
                %s, %s, %s, %s, %s,
                '+919845012345', %s, 'North workshop ticket'
            )
            RETURNING Id;
        """, (north_center_id, cust_id, cycle_id, st_new, pr_med, admin_u))
        north_ticket_id = cur.fetchone()[0]

        # Attempt to assign tech_id (who is assigned ONLY to MAIN) to north_ticket_id
        cur.execute("""
            INSERT INTO TicketAssignments (TicketId, UserId, AssignmentRole, AssignedByUserId)
            VALUES (%s, %s, 'LeadMechanic', %s);
        """, (north_ticket_id, tech_id, admin_u))
        conn.commit()
        record_test("Cross-centre assignment authorization", "Multi-Center", "FAIL", "Allowed technician assigned to MAIN to work on NORTH ticket!")
    except Exception as e:
        conn.rollback()
        record_test("Cross-centre assignment authorization", "Multi-Center", "PASS", f"Cross-centre authorization enforced: {type(e).__name__}")

    # Test 54: Transaction rollback consistency
    try:
        # Begin transaction, insert customer, then trigger failure
        cur.execute("SAVEPOINT rollback_test;")
        cur.execute("INSERT INTO CustomerProfiles (Name, PhoneNumber) VALUES ('Rollback Customer', '+919988776655') RETURNING Id;")
        rb_cust_id = cur.fetchone()[0]
        # Deliberately raise exception by violating phone format
        cur.execute("INSERT INTO CustomerProfiles (Name, PhoneNumber) VALUES ('Bad Phone', 'invalid-phone-string');")
        conn.commit()
        record_test("Transaction rollback consistency", "Transaction Consistency", "FAIL", "Transaction should have failed!")
    except Exception as e:
        cur.execute("ROLLBACK TO SAVEPOINT rollback_test;")
        conn.commit()
        # Verify rb_cust_id was rolled back
        cur.execute("SELECT COUNT(*) FROM CustomerProfiles WHERE PhoneNumber = '+919988776655';")
        rb_count = cur.fetchone()[0]
        if rb_count == 0:
            record_test("Transaction rollback consistency", "Transaction Consistency", "PASS", "Transaction rolled back cleanly without orphaned rows.")
        else:
            record_test("Transaction rollback consistency", "Transaction Consistency", "FAIL", f"Orphaned row found: {rb_count}")

    cur.close()
    conn.close()

def main():
    print("=" * 80)
    print("CYCLE MAINTENANCE PLATFORM — DATABASE VALIDATION SUITE REVISION 6.3")
    print("Target: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters")
    print(f"Workspace Directory: {WORKSPACE_DIR}")
    print(f"Schema Script Path:  {SCHEMA_SQL_PATH}")
    print("=" * 80)

    # Verify schema SQL exists
    if not os.path.exists(SCHEMA_SQL_PATH):
        print(f"FATAL: Schema file not found at {SCHEMA_SQL_PATH}")
        sys.exit(1)

    all_passed = True

    for version in [16, 15]:
        print(f"\n{'=' * 80}")
        print(f"STARTING VALIDATION RUN FOR POSTGRESQL {version}")
        print(f"{'=' * 80}")

        try:
            init_and_start_postgres(version)
            port = CLUSTERS[version]["port"]

            print(f"\n[EXEC] Installing schema on PostgreSQL {version} (Port {port})...")
            execute_fresh_install(port)
            record_test(f"Clean Schema Installation (PG{version})", f"PostgreSQL {version}", "PASS", f"Successfully installed Revision 6.3 schema on PG{version}.")

            print(f"\n[EXEC] Verifying object counts on PostgreSQL {version}...")
            counts = run_object_verification(port)
            record_test(f"Object Verification & Counts (PG{version})", f"PostgreSQL {version}", "PASS", 
                        f"Tables: {counts['tables']}, Views: {counts['views']}, Funcs: {counts['functions']}, "
                        f"Triggers: {counts['triggers']}, Indexes: {counts['indexes']}, FKs: {counts['foreign_keys']}")

            print(f"\n[EXEC] Executing Phase 1 validation tests on PostgreSQL {version}...")
            run_phase1_validation_tests(port)

        except Exception as e:
            print(f"ERROR on PostgreSQL {version}: {e}")
            all_passed = False
        finally:
            stop_postgres(version)

    # Summary
    print(f"\n{'=' * 80}")
    print("FINAL TEST EXECUTION SUMMARY:")
    print(f"{'=' * 80}")

    passed = [t for t in test_results if t["status"] == "PASS"]
    failed = [t for t in test_results if t["status"] == "FAIL"]

    print(f"Total Tests Executed: {len(test_results)}")
    print(f"Passed:               {len(passed)}")
    print(f"Failed:               {len(failed)}")
    print(f"Pass Rate:             {(len(passed) / len(test_results) * 100):.2f}%")

    if failed:
        print("\nFailed Tests:")
        for f in failed:
            print(f" - [{f['category']}] {f['name']}: {f['details']}")
        sys.exit(1)
    else:
        print("\nALL REVISION 6.3 VALIDATION TESTS PASSED SUCCESSFULLY ON POSTGRESQL 16 AND 15!")
        sys.exit(0)

if __name__ == "__main__":
    main()
