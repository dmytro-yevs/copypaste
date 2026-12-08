"""The release manifest the macOS Keychain helper trusts."""
from pathlib import Path
import runpy
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
TRUST = runpy.run_path(str(ROOT / "scripts/release/keychain_trust.py"))


class KeychainTrustTest(unittest.TestCase):
    def test_manifest_lists_each_daemon_once_under_a_fixed_header(self):
        first, second = "a" * 40, "0123456789abcdef0123456789abcdef01234567"
        text = TRUST["manifest_text"]("1.2.3", [second, first, second])
        self.assertEqual(text, "copypaste-keychain-trust 1\nversion 1.2.3\n"
                               f"daemon {second}\ndaemon {first}\n")
        for version, hashes in (("1.2", [first]), ("1.2.3", []), ("1.2.3", ["A" * 40])):
            with self.assertRaises(ValueError):
                TRUST["manifest_text"](version, hashes)

    def test_the_helper_point_comes_from_the_key_that_signs(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            TRUST["new_key"](root / "key.pem", root / "key.pub")
            TRUST["new_key"](root / "other.pem", root / "other.pub")
            self.assertEqual((root / "key.pem").stat().st_mode & 0o077, 0)
            point = TRUST["public_point"](root / "key.pem", private=True)
            self.assertEqual(point, TRUST["public_point"](root / "key.pub"))
            self.assertRegex(TRUST["initializer"](point), r"^\{0x04(,0x[0-9a-f]{2}){64}\}$")
            with self.assertRaisesRegex(ValueError, "does not match"):
                TRUST["write_manifest"](root / "daemon", "1.2.3", root / "other.pem",
                                        root / "key.pub", root / "Resources")


if __name__ == "__main__":
    unittest.main()
