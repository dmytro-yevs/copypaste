import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


SPEC = importlib.util.spec_from_file_location(
    "publish_qualified_release", Path(__file__).parents[1] / "publish-qualified-release.py"
)
publisher = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(publisher)


class QualifiedModulePublisherTest(unittest.TestCase):
    def test_waits_for_new_draft_to_appear_in_release_inventory(self):
        release = {"id": 123, "draft": True}
        with patch.object(publisher.publisher, "find_release", side_effect=[None, release]) as find, \
                patch.object(publisher.time, "sleep") as sleep:
            self.assertIs(publisher.wait_for_created_release("dmytro-yevs/copypaste", "tag"), release)
        self.assertEqual(find.call_count, 2)
        sleep.assert_called_once_with(1)

    def test_accepts_only_first_party_versioned_module_tag(self):
        with tempfile.TemporaryDirectory() as directory:
            manifest = Path(directory) / "module.json"
            manifest.write_text(json.dumps({"id": "copypaste.sms-codes", "version": "0.1.21"}))
            self.assertEqual(publisher.module_tag(manifest), "module-copypaste.sms-codes-v0.1.21")
            for module_id, version in (("copypaste.foreign", "0.1.21"),
                                       ("copypaste.supabase", "0.1.21-evil")):
                manifest.write_text(json.dumps({"id": module_id, "version": version}))
                with self.assertRaises(ValueError):
                    publisher.module_tag(manifest)

    def test_rejects_any_qualification_artifact_that_is_not_a_package_or_receipt(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            module = json.loads((publisher.ROOT / "modules/sms-codes/module.json").read_text())
            for architecture in ("arm", "aarch64", "x86_64"):
                package = root / f"CopyPasteModule-{module['id']}-v{module['version']}-android-{architecture}.cpmodule"
                package.write_bytes(b"package")
            package.with_name(package.name + ".receipt.json").write_text("{}")
            self.assertEqual(publisher.qualified_paths(root, module), sorted(root.iterdir()))
            (root / "qualification.apk").write_bytes(b"test-only")
            with self.assertRaisesRegex(ValueError, "unexpected artifact"):
                publisher.qualified_paths(root, module)

    def test_draft_recovery_rejects_a_different_tag_or_commit(self):
        tag = "module-copypaste.supabase-v0.1.21"
        commit = "a" * 40
        release = {"id": 123, "tag_name": tag, "target_commitish": commit,
                   "draft": True, "prerelease": False}
        publisher.validate_release(release, tag, commit)
        for change in ({"tag_name": "module-copypaste.supabase-v0.1.20"},
                       {"target_commitish": "b" * 40}, {"prerelease": True},
                       {"id": 0}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                publisher.validate_release(release | change, tag, commit)

    def test_keeps_a_published_version_only_when_it_supports_the_application(self):
        tag = "module-copypaste.sms-codes-v0.1.1"
        manifest = publisher.ROOT / "modules/sms-codes/module.json"
        module = {"id": "copypaste.sms-codes", "version": "0.1.1"}
        release = {"id": 7, "tag_name": tag, "target_commitish": "b" * 40,
                   "draft": False, "prerelease": False}
        published = {"id": "copypaste.sms-codes", "version": "0.1.1", "app_versions": ">=0.1.0, <2.0.0",
                     "supported_platforms": ["android"]}
        release["assets"] = [{"name": name} for name in publisher.release_files(published)]
        with patch.object(publisher.subprocess, "check_output", return_value=json.dumps(published)):
            self.assertTrue(publisher.kept_release("r/r", release, tag, manifest, module, "0.1.1"))
            self.assertFalse(publisher.kept_release("r/r", release, tag, manifest, module, "2.0.0"))
            self.assertFalse(publisher.kept_release("r/r", release | {"draft": True}, tag, manifest, module, "0.1.1"))
            incomplete = release | {"assets": release["assets"][1:]}
            self.assertFalse(publisher.kept_release("r/r", incomplete, tag, manifest, module, "0.1.1"))

    def test_a_kept_version_publishes_nothing_and_needs_no_rebuilt_package(self):
        manifest = publisher.ROOT / "modules/ocr/module.json"
        release = {"id": 7, "draft": False, "prerelease": False}
        with tempfile.TemporaryDirectory() as directory, \
                patch.object(publisher.publisher, "find_release", return_value=release), \
                patch.object(publisher, "kept_release", return_value=True) as kept, \
                patch.object(publisher.subprocess, "run") as run:
            publisher.publish("dmytro-yevs/copypaste", Path(directory), manifest, "a" * 40, "1")
            run.assert_not_called()
            kept.return_value = False
            with self.assertRaisesRegex(ValueError, "missing or invalid"):
                publisher.publish("dmytro-yevs/copypaste", Path(directory), manifest, "a" * 40, "1")


if __name__ == "__main__":
    unittest.main()
