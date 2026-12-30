#!/usr/bin/env python3
"""Conservative component selection. Unknown paths and invalid Git ranges require full CI."""

import argparse
from fnmatch import fnmatchcase
import json
import os
from pathlib import Path
import subprocess


# A release candidate differs from the debug builds every pull request runs in
# its optimizer, packaging and runtime baseline. These inputs can break it.
LINUX_RELEASE_PREFIXES = ("packaging/linux/", "scripts/release/", "apps/copypaste_flutter/linux/",
                          ".github/actions/", ".cargo/")
LINUX_RELEASE_FILES = {"Cargo.toml", "Cargo.lock", "rust-toolchain.toml", "config/release.json",
                       "apps/copypaste_flutter/pubspec.yaml", "apps/copypaste_flutter/pubspec.lock"}
# The relay image depends on its own crate, its packaging and the lockfile.
RELAY_PREFIXES = ("crates/copypaste-relay/", "packaging/relay/")
RELAY_FILES = {"Cargo.toml", "Cargo.lock", "rust-toolchain.toml", ".github/workflows/ci.yml",
               "scripts/ci/changes.py", "scripts/release/build-relay.sh"}
# The website and the Linux packaging, runner and release tooling, which no
# macOS job reads. A change to anything else also runs on scarce macOS runners.
# fnmatch's * crosses directories.
WITHOUT_MACOS = ("site/*", ".github/media/*", ".github/workflows/pages.yml",
                 "packaging/linux/*", "apps/copypaste_flutter/linux/*",
                 ".github/workflows/linux-native-qualification.yml", ".github/workflows/compositor-runtime.yml",
                 "scripts/release/*linux*", "scripts/release/*fedora*", "scripts/release/*compositor-runtime*",
                 "scripts/test_linux_*")
# The hosts the Flutter foundation job builds and tests on. arm64 proves the
# shipping Android toolchain and hosts the Kotlin tests; x86_64 runs on the
# emulator. Release builds every ABI.
FLUTTER_HOSTS = (
    {"name": "macos", "platform": "macos", "runner": "macos-15", "target": "macos", "tests": "host-io", "static": "0"},
    {"name": "android", "platform": "android", "runner": "ubuntu-24.04", "target": "apk", "tests": "none",
     "static": "0", "abi": "android-arm64", "build_abis": "android-arm64,android-x64"},
    {"name": "windows", "platform": "windows", "runner": "windows-2022", "target": "windows", "tests": "host-io",
     "static": "0"},
    {"name": "Linux x86_64", "platform": "linux", "runner": "ubuntu-24.04", "target": "linux", "tests": "all",
     "static": "1"},
)
EVERYTHING = {"native": True, "macos": True, "compositor": True, "signer": True, "linux_release": True, "relay": True}


def select(paths):
    selected = {"native": False, "macos": False, "compositor": False, "signer": False, "linux_release": False, "relay": False}
    for path in paths:
        if not path or path.startswith("/") or ".." in Path(path).parts:
            return dict(EVERYTHING)
        if path in ("README.md", "LICENSE", "LICENSE-MIT", "LICENSE-APACHE"):
            continue
        selected["native"] = True
        if not any(fnmatchcase(path, pattern) for pattern in WITHOUT_MACOS):
            selected["macos"] = True
        if (path.startswith("scripts/release/updater-signer/")
                or path in {"scripts/release/sign-update-artifact.sh", "scripts/ci/test-updater-signer.sh"}):
            selected["signer"] = True
        if (path.startswith("packaging/linux/desktop-integrations/")
                or path.startswith("packaging/linux/compositor-runtime/")
                or path.startswith("scripts/release/compositor-runtime-")
                or path.startswith("scripts/release/verify-linux-compositor-runtime")
                or path.startswith("scripts/release/stage-compositor-runtime")
                or path in {".github/workflows/ci.yml", ".github/workflows/compositor-runtime.yml",
                            "scripts/ci/changes.py", "scripts/ci/requirements.txt", ".flutter-version"}):
            selected["compositor"] = True
        if path.startswith(LINUX_RELEASE_PREFIXES) or path in LINUX_RELEASE_FILES:
            selected["linux_release"] = True
        if path.startswith(RELAY_PREFIXES) or path in RELAY_FILES:
            selected["relay"] = True
    # A pull request run that produces the compositor runtime is a release
    # source, and the release verifier expects its candidate packages too.
    selected["linux_release"] |= selected["compositor"]
    return selected


def changed_paths(base, head):
    if not base or set(base) == {"0"}:
        raise ValueError("missing base revision")
    # --end-of-options prevents refs from being interpreted as command options.
    base_sha = subprocess.check_output(["git", "rev-parse", "--verify", "--end-of-options", base + "^{commit}"], text=True).strip()
    head_sha = subprocess.check_output(["git", "rev-parse", "--verify", "--end-of-options", head + "^{commit}"], text=True).strip()
    return subprocess.check_output(["git", "diff", "--name-only", "-z", base_sha, head_sha]).decode("utf-8").split("\0")[:-1]


def flutter_hosts(macos):
    return [row for row in FLUTTER_HOSTS if macos or row["platform"] != "macos"]


def verify_results(needs, native, trusted_pr, is_pr=False, compositor=True, signer=True, linux_release=True,
                   relay=True, macos=True):
    if needs.get("changes", {}).get("result") != "success":
        raise ValueError("change detection did not pass")
    for key, result in needs.items():
        if key == "changes":
            continue
        expected = "success" if native else "skipped"
        if key == "macos-core" and not macos:
            expected = "skipped"
        if key == "updater-signer" and not signer:
            expected = "skipped"
        if key in ("compositor-runtime-metadata", "compositor-runtime-producer") and not (trusted_pr and compositor):
            expected = "skipped"
        if key == "linux-mutter-bridges" and not compositor:
            expected = "skipped"
        if key == "linux-pr-release-candidate" and not (is_pr and linux_release):
            expected = "skipped"
        if key == "relay-image" and not relay:
            expected = "skipped"
        if result.get("result") != expected:
            raise ValueError(f"{key}: expected {expected}, got {result.get('result')}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()
    if args.verify:
        verify_results(json.loads(os.environ["NEEDS"]), os.environ["NATIVE"] == "true",
                       os.environ["TRUSTED_PR"] == "true", os.environ["IS_PR"] == "true",
                       os.environ["COMPOSITOR"] == "true", os.environ["SIGNER"] == "true",
                       os.environ["LINUX_RELEASE"] == "true", os.environ["RELAY"] == "true",
                       os.environ["MACOS"] == "true")
        print("All selected CI jobs passed")
        return
    try:
        paths = changed_paths(os.environ.get("BASE_SHA", ""), os.environ.get("HEAD_SHA", "HEAD"))
        result = select(paths)
    except (ValueError, UnicodeError, subprocess.CalledProcessError) as error:
        print(f"Full validation required: {error}")
        result = dict(EVERYTHING)
    with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as output:
        for name, enabled in result.items():
            output.write(f"{name}={str(enabled).lower()}\n")
        output.write(f"flutter_hosts={json.dumps(flutter_hosts(result['macos']))}\n")
    print(json.dumps(result))


if __name__ == "__main__":
    main()
