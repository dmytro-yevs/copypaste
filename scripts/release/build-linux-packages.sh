#!/usr/bin/env bash
# Package an already-built native Flutter Linux bundle as AppImage, deb, and rpm.
set -euo pipefail

VERSION="${1:-}"
ARCHITECTURE="${2:-}"
SCOPE="${3:-}"
[[ -z "$SCOPE" || "$SCOPE" == --release-scope || "$SCOPE" == --target-scope ]] || { echo "ERROR: invalid packaging scope" >&2; exit 1; }
[[ "$#" -le 3 ]] || { echo "ERROR: too many packaging arguments" >&2; exit 1; }
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
  echo "ERROR: usage: $0 <stable-version> <x86_64|aarch64> [--release-scope|--target-scope]" >&2
  exit 1
}
case "$ARCHITECTURE" in x86_64|aarch64) ;; *) echo "ERROR: invalid architecture" >&2; exit 1 ;; esac

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CONTRACT="$ROOT/packaging/linux/release-contract.json"
FORMATS=AppImage,deb,rpm
if [[ "$SCOPE" == --release-scope ]]; then
  FORMATS="$(python3 - "$CONTRACT" "$ARCHITECTURE" <<'PYCONTRACT'
import json
import sys
contract = json.load(open(sys.argv[1], encoding="utf-8"))
if sys.argv[2] not in contract["architectures"]:
    raise SystemExit("architecture is outside the Linux release contract")
print(",".join(contract["formats"] + contract.get("preview_formats", [])))
PYCONTRACT
)"
fi
if [[ "$SCOPE" == --target-scope ]]; then
  FORMATS="$(python3 - "$CONTRACT" "$ARCHITECTURE" <<'PYCONTRACT'
import json
import sys
contract = json.load(open(sys.argv[1], encoding="utf-8"))
formats = {format_name for target in contract["targets"]
           if target["architecture"] == sys.argv[2]
           for format_name in target["packaging"]}
if not {"AppImage", "deb"} <= formats or not formats <= {"AppImage", "deb", "rpm"}:
    raise SystemExit("target architecture lacks the current AppImage/deb build contract")
print(",".join(sorted(formats)))
PYCONTRACT
)"
fi
BUNDLE="$ROOT/dist/linux-$ARCHITECTURE/bundle"
DESKTOP_TEMPLATE="$ROOT/packaging/linux/com.copypaste.CopyPaste.desktop"
ICON="$ROOT/apps/copypaste_flutter/assets/brand/copypaste.png"
INTEGRATIONS="$ROOT/packaging/linux/desktop-integrations"
[[ "$(uname -s)" == Linux ]] || { echo "ERROR: Linux packaging requires Linux" >&2; exit 1; }
[[ -f "$CONTRACT" && -f "$DESKTOP_TEMPLATE" && -f "$ICON" && -f "$INTEGRATIONS/manifest.json" ]] || {
  echo "ERROR: Linux package metadata is missing" >&2
  exit 1
}
[[ -x "$BUNDLE/copypaste" && -x "$BUNDLE/copypaste-daemon" && -x "$BUNDLE/copypaste-cli" ]] || {
  echo "ERROR: build-linux-flutter.sh must stage app, daemon, and CLI first" >&2
  exit 1
}
mapfile -t camera_plugins < <(find "$BUNDLE" -type f -name 'libcamera_desktop_plugin.so' -print | sort)
[[ "${#camera_plugins[@]}" == 1 ]] || {
  echo "ERROR: Linux camera plugin must be present exactly once in the staged Flutter bundle" >&2
  exit 1
}
NATIVE_SHIM="$INTEGRATIONS/gnome-shell-extension/native"
make -C "$NATIVE_SHIM"
[[ -s "$NATIVE_SHIM/build/libcopypaste_clipboard_source.so" && -s "$NATIVE_SHIM/build/CopyPasteClipboard-1.0.typelib" ]] || {
  echo "ERROR: GNOME native clipboard shim build is incomplete" >&2
  exit 1
}

case "$ARCHITECTURE" in
  x86_64) DEB_ARCH=amd64; RPM_ARCH=x86_64 ;;
  aarch64) DEB_ARCH=arm64; RPM_ARCH=aarch64 ;;
esac
DIST="$ROOT/dist"
mkdir -p "$DIST"
STAGE="$(mktemp -d)"
TOPDIR="$(mktemp -d)"
trap 'rm -rf "$STAGE" "$TOPDIR"' EXIT

write_package_metadata() {
  local kind="$1"
  cat > "$STAGE/usr/lib/copypaste/package-metadata.json" <<EOF
{
  "schema": 1,
  "kind": "$kind",
  "architecture": "$ARCHITECTURE"
}
EOF
}

install -d "$STAGE/usr/lib/copypaste" "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" "$STAGE/usr/share/icons/hicolor/256x256/apps" \
  "$STAGE/usr/share/gnome-shell/extensions" "$STAGE/usr/share/kwin/scripts" \
  "$STAGE/usr/share/copypaste/desktop-integrations"
cp -a "$BUNDLE/." "$STAGE/usr/lib/copypaste/"
ln -s ../lib/copypaste/copypaste "$STAGE/usr/bin/copypaste"
ln -s ../lib/copypaste/copypaste-cli "$STAGE/usr/bin/copypaste-cli"
# Shell completions and the man page come from the CLI itself; Linux release
# builds are native, so it runs here. Debian's zsh reads vendor-completions;
# the RPM moves the file to site-functions below.
CLI="$STAGE/usr/lib/copypaste/copypaste-cli"
install -d "$STAGE/usr/share/bash-completion/completions" "$STAGE/usr/share/zsh/vendor-completions" \
  "$STAGE/usr/share/fish/vendor_completions.d" "$STAGE/usr/share/man/man1"
"$CLI" completions bash > "$STAGE/usr/share/bash-completion/completions/copypaste-cli"
"$CLI" completions zsh > "$STAGE/usr/share/zsh/vendor-completions/_copypaste-cli"
"$CLI" completions fish > "$STAGE/usr/share/fish/vendor_completions.d/copypaste-cli.fish"
"$CLI" man | gzip -9n > "$STAGE/usr/share/man/man1/copypaste-cli.1.gz"
for generated in "$STAGE/usr/share/bash-completion/completions/copypaste-cli" \
  "$STAGE/usr/share/zsh/vendor-completions/_copypaste-cli" \
  "$STAGE/usr/share/fish/vendor_completions.d/copypaste-cli.fish"; do
  [[ -s "$generated" ]] || { echo "ERROR: CLI completion output is empty" >&2; exit 1; }
done
install -m 644 "$DESKTOP_TEMPLATE" "$STAGE/usr/share/applications/com.copypaste.CopyPaste.desktop"
install -d "$STAGE/usr/share/copypaste/autostart"
install -m 644 "$DESKTOP_TEMPLATE" "$STAGE/usr/share/copypaste/autostart/com.copypaste.CopyPaste.desktop"
install -m 644 "$ICON" "$STAGE/usr/share/icons/hicolor/256x256/apps/com.copypaste.CopyPaste.png"
cp -a "$INTEGRATIONS/gnome-shell-extension" "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app"
cp -a "$INTEGRATIONS/kde-kwin-script" "$STAGE/usr/share/kwin/scripts/copypaste-quick-paste"
cp -a "$INTEGRATIONS/kde-native-clipboard" "$STAGE/usr/share/copypaste/desktop-integrations/kde-native-clipboard"
rm -rf "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app/native/build"
install -d "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app/native/lib" \
  "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app/native/typelib"
install -m 755 "$NATIVE_SHIM/build/libcopypaste_clipboard_source.so" \
  "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app/native/lib/"
install -m 644 "$NATIVE_SHIM/build/CopyPasteClipboard-1.0.typelib" \
  "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app/native/typelib/"

# Release jobs supply an immutable compositor compiler receipt plus its exact
# output directory. PR packaging fixtures may omit them, but stable jobs fail
# closed when COPYPASTE_REQUIRE_COMPOSITOR_RUNTIME=1. The sidecar only enters
# native packages; AppImage deliberately strips it below.
RUNTIME_RECEIPT="${COPYPASTE_COMPOSITOR_RUNTIME_RECEIPT:-}"
RUNTIME_DIRECTORY="${COPYPASTE_COMPOSITOR_RUNTIME_DIRECTORY:-}"
RUNTIME_RPM_FILES=""
RUNTIME_DEB_DEPENDS=""
RUNTIME_RPM_REQUIRES=""
if [[ -n "$RUNTIME_RECEIPT" || -n "$RUNTIME_DIRECTORY" ]]; then
  [[ -n "$RUNTIME_RECEIPT" && -n "$RUNTIME_DIRECTORY" ]] || {
    echo "ERROR: compositor runtime receipt and directory must be supplied together" >&2
    exit 1
  }
  python3 "$ROOT/packaging/linux/compositor-runtime/stage_runtime.py" \
    --receipt "$RUNTIME_RECEIPT" --runtime-dir "$RUNTIME_DIRECTORY" \
    --stage-root "$STAGE" --expected-architecture "$ARCHITECTURE"
  runtime_id="$(python3 -c 'import json, sys; print(json.load(open(sys.argv[1], encoding="utf-8"))["runtime_id"])' "$RUNTIME_RECEIPT")"
  python3 "$ROOT/packaging/linux/compositor-runtime/verify_runtime_package.py" \
    --root "$STAGE" --runtime-id "$runtime_id"
  RUNTIME_RPM_FILES=$'/usr/share/copypaste/compositor-runtime\n/usr/share/wayland-sessions'
  RUNTIME_DEB_DEPENDS="$(python3 -c 'import json, sys; receipt=json.load(open(sys.argv[1], encoding="utf-8")); assert receipt.get("package_dependencies") == []; print(", ".join(item["name"] if "operator" not in item else "{} ({} {})".format(item["name"], item["operator"], item["version"]) for item in receipt.get("host_requirements", [])))' "$RUNTIME_RECEIPT")"
  RUNTIME_RPM_REQUIRES="$(python3 -c 'import json, sys; receipt=json.load(open(sys.argv[1], encoding="utf-8")); assert receipt.get("package_dependencies") == []; print("\n".join("Requires: " + item["name"] + (" {} {}".format(item["operator"], item["version"]) if "operator" in item else "") for item in receipt.get("host_requirements", [])))' "$RUNTIME_RECEIPT")"
elif [[ "${COPYPASTE_REQUIRE_COMPOSITOR_RUNTIME:-0}" == 1 ]]; then
  echo "ERROR: stable Linux packaging requires an immutable compositor runtime receipt" >&2
  exit 1
fi

DEB="$DIST/CopyPaste-v$VERSION-linux-$ARCHITECTURE.deb"
install -d "$STAGE/DEBIAN"
write_package_metadata deb
SHLIB_WORK="$TOPDIR/shlibdeps"
mkdir -p "$SHLIB_WORK/debian"
printf 'Source: copypaste\nSection: utils\nPriority: optional\nMaintainer: CopyPaste <support@copypaste.app>\nStandards-Version: 4.6.2\n\nPackage: copypaste\nArchitecture: any\nDescription: temporary shlibdeps control file\n' > "$SHLIB_WORK/debian/control"
shlib_inputs=()
while IFS= read -r -d '' candidate; do
  if file --brief "$candidate" | grep -q '^ELF '; then
    shlib_inputs+=("-e$candidate")
  fi
done < <(find "$STAGE/usr" -type f -print0)
[[ "${#shlib_inputs[@]}" -gt 0 ]] || { echo "ERROR: package contains no ELF runtime files" >&2; exit 1; }
DEB_DEPENDS="$(cd "$SHLIB_WORK" && dpkg-shlibdeps -O -l"$STAGE/usr/lib/copypaste" "${shlib_inputs[@]}" \
  | sed -n 's/^shlibs:Depends=//p' | paste -sd, -)"
[[ -n "$DEB_DEPENDS" ]] || { echo "ERROR: could not derive Debian runtime dependencies" >&2; exit 1; }
if [[ -n "$RUNTIME_DEB_DEPENDS" ]]; then
  DEB_DEPENDS="$DEB_DEPENDS, $RUNTIME_DEB_DEPENDS"
fi
cat > "$STAGE/DEBIAN/control" <<EOF
Package: copypaste
Version: $VERSION
Section: utils
Priority: optional
Architecture: $DEB_ARCH
Maintainer: CopyPaste <support@copypaste.app>
Depends: $DEB_DEPENDS, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good
Description: Encrypted clipboard history
 CopyPaste keeps encrypted clipboard history locally and syncs only with paired devices.
EOF
dpkg-deb --root-owner-group --build "$STAGE" "$DEB"
rm -rf "$STAGE/DEBIAN"
install -d "$STAGE/usr/share/zsh/site-functions"
mv "$STAGE/usr/share/zsh/vendor-completions/_copypaste-cli" "$STAGE/usr/share/zsh/site-functions/"
rmdir "$STAGE/usr/share/zsh/vendor-completions"

if [[ ",$FORMATS," == *,rpm,* ]]; then
SPEC="$TOPDIR/SPECS/copypaste.spec"
mkdir -p "$TOPDIR/BUILD" "$TOPDIR/BUILDROOT" "$TOPDIR/RPMS" "$TOPDIR/SOURCES" "$TOPDIR/SPECS" "$TOPDIR/SRPMS"
cat > "$SPEC" <<EOF
Name: copypaste
Version: $VERSION
Release: 1%{?dist}
Summary: Encrypted clipboard history
License: MIT OR Apache-2.0
BuildArch: $RPM_ARCH
Requires: glibc >= 2.39
$RUNTIME_RPM_REQUIRES
Requires: gstreamer1-plugins-base
Requires: gstreamer1-plugins-good
Requires: libkeybinder-3.0.so.0()(64bit)

%description
CopyPaste keeps encrypted clipboard history locally and syncs only with paired devices.

%install
cp -a %{_source_stage}/. %{buildroot}/

%files
/usr/bin/copypaste
/usr/bin/copypaste-cli
/usr/lib/copypaste
/usr/share/bash-completion/completions/copypaste-cli
/usr/share/zsh/site-functions/_copypaste-cli
/usr/share/fish/vendor_completions.d/copypaste-cli.fish
/usr/share/man/man1/copypaste-cli.1*
/usr/share/applications/com.copypaste.CopyPaste.desktop
/usr/share/icons/hicolor/256x256/apps/com.copypaste.CopyPaste.png
/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app
/usr/share/kwin/scripts/copypaste-quick-paste
/usr/share/copypaste/autostart/com.copypaste.CopyPaste.desktop
/usr/share/copypaste/desktop-integrations/kde-native-clipboard
$RUNTIME_RPM_FILES
EOF
write_package_metadata rpm
rpmbuild -bb "$SPEC" --define "_topdir $TOPDIR" --define "_source_stage $STAGE" --define "_build_id_links none"
RPM="$DIST/CopyPaste-v$VERSION-linux-$ARCHITECTURE.rpm"
mapfile -t rpm_outputs < <(find "$TOPDIR/RPMS" -name 'copypaste-*.rpm' -type f -print)
[[ "${#rpm_outputs[@]}" == 1 ]] || { echo "ERROR: RPM build produced an unexpected output set" >&2; exit 1; }
mv "${rpm_outputs[0]}" "$RPM"
rpm_requires="$TOPDIR/rpm-requires.txt"
rpm -qp --requires "$RPM" > "$rpm_requires"
grep -q '^libc\.so\.6' "$rpm_requires" || { echo "ERROR: RPM automatic ELF dependency analysis is missing" >&2; exit 1; }

fi

APPDIR="$(mktemp -d)"
trap 'rm -rf "$STAGE" "$TOPDIR" "$APPDIR"' EXIT
mkdir -p "$APPDIR/usr"
write_package_metadata appimage
cp -a "$STAGE/usr/." "$APPDIR/usr/"
# A portable AppImage never installs or offers a compositor session. Its users
# explicitly install a matching signed distribution companion instead.
rm -rf "$APPDIR/usr/lib/copypaste/compositor-runtime" \
  "$APPDIR/usr/share/copypaste/compositor-runtime" \
  "$APPDIR/usr/share/wayland-sessions"
mkdir -p "$APPDIR/usr/share/copypaste/desktop-integrations"
cp -a "$INTEGRATIONS/manifest.json" "$APPDIR/usr/share/copypaste/desktop-integrations/"
if [[ -f "$INTEGRATIONS/README.md" ]]; then
  cp -a "$INTEGRATIONS/README.md" "$APPDIR/usr/share/copypaste/desktop-integrations/"
fi
cp -a "$STAGE/usr/share/gnome-shell/extensions/copypaste-quick-paste@copypaste.app" \
  "$APPDIR/usr/share/copypaste/desktop-integrations/gnome-shell-extension"
cp -a "$STAGE/usr/share/kwin/scripts/copypaste-quick-paste" \
  "$APPDIR/usr/share/copypaste/desktop-integrations/kde-kwin-script"
python3 "$ROOT/scripts/release/bundle-linux-gstreamer-camera.py" \
  --appdir "$APPDIR" --architecture "$ARCHITECTURE" --maximum-glibc 2.39 \
  --manifest "$APPDIR/usr/share/copypaste/gstreamer-camera-runtime.json"
python3 "$ROOT/scripts/release/bundle-linux-keybinder.py" \
  --appdir "$APPDIR" --architecture "$ARCHITECTURE" \
  --manifest "$APPDIR/usr/share/copypaste/keybinder-runtime.json"
sed 's#^Exec=.*#Exec=AppRun %U#' "$DESKTOP_TEMPLATE" > "$APPDIR/com.copypaste.CopyPaste.desktop"
cp "$ICON" "$APPDIR/com.copypaste.CopyPaste.png"
cat > "$APPDIR/AppRun" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unset LD_ASSUME_KERNEL LD_AUDIT LD_BIND_NOW LD_DEBUG LD_DEBUG_OUTPUT LD_DYNAMIC_WEAK \
  LD_HWCAP_MASK LD_LIBRARY_PATH LD_ORIGIN_PATH LD_PRELOAD LD_PROFILE LD_SHOW_AUXV \
  LD_TRACE_LOADED_OBJECTS
export LD_LIBRARY_PATH="$HERE/usr/lib/gstreamer-runtime:$HERE/usr/lib/copypaste/lib"
export GST_PLUGIN_PATH="$HERE/usr/lib/gstreamer-1.0"
export GST_PLUGIN_PATH_1_0="$HERE/usr/lib/gstreamer-1.0"
export GST_PLUGIN_SYSTEM_PATH="$HERE/usr/lib/gstreamer-1.0"
export GST_PLUGIN_SYSTEM_PATH_1_0="$HERE/usr/lib/gstreamer-1.0"
export GST_PLUGIN_SCANNER="$HERE/usr/libexec/gstreamer-1.0/gst-plugin-scanner"
exec "$HERE/usr/lib/copypaste/copypaste" "$@"
EOF
chmod 755 "$APPDIR/AppRun"
: "${APPIMAGETOOL:?APPIMAGETOOL must name the pinned appimagetool binary}"
[[ -x "$APPIMAGETOOL" ]] || { echo "ERROR: APPIMAGETOOL is not executable" >&2; exit 1; }
APPIMAGE="$DIST/CopyPaste-v$VERSION-linux-$ARCHITECTURE.AppImage"
ARCH="$ARCHITECTURE" "$APPIMAGETOOL" "$APPDIR" "$APPIMAGE"
[[ -s "$APPIMAGE" && -f "$DEB" ]] || {
  echo "ERROR: Linux package build did not produce every required format" >&2
  exit 1
}

if [[ ",$FORMATS," == *,rpm,* ]]; then
  [[ -s "$RPM" ]] || { echo "ERROR: required RPM package is missing" >&2; exit 1; }
fi
