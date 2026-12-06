"""Native update regression using only task-local disposable Keychains."""
import hashlib
import os
from pathlib import Path
import plistlib
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[3]
TRUST = runpy.run_path(str(ROOT / "scripts/release/keychain_trust.py"))
DAEMON_IDENTIFIER = "com.copypaste.copypaste-daemon"


@unittest.skipUnless(sys.platform == "darwin", "requires native macOS code signing and Keychain")
class MacosKeychainUpdateTest(unittest.TestCase):
    def run_command(self, *args, environment=None, **kwargs):
        try:
            return subprocess.run(args, check=True, capture_output=True, text=True, timeout=30,
                                  env=environment or self.environment, **kwargs)
        except subprocess.CalledProcessError as error:
            self.fail(f"Native fixture command {Path(args[0]).name} failed ({error.returncode}):\n"
                      f"{error.stdout}\n{error.stderr}")

    def call(self, parent, helper, mode):
        return subprocess.run([str(parent), str(helper), mode], env=self.environment,
                              capture_output=True, timeout=10)

    def test_updated_daemon_reuses_one_key_and_one_helper_grant(self):
        import pwd

        with tempfile.TemporaryDirectory(prefix="keychain-update-") as directory:
            # Seatbelt matches real paths; macOS runners use /var -> /private/var.
            root = Path(directory).resolve()
            self.environment = dict(os.environ, TMPDIR=str(root))
            self.environment.pop("COPYPASTE_SIGN_MODE", None)
            search_before = self.run_command("security", "list-keychains", "-d", "user").stdout
            default_before = self.run_command("security", "default-keychain", "-d", "user").stdout
            def assert_preferences_unchanged():
                for arguments, expected in ((["list-keychains", "-d", "user"], search_before),
                                            (["default-keychain", "-d", "user"], default_before)):
                    self.assertEqual(subprocess.check_output(["security", *arguments],
                                                            env=os.environ, text=True), expected)
            app = root / "CopyPaste.app"
            binaries = app / "Contents/MacOS"
            binaries.mkdir(parents=True)
            daemon = binaries / "copypaste-daemon"
            (app / "Contents/Info.plist").write_bytes(plistlib.dumps({
                "CFBundleExecutable": "CopyPaste", "CFBundleIdentifier": "com.copypaste.app",
                "CFBundlePackageType": "APPL", "CFBundleVersion": "1",
            }))
            support = root / "persistent support"
            signing_script = root / "selfsign.sh"
            shutil.copyfile(ROOT / "packaging/macos/selfsign.sh", signing_script)
            install_command = [
                "/usr/bin/sandbox-exec", "-D", f"TEST_ROOT={root}",
                "-D", f"ACCOUNT_HOME={pwd.getpwuid(os.getuid()).pw_dir}",
                "-f", str(ROOT / "packaging/macos/tests/install-sandbox.sb"),
                "/usr/bin/env", f"TMPDIR={root}",
                "/bin/bash", str(signing_script), str(app),
            ]
            # A disposable manifest key stands in for the release key.
            trust_key, trust_public = root / "trust.pem", root / "trust.pub"
            TRUST["new_key"](trust_key, trust_public)
            trust_point = TRUST["initializer"](TRUST["public_point"](trust_public))
            keychain = root / "device-secret.keychain-db"
            self.environment["COPYPASTE_KEYCHAIN_TEST_PATH"] = str(keychain)
            self.run_command("security", "create-keychain", "-p", "disposable-fixture", str(keychain))
            try:
                self.run_command("security", "unlock-keychain", "-p", "disposable-fixture", str(keychain))
                def compile_helper(optimization):
                    self.run_command("xcrun", "clang", optimization, "-Wno-deprecated-declarations",
                                     "-DCOPYPASTE_KEYCHAIN_TESTING",
                                     f"-DCOPYPASTE_KEYCHAIN_TRUST_KEY={trust_point}",
                                     "-framework", "Security", "-framework", "CoreFoundation",
                                     str(ROOT / "packaging/macos/keychain-access.c"),
                                     "-o", str(binaries / "copypaste-keychain"))

                def compile_parent(version, output=daemon):
                    self.run_command("xcrun", "clang", f"-DFIXTURE_VERSION={version}",
                                     str(ROOT / "packaging/macos/tests/keychain-parent.c"),
                                     "-o", str(output))
                    if output == daemon:
                        (binaries / "CopyPaste").write_bytes(daemon.read_bytes())
                        (binaries / "CopyPaste").chmod(0o755)

                runner = ROOT / "apps/copypaste_flutter/macos/Runner"
                release_signing = ((binaries / "copypaste-keychain", None),
                                   (daemon, runner / "Daemon.entitlements"),
                                   (app, runner / "Release.entitlements"))

                def sign_release(version):
                    # As build-macos-flutter.sh does: the manifest lists the daemon as
                    # signed here and is sealed into the bundle.
                    for path, entitlements in release_signing:
                        if path == app:
                            TRUST["write_manifest"](daemon, version, trust_key, trust_public,
                                                    app / "Contents/Resources")
                        extra = ["--entitlements", str(entitlements)] if entitlements else []
                        self.run_command("codesign", "--force", "--sign", "-", "--options",
                                         "runtime", *extra, str(path))

                def cdhash(path):
                    details = self.run_command("codesign", "-dvvv", str(path)).stderr
                    return details.split("CDHash=")[1].splitlines()[0]

                def install(version):
                    temporary_home = root / f"temporary-home-{version}"
                    temporary_home.mkdir()
                    self.environment["HOME"] = str(temporary_home)
                    self.run_command(*install_command, cwd=root)
                    self.assertFalse((temporary_home / "Library").exists())
                    self.assertEqual(list((support / "signing").glob(".signing-home.*")), [])
                    self.assertEqual(list((support / "signing").glob(".certificate.*")), [])
                    assert_preferences_unchanged()

                def sign_locally(path, identifier):
                    # The local identity, used as the installer uses it, for v1 fixtures.
                    signing = support / "signing"
                    signing_keychain = next(signing.glob("copypaste-signing.keychain*"))
                    self.run_command("security", "unlock-keychain", "-p",
                                     (signing / "keychain-password").read_text(),
                                     str(signing_keychain))
                    signing_home = root / "fixture-signing-home"
                    (signing_home / "Library/Preferences").mkdir(parents=True, exist_ok=True)
                    environment = dict(self.environment, HOME=str(signing_home))
                    self.run_command("security", "list-keychains", "-d", "user", "-s",
                                     str(signing_keychain), environment=environment)
                    self.run_command("codesign", "--force", "--sign",
                                     (signing / "certificate-sha1").read_text().strip(),
                                     "--keychain", str(signing_keychain), "--identifier", identifier,
                                     "--options", "runtime", "--timestamp=none", str(path),
                                     environment=environment)

                compile_parent(1)
                compile_helper("-Os")
                # The production path resolver must ignore Homebrew's fake HOME.
                resolved = self.run_command(str(binaries / "copypaste-keychain"), "support-directory").stdout.strip()
                self.assertEqual(resolved, str(Path(pwd.getpwuid(os.getuid()).pw_dir) /
                                               "Library/Application Support/com.copypaste.CopyPaste"))
                self.assertEqual(self.run_command(str(binaries / "copypaste-keychain"),
                                                 "home-directory").stdout.strip(),
                                 pwd.getpwuid(os.getuid()).pw_dir)
                self.environment["COPYPASTE_KEYCHAIN_TEST_SUPPORT_DIR"] = str(support)
                sign_release("1.0.0")
                released_daemon = cdhash(daemon)
                self.run_command("xattr", "-w", "com.apple.quarantine", "0081;00000000;CopyPasteFixture;",
                                 str(binaries / "copypaste-keychain"))
                install(1)
                # The daemon keeps the cdhash the manifest lists; everything runs
                # with hardened runtime and exactly the release entitlements.
                self.assertEqual(cdhash(daemon), released_daemon)
                for path, entitlements in release_signing:
                    details = self.run_command("codesign", "-dvvv", str(path)).stderr
                    self.assertRegex(details, r"flags=0x[0-9a-f]+\([^)]*runtime", path.name)
                    embedded = self.run_command("codesign", "-d", "--entitlements", "-", "--xml",
                                                str(path)).stdout
                    embedded = plistlib.loads(embedded.encode()) if embedded.strip() else {}
                    expected = plistlib.loads(entitlements.read_bytes()) if entitlements else {}
                    self.assertEqual(embedded, expected, path.name)
                    for injection in ("com.apple.security.cs.allow-dyld-environment-variables",
                                      "com.apple.security.get-task-allow"):
                        self.assertNotIn(injection, embedded, path.name)
                helper = support / "signing/copypaste-keychain-v2"
                digest = hashlib.sha256(helper.read_bytes()).hexdigest()
                first_identity = (support / "signing/certificate-sha1").read_text()
                self.assertNotIn("Signature=adhoc",
                                 self.run_command("codesign", "-dvvv", str(helper)).stderr)
                self.run_command(str(daemon), str(helper), "create")
                self.run_command(str(daemon), str(helper), "load")
                # A genuinely different helper build must NOT replace the installed one,
                # and the next release's daemon gets the same key.
                compile_parent(2)
                compile_helper("-O0")
                sign_release("1.0.1")
                self.assertNotEqual(cdhash(daemon), released_daemon)
                install(2)
                self.assertEqual(digest, hashlib.sha256(helper.read_bytes()).hexdigest())
                self.assertEqual(first_identity, (support / "signing/certificate-sha1").read_text())
                self.run_command(str(daemon), str(helper), "load")
                # Add must fail instead of overwriting an existing device key.
                self.assertEqual(self.call(daemon, helper, "create").returncode, 2)
                # A daemon the manifest does not list gets nothing, even from the
                # same bundle: here the same program signed again without runtime.
                listed = root / "listed-daemon"
                shutil.copy2(daemon, listed)
                self.run_command("codesign", "--force", "--sign", "-", "--identifier",
                                 DAEMON_IDENTIFIER, str(daemon))
                for mode in ("load", "delete"):
                    rejected = self.call(daemon, helper, mode)
                    self.assertEqual(rejected.returncode, 5, mode)
                    self.assertEqual(rejected.stdout, b"")
                # A new file, not a rewrite: macOS caches a binary's signature by file.
                restored = binaries / ".restored-daemon"
                shutil.copy2(listed, restored)
                os.replace(restored, daemon)
                self.run_command(str(daemon), str(helper), "load")
                # Erase removes the key once; afterwards there is nothing to load or erase.
                self.run_command(str(daemon), str(helper), "delete")
                for mode in ("delete", "load"):
                    self.assertEqual(self.call(daemon, helper, mode).returncode, 3, mode)
                # A key that protocol v1 still holds moves to v2 on first use,
                # without a dialog: the disposable Keychain refuses any.
                legacy = support / "signing/copypaste-keychain-v1"
                self.run_command("xcrun", "clang", "-Os", "-Wno-deprecated-declarations",
                                 "-DCOPYPASTE_KEYCHAIN_TESTING", "-framework", "Security",
                                 "-framework", "CoreFoundation",
                                 str(ROOT / "packaging/macos/tests/keychain-access-v1.c"),
                                 "-o", str(legacy))
                sign_locally(legacy, "com.copypaste.copypaste-keychain")
                legacy_parent = root / "legacy/copypaste-daemon"
                legacy_parent.parent.mkdir()
                compile_parent(0, legacy_parent)
                sign_locally(legacy_parent, DAEMON_IDENTIFIER)
                self.run_command(str(legacy_parent), str(legacy), "create")
                self.run_command(str(daemon), str(helper), "load")
                self.assertEqual(self.call(legacy_parent, legacy, "load").returncode, 3)
                self.run_command(str(daemon), str(helper), "load")
                assert_preferences_unchanged()
                # The former auto mode must not report success after losing the
                # signing identity. Keep both the identity and helper intact.
                signing_keychain = next((support / "signing").glob("*.keychain*"))
                password_file = support / "signing/keychain-password"
                self.run_command("security", "lock-keychain", str(signing_keychain))
                original_file = password_file.with_name("original-fixture-credential")
                password_file.rename(original_file)
                try:
                    password_file.write_text("incorrect fixture password")
                    self.environment["COPYPASTE_SIGN_MODE"] = "auto"
                    refused = subprocess.run(install_command, env=self.environment, cwd=root,
                                             capture_output=True, timeout=30)
                    self.assertEqual(refused.returncode, 1, (refused.stdout, refused.stderr))
                    self.assertIn(b"could not preserve its local signing identity", refused.stderr)
                    self.assertEqual(digest, hashlib.sha256(helper.read_bytes()).hexdigest())
                    assert_preferences_unchanged()
                finally:
                    original_file.replace(password_file)
                    self.environment.pop("COPYPASTE_SIGN_MODE", None)
                # A failed codesign must leave the user's search list untouched.
                main_binary = binaries / "CopyPaste"
                main_binary.chmod(0o000)
                failed_signing = subprocess.run(install_command, env=self.environment, cwd=root,
                                               capture_output=True, timeout=30)
                self.assertEqual(failed_signing.returncode, 1,
                                 (failed_signing.stdout, failed_signing.stderr))
                self.assertIn(b"codesign rejected the certificate", failed_signing.stderr)
                self.assertEqual(list((support / "signing").glob(".signing-home.*")), [])
                assert_preferences_unchanged()
                main_binary.chmod(0o755)
                # An invalid retained helper must stop installation, not rotate it.
                helper.write_bytes(b"invalid retained helper")
                stopped = subprocess.run(install_command, env=self.environment, cwd=root,
                                         capture_output=True, timeout=30)
                self.assertEqual(stopped.returncode, 1)
                self.assertEqual(helper.read_bytes(), b"invalid retained helper")
            finally:
                if "HOME" in os.environ:
                    self.environment["HOME"] = os.environ["HOME"]
                else:
                    self.environment.pop("HOME", None)
                self.run_command("security", "delete-keychain", str(keychain))
                for signing in (support / "signing").glob("*.keychain*"):
                    self.run_command("security", "delete-keychain", str(signing))
                self.assertEqual(search_before, self.run_command("security", "list-keychains", "-d", "user").stdout)
                self.assertEqual(default_before, self.run_command("security", "default-keychain", "-d", "user").stdout)


if __name__ == "__main__":
    unittest.main()
