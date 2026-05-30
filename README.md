# template-dotnet

Template for XeplosionGames .NET / C# projects. Use this for games, tools,
libraries, and any C# codebase.

---

## Creating a repo from this template

1. Click **Use this template** on Forgejo
2. Delete the `src/` and `tests/` placeholder directories
3. Create your solution: `dotnet new sln -n YourProject`
4. Add your projects under the solution
5. Follow the setup checklist below

---

## Setup checklist

- [ ] Set `RELEASE_TOKEN` secret in Settings → Secrets
- [ ] Delete `src/.gitkeep` and `tests/.gitkeep`
- [ ] Create your `.slnx` solution file
- [ ] Add your project(s) to the solution
- [ ] Add your test project and reference it in the solution
- [ ] Run `create-project.sh` from `XeplosionGames/.forgejo` to seed project board
- [ ] Push to `main` and verify CI passes

---

## Code style

This repo uses `dotnet format` for style enforcement, configured via `.editorconfig`.

To check formatting locally:

```bash
dotnet format --verify-no-changes
```

To fix formatting locally:

```bash
dotnet format
```

### Conventions

| Rule | Value |
| --- | --- |
| Indentation | 4 spaces |
| Line endings | LF |
| Braces | Allman style (opening brace on new line) |
| Private fields | camelCase |
| Properties | PascalCase (standard .NET) |
| Braces on single-line blocks | Required (`csharp_prefer_braces = true`) |

---

## Testing

Tests live in a dedicated MSTest project. The CI workflow discovers and runs
all test projects automatically via `dotnet test`.

To run tests locally:

```bash
dotnet test --configuration Release
```

---

## Solution structure

Recommended project layout:
YourProject.slnx
├── YourProject/                  main project
├── YourProject.Common/           shared models, utilities
├── YourProject.Tests.MSTest/     unit tests
└── YourProject.DevelopmentTools/ editors, tools (optional)

---

## Workflows

| Workflow | Trigger | Purpose |
| --- | --- | --- |
| `ci-dotnet.yml` | Every push / PR | Format check + build + MSTest |
| `release.yml` | Tag push `v*` | Generate release notes + attach build artifacts |

---

## Branch structure

| Branch | Purpose |
| --- | --- |
| `main` | Production-ready, triggers release on tag |
| `dev` | Active development |
| `feature/*` | Short-lived feature branches, PR to `dev` |
| `hotfix/*` | Urgent fixes off `main`, PR to both `main` and `dev` |

---

## Commit convention

All commits use [Conventional Commits](https://www.conventionalcommits.org/)
format with a trailing period:
<type>: <description>.

| Type | Use for |
| --- | --- |
| `feat:` | New functionality |
| `fix:` | Bug fixes |
| `chore:` | Dependencies, tooling, refactors |
| `docs:` | Documentation only |
| `ci:` | CI/CD workflow changes |
| `perf:` | Performance improvements |
| `test:` | Adding or updating tests |
| `style:` | Formatting only, no logic change |