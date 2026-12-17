# Repository instructions for coding agents

These instructions apply to every file in this repository. `AGENTS.md` is the entry point; `.agents/` holds the detailed rules. Read the relevant guides before making a decision, including for documentation-only changes.

## Start every task

1. Read [`.agents/README.md`](.agents/README.md) and [`.agents/gitnexus-guidelines.md`](.agents/gitnexus-guidelines.md) completely.
2. Run `git status --short`. Record existing staged, unstaged, and untracked work; preserve anything outside the active task.
3. Read the task-specific guides below. Inspect the current Compose files, environment templates, init scripts, tests, and workflows that support the task before editing.
4. State the change boundary and the smallest useful verification. If evidence conflicts, follow [`.agents/evidence-and-scope.md`](.agents/evidence-and-scope.md).
5. State the workflow and level from [agent orchestration](.agents/agent-orchestration.md). At L2–L3, propose the team and wait for the user's confirmation before starting any subagent or cross-provider task. Every pull request, at any level, except the promotion from `dev` to `main`, goes through the [pull request review loop](.agents/agent-orchestration.md#pull-request-review-loop), whose reviewers need no separate confirmation.

A subagent working from an orchestration brief skips steps 1 and 3. It reads only the guides and files the brief names, and it still follows the working rules below.

| Task | Read |
| --- | --- |
| Any repository work | [Contributor guide](.agents/README.md), [GitNexus rules](.agents/gitnexus-guidelines.md), [evidence and scope](.agents/evidence-and-scope.md), [working checklist](.agents/workflow-checklist.md) |
| Triage, multi-agent plans, model and effort choice, delegation across Claude Code, Codex, Antigravity and GitHub Copilot | [Agent orchestration](.agents/agent-orchestration.md) |
| Docker Compose stacks, environment files, init scripts, networking, volumes | [Docker Compose conventions](.agents/docker-compose-conventions.md) |
| Validation scripts, smoke checks, Copier regression tests | [Testing guidelines](.agents/testing-guidelines.md) |
| Documentation, reviews, natural-language deliverables | [Evidence-led writing](.agents/ai-writing-harness.md) |
| Diagrams and Draw.io assets | [Diagram guidelines](.agents/diagram-guidelines.md) |
| Branches, staging, commits, or other Git operations | [Git conventions](.agents/git-conventions.md) |

## Working rules

- Keep this repository focused on shared backing services and container networking for application repos (backend and frontend). Do not add server provisioning, reverse proxy/TLS, deployment automation, or application source code unless explicitly requested.
- Pin explicit image tags in `stacks/*.yml`; never use `:latest`. Keep every service healthy with an explicit `healthcheck`, JSON log rotation, and named volumes.
- Keep `dev`, `staging`, and `production` environment templates synchronized with the Compose files. Tracked `.env.staging` and `.env.production` files must contain explicit placeholders, never real credentials or dev defaults.
- Check all dependent stacks and scripts before editing a service name, port variable, network name, or volume name. Refresh GitNexus with `scripts/gitnexus-refresh.sh` when its index is stale, then inspect upstream impact. Never invoke plain `gitnexus analyze`.
- Match verification to the change. `scripts/verify.sh` is the default quality gate; run `tests/scripts/test-compose.sh --smoke` when validating live container startup, and `tests/scripts/test-copier.sh` when changing template files or stack selection. Report what was actually run and any remaining limitation.
- Before a commit, run `gitnexus detect_changes --repo infra_template --scope staged`; after a commit, refresh the index. Stage only task files and use the Git conventions guide for commit boundaries. Commit messages and pull requests carry no AI agent attribution (trailers, footers, tool or model names).
- Never expose credentials or copy them into source, logs, fixtures, or documentation. Never delete persistent Docker volumes (`docker compose down -v`) on non-disposable environments without explicit authorization. Do not discard, format, stage, or rewrite unrelated work.
- Ask for explicit authorization before pushing, opening an external pull request, releasing, or modifying an external system. The only standing exception is the [pull request review loop](.agents/agent-orchestration.md#pull-request-review-loop): on a pull request the user asked to open or review, push review fixes, post the round comments, and merge it into `dev` once the loop is complete and the required checks pass, without asking again. Local reading, editing, verification, and review do not require separate approval.

If GitNexus or another required tool is unavailable, use direct source and script evidence where sufficient, say which check could not run, and do not claim a graph result you did not obtain.
