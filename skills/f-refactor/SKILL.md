---
name: f-refactor
description: Simplify code after a green test, across a task or an integrated change. Also use for an explicitly requested behavior-preserving refactor.
---

# Preserve behavior while simplifying

Example: /skill:f-refactor Simplify header matching without changing accepted CSV formats.

- **Inline:** stay within the authorized diff. After GREEN inspect the last
  edit. After a task inspect the full task diff. For several tasks inspect the
  combined diff for redundant work. Combine passes when their scopes coincide.
- **Standalone:** confirm the requested boundaries, inspect existing consumers
  and establish a passing baseline. If coverage is missing, capture the current
  behavior first. With no reliable way to check it, describe the gap before
  attempting structural edits. For analysis only, return suggestions.

Try deleting unnecessary code first. Look for existing helpers, leftover
branches, duplicated conversions and names that obscure the domain. Preserve
error handling, compatibility and test guarantees. Use project tools to check
references and complexity. A search miss alone does not justify deletion.
Prefer clarity over cleverness; do not introduce universal complexity
thresholds or new metrics.

Only make changes with a clear benefit. Keep each edit small and repeat the
same checks. A new failure requires investigation before proceeding. Never
weaken assertions, change a contract, add dependencies for convenience or
reformat unrelated code. Report unrelated debt separately.

Return what became simpler and what checks still pass. An unchanged diff is
valid. For a standalone implementation, continue with [f-verify](../f-verify/SKILL.md)
and independent [f-review](../f-review/SKILL.md) before claiming completion.
