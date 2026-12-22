## v0.1.2 (2026-12-22)

### Fix

- **langfuse**: start on current ClickHouse and pass healthchecks (Langfuse 4.101.0). An installation that already failed at ClickHouse migration 0048 needs `migrate ... force 47` first, as described in [langfuse/langfuse#21942](https://github.com/langfuse/langfuse/pull/21942).
- **docs**: describe the Langfuse v4 stack, which rejects Python SDK v2 and JS/TS SDK v3 or older

## v0.1.1 (2026-12-17)

### Fix

- **copier**: reject symlinked paths during cleanup and read live postgres env in smoke checks
- **infra**: preserve user files in copier, fix postgres init SQL, and pin rabbitmq hostname
- **docs**: use inline stack markers so README stacks table renders in GFM

## v0.1.0 (2026-12-17)

### Feat

- Initial modular Docker Compose infrastructure template with interactive Copier stack selection (`postgres`, `redis`, `seaweedfs`, `qdrant`, `rabbitmq`, `neo4j`, `langfuse`), `dev`/`staging`/`production` environments, CI verification, and multi-provider coding-agent harness.
