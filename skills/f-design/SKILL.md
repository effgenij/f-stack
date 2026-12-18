---
name: f-design
description: Record technical choices, compatibility, risks and verification scenarios in design.md. Use only for the full and deep routes after proposal and specs are agreed.
---

# Decide how to build it

Example: /skill:f-design Design the status filter storage and compatibility.

Only in `full` and `deep`. Input: agreed `proposal.md`, `specs/**/*.md`,
glossary, ADRs, code facts. Output: `design.md` — "how": context, decisions,
boundaries, compatibility, risks, verification. Do not invent new trade-offs or
boundaries: a surfaced trade-off returns to [f-proposal](../f-proposal/SKILL.md).

1. **Context.** Read `proposal.md`, `specs`, glossary, ADRs. Trace every
   affected subsystem and consumer, not one file.
2. **Decisions.** For a real architectural fork, sketch two shapes (types,
   signatures, boundaries) and choose by: one owner of each state, one way to
   do the task, least knowledge for clients. If the codebase already has
   a pattern, follow it. Contract first: inputs, outputs, errors, compatibility;
   addition over modification; validate at external boundaries, trust internal
   types; idempotency only where side effects repeat. A hard-to-reverse
   decision goes through [f-adr](../f-adr/SKILL.md), linked from `Decisions`.
3. **Risks / Trade-offs.** What can break, compatibility, cost of rollback.
4. **Verification.** Gherkin-style `Given/When/Then` scenarios in the domain
   language (3–5 steps, no UI or HTTP in the steps), tied to `specs`
   requirements and existing test seams; how to prove a check actually reddens.
5. **Migration Plan.** Rollout order and rollback, when applicable.
6. Stop before tasks.

Template: `Context / Goals / Non-Goals / Decisions / Risks / Trade-offs /
Verification / Migration Plan`.
