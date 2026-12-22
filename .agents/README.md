# Contributor guide

This directory is the repository's coding and writing harness. It gives an agent enough context to change the infrastructure foundation without guessing which stack owns a service, port, network, or environment variable. [AGENTS.md](../AGENTS.md) is the mandatory entry point and routing table; the guides below are the detailed source of truth for their subjects.

## What this template currently contains

- `compose.yml` defines the shared bridge network (`${INFRA_NETWORK_NAME}`) and includes modular backing-service files from `stacks/`.
- `stacks/` contains pinned, standalone-valid Compose definitions for `postgres` (pgvector), `redis`, `seaweedfs` (S3-compatible), `qdrant`, `rabbitmq`, `neo4j`, and `langfuse` (v4 with ClickHouse, sharing Postgres, Redis, and SeaweedFS).
- `init/postgres/` holds first-boot PostgreSQL initialization scripts (enables `pgvector` and creates the dedicated Langfuse database when configured).
- `.env.example`, `.env.dev`, `.env.staging`, and `.env.production` define environment-specific Compose project names, network names, ports, restart policies, and credential placeholders.
- `scripts/verify.sh`, `tests/scripts/test-compose.sh`, `tests/scripts/test-install-skills.sh`, and `.github/workflows/ci.yml` define the actual quality gates.

Read [the architecture guide](../docs/architecture.md) for the service and network boundary. Confirm behavior in Compose files and test runs before describing it as a guarantee.

## Guide map

| Guide | Owns |
| --- | --- |
| [Evidence and scope](evidence-and-scope.md) | Source priority, fact versus assumption, change boundary, handoff evidence |
| [Docker Compose conventions](docker-compose-conventions.md) | Stack layout, image pinning, healthchecks, networking, volumes, environment files, Copier markers |
| [Testing](testing-guidelines.md) | Compose validation, live smoke checks, Copier matrix regression, installer checks |
| [GitNexus](gitnexus-guidelines.md) | Index lifecycle, impact queries, staged change review |
| [Git conventions](git-conventions.md) | Branches, staging, commits, preserving work |
| [Working checklist](workflow-checklist.md) | Task sequence and verification handoff |
| [Agent orchestration](agent-orchestration.md) | Triage levels, confirmed teams, model and effort for Claude Code, Codex, Antigravity and GitHub Copilot, pull request review loop |
| [Evidence-led writing](ai-writing-harness.md) | Claims, structure, citations, and review of authored text |
| [Diagrams](diagram-guidelines.md) | Visual design, orthogonal routing, Draw.io source, reading guide, screenshots, references |

Native role definitions for `scout`, `builder`, and `reviewer` live in `.claude/agents/` (Claude Code), `.codex/agents/` (Codex), `.agents/agents/` (Antigravity), and `.github/agents/` (GitHub Copilot). Copilot profiles inherit repository instructions through `include-custom-instructions: true`; Copilot also uses `AGENTS.md`, `.github/copilot-instructions.md`, and the shared skills in `.agents/skills/`.

## How to use the rules

1. Identify the affected stack, environment files, and dependent services before editing.
2. Read only the guides matched by `AGENTS.md`, then inspect the concrete Compose and script files.
3. Keep one owner for each rule. Update a guide when its rule changes; keep `AGENTS.md` and this index focused on routing.
4. Treat template guidance as a baseline for a new project. When a generated project customizes ports, adds services, or integrates backend/frontend containers, update its docs and checks to match.

Do not treat a green static config check as proof of live container startup. Report the evidence and its boundary.
