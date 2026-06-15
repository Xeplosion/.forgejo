# .forgejo — `main` branch
 
This branch is the **operational core** of the `.forgejo` repository. It contains
the sync system, shared workflow templates, issue forms, and scripts distributed
to all XeplosionGames template repos.
 
> **Note:** `main` is not the default branch. For conventions, documentation, and
> infrastructure references, see the [`docs` branch](../../tree/docs).
 
---
 
## Table of Contents
 
- [What lives here](#what-lives-here)
- [Repository Structure](#repository-structure)
  - [Template branches](#template-branches)
- [Sync System](#sync-system)
  - [How it works](#how-it-works)
  - [What is and isn't synced](#what-is-and-isnt-synced)
  - [sync-config.yml](#sync-configyml)
  - [Adding a new template repo](#adding-a-new-template-repo)
- [Branch Strategy](#branch-strategy)
- [Commit Convention](#commit-convention)
- [CI/CD Workflows](#cicd-workflows)
  - [Workflow Overview](#workflow-overview)
  - [CI Behaviour](#ci-behaviour)
  - [Deploy Flow](#deploy-flow)
  - [Rollback](#rollback)
  - [Scheduled Healthchecks](#scheduled-healthchecks)
  - [Release Notes](#release-notes)
- [Scripts](#scripts)
- [xegames.config.yml](#xegamesconfigyml)
- [Secrets and Variables](#secrets-and-variables)
- [Security Model](#security-model)
- [Files](#files)
---
 
## What lives here
 
Forgejo Actions workflows must exist on `main` to be picked up by the runner —
even when triggered by pushes to other branches. All other documentation and
conventions live on the `docs` branch to keep this branch focused.
 
---
 
## Repository Structure
 
```txt
.forgejo/
├── .forgejo/
│   ├── workflows/                     Workflows that run on this repo itself
│   │   ├── sync-shared.yml            Syncs shared files to template branches on push to main
│   │   ├── sync-shared-manual.yml     Manually trigger shared file sync to one or all template branches
│   │   ├── sync-templates.yml         Auto-syncs template branch to template repo on push
│   │   ├── sync-templates-manual.yml  Manually sync one or all template branches to their template repos
│   │   └── sync-full.yml              Triggers full sync of shared files and all template repos
│   └── CODEOWNERS                     Auto-requests xeplosion review on all PRs
├── ISSUE_TEMPLATE/                    Issue form templates (synced to all template branches)
├── scripts/                           Script stubs — some synced, some branch-specific (see below)
├── workflows/                         Workflow templates — some synced, some branch-specific (see below)
├── labels.yml                         Org-wide label definitions
├── sync-config.yml                    Defines which files are synced to which template branches
├── xegames.config.yml                 Reference config only — NOT synced (branch-specific defaults)
└── pull_request_template.md           Default PR description template (synced to all template branches)
```
 
### Template branches
 
Each template branch is directly pushed to its corresponding template repo's `main`
branch via the sync workflows. Force push is used where permitted; otherwise a PR
is opened automatically.
 
| Branch | Syncs to |
| --- | --- |
| `template-issues` | `XeplosionGames/template-issues` |
| `template-script` | `XeplosionGames/template-script` |
| `template-dotnet` | `XeplosionGames/template-dotnet` |
| `template-node` | `XeplosionGames/template-node` |
| `template-python` | `XeplosionGames/template-python` |
| `template-php` | `XeplosionGames/template-php` |
 
---
 
## Sync System
 
### How it works
 
```txt
Push to main (shared file changed)
        ↓
sync-shared.yml reads sync-config.yml
        ↓
Copies changed files to relevant template branches
        ↓
sync-templates.yml pushes template branch → template repo main
        ↓
(if force push blocked) PR opened automatically via Forgejo API
```
 
### What is and isn't synced
 
**Synced** — identical across all relevant template branches. Edit only on
`main`. Changes propagate automatically via `sync-shared.yml`.
 
| File | Synced to |
| --- | --- |
| `ISSUE_TEMPLATE/` | all template branches |
| `pull_request_template.md` | all template branches |
| `scripts/service-start.sh` | script, node, python, php |
| `scripts/service-stop.sh` | script, node, python, php |
| `scripts/healthcheck.sh` | script, node, python, php |
| `workflows/deploy-production.yml` | script, node, python, php |
| `workflows/deploy-test.yml` | script, node, python, php |
| `workflows/rollback.yml` | script, node, python, php |
| `workflows/healthcheck.yml` | script, node, python, php |
| `workflows/release.yml` | all template branches except issues |
 
**Branch-specific** — differ per stack. Edit directly on the template branch.
Never add these to `sync-config.yml`.
 
| File | Reason |
| --- | --- |
| `xegames.config.yml` | Different default values per stack |
| `scripts/validate.sh` | Stack-specific implementation |
| `scripts/build.sh` | Stack-specific build commands |
| `workflows/ci-*.yml` | Stack-specific CI workflows |
| `.editorconfig` | Stack-specific formatting rules |
| `.gitignore` | Stack-specific ignore patterns |
| `README.md` | Stack-specific documentation |
| Stack-specific files | `.prettierrc`, `tsconfig.json`, `pyproject.toml`, `composer.json`, etc. |
 
> `xegames.config.yml` in the root of `main` is a canonical reference only —
> it documents all available fields. Each template branch has its own copy with
> stack-appropriate defaults. Do not add it to `sync-config.yml`.
>
> `scripts/validate.sh` and `scripts/build.sh` at the root are generic stubs.
> Do not edit them expecting changes to propagate — edit the version on the
> relevant template branch directly.
 
### sync-config.yml
 
`sync-config.yml` at the repo root defines which files belong in which template
branches. When a file on `main` changes, `sync-shared.yml` reads this mapping
to determine which template branches need updating. To add a new shared file,
add an entry to `sync-config.yml` — no workflow changes needed.
 
### Adding a new template repo
 
To add a new template repo:
 
1. Create the template branch in this repo
2. Add the branch mapping to the table above
3. Add the file mappings to `sync-config.yml`
4. Create the repo under `XeplosionGames` in Forgejo (empty, no initial commit)
5. Generate a deploy key for the new repo (see [Security Model](#security-model))
6. Add the deploy key public key to the new repo as a **write** deploy key
7. Add the deploy key private key as `SYNC_DEPLOY_KEY` in this repo's secrets,
   scoped to the new template branch
8. The sync workflow will push to it automatically on next run
Then configure the template repo settings as follows:
 
#### Repository
 
- Check **Make repository a template**
- Append `— do not push directly.` to the description
#### Units → Overview
 
- Deselect **Projects**, **Releases**, **Packages**
#### Units → Issues
 
- Uncheck **Enable repository issue tracker**
#### Units → Wiki
 
- Uncheck **Enable repository wiki**
#### Branches
 
Add a branch protection rule on `*`:
 
- Enable push: **Whitelist restricted push**
- Whitelisted users: `xeplosion`
- Leave **Enforce this rule for repository admins** unchecked
Add a branch protection rule on `main`:
 
- Disable direct push entirely
- Required approvals: 1, restricted to `xeplosion`
#### CODEOWNERS
 
Add `.forgejo/CODEOWNERS` to the template branch:
 
```
.*  @xeplosion
```
 
---
 
## Branch Strategy
 
All XeplosionGames repos follow one of two branch structures depending on complexity.
 
**Simple repos** — infrastructure, config, single-service:
 
```txt
main      ← development, PRs merge here, deploys to production on push
```
 
**Full repos** — games, APIs, web apps with test environments:
 
```txt
dev       ← active development, deploys to test server on push
main      ← stable/reviewed, deploys to production on push
```
 
Tags (`v1.2.0`) trigger the release workflow on any repo.
 
Feature branches follow `feature/description`, hotfixes follow `hotfix/description`.
Hotfixes branch from `main` and PR back to both `main` and `dev`.
 
---
 
## Commit Convention
 
All commits use [Conventional Commits](https://www.conventionalcommits.org/) format:
 
```txt
<type>: <description>.
```
 
The trailing period is required. Types:
 
| Type | Use for |
| --- | --- |
| `feat:` | New functionality |
| `fix:` | Bug fixes |
| `chore:` | Dependencies, tooling, refactors, tech debt |
| `docs:` | Documentation only |
| `ci:` | CI/CD workflow changes |
| `perf:` | Performance improvements |
| `test:` | Adding or updating tests |
| `style:` | Formatting, whitespace — no logic change |
 
Breaking changes use `feat!:` or `fix!:` or include `BREAKING CHANGE:` in the body.
These get a dedicated `💥 Breaking Changes` section in release notes.
 
---
 
## CI/CD Workflows
 
All workflows live in `workflows/` and are distributed to template repos via the
sync system. Each repo includes only the workflows relevant to its stack.
 
### Workflow Overview
 
| Workflow | Trigger | Purpose |
| --- | --- | --- |
| `ci-script.yml` | Every push / PR | Runs `scripts/validate.sh` |
| `ci-dotnet.yml` | Every push / PR | Format check + build + MSTest |
| `ci-node.yml` | Every push / PR | Prettier + build + npm test |
| `ci-python.yml` | Every push / PR | Ruff format + lint + pytest |
| `ci-php.yml` | Every push / PR | php-cs-fixer + Prettier + PHPUnit |
| `deploy-production.yml` | Push to `main` | Deploy to production server |
| `deploy-test.yml` | Push to `dev` | Deploy to test server (if enabled) |
| `rollback.yml` | Manual / auto | Roll back to a previous commit |
| `healthcheck.yml` | Scheduled (cron) | Periodic service health verification |
| `release.yml` | Tag push `v*` | Generate release notes + attach artifacts |
 
### CI Behaviour
 
CI workflows respect the `ci` section of `xegames.config.yml`. Setting
`format_check: false` or `tests: false` skips those steps without failing the job.
The build step always runs regardless — it verifies the project compiles.
 
### Deploy Flow
 
```txt
Push to dev
  → deploy-test.yml
    → pre-deploy healthcheck (abort if already broken)
    → SSH into server as service user (deploy key auth)
    → server-side deploy.sh executes (root-owned, not in repo)
    → post-deploy healthcheck
    → if fail + auto_on_failure_test: true → rollback.yml
    → notify Zulip
 
Push to main
  → deploy-production.yml
    → same flow, targets production server
    → if fail + auto_on_failure: true → rollback.yml
```
 
### Rollback
 
`rollback.yml` can be triggered manually from the Forgejo Actions UI or
automatically by a failed post-deploy healthcheck. When triggered manually
you can specify the environment (`production` or `test`) and how many commits
to roll back (default: 1).
 
### Scheduled Healthchecks
 
`healthcheck.yml` runs on a cron schedule and SSHes into the server to run
`scripts/healthcheck.sh`. The schedule is set directly in the workflow file —
see the `healthcheck.interval` field in `xegames.config.yml` for the intended
value to mirror into the cron expression.
 
### Release Notes
 
`release.yml` triggers on any tag matching `v*`. It walks commits since the
last tag, groups them by conventional commit type, and creates a Forgejo release.
If `scripts/build.sh` is implemented (not the stub), build artifacts from `dist/`
are attached to the release automatically.
 
---
 
## Scripts
 
Scripts in `scripts/` fall into two categories — see the sync table above for
which are shared and which are branch-specific.
 
| Script | Synced | Called by | Purpose |
| --- | --- | --- | --- |
| `service-start.sh` | ✅ | `deploy-production.yml`, `deploy-test.yml`, `rollback.yml` | Start or restart the service |
| `service-stop.sh` | ✅ | Manual / future workflows | Graceful shutdown before maintenance |
| `healthcheck.sh` | ✅ | All deploy workflows, `healthcheck.yml` | Confirm service is healthy |
| `validate.sh` | ❌ | Stack CI workflows | Stack-specific validation — edit on template branch |
| `build.sh` | ❌ | `release.yml` | Stack-specific build — edit on template branch |
 
Scripts communicate with workflows via environment variables:
 
| Variable | Set by | Used by |
| --- | --- | --- |
| `ENDPOINT` | Deploy workflow (from config) | `healthcheck.sh` |
| `GRACE_PERIOD` | Deploy workflow (from config) | `healthcheck.sh` |
| `RETRIES` | Deploy workflow (from config) | `healthcheck.sh` |
 
> **Important:** The deploy scripts that actually execute on servers (`deploy.sh`,
> `rollback.sh`) are **not** in this repo. They are root-owned files on each server,
> maintained manually by `xeplosion`. The scripts here are CI-side helpers only.
> See the `docs` branch `INFRASTRUCTURE-*.md` files for the server-side script pattern.
 
---
 
## xegames.config.yml
 
The `xegames.config.yml` in the root of `main` is a **canonical reference only**.
It documents all available fields and their purpose. It is not synced to template
branches and should not be added to `sync-config.yml`.
 
Each template branch has its own `xegames.config.yml` with stack-appropriate
defaults. Edit those directly on the template branch.
 
---
 
## Secrets and Variables
 
### Org-level variables (non-sensitive, shared across all repos)
 
| Variable | Description |
| --- | --- |
| `SSH_PORT` | SSH port on target servers |
| `VPS_HOST` | VPS server address |
| `HUB_HOST` | Hub server address (via WireGuard) |
 
### Org-level secrets (sensitive, shared across all repos)
 
| Secret | Description |
| --- | --- |
| `ZULIP_BOT_EMAIL` | Zulip bot email for notifications |
| `ZULIP_BOT_KEY` | Zulip bot API key |
 
### Repo-level secrets (set per repo — never at org level)
 
| Secret | Description |
| --- | --- |
| `SSH_PRIVATE_KEY` | Private key matching the deploy key registered on this repo's target service user |
| `SSH_USER` | The service user on the target server (e.g. `svc-nginx`, `svc-mc-survival`) |
| `RELEASE_TOKEN` | Forgejo application token scoped to this repo, with release write permissions |
| `DEPLOY_TARGET` | `vps` or `hub` — routes the job to the correct runner |
 
### This repo only
 
| Secret | Description |
| --- | --- |
| `SYNC_TOKEN` | Forgejo application token for pushing template branches to template repos |
 
---
 
## Security Model
 
See [`docs` branch — INFRASTRUCTURE-VPS.md and INFRASTRUCTURE-HUB.md](../../tree/docs)
for the full security model. Key principles summarised here:
 
- Each service repo has its own dedicated Linux user on the target server
- Each service user has its own SSH keypair — private key stored as a repo-level secret
- The public key is registered as a **deploy key** on the service repo in Forgejo,
  scoped read-only (the deploy key is for the runner to authenticate to git, not to the server)
- The private key used for server SSH is stored in the repo secret `SSH_PRIVATE_KEY`
  and authorised only for the matching service user on the target server
- Server-side `authorized_keys` entries use `command=` restrictions — each key
  can only execute a single pre-defined deploy script
- Deploy scripts on servers are **root-owned** and not included in any repo —
  they cannot be changed by a workflow or a push
- `SSH_PRIVATE_KEY` and `SSH_USER` are **never** set at org level
---
 
## Files
 
| File | Synced | Purpose |
| --- | --- | --- |
| `labels.yml` | — | Label definitions |
| `pull_request_template.md` | ✅ | Default PR description template |
| `xegames.config.yml` | ❌ | Reference config only — branch-specific defaults per stack |
| `sync-config.yml` | — | Shared file distribution mapping for sync system |
| `ISSUE_TEMPLATE/bug_report.yml` | ✅ | Bug report form |
| `ISSUE_TEMPLATE/feature_request.yml` | ✅ | Feature request form |
| `ISSUE_TEMPLATE/question.yml` | ✅ | Question / discussion form |
| `ISSUE_TEMPLATE/docs_update.yml` | ✅ | Docs update form |
| `ISSUE_TEMPLATE/chore.yml` | ✅ | Chore / maintenance form |
| `ISSUE_TEMPLATE/investigation.yml` | ✅ | Investigation / spike form |
| `ISSUE_TEMPLATE/vulnerability.yml` | ✅ | Security vulnerability form |
| `scripts/service-start.sh` | ✅ | Service start script stub |
| `scripts/service-stop.sh` | ✅ | Service stop script stub |
| `scripts/healthcheck.sh` | ✅ | Health check script |
| `scripts/validate.sh` | ❌ | Reference stub only — stack-specific on template branches |
| `scripts/build.sh` | ❌ | Reference stub only — stack-specific on template branches |
| `workflows/ci-script.yml` | ❌ | CI for script / infrastructure repos |
| `workflows/ci-dotnet.yml` | ❌ | CI for .NET repos |
| `workflows/ci-node.yml` | ❌ | CI for Node / web frontend repos |
| `workflows/ci-python.yml` | ❌ | CI for Python repos |
| `workflows/ci-php.yml` | ❌ | CI for PHP repos |
| `workflows/deploy-production.yml` | ✅ | Production deployment workflow |
| `workflows/deploy-test.yml` | ✅ | Test environment deployment workflow |
| `workflows/rollback.yml` | ✅ | Manual and automatic rollback workflow |
| `workflows/healthcheck.yml` | ✅ | Scheduled healthcheck workflow |
| `workflows/release.yml` | ✅ | Release notes and artifact publishing workflow |
| `.forgejo/workflows/sync-shared.yml` | — | Syncs shared files to template branches on push to main |
| `.forgejo/workflows/sync-shared-manual.yml` | — | Manually trigger shared file sync |
| `.forgejo/workflows/sync-templates.yml` | — | Auto-syncs template branch to template repo on push |
| `.forgejo/workflows/sync-templates-manual.yml` | — | Manually sync one or all template branches |
| `.forgejo/workflows/sync-full.yml` | — | Triggers full sync of shared files and all template repos |
| `.forgejo/CODEOWNERS` | — | Auto-requests xeplosion review on all PRs to main |