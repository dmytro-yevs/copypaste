#!/usr/bin/env python3
"""Check an Android manifest against the sideloading and target-SDK policy.

CopyPaste is installed from browsers and file managers. Play Protect blocks
such installs when the APK requests SMS access, a notification listener or an
accessibility service, so those capabilities live only in companion APKs.
Android 17 also blocks local network traffic for apps targeting API 37 unless
they declare ACCESS_LOCAL_NETWORK, and Android asks apps with lower targets not
to declare it. Without USE_BIOMETRIC the system refuses the unlock prompt, so
App lock and secret clips would never open. PLATFORM_POLICIES.md records the sources.

Usage: android_manifest_policy.py {main,sms-companion} <manifest.xml or ->
The manifest is a merged source manifest or `apkanalyzer manifest print`.
"""

import argparse
import sys
import xml.etree.ElementTree as ElementTree

ANDROID = "{http://schemas.android.com/apk/res/android}"
LOCAL_NETWORK = "android.permission.ACCESS_LOCAL_NETWORK"
LOCAL_NETWORK_TARGET = 37
USE_BIOMETRIC = "android.permission.USE_BIOMETRIC"
SMS_PERMISSIONS = frozenset(
    "android.permission." + name
    for name in ("READ_SMS", "RECEIVE_SMS", "SEND_SMS", "RECEIVE_MMS", "RECEIVE_WAP_PUSH")
)
# Bound service permission or intent action that registers each blocked capability.
BLOCKED_SERVICES = {
    "an accessibility service": (
        "android.permission.BIND_ACCESSIBILITY_SERVICE",
        "android.accessibilityservice.AccessibilityService",
    ),
    "a notification listener": (
        "android.permission.BIND_NOTIFICATION_LISTENER_SERVICE",
        "android.service.notification.NotificationListenerService",
    ),
}


def _permissions(root):
    tags = ("uses-permission", "uses-permission-sdk-23")
    return {
        element.get(ANDROID + "name")
        for tag in tags
        for element in root.iter(tag)
        if element.get(ANDROID + "name")
    }


def _target_sdk(root):
    for element in root.iter("uses-sdk"):
        value = element.get(ANDROID + "targetSdkVersion")
        if value is not None:
            return int(value)
    return None


def main_app_violations(root):
    """Problems that would block a sideloaded install or break LAN sync."""
    problems = []
    permissions = _permissions(root)
    for permission in sorted(permissions & SMS_PERMISSIONS):
        problems.append(f"requests {permission}; SMS access belongs in the SMS companion")
    if USE_BIOMETRIC not in permissions:
        problems.append(f"{USE_BIOMETRIC} is missing; App lock and secret clips could not unlock")
    for service in root.iter("service"):
        name = service.get(ANDROID + "name", "<unnamed>")
        actions = {
            action.get(ANDROID + "name")
            for action in service.iter("action")
        }
        for capability, (bind_permission, action) in BLOCKED_SERVICES.items():
            if service.get(ANDROID + "permission") == bind_permission or action in actions:
                problems.append(f"{name} is {capability}; move it to a companion app")
    target = _target_sdk(root)
    if target is None:
        problems.append("targetSdkVersion is missing; check a merged manifest")
    elif target >= LOCAL_NETWORK_TARGET and LOCAL_NETWORK not in permissions:
        problems.append(f"targetSdkVersion {target} needs {LOCAL_NETWORK} for LAN sync")
    elif target < LOCAL_NETWORK_TARGET and LOCAL_NETWORK in permissions:
        problems.append(f"declare {LOCAL_NETWORK} only with targetSdkVersion {LOCAL_NETWORK_TARGET}+")
    return problems


def sms_companion_violations(root):
    """Android 17 withholds standard OTP SMS for three hours from API 37 targets."""
    target = _target_sdk(root)
    if target is None:
        return ["targetSdkVersion is missing; check a merged manifest"]
    if target >= LOCAL_NETWORK_TARGET:
        return [f"targetSdkVersion {target} delays OTP SMS by three hours; keep it at 36"]
    return []


def check(kind, text):
    root = ElementTree.fromstring(text)
    if kind == "main":
        return main_app_violations(root)
    return sms_companion_violations(root)


def run(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("kind", choices=("main", "sms-companion"))
    parser.add_argument("manifest")
    arguments = parser.parse_args(argv)
    if arguments.manifest == "-":
        text = sys.stdin.read()
    else:
        with open(arguments.manifest, encoding="utf-8") as handle:
            text = handle.read()
    problems = check(arguments.kind, text)
    for problem in problems:
        print(f"ERROR: Android manifest policy: {problem}", file=sys.stderr)
    if not problems:
        print(f"Android manifest policy: {arguments.kind} manifest passes")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(run())
