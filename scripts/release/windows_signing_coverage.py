#!/usr/bin/env python3
"""Check that every Windows PE file a release ships can load and is signed when it must be.

packaging/windows/signing.json classifies the PE files of each shipped set as
the project's own or as upstream binaries. Own files must carry the release
identity's timestamped Authenticode signature whenever the release signs.
Upstream files are reported: the SignPath Foundation terms forbid signing them
with the project's certificate. A PE file the manifest does not classify fails
in every mode, so a new binary cannot ship outside the signing step. So does an
import of a DLL that neither Windows nor the release provides.

The inventory is the JSON that windows-signature-inventory.ps1 writes.
"""

import argparse
import fnmatch
import json
from pathlib import Path
import re
import sys

MODES = ("local", "external", "unsigned")
# Get-AuthenticodeSignature reports a self-signed chain as not trusted.
UNTRUSTED_ROOT_STATUSES = ("UnknownError", "NotTrusted")
# Debug builds import the debug runtime, which Microsoft does not let anyone ship.
DEBUG_RUNTIME = re.compile(r"(msvcp140|vcruntime140)(_1)?d\.dll")


def load_manifest(path):
    manifest = json.loads(Path(path).read_text(encoding="utf-8"))
    if manifest.get("schema") != 1:
        raise ValueError("unsupported Windows signing manifest schema")
    for name, entry in manifest["sets"].items():
        if not entry.get("own"):
            raise ValueError(f"signing set {name} names no own binaries")
        for upstream in entry.get("upstream", []):
            if not upstream.get("path") or not upstream.get("source"):
                raise ValueError(f"signing set {name} has an upstream entry without a path and source")
    return manifest


def normalize_thumbprint(value):
    normalized = re.sub(r"[\s:]", "", value or "").upper()
    if not re.fullmatch(r"[0-9A-F]{40}", normalized):
        raise ValueError("expected thumbprint is not a SHA-1 certificate thumbprint")
    return normalized


def _matches(pattern, path):
    # Windows paths are case-insensitive; a pattern without a folder names a file anywhere.
    subject = path if "/" in pattern else path.rsplit("/", 1)[-1]
    return fnmatch.fnmatchcase(subject.lower(), pattern.lower())


def classify(entry, path):
    for pattern in entry["own"]:
        if _matches(pattern, path):
            return "own", pattern
    for upstream in entry.get("upstream", []):
        if _matches(upstream["path"], path):
            return "upstream", upstream["source"]
    return "unclassified", None


def _signer(record):
    if not record.get("signed"):
        return "unsigned"
    subject = record.get("subject") or "unknown signer"
    return f"{subject} ({record.get('status', 'unknown status')})"


def _own_signature_error(record, expected, allow_untrusted_root):
    if not record.get("signed"):
        return "is not signed"
    if re.sub(r"[\s:]", "", record.get("thumbprint") or "").upper() != expected:
        return "is signed by another certificate"
    if not record.get("timestamped"):
        return "has no timestamp"
    status = record.get("status")
    if status == "Valid" or (allow_untrusted_root and status in UNTRUSTED_ROOT_STATUSES):
        return None
    return f"has signature status {status}"


def _missing_imports(entry, record, path, shipped, mode):
    optional = {name.lower() for upstream in entry.get("upstream", [])
                if _matches(upstream["path"], path) for name in upstream.get("optional_imports", [])}
    imports = {name.lower() for name in record["imports"]}
    if mode == "unsigned":
        imports = {DEBUG_RUNTIME.sub(r"\1\2.dll", name) for name in imports}
    return sorted(imports - optional - shipped)


def evaluate(manifest, name, inventory, mode, expected_thumbprint=None,
             allow_untrusted_root=False, require_complete=False):
    """Return (errors, rows) for one shipped set; rows describe every PE file."""
    if mode not in MODES:
        raise ValueError(f"unknown signing mode {mode}")
    entry = manifest["sets"][name]
    expected = normalize_thumbprint(expected_thumbprint) if mode != "unsigned" else None
    errors, rows, matched = [], [], {}
    host_libraries = set(manifest["module_host_libraries"])
    shipped = {re.split(r"[\\/]", record["path"])[-1].lower() for record in inventory["files"]}
    if name == "application" and require_complete:
        errors += [f"{library} is missing; modules load it from the application"
                   for library in sorted(host_libraries - shipped)]
    if name == "module":
        shipped |= host_libraries
    for record in sorted(inventory["files"], key=lambda item: item["path"].lower()):
        path = record["path"].replace("\\", "/")
        kind, detail = classify(entry, path)
        rows.append({"path": path, "kind": kind, "detail": detail, "signer": _signer(record)})
        errors += [f"{path} imports {library}, which neither Windows nor the release provides"
                   for library in _missing_imports(entry, record, path, shipped, mode)]
        if kind == "unclassified":
            errors.append(f"{path} is a PE file that packaging/windows/signing.json does not classify")
        elif kind == "own":
            matched.setdefault(detail, []).append(path)
            if expected is not None:
                problem = _own_signature_error(record, expected, allow_untrusted_root)
                if problem:
                    errors.append(f"{path} {problem}; it must carry the release signature")
    if require_complete:
        for pattern in entry["own"]:
            found = matched.get(pattern, [])
            if not found:
                errors.append(f"{pattern} is missing from the {name} files")
            elif len(found) > 1:
                errors.append(f"{pattern} matches more than one file: {', '.join(found)}")
    return errors, rows


def render(name, mode, errors, rows):
    unsigned_upstream = [row for row in rows if row["kind"] == "upstream" and row["signer"] == "unsigned"]
    lines = [f"### Windows signing coverage: {name} ({mode})", "",
             "| File | Class | Signature |", "| --- | --- | --- |"]
    for row in rows:
        lines.append(f"| `{row['path']}` | {row['kind']} | {row['signer']} |")
    if not rows:
        lines.append("| (no PE files) | | |")
    lines.append("")
    if unsigned_upstream:
        lines.append(f"{len(unsigned_upstream)} upstream file(s) ship without a vendor signature; "
                     "Smart App Control may block them on machines without a reputation verdict.")
    for error in errors:
        lines.append(f"- ERROR: {error}")
    return "\n".join(lines) + "\n"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", required=True, type=Path)
    parser.add_argument("--set", required=True, dest="name")
    parser.add_argument("--inventory", required=True, type=Path)
    parser.add_argument("--mode", required=True, choices=MODES)
    parser.add_argument("--expected-thumbprint")
    parser.add_argument("--allow-untrusted-root", action="store_true")
    parser.add_argument("--require-complete", action="store_true")
    parser.add_argument("--summary", type=Path)
    args = parser.parse_args(argv)
    manifest = load_manifest(args.manifest)
    if args.name not in manifest["sets"]:
        raise SystemExit(f"unknown signing set {args.name}")
    inventory = json.loads(args.inventory.read_text(encoding="utf-8-sig"))
    errors, rows = evaluate(manifest, args.name, inventory, args.mode, args.expected_thumbprint,
                            args.allow_untrusted_root, args.require_complete)
    report = render(args.name, args.mode, errors, rows)
    sys.stdout.write(report)
    if args.summary:
        with args.summary.open("a", encoding="utf-8") as summary:
            summary.write(report)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
