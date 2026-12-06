#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
[[ $# == 2 ]] || { echo "usage: $0 <output-executable> <trust-public-key.pem>" >&2; exit 2; }
# The helper keeps this key for as long as it stays installed, so a release
# build must name the committed release key.
trust_key="$(python3 "$root/scripts/release/keychain_trust.py" initializer --public "$2")"
xcrun clang -Os -mmacosx-version-min=14.0 -fstack-protector-strong \
    -Wall -Wextra -Werror -Wno-deprecated-declarations \
    "-DCOPYPASTE_KEYCHAIN_TRUST_KEY=${trust_key}" \
    -framework Security -framework CoreFoundation \
    "$root/packaging/macos/keychain-access.c" -o "$1"
