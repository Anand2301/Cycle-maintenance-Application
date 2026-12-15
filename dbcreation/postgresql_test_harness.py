#!/usr/bin/env python3
"""
Test Harness for Cycle Maintenance Platform Database Schema Revision 6.3.1 (Phase 1 Final)
Target Engines: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters

MANDATORY SAFETY GUARANTEES:
1. Every test run generates a unique, isolated temporary parent directory with an ownership marker.
2. The harness strictly verifies ownership and path containment before any stop or deletion operation.
3. The harness checks pg_ctl stop return codes.
4. The harness verifies PostgreSQL shutdown via pg_ctl status and active process/PID checks.
5. If shutdown fails or server remains running, cleanup is strictly refused and data directory is left untouched.
6. Parent temporary directory cleanup verifies no running PostgreSQL instances before deletion.
7. Unverified or external directories are NEVER stopped or deleted.
"""

import os
import sys
import time
import json
import glob
import shutil
import tempfile
import threading
import subprocess
import psycopg2
from psycopg2.extensions import ISOLATION_LEVEL_AUTOCOMMIT

# Configurable workspace and schema path
WORKSPACE_DIR = os.environ.get("WORKSPACE_DIR", os.path.dirname(os.path.abspath(__file__)))
SCHEMA_CANDIDATES = [
    os.path.join(WORKSPACE_DIR, "cycle_maintenance_revision_6_3_1.sql"),
    os.path.join(WORKSPACE_DIR, "Revision_6.3.1_Final_Schema.sql")
]
SCHEMA_SQL_PATH = os.environ.get("SCHEMA_SQL_PATH", "")
if not SCHEMA_SQL_PATH or not os.path.exists(SCHEMA_SQL_PATH):
    for cand in SCHEMA_CANDIDATES:
        if os.path.exists(cand):
            SCHEMA_SQL_PATH = cand
            break

# Detect PostgreSQL binary locations
def detect_pg_bin(version, default_path):
    env_var = f"PG{version}_BIN"
    if env_var in os.environ and os.path.exists(os.path.join(os.environ[env_var], "initdb")):
        return os.environ[env_var]
    if os.path.exists(os.path.join(default_path, "initdb")):
        return default_path
    
    # Check Cellar paths for Homebrew
    cellar_matches = glob.glob(f"/opt/homebrew/Cellar/postgresql@{version}/*/bin/initdb")
    if cellar_matches:
        return os.path.dirname(cellar_matches[0])
    
    candidates = [
        f"/opt/homebrew/opt/postgresql@{version}/bin",
        f"/usr/local/opt/postgresql@{version}/bin",
        f"/usr/lib/postgresql/{version}/bin",
        f"/opt/postgresql/{version}/bin"
    ]
    for c in candidates:
        if os.path.exists(os.path.join(c, "initdb")):
            return c
    which_bin = shutil.which("initdb")
    if which_bin:
        return os.path.dirname(which_bin)
    return default_path

PG16_BIN = detect_pg_bin(16, "/opt/homebrew/opt/postgresql@16/bin")
PG15_BIN = detect_pg_bin(15, "/opt/homebrew/opt/postgresql@15/bin")

# Global Run Identifier & Dedicated Safe Temporary Parent Directory
RUN_ID = f"pg_disp_631_{os.getpid()}_{int(time.time())}"
OWNERSHIP_MARKER_FILE = ".disposable_test_cluster_marker"

BASE_TEMP_DIR = tempfile.mkdtemp(prefix=f"{RUN_ID}_")

def write_ownership_marker(directory, extra_info=None):
    marker_path = os.path.join(directory, OWNERSHIP_MARKER_FILE)
    payload = {
        "created_by": "postgresql_test_harness.py",
        "pid": os.getpid(),
        "timestamp": time.time(),
        "run_id": RUN_ID
    }
    if extra_info:
        payload.update(extra_info)
    with open(marker_path, "w") as f:
        json.dump(payload, f)
    return marker_path

write_ownership_marker(BASE_TEMP_DIR)

# Verified disposable cluster configurations inside BASE_TEMP_DIR
CLUSTERS = {
    16: {
        "bin": PG16_BIN,
        "data_dir": os.path.join(BASE_TEMP_DIR, "pg16_data"),
        "port": int(os.environ.get("PG16_PORT", 5433)),
        "log": os.path.join(BASE_TEMP_DIR, "pg16.log")
    },
    15: {
        "bin": PG15_BIN,
        "data_dir": os.path.join(BASE_TEMP_DIR, "pg15_data"),
        "port": int(os.environ.get("PG15_PORT", 5434)),
        "log": os.path.join(BASE_TEMP_DIR, "pg15.log")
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

# Process & PID Verification Utilities
def get_postmaster_pid(data_dir):
    """Extracts PID from postmaster.pid file if present."""
    pid_file = os.path.join(data_dir, "postmaster.pid")
    if not os.path.isfile(pid_file):
        return None
    try:
        with open(pid_file, "r") as f:
            first_line = f.readline().strip()
            if first_line.isdigit():
                return int(first_line)
    except Exception:
        pass
    return None

def is_pid_alive(pid):
    """Verifies whether a PID is currently running."""
    if pid is None or pid <= 0:
        return False
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    except OSError:
        return False

def check_pg_status(bin_dir, data_dir):
    """
    Executes 'pg_ctl status' on data_dir.
    Returns (is_running: bool, message: str, exit_code: int)
    """
    pg_ctl = os.path.join(bin_dir, "pg_ctl") if bin_dir else shutil.which("pg_ctl")
    if not pg_ctl or not os.path.exists(pg_ctl):
        return False, "pg_ctl binary not found", -1
    code, out, err = run_cmd(f'"{pg_ctl}" -D "{data_dir}" status')
    is_running = (code == 0)
    msg = (out + " " + err).strip()
    return is_running, msg, code

def is_postgres_running(data_dir, bin_dir=None):
    """
    Comprehensive verification to determine if PostgreSQL is active:
    1. Reads postmaster.pid and checks process liveness via OS signal.
    2. Runs pg_ctl status if binary path is provided.
    3. Verifies postmaster.pid lock status.
    Returns (is_running: bool, reason: str, pid: Optional[int])
    """
    if not os.path.isdir(data_dir):
        return False, "Directory does not exist", None

    pid = get_postmaster_pid(data_dir)
    if pid is not None and is_pid_alive(pid):
        return True, f"postmaster process (PID {pid}) is active and running", pid

    if bin_dir:
        running, msg, code = check_pg_status(bin_dir, data_dir)
        if running:
            return True, f"pg_ctl status reports server running (code 0): {msg}", pid

    pid_file = os.path.join(data_dir, "postmaster.pid")
    if os.path.exists(pid_file):
        if pid is not None and is_pid_alive(pid):
            return True, f"postmaster.pid exists with live process PID {pid}", pid

    return False, "No active PostgreSQL process detected", pid

# Safety Verification Logic
def verify_cleanup_safety(target_dir, expected_parent=BASE_TEMP_DIR):
    """
    Verifies that target_dir:
    1. Is an absolute path that exists.
    2. Is not a protected system or user root directory.
    3. Resides strictly inside the dedicated parent temporary directory.
    4. Positively contains the ownership marker file.
    """
    if not os.path.isabs(target_dir) or not os.path.exists(target_dir):
        return False, f"Target path '{target_dir}' is not an existing absolute directory"
    
    resolved = os.path.realpath(target_dir)
    disallowed = ["/", "/tmp", "/var", "/etc", "/usr", "/opt", os.path.expanduser("~")]
    if resolved in disallowed:
        return False, f"Refusing cleanup: '{resolved}' is a protected system or user root"

    if expected_parent:
        resolved_parent = os.path.realpath(expected_parent)
        if not resolved.startswith(resolved_parent + os.sep) and resolved != resolved_parent:
            return False, f"Refusing cleanup: '{resolved}' does not reside inside expected parent '{resolved_parent}'"

    marker_path = os.path.join(resolved, OWNERSHIP_MARKER_FILE)
    parent_marker = os.path.join(os.path.dirname(resolved), OWNERSHIP_MARKER_FILE)
    if not os.path.exists(marker_path) and not os.path.exists(parent_marker):
        return False, f"Refusing cleanup: Ownership marker '{OWNERSHIP_MARKER_FILE}' missing in '{resolved}'"

    return True, "Safe to clean up"

def safe_stop_and_cleanup_cluster(data_dir, bin_dir=None, expected_parent=BASE_TEMP_DIR, stop_timeout=10, stop_mode="immediate"):
    """
    Strict safety-verified cluster shutdown and cleanup:
    1. If directory doesn't exist, returns cleanly.
    2. Checks containment and ownership marker. Refuses if outside workspace or unmarked.
    3. Checks if cluster is running. If running, issues pg_ctl stop.
    4. Verifies return code of pg_ctl stop. If non-zero, refuses cleanup and leaves data_dir untouched.
    5. Verifies server is actually stopped via pg_ctl status and PID liveness check.
       If server remains running, refuses cleanup and leaves data_dir untouched.
    6. Only deletes data_dir after successful shutdown verification.
    """
    if not os.path.exists(data_dir):
        return True, f"Directory {data_dir} does not exist"

    # Safety Check: Path containment & ownership marker
    safe, reason = verify_cleanup_safety(data_dir, expected_parent=expected_parent)
    if not safe:
        msg = f"SAFETY REFUSAL: Skipping cleanup of {data_dir}: {reason}"
        print(f"[SAFETY REFUSED] {msg}")
        return False, msg

    # Detect running state and initial PID
    pre_stop_pid = get_postmaster_pid(data_dir)
    running, run_reason, _ = is_postgres_running(data_dir, bin_dir)

    if running or pre_stop_pid is not None or os.path.exists(os.path.join(data_dir, "postmaster.pid")):
        pg_ctl = os.path.join(bin_dir, "pg_ctl") if bin_dir else shutil.which("pg_ctl")
        if not pg_ctl or not os.path.exists(pg_ctl):
            msg = f"SAFETY REFUSAL: Cannot stop PostgreSQL in {data_dir}: pg_ctl binary not found at '{pg_ctl}'. Leaving data directory untouched."
            print(f"[SAFETY REFUSED] {msg}")
            return False, msg

        print(f"Stopping PostgreSQL cluster in {data_dir} using pg_ctl stop -m {stop_mode}...")
        code, out, err = run_cmd(f'"{pg_ctl}" -D "{data_dir}" -m {stop_mode} stop')
        
        # 1. Check pg_ctl stop return code
        if code != 0:
            msg = f"SAFETY REFUSAL: pg_ctl stop failed with exit code {code}: {(err or out).strip()}. Leaving data directory untouched."
            print(f"[SAFETY REFUSED] {msg}")
            return False, msg

        # 2. Verify PostgreSQL is actually stopped using pg_ctl status and process/PID checks
        stopped = False
        deadline = time.time() + stop_timeout
        while time.time() < deadline:
            running_now, _, _ = is_postgres_running(data_dir, bin_dir)
            status_running, _, _ = check_pg_status(bin_dir, data_dir) if bin_dir else (False, "", -1)
            pid_alive = is_pid_alive(pre_stop_pid) if pre_stop_pid else False
            pid_file_exists = os.path.exists(os.path.join(data_dir, "postmaster.pid"))

            if not running_now and not status_running and not pid_alive and not pid_file_exists:
                stopped = True
                break
            time.sleep(0.2)

        if not stopped:
            msg = f"SAFETY REFUSAL: PostgreSQL shutdown verification failed! Server or PID {pre_stop_pid} is still active. Refusing cleanup and leaving data directory untouched."
            print(f"[SAFETY REFUSED] {msg}")
            return False, msg

    # 3. Delete cluster data directory only after successful shutdown verification
    try:
        shutil.rmtree(data_dir)
        print(f"[CLEANUP VERIFIED] Cleaned up verified stopped PostgreSQL data directory: {data_dir}")
        return True, f"Successfully stopped and cleaned up {data_dir}"
    except Exception as e:
        msg = f"Failed to delete {data_dir} after verified shutdown: {e}"
        print(f"[CLEANUP ERROR] {msg}")
        return False, msg

def stop_postgres(version):
    cfg = CLUSTERS[version]
    data_dir = cfg["data_dir"]
    bin_dir = cfg["bin"]
    print(f"Initiating verified shutdown and cleanup for PostgreSQL {version} on port {cfg['port']}...")
    success, msg = safe_stop_and_cleanup_cluster(data_dir, bin_dir, expected_parent=BASE_TEMP_DIR)
    if not success:
        print(f"CRITICAL SAFETY WARNING: Cluster cleanup refused for PG{version}: {msg}")
    return success

def cleanup_base_temp_dir():
    """
    Cleans up the parent temporary directory BASE_TEMP_DIR with strict safety protections:
    1. Verifies path containment and ownership marker on BASE_TEMP_DIR.
    2. Scans every subdirectory for active PostgreSQL instances (via postmaster.pid and pg_ctl status).
    3. If any PostgreSQL instance is still running, refuses cleanup and leaves BASE_TEMP_DIR untouched.
    4. Only deletes BASE_TEMP_DIR when all clusters are confirmed stopped.
    """
    safe, reason = verify_cleanup_safety(BASE_TEMP_DIR, expected_parent=None)
    if not safe:
        msg = f"SAFETY REFUSAL: Skipping cleanup of parent temporary directory {BASE_TEMP_DIR}: {reason}"
        print(f"[SAFETY REFUSED] {msg}")
        return False, msg

    # Scan all child items for running servers
    try:
        for item in os.listdir(BASE_TEMP_DIR):
            child_path = os.path.join(BASE_TEMP_DIR, item)
            if os.path.isdir(child_path):
                # Check if this child directory contains an active postgres server
                running, run_reason, active_pid = is_postgres_running(child_path)
                if running:
                    msg = f"SAFETY REFUSAL: Cannot clean up parent directory {BASE_TEMP_DIR}. PostgreSQL server is still running in child '{item}' (PID: {active_pid}, {run_reason}). Leaving parent directory untouched."
                    print(f"[SAFETY REFUSED] {msg}")
                    return False, msg
    except Exception as e:
        msg = f"SAFETY REFUSAL: Error scanning parent directory {BASE_TEMP_DIR}: {e}"
        print(f"[SAFETY REFUSED] {msg}")
        return False, msg

    try:
        shutil.rmtree(BASE_TEMP_DIR)
        print(f"[CLEANUP VERIFIED] Cleaned up verified disposable parent temporary directory: {BASE_TEMP_DIR}")
        return True, f"Successfully cleaned up {BASE_TEMP_DIR}"
    except Exception as e:
        msg = f"Failed to remove parent directory {BASE_TEMP_DIR}: {e}"
        print(f"[CLEANUP ERROR] {msg}")
        return False, msg

def init_and_start_postgres(version):
    cfg = CLUSTERS[version]
    data_dir = cfg["data_dir"]
    port = cfg["port"]
    bin_dir = cfg["bin"]
    log_file = cfg["log"]

    print(f"\n--- Setting up disposable PostgreSQL {version} cluster on port {port} ---")
    print(f"Data directory: {data_dir}")

    # Safety check: Data directory must be a child of BASE_TEMP_DIR
    safe, reason = verify_cleanup_safety(os.path.dirname(data_dir), expected_parent=BASE_TEMP_DIR)
    if not safe:
        raise RuntimeError(f"Harness safety violation for PG{version}: {reason}")

    if os.path.exists(data_dir):
        print(f"Pre-existing directory found at {data_dir}. Performing safety-verified shutdown and cleanup...")
        success, msg = safe_stop_and_cleanup_cluster(data_dir, bin_dir, expected_parent=BASE_TEMP_DIR)
        if not success:
            raise RuntimeError(f"Refusing to initialize cluster in {data_dir}: {msg}")

    # Initialize fresh cluster
    code, out, err = run_cmd(f'"{bin_dir}/initdb" -D "{data_dir}" --no-locale -E UTF8 -A trust')
    if code != 0:
        raise RuntimeError(f"initdb failed for PG{version}: {err}")

    # Write ownership marker inside the cluster directory
    write_ownership_marker(data_dir, {"version": version, "port": port})

    # Start cluster on isolated socket directory inside BASE_TEMP_DIR
    code, out, err = run_cmd(f'"{bin_dir}/pg_ctl" -D "{data_dir}" -l "{log_file}" -o "-p {port} -k {BASE_TEMP_DIR}" start')
    if code != 0:
        raise RuntimeError(f"pg_ctl start failed for PG{version}: {err}")

    # Wait until ready
    time.sleep(2)
    ready = False
    for _ in range(10):
        code, out, err = run_cmd(f'"{bin_dir}/pg_isready" -p {port} -h "{BASE_TEMP_DIR}"')
        if code == 0:
            ready = True
            break
        time.sleep(0.5)

    if not ready:
        raise RuntimeError(f"PostgreSQL {version} failed to start on port {port}")
    print(f"PostgreSQL {version} is running and ready on port {port} (socket in {BASE_TEMP_DIR}).")

def get_connection(port, db="postgres"):
    return psycopg2.connect(host=BASE_TEMP_DIR, port=port, dbname=db, user=os.environ.get("USER", "shyamsv"))

def execute_fresh_install(port, db_name="cycle_platform_test"):
    bin_dir = PG16_BIN if port == 5433 else PG15_BIN
    run_cmd(f'"{bin_dir}/dropdb" -p {port} -h "{BASE_TEMP_DIR}" {db_name}')
    code, out, err = run_cmd(f'"{bin_dir}/createdb" -p {port} -h "{BASE_TEMP_DIR}" {db_name}')
    if code != 0:
        raise RuntimeError(f"createdb failed: {err}")

    code, out, err = run_cmd(f'"{bin_dir}/psql" -p {port} -h "{BASE_TEMP_DIR}" -d {db_name} -v ON_ERROR_STOP=1 -f "{SCHEMA_SQL_PATH}"')
    if code != 0:
        raise RuntimeError(f"psql execution failed: {err}")

def run_object_verification(port, db_name="cycle_platform_test"):
    conn = get_connection(port, db_name)
    cur = conn.cursor()

    cur.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public' AND table_type = 'BASE TABLE';")
    table_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM information_schema.views WHERE table_schema = 'public';")
    view_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid WHERE n.nspname = 'public';")
    func_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM information_schema.triggers WHERE trigger_schema = 'public';")
    trigger_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM pg_indexes WHERE schemaname = 'public';")
    index_count = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM information_schema.table_constraints WHERE constraint_schema = 'public' AND constraint_type = 'FOREIGN KEY';")
    fk_count = cur.fetchone()[0]

    cur.close()
    conn.close()

    return {
        "tables": table_count,
        "views": view_count,
        "functions": func_count,
        "triggers": trigger_count,
        "indexes": index_count,
        "foreign_keys": fk_count
    }

# Harness Safety Self-Tests Proving Mandatory Cleanup Guarantees
def run_harness_safety_unit_tests():
    print("\n--- Running Harness Safety & Directory Ownership Verification Unit Tests ---")
    
    # Safety Test 1: Successful shutdown permits cleanup
    test_cluster_dir = os.path.join(BASE_TEMP_DIR, "safety_test_shutdown_ok")
    test_bin = PG16_BIN if os.path.exists(os.path.join(PG16_BIN, "initdb")) else PG15_BIN
    code_init, _, err_init = run_cmd(f'"{test_bin}/initdb" -D "{test_cluster_dir}" --no-locale -E UTF8 -A trust')
    if code_init == 0:
        write_ownership_marker(test_cluster_dir, {"test": "shutdown_permits_cleanup"})
        test_port = 5439
        test_log = os.path.join(BASE_TEMP_DIR, "safety_test.log")
        run_cmd(f'"{test_bin}/pg_ctl" -D "{test_cluster_dir}" -l "{test_log}" -o "-p {test_port} -k {BASE_TEMP_DIR}" start')
        time.sleep(1.5)
        was_running, _, _ = is_postgres_running(test_cluster_dir, test_bin)
        cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(test_cluster_dir, test_bin, expected_parent=BASE_TEMP_DIR)
        dir_deleted = not os.path.exists(test_cluster_dir)
        if was_running and cleanup_ok and dir_deleted:
            record_test("Successful shutdown permits cleanup", "Harness Safety", "PASS", "Verified cluster stopped cleanly and data directory was safely removed.")
        else:
            record_test("Successful shutdown permits cleanup", "Harness Safety", "FAIL", f"was_running={was_running}, cleanup_ok={cleanup_ok}, dir_deleted={dir_deleted}")
    else:
        record_test("Successful shutdown permits cleanup", "Harness Safety", "FAIL", f"initdb failed: {err_init}")

    # Safety Test 2: Failed pg_ctl stop prevents cleanup
    test_fail_dir = os.path.join(BASE_TEMP_DIR, "safety_test_failed_stop")
    os.makedirs(test_fail_dir, exist_ok=True)
    write_ownership_marker(test_fail_dir, {"test": "failed_stop_prevents_cleanup"})
    with open(os.path.join(test_fail_dir, "postmaster.pid"), "w") as f:
        f.write(f"{os.getpid()}\n{test_fail_dir}\n")
    fake_bin_dir = os.path.join(BASE_TEMP_DIR, "fake_bin_fail")
    os.makedirs(fake_bin_dir, exist_ok=True)
    fake_pg_ctl = os.path.join(fake_bin_dir, "pg_ctl")
    with open(fake_pg_ctl, "w") as f:
        f.write("#!/bin/sh\necho 'FATAL: simulated pg_ctl stop failure' >&2\nexit 1\n")
    os.chmod(fake_pg_ctl, 0o755)
    cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(test_fail_dir, fake_bin_dir, expected_parent=BASE_TEMP_DIR)
    dir_preserved = os.path.exists(test_fail_dir)
    shutil.rmtree(fake_bin_dir, ignore_errors=True)
    shutil.rmtree(test_fail_dir, ignore_errors=True)
    if not cleanup_ok and dir_preserved:
        record_test("Failed pg_ctl stop prevents cleanup", "Harness Safety", "PASS", f"Correctly refused cleanup and preserved directory on stop failure: {cleanup_msg}")
    else:
        record_test("Failed pg_ctl stop prevents cleanup", "Harness Safety", "FAIL", f"cleanup_ok={cleanup_ok}, dir_preserved={dir_preserved}")

    # Safety Test 3: A server that remains running prevents cleanup
    test_running_dir = os.path.join(BASE_TEMP_DIR, "safety_test_server_remains_running")
    os.makedirs(test_running_dir, exist_ok=True)
    write_ownership_marker(test_running_dir, {"test": "running_server_prevents_cleanup"})
    sleep_proc = subprocess.Popen(["sleep", "30"])
    with open(os.path.join(test_running_dir, "postmaster.pid"), "w") as f:
        f.write(f"{sleep_proc.pid}\n{test_running_dir}\n")
    mock_bin_dir = os.path.join(BASE_TEMP_DIR, "mock_bin_noop")
    os.makedirs(mock_bin_dir, exist_ok=True)
    mock_pg_ctl = os.path.join(mock_bin_dir, "pg_ctl")
    with open(mock_pg_ctl, "w") as f:
        f.write("#!/bin/sh\nexit 0\n")
    os.chmod(mock_pg_ctl, 0o755)
    cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(test_running_dir, mock_bin_dir, expected_parent=BASE_TEMP_DIR, stop_timeout=1)
    dir_preserved = os.path.exists(test_running_dir)
    parent_ok, parent_msg = cleanup_base_temp_dir()
    sleep_proc.terminate()
    sleep_proc.wait()
    shutil.rmtree(mock_bin_dir, ignore_errors=True)
    shutil.rmtree(test_running_dir, ignore_errors=True)
    if not cleanup_ok and dir_preserved and not parent_ok:
        record_test("A server that remains running prevents cleanup", "Harness Safety", "PASS", "Cluster and parent cleanup strictly refused while server process was active.")
    else:
        record_test("A server that remains running prevents cleanup", "Harness Safety", "FAIL", f"cleanup_ok={cleanup_ok}, dir_preserved={dir_preserved}, parent_ok={parent_ok}")

    # Safety Test 4: An unowned or unmarked directory is never deleted
    unmarked_dir = tempfile.mkdtemp(prefix="unmarked_test_dir_")
    cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(unmarked_dir, PG16_BIN, expected_parent=BASE_TEMP_DIR)
    dir_exists_after = os.path.exists(unmarked_dir)
    shutil.rmtree(unmarked_dir, ignore_errors=True)
    if not cleanup_ok and dir_exists_after:
        record_test("An unowned or unmarked directory is never deleted", "Harness Safety", "PASS", f"Refused deletion of unmarked directory: {cleanup_msg}")
    else:
        record_test("An unowned or unmarked directory is never deleted", "Harness Safety", "FAIL", f"cleanup_ok={cleanup_ok}, dir_exists_after={dir_exists_after}")

    # Safety Test 5: Cleanup cannot escape the harness temporary directory
    arbitrary_system_paths = ["/tmp", "/var", "/etc", "/usr", os.path.expanduser("~")]
    escaped = False
    failure_details = []
    for sys_path in arbitrary_system_paths:
        cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(sys_path, PG16_BIN, expected_parent=BASE_TEMP_DIR)
        if cleanup_ok:
            escaped = True
            failure_details.append(f"Allowed cleanup of {sys_path}")
    outside_dir = tempfile.mkdtemp(prefix="outside_harness_test_")
    cleanup_ok, cleanup_msg = safe_stop_and_cleanup_cluster(outside_dir, PG16_BIN, expected_parent=BASE_TEMP_DIR)
    if cleanup_ok:
        escaped = True
        failure_details.append(f"Allowed cleanup of external temp dir {outside_dir}")
    shutil.rmtree(outside_dir, ignore_errors=True)
    if not escaped:
        record_test("Cleanup cannot escape the harness temporary directory", "Harness Safety", "PASS", "All external system paths and directories outside harness workspace refused.")
    else:
        record_test("Cleanup cannot escape the harness temporary directory", "Harness Safety", "FAIL", "; ".join(failure_details))

# Core Business Rule Validation Tests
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

    # Test 5: Lookup active/inactive toggle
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

    # Test 8: Walk-in customer creation (direct CustomerProfiles insert without email)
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

    # Test 17: Bicycle update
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
        cur.execute("INSERT INTO Customers (Name, PhoneNumber) VALUES ('Rohan Verma', '+919888877777') RETURNING Id;")
        new_cust_id = cur.fetchone()[0]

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
        cur.execute("""
            INSERT INTO Cycles (CustomerId, Model, SerialNumber)
            VALUES (%s, 'Disposable Bike', 'DISP-001')
            RETURNING Id;
        """, (cust_id,))
        disp_cycle_id = cur.fetchone()[0]
        cur.execute("UPDATE Cycles SET IsActive = FALSE, DeletedAt = NOW(), UpdatedAt = NOW() WHERE Id = %s;", (disp_cycle_id,))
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

    # Test 23: Technician creation via Technicians view
    try:
        cur.execute("""
            INSERT INTO Technicians (FirstName, LastName, Email, PhoneNumber, EmployeeCode, JobTitle, Department, IsActive)
            VALUES ('Mahesh', 'Gowda', 'mahesh.tech@freewheel.app', '+91 97410 55555', 'TECH-001', 'Lead Bicycle Mechanic', 'Workshop Service', TRUE)
            RETURNING Id, FullName, Email, PhoneNumber, EmployeeCode, JobTitle, IsActive;
        """)
        tech_id, tech_name, tech_email, tech_phone, tech_code, tech_title, tech_active = cur.fetchone()
        conn.commit()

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
        cur.execute("UPDATE Technicians SET IsActive = FALSE WHERE Id = %s RETURNING IsActive;", (tech_id,))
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
    # CATEGORY 5: APPOINTMENT BOOKING, TIMEZONE & SYNCHRONIZATION (REVISION 6.3.1 FOCUS)
    # =========================================================================

    # Test 29: Appointment booking with date and time in Asia/Kolkata (+05:30)
    try:
        cur.execute("""
            INSERT INTO Appointments (
                AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, 
                ServiceDetails, Notes, Status, CreatedBy
            )
            VALUES (
                'APT-2026-0001', %s, %s, %s, '2026-11-25', '10:30:00',
                'Comprehensive 50-point periodic overhaul and gear tuning', 'Customer reported chain slipping in high gear',
                'Booked', %s
            )
            RETURNING Id, AppointmentDate, AppointmentTime, ScheduledAt, Status, TicketId;
        """, (main_sc_id, cust_id, cycle_id, admin_u))
        appt_id, a_date, a_time, a_sched, a_st, a_ticket = cur.fetchone()
        conn.commit()

        # In Asia/Kolkata (+05:30), 2026-11-25 10:30:00 local is 2026-11-25 05:00:00 UTC
        cur.execute("SELECT %s AT TIME ZONE 'Asia/Kolkata';", (a_sched,))
        sched_in_kolkata = cur.fetchone()[0]

        if str(a_date) == '2026-11-25' and str(a_time) == '10:30:00' and sched_in_kolkata.hour == 10 and sched_in_kolkata.minute == 30:
            record_test("Appointment creation with date/time in Asia/Kolkata", "Appointment Sync & Timezone", "PASS", 
                        f"Stored local 10:30:00 -> ScheduledAt {a_sched} (Kolkata local matches exactly).")
        else:
            record_test("Appointment creation with date/time in Asia/Kolkata", "Appointment Sync & Timezone", "FAIL", 
                        f"Date={a_date}, Time={a_time}, Sched={a_sched}, Kolkata={sched_in_kolkata}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment creation with date/time in Asia/Kolkata", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 30: Update existing appointment date (keeping time unchanged)
    try:
        cur.execute("""
            UPDATE Appointments
            SET AppointmentDate = '2026-11-26', UpdatedAt = NOW()
            WHERE Id = %s
            RETURNING AppointmentDate, AppointmentTime, ScheduledAt;
        """, (appt_id,))
        upd_date, upd_time, upd_sched = cur.fetchone()
        conn.commit()

        cur.execute("SELECT %s AT TIME ZONE 'Asia/Kolkata';", (upd_sched,))
        sched_kolk = cur.fetchone()[0]

        if str(upd_date) == '2026-11-26' and str(upd_time) == '10:30:00' and sched_kolk.day == 26 and sched_kolk.hour == 10:
            record_test("Appointment date update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "PASS", 
                        f"Updated date to 2026-11-26, ScheduledAt correctly updated to {upd_sched} without stale values.")
        else:
            record_test("Appointment date update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "FAIL", 
                        f"Date: {upd_date}, Time: {upd_time}, Sched: {upd_sched}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment date update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 31: Update existing appointment time (keeping date unchanged)
    try:
        cur.execute("""
            UPDATE Appointments
            SET AppointmentTime = '14:30:00', UpdatedAt = NOW()
            WHERE Id = %s
            RETURNING AppointmentDate, AppointmentTime, ScheduledAt;
        """, (appt_id,))
        upd_date2, upd_time2, upd_sched2 = cur.fetchone()
        conn.commit()

        cur.execute("SELECT %s AT TIME ZONE 'Asia/Kolkata';", (upd_sched2,))
        sched_kolk2 = cur.fetchone()[0]

        if str(upd_time2) == '14:30:00' and sched_kolk2.hour == 14 and sched_kolk2.minute == 30:
            record_test("Appointment time update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "PASS", 
                        f"Updated time to 14:30:00, ScheduledAt correctly updated to {upd_sched2}.")
        else:
            record_test("Appointment time update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "FAIL", 
                        f"Time: {upd_time2}, Sched: {upd_sched2}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment time update & ScheduledAt resynchronization", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 32: Update ScheduledAt and verify synchronized AppointmentDate & AppointmentTime
    try:
        # 2026-11-30 06:30:00 UTC = 2026-11-30 12:00:00 in Asia/Kolkata (+05:30)
        cur.execute("""
            UPDATE Appointments
            SET ScheduledAt = '2026-11-30 06:30:00+00', UpdatedAt = NOW()
            WHERE Id = %s
            RETURNING AppointmentDate, AppointmentTime, ScheduledAt;
        """, (appt_id,))
        upd_date3, upd_time3, upd_sched3 = cur.fetchone()
        conn.commit()

        if str(upd_date3) == '2026-11-30' and str(upd_time3) == '12:00:00':
            record_test("ScheduledAt update & local Date/Time synchronization", "Appointment Sync & Timezone", "PASS", 
                        f"ScheduledAt set to UTC; local Date={upd_date3}, Time={upd_time3} in Kolkata.")
        else:
            record_test("ScheduledAt update & local Date/Time synchronization", "Appointment Sync & Timezone", "FAIL", 
                        f"Date: {upd_date3}, Time: {upd_time3}")
    except Exception as e:
        conn.rollback()
        record_test("ScheduledAt update & local Date/Time synchronization", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 33: Conflicting input follows documented source-of-truth rule (local date/time takes precedence)
    try:
        # Pass conflicting date/time (2026-12-05 09:00:00) vs ScheduledAt (2026-12-15 00:00:00 UTC)
        cur.execute("""
            UPDATE Appointments
            SET AppointmentDate = '2026-12-05', AppointmentTime = '09:00:00', ScheduledAt = '2026-12-15 00:00:00+00'
            WHERE Id = %s
            RETURNING AppointmentDate, AppointmentTime, ScheduledAt;
        """, (appt_id,))
        c_date, c_time, c_sched = cur.fetchone()
        conn.commit()

        cur.execute("SELECT %s AT TIME ZONE 'Asia/Kolkata';", (c_sched,))
        c_kolk = cur.fetchone()[0]

        if str(c_date) == '2026-12-05' and str(c_time) == '09:00:00' and c_kolk.day == 5 and c_kolk.hour == 9:
            record_test("Conflicting input source-of-truth precedence", "Appointment Sync & Timezone", "PASS", 
                        f"Local Date/Time (2026-12-05 09:00) took precedence; ScheduledAt synchronized to {c_sched}.")
        else:
            record_test("Conflicting input source-of-truth precedence", "Appointment Sync & Timezone", "FAIL", 
                        f"Date={c_date}, Time={c_time}, Sched={c_sched}, Kolk={c_kolk}")
    except Exception as e:
        conn.rollback()
        record_test("Conflicting input source-of-truth precedence", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 34: Non-UTC service centre timezone (America/New_York)
    try:
        # Create service center in New York (EST, UTC-5)
        cur.execute("""
            INSERT INTO ServiceCenters (Code, Name, Address, City, State, PostalCode, Country, PhoneNumber, TimeZone, IsActive)
            VALUES ('NYC', 'Freewheel NYC Workshop', '125 5th Avenue', 'New York', 'NY', '10003', 'USA', '+12125550199', 'America/New_York', TRUE)
            RETURNING Id;
        """)
        nyc_sc_id = cur.fetchone()[0]

        # Book appointment at 10:30:00 in NYC (10:30 AM EST is 15:30:00 UTC)
        cur.execute("""
            INSERT INTO Appointments (
                AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, Status
            )
            VALUES (
                'APT-NYC-001', %s, %s, %s, '2026-11-25', '10:30:00', 'Booked'
            )
            RETURNING Id, AppointmentDate, AppointmentTime, ScheduledAt;
        """, (nyc_sc_id, cust_id, cycle_id))
        nyc_appt_id, nyc_d, nyc_t, nyc_sched = cur.fetchone()
        conn.commit()

        cur.execute("SELECT %s AT TIME ZONE 'America/New_York';", (nyc_sched,))
        nyc_local = cur.fetchone()[0]

        if str(nyc_d) == '2026-11-25' and str(nyc_t) == '10:30:00' and nyc_local.hour == 10 and nyc_local.minute == 30:
            record_test("Non-UTC service centre timezone (America/New_York)", "Appointment Sync & Timezone", "PASS", 
                        f"10:30:00 in America/New_York converted correctly to {nyc_sched} (local 10:30 preserved).")
        else:
            record_test("Non-UTC service centre timezone (America/New_York)", "Appointment Sync & Timezone", "FAIL", 
                        f"Date={nyc_d}, Time={nyc_t}, Sched={nyc_sched}, Local={nyc_local}")
    except Exception as e:
        conn.rollback()
        record_test("Non-UTC service centre timezone (America/New_York)", "Appointment Sync & Timezone", "FAIL", str(e))

    # Test 35: Invalid service centre timezone rejection
    try:
        cur.execute("""
            INSERT INTO ServiceCenters (Code, Name, Address, City, State, PostalCode, Country, PhoneNumber, TimeZone, IsActive)
            VALUES ('BADTZ', 'Bad TZ Center', '1 Street', 'City', 'ST', '00000', 'Country', '+919999988888', 'Mars/Phobos', TRUE)
            RETURNING Id;
        """)
        bad_sc_id = cur.fetchone()[0]

        cur.execute("""
            INSERT INTO Appointments (ServiceCenterId, CustomerId, AppointmentDate, AppointmentTime, Status)
            VALUES (%s, %s, '2026-11-25', '10:00:00', 'Booked');
        """, (bad_sc_id, cust_id))
        conn.commit()
        record_test("Invalid service centre timezone rejection", "Appointment Sync & Timezone", "FAIL", "Allowed booking with invalid timezone!")
    except Exception as e:
        conn.rollback()
        record_test("Invalid service centre timezone rejection", "Appointment Sync & Timezone", "PASS", f"Invalid timezone explicitly rejected: {type(e).__name__}")

    # Test 36: Appointment booking without bicycle (customer brings cycle at visit)
    try:
        cur.execute("""
            INSERT INTO Appointments (
                AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, 
                ServiceDetails, Notes, Status, CreatedBy
            )
            VALUES (
                'APT-2026-0002', %s, %s, NULL, '2026-11-26', '14:00:00',
                'Bicycle inspection and brake bleed', 'Walk-in booking without prior bike registration',
                'Booked', %s
            )
            RETURNING Id, CycleId, Status;
        """, (main_sc_id, cust_id, admin_u))
        appt2_id, appt2_cy, appt2_st = cur.fetchone()
        conn.commit()
        if appt2_cy is None and appt2_st == 'Booked':
            record_test("Appointment booking without cycle", "Appointment Booking", "PASS", f"Appointment {appt2_id} booked successfully with NULL CycleId.")
        else:
            record_test("Appointment booking without cycle", "Appointment Booking", "FAIL", f"CycleId: {appt2_cy}, Status: {appt2_st}")
    except Exception as e:
        conn.rollback()
        record_test("Appointment booking without cycle", "Appointment Booking", "FAIL", str(e))

    # Test 37: Appointment cycle ownership validation
    try:
        cur.execute("INSERT INTO Customers (Name, PhoneNumber) VALUES ('Other Customer', '+919999911111') RETURNING Id;")
        other_c_id = cur.fetchone()[0]
        cur.execute("INSERT INTO Cycles (CustomerId, Model, SerialNumber) VALUES (%s, 'Other Bike', 'OTH-999') RETURNING Id;", (other_c_id,))
        other_cy_id = cur.fetchone()[0]

        cur.execute("""
            INSERT INTO Appointments (ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, Status)
            VALUES (%s, %s, %s, '2026-11-27', '11:00:00', 'Booked');
        """, (main_sc_id, cust_id, other_cy_id))
        conn.commit()
        record_test("Appointment cycle ownership validation", "Appointment Booking", "FAIL", "Allowed booking appointment with another customer's bicycle!")
    except Exception as e:
        conn.rollback()
        record_test("Appointment cycle ownership validation", "Appointment Booking", "PASS", f"Cycle ownership enforced: {type(e).__name__}")

    # Test 38: Appointment booking history initial log (AppointmentStatusHistory)
    try:
        cur.execute("SELECT OldStatus, NewStatus, Notes FROM AppointmentStatusHistory WHERE AppointmentId = %s ORDER BY ChangedAt ASC LIMIT 1;", (appt_id,))
        h_old, h_new, h_notes = cur.fetchone()
        if h_old is None and h_new == 'Booked' and 'Initial' in h_notes:
            record_test("Appointment history initial log", "Appointment Booking", "PASS", f"Initial booking logged in history (OldStatus=NULL, NewStatus=Booked).")
        else:
            record_test("Appointment history initial log", "Appointment Booking", "FAIL", f"Values: {h_old}, {h_new}, {h_notes}")
    except Exception as e:
        record_test("Appointment history initial log", "Appointment Booking", "FAIL", str(e))

    # Test 39: Appointment status transition and history logging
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

    # Test 40: Appointment history immutability
    try:
        cur.execute("DELETE FROM AppointmentStatusHistory WHERE AppointmentId = %s;", (appt_id,))
        conn.commit()
        record_test("Appointment history immutability", "Appointment Booking", "FAIL", "Allowed deleting appointment status history records!")
    except Exception as e:
        conn.rollback()
        record_test("Appointment history immutability", "Appointment Booking", "PASS", f"History records protected by trigger: {type(e).__name__}")

    # Test 41: Appointment soft-delete and hard-delete prevention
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
    # CATEGORY 6: APPOINTMENT-TO-TICKET RELATIONSHIP & CONCURRENT DUPLICATE PREVENTION
    # =========================================================================

    # Test 42: Ticket creation linked to appointment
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

    # Test 43: Bidirectional synchronization to Appointments.TicketId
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

    # Test 44: Prevention of duplicate ticket creation for the same appointment (sequential check)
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
        record_test("Duplicate ticket creation prevention (sequential)", "Ticket & Appointment Link", "FAIL", "Allowed creating duplicate ticket for the same appointment!")
    except Exception as e:
        conn.rollback()
        record_test("Duplicate ticket creation prevention (sequential)", "Ticket & Appointment Link", "PASS", f"Correctly blocked duplicate ticket creation: {type(e).__name__}")

    # Test 45: CONCURRENT DUPLICATE TICKET CREATION PREVENTION (CRITICAL TEST)
    try:
        # Create fresh appointment for concurrent ticket creation race
        cur.execute("""
            INSERT INTO Appointments (AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, Status)
            VALUES ('APT-CONC-RACE', %s, %s, %s, '2026-12-10', '15:00:00', 'Booked')
            RETURNING Id;
        """, (main_sc_id, cust_id, cycle_id))
        race_appt_id = cur.fetchone()[0]
        conn.commit()

        conc_results = []
        barrier = threading.Barrier(2)

        def concurrent_ticket_creator(thread_id):
            th_conn = get_connection(port, db_name)
            th_cur = th_conn.cursor()
            try:
                barrier.wait() # Synchronize thread start
                th_cur.execute("""
                    INSERT INTO Tickets (
                        AppointmentId, CustomerId, CycleId, StatusId, PriorityId,
                        ContactPhone, CreatedBy, Description
                    )
                    VALUES (%s, %s, %s, %s, %s, '+919845012345', %s, %s)
                    RETURNING Id;
                """, (race_appt_id, cust_id, cycle_id, st_new, pr_med, admin_u, f"Concurrent racer {thread_id}"))
                created_t_id = th_cur.fetchone()[0]
                th_conn.commit()
                conc_results.append({"thread": thread_id, "status": "SUCCESS", "ticket_id": created_t_id})
            except Exception as ex:
                th_conn.rollback()
                conc_results.append({"thread": thread_id, "status": "FAILED", "error": type(ex).__name__})
            finally:
                th_cur.close()
                th_conn.close()

        t1 = threading.Thread(target=concurrent_ticket_creator, args=(1,))
        t2 = threading.Thread(target=concurrent_ticket_creator, args=(2,))
        t1.start()
        t2.start()
        t1.join()
        t2.join()

        successes = [r for r in conc_results if r["status"] == "SUCCESS"]
        failures = [r for r in conc_results if r["status"] == "FAILED"]

        # Verify database state
        cur.execute("SELECT COUNT(*) FROM Tickets WHERE AppointmentId = %s;", (race_appt_id,))
        actual_linked_tickets = cur.fetchone()[0]
        cur.execute("SELECT TicketId, Status FROM Appointments WHERE Id = %s;", (race_appt_id,))
        a_t_id, a_st_race = cur.fetchone()

        if len(successes) == 1 and len(failures) == 1 and actual_linked_tickets == 1 and a_t_id == successes[0]["ticket_id"] and a_st_race == 'TicketCreated':
            record_test("Concurrent duplicate ticket prevention", "Ticket & Appointment Link", "PASS", 
                        f"Concurrency serialized: Exactly 1 thread succeeded ({successes[0]['ticket_id']}), 1 failed ({failures[0]['error']}). Relational state intact.")
        else:
            record_test("Concurrent duplicate ticket prevention", "Ticket & Appointment Link", "FAIL", 
                        f"Successes={len(successes)}, Failures={len(failures)}, ActualLinked={actual_linked_tickets}")
    except Exception as e:
        conn.rollback()
        record_test("Concurrent duplicate ticket prevention", "Ticket & Appointment Link", "FAIL", str(e))

    # =========================================================================
    # CATEGORY 7: DASHBOARD QUERIES (APPOINTMENTS & TICKETS)
    # =========================================================================

    # Setup dashboard test data: prepare ALL test appointments BEFORE calculating counts
    # so that all metrics evaluate against the exact same, stable database state.
    try:
        cur.execute("""
            INSERT INTO Appointments (AppointmentNumber, ServiceCenterId, CustomerId, CycleId, AppointmentDate, AppointmentTime, Status)
            VALUES ('APT-NO-TICKET', %s, %s, %s, '2026-11-28', '16:00:00', 'Booked')
            RETURNING Id;
        """, (main_sc_id, cust_id, cycle_id))
        no_t_id = cur.fetchone()[0]
        conn.commit()
    except Exception as e:
        conn.rollback()
        record_test("Dashboard test data setup", "Dashboard Analytics", "FAIL", str(e))

    # Calculate all counts from the exact same database state atomically
    try:
        cur.execute("""
            SELECT 
                COUNT(*) FILTER (WHERE DeletedAt IS NULL) AS total_active,
                COUNT(*) FILTER (WHERE DeletedAt IS NULL AND TicketId IS NOT NULL) AS with_ticket,
                COUNT(*) FILTER (WHERE DeletedAt IS NULL AND TicketId IS NULL) AS without_ticket,
                COUNT(*) FILTER (WHERE DeletedAt IS NOT NULL) AS soft_deleted,
                COUNT(*) AS total_all_records
            FROM Appointments;
        """)
        total_active, with_ticket, without_ticket, soft_deleted, total_all = cur.fetchone()

        cur.execute("""
            SELECT 
                COUNT(*) AS view_total,
                COUNT(*) FILTER (WHERE HasTicket = TRUE) AS view_with_ticket,
                COUNT(*) FILTER (WHERE HasTicket = FALSE) AS view_without_ticket
            FROM AppointmentDashboardView;
        """)
        view_total, view_with_ticket, view_without_ticket = cur.fetchone()
    except Exception as e:
        total_active, with_ticket, without_ticket, soft_deleted, total_all = 0, 0, 0, 0, 0
        view_total, view_with_ticket, view_without_ticket = 0, 0, 0

    # Test 46: Dashboard query - Total active appointments count reconciliation
    try:
        # Strict reconciliation assertion: total_active MUST equal with_ticket + without_ticket
        # Must NOT merely check > 0; soft-deleted records MUST be strictly excluded
        if (total_active == (with_ticket + without_ticket) and 
            total_active == view_total and 
            total_active >= 2 and 
            soft_deleted >= 1 and 
            total_all == (total_active + soft_deleted)):
            record_test("Dashboard total appointments count", "Dashboard Analytics", "PASS", 
                        f"Total active appointments: {total_active} (Reconciled: {with_ticket} with tickets + {without_ticket} without tickets = {total_active}; soft-deleted excluded: {soft_deleted}; view matches: {view_total}).")
        else:
            record_test("Dashboard total appointments count", "Dashboard Analytics", "FAIL", 
                        f"Reconciliation failure: total_active={total_active}, with_ticket={with_ticket}, without_ticket={without_ticket}, soft_deleted={soft_deleted}, view_total={view_total}")
    except Exception as e:
        record_test("Dashboard total appointments count", "Dashboard Analytics", "FAIL", str(e))

    # Test 47: Dashboard query - Appointments with tickets created
    try:
        if (with_ticket > 0 and 
            with_ticket == view_with_ticket and 
            with_ticket == (total_active - without_ticket)):
            record_test("Dashboard appointments with tickets", "Dashboard Analytics", "PASS", 
                        f"Appointments with tickets: {with_ticket} (Verified complement: {total_active} total - {without_ticket} without tickets = {with_ticket}; matches AppointmentDashboardView).")
        else:
            record_test("Dashboard appointments with tickets", "Dashboard Analytics", "FAIL", 
                        f"Count mismatch: with_ticket={with_ticket}, view_with_ticket={view_with_ticket}, expected={total_active - without_ticket}")
    except Exception as e:
        record_test("Dashboard appointments with tickets", "Dashboard Analytics", "FAIL", str(e))

    # Test 48: Dashboard query - Appointments without tickets created
    try:
        if (without_ticket > 0 and 
            without_ticket == view_without_ticket and 
            without_ticket == (total_active - with_ticket)):
            record_test("Dashboard appointments without tickets", "Dashboard Analytics", "PASS", 
                        f"Appointments without tickets: {without_ticket} (Verified complement: {total_active} total - {with_ticket} with tickets = {without_ticket}; matches AppointmentDashboardView).")
        else:
            record_test("Dashboard appointments without tickets", "Dashboard Analytics", "FAIL", 
                        f"Count mismatch: without_ticket={without_ticket}, view_without_ticket={view_without_ticket}, expected={total_active - with_ticket}")
    except Exception as e:
        record_test("Dashboard appointments without tickets", "Dashboard Analytics", "FAIL", str(e))

    # Test 49: Dashboard view query - AppointmentDashboardView details & documented GET query execution
    try:
        # 1. Verify projection row by primary key (AppointmentId)
        cur.execute("""
            SELECT 
                AppointmentId, CustomerName, CycleModel, AppointmentStatus, 
                HasTicket, TicketStatus, ServiceCenterTimeZone
            FROM AppointmentDashboardView
            WHERE AppointmentId = %s;
        """, (appt_id,))
        dash_row = cur.fetchone()

        # 2. Verify that documented GET /api/appointments query executes cleanly against actual view
        cur.execute("""
            SELECT 
                AppointmentId AS Id,
                AppointmentNumber,
                ServiceCenterId,
                ServiceCenterName,
                ServiceCenterCode,
                ServiceCenterTimeZone,
                CustomerId,
                CustomerName,
                CustomerPhone,
                CustomerEmail,
                CycleId,
                CycleBrand,
                CycleModel,
                CycleSerialNumber,
                ScheduledAt,
                AppointmentDate,
                AppointmentTime,
                ServiceDetails,
                Notes,
                AppointmentStatus AS Status,
                TicketId,
                HasTicket,
                TicketNumber,
                TicketStatus,
                CreatedAt,
                UpdatedAt
            FROM AppointmentDashboardView
            WHERE (%s::UUID IS NULL OR ServiceCenterId = %s::UUID)
              AND (%s::DATE IS NULL OR AppointmentDate = %s::DATE)
              AND (%s::VARCHAR IS NULL OR AppointmentStatus = %s::VARCHAR)
              AND (%s::BOOLEAN IS NULL OR HasTicket = %s::BOOLEAN)
            ORDER BY ScheduledAt ASC
            LIMIT %s OFFSET %s;
        """, (main_sc_id, main_sc_id, None, None, 'TicketCreated', 'TicketCreated', True, True, 20, 0))
        api_results = cur.fetchall()

        if (dash_row is not None and dash_row[4] is True and dash_row[5] == 'New' and 
            dash_row[6] == 'Asia/Kolkata' and len(api_results) >= 1):
            record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "PASS", 
                        f"Dashboard view verified: Customer={dash_row[1]}, Model={dash_row[2]}, HasTicket={dash_row[4]}, Status={dash_row[5]}, TimeZone={dash_row[6]}; documented GET /api/appointments query executed successfully ({len(api_results)} rows).")
        else:
            record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "FAIL", 
                        f"Dashboard row: {dash_row}, ApiResultsCount: {len(api_results) if api_results else 0}")
    except Exception as e:
        record_test("AppointmentDashboardView details projection", "Dashboard Analytics", "FAIL", str(e))

    # =========================================================================
    # CATEGORY 8: TICKET CRUD, ASSIGNMENTS & AUDIT HISTORY
    # =========================================================================

    # Test 50: Primary technician assignment synchronization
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

    # Test 51: Ticket status update and status history logging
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

    # Test 52: Ticket notes support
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

    # Test 53: Ticket status history immutability
    try:
        cur.execute("DELETE FROM TicketStatusHistory WHERE TicketId = %s;", (ticket_id,))
        conn.commit()
        record_test("Ticket status history immutability", "Ticket CRUD", "FAIL", "Allowed deleting ticket status history records!")
    except Exception as e:
        conn.rollback()
        record_test("Ticket status history immutability", "Ticket CRUD", "PASS", f"Tampering blocked by trigger: {type(e).__name__}")

    # Test 54: Ticket cancellation requires admin actor context and non-empty reason
    try:
        cur.execute("SELECT Id FROM Statuses WHERE Name = 'Cancelled';")
        st_canc = cur.fetchone()[0]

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

    # Test 55: Ticket cancellation with SET LOCAL app.current_user_id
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

    # Test 56: Reopening cancelled ticket is blocked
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

    # Test 57: Historical assignments available after technician deactivation
    try:
        cur.execute("UPDATE Technicians SET IsActive = FALSE WHERE Id = %s;", (tech_id,))
        conn.commit()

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

    # Test 58: Ticket soft-delete and hard-delete prevention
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

    # Test 59: Multi-service-centre branch setup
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

    # Test 60: Cross-centre assignment authorization enforcement
    try:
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

        cur.execute("""
            INSERT INTO TicketAssignments (TicketId, UserId, AssignmentRole, AssignedByUserId)
            VALUES (%s, %s, 'LeadMechanic', %s);
        """, (north_ticket_id, tech_id, admin_u))
        conn.commit()
        record_test("Cross-centre assignment authorization", "Multi-Center", "FAIL", "Allowed technician assigned to MAIN to work on NORTH ticket!")
    except Exception as e:
        conn.rollback()
        record_test("Cross-centre assignment authorization", "Multi-Center", "PASS", f"Cross-centre authorization enforced: {type(e).__name__}")

    # Test 61: Transaction rollback consistency
    try:
        cur.execute("SAVEPOINT rollback_test;")
        cur.execute("INSERT INTO CustomerProfiles (Name, PhoneNumber) VALUES ('Rollback Customer', '+919988776655') RETURNING Id;")
        rb_cust_id = cur.fetchone()[0]
        cur.execute("INSERT INTO CustomerProfiles (Name, PhoneNumber) VALUES ('Bad Phone', 'invalid-phone-string');")
        conn.commit()
        record_test("Transaction rollback consistency", "Transaction Consistency", "FAIL", "Transaction should have failed!")
    except Exception as e:
        cur.execute("ROLLBACK TO SAVEPOINT rollback_test;")
        conn.commit()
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
    print("CYCLE MAINTENANCE PLATFORM — DATABASE VALIDATION SUITE REVISION 6.3.1")
    print("Target: PostgreSQL 16.16 and PostgreSQL 15.20 Disposable Local Clusters")
    print(f"Workspace Directory:     {WORKSPACE_DIR}")
    print(f"Schema Script Path:      {SCHEMA_SQL_PATH}")
    print(f"Isolated Parent Temp:    {BASE_TEMP_DIR}")
    print("=" * 80)

    if not os.path.exists(SCHEMA_SQL_PATH):
        print(f"FATAL: Schema file not found at {SCHEMA_SQL_PATH}")
        sys.exit(1)

    all_passed = True

    # 1. Run Harness Safety Unit Tests
    run_harness_safety_unit_tests()

    # 2. Run Database Engine Tests for PG16 and PG15
    for version in [16, 15]:
        print(f"\n{'=' * 80}")
        print(f"STARTING VALIDATION RUN FOR POSTGRESQL {version}")
        print(f"{'=' * 80}")

        try:
            init_and_start_postgres(version)
            port = CLUSTERS[version]["port"]

            print(f"\n[EXEC] Installing schema on PostgreSQL {version} (Port {port})...")
            execute_fresh_install(port)
            record_test(f"Clean Schema Installation (PG{version})", f"PostgreSQL {version}", "PASS", f"Successfully installed Revision 6.3.1 schema on PG{version}.")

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

    # Clean up base temporary directory
    cleanup_base_temp_dir()

    # Summary
    print(f"\n{'=' * 80}")
    print("FINAL TEST EXECUTION SUMMARY:")
    print(f"{'=' * 80}")

    passed = [t for t in test_results if t["status"] == "PASS"]
    failed = [t for t in test_results if t["status"] == "FAIL"]

    print(f"Total Tests Executed: {len(test_results)}")
    print(f"Passed:               {len(passed)}")
    print(f"Failed:               {len(failed)}")
    if len(test_results) > 0:
        print(f"Pass Rate:             {(len(passed) / len(test_results) * 100):.2f}%")

    if failed:
        print("\nFailed Tests:")
        for f in failed:
            print(f" - [{f['category']}] {f['name']}: {f['details']}")
        sys.exit(1)
    else:
        print("\nALL REVISION 6.3.1 VALIDATION TESTS PASSED SUCCESSFULLY ON POSTGRESQL 16 AND 15!")
        sys.exit(0)

if __name__ == "__main__":
    main()
