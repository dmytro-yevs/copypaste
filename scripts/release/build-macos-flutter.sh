#!/usr/bin/env bash
set -euo pipefail

VERSION="${1:-}"
BUILD_NUMBER="${2:-1}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || {
    echo "ERROR: usage: $0 <stable-version> [build-number]" >&2
    exit 1
}
[[ "$BUILD_NUMBER" =~ ^[1-9][0-9]*$ ]] || {
    echo "ERROR: build-number must be a positive integer" >&2
    exit 1
}

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
APP_ROOT="$ROOT/apps/copypaste_flutter"
SOURCE_APP="$APP_ROOT/build/macos/Build/Products/Release/CopyPaste.app"
DIST_APP="$ROOT/dist/CopyPaste.app"

[[ "$(uname -s)" == "Darwin" ]] || {
    echo "ERROR: macOS release packaging requires macOS" >&2
    exit 1
}

python3 "$ROOT/scripts/release/version.py" check --version "$VERSION" --build-number "$BUILD_NUMBER"

export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"
# The Xcode "Bundle Runtime Daemon" phase builds the daemon that ships. Building
# it here as well compiles it twice: a joint build with the CLI resolves other
# dependency features, and Xcode sets another deployment target and SDK root.
python3 "$ROOT/scripts/ci/timed.py" compilation cargo build --manifest-path "$ROOT/Cargo.toml" --release --locked \
    -p copypaste-cli

cd "$APP_ROOT"
python3 "$ROOT/scripts/ci/timed.py" dependencies flutter pub get --enforce-lockfile
python3 "$ROOT/scripts/ci/timed.py" compilation flutter build macos --release --no-pub \
    --build-name "$VERSION" \
    --build-number "$BUILD_NUMBER"

[[ -x "$SOURCE_APP/Contents/MacOS/CopyPaste" ]] || {
    echo "ERROR: Flutter did not produce the release application" >&2
    exit 1
}
[[ -x "$SOURCE_APP/Contents/MacOS/copypaste-daemon" ]] || {
    echo "ERROR: release application does not contain copypaste-daemon" >&2
    exit 1
}
while IFS= read -r binary; do
    [[ "$(lipo -archs "$binary")" == arm64 ]] || {
        echo "ERROR: $binary is not built for Apple Silicon only" >&2
        exit 1
    }
done < <(find "$SOURCE_APP/Contents" -type f -exec sh -c 'lipo -archs "$1" >/dev/null 2>&1' _ {} \; -print)
install -m 755 "$ROOT/target/release/copypaste" \
    "$SOURCE_APP/Contents/MacOS/copypaste-cli"

install -m 755 "$ROOT/packaging/macos/selfsign.sh" \
    "$SOURCE_APP/Contents/Resources/selfsign.sh"

# The Keychain helper gives the history key only to a daemon the bundle's
# release-signed trust manifest lists. Installed helpers keep the public key
# they were built with, so releases must use the committed one.
TRUST_DIR="$(mktemp -d)"
trap 'rm -rf "$TRUST_DIR"' EXIT
TRUST_KEY="$TRUST_DIR/signing.pem"
TRUST_PUBLIC="$ROOT/packaging/macos/keychain-trust.pem"
if [[ -n "${KEYCHAIN_TRUST_SIGNING_KEY:-}" ]]; then
    [[ -f "$TRUST_PUBLIC" ]] || {
        echo "ERROR: packaging/macos/keychain-trust.pem is missing; create it with" \
            "scripts/release/keychain_trust.py new-key" >&2
        exit 1
    }
    ( umask 077; printf '%s\n' "$KEYCHAIN_TRUST_SIGNING_KEY" > "$TRUST_KEY" )
elif [[ "${COPYPASTE_KEYCHAIN_TRUST_EPHEMERAL:-}" == 1 ]]; then
    # A throwaway key: no released helper trusts such a build.
    TRUST_PUBLIC="$TRUST_DIR/public.pem"
    python3 "$ROOT/scripts/release/keychain_trust.py" new-key \
        --private "$TRUST_KEY" --public "$TRUST_PUBLIC" >/dev/null
else
    echo "ERROR: KEYCHAIN_TRUST_SIGNING_KEY is not set. Set COPYPASTE_KEYCHAIN_TRUST_EPHEMERAL=1" \
        "for a local build that released helpers must not trust." >&2
    exit 1
fi
/bin/bash "$ROOT/scripts/release/build-macos-keychain-helper.sh" \
    "$SOURCE_APP/Contents/MacOS/copypaste-keychain" "$TRUST_PUBLIC"
# Hardened runtime. selfsign.sh re-signs only the helper and the app and keeps
# these entitlements; the daemon and the CLI keep this signature, so the
# daemon's cdhash below is the one installed systems run.
/usr/bin/codesign --force --sign - --timestamp=none --options runtime \
    "$SOURCE_APP/Contents/MacOS/copypaste-keychain"
/usr/bin/codesign --force --sign - --timestamp=none --options runtime \
    --entitlements "$APP_ROOT/macos/Runner/Daemon.entitlements" \
    "$SOURCE_APP/Contents/MacOS/copypaste-daemon"
/usr/bin/codesign --force --sign - --timestamp=none --options runtime \
    "$SOURCE_APP/Contents/MacOS/copypaste-cli"
python3 "$ROOT/scripts/release/keychain_trust.py" manifest \
    --daemon "$SOURCE_APP/Contents/MacOS/copypaste-daemon" --version "$VERSION" \
    --key "$TRUST_KEY" --public "$TRUST_PUBLIC" --resources "$SOURCE_APP/Contents/Resources"
rm -f "$TRUST_KEY"
/usr/bin/codesign --force --sign - --timestamp=none --options runtime \
    --entitlements "$APP_ROOT/macos/Runner/Release.entitlements" \
    "$SOURCE_APP"
/usr/bin/codesign --verify --deep --strict --verbose=2 "$SOURCE_APP"

rm -rf "$DIST_APP"
mkdir -p "$ROOT/dist"
ditto "$SOURCE_APP" "$DIST_APP"
cd "$ROOT"
scripts/release/make-dmg.sh "$VERSION" arm64
