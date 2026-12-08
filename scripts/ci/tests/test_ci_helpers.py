import sys
from pathlib import Path
import runpy
import tempfile
import json
import subprocess
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from workflow_yaml import read_workflow

SCRIPT_SUITES = runpy.run_path(str(Path(__file__).resolve().parents[1] / "run-script-tests.py"))["suites"]
COVERAGE = runpy.run_path(str(Path(__file__).resolve().parents[1] / "coverage-summary.py"))


class CiHelpersTest(unittest.TestCase):
    def test_coverage_summary_groups_lcov_lines_by_component(self):
        report = ("SF:/repo/crates/core/src/a.rs\nLF:10\nLH:5\nend_of_record\n"
                  "SF:/repo/crates/core/src/deep/b.rs\nLF:10\nLH:10\nend_of_record\n"
                  "SF:lib/app/c.dart\nLF:4\nLH:1\nend_of_record\n")
        components = COVERAGE["totals"](report, "/repo", 2)
        self.assertEqual(components, {"crates/core": [20, 15], "lib/app": [4, 1]})
        self.assertIn("**66.7%** (16 of 24 lines)", COVERAGE["markdown"]("Rust", components))

    def test_every_test_directory_runs_unless_another_job_owns_it(self):
        paths = ["scripts/test_a.py", "scripts/helper.py", ".githooks/test_hook.py",
                 "scripts/modules/tests/test_b.py", "scripts/check.test.sh"]
        directories, shell = SCRIPT_SUITES(paths, ["scripts/modules/tests"])
        self.assertEqual(directories, [".githooks", "scripts"])
        self.assertEqual(shell, ["scripts/check.test.sh"])
        with self.assertRaisesRegex(ValueError, "hold no tests"):
            SCRIPT_SUITES(paths, ["scripts/removed/tests"])

    def test_timing_wrapper_preserves_failed_command_status(self):
        command = Path(__file__).resolve().parents[1] / "timed.py"
        result = subprocess.run([sys.executable, str(command), "compilation", sys.executable,
                                 "-c", "print('compiler output'); raise SystemExit(7)"], text=True, capture_output=True)
        self.assertEqual(result.returncode, 7)
        self.assertIn("compiler output", result.stdout)
        record = json.loads(result.stdout.split("COPYPASTE_CI_TIMING ", 1)[1])
        self.assertEqual(record["exit_code"], 7)
        self.assertGreaterEqual(record["duration_s"], 0)

    def test_yaml_preserves_triggers_and_rejects_duplicate_keys(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "workflow.yml"
            path.write_text("on:\n  push:\npermissions:\n  contents: read\nconcurrency:\n  cancel-in-progress: false\n")
            self.assertIn("push", read_workflow(path)["on"])
            self.assertIs(read_workflow(path)["concurrency"]["cancel-in-progress"], False)
            path.write_text("jobs: {}\njobs: {}\n")
            with self.assertRaisesRegex(ValueError, "duplicate YAML"):
                read_workflow(path)


if __name__ == "__main__":
    unittest.main()
