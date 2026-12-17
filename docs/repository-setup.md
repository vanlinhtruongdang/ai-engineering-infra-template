# Set up a repository created from this template

GitHub does not copy rulesets or security settings to a new repository. The workflow files only run checks; the settings below make those checks mandatory.

## First commit

Run this in the generated project, then push both branches to a new GitHub repository:

```bash
git init -b main
uvx pre-commit install
git add -A
git commit -m "chore: create project from template"
git branch dev
```

## Branch ruleset

Add a branch ruleset under **Settings > Rules > Rulesets**. Set it to **Active** and target `main` and `dev`.

| Rule | Value |
| --- | --- |
| Restrict deletions | On |
| Block force pushes | On |
| Require a pull request before merging | On |
| Require status checks to pass | `quality` and `stack`, from GitHub Actions |
| Require branches to be up to date before merging | On |

The required check names are the job names in [`ci.yml`](../.github/workflows/ci.yml). Renaming a job, or adding a matrix to it, changes the name that GitHub reports, and pull requests then wait for a check that never arrives. Update the ruleset in the same change.

Leave the job in [`security.yml`](../.github/workflows/security.yml) out of the ruleset. It scans Compose files for misconfigurations every week and on Compose changes.

Allow merge commits under **Settings > General > Pull Requests**. The `dev` to `main` promotion relies on them to keep both branches on the same history.

## Security settings

Under **Settings > Advanced Security**, enable:

- private vulnerability reporting, which [SECURITY.md](../SECURITY.md) tells reporters to use;
- secret scanning and push protection, where your plan includes them. The gitleaks checks in the hooks and CI still run without them.

Dependabot reads [`dependabot.yml`](../.github/dependabot.yml) from the default branch, so changes to it take effect only after promotion to `main`.

## License

The [`LICENSE`](../LICENSE) keeps the MIT notice of the template, which must stay with the template code. Choose the license for your own code as needed.

## Take over template updates

Commit your work, then run this in the project:

```bash
uvx copier update --trust
```

Copier applies the changes between the template release in `.copier-answers.yml` and the latest one, and keeps your own changes. Review the result on a branch, run `scripts/verify.sh`, and open a pull request into `dev`.
