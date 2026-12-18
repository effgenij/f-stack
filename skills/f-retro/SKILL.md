---
name: f-retro
description: Collect friction and change metrics into docs/retro/ledger.md, or analyze the accumulated ledger and propose process improvements. Outside OpenSpec schemas.
---

# Retro: collect, analyze, improve

Example: /skill:f-retro --collect  or  /skill:f-retro Analyze docs/retro/ledger.md.

Nothing changes in the environment without the owner's consent. Vendor skills
are not edited.

## 1. Note friction (during work)

A short entry at the moment of the event: what happened, when, who noticed
(agent/owner). A fact only, no analysis. Automatic triggers: review round
limit, `BLOCKED` checks, a task returned for rework, Apply stopped on scope
growth, a missed rule, an owner correction, a wrong assumption, a tool failure.

## 2. Collect (`--collect`)

Called from [f-pr](../f-pr/SKILL.md) (the session is still fresh) and before
`openspec archive`. Read the change artifacts (`proposal.md`, `tasks.md`,
`code-review.md`, verify reports) and the friction notes; append one section
to `docs/retro/ledger.md`. Do nothing else; if collection fails, archive and PR
are not blocked, the entry is marked as failed.

Section format:

```markdown
## <change-id> — <date>
- schema:
- tasks:
- review rounds: (n, of them CHANGES_REQUESTED)
- checks: (BLOCKED / skipped)
- QA:
- friction:
```

## 3. Analyze

On request, read the accumulated ledger (including what was just collected) and
propose options for changing the environment. Or analyze one difficult run from
the session data:

1. **Facts.** Only what happened, with a moment: owner correction, missed known
   rule, repeated or cancelled work, wrong assumption, tool failure.
2. **Cause.** Missing rule / rule present but not followed / tooling gap /
   wrong skill advice / one-off.
3. **Fix.** Code and checks first (script, hook, validation, required argument,
   test), then instruction; a new rule only with a date and a receipt.
4. **Verification.** For a reversible change — how to prove it fires
   (`must-trigger`/`must-not-trigger`, canary); mark unchecked honestly.
5. **Report.** One line per item: incident → cause → fix → verification;
   "no change warranted" is a valid outcome. Proposals go to the owner.
