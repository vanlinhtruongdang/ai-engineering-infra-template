# Architecture

## Boundary and responsibility

This repository owns the **shared backing services and container network** required by backend and frontend applications. It intentionally does not own:

- application source code (backend APIs, workers, frontend apps);
- host/VM provisioning, OS hardening, or firewall automation;
- reverse proxy / TLS termination (Nginx, Caddy, Traefik) or deployment pipelines.

Backend, frontend, and infrastructure repositories live as independent sibling repositories and interact through the shared Docker bridge network (`${INFRA_NETWORK_NAME}`) or loopback host ports (`${BIND_HOST}`).

## Composition model

`compose.yml` is the single root entry point:

1. It defines the logical `infra` bridge network mapped to `${INFRA_NETWORK_NAME}`.
2. It includes modular stack files from `stacks/compose.<stack>.yml`.
3. Every service applies pinned image tags, `json-file` log rotation, explicit `healthcheck` probes, `${RESTART_POLICY}`, and named volumes scoped by `COMPOSE_PROJECT_NAME`.

## Environment isolation

Each environment file sets a distinct `COMPOSE_PROJECT_NAME` and `INFRA_NETWORK_NAME`:

| Environment | Env file | Compose project | Network | Restart policy |
| --- | --- | --- | --- | --- |
| Development | `.env.dev` | `infra-template-dev` | `infra-template-dev-net` | `unless-stopped` |
| Staging | `.env.staging` | `infra-template-staging` | `infra-template-staging-net` | `unless-stopped` |
| Production | `.env.production` | `infra-template-prod` | `infra-template-prod-net` | `always` |

All host ports bind to `${BIND_HOST}` (`127.0.0.1` by default) to prevent unintended network exposure.

## Service connection reference

Internal URLs for containerized backend/frontend services attached to `${INFRA_NETWORK_NAME}`:

<!-- stack:postgres:start -->
- **PostgreSQL (`pgvector`)**: `postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}`
  - First boot runs [`init/postgres/01-init.sh`](../init/postgres/01-init.sh) to enable the `vector` extension (and create `${LANGFUSE_POSTGRES_DB}` when Langfuse is active).
<!-- stack:postgres:end -->
<!-- stack:redis:start -->
- **Redis**: `redis://:${REDIS_PASSWORD}@redis:6379/0`
  - Runs with AOF persistence (`--appendonly yes`) and `--maxmemory-policy ${REDIS_MAXMEMORY_POLICY}` (`noeviction` by default, safe for queues and Langfuse).
<!-- stack:redis:end -->
<!-- stack:seaweedfs:start -->
- **SeaweedFS (S3 API)**: `http://seaweedfs:8333` (path-style S3 access with `${SEAWEEDFS_S3_ACCESS_KEY}` / `${SEAWEEDFS_S3_SECRET_KEY}`)
  - `seaweedfs-init` runs once after `seaweedfs` becomes healthy to create every bucket listed in `SEAWEEDFS_INIT_BUCKETS`.
<!-- stack:seaweedfs:end -->
<!-- stack:qdrant:start -->
- **Qdrant**: HTTP `http://qdrant:6333`, gRPC `qdrant:6334` (runs the `-unprivileged` image; set `QDRANT_API_KEY` for staging/production).
<!-- stack:qdrant:end -->
<!-- stack:rabbitmq:start -->
- **RabbitMQ**: AMQP `amqp://${RABBITMQ_USER}:${RABBITMQ_PASSWORD}@rabbitmq:5672${RABBITMQ_VHOST}`, Management UI `http://127.0.0.1:${RABBITMQ_MANAGEMENT_PORT}`.
<!-- stack:rabbitmq:end -->
<!-- stack:neo4j:start -->
- **Neo4j**: Bolt `bolt://neo4j:7687`, HTTP Browser `http://127.0.0.1:${NEO4J_HTTP_PORT}`.
<!-- stack:neo4j:end -->
<!-- stack:langfuse:start -->
- **Langfuse v4**: UI & ingestion `http://langfuse-web:3000` (host `http://127.0.0.1:${LANGFUSE_PORT}`).
  - Runs dedicated `clickhouse`, `langfuse-worker`, and `langfuse-web` containers while sharing `postgres` (separate `${LANGFUSE_POSTGRES_DB}` database), `redis`, and `seaweedfs` (dedicated `${LANGFUSE_S3_BUCKET}` bucket).
  - Runs in the v4 default `events_only` write mode without the optional AI Gateway. It accepts traces through OpenTelemetry, so use a current Langfuse SDK: Python SDK v2 and JS/TS SDK v3 or older are rejected.
  - Before moving an existing Langfuse v3 database to this version, follow the [v3 to v4 upgrade guide](https://langfuse.com/self-hosting/upgrade/upgrade-guides/upgrade-v3-to-v4).
<!-- stack:langfuse:end -->
