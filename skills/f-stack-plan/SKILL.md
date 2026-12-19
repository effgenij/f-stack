---
name: f-stack-plan
description: Plan a lite or full OpenSpec change with the Orca Ensemble team f-stack-plan in a separate meta-repo worktree. Use only when the user explicitly asks for Ensemble planning; Apply stays separate.
---

# Plan a change with Orca Ensemble

Example: /skill:f-stack-plan Plan change add-status-filter (full) through
Ensemble.

## Start (initiator session)

Use this section only when the user explicitly asked for Ensemble planning and
the schema is `lite` or `full`. `task` and `bugfix` plan in a normal session.
Apply is a separate stage: Pi subagents by default, or the optional
`f-stack-apply` Ensemble backend by explicit choice.

1. Check availability: `orca`, `agent-team`, `orca-ensemble` and the installed
   `f-stack-plan` team template in the meta repository
   (`.agents/teams/f-stack-plan.team.json`). You can reuse the `detect` command
   from `skills/f-apply/scripts/ensemble.py`, installed next to this skill for
   the CLI and socket checks, but check the template file explicitly: `detect`
   does not cover it. If a part is missing, name it and stay in a normal
   planning session; if the user requires Ensemble, stop.
2. Agree with the user on the schema (`lite` or `full`) and the change id/slug
   (short kebab-case). Do not write planning artifacts or code yet beyond what
   the user already authorized.
3. Using the `orca-cli` skill, create a separate meta-repository worktree:
   `orca worktree create --name <slug> --json` (pass `--repo` or `--project`
   only when Orca needs disambiguation; use `--no-parent` for independent
   top-level work). Read the worktree path from the JSON result.
4. Start the plan team in that worktree:
   `orca-ensemble start <worktree-path> --team f-stack-plan --mode team "<change id, schema, goal; follow the Lead section of the f-stack-plan skill>" --json`
   If this Orca version cannot start from an existing worktree path, use
   `orca-ensemble start <meta-repo> --team f-stack-plan --mode team --worktree <slug> --json`.
   Report the lead id and stop: the lead owns the conversation with the user.
5. Do not work around a missing worktree by writing planning artifacts in the
   main meta checkout or in a product repository.

## Lead (inside the team session)

You are the lead of the `f-stack-plan` team (Pi). Use the team tools from
`agent-team`. Never confirm the brief for the user and never enable
`autoApprove`. Read the change id, schema and goal from the start request.

1. **Intake and brief.** Restate the request, confirm that the schema is `lite`
   or `full`, and record the brief and task plan (explorer facts, numbered
   options, writer artifacts, doubt review). After the user chooses the schema
   and id and confirms the brief (or explicitly says "оформи change"), create
   the change with `openspec new change <id> --schema <schema> --goal <summary>`
   in this worktree. Confirmation of the brief authorizes planning artifacts
   only, not Apply.
2. **Explore and decisions.** Assign `explorer` to collect verified facts,
   affected consumers, constraints, unknowns and check seams with links. Talk
   to the user yourself: facts come from the agent, owner decisions are
   numbered recommendations ordered by impact (lplan style) with lettered
   alternatives; run grilling only on the contested branch, following
   `f-proposal`. Do not re-ask settled decisions or what facts can answer.
   Record glossary and ADR links through `f-glossary` and `f-adr` when needed.
3. **Artifacts.** Assign `writer` one stage at a time: `proposal.md`, then
   `specs/**/*.md`, then `design.md` (`full` only), then `tasks.md`, following
   `f-proposal`, `f-spec`, `f-design` and `f-tasks` with the change schema
   instructions and the agreed decisions. The writer writes
   only under `openspec/changes/<id>/` of this worktree, keeps tests and
   relevant docs in tasks, includes requirement links, dependencies and
   verification, leaves new tasks unchecked and never invents new trade-offs or
   boundaries. The project team file may pin a strong model from another
   provider for `doubt`.
4. **Doubt loop.** Have `doubt` review the artifact and its contract
   (requirements, agreed decisions, ADR/glossary links) without your reasoning
   or the author's rationale: violations, hidden assumptions, boundary cases,
   shared state. Classify its findings yourself (wrong contract, real bug,
   accepted trade-off, noise). Real findings go back to the same `writer`
   (context kept); a finding that changes the contract or boundaries returns
   to the user in `f-proposal`. At most three automatic doubt rounds, then ask
   the owner. The built-in team review round and doubt are draft checks, never
   approval.
5. **Check before showing.** Validate the artifacts with
   `openspec status --change <id> --json` and `openspec validate <id> --strict`
   and check that every `tasks.md` item has an observable result, requirement
   link, dependencies and a check. Confirm no product repository was modified.
6. **Final plan.** Show tasks, dependencies, affected repositories, checks and
   exclusions, and report open gaps. Stop and wait for explicit Apply
   ("реализуй"). Never edit product code, commit, push, create MRs, merge,
   archive or write to a tracker in this team; Apply is a separate stage.

## Boundaries

- Plan only: no product code changes, commits, pushes, MRs, merges, archive or
  tracker writes; do not run Apply tasks.
- Artifacts live in `openspec/changes/<id>/` of this meta worktree; adjacent
  changes use separate worktrees.
- Do not create a second state journal; OpenSpec artifacts and the team
  report/board (telemetry) are enough.
- Members work in the lead's checkout: only `writer` edits artifacts,
  `explorer` and `doubt` are read-only, and the lead checks the diff before
  the final plan.
