from pathlib import Path
import runpy
import unittest

ROOT = Path(__file__).resolve().parents[3]
SMOKE = runpy.run_path(str(ROOT / "scripts/ci/android-app-smoke.py"))

BADGING = """package: name='com.example.app' versionCode='7' versionName='1.2.3' platformBuildVersionName='16'
sdkVersion:'24'
uses-permission: name='android.permission.INTERNET'
uses-permission: name='android.permission.POST_NOTIFICATIONS'
launchable-activity: name='com.example.app.MainActivity'  label='Example' icon=''
native-code: 'arm64-v8a' 'x86_64'
"""

LOGCAT = """--------- beginning of main
12-06 10:00:00.100  4242  4242 I CopyPasteRuntime: Runtime ready
12-06 10:00:00.200  4243  4243 I CopyPasteRuntime: Runtime ready
12-06 10:00:01.000  4242  4260 E AndroidRuntime: FATAL EXCEPTION: worker
12-06 10:00:01.001  4242  4260 E AndroidRuntime: Process: com.example.app, PID: 4242
12-06 10:00:01.002   500   600 E ActivityManager: ANR in com.example.app:inference
12-06 10:00:01.003   500   600 I ActivityManager: Process com.example.other (pid 77) has died: fg TOP
"""

DUMP = """<?xml version='1.0' encoding='UTF-8' standalone='yes' ?><hierarchy rotation="0">
<node index="0" text="" resource-id="" class="android.widget.FrameLayout" package="com.example.app">
<node index="0" text="" resource-id="onboarding" class="android.view.View" package="com.example.app"/>
<node index="1" text="" resource-id="app-shell" class="android.view.View" package="com.android.systemui"/>
</node></hierarchy>"""


class AndroidAppSmokeTest(unittest.TestCase):
    def test_badging_names_package_launcher_permissions_and_abis(self):
        badging = SMOKE["parse_badging"](BADGING)
        self.assertEqual(badging["package"], "com.example.app")
        self.assertEqual(badging["launcher"], "com.example.app.MainActivity")
        self.assertIn("android.permission.POST_NOTIFICATIONS", badging["permissions"])
        self.assertEqual(badging["abis"], ["arm64-v8a", "x86_64"])

    def test_resolved_launcher_is_expanded_to_its_full_class(self):
        output = "priority=0 preferredOrder=0 match=0x108000\ncom.example.app/.MainActivity\n"
        self.assertEqual(SMOKE["parse_resolved_launcher"](output, "com.example.app"),
                         "com.example.app/com.example.app.MainActivity")
        with self.assertRaises(SMOKE["SmokeFailure"]):
            SMOKE["parse_resolved_launcher"]("No activity found\n", "com.example.app")

    def test_launch_succeeds_only_with_an_ok_status_and_no_error(self):
        self.assertTrue(SMOKE["start_succeeded"]("Starting: Intent { }\nStatus: ok\nLaunchState: COLD\nComplete\n"))
        self.assertFalse(SMOKE["start_succeeded"]("Starting: Intent { }\nError: Activity class does not exist.\n"))

    def test_runtime_readiness_is_read_only_from_the_observed_process(self):
        entries = SMOKE["parse_logcat"](LOGCAT)
        self.assertEqual(SMOKE["runtime_state"](entries, 4242), "ready")
        self.assertIsNone(SMOKE["runtime_state"](entries, 9999))
        unavailable = SMOKE["parse_logcat"]("12-06 10:00:00.100  1  1 E CopyPasteRuntime: Runtime unavailable\n")
        self.assertEqual(SMOKE["runtime_state"](unavailable, 1), "unavailable")

    def test_crashes_of_any_package_process_are_reported_and_others_are_not(self):
        evidence = SMOKE["crash_evidence"](SMOKE["parse_logcat"](LOGCAT), "com.example.app", 4242)
        self.assertEqual(len(evidence), 3)
        self.assertTrue(any("ANR in com.example.app:inference" in line for line in evidence))
        self.assertFalse(any("com.example.other" in line for line in evidence))

    def test_screen_identifiers_belong_to_the_package(self):
        self.assertEqual(SMOKE["screen_identifiers"](DUMP, "com.example.app"), {"onboarding"})
        self.assertEqual(SMOKE["screen_identifiers"]("ERROR: could not get idle state.", "com.example.app"), set())

    def test_resumed_activity_comes_from_the_top_resumed_record(self):
        dumpsys = ("  ResumedActivity: ActivityRecord{1f u0 com.android.launcher3/.Launcher t1}\n"
                   "  topResumedActivity=ActivityRecord{2b1c1b5 u0 com.example.app/.MainActivity t7}\n")
        self.assertEqual(SMOKE["resumed_component"](dumpsys), "com.example.app/com.example.app.MainActivity")

    def test_first_screen_identifiers_match_the_application_constants(self):
        constants = (ROOT / "apps/copypaste_flutter/lib/shared/semantic_identifiers.dart").read_text(encoding="utf-8")
        for identifier in SMOKE["FIRST_SCREEN_IDENTIFIERS"]:
            self.assertIn(f"= '{identifier}';", constants)


if __name__ == "__main__":
    unittest.main()
