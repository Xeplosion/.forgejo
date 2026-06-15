# Pull Requests

PR conventions for XeplosionGames repositories.

---

## Table of Contents

- [When to open a PR](#when-to-open-a-pr)
- [PR Checklist](#pr-checklist)
- [Merge Strategy](#merge-strategy)
- [Linking Issues](#linking-issues)
- [Labels on PRs](#labels-on-prs)
- [Template](#template)

---

## When to Open a PR

All changes to `main` (and `dev` on full repos) go through a PR. Direct push to
these branches is disabled by branch protection.

Feature branches and hotfix branches are the only branches you push to directly.
Branch naming:

| Type | Pattern |
| --- | --- |
| Feature | `feature/short-description` |
| Hotfix | `hotfix/short-description` |
| Chore | `chore/short-description` |
| Docs | `docs/short-description` |

Hotfixes branch from `main` and must PR back to both `main` and `dev`.

---

## PR Checklist

Before marking a PR ready for review:

- [ ] All commits follow the [Conventional Commits](https://www.conventionalcommits.org/) format with a trailing period
- [ ] The PR is focused on one thing — unrelated changes belong in a separate PR
- [ ] Tests have been added or updated if behaviour changed
- [ ] Documentation has been updated if behaviour changed
- [ ] The PR description explains **what** changed and **why**
- [ ] Related issues are linked with `Closes #N` or `Relates to #N`
- [ ] Release notes line is filled in (or set to `none`)

---

## Merge Strategy

XeplosionGames uses **merge commits** (not squash or rebase). This preserves the
full commit history and makes rollbacks straightforward — each commit on `main`
is traceable to its PR and original branch.

The merge commit message is generated automatically by Forgejo. Individual commits
within the PR should follow Conventional Commits format, but the merge commit
itself does not need to be edited.

---

## Linking Issues

Use `Closes #N` in the PR description to auto-close the linked issue on merge.
Use `Relates to #N` when the PR is relevant but does not fully resolve the issue.

Multiple issues can be linked:

```
Closes #12
Closes #15
Relates to #8
```

---

## Labels on PRs

PRs should carry the same `Kind/` label as their linked issue. Apply `Compat/`
labels if the change is breaking or deprecates something. `Meta/` labels may be
applied at any time.

| Group | Applied to PRs? |
| --- | --- |
| `Kind/` | Yes — same as linked issue |
| `Priority/` | No — inherit from linked issue |
| `Resolution/` | No |
| `Status/` | No |
| `Compat/` | Yes, when applicable |
| `Meta/` | Yes, when applicable |

---

## Template

The PR template (`pull_request_template.md`) is synced from `main` in `.forgejo`
to all template repos. It prompts for:

- What changed and why
- Related issue links
- How to test
- A checklist
- A one-line release notes entry

To modify the template, open a PR to `main` on `.forgejo`. Changes propagate to
all template repos automatically.