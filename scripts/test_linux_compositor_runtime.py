#!/usr/bin/env python3
import copy
import importlib.util
import json
import os
import subprocess
import sys
from pathlib import Path
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock


ROOT = Path(__file__).resolve().parents[1]


def load():
    path = ROOT / "scripts/release/verify-linux-compositor-runtime.py"
    spec = importlib.util.spec_from_file_location("verify_linux_compositor_runtime", path)
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(module)
    return module


class CompositorRuntimeSourceTest(unittest.TestCase):
    def setUp(self):
        self.module = load()
        self.run = {
            "id": 420, "head_sha": "a" * 40, "head_repository": {"full_name": "owner/repo"},
            "path": ".github/workflows/compositor-runtime.yml", "event": "workflow_dispatch",
            "status": "completed", "conclusion": "success",
        }
        self.artifacts = {"total_count": 4, "artifacts": [
            {"name": self.module.artifact_name(desktop, architecture), "expired": False,
             "workflow_run": {"id": 420, "head_sha": "a" * 40}}
            for desktop, architecture in self.module.RUNTIMES
        ]}

    def test_accepts_every_exact_baseline_runtime_artifact(self):
        self.module.verify_source(self.run, self.artifacts, "owner/repo", "a" * 40)

    def test_rejects_partial_and_duplicate_runtime_inventory(self):
        partial = copy.deepcopy(self.artifacts)
        partial["total_count"] = 5
        with self.assertRaisesRegex(ValueError, "inventory is incomplete"):
            self.module.verify_source(self.run, partial, "owner/repo", "a" * 40)
        duplicate = copy.deepcopy(self.artifacts)
        duplicate["artifacts"].append(copy.deepcopy(duplicate["artifacts"][0]))
        duplicate["total_count"] += 1
        with self.assertRaisesRegex(ValueError, "exactly one artifact"):
            self.module.verify_source(self.run, duplicate, "owner/repo", "a" * 40)

    def test_accepts_only_a_same_repository_ci_producer_run(self):
        run = copy.deepcopy(self.run)
        run.update({"path": ".github/workflows/ci.yml", "event": "pull_request", "pull_requests": [{"number": 7}]})
        self.module.verify_source(run, self.artifacts, "owner/repo", "a" * 40)
        run["head_sha"] = "b" * 40
        with self.assertRaisesRegex(ValueError, "exact-commit"):
            self.module.verify_source(run, self.artifacts, "owner/repo", "a" * 40)
        run["head_sha"] = "a" * 40
        run["head_repository"] = {"full_name": "fork/repo"}
        with self.assertRaisesRegex(ValueError, "exact-commit"):
            self.module.verify_source(run, self.artifacts, "owner/repo", "a" * 40)

    def test_dynamic_stage_loader_imports_sibling_with_an_isolated_python_path(self):
        verifier = ROOT / "scripts/release/verify-linux-compositor-runtime.py"
        code = (
            "import importlib.util; "
            f"spec = importlib.util.spec_from_file_location('verify', {str(verifier)!r}); "
            "module = importlib.util.module_from_spec(spec); spec.loader.exec_module(module); "
            "stage = module.stage_runtime_module(); "
            "assert hasattr(stage, 'validate_private_elf_closure')"
        )
        environment = {"PATH": os.environ["PATH"], "PYTHONPATH": ""}
        completed = subprocess.run([sys.executable, "-I", "-c", code], cwd=ROOT,
                                   env=environment, text=True, stdout=subprocess.PIPE,
                                   stderr=subprocess.PIPE, check=False)
        self.assertEqual(completed.returncode, 0, completed.stderr)

    def test_requires_checked_out_baseline_revision_and_patch_bytes(self):
        revision, shell_revision, patch, shell_patch = self.module.BASELINES["GNOME"]
        source = {"revision": revision, "shell_revision": shell_revision, "patch_sha256": self.module.sha256(ROOT / patch), "shell_patch_sha256": self.module.sha256(ROOT / shell_patch)}
        self.module.verify_baseline_source("GNOME", source)
        source["patch_sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "baseline"):
            self.module.verify_baseline_source("GNOME", source)
        source["patch_sha256"] = self.module.sha256(ROOT / patch)
        source["shell_patch_sha256"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "baseline"):
            self.module.verify_baseline_source("GNOME", source)

    def test_accepts_the_checked_out_kde_baseline_patch_bytes(self):
        revision, patch = self.module.BASELINES["KDE"]
        self.module.verify_baseline_source(
            "KDE",
            {"revision": revision, "patch_sha256": self.module.sha256(ROOT / patch)},
        )

    def test_binding_accepts_the_producer_workflows_exact_family_version(self):
        for desktop in ("GNOME", "KDE"):
            with self.subTest(desktop=desktop), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                family, version, distro, distro_version, package_format = self.module.runtime_identity(desktop, "x86_64")
                producer = {
                    "schema": 1, "commit": "a" * 40, "producer_run_id": 7,
                    "source_run_id": 7, "version": "1.0.24", "architecture": "x86_64",
                    "desktop": desktop, "family": version,
                    "distribution": {"id": distro, "version": distro_version},
                    "format": package_format, "runtime_receipt": {}, "package": {},
                    "source": {}, "glibc_floor": "2.39", "runtime_id": "test-runtime",
                    "upstream_licenses": [],
                }
                path = root / "compositor-runtime-producer-receipt.json"
                path.write_text(json.dumps(producer), encoding="utf-8")
                # The valid workflow identity must reach the next, independent source guard.
                with self.assertRaisesRegex(ValueError, "source provenance"):
                    self.module.binding(root, desktop, "x86_64", "a" * 40, "7")
                for invalid in (family, "999"):
                    producer["family"] = invalid
                    path.write_text(json.dumps(producer), encoding="utf-8")
                    with self.assertRaisesRegex(ValueError, "receipt identity"):
                        self.module.binding(root, desktop, "x86_64", "a" * 40, "7")


class InstalledRuntimeTest(unittest.TestCase):
    def setUp(self):
        self.module = load()
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.binding = {"schema": 1, "producer_run_id": "7", "commit": "a" * 40,
                        "runtime_id": "kwin-6.0-fedora40", "desktop": "KDE", "architecture": "x86_64",
                        "distribution": {"id": "fedora", "version": "40"}, "format": "rpm",
                        "package": {"name": "sidecar.rpm", "sha256": "a" * 64, "size_bytes": 1},
                        "runtime_receipt": {"name": "runtime-receipt.json", "sha256": "", "size_bytes": 2}}
        self.receipt = {"runtime_id": self.binding["runtime_id"], "desktop": "KDE", "architecture": "x86_64", "distribution": self.binding["distribution"]}
        receipt = self.root / "usr/share/copypaste/compositor-runtime/kwin-6.0-fedora40.receipt.json"
        receipt.parent.mkdir(parents=True)
        receipt.write_text("{}", encoding="utf-8")
        self.binding["runtime_receipt"]["sha256"] = self.module.sha256(receipt)
        runtime = self.root / "usr/lib/copypaste/compositor-runtime/kwin-6.0-fedora40"
        runtime.mkdir(parents=True)
        launcher = self.root / "usr/lib/copypaste/compositor-runtime/bin/copypaste-compositor-session-kwin-6.0-fedora40"
        launcher.parent.mkdir(parents=True)
        launcher.write_text("expected launcher\n", encoding="utf-8")
        launcher.chmod(0o755)
        descriptor = self.root / "usr/share/wayland-sessions/copypaste-kwin-6.0-fedora40.desktop"
        descriptor.parent.mkdir(parents=True)
        descriptor.write_text(self.module.session_descriptor_text(self.receipt), encoding="utf-8")
        self.stage = SimpleNamespace(read_receipt=lambda path: self.receipt, validate_receipt=lambda receipt: None,
                                     validate_payload=lambda runtime, receipt: None,
                                     launcher_text=lambda receipt, prefix: "expected launcher\n")

    def verify(self):
        with mock.patch.object(self.module, "stage_runtime_module", return_value=self.stage):
            self.module.verify_installed(self.binding, self.root)

    def test_rejects_stock_kwin_and_substituted_gnome_launchers(self):
        self.verify()
        launcher = self.root / "usr/lib/copypaste/compositor-runtime/bin/copypaste-compositor-session-kwin-6.0-fedora40"
        launcher.write_text("#!/bin/sh\nexec kwin_wayland --virtual\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "deterministic launcher"):
            self.verify()
        launcher.write_text("expected launcher\n", encoding="utf-8")
        descriptor = self.root / "usr/share/wayland-sessions/copypaste-kwin-6.0-fedora40.desktop"
        descriptor.write_text("[Desktop Entry]\nExec=/usr/bin/gnome-shell\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "deterministic descriptor"):
            self.verify()


class CompositorRuntimeWorkflowTest(unittest.TestCase):
    def test_producer_provisions_its_gnome_source_dependencies(self):
        workflow = (ROOT / ".github/workflows/compositor-runtime.yml").read_text(encoding="utf-8")
        self.assertIn("Types: deb-src", workflow)
        self.assertIn("apt-get build-dep --yes --no-install-recommends mutter gnome-shell", workflow)
        self.assertIn("libmutter-14-dev gobject-introspection libgirepository1.0-dev", workflow)
        self.assertNotRegex(workflow, r"\bsecrets\b")
        self.assertIn("workflow_call:", workflow)
        self.assertIn("mkdir -p artifact/runtime", workflow)
        self.assertNotIn("mkdir -p build/runtime-output", workflow)

    def test_ci_calls_the_producer_only_for_same_repository_pull_requests(self):
        workflow = (ROOT / ".github/workflows/ci.yml").read_text(encoding="utf-8")
        condition = "github.event_name == 'pull_request' && github.event.pull_request.head.repo.full_name == github.repository"
        self.assertGreaterEqual(workflow.count(condition), 2)
        self.assertIn("uses: ./.github/workflows/compositor-runtime.yml", workflow)
        self.assertIn("commit: ${{ needs.compositor-runtime-metadata.outputs.commit }}", workflow)
        self.assertIn("ref: ${{ github.event.pull_request.head.sha }}", workflow)
        self.assertIn('"$commit" == "${{ github.event.pull_request.head.sha }}"', workflow)
        self.assertIn("source_run_id: ${{ needs.compositor-runtime-metadata.outputs.source_run_id }}", workflow)
        self.assertNotRegex(workflow, r"\bsecrets\b")
        producer = (ROOT / ".github/workflows/compositor-runtime.yml").read_text(encoding="utf-8")
        self.assertIn("CI_INPUT_COMMIT: ${{ inputs.commit }}", producer)
        # Outside a pull request the producer runs in the default branch's
        # cache scope, so it never checks out a requested commit there.
        self.assertIn("ref: ${{ github.event_name == 'pull_request' && inputs.commit || github.sha }}", producer)
        self.assertIn('"$(git rev-parse HEAD)" == "${CI_INPUT_COMMIT}"', producer)
        self.assertNotIn('"$GITHUB_SHA" == "${CI_INPUT_COMMIT}"', producer)
        self.assertIn("COMPOSITOR_RUNTIME_COMMIT: ${{ inputs.commit }}", producer)
        self.assertIn('"commit": os.environ["COMPOSITOR_RUNTIME_COMMIT"]', producer)
        self.assertNotIn('"commit": os.environ["GITHUB_SHA"]', producer)

    def test_mutter_runtime_export_builds_all_install_targets_before_installing(self):
        script = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/verify-patch.sh").read_text(encoding="utf-8")
        runtime_branch = script.index('if [[ -n "$runtime_output" ]]; then')
        full_build = script.index('meson compile -C "$build_dir"\n', runtime_branch)
        install = script.index('DESTDIR="$runtime_output" meson install -C "$build_dir" --no-rebuild', runtime_branch)
        bridge_build = script.index('meson compile -C "$build_dir" "$target"', install)
        self.assertLess(runtime_branch, full_build)
        self.assertLess(full_build, install)
        self.assertLess(install, bridge_build)

    def test_mutter_export_invokes_the_nonexecutable_private_shell_builder_with_bash(self):
        script = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/verify-patch.sh").read_text(encoding="utf-8")
        self.assertIn('bash "$PWD/build-private-shell.sh" "$runtime_output"', script)

    def test_private_shell_export_builds_all_install_targets_before_no_rebuild_install(self):
        script = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/build-private-shell.sh").read_text(encoding="utf-8")
        source_patch = ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/gnome-shell-46-relocatable-runtime.patch"
        self.assertIn('meson compile -C "$shell_build"\n', script)
        self.assertNotIn('meson compile -C "$shell_build" gnome-shell', script)
        self.assertIn('git -C "$shell_source" apply --check "$shell_patch"', script)
        self.assertIn('patchelf --remove-rpath "$elf"', script)
        self.assertIn('g_file_read_link ("/proc/self/exe"', source_patch.read_text(encoding="utf-8"))
        self.assertIn('g_irepository_prepend_library_path (mutter_typelib_dir)', source_patch.read_text(encoding="utf-8"))
        self.assertLess(
            script.index('meson compile -C "$shell_build"\n'),
            script.index('DESTDIR="$mutter_runtime" meson install -C "$shell_build" --no-rebuild'),
        )

    def test_private_shell_entrypoints_find_their_private_shell_library_on_both_supported_architectures(self):
        script = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/build-private-shell.sh").read_text(encoding="utf-8")
        private_library_path = (
            'private_library_path="$root/lib:$root/lib64:$root/lib/x86_64-linux-gnu:'
            '$root/lib/x86_64-linux-gnu/mutter-14:$root/lib/x86_64-linux-gnu/gnome-shell:'
            '$root/lib/aarch64-linux-gnu:$root/lib/aarch64-linux-gnu/mutter-14:$root/lib/aarch64-linux-gnu/gnome-shell"'
        )
        self.assertEqual(script.count(private_library_path), 2)
        self.assertEqual(script.count('export LD_LIBRARY_PATH="$private_library_path"'), 2)
        self.assertEqual(script.count('export GI_TYPELIB_PATH="$private_typelib_path:$system_typelib_path${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"'), 2)

    def test_private_shell_headless_entrypoint_uses_the_staged_prefix_for_loader_and_typelibs(self):
        builder = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/build-private-shell.sh").read_text(encoding="utf-8")
        template = builder.split("cat > \"$qualification_entrypoint\" <<'EOF'\n", 1)[1].split("\nEOF\n", 1)[0]
        with tempfile.TemporaryDirectory() as temporary:
            runtime = Path(temporary) / "runtime"
            entrypoint = runtime / "usr/libexec/copypaste-gnome-shell-headless"
            shell = runtime / "usr/bin/gnome-shell"
            entrypoint.parent.mkdir(parents=True)
            shell.parent.mkdir(parents=True)
            entrypoint.write_text(template + "\n", encoding="utf-8")
            entrypoint.chmod(0o755)
            shell.write_text(
                "#!/bin/sh\nprintf '%s\\n%s\\n' \"$LD_LIBRARY_PATH\" \"$GI_TYPELIB_PATH\" > \"$CAPTURE\"\n",
                encoding="utf-8",
            )
            shell.chmod(0o755)
            capture = runtime / "capture"
            completed = subprocess.run(
                [str(entrypoint)],
                env={**os.environ, "CAPTURE": str(capture), "LD_LIBRARY_PATH": "/host/lib", "GI_TYPELIB_PATH": "/host/typelib"},
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )
            self.assertEqual(completed.returncode, 0, completed.stderr)
            library_path, typelib_path = capture.read_text(encoding="utf-8").splitlines()
            root = runtime / "usr"
            self.assertEqual(
                library_path,
                ":".join((
                    f"{root}/lib", f"{root}/lib64", f"{root}/lib/x86_64-linux-gnu",
                    f"{root}/lib/x86_64-linux-gnu/mutter-14", f"{root}/lib/x86_64-linux-gnu/gnome-shell",
                    f"{root}/lib/aarch64-linux-gnu", f"{root}/lib/aarch64-linux-gnu/mutter-14",
                    f"{root}/lib/aarch64-linux-gnu/gnome-shell",
                )),
            )
            self.assertEqual(
                typelib_path,
                ":".join((
                    f"{root}/lib/x86_64-linux-gnu/mutter-14", f"{root}/lib/x86_64-linux-gnu/gnome-shell",
                    f"{root}/lib/aarch64-linux-gnu/mutter-14", f"{root}/lib/aarch64-linux-gnu/gnome-shell",
                    "/usr/lib/x86_64-linux-gnu/girepository-1.0", "/usr/lib/aarch64-linux-gnu/girepository-1.0",
                    "/host/typelib",
                )),
            )

    def test_kwin_headless_entrypoint_uses_the_staged_qt_plugin_path(self):
        builder = (ROOT / "packaging/linux/desktop-integrations/kde-native-clipboard/verify-build.sh").read_text(encoding="utf-8")
        template = builder.split("cat > \"$qualification_entrypoint\" <<'EOF'\n", 1)[1].split("\nEOF\n", 1)[0]
        with tempfile.TemporaryDirectory() as temporary:
            runtime = Path(temporary) / "runtime"
            entrypoint = runtime / "usr/libexec/copypaste-kwin-headless"
            kwin = runtime / "usr/bin/kwin_wayland"
            entrypoint.parent.mkdir(parents=True)
            kwin.parent.mkdir(parents=True)
            entrypoint.write_text(template + "\n", encoding="utf-8")
            entrypoint.chmod(0o755)
            kwin.write_text("#!/bin/sh\nprintf '%s\\n' \"$QT_PLUGIN_PATH\" > \"$CAPTURE\"\n", encoding="utf-8")
            kwin.chmod(0o755)
            capture = runtime / "capture"
            completed = subprocess.run(
                [str(entrypoint)],
                env={**os.environ, "CAPTURE": str(capture), "QT_PLUGIN_PATH": "/host/plugins"},
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                check=False,
            )
            self.assertEqual(completed.returncode, 0, completed.stderr)
            self.assertEqual(capture.read_text(encoding="utf-8"), f"{runtime}/usr/lib64/qt6/plugins\n")

    def test_gnome_fixture_scopes_private_libraries_to_the_compositor_and_waits_for_extensions_api(self):
        script = (ROOT / "scripts/release/run-linux-native-desktop-session.sh").read_text(encoding="utf-8")
        self.assertNotIn('export LD_LIBRARY_PATH="$native/lib', script)
        self.assertIn('native_typelib_path="$native/typelib${GI_TYPELIB_PATH:+:$GI_TYPELIB_PATH}"', script)
        self.assertIn('GI_TYPELIB_PATH="$native_typelib_path" LD_LIBRARY_PATH="$compositor_library_path"', script)
        self.assertIn('gnome-shell --x11 --replace', script)
        self.assertIn('GI_TYPELIB_PATH="$private_typelib_path:$native_typelib_path"', script)
        self.assertIn('LD_LIBRARY_PATH="$private_library_path" "$COMPOSITOR_QUALIFICATION_ENTRYPOINT"', script)
        self.assertIn(
            'wait_for \'gdbus call --session --dest org.gnome.Shell '
            '--object-path /org/gnome/Shell --method '
            'org.gnome.Shell.Extensions.ListExtensions >/dev/null 2>&1\'',
            script,
        )
        self.assertLess(
            script.index('org.gnome.Shell.Extensions.ListExtensions'),
            script.index('session_phase=enable_appindicator'),
        )

    def test_gnome_private_shell_dependency_is_packaged_and_its_loader_closure_is_checked_before_startup(self):
        receipt = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/verify-patch.sh").read_text(encoding="utf-8")
        script = (ROOT / "scripts/release/run-linux-native-desktop-session.sh").read_text(encoding="utf-8")
        self.assertIn('--dependency libdisplay-info1', receipt)
        self.assertIn('LD_LIBRARY_PATH="$private_library_path" ldd "$private_shell"', script)
        self.assertIn("awk '/=> not found/ {print $1}'", script)
        self.assertIn('private GNOME Shell loader closure is unresolved', script)
        self.assertLess(
            script.index('private GNOME Shell loader closure is unresolved'),
            script.index('RUNTIME="$(mktemp -d)"'),
        )

    def test_private_shell_revision_marker_is_not_receipt_listed_payload(self):
        script = (ROOT / "packaging/linux/desktop-integrations/gnome-shell-extension/mutter/verify-patch.sh").read_text(encoding="utf-8")
        marker = '"$runtime_output/.copypaste-gnome-shell-revision"'
        patch_marker = '"$runtime_output/.copypaste-gnome-shell-patch-sha256"'
        self.assertIn('shell_revision="$(cat ' + marker + ')"', script)
        self.assertIn('shell_patch_sha256="$(cat ' + patch_marker + ')"', script)
        self.assertIn('rm -f ' + marker, script)
        self.assertIn('rm -f ' + patch_marker, script)
        self.assertIn('--shell-revision "$shell_revision"', script)
        self.assertIn('--shell-patch "$PWD/gnome-shell-46-relocatable-runtime.patch"', script)
        self.assertLess(script.index('rm -f ' + marker), script.index('emit_runtime_receipt.py'))

    def test_uses_authenticated_runtime_artifacts_and_generated_launchers(self):
        workflow = (ROOT / ".github/workflows/linux-native-qualification.yml").read_text(encoding="utf-8")
        release = (ROOT / ".github/workflows/release.yml").read_text(encoding="utf-8")
        self.assertIn("uses: ./.github/workflows/compositor-runtime.yml", release)
        self.assertIn("TAURI_SIGNING_PRIVATE_KEY: ${{ secrets.TAURI_SIGNING_PRIVATE_KEY }}", release)
        self.assertIn("TAURI_SIGNING_PRIVATE_KEY_PASSWORD: ${{ secrets.TAURI_SIGNING_PRIVATE_KEY_PASSWORD }}", release)
        self.assertIn("compositor_runtime_run_id:", workflow)
        self.assertIn("verify-linux-compositor-runtime.py source", workflow)
        self.assertIn("verify-linux-compositor-runtime.py artifact", workflow)
        self.assertIn("--compositor-runtime-binding compositor-runtime/binding.json", workflow)
        self.assertIn("--compositor-runtime-binding /compositor-runtime/binding.json", workflow)
        self.assertIn("at-spi2-core python3-pyatspi ffmpeg qrencode v4l-utils", workflow)
        self.assertIn("COPYPASTE_QUALIFICATION_V4L2_DEVICE", workflow)
        self.assertIn("--previous-artifacts previous-artifacts/all", workflow)
        self.assertIn("--previous-version \"${{ needs.source.outputs.previous_version }}\"", workflow)
        self.assertIn("platform_manifest.py matrix --tier stable --purpose qualification", workflow)
        self.assertIn("matrix.compositor_artifact", workflow)
        manifest = json.loads((ROOT / "packaging/linux/release-contract.json").read_text(encoding="utf-8"))
        stable_artifacts = {
            target["compositor_artifact"] for target in manifest["targets"]
            if target["tier"] == "stable" and target["native_qualification"]
        }
        stable_environments = {
            (target["desktop"], target["architecture"], target["distribution"], target["version"])
            for target in manifest["targets"]
            if target["tier"] == "stable" and target["native_qualification"]
        }
        runtime_contract = json.loads((ROOT / "packaging/linux/compositor-runtime/release-contract.json").read_text(encoding="utf-8"))
        expected_artifacts = {
            baseline["artifact"] for baseline in runtime_contract["baselines"]
            if (baseline["desktop"], baseline["architecture"],
                baseline["distribution"]["id"], baseline["distribution"]["version"])
            in stable_environments
        }
        self.assertTrue(stable_artifacts)
        self.assertEqual(stable_artifacts, expected_artifacts)
        for name in ("run-linux-native-desktop-session.sh", "run-fedora-plasma6-session.sh"):
            script = (ROOT / "scripts/release" / name).read_text(encoding="utf-8")
            self.assertIn("verify-linux-compositor-runtime.py", script)
            self.assertIn(" installed --binding", script)
            self.assertIn("copypaste-compositor-session-$runtime_id", script)
            self.assertNotIn("gnome-shell --headless", script)
            self.assertIn("COPYPASTE_COMPOSITOR_EXECUTION=stock-x11", script)
            self.assertIn("COPYPASTE_COMPOSITOR_EXECUTION=private-wayland", script)
            self.assertIn("COMPOSITOR_QUALIFICATION_ENTRYPOINT", script)
            self.assertIn("record-linux-compositor-session.py", script)
        generic = (ROOT / "scripts/release/run-linux-native-desktop-session.sh").read_text(encoding="utf-8")
        self.assertIn("KDE qualification must use the Fedora", generic)
        fedora_wrapper = (ROOT / "scripts/release/run-fedora-plasma6-qualification.sh").read_text(encoding="utf-8")
        self.assertIn("--device \"$V4L2_DEVICE:$V4L2_DEVICE\"", fedora_wrapper)

    def test_fedora_kde_scopes_private_libraries_to_the_compositor_child(self):
        session = (ROOT / "scripts/release/run-fedora-plasma6-session.sh").read_text(encoding="utf-8")
        private_libraries = (
            'LD_LIBRARY_PATH="$runtime_root/lib:$runtime_root/lib64:$runtime_root/usr/lib:'
            '$runtime_root/usr/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"'
        )
        self.assertIn(private_libraries + ' \\\n      "$COMPOSITOR_QUALIFICATION_ENTRYPOINT"', session)
        self.assertNotIn('export ' + private_libraries, session)
        self.assertLess(session.index(private_libraries), session.index('kpackagetool6 --version'))

    def test_fedora_restores_only_root_owned_evidence_after_docker_returns(self):
        wrapper = (ROOT / "scripts/release/run-fedora-plasma6-qualification.sh").read_text(encoding="utf-8")
        self.assertIn('[[ ! -L "$EVIDENCE" ]]', wrapper)
        self.assertIn('evidence_root="$(realpath -e -- "$EVIDENCE")"', wrapper)
        self.assertIn('source_owner="$(stat --format=\'%u:%g\' "$ROOT")"', wrapper)
        self.assertIn(
            'sudo find "$evidence_root" -xdev -depth -uid 0 -exec chown --no-dereference "$source_owner" {} +',
            wrapper,
        )
        self.assertLess(wrapper.index('docker_status=$?'), wrapper.index('find "$evidence_root"'))
        self.assertIn('exit "$docker_status"', wrapper)


if __name__ == "__main__":
    unittest.main()
