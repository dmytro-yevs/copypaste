from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "ci"))
import android_manifest_policy as policy

MAIN = ROOT / "apps/copypaste_flutter/android/app/src/main/AndroidManifest.xml"
SMS = ROOT / "apps/copypaste_flutter/android/sms/src/main/AndroidManifest.xml"
USES_SDK = '<uses-sdk android:minSdkVersion="29" android:targetSdkVersion="{}" />'


def merged(path, target, extra=""):
    """The source manifest as the merger emits it: with uses-sdk injected."""
    text = path.read_text(encoding="utf-8")
    head, tail = text.split("<application", 1)
    return head + USES_SDK.format(target) + extra + "<application" + tail


class AndroidManifestPolicyTest(unittest.TestCase):
    def test_current_main_manifest_passes(self):
        self.assertEqual(policy.check("main", merged(MAIN, 36)), [])

    def test_blocked_capabilities_are_reported(self):
        services = (
            '<uses-permission android:name="android.permission.RECEIVE_SMS" />'
            '<application><service android:name=".Reader"'
            ' android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE" />'
            '<service android:name=".Listener"><intent-filter><action'
            ' android:name="android.service.notification.NotificationListenerService" />'
            "</intent-filter></service></application>"
        )
        problems = policy.check("main", merged(MAIN, 36, services))
        self.assertEqual(len(problems), 3, problems)
        self.assertIn("RECEIVE_SMS", problems[0])
        self.assertIn(".Reader is an accessibility service", problems[1])
        self.assertIn(".Listener is a notification listener", problems[2])

    def test_missing_biometric_permission_is_reported(self):
        manifest = merged(MAIN, 36).replace("android.permission.USE_BIOMETRIC", "example.OTHER")
        self.assertIn("USE_BIOMETRIC is missing", policy.check("main", manifest)[0])

    def test_local_network_permission_follows_target(self):
        permission = '<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />'
        self.assertIn("needs", policy.check("main", merged(MAIN, 37))[0])
        self.assertEqual(policy.check("main", merged(MAIN, 37, permission)), [])
        self.assertIn("only with", policy.check("main", merged(MAIN, 36, permission))[0])

    def test_sms_companion_keeps_otp_delivery_target(self):
        self.assertEqual(policy.check("sms-companion", merged(SMS, 36)), [])
        self.assertIn("three hours", policy.check("sms-companion", merged(SMS, 37))[0])


if __name__ == "__main__":
    unittest.main()
