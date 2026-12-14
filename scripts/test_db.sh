#!/usr/bin/env bash
# Applies all migrations to a throwaway PostgreSQL cluster and runs the SQL
# tests in supabase/tests/db. Needs PostgreSQL 15+ server binaries (initdb,
# pg_ctl). Against a real local Supabase stack use `supabase db reset` and
# run the *_test.sql files with psql instead (skip 00_supabase_shim.sql).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PGBIN="${PGBIN:-$(dirname "$(command -v initdb 2>/dev/null || ls /usr/lib/postgresql/*/bin/initdb | tail -1)")}"
DATA="$(mktemp -d)"
PORT="${PGPORT_TEST:-54329}"
SOCK="$DATA/sock"; mkdir -p "$SOCK"
RUNAS=()
if [ "$(id -u)" = "0" ]; then
  # initdb refuses to run as root; use the postgres user if present.
  chown -R postgres "$DATA"; RUNAS=(sudo -u postgres)
  command -v sudo >/dev/null || RUNAS=(su postgres -c)
fi
run() { if [ ${#RUNAS[@]} -eq 0 ]; then "$@"; elif [ "${RUNAS[0]}" = su ]; then su postgres -s /bin/bash -c "$(printf '%q ' "$@")"; else "${RUNAS[@]}" "$@"; fi; }
cleanup() { run "$PGBIN/pg_ctl" -D "$DATA/db" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$DATA"; }
trap cleanup EXIT

run "$PGBIN/initdb" -D "$DATA/db" -U postgres -A trust >/dev/null
run "$PGBIN/pg_ctl" -D "$DATA/db" -o "-p $PORT -k $SOCK -c listen_addresses=''" -w start >/dev/null
PSQL=(psql -X -q -t -o /dev/null -v ON_ERROR_STOP=1 -h "$SOCK" -p "$PORT" -U postgres -d postgres)

"${PSQL[@]}" -f "$ROOT/supabase/tests/db/00_supabase_shim.sql"
for f in "$ROOT"/supabase/migrations/*.sql; do
  echo "migrate: $(basename "$f")"
  "${PSQL[@]}" -f "$f"
done
"${PSQL[@]}" -f "$ROOT/supabase/seed.sql"
for f in "$ROOT"/supabase/tests/db/[1-9]*_test.sql; do
  echo "test: $(basename "$f")"
  "${PSQL[@]}" -f "$f"
done
echo "All database tests passed."
