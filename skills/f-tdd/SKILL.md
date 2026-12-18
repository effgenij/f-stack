---
name: f-tdd
description: Use RED/GREEN for a confirmed local defect or an approved feature task. One scenario per cycle, tested through a public interface.
---

# One scenario per cycle

Example: /skill:f-tdd Fix empty-list exports while keeping the header row.

Start with permission to implement and a confirmed behavioral expectation.
For a bug, also require a known cause. If any are missing, use
[f-explore](../f-explore/SKILL.md) without making edits. Follow project rules.
If the user only asked you to check an existing test, report the diagnosis
without changing files.

1. Choose the public interface used in the original scenario. Run existing
   tests to establish a baseline. Extend an existing test or add one
   regression case that checks the outcome, not implementation details. Use an
   independent oracle (spec scenario, contract, recorded output). Isolate
   external effects. Get approval before introducing a new test framework.
2. **RED.** Run the test before changing the implementation. Record the
   command, exit code and expected failure. If the test passes, check the
   input, confirm the intended test ran and verify it can detect the defect.
   A test that cannot start or fails for another reason is not RED. If a fix
   already exists, run the same test on an isolated copy of the original
   revision instead of reverting anyone's work.
3. **GREEN.** Make the smallest change and rerun the same command without
   weakening assertions. Stop if the cause or contract changes. Use
   [f-refactor](../f-refactor/SKILL.md) on this cycle, rerun the test after
   edits, and check related behavior.

**Mocks.** While the project is a frontend, tests run on mocks. A mock is built
from the contract in `specs`/`design`. If the contract lacks data for the mock,
that is a contract gap: surface it to the owner rather than invent it. A mock
must not change or conflict with the contract.

Pass the actual results of both runs to [f-verify](../f-verify/SKILL.md). If
automation is unavailable, describe the alternative check and its limitations.
Do not call it TDD. Do not commit or publish changes.
