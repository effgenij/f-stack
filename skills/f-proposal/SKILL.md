---
name: f-proposal
description: Turn a stated task into an agreed decision and write proposal.md. Use for a feature, a localized behavior change, or any work that needs a bounded scope before f-spec/f-tasks.
---

# Agree on what to build

Example: /skill:f-proposal Add a status filter. Do not create files yet.

The task is already stated. This stage does not ask what to do: it removes
unknowns, designs the solution and records the agreed decision.

- **A. Frame.** In one sentence: the result, the falsifiable criterion of
  "done", boundaries and non-goals, and the level of rigor by risk. Restate
  the goal and the problem in your own words and invite correction. For a fully
  specified single-file edit, take the short path without an interview.
- **B. Facts.** Before any question, read code, specs, tests and change
  history. Use the [f-explorer](../../agents/f-explorer.md) subagent with
  a fresh context and [f-explore](../f-explore/SKILL.md). Mark statements
  `verified / proposed / open`; label your own inference as inference. Ask
  only about what facts cannot settle.
- **C. Open decisions.** Split owner decisions from out-of-scope. For the
  former, build a dependency tree: frontier, numbered questions with your
  recommended answer, rounds. Stop when the next answers are predictable.
- **D. Options.** Offer 2–3 genuinely different options, numbered by impact,
  each with alternatives and a recommendation, `Not Doing`, and key
  assumptions. For an architectural fork, sketch two shapes (types, boundaries)
  before code.
- **E. Record.** Terms go through [f-glossary](../f-glossary/SKILL.md).
  A costly, non-obvious decision with real alternatives goes through
  [f-adr](../f-adr/SKILL.md). A risky decision may go through
  [f-doubt](../f-doubt/SKILL.md). Write `proposal.md` only after the user
  separately agrees to record it — thinking is not permission to write.

`proposal.md` holds: goal, non-goals, criterion, verified facts with links,
options considered and why one was chosen, agreed decisions, agent
assumptions, open questions, glossary and ADR links.

## Hand off without granting Apply

Stop in chat for a plan-only request. Recording a decision is not permission
to write code, tasks or specs. When the proposal is agreed, continue with
[f-spec](../f-spec/SKILL.md) (observable behavior), [f-design](../f-design/SKILL.md)
(technical choices, full/deep only) and [f-tasks](../f-tasks/SKILL.md).
