# Issues

Issue tracking conventions for XeplosionGames repositories.

---

## Table of Contents

- [Issue Types](#issue-types)
- [Triage Workflow](#triage-workflow)
- [Issue Lifecycle](#issue-lifecycle)
- [Templates](#templates)

---

## Issue Types

Every issue is opened using a template. The template automatically applies the
correct `Kind/` label and sets `Status/Needs Triage`.

| Template | Kind label | Use for |
| --- | --- | --- |
| Bug Report | `Kind/Bug` | Something broken or behaving unexpectedly |
| Feature Request | `Kind/Feature` | New functionality |
| Docs Update | `Kind/Documentation` | Missing, incorrect, or outdated documentation |
| Chore / Maintenance | `Kind/Chore` | Dependency updates, refactors, tooling, tech debt |
| Investigation / Spike | `Kind/Investigation` | Research — output is findings, not a PR |
| Question / Discussion | `Kind/Question` | Design decisions, input wanted before work begins |
| Security Vulnerability | `Kind/Security` | Security issues — read the template note before submitting |

> **Sensitive vulnerabilities** should not be opened as public issues. Contact
> maintainers privately first. Use the vulnerability template only for lower-risk
> disclosures or after a fix has been agreed upon.

---

## Triage Workflow

Every new issue lands in **Triage** with `Status/Needs Triage`. A reviewer works
through the following checklist before moving it on:

1. **Is it valid?**
2. If **not valid**: apply `Resolution/Duplicate`, `Resolution/Invalid`, or
   `Resolution/Won't Fix` — comment with a brief explanation and close.
3. If **valid**: apply `Resolution/Confirmed`
4. Assign a `Priority/` label
5. If waiting on the reporter: apply `Status/Needs More Info` and leave in Triage
6. Otherwise: remove `Status/Needs Triage` and move to **Backlog**

---

## Issue Lifecycle

Issues flow through the project board in this order:

```txt
Triage → Backlog → To Do → In Progress → In Review → Done
```

| Column | Purpose |
| --- | --- |
| **Triage** | Every new issue lands here. Assign Resolution and Priority before moving on. |
| **Backlog** | Confirmed valid issues not yet being worked on. |
| **To Do** | Prioritized and ready to pick up. |
| **In Progress** | Actively being worked on. Limit 1–2 per person. |
| **In Review** | A PR is open and awaiting review or merge. |
| **Completed** | Merged, closed, or resolved. |

### Example lifecycle

```txt
1. Reporter opens a bug
   → Labels: Kind/Bug, Status/Needs Triage
   → Board: Triage

2. Reviewer confirms and sets priority
   → Labels: Kind/Bug, Resolution/Confirmed, Priority/High
   → Board: Backlog

3. Developer picks it up
   → Board: To Do → In Progress

4. Developer opens a PR linked with "Closes #N"
   → Board: In Review

5. PR merges, issue closes automatically
   → Board: Done
```

---

## Templates

Issue templates are maintained on the `main` branch of `.forgejo` and synced to
all template repos automatically. They live in `.forgejo/ISSUE_TEMPLATE/`.

| File | Template |
| --- | --- |
| `bug_report.yml` | Bug Report |
| `feature_request.yml` | Feature Request |
| `docs_update.yml` | Docs Update |
| `chore.yml` | Chore / Maintenance |
| `investigation.yml` | Investigation / Spike |
| `question.yml` | Question / Discussion |
| `vulnerability.yml` | Security Vulnerability |

To modify a template, open a PR to `main` on `.forgejo`. Changes propagate to all
template repos automatically via the sync system.