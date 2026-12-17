# Infra Template

A lightweight, modular Docker Compose foundation for shared backing services and container networking used by separate backend and frontend repositories. It focuses purely on fast, reliable runtime infrastructure (databases, cache, object storage, vector search, message broker, graph database, and LLM observability) and leaves server provisioning, reverse proxy/TLS, and deployment automation to separate ops tooling.

<!-- template-only:start -->
## Create a project

```bash
uvx copier copy --trust gh:vanlinhtruongdang/ai-engineering-infra-template my-infra
```

[Copier](https://copier.readthedocs.io/) asks for the project name, slug, description, author, GitHub owner, and lets you **tick which backing-service stacks to include** (`Space` to toggle, `Enter` to confirm). Unselected stack files, init scripts, and environment variables are removed cleanly by [`scripts/copier_setup.py`](scripts/copier_setup.py). Selecting `langfuse` automatically includes its required dependencies (`postgres`, `redis`, and `seaweedfs`).

Then follow the [repository setup guide](docs/repository-setup.md).

The rest of this page describes the repository and stays in the generated project.
<!-- template-only:end -->

## Start locally

Use Docker Engine with Compose v2. Review [`.env.dev`](.env.dev) before starting; all host ports default to `127.0.0.1`.

```bash
docker compose --env-file .env.dev up -d
docker compose --env-file .env.dev ps
```

Stop the stack (keeping named data volumes):

```bash
docker compose --env-file .env.dev down
```

Verify configuration and scripts:

```bash
scripts/verify.sh
```

Run a disposable live startup smoke check (uses an isolated project name and cleans up on exit):

```bash
tests/scripts/test-compose.sh --smoke
```

## Included stacks

| Stack | Compose file | Default host ports (`127.0.0.1`) | Internal address (`infra` network) |
| --- | --- | --- | --- |
<!-- stack:postgres:start -->
| PostgreSQL (`pgvector`) | [`stacks/compose.postgres.yml`](stacks/compose.postgres.yml) | `5432` | `postgres:5432` |
<!-- stack:postgres:end -->
<!-- stack:redis:start -->
| Redis | [`stacks/compose.redis.yml`](stacks/compose.redis.yml) | `6379` | `redis:6379` |
<!-- stack:redis:end -->
<!-- stack:seaweedfs:start -->
| SeaweedFS (S3 API / Filer / Master) | [`stacks/compose.seaweedfs.yml`](stacks/compose.seaweedfs.yml) | `8333`, `8888`, `9333` | `seaweedfs:8333` |
<!-- stack:seaweedfs:end -->
<!-- stack:qdrant:start -->
| Qdrant (HTTP / gRPC) | [`stacks/compose.qdrant.yml`](stacks/compose.qdrant.yml) | `6333`, `6334` | `qdrant:6333`, `qdrant:6334` |
<!-- stack:qdrant:end -->
<!-- stack:rabbitmq:start -->
| RabbitMQ (AMQP / Management UI) | [`stacks/compose.rabbitmq.yml`](stacks/compose.rabbitmq.yml) | `5672`, `15672` | `rabbitmq:5672` |
<!-- stack:rabbitmq:end -->
<!-- stack:neo4j:start -->
| Neo4j (HTTP / Bolt) | [`stacks/compose.neo4j.yml`](stacks/compose.neo4j.yml) | `7474`, `7687` | `neo4j:7687` |
<!-- stack:neo4j:end -->
<!-- stack:langfuse:start -->
| Langfuse + ClickHouse | [`stacks/compose.langfuse.yml`](stacks/compose.langfuse.yml) | `3000`, `8123`, `9000` | `langfuse-web:3000`, `clickhouse:8123` |
<!-- stack:langfuse:end -->

## Connect backend and frontend repositories

This repository is independent of your application repositories; clone it alongside your backend and frontend repos in any parent directory.

1. **Running backend/frontend natively on your host**: connect to `127.0.0.1` using the ports in `.env.dev`.
2. **Running backend/frontend in Docker containers**: attach those services to the external shared bridge network defined by `INFRA_NETWORK_NAME` (for example `infra-template-dev-net`):

```yaml
networks:
  infra:
    external: true
    name: ${INFRA_NETWORK_NAME}
```

See [docs/architecture.md](docs/architecture.md) for connection strings, network boundaries, and environment isolation.

## Environments (`dev`, `staging`, `production`)

[`.env.example`](.env.example), [`.env.dev`](.env.dev), [`.env.staging`](.env.staging), and [`.env.production`](.env.production) keep all supported variable names aligned:

- **Development (`.env.dev`)**: `RESTART_POLICY=unless-stopped`, `BIND_HOST=127.0.0.1`, local-only `dev-*` credentials.
- **Staging (`.env.staging`)**: `RESTART_POLICY=unless-stopped`, explicit `CHANGE_ME_STAGING_*` placeholders.
- **Production (`.env.production`)**: `RESTART_POLICY=always`, larger log rotation defaults, explicit `CHANGE_ME_PROD_*` placeholders.

Never commit real credentials. Override secrets using untracked `.env.dev.local`, `.env.staging.local`, or `.env.production.local` files (ignored by Git) or runtime environment variables:

```bash
docker compose --env-file .env.production --env-file .env.production.local up -d
```

## Tooling and coding agents

| Tool | Role in this repository | Required for |
| --- | --- | --- |
| Docker Engine + Compose v2 | Runs and validates Compose stacks | Local usage and CI |
| `uv` / `uvx` | Runs `pre-commit`, `commitizen`, and `copier` without a project virtualenv | Hooks, releases, and template copy |
| `jq` and Bun (`bunx`) | Installs optional agent skills via [`scripts/install-skills.sh`](scripts/install-skills.sh) | Optional skill installation |
| GitNexus CLI + Node.js | Local dependency/impact index (`infra_template`) | Agents following [AGENTS.md](AGENTS.md) |
| Draw.io (diagrams.net) | Edits `.drawio` architecture diagrams | Optional diagram updates |

Coding agents start with [AGENTS.md](AGENTS.md); Claude Code reads [CLAUDE.md](CLAUDE.md); GitHub Copilot reads [`.github/copilot-instructions.md`](.github/copilot-instructions.md) and `.github/hooks/`. Native `scout`, `builder`, and `reviewer` role definitions live in `.claude/agents/`, `.codex/agents/`, `.agents/agents/`, and `.github/agents/`. Optional skills are listed in [`skills-catalog.json`](skills-catalog.json) and installed with [`scripts/install-skills.sh`](scripts/install-skills.sh).

To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md). To publish a new project and protect its branches, follow [docs/repository-setup.md](docs/repository-setup.md).

## License

[MIT](LICENSE). Vendored diagram icons keep their own licenses; see [`assets/diagrams/THIRD_PARTY_NOTICES.md`](assets/diagrams/THIRD_PARTY_NOTICES.md).
