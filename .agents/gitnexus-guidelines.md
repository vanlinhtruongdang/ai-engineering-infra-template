# GitNexus guidelines

GitNexus is a navigation and impact aid for code and script changes. Its index describes a particular checkout and commit; it does not replace reading Compose files, environment templates, or running `scripts/verify.sh`. The repository alias is `infra_template`, and `.gitnexusrc` enables PDG analysis.

## Index lifecycle

1. Before relying on a graph result, run `node .gitnexus/run.cjs status`. Check the reported branch, indexed commit, current commit, and freshness.
2. If stale or absent, refresh with `scripts/gitnexus-refresh.sh`. That script is the only supported refresh entry point; it runs the configured index-only PDG analysis. Never run plain `gitnexus analyze` or generate replacement `AGENTS.md` or skills from GitNexus.
   If incremental refresh fails with an inconsistent index, run `scripts/gitnexus-refresh.sh --force` for a full rebuild, then verify status again.
3. A source or script edit after refresh makes graph findings stale for the next query, even when `HEAD` has not changed. Refresh before using the graph again.
4. Documentation-only and pure YAML edits do not require a graph query; inspect the Compose and environment files directly. Do not claim current graph coverage when the status says stale.

The local `.gitnexus/` directory is ignored by Git. On a fresh checkout, the status helper may not exist yet; run the refresh script to create local state, then check status. Never import an index built from another checkout or template as current project evidence.

## Before changing a symbol

1. Identify the script, function, or service name and search its references across `compose.yml`, `stacks/`, `init/`, `.env.*`, `scripts/`, and `tests/`.
2. For script or Python helper flows, query GitNexus when available, then inspect the cited files directly.
3. Run `gitnexus impact <symbol> --repo infra_template --direction upstream` before editing an existing indexed symbol.
4. If the index cannot resolve the symbol (for example YAML service definitions), use direct file search and Compose validation, and report the scope checked.

## Before and after a commit

- Review the staged diff and run `gitnexus detect_changes --repo infra_template --scope staged` before committing.
- After committing, run `scripts/gitnexus-refresh.sh`, then confirm current status with `node .gitnexus/run.cjs status`.
- If GitNexus is unavailable, record the command and failure, rely on direct inspection and `scripts/verify.sh`, and report reduced graph confidence.

```bash
node .gitnexus/run.cjs status
scripts/gitnexus-refresh.sh
gitnexus impact <symbol> --repo infra_template --direction upstream
gitnexus detect_changes --repo infra_template --scope staged
```
