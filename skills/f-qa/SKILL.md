---
name: f-qa
description: Verify a change on the real backend in a separate session: build the product, deploy through Orca, exercise changed scenarios. Outside OpenSpec schemas.
---

# Check against the real backend

Example: /skill:f-qa Verify the status filter on the deployed product.

A separate session, after the backend changes this change depends on are merged
or deployed. Do not edit product code here without a new authorization.

1. Build the product; if it cannot build, record the blocker and stop.
2. Deploy through Orca to the product environment, connect to the real backend.
3. Exercise the changed scenarios from `specs` (and `design.md` Verification)
   against real data. Record commands, observations and results.
4. Report each scenario with status (`PASS / FAIL / BLOCKED`), the evidence and
   what was not checked. A failed scenario does not mean the change is broken
   in isolation: say what was observed.
5. **Follow-up after QA.** Keep the change open until QA passes and it is
   merged. A defect in the change's behavior is fixed in the same change: add
   a task to `tasks.md`, run `f-apply`/`f-verify`/`f-review`, then repeat QA.
   A new or changed requirement is a new change; close the current one as is
   and link them.
