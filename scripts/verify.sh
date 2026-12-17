#!/usr/bin/env bash
# Default local quality gate for the infrastructure repository.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

bash tests/scripts/test-compose.sh
bash tests/scripts/test-install-skills.sh
