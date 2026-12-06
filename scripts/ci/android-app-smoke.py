#!/usr/bin/env python3
"""Install an application APK on a booted device, start it, and prove it runs.

The proof never reads interface copy: the package and launcher come from the
APK and the package manager, runtime readiness from the host's logcat line,
and the first screen from stable semantics identifiers, which Android reports
as resource ids.
"""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
import xml.etree.ElementTree as ElementTree

RUNTIME_TAG = "CopyPasteRuntime"
RUNTIME_READY = "Runtime ready"
RUNTIME_UNAVAILABLE = "Runtime unavailable"
# lib/shared/semantic_identifiers.dart: a fresh install opens onboarding.
FIRST_SCREEN_IDENTIFIERS = ("onboarding", "app-shell")
# Granted before launch so no system dialog covers the first screen.
PRELAUNCH_PERMISSIONS = {"android.permission.POST_NOTIFICATIONS": 33}
DEVICE_DUMP = "/data/local/tmp/copypaste-smoke-ui.xml"
LOGCAT_LINE = re.compile(
    r"^\S+\s+\S+\s+(?P<pid>\d+)\s+(?P<tid>\d+)\s+(?P<level>[VDIWEFA])\s+(?P<tag>.*?)\s*: (?P<message>.*)$"
)
RECORD = re.compile(r"ActivityRecord\{\S+ u\d+ (?P<component>[\w.$]+/[\w.$]+)")


class SmokeFailure(Exception):
    pass


def parse_badging(text: str) -> dict:
    """Read the package, launcher, permissions and ABIs from `aapt2 dump badging`."""
    package = re.search(r"^package: name='([^']+)'", text, re.MULTILINE)
    launcher = re.search(r"^launchable-activity: name='([^']+)'", text, re.MULTILINE)
    abis = re.search(r"^native-code: (.*)$", text, re.MULTILINE)
    if not package:
        raise SmokeFailure("the APK names no package")
    return {
        "package": package.group(1),
        "launcher": launcher.group(1) if launcher else None,
        "permissions": set(re.findall(r"^uses-permission: name='([^']+)'", text, re.MULTILINE)),
        "abis": re.findall(r"'([^']+)'", abis.group(1)) if abis else [],
    }


def full_component(component: str) -> str:
    """Expand `package/.Activity` to `package/package.Activity`."""
    package, _, activity = component.partition("/")
    if not package or not activity:
        raise SmokeFailure(f"not an activity component: {component!r}")
    return f"{package}/{package}{activity}" if activity.startswith(".") else component


def parse_resolved_launcher(text: str, package: str) -> str:
    """Return the component `cmd package resolve-activity --brief` resolved."""
    for line in reversed(text.strip().splitlines()):
        line = line.strip()
        if line.startswith(f"{package}/"):
            return full_component(line)
    raise SmokeFailure(f"the package manager resolves no launcher activity for {package}")


def start_succeeded(text: str) -> bool:
    """Whether `am start -W` reports a completed launch without an error."""
    lines = [line.strip() for line in text.splitlines()]
    return "Status: ok" in lines and not any(line.startswith(("Error", "Exception")) for line in lines)


def parse_logcat(text: str) -> list[dict]:
    """Parse `logcat -v threadtime` lines; buffer banners and wrapped lines are skipped."""
    entries = []
    for line in text.splitlines():
        match = LOGCAT_LINE.match(line)
        if match:
            entry = match.groupdict()
            entry["pid"] = int(entry["pid"])
            entries.append(entry)
    return entries


def runtime_state(entries: list[dict], pid: int) -> str | None:
    """Return ready, unavailable or None from the host's line in the observed process."""
    for entry in entries:
        if entry["pid"] != pid or entry["tag"] != RUNTIME_TAG:
            continue
        if entry["message"] == RUNTIME_UNAVAILABLE:
            return "unavailable"
        if entry["message"] == RUNTIME_READY:
            return "ready"
    return None


def crash_evidence(entries: list[dict], package: str, pid: int) -> list[str]:
    """Return every log line that reports a crash, abort or ANR of the package."""
    name = re.escape(package)
    # Secondary processes are named `package:suffix`; their crashes count too.
    any_process = re.compile(rf"(?:Process: {name}(?::\S+)?,|^ANR in {name}(?::\S+)?\b|>>> {name}(?::\S+)? <<<)")
    evidence = []
    for entry in entries:
        message, tag, own = entry["message"], entry["tag"], entry["pid"] == pid
        if (
            (tag == "AndroidRuntime" and own and "FATAL EXCEPTION" in message)
            or (own and message.startswith("Fatal signal"))
            or any_process.search(message)
            or re.match(rf"Process {name} \(pid \d+\) has died", message)
        ):
            evidence.append(f"{entry['level']} {tag}: {message}")
    return evidence


def screen_identifiers(dump: str, package: str) -> set[str]:
    """Return the resource ids that the package's nodes carry in a uiautomator dump."""
    try:
        root = ElementTree.fromstring(dump)
    except ElementTree.ParseError:
        return set()
    return {
        node.get("resource-id")
        for node in root.iter("node")
        if node.get("package") == package and node.get("resource-id")
    }


def resumed_component(dumpsys: str) -> str | None:
    """Return the top resumed activity from `dumpsys activity activities`."""
    for key in ("topResumedActivity", "mResumedActivity", "ResumedActivity"):
        for line in dumpsys.splitlines():
            if line.strip().startswith(key):
                match = RECORD.search(line)
                if match:
                    return full_component(match.group("component"))
    return None


def sdk_tool(name: str, *subdirectories: str) -> str:
    found = shutil.which(name)
    if found:
        return found
    sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    if sdk:
        for directory in subdirectories:
            # build-tools holds one directory per version; prefer the newest.
            candidates = sorted(Path(sdk).glob(f"{directory}/{name}"), key=lambda path: [
                int(part) if part.isdigit() else -1 for part in re.split(r"[.-]", path.parent.name)])
            if candidates:
                return str(candidates[-1])
    raise SmokeFailure(f"{name} is not on PATH or in the Android SDK")


class Device:
    def __init__(self, adb: str):
        self.adb = adb

    def run(self, *arguments: str, timeout: int = 60, check: bool = True) -> str:
        try:
            result = subprocess.run([self.adb, *arguments], capture_output=True, text=True,
                                    errors="replace", timeout=timeout, check=False)
        except subprocess.TimeoutExpired as error:
            raise SmokeFailure(f"adb {' '.join(arguments)} exceeded {timeout} s") from error
        if check and result.returncode != 0:
            raise SmokeFailure(f"adb {' '.join(arguments)} failed: {result.stdout}{result.stderr}".strip())
        return result.stdout

    def shell(self, *arguments: str, timeout: int = 60, check: bool = True) -> str:
        return self.run("shell", *arguments, timeout=timeout, check=check)

    def logcat(self) -> list[dict]:
        return parse_logcat(self.run("logcat", "-d", "-v", "threadtime", "-b", "main,system,crash", timeout=60))

    def pid(self, package: str) -> int | None:
        output = self.shell("pidof", package, check=False).split()
        return int(output[0]) if len(output) == 1 and output[0].isdigit() else None

    def dump_screen(self) -> str:
        # A dump that fails leaves no file, so a stale screen is never read.
        self.shell("rm", "-f", DEVICE_DUMP, check=False)
        self.shell("uiautomator", "dump", DEVICE_DUMP, timeout=60, check=False)
        return self.run("exec-out", "cat", DEVICE_DUMP, timeout=30, check=False)


def wait_until(deadline_seconds: int, interval: float, probe):
    """Poll `probe` until it returns a value; None when the deadline passes."""
    deadline = time.monotonic() + deadline_seconds
    while True:
        value = probe()
        if value is not None or time.monotonic() >= deadline:
            return value
        time.sleep(interval)


def smoke(device: Device, apk: Path, badging: dict, *, ready_seconds: int, screen_seconds: int,
          settle_seconds: int, state: dict) -> dict:
    package = badging["package"]
    device.run("wait-for-device", timeout=300)
    if wait_until(300, 2, lambda: True if device.shell("getprop", "sys.boot_completed").strip() == "1" else None) is None:
        raise SmokeFailure("the device did not finish booting")
    sdk = int(device.shell("getprop", "ro.build.version.sdk").strip())
    device_abis = device.shell("getprop", "ro.product.cpu.abilist").strip().split(",")
    if badging["abis"] and not set(badging["abis"]) & set(device_abis):
        raise SmokeFailure(f"the APK carries {badging['abis']}, the device runs {device_abis}")

    install = device.run("install", "-r", "-t", str(apk), timeout=600)
    if "Success" not in install:
        raise SmokeFailure(f"installation failed: {install.strip()}")
    if f"package:{package}" not in device.shell("pm", "list", "packages", package):
        raise SmokeFailure(f"{package} is not installed after a successful install")
    for permission, minimum_sdk in PRELAUNCH_PERMISSIONS.items():
        if permission in badging["permissions"] and sdk >= minimum_sdk:
            device.shell("pm", "grant", package, permission)

    launcher = parse_resolved_launcher(device.shell(
        "cmd", "package", "resolve-activity", "--brief",
        "-a", "android.intent.action.MAIN", "-c", "android.intent.category.LAUNCHER", package), package)
    if badging["launcher"] and launcher != f"{package}/{badging['launcher']}":
        raise SmokeFailure(f"the APK declares {badging['launcher']}, the device resolves {launcher}")

    device.run("logcat", "-b", "main,system,crash", "-c")
    started = time.monotonic()
    start = device.shell("am", "start", "-W", "-n", launcher, timeout=120)
    if not start_succeeded(start):
        raise SmokeFailure(f"the launcher did not start: {start.strip()}")
    pid = wait_until(30, 0.5, lambda: device.pid(package))
    if pid is None:
        raise SmokeFailure(f"{package} has no process after its launch")
    state["pid"] = pid

    def runtime_probe():
        entries = device.logcat()
        if crash_evidence(entries, package, pid):
            return "crashed"
        return runtime_state(entries, pid)

    runtime = wait_until(ready_seconds, 1, runtime_probe)
    if runtime != "ready":
        raise SmokeFailure(f"the in-process runtime did not report ready ({runtime or 'no report'})")
    runtime_ready_seconds = round(time.monotonic() - started, 1)

    def screen_probe():
        state["dump"] = device.dump_screen()
        found = screen_identifiers(state["dump"], package) & set(FIRST_SCREEN_IDENTIFIERS)
        return sorted(found) or None

    screen = wait_until(screen_seconds, 2, screen_probe)
    if screen is None:
        raise SmokeFailure(f"no first screen identifier ({', '.join(FIRST_SCREEN_IDENTIFIERS)}) appeared")
    resumed = resumed_component(device.shell("dumpsys", "activity", "activities", timeout=60))
    if resumed is None or not resumed.startswith(f"{package}/"):
        raise SmokeFailure(f"the resumed activity is {resumed}, not one of {package}")

    time.sleep(settle_seconds)
    evidence = crash_evidence(device.logcat(), package, pid)
    if evidence:
        raise SmokeFailure("the application crashed:\n" + "\n".join(evidence))
    if device.pid(package) != pid:
        raise SmokeFailure(f"{package} process {pid} did not survive the {settle_seconds} s settle period")
    return {"package": package, "launcher": launcher, "pid": pid, "sdk": sdk, "first_screen": screen,
            "resumed": resumed, "runtime_ready_seconds": runtime_ready_seconds}


def print_diagnostics(device: Device, package: str, state: dict) -> None:
    print("::group::Application logcat", flush=True)
    try:
        pid = state.get("pid")
        for entry in device.logcat():
            if entry["pid"] == pid or package in entry["message"]:
                print(f"{entry['pid']} {entry['level']} {entry['tag']}: {entry['message']}")
    except SmokeFailure as error:
        print(error)
    print("::endgroup::\n::group::Last uiautomator dump")
    print(state.get("dump") or "(no dump was taken)")
    print("::endgroup::\n::group::dumpsys activity top")
    try:
        print("\n".join(device.shell("dumpsys", "activity", "top", timeout=60, check=False).splitlines()[:400]))
    except SmokeFailure as error:
        print(error)
    print("::endgroup::", flush=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--apk", required=True, type=Path)
    parser.add_argument("--ready-seconds", type=int, default=120)
    parser.add_argument("--screen-seconds", type=int, default=180)
    parser.add_argument("--settle-seconds", type=int, default=15)
    args = parser.parse_args(argv)
    if not args.apk.is_file():
        print(f"ERROR: {args.apk} is not a file", file=sys.stderr)
        return 1
    try:
        aapt2 = sdk_tool("aapt2", "build-tools/*")
        badging = parse_badging(subprocess.run([aapt2, "dump", "badging", str(args.apk)], capture_output=True,
                                               text=True, errors="replace", timeout=120, check=True).stdout)
        device = Device(sdk_tool("adb", "platform-tools"))
    except (SmokeFailure, subprocess.SubprocessError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    state: dict = {}
    try:
        result = smoke(device, args.apk, badging, ready_seconds=args.ready_seconds,
                       screen_seconds=args.screen_seconds, settle_seconds=args.settle_seconds, state=state)
    except SmokeFailure as error:
        print(f"ERROR: {error}", file=sys.stderr, flush=True)
        print_diagnostics(device, badging["package"], state)
        return 1
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
