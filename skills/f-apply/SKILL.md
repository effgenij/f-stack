---
name: f-apply
description: Apply an approved OpenSpec change: coordinate tasks through fresh subagents, verify and review each task, then the whole diff. Sequential by default; parallel only when asked.
---

# Apply the approved plan

Example: /skill:f-apply Apply the approved status-filter change.

Input: `openspec instructions apply --change <id> --json` and `contextFiles`,
`tasks.md`, `specs`, `design.md` (if any), ADRs. New scope or a contract change
is a stop: return to [f-proposal](../f-proposal/SKILL.md) /
[f-design](../f-design/SKILL.md).

1. Read the apply instructions and context files; stop on `blocked`; create
   **one** worktree for the whole change (through Orca when available).
2. **Sequential is the default.** Tasks one at a time, in order. Parallel mode
   only when the user explicitly asks: the frontier (tasks without open
   blockers) runs simultaneously in separate worktrees, then integrates into
   the integration branch.
3. Each task goes to **its own subagent** with a fresh context. Brief: goal,
   link to the `specs` requirement, the `tasks.md` task, boundaries,
   constraints, verification, response format `PASS / ISSUES / BLOCKED` with
   evidence. The executor follows [f-implement](../f-implement/SKILL.md),
   [f-tdd](../f-tdd/SKILL.md) and after GREEN
   [f-refactor](../f-refactor/SKILL.md) within the task.
4. Accept the report by its actual result: [f-verify](../f-verify/SKILL.md)
   and [f-review](../f-review/SKILL.md) by a fresh agent. Findings go back to
   the same executor (its context is kept). Fix loop: at most three rounds,
   then the owner.
5. Mark a `tasks.md` checkbox only after verify and review of that version
   (match the original task line).
6. After all tasks: verify against the `specs` scenarios and review the whole
   diff (Spec/Standards axes); record the verdict in `code-review.md`.
7. Report progress `N/M`. `blocked`, scope growth or a contradiction with the
   design: stop and ask the owner.

**Mocks.** Tests run on mocks built from the contract in `specs`/`design`.
If the contract lacks data for a mock, surface the gap to the owner instead of
inventing it. A mock must not change or conflict with the contract.
