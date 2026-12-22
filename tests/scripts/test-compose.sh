#!/usr/bin/env bash
# Validates Compose definitions across all environments, guards environment hygiene,
# and optionally runs a live container smoke check (`--smoke`).
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT_DIR"

SMOKE=false
if [[ "${1:-}" == "--smoke" ]]; then
  SMOKE=true
fi

if ! command -v docker >/dev/null 2>&1; then
  printf 'Required command not found: docker\n' >&2
  exit 1
fi

for env_file in .env.example .env.dev .env.staging .env.production; do
  if [[ ! -f "$env_file" ]]; then
    printf 'Missing required environment file: %s\n' "$env_file" >&2
    exit 1
  fi
  printf 'Validating compose.yml with %s\n' "$env_file"
  docker compose --env-file "$env_file" config -q
done

# Every stack file must also validate cleanly on its own.
shopt -s nullglob
stack_files=(stacks/compose.*.yml)
shopt -u nullglob
if (( ${#stack_files[@]} == 0 )); then
  printf 'Expected at least one stack file in stacks/.\n' >&2
  exit 1
fi
for stack_file in "${stack_files[@]}"; do
  # langfuse depends on postgres, redis, and seaweedfs, so validate it via compose.yml.
  if [[ "$stack_file" == "stacks/compose.langfuse.yml" ]]; then
    continue
  fi
  printf 'Validating standalone %s\n' "$stack_file"
  docker compose -f "$stack_file" --env-file .env.dev config -q
done

# Ensure staging and production templates keep placeholders and never reuse dev defaults.
for env_file in .env.staging .env.production; do
  if grep -Eq '=(dev-|0000000000000000)' "$env_file"; then
    printf '%s must not contain dev credentials.\n' "$env_file" >&2
    exit 1
  fi
done

# Ensure production uses restart: always.
if ! grep -Eq '^RESTART_POLICY=always$' .env.production; then
  printf '.env.production must set RESTART_POLICY=always.\n' >&2
  exit 1
fi

# Ensure no stack uses mutable :latest tags.
if grep -En 'image:[[:space:]]*[^[:space:]]+:latest([[:space:]]|$)' stacks/compose.*.yml; then
  printf 'Pin explicit image tags in stacks/compose.*.yml instead of :latest.\n' >&2
  exit 1
fi

# Ensure RabbitMQ keeps a stable hostname so Mnesia data survives container recreation.
if [[ -f stacks/compose.rabbitmq.yml ]] && ! grep -Eq '^[[:space:]]+hostname:[[:space:]]*[^[:space:]]+' stacks/compose.rabbitmq.yml; then
  printf 'stacks/compose.rabbitmq.yml must define a stable hostname.\n' >&2
  exit 1
fi

# Validate shell syntax of any init scripts.
while IFS= read -r -d '' script; do
  bash -n "$script"
done < <(find init scripts tests/scripts -type f -name '*.sh' -print0 2>/dev/null || true)

printf 'Compose configuration checks passed (%s stack file(s)).\n' "${#stack_files[@]}"

if [[ "$SMOKE" == true ]]; then
  SMOKE_PROJECT="infra-smoke-$$"
  SMOKE_NET="${SMOKE_PROJECT}-net"
  cleanup() {
    COMPOSE_PROJECT_NAME="$SMOKE_PROJECT" INFRA_NETWORK_NAME="$SMOKE_NET" \
      docker compose --env-file .env.dev down -v --remove-orphans >/dev/null 2>&1 || true
  }
  trap cleanup EXIT

  smoke_services=()
  for svc in postgres redis; do
    if [[ -f "stacks/compose.${svc}.yml" ]]; then
      smoke_services+=("$svc")
    fi
  done
  if [[ -f stacks/compose.langfuse.yml ]]; then
    smoke_services+=(langfuse-web langfuse-worker)
  fi
  if (( ${#smoke_services[@]} == 0 )); then
    # Fall back to the first service defined in compose.yml.
    first_svc="$(docker compose --env-file .env.dev config --services | head -n 1)"
    smoke_services+=("$first_svc")
  fi

  printf 'Running live smoke test for: %s\n' "${smoke_services[*]}"
  # Port 0 tells Docker to pick free ephemeral loopback ports so smoke tests never clash with local services.
  COMPOSE_PROJECT_NAME="$SMOKE_PROJECT" \
    INFRA_NETWORK_NAME="$SMOKE_NET" \
    POSTGRES_PORT=0 \
    REDIS_PORT=0 \
    SEAWEEDFS_S3_PORT=0 \
    SEAWEEDFS_FILER_PORT=0 \
    SEAWEEDFS_MASTER_PORT=0 \
    QDRANT_HTTP_PORT=0 \
    QDRANT_GRPC_PORT=0 \
    RABBITMQ_AMQP_PORT=0 \
    RABBITMQ_MANAGEMENT_PORT=0 \
    NEO4J_HTTP_PORT=0 \
    NEO4J_BOLT_PORT=0 \
    LANGFUSE_PORT=0 \
    CLICKHOUSE_HTTP_PORT=0 \
    CLICKHOUSE_NATIVE_PORT=0 \
    docker compose --env-file .env.dev up -d --wait --wait-timeout 180 "${smoke_services[@]}"

  if [[ -f stacks/compose.postgres.yml ]]; then
    printf 'Verifying PostgreSQL init script results (pgvector extension)...\n'
    COMPOSE_PROJECT_NAME="$SMOKE_PROJECT" INFRA_NETWORK_NAME="$SMOKE_NET" \
      docker compose --env-file .env.dev exec -T postgres sh -ec \
      'psql -v ON_ERROR_STOP=1 -tA -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "SELECT extname FROM pg_extension WHERE extname = '\''vector'\'';"' \
      | grep -qx 'vector'

    if [[ -f stacks/compose.langfuse.yml ]]; then
      printf 'Verifying PostgreSQL init script created langfuse database...\n'
      COMPOSE_PROJECT_NAME="$SMOKE_PROJECT" INFRA_NETWORK_NAME="$SMOKE_NET" \
        docker compose --env-file .env.dev exec -T postgres sh -ec \
        'psql -v ON_ERROR_STOP=1 -tA -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v db_name="$LANGFUSE_POSTGRES_DB" <<'\''SQL'\'' | grep -qx "$LANGFUSE_POSTGRES_DB"
SELECT datname FROM pg_database WHERE datname = :'\''db_name'\'';
SQL'
    fi
  fi

  printf 'Live smoke test passed.\n'
fi
