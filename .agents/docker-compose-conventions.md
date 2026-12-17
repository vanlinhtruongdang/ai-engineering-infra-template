# Docker Compose conventions

## Repository scope

This repository provides a fast, modular Docker Compose foundation for shared backing services and container networking used by separate backend and frontend repositories.

Keep server provisioning, reverse proxy/TLS termination, deployment automation, and application source code outside this repository unless the project explicitly adopts them.

## Stack layout and modularity

- `compose.yml` is the single entry point. It declares the shared `infra` bridge network and uses top-level `include:` to load files from `stacks/`.
- Each backing service lives in its own file under `stacks/compose.<stack>.yml` (matching Dependabot's `docker-compose` file pattern).
- Every stack file except `stacks/compose.langfuse.yml` (which depends on `postgres`, `redis`, and `seaweedfs`) must validate both via `compose.yml` and standalone (`docker compose -f stacks/compose.<stack>.yml --env-file .env.dev config -q`).
- Do not include the deprecated top-level `version:` key.

## Container best practices

- **Pinned image tags**: Always pin an explicit version tag (for example `redis:8.6.10-alpine`). Never use `:latest`. Prefer `-unprivileged`, `-alpine`, or slim official images when available.
- **Healthchecks**: Every long-running service must declare a `healthcheck` with realistic `interval`, `timeout`, `retries`, and `start_period`. Prefer native diagnostics (`pg_isready`, `redis-cli`, `rabbitmq-diagnostics`) or shell built-ins (`/dev/tcp`) over external binaries that slim images may omit.
- **Logging**: Every service must configure `json-file` log rotation using `${LOG_MAX_SIZE}` and `${LOG_MAX_FILE}` so local disks do not fill up.
- **Restart policy**: Use `${RESTART_POLICY:-unless-stopped}` so `.env.dev` and `.env.staging` default to `unless-stopped` while `.env.production` enforces `always`.
- **Network binding**: Publish host ports as `${BIND_HOST:-127.0.0.1}:${SERVICE_PORT}:<container_port>`. Binding to loopback by default prevents accidental exposure on shared or public networks; operators can explicitly override `BIND_HOST` when needed.
- **Named volumes**: Store stateful data in named Docker volumes scoped by `COMPOSE_PROJECT_NAME` so multiple projects or environments on the same host never collide.
- **Required secrets**: Use `${VAR:?Set VAR in your env file}` for mandatory passwords and keys so Compose fails fast instead of starting with empty credentials.
- **No secrets in command arguments where avoidable**: Avoid exposing passwords in process listings (`ps`) during healthchecks (for example, pass `REDISCLI_AUTH` via environment to `redis-cli`).

## Shared network contract

All services attach to the logical `infra` network, whose Docker name is `${INFRA_NETWORK_NAME}`.

External backend and frontend repositories running in containers connect by declaring:

```yaml
networks:
  infra:
    external: true
    name: ${INFRA_NETWORK_NAME}
```

Services reach each other by Compose service name (`postgres:5432`, `redis:6379`, `seaweedfs:8333`, `qdrant:6333`, `rabbitmq:5672`, `neo4j:7687`, `langfuse-web:3000`).

## Environment files

- Track `.env.example`, `.env.dev`, `.env.staging`, and `.env.production` with identical variable sets.
- `.env.dev` uses obvious local-only credentials (`dev-*`).
- `.env.staging` and `.env.production` must use explicit `CHANGE_ME_*` placeholders. Real credentials belong in untracked `.env.*.local` files or the runtime environment.
- Give each environment a distinct `COMPOSE_PROJECT_NAME` (`<slug>-dev`, `<slug>-staging`, `<slug>-prod`) and `INFRA_NETWORK_NAME` so environments remain isolated.

## Langfuse dependency rule

Langfuse v3 requires PostgreSQL, Redis (`--maxmemory-policy noeviction`), S3-compatible object storage (SeaweedFS), and ClickHouse.

- In this template, `stacks/compose.langfuse.yml` runs dedicated `clickhouse`, `langfuse-worker`, and `langfuse-web` containers while sharing `postgres` (with a separate `LANGFUSE_POSTGRES_DB` database), `redis`, and `seaweedfs` (with a dedicated `LANGFUSE_S3_BUCKET` bucket initialized by `seaweedfs-init`).
- When a user selects `langfuse` in Copier, `scripts/copier_setup.py` automatically includes `postgres`, `redis`, and `seaweedfs`.

<!-- template-only:start -->
## Template markers for Copier

Files that vary by selected stack use explicit block markers:

- YAML and `.env.*` files: `# stack:<name>:start` and `# stack:<name>:end`
- Markdown blocks: `<!-- stack:<name>:start -->` and `<!-- stack:<name>:end -->`
- Markdown table rows: inline `<!-- stack:<name> -->` inside the final cell (standalone comment lines break GFM tables)
- Template-only sections: `template-only:start` and `template-only:end`

Keep markers balanced and test changes with `tests/scripts/test-copier.sh`.
<!-- template-only:end -->
