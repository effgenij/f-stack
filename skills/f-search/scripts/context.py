"""Report a checkout and immediate Git children of Repos/ or repos/."""

import argparse
import json
import subprocess
from pathlib import Path


def describe(directory, home):
    item: dict[str, object] = {
        "root": str(directory.relative_to(home)),
        "graph": "present" if (directory / "graphify-out/graph.json").is_file() else "missing",
    }
    if not (directory / ".git").exists():
        return item
    try:
        result = subprocess.run(
            ["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "status",
             "--porcelain=v2", "--branch", "--untracked-files=normal"],
            cwd=directory, capture_output=True, timeout=10, check=True,
        )
    except (OSError, subprocess.SubprocessError):
        item["git"] = "unknown"
        return item
    lines = result.stdout.decode(errors="replace").splitlines()
    headers = {line.split()[1]: line.split(maxsplit=2)[2] for line in lines if line.startswith("# branch.")}
    item.update(branch=headers.get("branch.head"), revision=headers.get("branch.oid"),
                dirty=any(not line.startswith("# ") for line in lines))
    return item


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", nargs="?", type=Path, default=Path.cwd())
    args = parser.parse_args()
    home = args.project.resolve()
    if not home.is_dir():
        parser.error("project directory does not exist")
    repos = []
    skipped = []
    # Use actual directory names so case-insensitive filesystems don't report duplicates.
    for parent in sorted(home.iterdir()):
        if parent.name not in ("Repos", "repos"):
            continue
        if parent.is_symlink() or not parent.is_dir():
            skipped.append(parent.name)
            continue
        for child in sorted(parent.iterdir()):
            if child.is_symlink():
                skipped.append(str(child.relative_to(home)))
            elif (child / ".git").exists():
                repos.append(describe(child, home))
    print(json.dumps({"project": describe(home, home), "repositories": repos, "skipped": skipped}))


if __name__ == "__main__":
    main()
