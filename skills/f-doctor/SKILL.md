---
name: f-doctor
description: Check an f-stack project installation, host capabilities, optional role profiles, search tools, Graphify data and retro/glossary/ADR files. Use for setup diagnostics or explicit update checks.
---

# Diagnose the selected project

Example: /skill:f-doctor Check this home repo offline.

Run from the project root. Resolve the helper relative to this skill directory.

1. Inspect the current tool list. Pass `--fff available` if both FFF search tools
   are exposed, including confirmed override names. Pass `--fff unavailable` only
   if confirmed absent. Otherwise omit it. A package on disk proves neither.
2. Run `python3 <skill-dir>/scripts/doctor.py . --json` with that observation.
   Add `--updates` only if the user requests registry checks. It contacts PyPI
   for graphifyy and npm for pi-fff. Report unavailable or uncertain versions
   as unchecked. Never install, update, rebuild a graph or edit project files.
3. Distinguish missing required skill files from optional capabilities. If Python
   is absent, report the helper as unavailable and inspect files manually.
   For schemas, validate installed ones with `openspec schema validate task`,
   `lite`, `full`, `deep` and `bugfix`. For delegation compare the profiles with
   the host's available agent types and permitted models. Do not start workers or
   claim that authentication, model access or graph freshness was verified
   from file presence.
4. Also check the project's memory files: `docs/retro/ledger.md`, `GLOSSARY.md`,
   `docs/adr/`. Missing ones are fine; report only whether they exist.

Return only relevant findings, affected workflows, and a concrete fallback or
next check. A missing graph, role profile or ledger alone does not block local work.
