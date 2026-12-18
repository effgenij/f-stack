---
name: f-implement
description: Rules for an executor of one authorized task, direct edit or confirmed local bug fix. Use from f-apply for a task or for a bounded assignment.
---

# Implement one outcome

Example: /skill:f-implement Apply task 1.1 of import-csv, importer only.

1. Verify the user's authorization, scope, acceptance criteria, dependencies
   and current checkout. A plan, a task file or a worktree alone grants no
   permission. For a change, read the current OpenSpec apply instructions and
   the referenced artifacts. Stop if blocked or the scope has changed. Check
   for overlapping edits and preserve unrelated work. Track steps in the
   agent TODO, falling back to a short checklist in chat.
2. Establish the baseline. For behavior use [f-tdd](../f-tdd/SKILL.md). If the
   suspected cause changes, return to [f-diagnose](../f-diagnose/SKILL.md)
   (or report to the coordinator when delegated). For a direct text or
   configuration edit, confirm there is no contract change, make the smallest
   edit and run the appropriate check. For a standalone refactor start with
   [f-refactor](../f-refactor/SKILL.md) in standalone mode.
3. For code, use [f-refactor](../f-refactor/SKILL.md) on the task diff after the
   last GREEN. Skip duplicate passes over the same change. Run
   [f-verify](../f-verify/SKILL.md) on the final version. Return blockers
   immediately with evidence and leave incomplete tasks open.
4. Review the diff. For a trivial direct edit self-review can suffice. For
   code changes require independent [f-review](../f-review/SKILL.md). A
   delegated executor hands the exact diff, checks and scope back to the
   coordinator for this step. Never delegate recursively. If independent
   review is unavailable, give the user a fresh-session review command and
   report "awaiting review."
5. Do not launch other subagents. Work only in the given worktree. New
   contract, repository or material decision goes back to the owner before
   edits.

Return status `PASS / ISSUES / BLOCKED`, the revision, changed paths, results,
gaps and review status. Only the owner of the task list marks completion after
required checks and review. Do not commit, publish or archive.
