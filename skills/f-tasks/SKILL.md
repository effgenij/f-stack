---
name: f-tasks
description: Turn the agreed proposal, specs and design into verifiable tasks in tasks.md or a TODO. Use to prepare an authorized OpenSpec tasks artifact or a local plan.
---

# Decompose the agreed result

Example: /skill:f-tasks Break down CSV compatibility work. Show dependencies.

Read `proposal.md`, `specs/**/*.md`, `design.md` (if any) and linked ADRs.
A new trade-off or boundary goes back to [f-proposal](../f-proposal/SKILL.md) /
[f-design](../f-design/SKILL.md); do not ask about settled decisions again.

- A task delivers one observable result in one executor context. Tests and
  relevant documentation are part of it. `RED/GREEN`, review and steps belong
  in the executor's TODO, not in separate tasks. Number of tasks is decided by
  results (in `lite` too, not limited to one).
- Build the dependency graph; slice vertically. For a wide mechanical
  refactor, use expand–contract: new form beside the old, move callers in
  batches, delete the old after. Order tasks by dependency; mark independent
  work only when contracts are settled and writes can be isolated. Do not
  launch agents or create tickets.
- Each task: observable result, link to a requirement, concrete verification,
  prerequisite IDs, affected files and signatures only when they are a decision
  rather than a restatement of the code. No `TBD` or "handle edge cases".
- Cover every acceptance criterion. Present tasks, dependencies, repositories,
  checks and exclusions, then stop for explicit Apply. Leave new tasks
  unchecked; completion requires verify and review. Do not edit code, commit,
  publish or archive.

Without a change, use the agent TODO or a short chat checklist; do not
initialize OpenSpec or write a second task file. For an existing change write
only to the resolved tasks path, keeping completed entries and stable IDs.
