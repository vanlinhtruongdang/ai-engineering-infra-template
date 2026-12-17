## v0.1.1 (2026-12-17)

### Fix

- **copier**: reject symlinked paths during cleanup and read live postgres env in smoke checks
- **infra**: preserve user files in copier, fix postgres init SQL, and pin rabbitmq hostname
- **docs**: use inline stack markers so README stacks table renders in GFM

## v0.1.0 (2026-12-17)

### Feat

- Initial modular Docker Compose infrastructure template with interactive Copier stack selection (`postgres`, `redis`, `seaweedfs`, `qdrant`, `rabbitmq`, `neo4j`, `langfuse`), `dev`/`staging`/`production` environments, CI verification, and multi-provider coding-agent harness.
