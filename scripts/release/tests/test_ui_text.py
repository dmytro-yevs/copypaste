import importlib.util
from pathlib import Path
import re
import unittest


ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location("ui_text", ROOT / "scripts/release/ui_text.py")
ui_text = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(ui_text)
# A value runs to the next comma or parenthesis and owns its surrounding
# whitespace, so no blank can be split two ways between repetitions.
CALL = re.compile(r'UI_TEXT\(\s*"([A-Za-z][A-Za-z0-9]*)"\s*((?:,\s*[A-Za-z_]\w*\s*=[^,()]+)*)\)')


class UiTextTest(unittest.TestCase):
    def test_every_harness_message_key_exists_and_takes_the_placeholders_it_is_given(self):
        # A renamed or reshaped message must fail here, in pull-request CI,
        # rather than in the Linux release qualification that drives the GUI.
        resolved = {}
        for script in sorted((ROOT / "scripts/release").glob("*.py")):
            source = script.read_text(encoding="utf-8")
            calls = CALL.findall(source)
            self.assertEqual(len(calls), source.count("UI_TEXT("), f"{script.name} names a message without a literal key")
            for key, arguments in calls:
                names = re.findall(r"([A-Za-z_]\w*)\s*=", arguments)
                with self.subTest(script=script.name, key=key):
                    text = ui_text.text(key, **{name: "Module" for name in names})
                    self.assertTrue(text.strip())
                    resolved[key] = text
        self.assertGreaterEqual(len(resolved), 25)


if __name__ == "__main__":
    unittest.main()
