# CONVENTION.md

Cross-stack conventions for XeplosionGames. This is the single source of truth
for how all repos are structured, written, and operated — regardless of stack.

Stack-specific conventions (naming, formatting, project layout) follow the shared
Git conventions and are documented in their own sections below.

---

## Table of Contents

- [Git](#git)
  - [Branch Strategy](#branch-strategy)
  - [Commit Convention](#commit-convention)
  - [Pull Requests](#pull-requests)
  - [Merge Strategy](#merge-strategy)
  - [Branch Protection](#branch-protection)
  - [Labels](#labels)
  - [Issue Triage](#issue-triage)
  - [Project Board](#project-board)
- [.NET / MonoGame](#net--monogame)
  - [Project Setup](#net-project-setup)
  - [Naming](#net-naming)
  - [Formatting](#net-formatting)
  - [Testing](#net-testing)
- [Node](#node)
  - [Project Setup](#node-project-setup)
  - [Naming](#node-naming)
  - [Formatting](#node-formatting)
  - [Testing](#node-testing)
- [Python](#python)
  - [Project Setup](#python-project-setup)
  - [Naming](#python-naming)
  - [Formatting](#python-formatting)
  - [Testing](#python-testing)
- [PHP](#php)
  - [Project Setup](#php-project-setup)
  - [Naming](#php-naming)
  - [Formatting](#php-formatting)
  - [Testing](#php-testing)
- [Scripts](#scripts)
  - [Shell Scripts](#shell-scripts)
  - [CI Scripts](#ci-scripts)

---

## Git

### Branch Strategy

All repos follow one of two branch structures depending on complexity.

**Simple repos** — infrastructure, config, single-service:

```txt
main      ← PRs merge here, deploys to production on push
```

**Full repos** — games, APIs, web apps with test environments:

```txt
dev       ← active development, deploys to test server on push
main      ← stable/reviewed, deploys to production on push
```

Working branches:

| Type | Pattern | Branches from | PRs to |
| --- | --- | --- | --- |
| Feature | `feature/short-description` | `dev` (or `main` for simple repos) | `dev` |
| Hotfix | `hotfix/short-description` | `main` | `main` and `dev` |
| Chore | `chore/short-description` | `dev` | `dev` |
| Docs | `docs/short-description` | `dev` | `dev` |

Tags (`v1.2.0`) trigger the release workflow on any repo.

---

### Commit Convention

All commits use [Conventional Commits](https://www.conventionalcommits.org/) format:

```txt
<type>: <description>.
```

The **trailing period is required**. The description is lowercase. No ticket
numbers in the subject line — link issues in the PR instead.

| Type | Use for |
| --- | --- |
| `feat:` | New functionality visible to users |
| `fix:` | Bug fixes |
| `chore:` | Dependencies, tooling, refactors, tech debt |
| `docs:` | Documentation only — no code change |
| `ci:` | CI/CD workflow or script changes |
| `perf:` | Performance improvements |
| `test:` | Adding or updating tests |
| `style:` | Formatting, whitespace — no logic change |

**Breaking changes** use `feat!:` or `fix!:`, or include `BREAKING CHANGE:` in
the commit body. These get a dedicated `💥 Breaking Changes` section in release notes.

**Examples:**

```txt
feat: add player respawn cooldown.
fix: prevent inventory duplication on chunk reload.
chore: update PaperMC to 1.21.4.
ci: add healthcheck retry logic to deploy workflow.
docs: document server hot-swap procedure.
feat!: replace legacy event bus with new dispatcher.
```

---

### Pull Requests

All changes to `main` (and `dev` on full repos) go through a PR. Use the PR
template — it prompts for what changed, why, how to test, and release notes.

PR titles follow the same Conventional Commits format as commits:

```txt
feat: add player death message customisation.
```

**PR checklist:**

- [ ] Focused on one thing — unrelated changes belong in a separate PR
- [ ] All commits follow Conventional Commits with trailing period
- [ ] Tests added or updated if behaviour changed
- [ ] Docs updated if behaviour changed
- [ ] Related issues linked with `Closes #N` or `Relates to #N`
- [ ] Release notes line filled in (or `none`)

---

### Merge Strategy

XeplosionGames uses **merge commits**. Do not squash or rebase.

Merge commits preserve full history and make rollbacks straightforward — each
commit on `main` is traceable to its original branch and PR.

---

### Branch Protection

Infrastructure repos (`main` branch, all template branches in `.forgejo`):

- Direct push disabled
- 1 required approval (restricted to `xeplosion`)
- Status checks must pass before merge
- CODEOWNERS auto-requests review

Application repos (`main` and `dev`):

- Direct push disabled on `main`
- 1 required approval on `main`
- `dev` may allow direct push depending on repo

All template repos distributed by the sync system:

- Branch protection on `*` — whitelist restricted push, `xeplosion` only
- Branch protection on `main` — direct push disabled, 1 required approval

---

### Labels

Labels use a `Group/Name` scoped format. See [`LABELS.md`](LABELS.md) for the
full reference. Summary:

| Group | Rule | Purpose |
| --- | --- | --- |
| `Kind/` | Required, exclusive | What type of work this is |
| `Priority/` | Encouraged, exclusive | How urgent it is |
| `Resolution/` | Required before leaving Triage, exclusive | Why it was closed or confirmed valid |
| `Status/` | Exclusive, manual | Special attention states |
| `Compat/` | Stackable, PRs only | Compatibility impact |
| `Meta/` | Stackable, anytime | Contributor signals |

`Status/Needs Triage` is applied automatically by every issue template.
`Kind/` labels are also applied automatically by templates.

---

### Issue Triage

Every new issue lands in **Triage** with `Status/Needs Triage`. Before moving it:

1. Is it valid?
2. If not: apply `Resolution/Duplicate`, `Resolution/Invalid`, or `Resolution/Won't Fix` — comment and close
3. If valid: apply `Resolution/Confirmed`
4. Assign a `Priority/` label
5. If waiting on reporter: apply `Status/Needs More Info`, leave in Triage
6. Otherwise: remove `Status/Needs Triage`, move to **Backlog**

See [`ISSUES.md`](ISSUES.md) for the full issue lifecycle.

---

### Project Board

Issues flow through the board in this order:

```txt
Triage → Backlog → To Do → In Progress → In Review → Done
```

| Column | When to move here |
| --- | --- |
| **Triage** | Issue opened |
| **Backlog** | Triaged, confirmed valid, not yet picked up |
| **To Do** | Prioritized and ready — actively next in line |
| **In Progress** | Work has started. Limit: 1–2 per person |
| **In Review** | PR is open |
| **Done** | Merged, resolved, or closed |

---

## .NET / MonoGame

### .NET Project Setup

- Target framework: **.NET 8**
- Solution file at repo root: `<RepoName>.sln`
- Projects in `src/`: `src/<ProjectName>/<ProjectName>.csproj`
- Test projects in `tests/`: `tests/<ProjectName>.Tests/<ProjectName>.Tests.csproj`
- NuGet packages managed via `Directory.Packages.props` at solution root (central package management)
- `global.json` at root pins the SDK version

### .NET Naming

| Element | Convention | Example |
| --- | --- | --- |
| Namespaces | `XeplosionGames.<Project>.<Module>` | `XeplosionGames.Survival.Inventory` |
| Classes | PascalCase | `PlayerRespawnHandler` |
| Interfaces | `I` prefix + PascalCase | `IEventDispatcher` |
| Methods | PascalCase | `GetRespawnPosition()` |
| Properties | PascalCase | `MaxHealth` |
| Private fields | `_camelCase` | `_spawnTimer` |
| Constants | PascalCase | `DefaultGracePeriod` |
| Local variables | camelCase | `chunkRadius` |
| Parameters | camelCase | `playerId` |
| Files | Match class name exactly | `PlayerRespawnHandler.cs` |

One class per file. File name must match class name.

### .NET Formatting

Enforced by `dotnet format` on every CI run. Configuration in `.editorconfig`:

- Indent: 4 spaces
- Braces: Allman style (opening brace on new line)
- `var` preferred where type is apparent
- Expression-bodied members for single-line getters and simple methods
- `using` directives sorted and grouped: system first, then external, then internal

### .NET Testing

- Framework: **MSTest**
- Test project mirrors src project structure
- Test class naming: `<ClassUnderTest>Tests`
- Test method naming: `<MethodUnderTest>_<Scenario>_<ExpectedResult>`

```csharp
[TestMethod]
public void GetRespawnPosition_WhenSpawnIsBlocked_ReturnsDefaultSpawn()
```

---

## Node

### Node Project Setup

- Runtime: **Node LTS** (current LTS at project creation, pinned in `.nvmrc`)
- Package manager: **npm**
- TypeScript preferred for all new projects; JavaScript permitted for simple scripts
- `src/` for source, `dist/` for build output (gitignored)
- `tsconfig.json` at project root
- `package.json` scripts must include: `build`, `test`, `lint`, `format`

### Node Naming

| Element | Convention | Example |
| --- | --- | --- |
| Files | kebab-case | `player-handler.ts` |
| Classes | PascalCase | `PlayerHandler` |
| Interfaces/types | PascalCase | `PlayerConfig` |
| Functions | camelCase | `getRespawnPosition()` |
| Variables/constants | camelCase | `maxRetries` |
| Exported constants | SCREAMING_SNAKE_CASE | `DEFAULT_GRACE_PERIOD` |
| Directories | kebab-case | `event-handlers/` |

### Node Formatting

Enforced by **Prettier** on every CI run. Configuration in `.prettierrc`:

- Single quotes
- Trailing commas (ES5)
- 2 space indent
- Semicolons required
- Print width: 100

### Node Testing

- Framework: **npm test** (project chooses Jest, Vitest, or similar — document in README)
- Test files colocated with source: `player-handler.test.ts`
- Or in `tests/` directory mirroring `src/` structure — pick one per project and be consistent

---

## Python

### Python Project Setup

- Version: **Python 3.11+**, pinned in `.python-version`
- Package structure: source in `src/<package_name>/`, tests in `tests/`
- `pyproject.toml` at root (no `setup.py`)
- Virtual environment not committed — document setup in README
- Dependencies split: `[project.dependencies]` for runtime, `[project.optional-dependencies]` for dev/test

### Python Naming

| Element | Convention | Example |
| --- | --- | --- |
| Modules/files | `snake_case` | `player_handler.py` |
| Packages/dirs | `snake_case` | `event_handlers/` |
| Classes | PascalCase | `PlayerHandler` |
| Functions/methods | `snake_case` | `get_respawn_position()` |
| Variables | `snake_case` | `max_retries` |
| Constants | `SCREAMING_SNAKE_CASE` | `DEFAULT_GRACE_PERIOD` |
| Private | `_single_underscore` prefix | `_spawn_timer` |

Type hints required on all function signatures. Docstrings required on public
functions and classes — use Google style:

```python
def get_respawn_position(player_id: str) -> tuple[float, float, float]:
    """Return the respawn coordinates for a player.

    Args:
        player_id: The unique identifier of the player.

    Returns:
        A tuple of (x, y, z) world coordinates.
    """
```

### Python Formatting

Enforced by **Ruff** (format + lint) on every CI run. Configuration in `pyproject.toml`:

- Line length: 100
- Target: `py311`
- Ruff rules: at minimum `E`, `F`, `I` (pycodestyle, pyflakes, isort)

### Python Testing

- Framework: **pytest**
- Test files in `tests/`, mirroring `src/` structure
- Test file naming: `test_<module>.py`
- Test function naming: `test_<scenario>_<expected_result>`

```python
def test_get_respawn_position_when_blocked_returns_default():
```

---

## PHP

### PHP Project Setup

- Version: **PHP 8.2+**
- Autoloading via Composer PSR-4
- `composer.json` at project root
- Source in `src/`, tests in `tests/`
- Web root in `public/` (document root for nginx/PHP-FPM)
- `.env` for environment config (gitignored) — `.env.example` committed

### PHP Naming

| Element | Convention | Example |
| --- | --- | --- |
| Files/classes | PascalCase, one class per file | `PlayerHandler.php` |
| Interfaces | `I` prefix + PascalCase | `IEventDispatcher.php` |
| Namespaces | `XeplosionGames\<Project>\<Module>` | `XeplosionGames\Site\Controllers` |
| Methods | camelCase | `getRespawnPosition()` |
| Properties | camelCase | `$maxHealth` |
| Private properties | `_camelCase` | `$_spawnTimer` |
| Constants | `SCREAMING_SNAKE_CASE` | `DEFAULT_GRACE_PERIOD` |
| Variables | camelCase | `$chunkRadius` |
| Database tables | `snake_case`, plural | `player_sessions` |
| Database columns | `snake_case` | `last_login_at` |

### PHP Formatting

Enforced by **php-cs-fixer** and **Prettier** (for embedded HTML/JS/CSS) on
every CI run. Configuration in `.php-cs-fixer.php`:

- PSR-12 base ruleset
- 4 space indent
- Single quotes for strings where no interpolation needed

### PHP Testing

- Framework: **PHPUnit**
- Test files in `tests/`, mirroring `src/`
- Test class naming: `<ClassUnderTest>Test`
- Test method naming: `test<Scenario><ExpectedResult>` or `it_<does_something>` — pick one per project

```php
public function testGetRespawnPositionWhenBlockedReturnsDefault(): void
```

---

## Scripts

### Shell Scripts

All shell scripts across the org follow these rules:

- **Shebang:** `#!/bin/bash`
- **Strict mode:** `set -e` at the top of every script (exit on error)
- **Permissions:** `chmod +x` committed — scripts must be executable in the repo
- **Extension:** `.sh` for all shell scripts
- **Naming:** `kebab-case.sh`

Scripts must be self-contained — no assumptions about working directory. Use
`cd "$(dirname "$0")"` at the top if the script needs to run from its own directory.

Avoid putting logic in scripts that should live in a workflow. Scripts should
do one thing. If a deploy script needs to stop a service, pull code, and restart,
that is three commands — not three nested functions calling other scripts.

### CI Scripts

Scripts distributed by the sync system (`service-start.sh`, `service-stop.sh`,
`healthcheck.sh`) are stubs. The stack-specific implementations live on each
template branch and are not synced.

**Server-side deploy scripts** (`deploy.sh` on each server) are **not in any
repo**. They are root-owned files maintained manually by `xeplosion`. See
[`INFRASTRUCTURE-HUB.md`](INFRASTRUCTURE-HUB.md) and
[`INFRASTRUCTURE-VPS.md`](INFRASTRUCTURE-VPS.md) for the deploy script pattern
and why this matters for security.