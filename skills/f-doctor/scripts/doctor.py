"""Check a local f-stack installation. No network unless --updates is requested."""

import argparse
import json
import os
import re
import shutil
import ssl
import sys
from http.client import HTTPException, HTTPSConnection
from importlib import metadata
from pathlib import Path

SKILLS = [
    "f-stack", "f-stack-plan", "f-explore", "f-search", "f-proposal", "f-diagnose", "f-spec",
    "f-design", "f-tasks", "f-apply", "f-implement", "f-tdd", "f-refactor",
    "f-verify", "f-review", "f-pr", "f-qa", "f-retro", "f-adr", "f-glossary",
    "f-doubt", "f-doctor",
]
ROLES = ["coordinator", "explorer", "implementer", "verifier", "debugger", "reviewer"]
HELPERS = (
    "f-doctor/scripts/doctor.py",
    "f-search/scripts/context.py",
    "f-verify/scripts/check.py",
    "f-apply/scripts/ensemble.py",
)
SCHEMAS = ("task", "lite", "full", "bugfix")


def graphify_version():
    executable = shutil.which("graphify")
    if not executable:
        return None
    prefix = Path(executable).resolve().parent.parent
    for directory in prefix.glob("lib/python*/site-packages"):
        for dist in metadata.distributions(path=[str(directory)], name="graphifyy"):
            return dist.version
    return "unknown"


def latest_version(package):
    hosts = {
        "graphify": ("pypi.org", "/pypi/graphifyy/json"),
        "pi-fff": ("registry.npmjs.org", "/@ff-labs%2fpi-fff/latest"),
    }
    host, path = hosts[package]
    connection = HTTPSConnection(host, timeout=4, context=ssl.create_default_context())
    try:
        connection.request("GET", path)
        response = connection.getresponse()
        if response.status != 200:
            return None
        data = json.load(response)
        version = data["info"]["version"] if package == "graphify" else data["version"]
        return version if isinstance(version, str) else None
    except (HTTPException, OSError, ValueError, TypeError, KeyError):
        return None
    finally:
        connection.close()


def version_status(local, latest):
    if not latest or not local:
        return "not checked"
    if not all(re.fullmatch(r"\d+\.\d+\.\d+", v) for v in (local, latest)):
        return "not checked"
    current = tuple(map(int, local.split(".")))
    upstream = tuple(map(int, latest.split(".")))
    return f"available: {latest}" if upstream > current else "no newer release"


def fff_version(project):
    agent = Path(os.environ.get("PI_CODING_AGENT_DIR", Path.home() / ".pi/agent"))
    for base in (project / ".pi", agent):
        for subdir in ("npm/node_modules", "node_modules"):
            try:
                package = base / subdir / "@ff-labs/pi-fff/package.json"
                version = json.loads(package.read_text(encoding="utf-8"))["version"]
                if isinstance(version, str):
                    return version
            except (OSError, ValueError, KeyError, TypeError):
                continue
    return None


def ensemble_status():
    orca = os.environ.get("ORCA_CLI_COMMAND") or ("orca-ide" if sys.platform.startswith("linux") else "orca")
    home = Path(os.environ.get("ORCA_ENSEMBLE_HOME") or Path.home() / ".orca-ensemble")
    socket = home.is_dir() and any(home.glob("*.sock"))
    override = os.environ.get("ORCA_ENSEMBLE_BIN")
    try:
        cli = bool(override and os.path.isfile(override) and os.access(override, os.X_OK)) if override else bool(shutil.which("orca-ensemble"))
    except OSError:
        cli = False
    return {
        "orca": bool(shutil.which(orca)),
        "agent_team": bool(shutil.which("agent-team")),
        "orca_ensemble": cli,
        "socket": socket,
    }


def inspect(project, args):
    skills = project / ".agents/skills"
    missing = [s for s in SKILLS if not (skills / s / "SKILL.md").is_file()]
    helpers = [f for f in HELPERS if not (skills / f).is_file()]
    schemas = project / "openspec/schemas"
    installed = {name: "present" if (schemas / name / "schema.yaml").is_file() else "missing"
                 for name in SCHEMAS}
    profiles = [role for role in ROLES if (project / f".pi/agents/f-{role}.md").is_file()]
    graphify = graphify_version()
    fff = fff_version(project)
    updates = "not checked"
    if args.updates:
        updates = {}
        for package, version in (("graphify", graphify), ("pi-fff", fff)):
            latest = latest_version(package) if version and version != "unknown" else None
            updates[package] = version_status(version, latest)
    tools = {name: bool(shutil.which(name)) for name in ("git", "pi", "openspec", "rg", "graphify", "redmine")}
    orca = os.environ.get("ORCA_CLI_COMMAND") or ("orca-ide" if sys.platform.startswith("linux") else "orca")
    tools["orca"] = bool(shutil.which(orca))
    return {
        "skills": {"found": len(SKILLS) - len(missing), "missing": missing},
        "missing_helpers": helpers,
        "tools_on_path": tools,
        "ensemble": ensemble_status(),
        "schemas": installed,
        "roles_on_disk": profiles,
        "retro_ledger": (project / "docs/retro/ledger.md").is_file(),
        "glossary": (project / "GLOSSARY.md").is_file(),
        "adr_dir": (project / "docs/adr").is_dir(),
        "fff": {"package": fff, "session": args.fff, "fallback": "rg" if tools["rg"] else "host search"},
        "graphify": {"version": graphify, "graph": (project / "graphify-out/graph.json").is_file(),
                     "freshness": "not checked", "fallback": "search and inspect source"},
        "updates": updates,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", nargs="?", type=Path, default=Path.cwd())
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--updates", action="store_true", help="Query PyPI and npm for detected packages")
    parser.add_argument("--fff", choices=("available", "unavailable", "unknown"), default="unknown",
                        help="Session availability observed by the calling agent")
    args = parser.parse_args()
    if not args.project.is_dir():
        parser.error("project directory does not exist")
    report = inspect(args.project.resolve(), args)
    if args.json:
        print(json.dumps(report))
    else:
        for key, value in report.items():
            print(f"{key}: {json.dumps(value)}")
    return 1 if report["skills"]["missing"] or report["missing_helpers"] else 0


if __name__ == "__main__":
    sys.exit(main())
