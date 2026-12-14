#!/usr/bin/env bash
set -euo pipefail

PSQL="/opt/homebrew/opt/postgresql@16/bin/psql"
HOST="127.0.0.1"
PORT="5435"
ADMIN_USER="cycle_pg_admin"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
CANONICAL_SQL="$REPO_ROOT/dbcreation/cycle_maintenance_final_schema.sql"
MIG_01="$SCRIPT_DIR/20261214_01_R631_CreateSchemaVersions.sql"
MIG_02="$SCRIPT_DIR/20261214_02_R631_TicketsCompletionAndLock.sql"
MIG_03="$SCRIPT_DIR/20261214_03_R631_CreateServiceHistory.sql"
MIG_04="$SCRIPT_DIR/20261214_04_R631_UsersTokenVersion.sql"
RB_04="$SCRIPT_DIR/Rollback/20261214_04_R631_Rollback_UsersTokenVersion.sql"

for f in "$CANONICAL_SQL" "$MIG_01" "$MIG_02" "$MIG_03" "$MIG_04" "$RB_04"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: Missing required file: $f" >&2
    exit 1
  fi
done

SUM_01="$(shasum -a 256 "$MIG_01" | awk '{print $1}')"
SUM_02="$(shasum -a 256 "$MIG_02" | awk '{print $1}')"
SUM_03="$(shasum -a 256 "$MIG_03" | awk '{print $1}')"
SUM_04="$(shasum -a 256 "$MIG_04" | awk '{print $1}')"

if [[ "$SUM_01" != "63b4f04a15faebde88bc9741088daedc0e25378b7043d1fb61e4a9b36eff3a33" || \
      "$SUM_02" != "cf013bbf591d01bc0eb80fd2ccdba35fc8bd114e71f8907a038d39f8ffaed130" || \
      "$SUM_03" != "1da1c4317a379b2becdd18992738acb0823d964a729ec11d25ee4adb43d7eda4" ]]; then
  echo "ERROR: Frozen migration checksum mismatch! Aborting." >&2
  exit 1
fi

echo "Verified frozen hashes 01/02/03."
echo "New migration 04 SHA-256: $SUM_04"

read -r -s -p "Enter local PostgreSQL password for $ADMIN_USER ($HOST:$PORT): " PGPASSWORD
echo ""
export PGPASSWORD
trap 'unset PGPASSWORD' EXIT

run_mig() {
  local db="$1"
  local file="$2"
  local sum="$3"
  {
    echo "BEGIN;"
    echo "SET LOCAL migration.checksum = '$sum';"
    sed 's/^BEGIN;//; s/^COMMIT;//' "$file"
    echo "COMMIT;"
  } | "$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d "$db" -v ON_ERROR_STOP=1 >/dev/null
}

DISPOSABLE_DB="cycle_maintenance_disposable_04"
echo "[1/4] Testing 04 + Rollback + Reapply on disposable DB: $DISPOSABLE_DB"
"$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS $DISPOSABLE_DB;"
"$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE $DISPOSABLE_DB;"
"$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d "$DISPOSABLE_DB" -v ON_ERROR_STOP=1 -f "$CANONICAL_SQL" >/dev/null
run_mig "$DISPOSABLE_DB" "$MIG_01" "$SUM_01"
run_mig "$DISPOSABLE_DB" "$MIG_02" "$SUM_02"
run_mig "$DISPOSABLE_DB" "$MIG_03" "$SUM_03"
run_mig "$DISPOSABLE_DB" "$MIG_04" "$SUM_04"
run_mig "$DISPOSABLE_DB" "$RB_04" "$SUM_04"
run_mig "$DISPOSABLE_DB" "$MIG_04" "$SUM_04"
"$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE $DISPOSABLE_DB;"
echo "Disposable DB apply -> rollback -> reapply PASSED."

for TARGET_DB in cycle_maintenance_dev cycle_maintenance_test; do
  echo "[2/4] Applying 04 to $TARGET_DB"
  run_mig "$TARGET_DB" "$MIG_04" "$SUM_04"
  echo "Verified $TARGET_DB:"
  "$PSQL" -h "$HOST" -p "$PORT" -U "$ADMIN_USER" -d "$TARGET_DB" -v ON_ERROR_STOP=1 -t -A -c "
    SELECT scriptname || '|' || checksum
    FROM public.schemaversions
    WHERE scriptname = '20261214_04_R631_UsersTokenVersion.sql';
    SELECT column_name || '|' || data_type || '|' || is_nullable || '|' || column_default
    FROM information_schema.columns
    WHERE table_schema='public' AND table_name='users' AND column_name='tokenversion';
  "
done

echo "DONE: Migration 04 validated and applied to cycle_maintenance_dev and cycle_maintenance_test."
