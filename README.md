# .forgejo

Conventions, standards, and canonical workflow templates for XeplosionGames.

This repository is the single source of truth for how all XeplosionGames repos
are structured, labeled, and automated. It is referenced by the org profile and
distributed to template repos automatically via the branch sync system.

> **Note:** Forgejo does not support org-level template inheritance — files in
> this repo do not automatically apply to other repos. They are distributed via
> the branch sync system described below.

---

## Table of Contents
 
- [.forgejo](#forgejo)
  - [Table of Contents](#table-of-contents)
  - [Repository Structure](#repository-structure)
    - [Template branches](#template-branches)
  - [Sync System](#sync-system)
    - [How it works](#how-it-works)
    - [What is and isn't synced](#what-is-and-isnt-synced)
    - [sync-config.yml](#sync-configyml)
    - [Adding a new template repo](#adding-a-new-template-repo)
      - [Repository](#repository)
      - [Units → Overview](#units--overview)
      - [Units → Issues](#units--issues)
      - [Units → Wiki](#units--wiki)
      - [Branches](#branches)
    - [Secrets required](#secrets-required)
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
  - [Org Secrets](#org-secrets)
  - [Project Board](#project-board)
  - [Labels](#labels)
    - [Kind — *required, exclusive*](#kind--required-exclusive)
    - [Priority — *encouraged, exclusive*](#priority--encouraged-exclusive)
    - [Resolution — *required before leaving Triage, exclusive*](#resolution--required-before-leaving-triage-exclusive)
    - [Status — *exclusive, manual*](#status--exclusive-manual)
    - [Compat — *stackable, PRs only*](#compat--stackable-prs-only)
    - [Meta — *stackable, anytime*](#meta--stackable-anytime)
  - [Triage Checklist](#triage-checklist)
  - [Issue Lifecycle Example](#issue-lifecycle-example)
  - [Files](#files)

---

## Repository Structure

```txt
.forgejo/
├── .forgejo/
│   └── workflows/                     Workflows that run on this repo itself
│       ├── sync-shared.yml            Syncs shared files to template branches on push to main
│       ├── sync-shared-manual.yml     Manually trigger shared file sync to one or all template branches
│       ├── sync-templates.yml         Auto-syncs template branch to template repo on push
│       ├── sync-templates-manual.yml  Manually sync one or all template branches to their template repos
│       └── sync-full.yml              Triggers full sync of shared files and all template repos
├── ISSUE_TEMPLATE/                    Issue form templates (synced to all template branches)
├── scripts/                           Script stubs — some synced, some branch-specific (see below)
├── workflows/                         Workflow templates — some synced, some branch-specific (see below)
├── labels.yml                         Org-wide label definitions
├── sync-config.yml                    Defines which files are synced to which template branches
├── xegames.config.yml                 Reference config only — NOT synced (branch-specific defaults)
├── pull_request_template.md           Default PR description template (synced to all template branches)
└── README.md                          This file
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

Files fall into two categories:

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
| `scripts/validate.sh` | Stack-specific implementation and examples |
| `scripts/build.sh` | Stack-specific build commands |
| `workflows/ci-*.yml` | Stack-specific CI workflows |
| `.editorconfig` | Stack-specific formatting rules |
| `.gitignore` | Stack-specific ignore patterns |
| `README.md` | Stack-specific documentation |
| Stack-specific files | `.prettierrc`, `tsconfig.json`, `pyproject.toml`, `composer.json`, etc. |

> **Important:** `xegames.config.yml` in the root of `main` is a canonical
> reference only — it documents all available fields and their purpose. Each
> template branch has its own `xegames.config.yml` with stack-appropriate
> defaults. Do not add `xegames.config.yml` to `sync-config.yml`.
>
> Similarly, `scripts/validate.sh` and `scripts/build.sh` in the root `scripts/`
> directory are generic reference stubs only. Stack-specific versions live on
> each template branch.

### sync-config.yml

`sync-config.yml` at the repo root defines which files belong in which template
branches. When a file on `main` changes, `sync-shared.yml` reads this mapping
to determine which template branches need updating. To add a new shared file,
add an entry to `sync-config.yml` — no workflow changes needed.

### Removing a file from template branches

The sync system is **additive** — `sync-shared-files.yml` copies and overwrites
files but never deletes them. Removing a file from `main` does not remove it from
the template branches or the template repos.

To remove a file that should no longer exist on a template branch:

1. `git rm` the file on each affected template branch and push.
2. The publish workflow force-pushes the branch to its template repo, so the
   deletion propagates on the next run.
3. If the file was a tracked shared file, also remove its entry from
   `sync-config.yml` (and the `paths:` trigger in `sync-shared-files.yml`) so it
   isn't re-added.

`validate-template-branches.yml` guards the opposite case — it fails if a
*required* branch-specific file goes missing.

### Adding a new template repo

To add a new template repo:

1. Create the template branch in this repo
2. Add the branch mapping to the table above
3. Add the file mappings to `sync-config.yml`
4. Create the repo under `XeplosionGames` in Forgejo (empty, no initial commit)
5. The sync workflow will push to it automatically on next run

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

Add a branch protection rule:

- Branch name pattern: `*`
- Enable push: **Whitelist restricted push**
- Whitelisted users for pushing: `Xeplosion`
- Leave **Enforce this rule for repository admins** unchecked

### Secrets required

| Secret | Scope | Description |
| --- | --- | --- |
| `SYNC_TOKEN` | `.forgejo` | Forgejo personal access token for template branch sync and push mirrors |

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
    → git fetch + checkout dev + reset --hard
    → scripts/service-start.sh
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

> `validate.sh` and `build.sh` in the root `scripts/` directory are generic
> reference stubs only. Do not edit them expecting changes to propagate —
> they will not. Edit the version on the relevant template branch directly.

Scripts communicate with workflows via environment variables:

| Variable | Set by | Used by |
| --- | --- | --- |
| `ENDPOINT` | Deploy workflow (from config) | `healthcheck.sh` |
| `GRACE_PERIOD` | Deploy workflow (from config) | `healthcheck.sh` |
| `RETRIES` | Deploy workflow (from config) | `healthcheck.sh` |

---

## xegames.config.yml

The `xegames.config.yml` in the root of `main` is a **canonical reference only**.
It documents all available fields and their purpose. It is not synced to template
branches and should not be added to `sync-config.yml`.

Each template branch has its own `xegames.config.yml` with stack-appropriate
defaults. Edit those directly on the template branch.

See inline comments in the root `xegames.config.yml` for full field documentation.

---

## Org Secrets

These secrets are set at the org level and inherited automatically by all repos.
Do not set them per-repo unless you need to override the org value.

| Secret | Description |
| --- | --- |
| `SSH_PRIVATE_KEY` | Private key for `cicd` user SSH authentication |
| `SSH_USER` | SSH username (`cicd`) |
| `SSH_PORT` | SSH port on target servers (`6544`) |
| `VPS_HOST` | VPS server address |
| `HUB_HOST` | Hub server address (via WireGuard) |
| `ZULIP_BOT_EMAIL` | Zulip bot email for notifications |
| `ZULIP_BOT_KEY` | Zulip bot API key |

These secrets must be set per-repo:

| Secret | Description |
| --- | --- |
| `DEPLOY_TARGET` | `vps` or `hub` — which server this repo deploys to |
| `RELEASE_TOKEN` | Forgejo personal access token with release write permissions |

---

## Project Board

Issues flow through the following columns:

```txt
Triage → Backlog → To Do → In Progress → In Review → Done
```

| Column | Purpose |
| --- | --- |
| **Triage** | Every new issue lands here. Assign Priority and Resolution before moving on. |
| **Backlog** | Confirmed valid issues not yet being worked on. |
| **To Do** | Prioritized and ready to pick up. |
| **In Progress** | Actively being worked on. Limit 1–2 per person. |
| **In Review** | A PR is open and awaiting review or merge. |
| **Done** | Merged, closed, or resolved. |

---

## Labels

Labels use a `Group/Name` scoped format.

### Kind — *required, exclusive*

Set automatically by the issue template. Also applied to PRs.

| Label | Use for |
| --- | --- |
| `Kind/Bug` | Something is not working |
| `Kind/Feature` | New functionality |
| `Kind/Enhancement` | Improving existing functionality |
| `Kind/Documentation` | Doc changes |
| `Kind/Security` | Security-related issues or fixes |
| `Kind/Testing` | Test infrastructure or coverage |
| `Kind/Chore` | Deps, refactors, tooling, tech debt |
| `Kind/Investigation` | Research spike — output is findings, not a PR |
| `Kind/Question` | Discussion — no code change intended |

### Priority — *encouraged, exclusive*

Assigned during triage.

| Label | Meaning |
| --- | --- |
| `Priority/Critical` | Drop everything — production broken or data at risk |
| `Priority/High` | Significant impact, should ship soon |
| `Priority/Medium` | Important but not blocking anything |
| `Priority/Low` | Nice to have |

### Resolution — *required before leaving Triage, exclusive*

| Label | Use when |
| --- | --- |
| `Resolution/Confirmed` | Valid, ready to work on — move to Backlog |
| `Resolution/Duplicate` | Already tracked — link original and close |
| `Resolution/Invalid` | Cannot reproduce or out of scope — close |
| `Resolution/Won't Fix` | Acknowledged but won't be addressed — close |

### Status — *exclusive, manual*

| Label | Use when |
| --- | --- |
| `Status/Needs Triage` | Default on all new issues |
| `Status/Needs More Info` | Waiting on reporter |
| `Status/Blocked` | Waiting on something external |
| `Status/Abandoned` | Work started but contributor stepped away |

### Compat — *stackable, PRs only*

| Label | Use when |
| --- | --- |
| `Compat/Breaking` | Not backward compatible |
| `Compat/Deprecation` | Deprecates something to be removed later |

### Meta — *stackable, anytime*

| Label | Use when |
| --- | --- |
| `Meta/Good First Issue` | Good entry point for new contributors |
| `Meta/Help Wanted` | Outside help welcome |
| `Meta/Stale` | No activity for 60+ days |

---

## Triage Checklist

1. Is the issue valid?
2. If **not valid**: apply `Resolution/Duplicate`, `Resolution/Invalid`, or `Resolution/Won't Fix`, comment why, close.
3. If **valid**: apply `Resolution/Confirmed`
4. Assign a `Priority/` label
5. If waiting on reporter: apply `Status/Needs More Info`, leave in Triage
6. Otherwise: remove `Status/Needs Triage`, move to **Backlog**

---

## Issue Lifecycle Example

```txt
1. Reporter opens a bug
   → Labels: Kind/Bug, Status/Needs Triage
   → Board: Triage

2. Reviewer confirms, sets priority
   → Labels: Kind/Bug, Resolution/Confirmed, Priority/High
   → Board: Backlog

3. Developer picks it up
   → Board: To Do → In Progress

4. Developer opens a PR (labeled Kind/Bug)
   → Board: In Review

5. PR merges, issue closes via "Closes #N"
   → Board: Done
```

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
| `.forgejo/workflows/sync-shared-manual.yml` | — | Manually trigger shared file sync to one or all template branches |
| `.forgejo/workflows/sync-templates.yml` | — | Auto-syncs template branch to template repo on push |
| `.forgejo/workflows/sync-templates-manual.yml` | — | Manually sync one or all template branches to their template repos |
| `.forgejo/workflows/sync-full.yml` | — | Triggers full sync of shared files and all template repos |
