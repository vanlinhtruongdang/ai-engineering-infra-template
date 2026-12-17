#!/usr/bin/env bash
set -euo pipefail

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'SQL'
CREATE EXTENSION IF NOT EXISTS vector;
SQL

if [[ -n "${LANGFUSE_POSTGRES_DB:-}" && "${LANGFUSE_POSTGRES_DB}" != "${POSTGRES_DB}" ]]; then
  if [[ ! "${LANGFUSE_POSTGRES_DB}" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]]; then
    printf 'Invalid LANGFUSE_POSTGRES_DB identifier: %s\n' "${LANGFUSE_POSTGRES_DB}" >&2
    exit 1
  fi
  exists="$(
    psql -tA --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
      -v db_name="$LANGFUSE_POSTGRES_DB" \
      -c "SELECT 1 FROM pg_database WHERE datname = :'db_name'"
  )"
  if [[ "$exists" != "1" ]]; then
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
      -c "CREATE DATABASE \"${LANGFUSE_POSTGRES_DB}\";"
  fi
fi
