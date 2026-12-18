#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
install_feature() { HOME="$tmp/home" sh "$root/install-skills.sh" . --with-schemas "$@"; }
if install_feature; then exit 1; fi
[[ ! -e openspec && ! -e .agents ]]
mkdir -p openspec/schemas/full/templates
printf 'schema: spec-driven\n' > openspec/config.yaml
echo custom > openspec/schemas/full/schema.yaml
if install_feature; then exit 1; fi
grep -qx custom openspec/schemas/full/schema.yaml
[[ ! -e .agents && ! -e openspec/schemas/lite ]]
rm -r openspec/schemas/full
install_feature
install_feature
echo edited > openspec/schemas/full/templates/design.md
echo mine > openspec/schemas/lite/schema.yaml
mkdir -p openspec/changes/ongoing
echo untouched > openspec/changes/ongoing/tasks.md
install_feature --update
backups=("$tmp/home"/.local/state/effstack/backups/*)
[[ ${#backups[@]} == 1 ]]
grep -qx edited "${backups[0]}/openspec/schemas/full/templates/design.md"
grep -qx mine "${backups[0]}/openspec/schemas/lite/schema.yaml"
grep -qx untouched openspec/changes/ongoing/tasks.md
grep -qx 'schema: spec-driven' openspec/config.yaml
for schema in lite full; do
  openspec schema validate "$schema"
  id="demo-$schema"
  openspec new change "$id" --schema "$schema" >/dev/null
  dir="openspec/changes/$id"
  openspec instructions proposal --change "$id" --json | grep 'f-proposal' >/dev/null
  printf '# Proposal\n\n## Why\n\nSupport an optional status filter for the list.\n' > "$dir/proposal.md"
  mkdir -p "$dir/specs/status-filter"
  cat > "$dir/specs/status-filter/spec.md" <<'SPEC'
## Purpose

Let users restrict the visible list to items with a selected status.

## ADDED Requirements

### Requirement: Filter items

The list SHALL show only matching items when a status is selected.

#### Scenario: Active filter

- **WHEN** the user selects active
- **THEN** only active items remain
SPEC
  if [[ $schema == full ]]; then
    openspec status --change "$id" --json | node -e '
      const a = JSON.parse(require("fs").readFileSync(0)).artifacts;
      if (a.find(x => x.id === "tasks").status !== "blocked") process.exit(1)'
    openspec instructions design --change "$id" --json | grep 'f-design' >/dev/null
    openspec instructions design --change "$id" --json | grep 'Verification' >/dev/null
    echo '# Design' > "$dir/design.md"
  fi
  openspec instructions tasks --change "$id" --json | grep 'f-tasks' >/dev/null
  echo '- [ ] 1.1 Filter items and verify active results' > "$dir/tasks.md"
  openspec validate "$id" --strict
  openspec instructions apply --change "$id" --json | node -e '
    const a = JSON.parse(require("fs").readFileSync(0));
    const skills = ["f-apply", "f-implement", "f-tdd", "f-verify", "f-review"];
    if (a.state !== "ready" || a.progress.remaining !== 1 ||
        !skills.every(name => a.instruction.includes(name))) process.exit(1)'
done

# Escalate before writing tasks. Keep the existing proposal and delta.
id=demo-lite
dir="openspec/changes/$id"
rm "$dir/tasks.md"
node -e '
  const fs = require("fs"), p = process.argv[1];
  fs.writeFileSync(p, fs.readFileSync(p, "utf8").replace(/^schema: lite$/m, "schema: full"))' "$dir/.openspec.yaml"
openspec status --change "$id" --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (a.schemaName !== "full" || state.proposal !== "done" || state.specs !== "done" ||
      state.design !== "ready" || state.tasks !== "blocked") process.exit(1)'
grep -qx 'schema: spec-driven' openspec/config.yaml

# task: tasks, then code-review after apply.
openspec schema validate task
openspec new change demo-task --schema task >/dev/null
openspec status --change demo-task --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (a.schemaName !== "task" || a.artifacts.length !== 2 ||
      state.tasks !== "ready" || state["code-review"] !== "blocked") process.exit(1)'
openspec instructions tasks --change demo-task --json | grep 'f-tasks' >/dev/null
echo '- [ ] 1.1 Fix the label and verify it' > openspec/changes/demo-task/tasks.md
openspec instructions apply --change demo-task --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  if (a.state !== "ready") process.exit(1)'
openspec status --change demo-task --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (state["code-review"] !== "ready") process.exit(1)'
openspec validate demo-task --strict

# bugfix: proposal (diagnosis) -> specs -> tasks -> code-review.
openspec schema validate bugfix
openspec new change demo-bugfix --schema bugfix >/dev/null
dir=openspec/changes/demo-bugfix
openspec instructions proposal --change demo-bugfix --json | grep 'f-diagnose' >/dev/null
echo '# Proposal' > "$dir/proposal.md"
openspec instructions specs --change demo-bugfix --json >/dev/null
mkdir -p "$dir/specs/export"
cat > "$dir/specs/export/spec.md" <<'SPEC'
## Purpose

Restore the expected export behavior for an empty list.

## ADDED Requirements

### Requirement: Empty export

The exporter SHALL write only the header row for an empty list.

#### Scenario: Empty list

- **WHEN** the list is empty
- **THEN** the file contains only the header row
SPEC
openspec instructions tasks --change demo-bugfix --json >/dev/null
echo '- [ ] 1.1 Add a failing export test and verify it fails for the defect' > "$dir/tasks.md"
openspec status --change demo-bugfix --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (state.proposal !== "done" || state.specs !== "done" || state.tasks !== "done" ||
      state["code-review"] !== "ready") process.exit(1)'
openspec instructions apply --change demo-bugfix --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  if (a.state !== "ready") process.exit(1)'
openspec validate demo-bugfix --strict

# deep: proposal -> specs -> design -> plan -> plan-review -> tasks -> code-review.
openspec schema validate deep
openspec new change demo-deep --schema deep >/dev/null
dir=openspec/changes/demo-deep
openspec instructions proposal --change demo-deep --json | grep 'f-proposal' >/dev/null
openspec status --change demo-deep --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (state.proposal !== "ready" || state.specs !== "blocked" ||
      !a.applyRequires.includes("tasks")) process.exit(1)'
echo '# Proposal' > "$dir/proposal.md"
mkdir -p "$dir/specs/export"
cat > "$dir/specs/export/spec.md" <<'SPEC'
## Purpose

Let users restrict the visible list to items with a selected status.

## ADDED Requirements

### Requirement: Filter items

The list SHALL show only matching items when a status is selected.

#### Scenario: Active filter

- **WHEN** the user selects active
- **THEN** only active items remain
SPEC
echo '# Design' > "$dir/design.md"
echo '# Plan' > "$dir/plan.md"
openspec status --change demo-deep --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (state["plan-review"] !== "ready" || state.tasks !== "blocked") process.exit(1)'
echo '# Plan Review' > "$dir/plan-review.md"
echo '- [ ] 1.1 Filter items and verify active results' > "$dir/tasks.md"
openspec status --change demo-deep --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  const state = Object.fromEntries(a.artifacts.map(x => [x.id, x.status]));
  if (state["plan-review"] !== "done" || state.tasks !== "done" ||
      state["code-review"] !== "ready") process.exit(1)'
openspec instructions apply --change demo-deep --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  if (a.state !== "ready") process.exit(1)'
openspec validate demo-deep --strict
echo '# Code Review' > "$dir/code-review.md"
openspec status --change demo-deep --json | node -e '
  const a = JSON.parse(require("fs").readFileSync(0));
  if (a.artifacts.some(x => x.status !== "done")) process.exit(1)'
echo ok
