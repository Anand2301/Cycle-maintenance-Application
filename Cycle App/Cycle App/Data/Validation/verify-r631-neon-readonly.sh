#!/usr/bin/env bash
set -euo pipefail
set +x

# =============================================================================
# Phase 02.4E — Independent Read-Only Verification Runner (cycle_audit_reader)
# Target: cycle-maintenance-dev / dryrun-phase-02-2a / cycle-maintenance (public)
# =============================================================================
# SECURITY:
#   - Reads NEON_AUDIT_READER_URL strictly from inherited environment.
#   - Requires role 'cycle_audit_reader' (never accepts owner credentials).
#   - Enforces PGOPTIONS="-c default_transaction_read_only=on" on all queries.
#   - Never prints, logs, or persists credentials.
# =============================================================================

VAL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${VAL_DIR}/../../.." && pwd)"

EXP_C01="63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33"
EXP_C02="cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130"
EXP_C03="1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4"
EXP_FP="f34b7b2484ea5b87358a9bb0a84ce9d7"

LOG_DIR="${REPO_ROOT}/docs/audit-reports/logs"
mkdir -p "${LOG_DIR}"
TIMESTAMP="$(date -u +"%Y%m%dT%H%M%SZ")"
LOG_FILE="${LOG_DIR}/02.4E-readonly-verify-${TIMESTAMP}.log"

cleanup_env() {
    unset PGHOST PGHOSTADDR PGPORT PGDATABASE PGUSER PGPASSWORD PGPASSFILE \
          PGSERVICE PGSERVICEFILE PGREALM PGOPTIONS PGSSLMODE PGSSLCERT \
          PGSSLKEY PGSSLROOTCERT PGSSLCRL PGCHANNELBINDING PGTARGETSESSIONATTRS \
          PGCONNECT_TIMEOUT || true
}
trap cleanup_env EXIT
cleanup_env

log() {
    printf '[%s] %s\n' "$(date -u +"%Y-%m-%dT%H:%M:%SZ")" "$*" | tee -a "${LOG_FILE}"
}

fail() {
    log "ERROR: $*"
    exit 1
}

if [[ -z "${NEON_AUDIT_READER_URL:-}" ]]; then
    echo "ERROR: NEON_AUDIT_READER_URL is not set in the environment." >&2
    exit 1
fi

command -v psql >/dev/null 2>&1 || fail "psql is not installed."
command -v python3 >/dev/null 2>&1 || fail "python3 is not installed."

log "=== Phase 02.4E Independent Read-Only Verification Started ==="
log "Log file: ${LOG_FILE}"

PARSER_EXPORTS=""
if ! PARSER_EXPORTS="$(python3 - <<'PY'
import os, shlex
from urllib.parse import urlparse, parse_qs, unquote

url = os.environ["NEON_AUDIT_READER_URL"]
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
if user != "cycle_audit_reader":
    raise SystemExit(f"REJECTED: Must connect as cycle_audit_reader (got '{user}').")
if not password:
    raise SystemExit("REJECTED: Missing password.")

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
[[ -n "${PARSER_EXPORTS//[[:space:]]/}" ]] || fail "Parser output empty."
eval "${PARSER_EXPORTS}"
export PGCONNECT_TIMEOUT=15
export PGOPTIONS="-c default_transaction_read_only=on"

run_ro() {
    psql -X -A -t -v ON_ERROR_STOP=1 -c "$1" 2>>"${LOG_FILE}"
}

SESSION_INFO="$(run_ro "SELECT current_database() || '|' || current_user || '|' || current_schema() || '|' || current_setting('server_version') || '|' || pg_is_in_recovery()::text;")" \
    || fail "Read-only connection failed."
log "Live session: ${SESSION_INFO}"
[[ "${SESSION_INFO}" == cycle-maintenance\|cycle_audit_reader\|public\|16.16*\|false ]] || fail "Unexpected session: ${SESSION_INFO}"

COUNTS="$(run_ro "
SELECT
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='r') || '|' ||
    (SELECT COUNT(*) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind='v') || '|' ||
    (SELECT COUNT(*) FROM pg_constraint WHERE connamespace='public'::regnamespace AND contype='f') || '|' ||
    (SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public') || '|' ||
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal) || '|' ||
    (SELECT COUNT(*) FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND NOT t.tgisinternal AND t.tgenabled='D') || '|' ||
    (SELECT COUNT(*) FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public');
")"
log "Object counts (tables|views|fks|indexes|triggers|disabled|funcs): ${COUNTS}"
[[ "${COUNTS}" == "46|3|98|156|50|0|92" ]] || fail "Object count mismatch: ${COUNTS}"

psql -X -v ON_ERROR_STOP=1 -f "${VAL_DIR}/R631_02_PostMigration_Check.sql" >> "${LOG_FILE}" 2>&1 \
    || fail "R631_02_PostMigration_Check.sql failed."

LEDGER="$(run_ro "SELECT string_agg(id::text || ':' || scriptname || ':' || checksum, '|' ORDER BY id) FROM public.schemaversions;")"
log "Ledger: ${LEDGER}"
[[ "${LEDGER}" == "1:20261214_01_R631_CreateSchemaVersions.sql:${EXP_C01}|2:20261214_02_R631_TicketsCompletionAndLock.sql:${EXP_C02}|3:20261214_03_R631_CreateServiceHistory.sql:${EXP_C03}" ]] \
    || fail "Ledger mismatch: ${LEDGER}"

REF_FP="$(run_ro "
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
")"
log "Reference fingerprint: ${REF_FP}"
[[ "${REF_FP}" == "${EXP_FP}" ]] || fail "Reference fingerprint mismatch: ${REF_FP}"

NULLABILITY="$(run_ro "
SELECT
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='cycles' AND column_name='brand') || '|' ||
    (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='cycles' AND column_name='serialnumber');
")"
log "Cycles nullability (brand|serialnumber): ${NULLABILITY}"
[[ "${NULLABILITY}" == "YES|YES" ]] || fail "Cycles nullability mismatch: ${NULLABILITY}"

log "=== PHASE 02.4E READ-ONLY VERIFICATION PASSED ==="
echo "Sanitized log saved to: ${LOG_FILE}"
