#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" TMPDIR="$tmp" PYTHONDONTWRITEBYTECODE=1
mkdir -p "$HOME"

# 1. Team template is valid and installed with --with-ensemble.
python3 - "$root/templates/teams/f-stack-apply.team.json" <<'PY'
import json, sys
team = json.load(open(sys.argv[1], encoding="utf-8"))
assert team["version"] == 1
assert team["name"] == "f-stack-apply"
assert team["mode"] in ("auto", "team", "delegation", "swarm", "none")
assert team["autoApprove"] is False
assert team["language"] in ("zh", "en")
assert team["lead"]["agent"] == "pi" and "model" not in team["lead"]
names = {role["name"] for role in team["roles"]}
assert {"implementer", "verifier", "reviewer", "debugger"} <= names
skills = {"implementer": "f-implement", "verifier": "f-verify", "reviewer": "f-review", "debugger": "f-diagnose"}
for role in team["roles"]:
    assert role["folders"] == []
    assert "model" not in role
    text = role["instructions"]
    assert skills[role["name"]] in text, role["name"]
    low = text.lower()
    for word in ("commit", "push", "mr", "merge", "archive", "tracker"):
        assert word in low, (role["name"], word)
assert team["candidates"] == []
PY
python3 - "$root/templates/teams/f-stack-plan.team.json" <<'PY'
import json, sys
team = json.load(open(sys.argv[1], encoding="utf-8"))
assert team["version"] == 1
assert team["name"] == "f-stack-plan"
assert isinstance(team.get("goal"), str) and team["goal"].strip()
assert team["mode"] == "team"
assert team["autoApprove"] is False
assert team["language"] == "en"
assert team["lead"]["agent"] == "pi" and "model" not in team["lead"]
names = {role["name"] for role in team["roles"]}
assert names == {"explorer", "writer", "doubt"}, names
skills = {
    "explorer": ["f-explore", "f-search"],
    "writer": ["f-proposal", "f-spec", "f-design", "f-tasks"],
    "doubt": ["f-doubt", "f-review"],
}
for role in team["roles"]:
    assert role["folders"] == []
    assert "model" not in role
    low = role["instructions"].lower()
    for skill in skills[role["name"]]:
        assert skill in role["instructions"], (role["name"], skill)
    for word in ("commit", "push", "mr", "merge", "archive", "tracker"):
        assert word in low, (role["name"], word)
    assert "pass / issues / blocked" in low, role["name"]
    if role["name"] == "writer":
        assert "do not edit product code" in low
    else:
        assert "do not edit files" in low
assert "own" in next(r for r in team["roles"] if r["name"] == "doubt")["instructions"].lower()
assert team["candidates"] == []
PY
plan_skill="$root/skills/f-stack-plan/SKILL.md"
grep -q 'orca worktree create' "$plan_skill"
grep -q -- '--team f-stack-plan' "$plan_skill"
mkdir -p "$tmp/project"
cd "$tmp/project"
sh "$root/install-skills.sh" . --with-ensemble >/dev/null
test -f .agents/teams/f-stack-apply.team.json
test -f .agents/teams/f-stack-plan.team.json
cmp "$root/templates/teams/f-stack-apply.team.json" .agents/teams/f-stack-apply.team.json
cmp "$root/templates/teams/f-stack-plan.team.json" .agents/teams/f-stack-plan.team.json

# 2. Bridge works on a sample change with a fake Ensemble CLI.
script="$root/skills/f-apply/scripts/ensemble.py"
fixture="$root/test/fixtures/fake-orca-ensemble"
chmod +x "$fixture" 2>/dev/null || true
change=openspec/changes/demo
mkdir -p "$change/specs/core"
cat > "$change/.openspec.yaml" <<'EOF'
schema: full
created: 2026-12-19
goal: Проверить мост Ensemble для Apply
EOF
printf '# Proposal\n\n## Goal\n\nПроверить мост.\n' > "$change/proposal.md"
printf '# Design\n\n## Context\n\nмост.\n' > "$change/design.md"
printf '# Spec Delta\n\n## Purpose\n\nПроверка моста для задач Apply.\n' > "$change/specs/core/spec.md"
cat > "$change/tasks.md" <<'EOF'
# Tasks

## 1. Первая

- [ ] 1.1 Собрать мост. Требование: `apply-gates` — Deterministic Bridge Script. Зависимости: нет. Проверка: echo ok.
- [ ] 1.2 Второй шаг. Требование: `apply-gates` — Fake Ensemble Contract Tests. Зависимости: 1.1. Проверка: echo second.
EOF
before_tasks=$(cat "$change/tasks.md")

python3 "$script" plan --project . --change demo --json > "$tmp/plan1.json"
python3 "$script" plan --project . --change demo --json > "$tmp/plan2.json"
cmp "$tmp/plan1.json" "$tmp/plan2.json"
python3 - "$tmp/plan1.json" <<'PY'
import json, sys
plan = json.load(open(sys.argv[1]))
assert plan["change"] == "demo" and plan["schema"] == "full"
keys = [task["key"] for task in plan["tasks"]]
assert keys == ["T1.1", "T1.2"], keys
assert plan["tasks"][0]["deps"] == []
assert plan["tasks"][1]["deps"] == ["T1.1"]
assert plan["tasks"][0]["checked"] is False
assert plan["tasks"][0]["number"] == "1.1"
PY

python3 "$script" brief --project . --change demo --task T1.2 --json > "$tmp/brief.json"
python3 - "$tmp/brief.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["task"] == "T1.2"
assert "openspec/changes/demo/tasks.md" in data["brief"]
assert "openspec/changes/demo/specs/core/spec.md" in data["brief"]
assert "Dependencies: T1.1" in data["brief"]
assert "Do not commit, push, create MRs, merge, archive" in data["brief"]
assert "T1.2 — Второй шаг" in data["brief"]
PY

# Fake Ensemble report: T1.1 done, T1.2 doing.
mkdir -p "$tmp/ensemble"
cat > "$tmp/ensemble/report.json" <<'EOF'
{
  "ok": true,
  "run": {
    "id": "run-1",
    "mode": "delegation",
    "title": "f-stack apply demo",
    "tasks": [
      {"id": "t1", "title": "[T1.1] Собрать мост.", "state": "done", "ownerTitle": "implementer", "result": "PASS"}
    ],
    "members": [
      {"role": "implementer", "title": "implementer", "state": "done", "result": "PASS"}
    ]
  }
}
EOF
cat > "$tmp/ensemble/status.json" <<'EOF'
{"ok": true, "session": {"effective": "delegation", "pendingBrief": null}}
EOF
export FAKE_ENSEMBLE_DIR="$tmp/ensemble"
export ORCA_ENSEMBLE_BIN="$fixture"

python3 "$script" detect --project . --json > "$tmp/detect.json"
python3 - "$tmp/detect.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["orca_ensemble"] is True
assert "agent_team" in data and "socket" in data and "orca" in data
PY

python3 "$script" delegate --project . --change demo --task T1.1 --session lead-1 --json > "$tmp/dup.json"
python3 - "$tmp/dup.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["duplicate"] is True
assert data["ensembleTaskId"] == "t1"
assert data["payload"] is None
PY

python3 "$script" delegate --project . --change demo --task T1.1 --dry-run --json > "$tmp/dry.json"
python3 - "$tmp/dry.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["dryRun"] is True and data["duplicate"] is False
payload = data["payload"]
assert "[T1.1]" in payload["title"]
assert payload["tasks"][0]["role"] == "implementer"
assert payload["tasks"][0]["task"].startswith("[T1.1] Собрать мост.")
assert "openspec/changes/demo/specs/core/spec.md" in payload["tasks"][0]["task"]
PY

python3 "$script" delegate --project . --change demo --task T1.2 --session lead-1 --json > "$tmp/new.json"
python3 - "$tmp/new.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["duplicate"] is False
assert data["payload"]["tasks"][0]["task"].startswith("[T1.2] Второй шаг.")
PY

python3 "$script" report --project . --session lead-1 --json > "$tmp/report.json"
python3 - "$tmp/report.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["session"] == "lead-1" and data["mode"] == "delegation"
assert data["pendingConfirm"] is False
assert [task["key"] for task in data["tasks"]] == ["T1.1"]
assert data["tasks"][0]["state"] == "done"
assert data["tasks"][0]["ensembleTaskId"] == "t1"
PY

python3 "$script" sync --project . --change demo --session lead-1 --json > "$tmp/sync.json"
python3 - "$tmp/sync.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["mismatch"] == []
assert data["mapping"] == [{"key": "T1.1", "ensembleTaskId": "t1", "state": "done", "member": "implementer"}]
PY

# Sync maps an unbracketed key in a report title (as createRun/delegate titles look).
mkdir -p "$tmp/ensemble-title"
cat > "$tmp/ensemble-title/report.json" <<'EOF'
{
  "ok": true,
  "run": {
    "id": "run-title",
    "mode": "delegation",
    "title": "f-stack apply demo: T1.2 Второй шаг.",
    "tasks": [
      {"id": "t3", "title": "f-stack apply demo: T1.2 Второй шаг.", "state": "done", "ownerTitle": "implementer", "result": "PASS"}
    ],
    "members": []
  }
}
EOF
cp "$tmp/ensemble/status.json" "$tmp/ensemble-title/status.json"
FAKE_ENSEMBLE_DIR="$tmp/ensemble-title" python3 "$script" sync --project . --change demo --session lead-1 --json > "$tmp/sync-title.json"
python3 - "$tmp/sync-title.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["mismatch"] == []
assert data["mapping"] == [{"key": "T1.2", "ensembleTaskId": "t3", "state": "done", "member": "implementer"}]
PY

# Orca unavailable: fake CLI fails -> BLOCKED (3) and tasks.md is untouched.
set +e
FAKE_ENSEMBLE_DOWN=1 python3 "$script" report --project . --session lead-1 --json > "$tmp/blocked.json"
code=$?
set -e
[ "$code" -eq 3 ]
python3 - "$tmp/blocked.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["blocked"] is True and data["error"]
PY

set +e
ORCA_ENSEMBLE_BIN="$tmp/no-such-binary" PATH="/usr/bin:/bin:/usr/sbin:/sbin" python3 "$script" report --project . --session lead-1 --json > "$tmp/missing.json"
code=$?
set -e
[ "$code" -eq 3 ]
python3 - "$tmp/missing.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert data["blocked"] is True
assert "orca-ensemble" in data["error"]
PY

# Mismatch: report has a task that is not in tasks.md and a duplicate key.
mkdir -p "$tmp/ensemble-bad"
cat > "$tmp/ensemble-bad/report.json" <<'EOF'
{
  "ok": true,
  "run": {
    "id": "run-2",
    "mode": "delegation",
    "title": "f-stack apply demo",
    "tasks": [
      {"id": "t9", "title": "[T9.9] Чужая задача", "state": "done", "ownerTitle": "implementer", "result": "PASS"},
      {"id": "t10", "title": "Без метки", "state": "todo", "ownerTitle": null, "result": ""}
    ],
    "members": []
  }
}
EOF
cp "$tmp/ensemble/status.json" "$tmp/ensemble-bad/status.json"
set +e
FAKE_ENSEMBLE_DIR="$tmp/ensemble-bad" python3 "$script" sync --project . --change demo --session lead-1 --json > "$tmp/bad.json"
code=$?
set -e
[ "$code" -eq 4 ]
python3 - "$tmp/bad.json" <<'PY'
import json, sys
data = json.load(open(sys.argv[1]))
assert len(data["mismatch"]) == 2, data["mismatch"]
reasons = " ".join(entry["reason"] for entry in data["mismatch"])
assert "not in tasks.md" in reasons
assert "no [T<key>] marker" in reasons
PY

[ "$(cat "$change/tasks.md")" = "$before_tasks" ]
echo "ensemble bridge: ok"
