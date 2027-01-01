import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "release"))
import windows_signing_coverage as coverage

THUMBPRINT = "AB" * 20


def signed(path, thumbprint=THUMBPRINT, status="Valid", timestamped=True):
    return {"path": path, "signed": True, "status": status, "thumbprint": thumbprint,
            "subject": "CN=CopyPaste", "timestamped": timestamped, "imports": []}


def unsigned(path, *imports):
    return {"path": path, "signed": False, "status": "NotSigned", "thumbprint": None,
            "subject": None, "timestamped": False, "imports": list(imports)}


class WindowsSigningCoverageTest(unittest.TestCase):
    def setUp(self):
        self.manifest = coverage.load_manifest(ROOT / "packaging/windows/signing.json")
        self.own = self.manifest["sets"]["application"]["own"]

    def release(self, *extra):
        return {"files": [signed(name) for name in self.own] + [
            unsigned("flutter_windows.dll"), unsigned("window_manager_plugin.dll"),
            *(unsigned(name) for name in self.manifest["module_host_libraries"]), *extra]}

    def test_external_release_signs_own_binaries_and_reports_upstream_ones(self):
        errors, rows = coverage.evaluate(self.manifest, "application", self.release(), "external",
                                         THUMBPRINT, require_complete=True)
        self.assertEqual(errors, [])
        upstream = {row["path"]: row["signer"] for row in rows if row["kind"] == "upstream"}
        self.assertEqual(upstream["flutter_windows.dll"], "unsigned")
        self.assertEqual(upstream["window_manager_plugin.dll"], "unsigned")
        self.assertIn("Smart App Control", coverage.render("application", "external", errors, rows))

    def test_own_binary_without_the_release_signature_fails(self):
        inventory = self.release()
        inventory["files"][1] = signed(self.own[1], thumbprint="CD" * 20)
        inventory["files"][2] = signed(self.own[2], timestamped=False)
        inventory["files"][3] = unsigned(self.own[3])
        errors, _ = coverage.evaluate(self.manifest, "application", inventory, "external", THUMBPRINT)
        self.assertEqual(len(errors), 3)
        self.assertIn("another certificate", errors[0])
        self.assertIn("no timestamp", errors[1])
        self.assertIn("is not signed", errors[2])

    def test_unclassified_or_missing_binaries_fail_even_without_signing(self):
        inventory = {"files": [unsigned("CopyPaste.exe"), unsigned("tools/helper.exe")]}
        errors, _ = coverage.evaluate(self.manifest, "application", inventory, "unsigned",
                                      require_complete=True)
        self.assertTrue(any("tools/helper.exe" in error and "does not classify" in error for error in errors))
        self.assertTrue(any(error.startswith("copypaste-daemon.exe is missing") for error in errors))

    def test_import_that_neither_windows_nor_the_release_provides_fails(self):
        plugin = unsigned("camera_plugin.dll", "MSVCP140.dll", "absent.dll")
        inventory = self.release(plugin, unsigned("dartjni.dll", "jvm.dll", "VCRUNTIME140.dll"))
        errors, _ = coverage.evaluate(self.manifest, "application", inventory, "external", THUMBPRINT)
        self.assertEqual(errors, ["camera_plugin.dll imports absent.dll, "
                                  "which neither Windows nor the release provides"])
        # A debug build imports the debug name of the runtime that the release needs.
        debug = {"files": [unsigned("CopyPaste.exe", "VCRUNTIME140_1D.dll")]}
        errors, _ = coverage.evaluate(self.manifest, "application", debug, "unsigned")
        self.assertEqual(len(errors), 1)
        self.assertIn("imports vcruntime140_1.dll", errors[0])

    def test_self_signed_release_certificate_needs_explicit_permission(self):
        inventory = {"files": [signed("bin/module.dll", status="UnknownError"),
                               signed("bin/onnxruntime.dll", thumbprint="EF" * 20)]}
        errors, _ = coverage.evaluate(self.manifest, "module", inventory, "local", THUMBPRINT)
        self.assertEqual(errors, ["bin/module.dll has signature status UnknownError; "
                                  "it must carry the release signature"])
        errors, _ = coverage.evaluate(self.manifest, "module", inventory, "local", THUMBPRINT,
                                      allow_untrusted_root=True, require_complete=True)
        self.assertEqual(errors, [])

    def test_command_line_appends_the_report_and_fails_on_errors(self):
        with tempfile.TemporaryDirectory() as directory:
            inventory = Path(directory) / "inventory.json"
            summary = Path(directory) / "summary.md"
            inventory.write_text(json.dumps({"files": [unsigned("Setup-helper.exe")]}), encoding="utf-8")
            status = coverage.main(["--manifest", str(ROOT / "packaging/windows/signing.json"),
                                    "--set", "installer", "--inventory", str(inventory),
                                    "--mode", "unsigned", "--summary", str(summary)])
            self.assertEqual(status, 1)
            self.assertIn("ERROR: Setup-helper.exe", summary.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
