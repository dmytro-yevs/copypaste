#!/usr/bin/env python3
"""Find and download the published package of a module version that a release keeps.

A published module version never changes: publish-qualified-release.py keeps it
while it supports the application, so building that version again only makes
bytes nobody receives. A release qualifies the published packages instead.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import runpy
import subprocess
import sys
import tomllib

sys.path.insert(0, str(Path(__file__).parent))
from catalog import REQUIRED_TARGETS

ROOT = Path(__file__).resolve().parents[2]
REPOSITORY = "dmytro-yevs/copypaste"
FIRST_PARTY = {"copypaste.ai-tools", "copypaste.ocr", "copypaste.semantic-search", "copypaste.sms-codes",
               "copypaste.snippets", "copypaste.supabase"}
receipt_targets = runpy.run_path(str(ROOT / "scripts/modules/verify-release-packages.py"))["receipt_targets"]
find_release = runpy.run_path(str(ROOT / "scripts/release/publish-release.py"))["find_release"]


def module_tag(manifest_path: Path) -> str:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    module_id = manifest.get("id")
    version = manifest.get("version")
    if module_id not in FIRST_PARTY:
        raise ValueError("unrecognized first-party module")
    if not isinstance(version, str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError("invalid module release version")
    return f"module-{module_id}-v{version}"


def application_version() -> str:
    return tomllib.loads((ROOT / "Cargo.toml").read_text(encoding="utf-8"))["workspace"]["package"]["version"]


def supports_application(module: dict, version: str) -> bool:
    bounds = re.fullmatch(r">=([0-9]+\.[0-9]+\.[0-9]+), <([0-9]+\.[0-9]+\.[0-9]+)",
                          str(module.get("app_versions", "")))
    if bounds is None:
        return False
    lower, upper, current = (tuple(map(int, value.split("."))) for value in (*bounds.groups(), version))
    return lower <= current < upper


def package_name(module: dict, platform: str, architecture: str) -> str:
    return f"CopyPasteModule-{module['id']}-v{module['version']}-{platform}-{architecture}.cpmodule"


def release_files(module: dict) -> set[str]:
    packages = {package_name(module, platform, architecture)
                for platform, architecture in REQUIRED_TARGETS if platform in module["supported_platforms"]}
    return packages | {package_name(module, platform, architecture) + ".receipt.json"
                       for platform, architecture in receipt_targets(module)}


def kept_release(repository: str, release: dict, tag: str, manifest: Path, module: dict,
                 version: str) -> bool:
    """A complete published module version stays as it is while it supports this application release."""
    if (release.get("tag_name") != tag or release.get("draft") is not False
            or release.get("prerelease") is not False
            or not re.fullmatch(r"[0-9a-f]{40}", str(release.get("target_commitish")))):
        return False
    published = json.loads(subprocess.check_output([
        "gh", "api", "-H", "Accept: application/vnd.github.raw+json",
        f"repos/{repository}/contents/{manifest.resolve().relative_to(ROOT).as_posix()}"
        f"?ref={release['target_commitish']}",
    ], text=True))
    return (published.get("id") == module["id"] and published.get("version") == module["version"]
            and supports_application(published, version)
            and release_files(published) <= {asset.get("name") for asset in release.get("assets", [])})


def published(name: str) -> tuple[dict, dict] | None:
    """The module manifest and the release that already ships this version, if the release keeps it."""
    manifest = ROOT / "modules" / name / "module.json"
    module = json.loads(manifest.read_text(encoding="utf-8"))
    tag = module_tag(manifest)
    release = find_release(REPOSITORY, tag)
    if release is None or not kept_release(REPOSITORY, release, tag, manifest, module, application_version()):
        return None
    return module, release


def fetch(module: dict, release: dict, platform: str, architecture: str, output: Path) -> None:
    name = package_name(module, platform, architecture)
    asset = next(asset for asset in release["assets"] if asset["name"] == name)
    output.mkdir(parents=True, exist_ok=True)
    subprocess.run(["gh", "release", "download", release["tag_name"], "--repo", REPOSITORY,
                    "--pattern", name, "--dir", str(output)], check=True)
    digest = hashlib.sha256((output / name).read_bytes()).hexdigest()
    if asset.get("digest") != "sha256:" + digest:
        raise ValueError(f"downloaded package differs from its published digest: {name}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("list", "fetch"))
    parser.add_argument("--platform", choices=("macos", "windows", "linux", "android"))
    parser.add_argument("--architecture")
    parser.add_argument("--output", type=Path, default=ROOT / "dist")
    parser.add_argument("modules", nargs="+", metavar="module")
    args = parser.parse_args()
    if args.action == "fetch" and not (args.platform and args.architecture):
        parser.error("fetch needs --platform and --architecture")
    kept = []
    for name in args.modules:
        found = published(name)
        print(f"{name}: {'published version kept' if found else 'built by this run'}")
        if found:
            kept.append(name)
            if args.action == "fetch":
                fetch(*found, args.platform, args.architecture, args.output)
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        output.write(f"published={' '.join(kept)}\n")


if __name__ == "__main__":
    main()
