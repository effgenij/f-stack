---
name: f-diagnose
description: Diagnose a defect whose cause is unclear: build a red signal, reproduce, test hypotheses, find the root cause and write proposal.md. Use for the bugfix route.
---

# Isolate the cause

Example: /skill:f-diagnose Find out why large exports sometimes stall. No edits.

The task is a defect with expected behavior. Same frame and the same
`proposal.md` artifact as [f-proposal](../f-proposal/SKILL.md), but the question
is "what happens and why". Use [f-explore](../f-explore/SKILL.md) and
[f-search](../f-search/SKILL.md) for missing facts; reuse existing
observations, including negative results. Keep the project read-only. Run
experiments on disposable data and copies. Do not generate large datasets,
touch live systems or install tools without permission.

- **Signal.** First build a command, test or reproducer that fails exactly on
  this symptom. If no signal can be built, record the attempts and ask for
  access or instrumentation instead of guessing the cause.
- **Reproduce and minimize.** Confirm the symptom several times, then remove
  inputs and steps one at a time.
- **Hypotheses.** Write 3–5 ranked testable causes with a prediction. Change
  one variable at a time; one probe per hypothesis.
- **Root cause.** Follow the data to its source; fix the source, not the place
  the symptom shows. After three failed attempts, stop and discuss with the
  owner instead of a fourth attempt.
- **Honesty.** For a non-reproducible or external failure, record which checks
  were made and do not call it fixed. Unknown risk is not low risk.

Result: `proposal.md` — cause (or "not established"), evidence
(command → output), minimized reproducer, hypotheses and how each was refuted,
boundaries and the check.

Call [f-glossary](../f-glossary/SKILL.md) for an undefined term,
[f-adr](../f-adr/SKILL.md) when the cause needs a decision so it does not
recur, and [f-doubt](../f-doubt/SKILL.md) to challenge a conclusion. After
diagnosis, continue with [f-spec](../f-spec/SKILL.md) and
[f-tasks](../f-tasks/SKILL.md); a known cause can go straight to a local fix in
[f-implement](../f-implement/SKILL.md).
