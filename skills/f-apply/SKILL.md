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

## Ensemble backend (Orca)

Default backend is Pi subagents. Use Orca Ensemble only when the user chose
it. Check availability with
`python3 .agents/skills/f-apply/scripts/ensemble.py detect --project <root> --json`;
if Orca, the plugin, `agent-team` or the CLI is unavailable, name the reason
and stay on Pi (stop if the user requires Ensemble).

- **Coordinator in an Orca terminal** becomes the team lead through
  `agent-team` (it has the launch hook). **External coordinator** runs
  `orca-ensemble start <path> --team f-stack-apply --mode delegation
  --worktree <name> --json`, then `wait` and `report --json`; the lead gets the
  ready task list and does not re-plan it.
- **Team file** `.agents/teams/f-stack-apply.team.json` (installed with
  `install-skills.sh --with-ensemble`) holds roles `implementer`, `verifier`,
  `reviewer`, `debugger`, `mode: delegation`, `autoApprove: false`. Do not
  enable `autoApprove` in the repo file.
- **Brief and task keys.** The bridge script builds everything from the change:
  `plan --change <id> --json` gives keys `T<number>` (match `tasks.md`),
  `brief --change <id> [--task <key>]` returns a brief that references
  `openspec/changes/<id>/` artifacts instead of restating them,
  `delegate --change <id> --task <key> --session <lead> --json` returns the
  `agent-team delegate` payload and skips a task already present in the report
  (`--dry-run` works offline), `report --session <lead> --json` and
  `sync --change <id> --session <lead> --json` read statuses and surface
  mapping mismatches (exit code 4; stop and reconcile, never guess).
- **One human gate.** Explicit Apply authorization launches Ensemble. In
  `team` mode the user's confirmation of the brief in the same session is that
  authorization; never confirm for the user. `delegation` mode has no intake.
- **Evidence and board.** A task marked `done` in the Ensemble board or report
  is not progress in OpenSpec. After the task's checks and independent
  `f-review` record `f_done step=verify task=<key> version=<ref>` and
  `f_done step=review task=<key> verdict=approved|changes_requested
  summary=<text>`; only then check the matching `tasks.md` line. Ensemble's
  own review round is draft self-check, not `f-review`. Findings return to the
  same member (context kept); at most three rounds, then the owner.
- **No publication by members.** They never commit, push, create MRs, merge,
  archive or write to a tracker. The coordinator does that only through
  [f-pr](../f-pr/SKILL.md) after the user's explicit permission recorded with
  `/f-stack permit <action>`.
- **Worktree.** One worktree per change per repository (created once and
  reused). Members work in the lead's checkout and `claim` is advisory, so
  parallel tasks of one repository need separate worktrees and sessions.
- After every task report progress `N/M`; on `blocked`, scope growth or a
  contradiction with `design.md` stop and ask the owner.
