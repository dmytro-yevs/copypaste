import sys
from pathlib import Path
import tempfile
import json
import subprocess
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from workflow_yaml import read_workflow


class CiHelpersTest(unittest.TestCase):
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
