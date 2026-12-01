#!/usr/bin/env bash
# The vendored OCR dictionary carries unit tests outside any Cargo package.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
binary="${RUNNER_TEMP:-$(mktemp -d)}/ocr-dictionary-tests.exe"
rustc +1.96 --test "$ROOT/modules/ocr/vendor/paddle-ocr-rs/src/dictionary.rs" -o "$binary"
"$binary"
