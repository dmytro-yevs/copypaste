#!/usr/bin/env python3
"""Verify full Linux desktop evidence against the exact release artifacts."""

import argparse
import hashlib
import json
import re
import runpy
from pathlib import Path, PurePosixPath
from typing import Optional


RELEASE = runpy.run_path(str(Path(__file__).with_name("linux_release_contract.py")))
UI_TEXT = runpy.run_path(str(Path(__file__).with_name("ui_text.py")))["text"]
ARCHITECTURES = RELEASE["ARCHITECTURES"]
DESKTOPS = RELEASE["DESKTOPS"]
SESSIONS = RELEASE["SESSIONS"]
FORMATS = RELEASE["FORMATS"]
ASSERTIONS = {
    "package_install", "package_upgrade", "desktop_uri_icon", "daemon_cli_gui",
    "clipboard_text", "clipboard_html", "clipboard_rtf", "clipboard_png",
    "clipboard_tiff", "clipboard_file", "privacy_confidential",
    "privacy_excluded_app", "privacy_private_mode", "quick_paste_hotkey",
    "quick_paste_focus_restore", "tray_window_notification",
    "encrypted_restart_persistence", "pairing_sync", "camera_qr_scan",
    "external_file_drag", "modules",
}
X11_KEYBOARD_ASSERTION = "native_x11_keyboard_input"
WAYLAND_KEYBOARD_ASSERTION = "portal_keyboard_grant"
FIRST_INSTALL_ASSERTIONS = (ASSERTIONS - {"package_upgrade"}) | {"clean_install_baseline"}
EVIDENCE_NAME = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$")
TRACE_PLACEHOLDERS = {
    "external-gtk-clipboard",
    "desktop entry URI handler and icon verified",
}
MODULE_IDS = ("copypaste.ocr", "copypaste.semantic-search", "copypaste.supabase")
IPC_OPERATIONS = {"list", "install", "set_preferences", "set_enabled", "invoke", "remove"}
# The daemon serves privileged module operations only to the app, so they are
# qualified through its Modules screen; reads go over the GUI-owned socket.
MODULE_ENDPOINTS = {
    "list": "gui_owned_unix_socket", "invoke": "gui_owned_unix_socket",
    "install": "gui_atspi", "set_preferences": "gui_atspi", "set_enabled": "gui_atspi", "remove": "gui_atspi",
}
UPGRADE_CANARY_SHA256 = hashlib.sha256(b"copypaste-upgrade-canary").hexdigest()
CAPABILITY_NAMES = {
    "clipboard_capture", "clipboard_read_write", "source_attribution",
    "privacy_enforcement", "global_shortcuts", "quick_paste",
    "secure_storage", "desktop_integration", "updates",
}


def verify_capability_report(root: Path, evidence_names: set[str], architecture: str,
                             desktop: str, session: str, format_name: str) -> None:
    name = f"{format_name.lower()}/capabilities-{architecture}-{desktop.lower()}-{session}-{format_name}.json"
    if name not in evidence_names:
        raise ValueError(f"installed capability report is missing from receipt: {name}")
    report = json.loads(regular_file(root, name).read_text(encoding="utf-8"))
    if not isinstance(report, dict) or set(report) != {"schema", "capabilities"} or report["schema"] != 1:
        raise ValueError(f"installed capability report has an invalid schema: {name}")
    capabilities = report["capabilities"]
    if not isinstance(capabilities, dict) or set(capabilities) != CAPABILITY_NAMES:
        raise ValueError(f"installed capability report is incomplete: {name}")
    for kind, value in capabilities.items():
        allowed = {"state", "backend", "reason", "permissions", "guarantee"}
        if kind == "clipboard_read_write":
            allowed |= {"mime_formats", "limitations", "max_bytes"}
        if (not isinstance(value, dict) or not allowed.issuperset(value)
                or not {"state", "backend", "reason", "permissions", "guarantee"} <= set(value)
                or value["state"] not in {"available", "needs_permission", "needs_companion", "unsupported", "error"}
                or value["guarantee"] not in {"none", "best_effort", "verified"}
                or (value["backend"] is not None and not isinstance(value["backend"], str))
                or (value["reason"] is not None and not isinstance(value["reason"], str))
                or not isinstance(value["permissions"], list)
                or any(not isinstance(permission, str) for permission in value["permissions"])):
            raise ValueError(f"installed capability status is invalid: {kind}")
        if value["state"] == "available" and (not value["backend"] or value["guarantee"] == "none"):
            raise ValueError(f"installed capability lacks an active backend: {kind}")
        if kind == "clipboard_read_write" and value["state"] == "available":
            if (not isinstance(value.get("mime_formats"), list)
                    or not value["mime_formats"]
                    or any(not isinstance(mime, str) for mime in value["mime_formats"])
                    or type(value.get("max_bytes")) is not int
                    or not 0 < value["max_bytes"] <= 4 * 1024 * 1024):
                raise ValueError(f"installed clipboard formats or size limit are invalid: {name}")
    if capabilities["clipboard_capture"]["state"] != "available":
        raise ValueError(f"installed capability report does not prove capture: {name}")


def verify_camera_media(records: object, runtimes: object, name: str) -> None:
    """Require the redacted media sequence that drives and observes the installed scanner."""
    if not isinstance(records, list):
        raise ValueError(f"scenario trace camera evidence is invalid: {name}")
    required = (
        ("atspi_click", {"gui_pid", "target_name_sha256", "expected_name_sha256", "action"}),
        ("v4l2_qr_feed", {"device", "frame_format", "source", "decoder", "payload"}),
        ("atspi_click", {"gui_pid", "target_name_sha256", "expected_name_sha256", "action"}),
        ("camera_qr_scan_observed", {"gui_pid", "pairing_state_name_sha256", "gstreamer_mapping_sha256", "camera_plugin_sha256", "gstreamer_library_sha256", "v4l2_plugin_sha256", "dependency"}),
        ("v4l2_qr_feed_stopped", {"device"}),
    )
    formats = [runtime.get("format") if isinstance(runtime, dict) else None for runtime in runtimes] if isinstance(runtimes, list) else []
    if formats not in (["AppImage", "deb"], ["AppImage", "rpm"]):
        raise ValueError(f"scenario trace camera runtime coverage is invalid: {name}")
    if len(records) != len(required) * len(formats):
        raise ValueError(f"scenario trace camera evidence is incomplete: {name}")
    awaiting = UI_TEXT("pairingStateAwaitingConfirmation")
    expected_hashes = (
        (UI_TEXT("devicesScanQr"), UI_TEXT("pairingScanQrCode")),
        None,
        (UI_TEXT("pairingStartScanner"), awaiting),
        awaiting,
        None,
    )
    for format_index, runtime_format in enumerate(formats):
      sequence = records[format_index * 5:(format_index + 1) * 5]
      gui_pids = set()
      for record, (kind, fields), expectation in zip(sequence, required, expected_hashes):
        if (not isinstance(record, dict) or record.get("schema") != 1 or record.get("kind") != kind
                or record.get("runtime_format") != runtime_format or set(record) != {"schema", "kind", "runtime_format", *fields}):
            raise ValueError(f"scenario trace camera media schema is invalid: {name}")
        if kind == "atspi_click":
            target, expected = expectation
            if (not isinstance(record["gui_pid"], int) or record["gui_pid"] <= 0 or record["action"] != "click"
                    or record["target_name_sha256"] != hashlib.sha256(target.encode("utf-8")).hexdigest()
                    or record["expected_name_sha256"] != hashlib.sha256(expected.encode("utf-8")).hexdigest()):
                raise ValueError(f"scenario trace did not drive installed scanner controls: {name}")
            gui_pids.add(record["gui_pid"])
        elif kind == "v4l2_qr_feed":
            payload = record["payload"]
            if (not isinstance(record["device"], str) or not re.fullmatch(r"video[0-9]+", record["device"])
                    or record["frame_format"] != "yuyv422" or record["source"] != "camera_desktop"
                    or record["decoder"] != "CameraPluginPairingSource/ZxingQrFrameDecoder"
                    or not isinstance(payload, dict) or set(payload) != {"sha256", "size_bytes"}
                    or not isinstance(payload["sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", payload["sha256"])
                    or not isinstance(payload["size_bytes"], int) or not 1 <= payload["size_bytes"] <= 8192):
                raise ValueError(f"scenario trace camera feed evidence is invalid: {name}")
        elif kind == "camera_qr_scan_observed":
            if (not isinstance(record["gui_pid"], int) or record["gui_pid"] <= 0
                    or record["pairing_state_name_sha256"] != hashlib.sha256(expectation.encode("utf-8")).hexdigest()
                    or not all(isinstance(record[field], str) and re.fullmatch(r"[0-9a-f]{64}", record[field])
                               for field in ("gstreamer_mapping_sha256", "camera_plugin_sha256", "gstreamer_library_sha256", "v4l2_plugin_sha256"))):
                raise ValueError(f"scenario trace did not observe the installed scanner runtime: {name}")
            dependency = record["dependency"]
            expected_origin = "appimage_manifest" if runtime_format == "AppImage" else "distro_package"
            if not isinstance(dependency, dict) or dependency.get("origin") != expected_origin or set(dependency) != {"origin", "gstreamer_library", "v4l2_plugin"}:
                raise ValueError(f"scenario trace camera dependency origin is invalid: {name}")
            for item in (dependency["gstreamer_library"], dependency["v4l2_plugin"]):
                required_fields = {"sha256"} if runtime_format == "AppImage" else {"package", "version", "sha256"}
                if not isinstance(item, dict) or set(item) != required_fields or not isinstance(item.get("sha256"), str) or not re.fullmatch(r"[0-9a-f]{64}", item["sha256"]):
                    raise ValueError(f"scenario trace camera dependency evidence is invalid: {name}")
                if runtime_format != "AppImage" and (not isinstance(item["package"], str) or not re.fullmatch(r"[A-Za-z0-9.+_-]+(?::(?:amd64|arm64))?", item["package"]) or not isinstance(item["version"], str) or not item["version"]):
                    raise ValueError(f"scenario trace camera package dependency evidence is invalid: {name}")
            if (dependency["gstreamer_library"]["sha256"] != record["gstreamer_library_sha256"]
                    or dependency["v4l2_plugin"]["sha256"] != record["v4l2_plugin_sha256"]):
                raise ValueError(f"scenario trace camera dependency hashes do not bind mapped libraries: {name}")
            gui_pids.add(record["gui_pid"])
        elif kind == "v4l2_qr_feed_stopped" and (
            not isinstance(record["device"], str) or not re.fullmatch(r"video[0-9]+", record["device"])
        ):
            raise ValueError(f"scenario trace camera cleanup evidence is invalid: {name}")
      if sequence[1]["device"] != sequence[4]["device"]:
          raise ValueError(f"scenario trace camera cleanup used a different device: {name}")
      if len(gui_pids) != 1:
          raise ValueError(f"scenario trace camera runtime actors are inconsistent: {name}")


def digest(path: Path) -> str:
    hasher = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            hasher.update(block)
    return hasher.hexdigest()


def regular_file(root: Path, name: str) -> Path:
    parts = PurePosixPath(name).parts if isinstance(name, str) else ()
    if not parts or any(part in (".", "..") or not EVIDENCE_NAME.fullmatch(part) for part in parts):
        raise ValueError("evidence attachment has an unsafe name")
    path = root / name
    try:
        resolved = path.resolve(strict=True)
    except FileNotFoundError as error:
        raise ValueError(f"evidence attachment is missing: {name}") from error
    if root.resolve() not in resolved.parents or path.is_symlink() or not resolved.is_file():
        raise ValueError(f"evidence attachment is not a regular root file: {name}")
    return resolved


def expected_packages(artifacts: Path, version: str, architecture: str) -> dict[str, dict]:
    expected = {}
    for format_name in FORMATS:
        name = f"CopyPaste-v{version}-linux-{architecture}.{format_name}"
        path = artifacts / name
        if not path.is_file() or path.is_symlink():
            raise ValueError(f"exact Linux artifact is missing or unsafe: {name}")
        expected[name] = {"sha256": digest(path), "size_bytes": path.stat().st_size}
    return expected


def assertion_set(upgrade_mode: object, session: object) -> set[str]:
    if upgrade_mode == "prior_release":
        assertions = ASSERTIONS
    elif upgrade_mode == "first_install_baseline":
        assertions = FIRST_INSTALL_ASSERTIONS
    else:
        raise ValueError("evidence upgrade mode is invalid")
    if session == "x11":
        return assertions | {X11_KEYBOARD_ASSERTION}
    if session == "wayland":
        return assertions | {WAYLAND_KEYBOARD_ASSERTION}
    raise ValueError("evidence session is invalid")


def verify_compositor_runtime(binding, receipt, native_format):
    required = {"schema", "producer_run_id", "commit", "runtime_id", "desktop", "architecture", "distribution", "format", "package", "runtime_receipt"}
    environment = receipt.get("environment")
    if (not isinstance(binding, dict) or set(binding) != required or binding.get("schema") != 1
            or binding.get("commit") != receipt.get("commit") or binding.get("desktop") != receipt.get("desktop")
            or binding.get("architecture") != receipt.get("architecture") or not isinstance(environment, dict)
            or binding.get("distribution") != {"id": environment.get("distribution"), "version": environment.get("distribution_version")} or binding.get("format") != native_format
            or not isinstance(binding.get("producer_run_id"), str) or not re.fullmatch(r"[1-9][0-9]*", binding["producer_run_id"])
            or not isinstance(binding.get("runtime_id"), str) or not binding["runtime_id"]):
        raise ValueError("compositor runtime binding differs from its scenario")
    for field in ("package", "runtime_receipt"):
        item = binding.get(field)
        if (not isinstance(item, dict) or set(item) != {"name", "sha256", "size_bytes"}
                or not isinstance(item["name"], str) or not EVIDENCE_NAME.fullmatch(item["name"])
                or not isinstance(item["sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", item["sha256"])
                or not isinstance(item["size_bytes"], int) or item["size_bytes"] <= 0):
            raise ValueError("compositor runtime binding artifact is invalid")


def verify_compositor_session(root: Path, receipt: dict) -> None:
    if receipt.get("session") != "wayland":
        if receipt.get("compositor_session") is not None:
            raise ValueError("X11 qualification must not claim private Wayland compositor evidence")
        return
    value = receipt.get("compositor_session")
    if not isinstance(value, dict) or set(value) != {"binding", "record"}:
        raise ValueError("private Wayland compositor evidence is incomplete")
    files = {}
    for key in ("binding", "record"):
        item = value[key]
        if not isinstance(item, dict) or set(item) != {"name", "sha256", "size_bytes"}:
            raise ValueError("private Wayland compositor attachment metadata is invalid")
        path = regular_file(root, item["name"])
        if item != {"name": path.name, "sha256": digest(path), "size_bytes": path.stat().st_size}:
            raise ValueError("private Wayland compositor attachment differs")
        files[key] = path
    binding = json.loads(files["binding"].read_text(encoding="utf-8"))
    record = json.loads(files["record"].read_text(encoding="utf-8"))
    if binding != receipt.get("compositor_runtime"):
        raise ValueError("private Wayland compositor binding differs from scenario")
    required = {"schema", "binding_sha256", "session", "runtime_id", "desktop", "pid", "executable", "mapped_private_libraries"}
    if (not isinstance(record, dict) or set(record) != required or record.get("schema") != 1
            or record.get("binding_sha256") != digest(files["binding"]) or record.get("session") != "wayland"
            or record.get("runtime_id") != binding.get("runtime_id") or record.get("desktop") != binding.get("desktop")
            or not isinstance(record.get("pid"), int) or record["pid"] <= 1
            or not isinstance(record.get("mapped_private_libraries"), list) or not record["mapped_private_libraries"]):
        raise ValueError("private Wayland compositor session record is invalid")
    marker = "libmutter" if binding["desktop"] == "GNOME" else "libkwin"
    if not any(isinstance(item, dict) and marker in str(item.get("path", "")).lower() for item in record["mapped_private_libraries"]):
        raise ValueError("private compositor library mapping is missing")


def verify_public_compositor_runtime(root: Path, version: str, commit: str) -> list[dict]:
    helper = Path(__file__).with_name("stage-compositor-runtime-release.py")
    receipt_path = root / "production-receipt.json"
    if not helper.is_file() or helper.is_symlink() or not receipt_path.is_file() or receipt_path.is_symlink():
        raise ValueError("signed public compositor runtime verifier or receipt is missing")
    try:
        public_receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
    except json.JSONDecodeError as error:
        raise ValueError("public compositor runtime receipt is not JSON") from error
    run_id = public_receipt.get("run_id") if isinstance(public_receipt, dict) else None
    if not isinstance(run_id, int) or run_id <= 0:
        raise ValueError("public compositor runtime receipt has no release run ID")
    verified = runpy.run_path(str(helper))["verify_public"](root, version, commit, str(run_id))
    if verified != public_receipt:
        raise ValueError("public compositor runtime receipt differs from verified public assets")
    companions = verified.get("companions")
    if not isinstance(companions, list) or len(companions) != len(RELEASE["BASELINES"]):
        raise ValueError("public compositor runtime companion matrix is incomplete")
    return companions


def verify_trace(root: Path, receipt: dict, architecture: str, desktop: str, session: str, version: str, commit: str, source_run_id: str, artifact_run_id: Optional[str], expected_assertions: set[str], previous_version: Optional[str], expected_previous: Optional[dict[str, dict]]) -> None:
    name = f"linux-native-{architecture}-{desktop.lower()}-{session}.trace.json"
    path = regular_file(root, name)
    trace = json.loads(path.read_text(encoding="utf-8"))
    identity = {
        "schema": 1, "version": version, "commit": commit,
        "source_run_id": str(source_run_id), "architecture": architecture,
        "desktop": desktop, "session": session,
    }
    if {key: trace.get(key) for key in identity} != identity:
        raise ValueError(f"scenario trace provenance differs: {name}")
    if artifact_run_id is not None and str(trace.get("artifact_run_id")) != str(artifact_run_id):
        raise ValueError(f"scenario trace artifact provenance differs: {name}")
    commands = trace.get("commands")
    if not isinstance(commands, list) or not commands:
        raise ValueError(f"scenario trace has no executed commands: {name}")
    covered = set()
    for command in commands:
        if not isinstance(command, dict) or command.get("returncode") != 0:
            raise ValueError(f"scenario trace has a failed command: {name}")
        argv = command.get("argv")
        assertions = command.get("assertions")
        if not isinstance(argv, list) or not argv or not all(isinstance(value, str) and value and len(value) <= 256 and "\n" not in value and "\r" not in value for value in argv):
            raise ValueError(f"scenario trace command is invalid: {name}")
        if argv[:2] == ["unix-ipc", "modules"]:
            raise ValueError(f"scenario trace must use typed IPC records: {name}")
        if any(value in TRACE_PLACEHOLDERS for value in argv) or argv[:2] == ["sh", "-ceu"]:
            raise ValueError(f"scenario trace command is a placeholder: {name}")
        if not isinstance(assertions, list) or not assertions or not all(item in expected_assertions for item in assertions):
            raise ValueError(f"scenario trace assertions are invalid: {name}")
        covered.update(assertions)
    ipc = trace.get("ipc")
    if not isinstance(ipc, list):
        raise ValueError(f"scenario trace has no typed IPC results: {name}")
    required = {
        "endpoint_category", "method", "operation", "request_sha256",
        "response_sha256", "success", "assertions",
    }
    module_rows = []
    for row in ipc:
        if not isinstance(row, dict) or not required <= set(row) or set(row) - (required | {"module_id", "enabled"}):
            raise ValueError(f"scenario typed IPC record is invalid: {name}")
        if (row["endpoint_category"] != MODULE_ENDPOINTS.get(row["operation"]) or row["method"] != "modules"
                or row["operation"] not in IPC_OPERATIONS or row["success"] is not True):
            raise ValueError(f"scenario typed IPC result is invalid: {name}")
        if not all(isinstance(row[key], str) and re.fullmatch(r"[0-9a-f]{64}", row[key]) for key in ("request_sha256", "response_sha256")):
            raise ValueError(f"scenario typed IPC digests are invalid: {name}")
        module_id = row.get("module_id")
        if row["operation"] == "list":
            if module_id is not None or "enabled" in row:
                raise ValueError(f"module list IPC record has lifecycle data: {name}")
        elif module_id not in MODULE_IDS:
            raise ValueError(f"module IPC record has an unknown module identity: {name}")
        if "enabled" in row and (row["operation"] != "set_enabled" or not isinstance(row["enabled"], bool)):
            raise ValueError(f"module IPC enabled state is invalid: {name}")
        assertions = row["assertions"]
        if not isinstance(assertions, list) or not assertions or not all(item in expected_assertions for item in assertions):
            raise ValueError(f"scenario typed IPC assertions are invalid: {name}")
        covered.update(assertions)
        if "modules" in assertions:
            module_rows.append(row)
    if "modules" in expected_assertions:
        if not module_rows:
            raise ValueError(f"scenario trace has no module lifecycle IPC evidence: {name}")
        for module_id in MODULE_IDS:
            rows = [row for row in module_rows if row.get("module_id") == module_id]
            if {row["operation"] for row in rows} < {"install", "invoke", "remove", "set_enabled"}:
                raise ValueError(f"scenario trace module lifecycle is incomplete for {module_id}: {name}")
            if {row.get("enabled") for row in rows if row["operation"] == "set_enabled"} != {True, False}:
                raise ValueError(f"scenario trace module enable lifecycle is incomplete for {module_id}: {name}")
        if not any(row.get("module_id") == "copypaste.semantic-search" and row["operation"] == "set_preferences" for row in module_rows):
            raise ValueError(f"scenario trace semantic setup is missing: {name}")
    verify_camera_media(trace.get("media"), trace.get("runtimes"), name)
    if covered != expected_assertions:
        raise ValueError(f"scenario trace does not execute every assertion: {name}")
    installation = trace.get("installation")
    required_installation = {"formats", "packages", "appimage_extract_argv", "native_install_argv"}
    if not isinstance(installation, dict) or set(installation) != required_installation:
        raise ValueError(f"scenario trace has no actual package installation record: {name}")
    formats = installation["formats"]
    if formats not in (["AppImage", "deb"], ["AppImage", "rpm"]) or formats != receipt.get("installed_formats"):
        raise ValueError(f"scenario trace installation formats differ: {name}")
    expected_packages = {item.get("name"): item for item in receipt.get("packages", []) if isinstance(item, dict)}
    selected = {package_name for package_name in expected_packages if package_name.rsplit(".", 1)[-1] in formats}
    reported = installation["packages"]
    reported_map = {item.get("name"): item for item in reported if isinstance(item, dict)} if isinstance(reported, list) else {}
    if len(reported_map) != len(reported) or set(reported_map) != selected:
        raise ValueError(f"scenario trace installation packages differ: {name}")
    for package_name, item in reported_map.items():
        format_name = package_name.rsplit(".", 1)[-1]
        source_path = item.get("path")
        if (not isinstance(source_path, str) or not Path(source_path).is_absolute() or Path(source_path).name != package_name
                or item != {"format": format_name, "name": package_name, "path": source_path, **expected_packages[package_name]}):
            raise ValueError(f"scenario trace installation digest differs: {name}")
    appimage = next(item for item in reported if item["format"] == "AppImage")
    native = next(item for item in reported if item["format"] != "AppImage")
    appimage_argv = installation["appimage_extract_argv"]
    native_argv = installation["native_install_argv"]
    if appimage_argv != ["env", "APPIMAGE_EXTRACT_AND_RUN=1", appimage["path"], "--appimage-extract"]:
        raise ValueError(f"scenario trace installation commands are invalid: {name}")
    expected_native_argv = (["sudo", "apt-get", "install", "--yes", native["path"]]
                            if native["format"] == "deb" else ["sudo", "dnf", "--assumeyes", "install", native["path"]])
    if native_argv != expected_native_argv:
        raise ValueError(f"scenario trace native package manager command differs: {name}")
    if not any(command["argv"] == appimage_argv and "package_install" in command["assertions"] for command in commands):
        raise ValueError(f"scenario trace AppImage installation command was not executed: {name}")
    if not any(command["argv"] == native_argv and "package_install" in command["assertions"] for command in commands):
        raise ValueError(f"scenario trace native installation command was not executed: {name}")
    upgrade = trace.get("upgrade")
    if receipt.get("upgrade") != upgrade:
        raise ValueError(f"scenario trace upgrade record differs from its receipt: {name}")
    if receipt.get("upgrade_mode") == "first_install_baseline":
        if upgrade is not None:
            raise ValueError(f"first-install scenario has an unexpected upgrade record: {name}")
    else:
        if previous_version is None or expected_previous is None:
            raise ValueError(f"prior-release scenario lacks exact prior artifacts: {name}")
        if not isinstance(upgrade, dict) or set(upgrade) != {"prior", "current", "seeds"}:
            raise ValueError(f"scenario trace has no prior-to-current upgrade record: {name}")
        current = upgrade["current"]
        if current != {
            "version": version,
            "packages": installation["packages"],
            "appimage_extract_argv": installation["appimage_extract_argv"],
            "native_install_argv": installation["native_install_argv"],
        }:
            raise ValueError(f"scenario trace upgrade current transition differs from installation: {name}")
        prior = upgrade["prior"]
        if (not isinstance(prior, dict) or set(prior) != {"version", "packages", "appimage_extract_argv", "native_install_argv"}
                or prior["version"] != previous_version):
            raise ValueError(f"scenario trace prior upgrade transition is invalid: {name}")
        prior_packages = prior["packages"]
        prior_map = {item.get("name"): item for item in prior_packages if isinstance(item, dict)} if isinstance(prior_packages, list) else {}
        selected_prior = {package_name for package_name in expected_previous if package_name.rsplit(".", 1)[-1] in formats}
        if len(prior_map) != len(prior_packages) or set(prior_map) != selected_prior:
            raise ValueError(f"scenario trace prior upgrade packages differ: {name}")
        for package_name, item in prior_map.items():
            format_name = package_name.rsplit(".", 1)[-1]
            source_path = item.get("path")
            if (not isinstance(source_path, str) or not Path(source_path).is_absolute() or Path(source_path).name != package_name
                    or item != {"format": format_name, "name": package_name, "path": source_path, **expected_previous[package_name]}):
                raise ValueError(f"scenario trace prior upgrade digest differs: {name}")
        prior_appimage = next(item for item in prior_packages if item["format"] == "AppImage")
        prior_native = next(item for item in prior_packages if item["format"] != "AppImage")
        expected_prior_appimage = ["env", "APPIMAGE_EXTRACT_AND_RUN=1", prior_appimage["path"], "--appimage-extract"]
        expected_prior_native = (["sudo", "apt-get", "install", "--yes", prior_native["path"]]
                                 if prior_native["format"] == "deb" else ["sudo", "dnf", "--assumeyes", "install", prior_native["path"]])
        if prior["appimage_extract_argv"] != expected_prior_appimage or prior["native_install_argv"] != expected_prior_native:
            raise ValueError(f"scenario trace prior upgrade commands are invalid: {name}")
        for argv in (expected_prior_appimage, expected_prior_native):
            if not any(command["argv"] == argv and "package_upgrade" in command["assertions"] and "package_install" not in command["assertions"] for command in commands):
                raise ValueError(f"scenario trace prior package command was not executed as an upgrade: {name}")
        seeds = upgrade["seeds"]
        if not isinstance(seeds, list) or len(seeds) != 2 or {seed.get("format") for seed in seeds if isinstance(seed, dict)} != set(formats):
            raise ValueError(f"scenario trace upgrade canary seeds are incomplete: {name}")
        for seed in seeds:
            if not isinstance(seed, dict) or set(seed) != {"format", "source_executable", "canary"}:
                raise ValueError(f"scenario trace upgrade canary seed is invalid: {name}")
            executable = seed["source_executable"]
            canary = seed["canary"]
            if (not isinstance(executable, dict) or set(executable) != {"path", "sha256", "size_bytes"}
                    or not isinstance(executable["path"], str) or not Path(executable["path"]).is_absolute()
                    or not isinstance(executable["sha256"], str) or not re.fullmatch(r"[0-9a-f]{64}", executable["sha256"])
                    or not isinstance(executable["size_bytes"], int) or executable["size_bytes"] <= 0):
                raise ValueError(f"scenario trace upgrade canary source is invalid: {name}")
            suffix = "/appimage-prior/squashfs-root/usr/lib/copypaste/copypaste" if seed["format"] == "AppImage" else "/usr/lib/copypaste/copypaste"
            if not executable["path"].endswith(suffix):
                raise ValueError(f"scenario trace upgrade canary source is not the prior runtime: {name}")
            if (not isinstance(canary, dict) or set(canary) != {"id", "content_sha256", "executable_sha256"}
                    or not isinstance(canary["id"], str) or not canary["id"]
                    or canary["content_sha256"] != UPGRADE_CANARY_SHA256
                    or canary["executable_sha256"] != executable["sha256"]):
                raise ValueError(f"scenario trace upgrade canary does not bind its source: {name}")
    runtimes = trace.get("runtimes")
    if not isinstance(runtimes, list) or len(runtimes) != 2 or [row.get("format") if isinstance(row, dict) else None for row in runtimes] != formats:
        raise ValueError(f"scenario trace has incomplete runtime records: {name}")
    expected_names = {"copypaste", "copypaste-daemon", "copypaste-cli"}
    baseline = None
    for runtime in runtimes:
        if set(runtime) != {"format", "gui_owned_daemon", "executables"} or runtime["gui_owned_daemon"] is not True:
            raise ValueError(f"scenario runtime record is invalid: {name}")
        executables = runtime["executables"]
        if not isinstance(executables, dict) or set(executables) != expected_names:
            raise ValueError(f"scenario runtime executable inventory is incomplete: {name}")
        identity = {}
        for executable, item in executables.items():
            if (not isinstance(item, dict) or set(item) != {"path", "sha256", "size_bytes"}
                    or not isinstance(item["path"], str) or not Path(item["path"]).is_absolute()
                    or Path(item["path"]).name != executable or not isinstance(item["size_bytes"], int)
                    or item["size_bytes"] <= 0 or not isinstance(item["sha256"], str)
                    or not re.fullmatch(r"[0-9a-f]{64}", item["sha256"])):
                raise ValueError(f"scenario runtime executable provenance is invalid: {name}")
            if ((runtime["format"] == "AppImage" and "/squashfs-root/usr/lib/copypaste/" not in item["path"])
                    or (runtime["format"] != "AppImage" and item["path"] != f"/usr/lib/copypaste/{executable}")):
                raise ValueError(f"scenario runtime record does not identify its installed format: {name}")
            identity[executable] = (item["sha256"], item["size_bytes"])
        if baseline is None:
            baseline = identity
        elif identity != baseline:
            raise ValueError(f"portable and installed-native runtime executables differ: {name}")
    if receipt.get("trace") != {"name": name, "sha256": digest(path), "size_bytes": path.stat().st_size}:
        raise ValueError(f"receipt does not bind its scenario trace: {name}")


def verify(root: Path, artifacts: Path, version: str, commit: str, source_run_id: str, artifact_run_id: Optional[str] = None, compositor_runtime: Optional[Path] = None, previous_artifacts: Optional[Path] = None, previous_version: Optional[str] = None) -> None:
    root = root.resolve(strict=True)
    artifacts = artifacts.resolve(strict=True)
    if (previous_artifacts is None) != (previous_version is None):
        raise ValueError("prior artifact directory and version must be supplied together")
    if previous_artifacts is not None:
        previous_artifacts = previous_artifacts.resolve(strict=True)
    companions = verify_public_compositor_runtime(compositor_runtime.resolve(strict=True), version, commit) if compositor_runtime else None
    seen = set()
    installed_coverage = {(architecture, format_name): 0 for architecture in ARCHITECTURES for format_name in FORMATS}
    for architecture in ARCHITECTURES:
        expected = expected_packages(artifacts, version, architecture)
        expected_previous = (expected_packages(previous_artifacts, previous_version, architecture)
                             if previous_artifacts is not None else None)
        for desktop in DESKTOPS:
            for session in SESSIONS:
                name = f"linux-native-{architecture}-{desktop.lower()}-{session}.json"
                receipt_path = regular_file(root, name)
                receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
                identity = (receipt.get("architecture"), receipt.get("desktop"), receipt.get("session"))
                if identity != (architecture, desktop, session):
                    raise ValueError(f"invalid evidence identity: {name}")
                if (receipt.get("schema"), receipt.get("version"), receipt.get("commit"), str(receipt.get("source_run_id"))) != (1, version, commit, str(source_run_id)):
                    raise ValueError(f"evidence provenance differs: {name}")
                if artifact_run_id is not None and str(receipt.get("artifact_run_id")) != str(artifact_run_id):
                    raise ValueError(f"evidence artifact provenance differs: {name}")
                installed_formats = receipt.get("installed_formats")
                environment = receipt.get("environment")
                if not isinstance(installed_formats, list) or set(installed_formats) not in ({"AppImage", "deb"}, {"AppImage", "rpm"}):
                    raise ValueError(f"evidence installed formats are invalid: {name}")
                if not isinstance(environment, dict) or not isinstance(environment.get("distribution"), str) or not isinstance(environment.get("distribution_version"), str):
                    raise ValueError(f"evidence runtime environment is invalid: {name}")
                native_format = next(format_name for format_name in installed_formats if format_name != "AppImage")
                if (native_format == "deb" and environment["distribution"] not in {"ubuntu", "debian"}) or (native_format == "rpm" and environment["distribution"] != "fedora"):
                    raise ValueError(f"evidence native package manager differs from runtime: {name}")
                trace_path = regular_file(root, f"linux-native-{architecture}-{desktop.lower()}-{session}.trace.json")
                trace = json.loads(trace_path.read_text(encoding="utf-8"))
                if receipt.get("compositor_runtime") != trace.get("compositor_runtime"):
                    raise ValueError(f"compositor runtime binding differs from trace: {name}")
                if receipt.get("compositor_session") != trace.get("compositor_session"):
                    raise ValueError(f"compositor session evidence differs from trace: {name}")
                verify_compositor_runtime(receipt.get("compositor_runtime"), receipt, native_format)
                verify_compositor_session(root, receipt)
                if companions is not None:
                    binding = receipt["compositor_runtime"]
                    matches = [entry for entry in companions if entry.get("desktop") == desktop and entry.get("architecture") == architecture and entry.get("format") == native_format]
                    if len(matches) != 1 or any(binding[field] != matches[0][field] for field in ("package", "runtime_receipt", "runtime_id")):
                        raise ValueError(f"row compositor runtime binding differs from public signed companion: {name}")
                for format_name in installed_formats:
                    installed_coverage[(architecture, format_name)] += 1
                expected_assertions = assertion_set(receipt.get("upgrade_mode"), session)
                assertions = receipt.get("assertions")
                if not isinstance(assertions, dict) or set(assertions) != expected_assertions or any(value is not True for value in assertions.values()):
                    raise ValueError(f"evidence assertions are incomplete: {name}")
                packages = receipt.get("packages")
                if not isinstance(packages, list) or len(packages) != len(expected):
                    raise ValueError(f"evidence package inventory is incomplete: {name}")
                package_map = {package.get("name"): package for package in packages if isinstance(package, dict)}
                if len(package_map) != len(packages) or set(package_map) != set(expected):
                    raise ValueError(f"evidence package inventory does not match its architecture: {name}")
                for package_name, package in package_map.items():
                    if package != {"name": package_name, **expected[package_name]}:
                        raise ValueError(f"evidence package does not bind exact artifact bytes: {name}")
                previous_packages = receipt.get("previous_packages")
                if receipt.get("upgrade_mode") == "prior_release":
                    if expected_previous is None:
                        raise ValueError(f"prior-release evidence lacks exact prior artifacts: {name}")
                    previous_map = {package.get("name"): package for package in previous_packages if isinstance(package, dict)} if isinstance(previous_packages, list) else {}
                    if len(previous_map) != len(previous_packages) or set(previous_map) != set(expected_previous):
                        raise ValueError(f"evidence prior package inventory does not match its architecture: {name}")
                    for package_name, package in previous_map.items():
                        if package != {"name": package_name, **expected_previous[package_name]}:
                            raise ValueError(f"evidence prior package does not bind exact artifact bytes: {name}")
                elif previous_packages != []:
                    raise ValueError(f"first-install evidence has unexpected prior packages: {name}")
                evidence = receipt.get("evidence")
                if not isinstance(evidence, list) or not evidence:
                    raise ValueError(f"evidence attachments are missing: {name}")
                evidence_names = set()
                for item in evidence:
                    if not isinstance(item, dict) or set(item) != {"name", "sha256", "size_bytes"}:
                        raise ValueError(f"evidence attachment metadata is invalid: {name}")
                    path = regular_file(root, item["name"])
                    if item["name"] in evidence_names or item["sha256"] != digest(path) or item["size_bytes"] != path.stat().st_size:
                        raise ValueError(f"evidence attachment differs from its receipt: {name}")
                    evidence_names.add(item["name"])
                for format_name in installed_formats:
                    verify_capability_report(root, evidence_names, architecture,
                                             desktop, session, format_name)
                verify_trace(root, receipt, architecture, desktop, session, version, commit, source_run_id, artifact_run_id, expected_assertions, previous_version, expected_previous)
                seen.add(identity)
    if len(seen) != len(ARCHITECTURES) * len(DESKTOPS) * len(SESSIONS):
        raise ValueError("native qualification matrix is incomplete")
    if any(count < len(SESSIONS) for count in installed_coverage.values()):
        raise ValueError("native package formats were not installed in every released session")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", required=True, type=Path)
    parser.add_argument("--artifacts", required=True, type=Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--source-run-id", required=True)
    parser.add_argument("--artifact-run-id")
    parser.add_argument("--compositor-runtime", required=True, type=Path)
    parser.add_argument("--previous-artifacts", type=Path)
    parser.add_argument("--previous-version")
    args = parser.parse_args()
    verify(args.root, args.artifacts, args.version, args.commit, args.source_run_id, args.artifact_run_id, args.compositor_runtime, args.previous_artifacts, args.previous_version)
    print("verified full exact-artifact Linux desktop qualification")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
