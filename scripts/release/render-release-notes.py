#!/usr/bin/env python3
"""Render the shared download table and reject links to missing artifacts.

With --commit, the notes must also have changed since the release tag before
that commit, so a release never repeats the previous one's notes.
"""

import argparse
from pathlib import Path
import re
import subprocess


ROOT = Path(__file__).resolve().parents[2]
NOTES = "packaging/release-notes.md"


def require_new_notes(version: str, commit: str, root: Path = ROOT) -> None:
    def git(*args: str) -> subprocess.CompletedProcess:
        return subprocess.run(["git", *args], cwd=root, capture_output=True, text=True, check=False)

    previous = git("describe", "--tags", "--abbrev=0", "--match", "v[0-9]*.[0-9]*.[0-9]*",
                   "--exclude", f"v{version}", commit)
    if previous.returncode != 0:
        return
    tag = previous.stdout.strip()
    changed = git("diff", "--quiet", tag, commit, "--", NOTES)
    if changed.returncode == 0:
        raise ValueError(f"{NOTES} was not updated since {tag}")
    if changed.returncode != 1:
        raise ValueError(f"could not compare {NOTES} with {tag}")


def render(version: str, repository: str, artifacts: Path) -> str:
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError("release version must be stable SemVer")
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repository):
        raise ValueError("repository must be owner/name")
    base = f"https://github.com/{repository}/releases/download/v{version}"
    notes = (ROOT / "packaging/release-template.md").read_text(encoding="utf-8")
    notes = notes.replace("{{VERSION}}", version).replace("{{DOWNLOAD_BASE}}", base)
    notes = notes.replace(
        "{{CHANGES}}",
        (ROOT / NOTES).read_text(encoding="utf-8").strip(),
    )
    if "{{" in notes:
        raise ValueError("release template contains unresolved placeholders")
    for filename in re.findall(re.escape(base) + r"/([^\s)]+)", notes):
        if not (artifacts / filename).is_file():
            raise ValueError(f"download table artifact is missing: {filename}")
    return notes.rstrip() + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--version", required=True)
    parser.add_argument("--repository", required=True)
    parser.add_argument("--artifacts", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--commit", help="the release commit, checked for new notes")
    args = parser.parse_args()
    if args.commit:
        require_new_notes(args.version, args.commit)
    args.output.write_text(
        render(args.version, args.repository, args.artifacts), encoding="utf-8"
    )


if __name__ == "__main__":
    main()
