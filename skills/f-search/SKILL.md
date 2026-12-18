---
name: f-search
description: Find files, symbols, callers and architecture in the project using FFF, Graphify and ripgrep. Use when f-explore, f-proposal, f-diagnose or f-review need a fact from the codebase.
---

# Find facts in the project

Example: /skill:f-search Where is the CSV header list built, and who reads it?

Resolve the helper relative to this skill directory. Keep searches read-only.

1. When the scope is unclear or spans repositories, run
   `python3 <skill-dir>/scripts/context.py .` from the planning root for a
   compact inventory: Git state, worktree and `graphify-out` presence for the
   root and immediate children of `Repos/` or `repos/`. Without Python, check
   each root with Git directly.
2. Prefer FFF session tools. Use `fffind` for paths, `ffgrep` for text and
   `definitions_only` for possible declarations. Batch literal alternatives
   with `fff-multi-grep` when available. Check paginated results, exclusions
   and fuzzy match notices. Search each relevant checkout explicitly.
3. For architecture questions, query a trusted existing graph:
   `graphify query 'term' --graph graphify-out/graph.json --budget 1200`.
   For ambiguous paths, query the product graphs separately. A merged graph
   preserves origins but does not prove a cross-service call: confirm both
   sides in current source, tests and contracts. If graph data is absent,
   stale or incompatible, proceed with direct search.
4. Without FFF, use `rg --files` and `rg -n -F -- 'term'` in each relevant
   checkout, or the host search tool.

Do not build, update, merge or upload graphs during read-only work. A graph
miss, a truncated page or an unsearched root does not establish absence.
Return per-repository evidence, exclusions and gaps. Do not draw conclusions
from a single match.
