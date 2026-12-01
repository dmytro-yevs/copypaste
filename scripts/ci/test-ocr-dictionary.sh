#!/usr/bin/env bash
# The vendored OCR dictionary carries unit tests outside any Cargo package.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
binary="${RUNNER_TEMP:-$(mktemp -d)}/ocr-dictionary-tests.exe"
rustc +1.96 --test modules/ocr/vendor/paddle-ocr-rs/src/dictionary.rs -o "$binary"
"$binary"
