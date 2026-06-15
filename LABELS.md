# Labels

All XeplosionGames repos use a shared `Group/Name` scoped label system. Labels
are defined in `labels.yml` on the `main` branch of `.forgejo` and applied to
repos via `create-labels.sh`.

---

## Table of Contents

- [Scoping Rules](#scoping-rules)
- [Kind](#kind--required-exclusive)
- [Priority](#priority--encouraged-exclusive)
- [Resolution](#resolution--required-before-leaving-triage-exclusive)
- [Status](#status--exclusive-manual)
- [Compat](#compat--stackable-prs-only)
- [Meta](#meta--stackable-anytime)

---

## Scoping Rules

| Group | Required? | Exclusive? | Applied to |
| --- | --- | --- | --- |
| `Kind/` | Yes | Yes | Issues and PRs |
| `Priority/` | Encouraged | Yes | Issues |
| `Resolution/` | Yes (before leaving Triage) | Yes | Issues |
| `Status/` | `Needs Triage` auto-applied | Yes | Issues |
| `Compat/` | When applicable | No — stackable | PRs |
| `Meta/` | When applicable | No — stackable | Issues and PRs |

---

## Kind — *required, exclusive*

Set automatically by the issue template. Also applied to PRs — the PR fixing a
bug also gets `Kind/Bug`. Only one `Kind/` label per issue or PR.

| Label | Use for |
| --- | --- |
| `Kind/Bug` | Something is not working |
| `Kind/Feature` | New functionality |
| `Kind/Enhancement` | Improving existing functionality |
| `Kind/Documentation` | Documentation changes |
| `Kind/Security` | Security-related issues or fixes |
| `Kind/Testing` | Tests or test infrastructure |
| `Kind/Chore` | Dependencies, refactors, tooling, tech debt |
| `Kind/Investigation` | Research spike — output is findings, not a PR |
| `Kind/Question` | Discussion — no code change intended |

---

## Priority — *encouraged, exclusive*

Assigned during triage by a reviewer. Not required on PRs — they inherit urgency
from their linked issue. Only one `Priority/` label per issue.

| Label | Meaning |
| --- | --- |
| `Priority/Critical` | Drop everything — production is broken or data is at risk |
| `Priority/High` | Significant impact, should ship soon |
| `Priority/Medium` | Important but not blocking anything |
| `Priority/Low` | Nice to have — pick up when bandwidth allows |

---

## Resolution — *required before leaving Triage, exclusive*

Answers: is this valid? If not, why is it being closed? Must be set before an
issue moves out of Triage. Only one `Resolution/` label per issue.

| Label | Use when |
| --- | --- |
| `Resolution/Confirmed` | Issue is valid and ready to work on — move to Backlog |
| `Resolution/Duplicate` | Already tracked elsewhere — link original and close |
| `Resolution/Invalid` | Cannot reproduce, out of scope, or not a real issue — close |
| `Resolution/Won't Fix` | Acknowledged but will not be addressed — close |

---

## Status — *exclusive, manual*

`Status/Needs Triage` is applied automatically by every issue template on
submission. The other Status labels are applied manually only when something
needs special attention. Most issues will only ever have `Status/Needs Triage`
before it's removed during triage. Only one `Status/` label per issue.

| Label | Use when |
| --- | --- |
| `Status/Needs Triage` | Default on all new issues — awaiting review |
| `Status/Needs More Info` | Waiting on additional information from the reporter |
| `Status/Blocked` | Cannot proceed — waiting on something external |
| `Status/Abandoned` | Work was started but the contributor stepped away |

---

## Compat — *stackable, PRs only*

Applied to PRs that have compatibility implications. A PR can carry both
`Compat/Breaking` and `Compat/Deprecation` if both apply.

| Label | Use when |
| --- | --- |
| `Compat/Breaking` | Introduces a breaking change — not backward compatible |
| `Compat/Deprecation` | Deprecates something to be removed in a future release |

---

## Meta — *stackable, anytime*

Contributor-facing signals. Applied by maintainers at any point. Multiple Meta
labels can be applied to the same issue or PR.

| Label | Use when |
| --- | --- |
| `Meta/Good First Issue` | Good entry point for new contributors |
| `Meta/Help Wanted` | Extra attention or outside help welcome |
| `Meta/Stale` | No activity for 60+ days — will be closed if no response |

---

## Managing Labels

Label definitions live in `labels.yml` on the `main` branch of `.forgejo`.
To add, rename, or change a label color:

1. Open a PR to `main` editing `labels.yml`
2. After merge, run `create-labels.sh` against the relevant repos to apply changes

Do not create labels manually in the Forgejo UI — they will not be reflected in
`labels.yml` and will be out of sync.