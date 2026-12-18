---
name: f-spec
description: Write the observable behavior delta into specs/**/*.md from the agreed proposal. Use for specs in lite, full, deep and bugfix routes.
---

# Write the behavior delta

Example: /skill:f-spec Write the delta for the status filter from proposal.md.

1. Read `proposal.md`, glossary terms, relevant ADRs and the existing capability
   spec in full. Keep an existing capability path; use kebab-case for a new one.
2. Choose the delta operation for each requirement: `ADDED`, `MODIFIED`,
   `REMOVED`, `RENAMED`. For `MODIFIED`/`REMOVED`, keep the whole existing
   requirement and all its scenarios, then edit only what changed.
3. State each requirement as `SHALL`/`MUST` in observable terms, with at least
   one `WHEN/THEN` scenario in the domain language (3–5 steps; no UI clicks or
   HTTP in the steps). A new capability needs a purpose paragraph.
4. For each requirement, name the check at an existing public seam; do not
   invent a new test harness. Use glossary terms and link to ADRs.
5. Stop before tasks and code. A new trade-off goes back to
   [f-proposal](../f-proposal/SKILL.md); a technical choice to
   [f-design](../f-design/SKILL.md) (full/deep).

Do not copy `context` or `rules` from the schema into the document. Do not add
a Gherkin runner. Gherkin-style `Given/When/Then` scenarios belong to the
`Verification` section of [f-design](../f-design/SKILL.md).
