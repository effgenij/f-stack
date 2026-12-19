#!/usr/bin/env python3
"""Deterministic bridge between an OpenSpec change and Orca Ensemble.

Reads the change artifacts (tasks.md, proposal.md, design.md, specs) and the
Ensemble CLI/JSON report. It never writes files: tasks.md stays owned by
OpenSpec and the coordinator marks tasks only after f-verify and f-review.

Exit codes: 0 ok, 2 usage/input error, 3 BLOCKED (Orca or CLI unavailable),
4 task mapping mismatch.
"""

import argparse
import json
import os
import platform
import re
import shutil
import subprocess
import sys
from pathlib import Path

EXIT_OK = 0
EXIT_USAGE = 2
EXIT_BLOCKED = 3
EXIT_MISMATCH = 4

TASK_RE = re.compile(r"^\s*-\s*\[( |x|X)\]\s+(.+?)\s*$")
NUMBER_RE = re.compile(r"^(\d+(?:\.\d+)*)\.?\s+(.*)$")
KEY_RE = re.compile(r"\[(T[0-9A-Za-z.#-]+)\]")
BARE_KEY_RE = re.compile(r"(?<![A-Za-z0-9])(T(?:\d+(?:\.\d+)*|#\d+))\b")
DEPS_RE = re.compile(r"Зависимости:\s*(.+?)(?=(?:\.\s*(?:Требование|Проверка|Зависимости):)|$)")
DEP_NUMBER_RE = re.compile(r"(\d+(?:\.\d+)*)")


class BridgeError(Exception):
    def __init__(self, code, message, payload=None):
        super().__init__(message)
        self.code = code
        self.payload = payload or {}


def blocked(reason):
    return BridgeError(EXIT_BLOCKED, reason, {"blocked": True, "reason": reason})


def project_path(value):
    return Path(value).resolve()


def change_dir(project, change):
    path = project / "openspec" / "changes" / change
    if not path.is_dir():
        raise BridgeError(EXIT_USAGE, f"change not found: {path}")
    return path


def read_schema(cdir):
    meta = cdir / ".openspec.yaml"
    if not meta.is_file():
        return None
    for line in meta.read_text(encoding="utf-8").splitlines():
        match = re.match(r"^schema:\s*(\S+)", line)
        if match:
            return match.group(1)
    return None


def parse_tasks(markdown):
    tasks = []
    index = 0
    for line in markdown.splitlines():
        match = TASK_RE.match(line)
        if not match:
            continue
        index += 1
        text = match.group(2)
        numbered = NUMBER_RE.match(text)
        if numbered:
            number, title = numbered.group(1), numbered.group(2)
            key = f"T{number}"
        else:
            number, title = None, text
            key = f"T#{index}"
        deps = []
        deps_match = DEPS_RE.search(text)
        if deps_match:
            raw = deps_match.group(1).strip().lower()
            if raw and not raw.startswith("нет"):
                deps = [f"T{num}" for num in DEP_NUMBER_RE.findall(deps_match.group(1))]
        tasks.append({
            "key": key,
            "number": number,
            "title": title,
            "line": text,
            "checked": match.group(1).lower() == "x",
            "deps": deps,
        })
    return tasks


def plan(project, change):
    cdir = change_dir(project, change)
    tasks_file = cdir / "tasks.md"
    if not tasks_file.is_file():
        raise BridgeError(EXIT_USAGE, f"tasks.md not found in {cdir}")
    return {
        "change": change,
        "schema": read_schema(cdir),
        "tasks": parse_tasks(tasks_file.read_text(encoding="utf-8")),
    }


def artifacts_of(project, cdir, change):
    files = []
    for name in ("proposal.md", "design.md", "tasks.md"):
        if (cdir / name).is_file():
            files.append(f"openspec/changes/{change}/{name}")
    spec_root = cdir / "specs"
    if spec_root.is_dir():
        for path in sorted(spec_root.rglob("*.md")):
            files.append(str(path.relative_to(project)).replace(os.sep, "/"))
    return files


def goal_of(cdir):
    meta = cdir / ".openspec.yaml"
    if not meta.is_file():
        return None
    lines = meta.read_text(encoding="utf-8").splitlines()
    for index, line in enumerate(lines):
        match = re.match(r"^goal:\s*(.*)$", line)
        if not match:
            continue
        parts = [match.group(1).strip()]
        for follow in lines[index + 1:]:
            if follow.startswith((" ", "\t")) and follow.strip():
                parts.append(follow.strip())
            else:
                break
        goal = " ".join(part for part in parts if part).strip()
        return goal or None
    return None


def build_brief(project, change, task_key=None):
    data = plan(project, change)
    cdir = project / "openspec" / "changes" / change
    artifacts = artifacts_of(project, cdir, change)
    goal = goal_of(cdir)
    tasks = data["tasks"]
    target = None
    if task_key:
        matches = [task for task in tasks if task["key"] == task_key]
        if len(matches) != 1:
            raise BridgeError(EXIT_USAGE, f"task {task_key} not found in tasks.md of {change}")
        target = matches[0]

    lines = [f"# Apply brief — change {change}", ""]
    if goal:
        lines.append(f"Goal: {goal}")
        lines.append("")
    lines.append("Change artifacts (read them by reference; do not wait for a retelling):")
    for artifact in artifacts:
        lines.append(f"- {artifact}")
    lines.append("")
    lines.append("OpenSpec owns the plan and progress: tasks.md is updated only by the coordinator,")
    lines.append("after f-verify and an approved f-review of that task's version.")
    lines.append("")

    if target:
        deps = ", ".join(target["deps"]) if target["deps"] else "none"
        lines.extend([
            f"Task: {target['key']} — {target['title']}",
            f"Dependencies: {deps}",
            "Task line from tasks.md:",
            f"- [{'x' if target['checked'] else ' '}] {target['line']}",
            "",
        ])
    else:
        lines.append("Tasks (from tasks.md):")
        for task in tasks:
            marker = "x" if task["checked"] else " "
            lines.append(f"- [{marker}] {task['key']} — {task['title']}")
        lines.append("")

    lines.extend([
        "Boundaries:",
        "- Work only on the task (or tasks) above; a scope change, contract change or new repository is a stop: report it to the coordinator.",
        "- Return PASS / ISSUES / BLOCKED with the exact diff, commands run and blockers.",
        "- Do not edit OpenSpec artifacts or mark tasks.md.",
        "- Do not commit, push, create MRs, merge, archive the change or write to a tracker.",
        "",
    ])
    return {
        "change": change,
        "task": target["key"] if target else None,
        "artifacts": artifacts,
        "brief": "\n".join(lines),
    }


def ensemble_home():
    return Path(os.environ.get("ORCA_ENSEMBLE_HOME") or Path.home() / ".orca-ensemble")


def ensemble_bin():
    override = os.environ.get("ORCA_ENSEMBLE_BIN")
    if override:
        try:
            return override if os.path.isfile(override) and os.access(override, os.X_OK) else None
        except OSError:
            return None
    return shutil.which("orca-ensemble")


def detect(project):
    orca_name = os.environ.get("ORCA_CLI_COMMAND") or (
        "orca-ide" if platform.system() == "Linux" else "orca"
    )
    home = ensemble_home()
    socket_ok = home.is_dir() and any(home.glob("*.sock"))
    result = {
        "ok": False,
        "project": str(project),
        "orca": bool(shutil.which(orca_name)),
        "agent_team": bool(shutil.which("agent-team")),
        "orca_ensemble": bool(ensemble_bin()),
        "socket": socket_ok,
    }
    reasons = [name for name in ("orca", "agent_team", "orca_ensemble", "socket") if not result[name]]
    result["ok"] = not reasons
    if reasons:
        result["reason"] = "missing: " + ", ".join(reasons)
    return result


def call_orca_ensemble(args, timeout=60):
    binary = ensemble_bin()
    if not binary:
        raise blocked(
            "orca-ensemble command not found: install it from Orca's command palette "
            "(Ensemble: Install the orca-ensemble command)"
        )
    try:
        proc = subprocess.run(
            [binary] + args + ["--json"],
            capture_output=True,
            text=True,
            timeout=timeout,
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise blocked(f"orca-ensemble {' '.join(args)} failed: {error}") from error
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout or "").strip()
        raise blocked(
            f"orca-ensemble {' '.join(args)} exited {proc.returncode}"
            + (f": {detail}" if detail else "")
        )
    try:
        return json.loads(proc.stdout)
    except json.JSONDecodeError as error:
        raise blocked(f"orca-ensemble returned invalid JSON: {error}") from error


def extract_key(text):
    value = text or ""
    match = KEY_RE.search(value)
    if match:
        return match.group(1)
    bare = BARE_KEY_RE.search(value)
    return bare.group(1) if bare else None


def report(session):
    data = call_orca_ensemble(["report", session])
    if not data.get("ok") or not isinstance(data.get("run"), dict):
        reason = data.get("error") or "orca-ensemble report returned no run"
        raise blocked(str(reason))
    run = data["run"]
    tasks = []
    for task in run.get("tasks") or []:
        tasks.append({
            "key": extract_key(task.get("title", "")) or extract_key(task.get("detail", "")),
            "ensembleTaskId": task.get("id"),
            "title": task.get("title"),
            "state": task.get("state"),
            "member": task.get("ownerTitle"),
            "result": task.get("result") or "",
        })
    members = [
        {
            "role": member.get("role"),
            "title": member.get("title"),
            "state": member.get("state"),
            "result": member.get("result") or "",
        }
        for member in run.get("members") or []
    ]
    pending = False
    mode = run.get("mode")
    try:
        status = call_orca_ensemble(["status", session], timeout=30)
        view = status.get("session") or {}
        brief = view.get("pendingBrief")
        pending = bool(brief and not brief.get("confirmed"))
        mode = view.get("effective") or mode
    except BridgeError:
        pass
    return {
        "session": session,
        "mode": mode,
        "pendingConfirm": pending,
        "tasks": tasks,
        "members": members,
    }


def build_delegate(project, change, task_key, role):
    data = plan(project, change)
    matches = [task for task in data["tasks"] if task["key"] == task_key]
    if len(matches) != 1:
        raise BridgeError(EXIT_USAGE, f"task {task_key} not found in tasks.md of {change}")
    task = matches[0]
    brief = build_brief(project, change, task_key)["brief"]
    packet = f"[{task['key']}] {task['title']}\n\n{brief}"
    payload = {
        "title": f"f-stack apply {change}: [{task['key']}] {task['title']}",
        "tasks": [{"role": role, "task": packet}],
    }
    return task, payload


def sync(project, change, session):
    data = plan(project, change)
    report_data = report(session)
    plan_keys = {task["key"] for task in data["tasks"]}
    by_key = {}
    mismatch = []
    for entry in report_data["tasks"]:
        key = entry["key"]
        if not key:
            mismatch.append({
                "ensembleTaskId": entry["ensembleTaskId"],
                "title": entry["title"],
                "reason": "report task has no [T<key>] marker",
            })
            continue
        if key not in plan_keys:
            mismatch.append({
                "key": key,
                "ensembleTaskId": entry["ensembleTaskId"],
                "reason": "task is not in tasks.md",
            })
            continue
        by_key.setdefault(key, []).append(entry)
    mapping = []
    for key, entries in by_key.items():
        if len(entries) > 1:
            mismatch.append({
                "key": key,
                "reason": "multiple ensemble tasks match this key",
                "ensembleTaskIds": [entry["ensembleTaskId"] for entry in entries],
            })
            continue
        entry = entries[0]
        mapping.append({
            "key": key,
            "ensembleTaskId": entry["ensembleTaskId"],
            "state": entry["state"],
            "member": entry["member"],
        })
    mapping.sort(key=lambda item: tuple(int(part) for part in re.findall(r"\d+", item["key"])))
    result = {
        "change": change,
        "session": session,
        "mapping": mapping,
        "mismatch": mismatch,
    }
    if mismatch:
        raise BridgeError(EXIT_MISMATCH, "task mapping mismatch", result)
    return result


def parse_args(argv):
    parser = argparse.ArgumentParser(description="Bridge OpenSpec change tasks to Orca Ensemble.")
    sub = parser.add_subparsers(dest="command", required=True)

    def common(p):
        p.add_argument("--project", default=".", help="project root (default: cwd)")
        p.add_argument("--json", action="store_true", help="print JSON")

    p = sub.add_parser("detect", help="report Orca, agent-team, orca-ensemble and socket availability")
    common(p)

    for name in ("plan", "brief"):
        p = sub.add_parser(name, help=f"{name} for an OpenSpec change")
        common(p)
        p.add_argument("--change", required=True)
        if name == "brief":
            p.add_argument("--task", help="task key such as T2 or T2.1")
    p = sub.add_parser("delegate", help="build the agent-team delegate payload for one task (idempotent)")
    common(p)
    p.add_argument("--change", required=True)
    p.add_argument("--task", required=True)
    p.add_argument("--session", help="lead id, required unless --dry-run")
    p.add_argument("--role", default="implementer")
    p.add_argument("--dry-run", action="store_true", help="print the payload without calling Orca")

    p = sub.add_parser("report", help="normalized Ensemble run report")
    common(p)
    p.add_argument("--session", required=True)

    p = sub.add_parser("sync", help="map tasks.md keys to Ensemble tasks")
    common(p)
    p.add_argument("--change", required=True)
    p.add_argument("--session", required=True)
    return parser.parse_args(argv)


def human(name, data):
    if name == "detect":
        lines = [f"{key}: {value}" for key, value in data.items() if key not in ("ok", "reason", "project")]
        if data.get("reason"):
            lines.append(f"reason: {data['reason']}")
        return "\n".join(lines)
    if name == "plan":
        lines = [f"change {data['change']} ({data['schema'] or 'unknown schema'}):"]
        for task in data["tasks"]:
            mark = "x" if task["checked"] else " "
            deps = f" deps: {', '.join(task['deps'])}" if task["deps"] else ""
            lines.append(f"  [{mark}] {task['key']} {task['title']}{deps}")
        return "\n".join(lines)
    if name == "brief":
        return data["brief"]
    if name == "delegate":
        if data.get("duplicate"):
            return f"already delegated: {data['key']} -> {data['ensembleTaskId']}"
        return json.dumps(data["payload"], ensure_ascii=False, indent=2)
    if name == "report":
        lines = [f"session {data['session']} mode {data['mode']} pendingConfirm={str(data['pendingConfirm']).lower()}"]
        for task in data["tasks"]:
            lines.append(f"  {task['ensembleTaskId']} [{task['key'] or '?'}] {task['state']} — {task['title']}")
        return "\n".join(lines)
    if name == "sync":
        lines = [f"change {data['change']} session {data['session']}:"]
        for entry in data["mapping"]:
            lines.append(f"  {entry['key']} -> {entry['ensembleTaskId']} [{entry['state']}]")
        if data["mismatch"]:
            lines.append("mismatch:")
            for entry in data["mismatch"]:
                lines.append(f"  {entry.get('key') or entry.get('ensembleTaskId')}: {entry['reason']}")
        return "\n".join(lines)
    return json.dumps(data, ensure_ascii=False, indent=2)


def emit(args, name, data):
    if name == "brief" and not args.json:
        print(data["brief"])
    elif args.json:
        print(json.dumps(data, ensure_ascii=False, indent=2))
    else:
        print(human(name, data))


def main(argv=None):
    args = parse_args(argv if argv is not None else sys.argv[1:])
    project = project_path(args.project)
    try:
        if args.command == "detect":
            data = detect(project)
        elif args.command == "plan":
            data = plan(project, args.change)
        elif args.command == "brief":
            data = build_brief(project, args.change, args.task)
        elif args.command == "delegate":
            task, payload = build_delegate(project, args.change, args.task, args.role)
            if not args.session and not args.dry_run:
                raise BridgeError(EXIT_USAGE, "--session is required unless --dry-run")
            if args.dry_run:
                data = {"change": args.change, "key": task["key"], "duplicate": False, "dryRun": True, "payload": payload}
            else:
                report_data = report(args.session)
                existing = [entry for entry in report_data["tasks"] if entry["key"] == task["key"]]
                if len(existing) > 1:
                    raise BridgeError(
                        EXIT_MISMATCH,
                        "multiple ensemble tasks match this key",
                        {"change": args.change, "key": task["key"], "duplicate": True, "ensembleTaskIds": [entry["ensembleTaskId"] for entry in existing]},
                    )
                if existing:
                    data = {
                        "change": args.change,
                        "key": task["key"],
                        "duplicate": True,
                        "ensembleTaskId": existing[0]["ensembleTaskId"],
                        "state": existing[0]["state"],
                        "payload": None,
                    }
                else:
                    data = {"change": args.change, "key": task["key"], "duplicate": False, "payload": payload}
        elif args.command == "report":
            data = report(args.session)
        elif args.command == "sync":
            data = sync(project, args.change, args.session)
        else:
            raise BridgeError(EXIT_USAGE, f"unknown command {args.command}")
        emit(args, args.command, data)
        return EXIT_OK
    except BridgeError as error:
        payload = {"ok": False, "error": str(error), **error.payload}
        if args.json:
            print(json.dumps(payload, ensure_ascii=False, indent=2))
        else:
            print(str(error), file=sys.stderr)
        return error.code


if __name__ == "__main__":
    sys.exit(main())
