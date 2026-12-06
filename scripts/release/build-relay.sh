#!/usr/bin/env bash
# Build the static Linux relay for the runner's architecture and pack it with
# its systemd unit as dist/copypaste-relay-v<version>-linux-<arch>.tar.gz.
set -euo pipefail

version="${1:?usage: build-relay.sh <version> <x86_64|aarch64>}"
architecture="${2:?usage: build-relay.sh <version> <x86_64|aarch64>}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "invalid version: $version" >&2; exit 2; }
case "$architecture" in
  x86_64 | aarch64) ;;
  *) echo "unsupported architecture: $architecture" >&2; exit 2 ;;
esac
[[ "$(uname -m)" == "$architecture" ]] || { echo "build $architecture on a native $architecture runner" >&2; exit 2; }

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
target="$architecture-unknown-linux-musl"
# ring compiles C; the musl wrapper keeps the binary free of glibc.
export "CC_${target//-/_}=musl-gcc"
cargo +1.96 build --release --locked -p copypaste-relay --target "$target"
binary="target/$target/release/copypaste-relay"

if grep -q NEEDED <<<"$(readelf --dynamic "$binary")"; then
  echo "the relay binary links shared libraries; it must be static" >&2
  exit 1
fi
reported="$("$binary" --version)"
[[ "$reported" == "copypaste-relay $version" ]] || { echo "binary reports '$reported', expected $version" >&2; exit 1; }

name="copypaste-relay-v$version-linux-$architecture"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
mkdir "$stage/$name"
install -m 0755 "$binary" "$stage/$name/copypaste-relay"
install -m 0644 packaging/relay/copypaste-relay.service packaging/relay/relay.env.example \
  LICENSE-MIT LICENSE-APACHE "$stage/$name/"

# Fixed owners, order and times make the archive depend on its contents only.
epoch="${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct)}"
mkdir -p dist
tar --sort=name --owner=0 --group=0 --numeric-owner --mtime="@$epoch" -C "$stage" -cf - "$name" \
  | gzip -9n > "dist/$name.tar.gz"
(cd dist && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
echo "built dist/$name.tar.gz"
