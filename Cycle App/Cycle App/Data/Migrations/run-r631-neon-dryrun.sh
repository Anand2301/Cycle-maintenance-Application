#!/usr/bin/env bash
set -euo pipefail
set +x

# =============================================================================
# Phase 02.4D — Isolated Neon Branch Migration Runner (Revision 6.3.1 Delta)
# Target: cycle-maintenance-dev / dryrun-phase-02-2a / cycle-maintenance (public)
# =============================================================================
# SECURITY:
#   - Reads NEON_DRYRUN_DATABASE_URL strictly from inherited environment.
#   - Parses URL into temporary libpq env vars (PGHOST/PGPASSWORD/etc.) so
#     credentials never appear in process arguments, logs, or files.
#   - Rejects override/duplicate query parameters and non-TLS sslmodes.
#   - Never modifies frozen migration SQL files or executes rollback automatically.
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPO_ROOT="$(cd "${DATA_DIR}/../../.." && pwd)"
VAL_DIR="${DATA_DIR}/Validation"
RB_FILE="${SCRIPT_DIR}/Rollback/20261214_R631_Rollback_Delta.sql"

M01_NAME="20261214_01_R631_CreateSchemaVersions.sql"
M02_NAME="20261214_02_R631_TicketsCompletionAndLock.sql"
M03_NAME="20261214_03_R631_CreateServiceHistory.sql"

EXP_C01="63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33"
EXP_C02="cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130"
EXP_C03="1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4"
EXP_CRB="3ef9e1c00e3c75e585473d338169a9fde62d8574e6dfcb44ade31ce4a82df838"

EXPECTED_HOST="ep-proud-dust-bddo1hc6.c-8.us-east-2.aws.neon.tech"
EXPECTED_DB="cycle-maintenance"
EXPECTED_ROLE="cycle-maintenance_owner"
EXPECTED_SCHEMA="public"

LOG_DIR="${REPO_ROOT}/docs/audit-reports/logs"
mkdir -p "${LOG_DIR}"
TIMESTAMP="$(date -u +"%Y%m%dT%H%M%SZ")"
LOG_FILE="${LOG_DIR}/02.4D-dryrun-${TIMESTAMP}.log"

cleanup_env() {
    unset PGHOST PGHOSTADDR PGPORT PGDATABASE PGUSER PGPASSWORD PGPASSFILE \
          PGSERVICE PGSERVICEFILE PGREALM PGOPTIONS PGSSLMODE PGSSLCERT \
          PGSSLKEY PGSSLROOTCERT PGSSLCRL PGCHANNELBINDING PGTARGETSESSIONATTRS \
          PGCONNECT_TIMEOUT || true
}
trap cleanup_env EXIT

# Clear any inherited libpq connection overrides before configuring target
cleanup_env

log() {
    printf '[%s] %s\n' "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" "$*" | tee -a "${LOG_FILE}"
}

fail() {
    log "ERROR: $*"
    exit 1
}

# 1. Require NEON_DRYRUN_DATABASE_URL from inherited environment
if [[ -z "${NEON_DRYRUN_DATABASE_URL:-}" ]]; then
    echo "ERROR: NEON_DRYRUN_DATABASE_URL is not set in the environment." >&2
    exit 1
fi

command -v psql >/dev/null 2>&1 || fail "psql is not installed or not in PATH."
command -v python3 >/dev/null 2>&1 || fail "python3 is not installed or not in PATH."
command -v shasum >/dev/null 2>&1 || fail "shasum is not installed or not in PATH."

log "=== Phase 02.4D Isolated Neon Dry-Run Runner Started ==="
log "Log file: ${LOG_FILE}"

# 2. Strictly validate URL and export temporary libpq env vars (zero process-arg exposure)
PARSER_EXPORTS=""
if ! PARSER_EXPORTS="$(python3 - <<'PY'
import os, shlex
from urllib.parse import urlparse, parse_qs, unquote

url = os.environ["NEON_DRYRUN_DATABASE_URL"]
u = urlparse(url)

if u.scheme not in ("postgresql", "postgres"):
    raise SystemExit(f"REJECTED: Invalid URL scheme '{u.scheme}'.")

host = u.hostname or ""
port = u.port or 5432
db = unquote(u.path.lstrip("/"))
user = unquote(u.username or "")
password = unquote(u.password or "")

if "-pooler" in host:
    raise SystemExit("REJECTED: Pooled endpoint detected (-pooler). Direct endpoint required.")
if host != "ep-proud-dust-bddo1hc6.c-8.us-east-2.aws.neon.tech":
    raise SystemExit(f"REJECTED: Unexpected hostname '{host}'.")
if port != 5432:
    raise SystemExit(f"REJECTED: Unexpected port '{port}'.")
if db != "cycle-maintenance":
    raise SystemExit(f"REJECTED: Unexpected database '{db}'.")
if user != "cycle-maintenance_owner":
    raise SystemExit(f"REJECTED: Unexpected role '{user}'.")
if not password:
    raise SystemExit("REJECTED: Missing password in connection URL.")

raw_qs = parse_qs(u.query, keep_blank_values=True)
forbidden = {"host", "hostaddr", "port", "dbname", "user", "service", "passfile", "sslcert", "sslkey", "sslrootcert", "target_session_attrs"}
allowed = {"sslmode", "channel_binding"}

for k, vals in raw_qs.items():
    kl = k.lower()
    if len(vals) > 1:
        raise SystemExit(f"REJECTED: Duplicate query parameter '{k}'.")
    if kl in forbidden:
        raise SystemExit(f"REJECTED: Forbidden override parameter '{k}'.")
    if kl not in allowed:
        raise SystemExit(f"REJECTED: Unexpected query parameter '{k}'.")

sslmode = (raw_qs.get("sslmode") or [""])[0].lower()
if sslmode not in ("require", "verify-ca", "verify-full"):
    raise SystemExit(f"REJECTED: sslmode must be require, verify-ca, or verify-full (got '{sslmode}').")

cb = (raw_qs.get("channel_binding") or [""])[0].lower()
if cb and cb not in ("require", "prefer", "disable"):
    raise SystemExit(f"REJECTED: Invalid channel_binding '{cb}'.")

print(f"export PGHOST={shlex.quote(host)}")
print(f"export PGPORT={shlex.quote(str(port))}")
print(f"export PGDATABASE={shlex.quote(db)}")
print(f"export PGUSER={shlex.quote(user)}")
print(f"export PGPASSWORD={shlex.quote(password)}")
print(f"export PGSSLMODE={shlex.quote(sslmode)}")
if cb:
    print(f"export PGCHANNELBINDING={shlex.quote(cb)}")
else:
    print("unset PGCHANNELBINDING || true")
PY
)"; then
    fail "Connection URL security validation failed."
fi
[[ -n "${PARSER_EXPORTS//[[:space:]]/}" ]] || fail "Connection URL parser produced empty output."
eval "${PARSER_EXPORTS}"

export PGCONNECT_TIMEOUT=15
log "Verified target endpoint metadata: host=${PGHOST} port=${PGPORT} db=${PGDATABASE} user=${PGUSER} sslmode=${PGSSLMODE} channel_binding=${PGCHANNELBINDING:-unset}"

# Read-only query helper (enforces default_transaction_read_only=on)
run_psql_readonly() {
    local sql="$1"
    PGOPTIONS="-c default_transaction_read_only=on" psql -X -A -t -v ON_ERROR_STOP=1 -c "${sql}" 2>>"${LOG_FILE}"
}

run_psql_readonly_file() {
    local file="$1"
    PGOPTIONS="-c default_transaction_read_only=on" psql -X -v ON_ERROR_STOP=1 -f "${file}" >> "${LOG_FILE}" 2>&1
}

report_committed_state() {
    local has_sv=""
    if ! has_sv="$(run_psql_readonly "SELECT (to_regclass('public.schemaversions') IS NOT NULL)::int;")"; then
        log "Current SchemaVersions ledger: UNKNOWN (database unavailable during state check)."
        return 0
    fi
    if [[ "${has_sv}" == "1" ]]; then
        log "Current SchemaVersions ledger:"
        if ! run_psql_readonly "SELECT id || '|' || scriptname || '|' || checksum || '|' || appliedat FROM public.schemaversions ORDER BY id;" | tee -a "${LOG_FILE}"; then
            log "Current SchemaVersions ledger: UNKNOWN (failed to query rows)."
        fi
    else
        log "Current SchemaVersions ledger: table does not exist."
    fi
}

# 3. Verify live session identity, PostgreSQL version & recovery state ('false')
SESSION_INFO="$(run_psql_readonly "SELECT current_database() || '|' || current_user || '|' || current_schema() || '|' || current_setting('server_version') || '|' || pg_is_in_recovery()::text;")" \
    || fail "Failed to connect to Neon direct endpoint."

log "Live session: ${SESSION_INFO}"
IFS='|' read -r LIVE_DB LIVE_USER LIVE_SCHEMA LIVE_VER LIVE_REC <<< "${SESSION_INFO}"
[[ "${LIVE_DB}" == "${EXPECTED_DB}" ]] || fail "Database mismatch: ${LIVE_DB}"
[[ "${LIVE_USER}" == "${EXPECTED_ROLE}" ]] || fail "Role mismatch: ${LIVE_USER}"
[[ "${LIVE_SCHEMA}" == "${EXPECTED_SCHEMA}" ]] || fail "Schema mismatch: ${LIVE_SCHEMA}"
[[ "${LIVE_VER}" == 16.16* ]] || fail "PostgreSQL version mismatch: ${LIVE_VER}"
[[ "${LIVE_REC}" == "false" ]] || fail "Database is in recovery mode (expected 'false', got '${LIVE_REC}')."

# 4. Require explicit Neon Console branch & recovery confirmation
echo ""
echo "Target Metadata Confirmed:"
echo "  Project:     cycle-maintenance-dev (cool-waterfall-29086461)"
echo "  Branch:      dryrun-phase-02-2a (br-tiny-dust-bdps6be9)"
echo "  Endpoint:    ep-proud-dust-bddo1hc6 (${EXPECTED_HOST})"
echo "  Database:    ${LIVE_DB} (schema: ${LIVE_SCHEMA}, role: ${LIVE_USER}, PG: ${LIVE_VER}, recovery: ${LIVE_REC})"
echo ""
read -r -p "Confirm Neon Console shows branch 'dryrun-phase-02-2a' and recovery readiness [yes/NO]: " CONFIRM_BRANCH
[[ "${CONFIRM_BRANCH}" == "yes" ]] || fail "Aborted by user at branch identity confirmation."
log "User confirmed Neon Console branch 'dryrun-phase-02-2a' and recovery readiness."

# 5. Verify all four frozen SQL SHA-256 checksums
verify_sha256() {
    local file="$1"
    local expected="$2"
    [[ -f "${file}" ]] || fail "Missing file: ${file}"
    local actual
    actual="$(shasum -a 256 "${file}" | awk '{print $1}')"
    [[ "${actual}" == "${expected}" ]] || fail "Checksum mismatch for ${file}: expected ${expected}, got ${actual}"
    log "Checksum verified: $(basename "${file}") -> ${actual}"
}

verify_sha256 "${SCRIPT_DIR}/${M01_NAME}" "${EXP_C01}"
verify_sha256 "${SCRIPT_DIR}/${M02_NAME}" "${EXP_C02}"
verify_sha256 "${SCRIPT_DIR}/${M03_NAME}" "${EXP_C03}"
verify_sha256 "${RB_FILE}" "${EXP_CRB}"

# 6. Read-only preflight: privileges, ownership, canonical definitions, counts & reference fingerprints
PRIV_CHECK="$(run_psql_readonly "
SELECT
    has_schema_privilege(current_user, 'public', 'USAGE, CREATE')::text || '|' ||
    (SELECT COUNT(*) FROM pg_tables WHERE schemaname='public' AND tablename IN ('tickets','customerprofiles','cycles','statuses','users') AND tableowner=current_user);
")"
log "Privilege & ownership check (usage_create|owned_core_tables): ${PRIV_CHECK}"
[[ "${PRIV_CHECK}" == "true|5" ]] || fail "Insufficient DDL privileges or table ownership: ${PRIV_CHECK}"

CANON_DEF_CHECK="$(run_psql_readonly "
SELECT
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='cycles' AND column_name='brand') || '|' ||
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='cycles' AND column_name='serialnumber') || '|' ||
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name='createdby') || '|' ||
    (SELECT relkind::text FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relname='customers');
")"
log "Canonical definition check (cycles.brand|cycles.serial|tickets.createdby|customers.relkind): ${CANON_DEF_CHECK}"
[[ "${CANON_DEF_CHECK}" == "YES|YES|NO|v" ]] || fail "Canonical schema definition mismatch: ${CANON_DEF_CHECK}"

log "Running read-only preflight script (R631_01_PreMigration_Check.sql)..."
run_psql_readonly_file "${VAL_DIR}/R631_01_PreMigration_Check.sql" || fail "R631_01_PreMigration_Check.sql failed."

PRE_COUNTS="$(run_psql_readonly "
SELECT
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r') || '|' ||
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v') || '|' ||
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f') || '|' ||
    (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public') || '|' ||
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal) || '|' ||
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal AND t.tgenabled='D') || '|' ||
    (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public');
")"
log "Preflight counts (tables|views|fks|indexes|triggers|disabled|funcs): ${PRE_COUNTS}"
[[ "${PRE_COUNTS}" == "44|3|91|149|47|0|89" ]] || fail "Baseline count mismatch: expected 44|3|91|149|47|0|89, got ${PRE_COUNTS}"

PRE_GATES="$(run_psql_readonly "
SELECT
    (to_regclass('public.schemaversions') IS NOT NULL)::int || '|' ||
    (to_regclass('public.servicehistory') IS NOT NULL)::int || '|' ||
    (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name IN ('finalamount','completedby','diagnosis','workperformed','completionnotes','islocked')) || '|' ||
    (SELECT COUNT(*) FROM public.statuses WHERE name='Completed' AND isactive=TRUE) || '|' ||
    (SELECT COUNT(*) FROM public.users) || '|' ||
    (SELECT COUNT(*) FROM public.customerprofiles) || '|' ||
    (SELECT COUNT(*) FROM public.cycles) || '|' ||
    (SELECT COUNT(*) FROM public.tickets) || '|' ||
    (SELECT COUNT(*) FROM public.appointments) || '|' ||
    (SELECT COUNT(*) FROM public.ticketstatushistory);
")"
log "Preflight gates (sv|sh|tcols|comp_st|users|cust|cycles|tickets|appts|tsh): ${PRE_GATES}"
[[ "${PRE_GATES}" == "0|0|0|1|0|0|0|0|0|0" ]] || fail "Preflight gate mismatch: expected 0|0|0|1|0|0|0|0|0|0, got ${PRE_GATES}"

REF_FINGERPRINT_SQL="
SELECT md5(
    COALESCE((SELECT string_agg(to_jsonb(r)::text, ',' ORDER BY r.id) FROM public.roles r), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(g)::text, ',' ORDER BY g.id) FROM public.groups g), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(s)::text, ',' ORDER BY s.id) FROM public.statuses s), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(p)::text, ',' ORDER BY p.id) FROM public.priorities p), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(d)::text, ',' ORDER BY d.id) FROM public.demorequeststatuses d), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(sc)::text, ',' ORDER BY sc.id) FROM public.servicecenters sc), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(cat)::text, ',' ORDER BY cat.id) FROM public.servicecategories cat), '') || '|' ||
    COALESCE((SELECT string_agg(to_jsonb(srv)::text, ',' ORDER BY srv.id) FROM public.services srv), '')
);
"
PRE_REF_FP="$(run_psql_readonly "${REF_FINGERPRINT_SQL}")"
log "Pre-migration seeded reference fingerprint: ${PRE_REF_FP}"

# 7. Explicit interactive confirmation before executing any DDL
echo ""
read -r -p "Type 'EXECUTE_DRYRUN_PHASE_02_4D' to execute migrations 01, 02, 03 on dryrun-phase-02-2a: " EXEC_CONFIRM
[[ "${EXEC_CONFIRM}" == "EXECUTE_DRYRUN_PHASE_02_4D" ]] || fail "DDL execution cancelled by user."
log "User authorized forward migration execution on dryrun-phase-02-2a."

execute_migration_step() {
    local sql_file="$1"
    local expected_checksum="$2"
    local label
    label="$(basename "${sql_file}")"

    # Reverify exact file checksum immediately before execution
    verify_sha256 "${sql_file}" "${expected_checksum}"

    local start_ms end_ms elapsed_ms
    start_ms="$(python3 -c 'import time; print(int(time.time()*1000))')"

    log "Executing ${label}..."
    if ! python3 - "${sql_file}" "${expected_checksum}" <<'PY' | psql -X -v ON_ERROR_STOP=1 >> "${LOG_FILE}" 2>&1
import sys
path, csum = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8") as f:
    sql = f.read()
inject = f"BEGIN;\nSET LOCAL migration.checksum = '{csum}';\n"
if "BEGIN;" not in sql:
    raise SystemExit("Expected BEGIN; in migration file")
print(sql.replace("BEGIN;", inject, 1))
PY
    then
        log "FAILED during ${label}. Stopping immediately (no automatic rollback)."
        report_committed_state
        exit 1
    fi

    end_ms="$(python3 -c 'import time; print(int(time.time()*1000))')"
    elapsed_ms="$((end_ms - start_ms))"
    log "Committed ${label} in ~${elapsed_ms} ms."
}

# Step 1: 20261214_01
execute_migration_step "${SCRIPT_DIR}/${M01_NAME}" "${EXP_C01}"
C1="$(run_psql_readonly "SELECT (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r') || '|' || (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v') || '|' || (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f') || '|' || (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public') || '|' || (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal) || '|' || (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public');")"
log "Post-01 counts: ${C1}"
[[ "${C1}" == "45|3|91|151|47|89" ]] || { report_committed_state; fail "Post-01 counts mismatch: ${C1}"; }
L1="$(run_psql_readonly "SELECT checksum FROM public.schemaversions WHERE scriptname='${M01_NAME}';")"
[[ "${L1}" == "${EXP_C01}" ]] || { report_committed_state; fail "Post-01 ledger checksum mismatch: ${L1}"; }

# Step 2: 20261214_02
execute_migration_step "${SCRIPT_DIR}/${M02_NAME}" "${EXP_C02}"
C2="$(run_psql_readonly "SELECT (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r') || '|' || (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v') || '|' || (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f') || '|' || (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public') || '|' || (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal) || '|' || (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public');")"
log "Post-02 counts: ${C2}"
[[ "${C2}" == "45|3|92|151|48|90" ]] || { report_committed_state; fail "Post-02 counts mismatch: ${C2}"; }
L2="$(run_psql_readonly "SELECT checksum FROM public.schemaversions WHERE scriptname='${M02_NAME}';")"
[[ "${L2}" == "${EXP_C02}" ]] || { report_committed_state; fail "Post-02 ledger checksum mismatch: ${L2}"; }

# Step 3: 20261214_03
execute_migration_step "${SCRIPT_DIR}/${M03_NAME}" "${EXP_C03}"
C3="$(run_psql_readonly "SELECT (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r') || '|' || (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v') || '|' || (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f') || '|' || (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public') || '|' || (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal) || '|' || (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public');")"
log "Post-03 counts: ${C3}"
[[ "${C3}" == "46|3|98|156|50|92" ]] || { report_committed_state; fail "Post-03 counts mismatch: ${C3}"; }
L3="$(run_psql_readonly "SELECT checksum FROM public.schemaversions WHERE scriptname='${M03_NAME}';")"
[[ "${L3}" == "${EXP_C03}" ]] || { report_committed_state; fail "Post-03 ledger checksum mismatch: ${L3}"; }

# 8. Immediate post-migration verification
log "Running read-only post-migration verification (R631_02_PostMigration_Check.sql)..."
run_psql_readonly_file "${VAL_DIR}/R631_02_PostMigration_Check.sql" || { report_committed_state; fail "R631_02_PostMigration_Check.sql failed."; }

POST_ASSERT="$(run_psql_readonly "
SELECT
    (SELECT COUNT(*) FROM public.schemaversions) || '|' ||
    (SELECT COUNT(*) FROM public.servicehistory) || '|' ||
    (SELECT COUNT(*) FROM public.users) || '|' ||
    (SELECT COUNT(*) FROM public.customerprofiles) || '|' ||
    (SELECT COUNT(*) FROM public.cycles) || '|' ||
    (SELECT COUNT(*) FROM public.tickets) || '|' ||
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal AND t.tgenabled='D') || '|' ||
    (SELECT COUNT(*) FROM information_schema.columns WHERE table_schema='public' AND table_name='tickets' AND column_name IN ('finalamount','completedby','diagnosis','workperformed','completionnotes','islocked'));
")"
log "Post-migration data & object check (sv|sh|users|cust|cycles|tickets|disabled_trig|tcols): ${POST_ASSERT}"
[[ "${POST_ASSERT}" == "3|0|0|0|0|0|0|6" ]] || { report_committed_state; fail "Post-migration assertion failed: ${POST_ASSERT}"; }

POST_REF_FP="$(run_psql_readonly "${REF_FINGERPRINT_SQL}")"
log "Post-migration seeded reference fingerprint: ${POST_REF_FP}"
[[ "${POST_REF_FP}" == "${PRE_REF_FP}" ]] || { report_committed_state; fail "Seeded reference data changed unexpectedly!"; }

report_committed_state
log "=== ISOLATED DRY-RUN PASSED — READY FOR PHASE 02.4E REVIEW ==="
echo ""
echo "Sanitized log saved to: ${LOG_FILE}"
