---
name: f-pr
description: Publish reviewed changes: commit on explicit permission, push the branch, open a PR/MR. Outside OpenSpec schemas. Does not merge or archive.
---

# Publish at the authorized boundary

Example: /skill:f-pr Open a PR for the status filter. Do not merge.

By explicit permission only. Confirm that [f-verify](../f-verify/SKILL.md) and
required [f-review](../f-review/SKILL.md) cover this revision; if evidence is
stale, repeat affected checks and review. Report missing evidence and open
blockers before proceeding.

1. **Collect retro first:** call `f-retro --collect` while the session is fresh
   (see [f-retro](../f-retro/SKILL.md)). A failed collection does not block PR.
2. **Commit** only reviewed task changes. Inspect the index, exclude unrelated
   work, follow project conventions, falling back to Conventional Commits.
   Logical commits per finished task.
3. **Push** the branch only with permission. Distinguish commit, push, PR/MR
   and merge.
4. **PR/MR**: describe goal, changes, checks, risks, limitations and related
   issues. Return the actual link. For UI attach screenshots when useful.
5. Do not merge, archive or delete branches/worktrees. Merge needs its own
   approval; archive happens after merge and QA ([f-qa](../f-qa/SKILL.md)).

Report what changed, what passed, the review verdict, what was published and
what remains. No separate state file.
