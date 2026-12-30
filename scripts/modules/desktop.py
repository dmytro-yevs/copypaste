#!/usr/bin/env python3
"""Build, package and qualify first-party modules on the desktop platform this host runs.

A release runs every macOS module through one runner, so the qualification host
that each module needs compiles once instead of once per module.
"""
import argparse
import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
TOOLCHAIN = "+1.96"


def run(*command, **environment):
    program = shutil.which(command[0])
    if program is None:
        raise ValueError(f"{command[0]} is not installed")
    arguments = [str(argument) for argument in command[1:]]
    print("$", command[0], *arguments, flush=True)
    subprocess.run([program, *arguments], cwd=ROOT, check=True,
                   env={**os.environ, **{name: str(value) for name, value in environment.items()}})


def cargo(*arguments, **environment):
    run("cargo", TOOLCHAIN, *arguments, **environment)


class Module:
    """One module's contract for the selected desktop target."""

    def __init__(self, name, platform, architecture, contract):
        rows = [row for row in json.loads(contract["desktop_matrix"])
                if (row["platform"], row["architecture"]) == (platform, architecture)]
        if len(rows) != 1:
            raise ValueError(f"{name} does not ship on {platform} {architecture}")
        self.name, self.platform, self.architecture = name, platform, architecture
        self.contract = contract
        self.directory = ROOT / "modules" / name
        self.manifest = self.directory / "Cargo.toml"
        self.library = self.directory / "target/release" / rows[0]["library"]
        self.runtime = self.directory / "native" / platform / architecture / rows[0].get("runtime", "")
        self.program = ROOT / "target/release" / rows[0]["program"]

    def package(self, output):
        return output / (f"CopyPasteModule-copypaste.{self.name}-v{self.contract['version']}"
                         f"-{self.platform}-{self.architecture}.cpmodule")


def build(module, output, temporary):
    fixtures = temporary / "module-fixtures"
    if module.name == "ocr":
        run(sys.executable, "modules/ocr/scripts/fetch-models.py",
            "--sources", "modules/ocr/assets/model-sources.json", "--destination", "modules/ocr/assets/models")
    if module.contract["onnx_runtime"] == "true":
        run(sys.executable, "modules/ocr/scripts/prepare-runtime.py", "--platform", module.platform,
            "--architecture", module.architecture, "--destination", module.directory / "native",
            "--cache", temporary / "module-runtime")
    if module.name == "semantic-search":
        run(sys.executable, "scripts/modules/fetch-search-models.py",
            "--sources", "modules/semantic-search/assets/search-models.json", "--destination", fixtures)

    # The host never ships. Building it without the module's deployment target
    # keeps one compiled copy valid for every module on this runner.
    cargo("build", "--release", "--locked", "-p", "copypaste-module-qualification")
    target = module.contract["macos_deployment_target"]
    environment = {"MACOSX_DEPLOYMENT_TARGET": target} if target else {}
    cargo("build", "--manifest-path", module.manifest, "--release", "--locked", "--lib", **environment)
    scope = ["--lib"] if module.contract["lib_tests_only"] == "true" else []
    cargo("test", "--manifest-path", module.manifest, "--locked", *scope, **environment)

    if module.name == "ocr":
        tests = temporary / "ocr-dictionary-tests.exe"
        run("rustc", TOOLCHAIN, "--test", "modules/ocr/vendor/paddle-ocr-rs/src/dictionary.rs", "-o", tests,
            **environment)
        run(str(tests))
    if module.name == "supabase":
        cargo("test", "--locked", "-p", "copypaste-modules", "--test", "supabase")
    if module.name == "semantic-search":
        # The shipped worker trusts only the release key; this one also
        # trusts the key the test signs its package with.
        cargo("build", "--release", "--locked", "-p", "copypaste-modules",
              "--bin", "copypaste-inference-worker", "--features", "test-support")
        suffix = ".exe" if module.platform == "windows" else ""
        cargo("test", "--locked", "-p", "copypaste-modules", "signed_semantic_package",
              "--", "--ignored", "--nocapture",
              COPYPASTE_SEMANTIC_MODELS=fixtures,
              COPYPASTE_SEMANTIC_LIBRARY=module.library,
              COPYPASTE_SEMANTIC_RUNTIME=module.runtime,
              COPYPASTE_INFERENCE_WORKER=ROOT / f"target/release/copypaste-inference-worker{suffix}")


def package(module, output, temporary):
    run(sys.executable, "scripts/modules/package.py", "--module-dir", module.directory, "--library", module.library,
        "--platform", module.platform, "--architecture", module.architecture, "--output", module.package(output))


def qualify(module, output, temporary):
    fixtures = temporary / "module-fixtures" if module.name == "semantic-search" else "scripts/modules/fixtures"
    path = module.package(output)
    run(sys.executable, "scripts/modules/qualify-desktop.py", "--platform", module.platform, "--fixtures", fixtures,
        "--package", path, "--program", module.program, "--app-version", module.contract["app_version"],
        "--commit", os.environ["GITHUB_SHA"], "--run-id", os.environ["GITHUB_RUN_ID"],
        "--receipt", f"{path}.receipt.json")


ACTIONS = {"build": build, "package": package, "qualify": qualify}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=ACTIONS)
    parser.add_argument("--platform", required=True, choices=("macos", "windows", "linux"))
    parser.add_argument("--architecture", required=True)
    parser.add_argument("--output", type=Path, default=ROOT / "dist")
    parser.add_argument("modules", nargs="+", metavar="module")
    args = parser.parse_args()
    resolve = runpy.run_path(str(ROOT / "scripts/ci/module-matrix.py"))["resolve"]
    modules = [Module(name, args.platform, args.architecture, resolve(ROOT, name, False, False))
               for name in args.modules]
    output = args.output.absolute()
    output.mkdir(parents=True, exist_ok=True)
    for module in modules:
        print(f"::group::{args.action} {module.name}", flush=True)
        ACTIONS[args.action](module, output, Path(os.environ["RUNNER_TEMP"]))
        print("::endgroup::", flush=True)


if __name__ == "__main__":
    main()
