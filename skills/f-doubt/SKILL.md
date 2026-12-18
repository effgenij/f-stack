---
name: f-doubt
description: Have a risky decision or conclusion challenged by a fresh reviewer before acting on it. Use on a branching decision, a non-obvious claim or an irreversible step.
---

# Try to refute the decision

Example: /skill:f-doubt Challenge the decision to cache the header row per file.

- State the claim in two or three lines: what is asserted, and why an error
  would be costly. Do not ask for a check of a vague impression.
- Give a fresh reviewer (a subagent or a new session) the artifact and its
  contract only — not your reasoning, not your conclusion. Ask adversarially:
  find violations, hidden assumptions, boundary cases and shared state.
- Do not judge by the reviewer's opinion. Re-read the artifact and classify
  each finding: wrong contract, real bug, accepted trade-off, or noise.
- Stop when only trivial or already-handled points remain, or after three
  rounds escalate to the owner. If the artifact is too large, split it rather
  than raising the round limit.
- The reviewer is not the final judge; the owner still decides. A finding
  that changes the contract goes back to [f-proposal](../f-proposal/SKILL.md).
