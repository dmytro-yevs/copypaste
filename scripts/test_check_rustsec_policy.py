#!/usr/bin/env python3
import datetime
import pathlib
import tempfile
import unittest

import check_rustsec_policy as policy_check


def finding(advisory="RUSTSEC-2024-0429", package="glib", version="0.18.5"):
    return {
        "advisory": {
            "id": advisory,
            "aliases": ["GHSA-wrw7-89jp-8q8g"],
        },
        "package": {"name": package, "version": version},
    }


class RustsecPolicyTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.temporary.name)
        decision = self.root / "config/reviewed-decisions/decision.md"
        decision.parent.mkdir(parents=True)
        decision.write_text("accepted\n", encoding="utf-8")
        self.exception = {
            "advisory": "RUSTSEC-2024-0429",
            "aliases": ["GHSA-wrw7-89jp-8q8g"],
            "package": "glib",
            "version": "0.18.5",
            "kind": "unsound",
            "owner": "@owner",
            "expires": "2026-11-10",
            "affected_targets": ["x86_64-unknown-linux-gnu"],
            "unaffected_targets": ["x86_64-pc-windows-msvc"],
            "decision": "config/reviewed-decisions/decision.md",
        }
        self.today = datetime.date(2026, 8, 10)

    def tearDown(self):
        self.temporary.cleanup()

    def evaluate(self, report, exception=None, today=None):
        return policy_check.evaluate(
            report,
            {"exceptions": [exception or self.exception]},
            today or self.today,
            self.root,
        )

    def test_accepts_exact_reviewed_advisory(self):
        report = {"warnings": {"unsound": [finding()]}}
        errors, accepted = self.evaluate(report)
        self.assertEqual(errors, [])
        self.assertEqual([item["advisory"] for item in accepted], ["RUSTSEC-2024-0429"])

    def test_rejects_seeded_disallowed_advisory(self):
        report = {
            "vulnerabilities": {
                "list": [finding("RUSTSEC-2099-0001", "seeded-advisory", "1.0.0")]
            },
            "warnings": {"unsound": [finding()]},
        }
        errors, _ = self.evaluate(report)
        self.assertTrue(any("RUSTSEC-2099-0001" in error for error in errors))

    def test_rejects_expired_exception(self):
        report = {"warnings": {"unsound": [finding()]}}
        errors, _ = self.evaluate(report, today=datetime.date(2026, 11, 11))
        self.assertTrue(any("expired" in error for error in errors))

    def test_rejects_stale_exception_after_remediation(self):
        errors, _ = self.evaluate({"warnings": {}})
        self.assertTrue(any("stale" in error for error in errors))

    def test_module_lockfiles_share_the_reviewed_exceptions(self):
        root = policy_check.ROOT
        self.assertIn(root / "modules/ocr", policy_check.lockfile_workspaces())
        module = {
            "vulnerabilities": {"list": [finding("RUSTSEC-2099-0001", "seeded-advisory", "1.0.0")]},
            "warnings": {"unsound": [finding()]},
        }
        # An exception only a module lockfile needs is in use, not stale.
        errors, accepted = self.evaluate(policy_check.combine([(root, {"warnings": {}}), (root / "modules/ocr", module)]))
        self.assertEqual([item["advisory"] for item in accepted], ["RUSTSEC-2024-0429"])
        self.assertEqual(errors, ["RUSTSEC-2099-0001: seeded-advisory 1.0.0 in modules/ocr/Cargo.lock is not accepted"])

if __name__ == "__main__":
    unittest.main()
