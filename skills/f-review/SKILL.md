---
name: f-review
description: Independently review a task or integrated change against requirements and code. Read-only, fresh context, no automatic edits.
---

# Independent review

In a fresh session: /skill:f-review Review the diff against HEAD. Empty exports must retain the header row.

1. Identify the base and all changed files, including staged changes and new
   files. Review the entire diff unless the user explicitly narrows the scope.
   If you witnessed the implementation, label this a self-review, not an
   independent approval. Read related code, tests, current requirements,
   `specs`, `design.md` and ADRs.
2. Review on two axes, kept separate: **Spec** — does the diff match the
   requirements (each task, `specs`, ADR)? **Standards** — correctness,
   compatibility, code quality and sufficiency of checks. Find a concrete input
   that could break the solution; check the regression test catches the defect.
   Do not edit files or publish the review.
3. For each finding: severity (Critical / High / Medium / Low), whether
   the diff introduced it, file and line, scenario, expected and observed
   behavior, impact and a suggested fix. Separate facts from hypotheses. Do not
   block on stylistic preferences. Find out-of-scope issues as `Pre-existing`.
4. Give a code verdict `APPROVED` or `CHANGES_REQUESTED` in `code-review.md`
   (when the change has that artifact) and list verification gaps separately.
   Critical and High findings block completion. Confirmed Medium within scope
   requires a fix; Low do not require another round. Review the corrected
   revision in a fresh context. At most three review rounds in total, then
   escalate to the owner. Approval neither verifies a skipped scenario nor
   authorizes a commit.
