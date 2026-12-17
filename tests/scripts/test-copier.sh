#!/usr/bin/env bash
# Generates projects from the current commit across multiple stack selections
# and verifies every generated project passes its own quality checks.
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf -- "$TEST_DIR"' EXIT
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

git clone --quiet "$ROOT_DIR" "$TEST_DIR/template"

run_copy() {
  local dest="$1"
  shift
  uvx copier@9.19.1 copy --trust --defaults --quiet --vcs-ref HEAD \
    --data project_name="Demo Infra" \
    --data description='Backing stack for "demo" services.' \
    --data github_owner=octocat \
    "$@" \
    "$TEST_DIR/template" "$dest"
}

assert_clean_project() {
  local dir="$1"
  (
    cd "$dir"
    if grep -rniE 'infra.template|template-only|stack:[a-z]+(:(start|end)|[[:space:]]*-->)|vanlinhtruongdang' . \
      --exclude=LICENSE --exclude=.copier-answers.yml; then
      echo "Generated project still contains template markers or names." >&2
      exit 1
    fi
    [[ ! -s CHANGELOG.md ]]
    [[ ! -e copier.yml ]]
    [[ ! -e scripts/copier_setup.py ]]
    [[ ! -e tests/scripts/test-copier.sh ]]
    scripts/verify.sh
  )
}

# 1. Default selection (postgres + redis).
run_copy "$TEST_DIR/default"
[[ -f "$TEST_DIR/default/stacks/compose.postgres.yml" ]]
[[ -f "$TEST_DIR/default/stacks/compose.redis.yml" ]]
[[ ! -e "$TEST_DIR/default/stacks/compose.seaweedfs.yml" ]]
[[ ! -e "$TEST_DIR/default/stacks/compose.qdrant.yml" ]]
[[ ! -e "$TEST_DIR/default/stacks/compose.rabbitmq.yml" ]]
[[ ! -e "$TEST_DIR/default/stacks/compose.neo4j.yml" ]]
[[ ! -e "$TEST_DIR/default/stacks/compose.langfuse.yml" ]]
if grep -q 'LANGFUSE_' "$TEST_DIR/default/.env.dev"; then
  echo "Unexpected LANGFUSE_ variable in default project." >&2
  exit 1
fi
if grep -q 'QDRANT_' "$TEST_DIR/default/.env.dev"; then
  echo "Unexpected QDRANT_ variable in default project." >&2
  exit 1
fi
assert_clean_project "$TEST_DIR/default"

# 2. Langfuse auto-includes postgres, redis, and seaweedfs.
run_copy "$TEST_DIR/langfuse" --data 'stacks=[langfuse]'
for s in postgres redis seaweedfs langfuse; do
  [[ -f "$TEST_DIR/langfuse/stacks/compose.${s}.yml" ]]
done
[[ ! -e "$TEST_DIR/langfuse/stacks/compose.qdrant.yml" ]]
[[ ! -e "$TEST_DIR/langfuse/stacks/compose.neo4j.yml" ]]
grep -q 'SEAWEEDFS_INIT_BUCKETS=app-data,langfuse' "$TEST_DIR/langfuse/.env.dev"
assert_clean_project "$TEST_DIR/langfuse"

# 3. Standalone stack without postgres removes init/ cleanly.
run_copy "$TEST_DIR/qdrant-only" --data 'stacks=[qdrant,seaweedfs]'
[[ -f "$TEST_DIR/qdrant-only/stacks/compose.qdrant.yml" ]]
[[ -f "$TEST_DIR/qdrant-only/stacks/compose.seaweedfs.yml" ]]
[[ ! -e "$TEST_DIR/qdrant-only/init" ]]
grep -q '^SEAWEEDFS_INIT_BUCKETS=app-data$' "$TEST_DIR/qdrant-only/.env.dev"
assert_clean_project "$TEST_DIR/qdrant-only"

# 4. All 7 stacks + commitizen bump + pre-commit hook check.
run_copy "$TEST_DIR/all-stacks" \
  --data 'stacks=[postgres,redis,seaweedfs,qdrant,rabbitmq,neo4j,langfuse]'
assert_clean_project "$TEST_DIR/all-stacks"
(
  cd "$TEST_DIR/all-stacks"
  [[ "$(head -n 3 README.md)" == $'# Demo Infra\n\nBacking stack for "demo" services.' ]]
  git init --quiet --initial-branch=main
  git add --all
  git commit --quiet --message "feat: create project from template"
  uvx --from commitizen cz bump --yes --changelog
  grep -q '^## v0.1.0 ' CHANGELOG.md
)

# 5. A file that the user keeps must survive.
mkdir "$TEST_DIR/existing"
echo "mine" > "$TEST_DIR/existing/CHANGELOG.md"
run_copy "$TEST_DIR/existing" --skip CHANGELOG.md
[[ "$(< "$TEST_DIR/existing/CHANGELOG.md")" == "mine" ]]

printf 'All Copier regression checks passed.\n'
