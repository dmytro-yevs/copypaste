#!/usr/bin/env python3
"""Run every tracked script test suite, so a new test file can never be orphaned.

Each directory holding `test_*.py` files is discovered as its own suite and
every `*.test.sh` self-test runs with bash. A directory another CI job owns is
named with --skip and must still hold tests, so a stale skip fails too.
"""

import argparse
from pathlib import Path, PurePosixPath
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def suites(paths, skip):
    """Return the unittest directories and shell self-tests among tracked paths."""
    directories = sorted({str(PurePosixPath(path).parent) for path in paths
                          if PurePosixPath(path).name.startswith("test_") and path.endswith(".py")})
    stale = sorted(set(skip) - set(directories))
    if stale:
        raise ValueError(f"skipped directories hold no tests: {', '.join(stale)}")
    shell = sorted(path for path in paths if path.endswith(".test.sh"))
    return [directory for directory in directories if directory not in skip], shell


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip", action="append", default=[], help="a test directory another job runs")
    args = parser.parse_args()
    paths = subprocess.check_output(["git", "ls-files", "-z", "--", "*test_*.py", "*.test.sh"],
                                    cwd=ROOT).decode("utf-8").split("\0")[:-1]
    directories, shell = suites(paths, args.skip)
    failed = []
    for directory in directories:
        print(f"::group::unittest {directory}", flush=True)
        command = [sys.executable, "-m", "unittest", "discover", "-s", directory, "-p", "test_*.py", "-v"]
        if subprocess.run(command, cwd=ROOT, check=False).returncode != 0:
            failed.append(directory)
        print("::endgroup::", flush=True)
    for script in shell:
        print(f"::group::{script}", flush=True)
        if subprocess.run(["bash", script], cwd=ROOT, check=False).returncode != 0:
            failed.append(script)
        print("::endgroup::", flush=True)
    if failed:
        print(f"failed script suites: {', '.join(failed)}", file=sys.stderr)
        return 1
    print(f"{len(directories)} unittest directories and {len(shell)} shell self-tests passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
