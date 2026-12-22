# Testing guidelines

## Verification layers

Keep verification fast, deterministic, and proportional to the change.

| Check | Command | What it proves |
| --- | --- | --- |
| Default quality gate | `scripts/verify.sh` | All `.env.*` files render valid Compose configs, standalone stack files validate, no `:latest` tags or dev credentials leak into staging/prod, shell scripts pass syntax checks, skill installer regression passes |
| Live container smoke test | `tests/scripts/test-compose.sh --smoke` | PostgreSQL, Redis and Langfuse (when selected) boot on an isolated Compose project and reach Docker `healthy` state, then clean up with `down -v` |
| File hooks and workflow lint | `uvx pre-commit run --all-files` | YAML syntax, trailing newlines, secret scanning (`gitleaks`), `shellcheck`, `actionlint`, and `zizmor` pass |
| Template generation matrix | `tests/scripts/test-copier.sh` *(template repo only)* | Copier copies projects across multiple stack combinations (default, Langfuse auto-dependencies, standalone without Postgres, all stacks, `--skip` file survival) and each generated project passes `scripts/verify.sh` |

## Rules

1. Never run `docker compose down -v` against a developer's real `COMPOSE_PROJECT_NAME`. Live smoke tests must always use a unique disposable `COMPOSE_PROJECT_NAME` and `INFRA_NETWORK_NAME` with an `EXIT` trap.
2. When adding or modifying a stack in `stacks/`, verify:
   - `docker compose --env-file "$f" config -q` passes for `.env.example`, `.env.dev`, `.env.staging`, and `.env.production`.
   - Every variable added to a stack file is present in all four `.env.*` files.
   - Shell scripts in `init/` and `scripts/` pass `bash -n` and `shellcheck`.
3. Do not claim live container runtime behavior from `docker compose config` alone; state clearly whether `--smoke` ran and which services were started.
