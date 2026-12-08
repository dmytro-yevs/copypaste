#!/usr/bin/env bash
# build-cli-tarball.sh — build, ad-hoc sign and archive the CLI for the
# Homebrew formula, with its shell completions and man page.
#
#   Usage: scripts/release/build-cli-tarball.sh <version> [arch] [--reuse-build]
#
# Output: dist/copypaste-cli-v<version>-macos-<arch>.tar.gz  (+ .sha256)
#
# macOS only. The CLI uses the daemon the CopyPaste app runs, so no daemon
# ships here. Completions and the man page come from the built binary, so the
# build must be runnable on this Mac.
#
# The signing here is not about Gatekeeper. macOS on Apple Silicon will not
# execute an unsigned Mach-O at all — the kernel requires at least an ad-hoc
# signature — so this is the floor for a binary that has to run, not an extra.
set -euo pipefail

VERSION="${1:-}"
[[ -n "$VERSION" ]] || { echo "ERROR: version required. Usage: $0 <version> [arch]" >&2; exit 1; }
VERSION="${VERSION#v}"

ARCH="${2:-}"
if [[ -z "$ARCH" ]]; then
    case "$(uname -m)" in
        arm64)  ARCH="arm64"  ;;
        x86_64) ARCH="x86_64" ;;
        *) echo "ERROR: cannot infer arch from $(uname -m)" >&2; exit 1 ;;
    esac
fi
case "$ARCH" in
    arm64)  TRIPLE="aarch64-apple-darwin" ;;
    x86_64) TRIPLE="x86_64-apple-darwin"  ;;
    *) echo "ERROR: arch must be arm64 or x86_64" >&2; exit 1 ;;
esac

REUSE_BUILD="${3:-}"
case "$REUSE_BUILD" in
    ""|--reuse-build) ;;
    *) echo "ERROR: third argument must be --reuse-build" >&2; exit 1 ;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

[[ "$(uname -s)" == "Darwin" ]] || { echo "ERROR: must run on macOS" >&2; exit 1; }

DIST="dist"
OUT="${DIST}/copypaste-cli-v${VERSION}-macos-${ARCH}.tar.gz"
mkdir -p "$DIST"

if [[ "$REUSE_BUILD" == "--reuse-build" ]]; then
    echo "==> Reusing $TRIPLE binaries from the app build"
    BUILD_DIR="target/release"
else
    echo "==> Building for $TRIPLE"
    rustup target add "$TRIPLE" >/dev/null 2>&1 || true
    cargo build --release --locked --target "$TRIPLE" -p copypaste-cli
    BUILD_DIR="target/${TRIPLE}/release"
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

# Cargo names the binary `copypaste`; every package ships it as copypaste-cli.
src="${BUILD_DIR}/copypaste"
[[ -f "$src" ]] || { echo "ERROR: $src missing" >&2; exit 1; }
CLI="$STAGE/copypaste-cli"
cp "$src" "$CLI"
# A stable --identifier so the signature is not derived from the filename
# plus a build hash. Under ad-hoc the cdhash still moves every build; the
# identifier not moving is what keeps anything keyed on it deterministic.
# Hardened runtime as in the app bundle.
codesign --force --sign - \
    --identifier "com.copypaste.copypaste-cli" \
    --timestamp=none \
    --options runtime \
    "$CLI"
codesign --verify --strict "$CLI"
echo "    signed copypaste-cli"

mkdir "$STAGE/completions" "$STAGE/man"
"$CLI" completions bash > "$STAGE/completions/copypaste-cli.bash"
"$CLI" completions zsh > "$STAGE/completions/_copypaste-cli"
"$CLI" completions fish > "$STAGE/completions/copypaste-cli.fish"
"$CLI" man > "$STAGE/man/copypaste-cli.1"
for generated in "$STAGE"/completions/* "$STAGE/man/copypaste-cli.1"; do
    [[ -s "$generated" ]] || { echo "ERROR: $generated is empty" >&2; exit 1; }
done

# Licences travel with the binaries — the formula declares
# `license any_of: ["MIT", "Apache-2.0"]` and both texts should be present in
# what the user actually downloaded.
cp LICENSE-MIT LICENSE-APACHE "$STAGE/"

echo "==> Archiving"
# Archive root is the formula's install root: `copypaste-cli`, `completions/`
# and `man/`, not a version-named directory.
#
# --no-mac-metadata / COPYFILE_DISABLE stop bsdtar writing ._AppleDouble
# entries for extended attributes. Without it the archive carries resource
# forks that are meaningless off macOS and that change the checksum depending
# on which xattrs happened to be set.
COPYFILE_DISABLE=1 tar --no-mac-metadata -czf "$OUT" -C "$STAGE" .

echo "==> Checksum"
( cd "$DIST" && shasum -a 256 "$(basename "$OUT")" > "$(basename "$OUT").sha256" )
cat "${OUT}.sha256"

echo
ls -lh "$OUT"
