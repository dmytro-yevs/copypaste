#!/usr/bin/env python3
"""Summarize an lcov report as Markdown line coverage, overall and per component.

Coverage is reported, never enforced: this exits non-zero only when the report
is missing or unreadable.
"""

import argparse
from collections import defaultdict
from pathlib import Path, PurePosixPath


def component(path, root, depth):
    """Group a source file under its first `depth` directories below `root`."""
    posix = PurePosixPath(Path(path).as_posix())
    try:
        posix = posix.relative_to(PurePosixPath(Path(root).resolve().as_posix()))
    except ValueError:
        pass
    parts = posix.parts[:-1]
    return "/".join(parts[:depth]) or "."


def totals(report, root, depth):
    """Return {component: [found, hit]} from lcov LF/LH records."""
    found_hit = defaultdict(lambda: [0, 0])
    source = None
    for line in report.splitlines():
        if line.startswith("SF:"):
            source = component(line[3:], root, depth)
        elif line.startswith("LF:") and source is not None:
            found_hit[source][0] += int(line[3:])
        elif line.startswith("LH:") and source is not None:
            found_hit[source][1] += int(line[3:])
        elif line == "end_of_record":
            source = None
    return dict(found_hit)


def percent(found, hit):
    return f"{100 * hit / found:.1f}%" if found else "n/a"


def markdown(title, components):
    found = sum(value[0] for value in components.values())
    hit = sum(value[1] for value in components.values())
    rows = [f"### {title}", "", f"Line coverage: **{percent(found, hit)}** ({hit} of {found} lines)", "",
            "| Component | Lines | Covered |", "| --- | ---: | ---: |"]
    rows += [f"| {name} | {values[0]} | {percent(*values)} |" for name, values in sorted(components.items())]
    return "\n".join(rows) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("report", type=Path)
    parser.add_argument("--title", required=True)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--depth", type=int, default=2, help="directories that name a component")
    args = parser.parse_args()
    components = totals(args.report.read_text(encoding="utf-8"), args.root, args.depth)
    if not components:
        raise SystemExit(f"{args.report} holds no line coverage records")
    print(markdown(args.title, components), end="")


if __name__ == "__main__":
    main()
