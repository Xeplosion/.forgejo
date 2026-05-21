# .forgejo

Org-level templates, labels, and workflow documentation for XeplosionGames.

These files apply as defaults to every repo in the org that doesn't have its own
`.forgejo/` overrides.

---

## Project Board

Issues flow through the following columns:

```txt
Triage → Backlog → To Do → In Progress → In Review → Done
```

| Column | Purpose |
|---|---|
| **Triage** | Every new issue lands here automatically. Needs a reviewer to assign Priority and Resolution before moving on. |
| **Backlog** | Confirmed valid issues that aren't being worked on yet. The "someday" pile. |
| **To Do** | Prioritized and ready to pick up next. |
| **In Progress** | Actively being worked on. Limit to 1–2 per person to avoid context switching. |
| **In Review** | A PR is open and awaiting review or merge. |
| **Done** | Merged, closed, or resolved — regardless of outcome. |

---

## Labels

Labels use a `Group/Name` scoped format. Some groups are **exclusive** (only one
label from the group can be applied at a time) and some are **stackable** (multiple
allowed).

---

### Kind — *required, exclusive*

Set automatically by the issue template on submission. Also applied to PRs —
the PR fixing a bug gets `Kind/Bug`, the PR adding a feature gets `Kind/Feature`, etc.

| Label | Use for |
|---|---|
| `Kind/Bug` | Something is not working |
| `Kind/Feature` | New functionality |
| `Kind/Enhancement` | Improving existing functionality |
| `Kind/Documentation` | Doc changes |
| `Kind/Security` | Security-related issues or fixes |
| `Kind/Testing` | Test infrastructure or coverage |
| `Kind/Chore` | Deps, refactors, tooling, tech debt |
| `Kind/Investigation` | Research or spike — output is findings, not a PR |
| `Kind/Question` | Discussion — no code change intended |

---

### Priority — *encouraged, exclusive*

Assigned by a reviewer during triage. Not required on PRs — they inherit urgency
from their linked issue.

| Label | Meaning |
|---|---|
| `Priority/Critical` | Drop everything — production broken or data at risk |
| `Priority/High` | Next up — significant impact, should ship soon |
| `Priority/Medium` | Important but not blocking anything |
| `Priority/Low` | Nice to have — pick up when bandwidth allows |

---

### Resolution — *required before leaving Triage, exclusive*

Every issue must get a Resolution label before it moves out of Triage. This answers
the question: is this issue valid, and if not, why is it being closed?

| Label | Use when |
|---|---|
| `Resolution/Confirmed` | Issue is valid and ready to be worked on — move to Backlog |
| `Resolution/Duplicate` | Already tracked elsewhere — link the original and close |
| `Resolution/Invalid` | Cannot reproduce, out of scope, or not a real issue — close |
| `Resolution/Won't Fix` | Acknowledged but will not be addressed — close with explanation |

---

### Status — *exclusive, manual*

`Status/Needs Triage` is set automatically by every issue template. It is removed
when the issue leaves Triage. The other Status labels are only applied when something
needs special attention — most issues will never use them.

| Label | Use when |
|---|---|
| `Status/Needs Triage` | Default on all new issues — awaiting review |
| `Status/Needs More Info` | Waiting on the reporter to provide more detail |
| `Status/Blocked` | Cannot proceed — waiting on something external |
| `Status/Abandoned` | Work started but contributor stepped away |

---

### Compat — *stackable, PRs only*

Applied to PRs that affect compatibility. A PR can have both if needed.

| Label | Use when |
|---|---|
| `Compat/Breaking` | Change is not backward compatible |
| `Compat/Deprecation` | Deprecates something that will be removed later |

---

### Meta — *stackable, anytime*

Contributor-facing signals applied by maintainers.

| Label | Use when |
|---|---|
| `Meta/Good First Issue` | Good entry point for new contributors |
| `Meta/Help Wanted` | Outside help welcome |
| `Meta/Stale` | No activity for 60+ days |

---

## Triage Checklist

When reviewing a new issue in Triage:

1. Read the issue — is it valid?
2. If **not valid**: apply `Resolution/Duplicate`, `Resolution/Invalid`, or `Resolution/Won't Fix`, add a comment explaining why, close the issue, done.
3. If **valid**: apply `Resolution/Confirmed`
4. Assign a `Priority/` label
5. If waiting on the reporter: apply `Status/Needs More Info` and leave in Triage
6. Otherwise: remove `Status/Needs Triage`, move to **Backlog**

---

## Issue Lifecycle Example

```txt
1. Reporter opens a bug
   → Labels: Kind/Bug, Status/Needs Triage
   → Board: Triage

2. Reviewer confirms it's valid, sets priority
   → Labels: Kind/Bug, Resolution/Confirmed, Priority/High
   → Board: Backlog

3. Developer picks it up
   → Board: To Do → In Progress

4. Developer opens a PR (also labeled Kind/Bug)
   → Board: In Review

5. PR merges, issue closes via "Closes #N"
   → Board: Done
```

---

## Files

| File | Purpose |
|---|---|
| `labels.yml` | Label definitions — reference and input to `create-labels.sh` |
| `create-labels.sh` | Script to seed all labels via the Forgejo API |
| `pull_request_template.md` | Default PR description template |
| `ISSUE_TEMPLATE/bug_report.yml` | Bug report form |
| `ISSUE_TEMPLATE/feature_request.yml` | Feature request form |
| `ISSUE_TEMPLATE/question.yml` | Question / discussion form |
| `ISSUE_TEMPLATE/docs_update.yml` | Docs update form |
| `ISSUE_TEMPLATE/chore.yml` | Chore / maintenance form |
| `ISSUE_TEMPLATE/security.yml` | Security vulnerability form |
