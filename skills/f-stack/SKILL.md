---
name: f-stack
description: Start or resume f-stack work: choose the OpenSpec schema for the task and create the change. Use when a request is not yet attached to a change or route.
---

# Start: choose the route

Example: /skill:f-stack Fix the crash when exporting an empty list.

Read the current project state first: `openspec list --json`, `openspec status`
for an active change, and the request itself. Clarify ambiguous intent.
A request for analysis, planning or review ends with that result and gives no
permission to edit product code.

## Resume when a change already exists

If an existing change matches the request, reconcile its actual OpenSpec status
with Git and the current request. Continue with that change instead of creating
a duplicate. An existing plan or task file is not permission to Apply.

## Choose the schema for a new task

Check the project's OpenSpec root and the installed schemas:
`openspec schemas --json`. If the root or schema is missing, stop with setup
guidance (`openspec init`, installing schemas and skills). Do not create a
project silently.

Offer two to four schema options with a short reason each, recommended first
(use the available schemas, for example `task`, `lite`, `full`,
`bugfix`). The user picks the schema. A decision is not permission to write
artifacts or code.

For an explicitly requested Orca Ensemble planning of a `lite` or `full`
change, use [f-stack-plan](../f-stack-plan/SKILL.md) instead of creating the
change locally. `task` and `bugfix` plan in a normal session.

After the choice, create the change with the chosen schema:
`openspec new change <id> --schema <schema> --goal <summary>`.
Then read `openspec status --change <id> --json` and follow the steps of the
selected route:

| Route | Before Apply | Apply |
| --- | --- | --- |
| `task` | [f-proposal](../f-proposal/SKILL.md) → [f-tasks](../f-tasks/SKILL.md) | [f-apply](../f-apply/SKILL.md) |
| `bugfix` | [f-diagnose](../f-diagnose/SKILL.md) (when cause is unclear) → [f-spec](../f-spec/SKILL.md) → [f-tasks](../f-tasks/SKILL.md) | [f-apply](../f-apply/SKILL.md) |
| `lite` | [f-proposal](../f-proposal/SKILL.md) → [f-spec](../f-spec/SKILL.md) → [f-tasks](../f-tasks/SKILL.md) | [f-apply](../f-apply/SKILL.md) |
| `full` | [f-proposal](../f-proposal/SKILL.md) → [f-spec](../f-spec/SKILL.md) → [f-design](../f-design/SKILL.md) → [f-tasks](../f-tasks/SKILL.md) | [f-apply](../f-apply/SKILL.md) |

The planning artifacts are written only after the user authorizes them.
For a direct edit or a confirmed local bug fix without a change, use
[f-proposal](../f-proposal/SKILL.md) for the decision or
[f-diagnose](../f-diagnose/SKILL.md) for the cause, then
[f-implement](../f-implement/SKILL.md) with [f-tdd](../f-tdd/SKILL.md).
After implementation use [f-verify](../f-verify/SKILL.md) and
[f-review](../f-review/SKILL.md); publication is [f-pr](../f-pr/SKILL.md);
environment check is [f-doctor](../f-doctor/SKILL.md) on request.
