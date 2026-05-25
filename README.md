# .forgejo

Conventions, standards, and canonical workflow templates for XeplosionGames.

This repository is the single source of truth for how all XeplosionGames repos
are structured, labeled, and automated. It is referenced by the org profile and
distributed to template repos automatically via the branch sync system.

> **Note:** Forgejo does not support org-level template inheritance — files in
> this repo do not automatically apply to other repos. They are distributed via
> the branch sync system described below.

---

## Repository Structure

```txt
.forgejo/
├── .forgejo/
│   └── workflows/           Workflows that run on this repo itself
│       ├── sync-shared.yml  Syncs shared files to template branches on master push
│       └── sync-mirrors.yml Triggers mirror push to template repos
├── ISSUE_TEMPLATE/          Issue form templates (distributed to all template branches)
├── scripts/                 Canonical script stubs (distributed to template branches)
├── workflows/               Canonical workflow templates (distributed to template branches)
├── labels.yml               Org-wide label definitions
├── sync-config.yml          Defines which files belong in which template branches
├── xegames.config.yml       Standard per-repo configuration reference
├── pull_request_template.md Default PR description template
└── README.md                This file
```

### Template branches

Each template repo has a corresponding branch in this repo. Changes to shared
files on `master` are automatically synced to the relevant template branches
by `sync-shared.yml`. Each template branch is then mirrored to its corresponding
template repo via a Forgejo push mirror.

| Branch | Mirrors to |
| --- | --- |
| `template-script` | `XeplosionGames/template-script` |
| `template-dotnet` | `XeplosionGames/template-dotnet` |
| `template-node` | `XeplosionGames/template-node` |
| `template-python` | `XeplosionGames/template-python` |
| `template-php` | `XeplosionGames/template-php` |

---

## Sync System

### How it works

```txt
Push to master (shared file changed)
        ↓
sync-shared.yml reads sync-config.yml
        ↓
Copies changed files to relevant template/* branches
        ↓
Forgejo push mirror syncs template/* branch → template repo
        ↓
promote.yml in template repo triggers on mirror push
        ↓
Force pushes template branch to main
```

### sync-config.yml

`sync-config.yml` at the repo root defines which files belong in which template
branches. When a file on `master` changes, `sync-shared.yml` reads this mapping
to determine which template branches need updating. To add a new shared file,
add an entry to `sync-config.yml` — no workflow changes needed.

### Push mirrors

Push mirrors are configured in **Settings → Mirror Settings** on this repo.
One mirror exists per template repo, with a branch filter set to the
corresponding template branch name. Authentication uses the `SYNC_TOKEN` secret.

To add a new template repo:
1. Create the template branch in this repo
2. Add the branch mapping to the table above
3. Add the file mappings to `sync-config.yml`
4. Add a push mirror in Settings → Mirror Settings
5. Add `promote.yml` to the new template repo

### Secrets required

| Secret | Scope | Description |
| --- | --- | --- |
| `SYNC_TOKEN` | Org | Forgejo personal access token with repo write permissions. Used by `sync-shared.yml` to push to template branches and by push mirrors to authenticate against template repos. Generate at Settings → Applications → Access Tokens with Repository read/write permission. |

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

All script stubs live in `scripts/` and are distributed to template repos via the
sync system.

| Script | Called by | Synced | Purpose |
| --- | --- | --- | --- |
| `service-start.sh` | `deploy-production.yml`, `deploy-test.yml`, `rollback.yml` | ✅ | Start or restart the service |
| `service-stop.sh` | Manual / future workflows | ✅ | Graceful shutdown before maintenance |
| `healthcheck.sh` | All deploy workflows, `healthcheck.yml` | ✅ | Confirm service is healthy |
| `validate.sh` | Stack CI workflows | ❌ | Verify config or syntax — stack-specific, edit on template branch directly |
| `build.sh` | `release.yml` | ❌ | Produce build artifacts — stack-specific, edit on template branch directly |

> `validate.sh` and `build.sh` in `scripts/` are generic reference stubs only.
> Stack-specific versions live on each template branch and are never overwritten
> by the sync system. Do not add them to `sync-config.yml`.

Scripts communicate with workflows via environment variables:

| Variable | Set by | Used by |
| --- | --- | --- |
| `ENDPOINT` | Deploy workflow (from config) | `healthcheck.sh` |
| `GRACE_PERIOD` | Deploy workflow (from config) | `healthcheck.sh` |
| `RETRIES` | Deploy workflow (from config) | `healthcheck.sh` |

---

## xegames.config.yml

Every repo must include a `xegames.config.yml` at the root. Copy the canonical
version from this repo and fill in the values for the specific service.

See inline comments in `xegames.config.yml` for field documentation.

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
| `SYNC_TOKEN` | Forgejo personal access token for template branch sync and push mirrors |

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

| File | Purpose |
| --- | --- |
| `labels.yml` | Label definitions |
| `pull_request_template.md` | Default PR description template |
| `xegames.config.yml` | Standard repo configuration reference |
| `sync-config.yml` | Shared file distribution mapping for sync system |
| `ISSUE_TEMPLATE/bug_report.yml` | Bug report form |
| `ISSUE_TEMPLATE/feature_request.yml` | Feature request form |
| `ISSUE_TEMPLATE/question.yml` | Question / discussion form |
| `ISSUE_TEMPLATE/docs_update.yml` | Docs update form |
| `ISSUE_TEMPLATE/chore.yml` | Chore / maintenance form |
| `ISSUE_TEMPLATE/investigation.yml` | Investigation / spike form |
| `ISSUE_TEMPLATE/vulnerability.yml` | Security vulnerability form |
| `scripts/service-start.sh` | Service start script stub |
| `scripts/service-stop.sh` | Service stop script stub |
| `scripts/validate.sh` | Config validation script stub |
| `scripts/healthcheck.sh` | Health check script |
| `scripts/build.sh` | Build artifact script stub |
| `workflows/ci-script.yml` | CI for script / infrastructure repos |
| `workflows/ci-dotnet.yml` | CI for .NET repos |
| `workflows/ci-node.yml` | CI for Node / web frontend repos |
| `workflows/ci-python.yml` | CI for Python repos |
| `workflows/ci-php.yml` | CI for PHP repos |
| `workflows/deploy-production.yml` | Production deployment workflow |
| `workflows/deploy-test.yml` | Test environment deployment workflow |
| `workflows/rollback.yml` | Manual and automatic rollback workflow |
| `workflows/healthcheck.yml` | Scheduled healthcheck workflow |
| `workflows/release.yml` | Release notes and artifact publishing workflow |
| `.forgejo/workflows/sync-shared.yml` | Syncs shared files to template branches |
| `.forgejo/workflows/sync-mirrors.yml` | Triggers push mirrors to template repos |