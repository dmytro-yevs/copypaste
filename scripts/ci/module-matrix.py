#!/usr/bin/env python3
"""Resolve one first-party module's build contract without weakening standalone publication coverage."""

import argparse
import json
import os
from pathlib import Path
import tomllib


# github-release: verify-release-packages.py, then a module GitHub release and the marketplace.
# qualified-release: publish-qualified-release.py promotes Android-only packages bound to the app release.
PUBLISHERS = ("github-release", "qualified-release")


def matrix(contract, kind, linux_only, publish, separate=()):
    if contract.get("schema") != 1:
        raise ValueError("unsupported module platform schema")
    if (linux_only or separate) and publish:
        raise ValueError("a run that builds only some platforms cannot publish an incomplete module matrix")
    rows = contract["desktop"][kind]
    identities = [(row["platform"], row["architecture"]) for row in rows]
    if len(set(identities)) != len(rows):
        raise ValueError("duplicate platform target")
    if set(separate) - {row["platform"] for row in rows}:
        raise ValueError("a separately built platform is not in the module matrix")
    selected = [row for row in rows if (not linux_only or row["platform"] == "linux")
                and row["platform"] not in separate]
    if not selected:
        raise ValueError("required module platform matrix is empty")
    return selected


def resolve(root, name, linux_only, publish, separate=()):
    """Check the module's signed identity and return the values module.yml jobs consume.

    Another job of the same run builds the desktop platforms named in separate.
    """
    contract = json.loads((root / "config/module-platforms.json").read_text())
    settings = contract.get("modules", {}).get(name)
    if settings is None:
        raise ValueError("Unknown first-party module")
    module = json.loads((root / "modules" / name / "module.json").read_text())
    application = tomllib.loads((root / "Cargo.toml").read_text())["workspace"]["package"]["version"]
    if module["id"] != f"copypaste.{name}":
        raise ValueError("Module directory and signed identity must match")
    platforms = settings.get("supported_platforms")
    if platforms is not None and sorted(module["supported_platforms"]) != sorted(platforms):
        raise ValueError(f"{name} must ship on exactly {', '.join(platforms)}")
    endpoints = settings.get("endpoint_platforms")
    if endpoints is not None and any(endpoint["platforms"] != endpoints for endpoint in module["endpoints"]):
        raise ValueError(f"{name} serves its endpoints on {', '.join(endpoints)} only")
    if settings.get("binds_application") and module["app_versions"] != f">={application}, <2.0.0":
        raise ValueError(f"{name} must bind the current application release")
    if separate and not settings.get("desktop"):
        raise ValueError(f"{name} has no desktop platform to build separately")
    if linux_only and not settings.get("linux_qualification"):
        raise ValueError(f"{name} has no Linux-only qualification build")
    kind, publisher = settings.get("desktop"), settings["publisher"]
    # The GitHub release publisher waits for desktop qualification; the other has no desktop job to wait for.
    if publisher not in PUBLISHERS or (publisher == "qualified-release") != (kind is None):
        raise ValueError(f"{name} has no publisher for its platforms")
    stem = "copypaste_module_" + name.replace("-", "_")
    rows = []
    for row in (matrix(contract, kind, linux_only, publish, separate) if kind else []):
        row = dict(row)
        if "library" not in row:
            row["library"] = row.pop("prefix") + stem + "." + row.pop("suffix")
        rows.append(row)

    def flag(key):
        return "true" if settings.get(key) else "false"

    version = module["version"]
    return {
        "module": name,
        "version": version,
        "app_version": application,
        "library": stem,
        "artifact": settings["artifact"],
        "desktop": "true" if rows else "false",
        "desktop_matrix": json.dumps(rows, separators=(",", ":")),
        "lib_tests_only": flag("lib_tests_only"),
        "onnx_runtime": flag("onnx_runtime"),
        "macos_deployment_target": settings.get("macos_deployment_target", ""),
        "binds_application": flag("binds_application"),
        "publisher": publisher,
        "release_tag": f"module-copypaste.{name}-v{version}",
        "release_title": f"CopyPaste {settings['release_title']} {version}" if "release_title" in settings else "",
        "release_notes": settings.get("release_notes", ""),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--module", required=True)
    args = parser.parse_args()
    outputs = resolve(Path(__file__).resolve().parents[2], args.module,
                      os.environ.get("LINUX_ONLY") == "true", os.environ.get("REQUESTED_PUBLISH") == "true",
                      tuple(filter(None, os.environ.get("SEPARATE_PLATFORMS", "").split(","))))
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        for key, value in outputs.items():
            if "\n" in value:
                raise ValueError(f"{key} must be a single line")
            output.write(f"{key}={value}\n")


if __name__ == "__main__":
    main()
