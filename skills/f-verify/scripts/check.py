"""Run one authorized command without a shell and retain its output in a private log."""

import argparse
import json
import subprocess
import sys
import tempfile
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    command = args.command[1:] if args.command[:1] == ["--"] else args.command
    if not command:
        parser.error("expected a command after --")
    start = time.monotonic()
    started = True
    with tempfile.NamedTemporaryFile(prefix="eff-verify-", suffix=".log", delete=False) as log:
        try:
            result = subprocess.run(command, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT,
                                    check=False)
            code = result.returncode if result.returncode >= 0 else 128 - result.returncode
        except OSError as error:
            started = False
            code = 127 if isinstance(error, FileNotFoundError) else 126
            log.write(str(error).encode(errors="replace"))
    print(json.dumps({"started": started, "exit_code": code, "log": log.name,
                      "duration_ms": round((time.monotonic() - start) * 1000)}))
    return code


if __name__ == "__main__":
    sys.exit(main())
