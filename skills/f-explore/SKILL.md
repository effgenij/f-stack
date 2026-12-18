---
name: f-explore
description: Investigate current behavior, consumers and constraints without edits before f-proposal or f-diagnose. Use when facts about the project are missing or stale.
---

# Investigate without changing the project

Example: /skill:f-explore Why does exporting an empty list crash?

- Identify the user's intent, project rules, current revision and pending edits.
  Read relevant requirements, tests, ADRs and open changes if available.
  Do not initialize OpenSpec or write a report into the project.
- Use [f-search](../f-search/SKILL.md) for the mechanics of finding code,
  references and architecture. Use it before drawing conclusions about scope.
- For feature planning, map existing behavior, affected consumers, constraints,
  unknowns and verification options. Return to the caller without diagnosing
  a bug or changing files. For a defect, continue below.
- Compare the symptom with expected behavior. Cite the source of that
  expectation, not just what the code does today.
- Trace the data flow, form a hypothesis and test it. Reproduce the symptom
  with isolated temporary data, avoiding side effects in the project and
  external systems. If you cannot reproduce it safely, explain the gap.
  Do not edit project files.
- Separate facts backed by references from assumptions. Report the cause,
  the scope of the risk, how to verify the result and what remains unknown.
  Unknown risk is not low risk.

If the fix requires changing a contract or touching another repository, stop
before editing, explain the impact and ask the user to approve the new scope.
Otherwise return your findings to the calling skill. When invoked directly,
stop here.
