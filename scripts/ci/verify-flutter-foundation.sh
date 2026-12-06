#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
APP="$ROOT/apps/copypaste_flutter"
VERSION_FILE="$ROOT/.flutter-version"
[[ -f "$VERSION_FILE" ]] || { echo "missing .flutter-version" >&2; exit 1; }
[[ -f "$APP/pubspec.yaml" ]] || { echo "missing apps/copypaste_flutter/pubspec.yaml" >&2; exit 1; }
expected="$(tr -d '\r\n[:space:]' < "$VERSION_FILE")"
[[ "$expected" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo ".flutter-version must be a stable Flutter version" >&2; exit 1; }
python3 "$ROOT/scripts/release/version.py" check
grep -Eq '^  shadcn_flutter: 0\.0\.55$' "$APP/pubspec.yaml" || { echo "pubspec.yaml must pin shadcn_flutter: 0.0.55" >&2; exit 1; }
grep -Eq '^  flutter_animate: 4\.5\.2$' "$APP/pubspec.yaml" || { echo "pubspec.yaml must pin flutter_animate: 4.5.2" >&2; exit 1; }
! grep -Eq '^  shadcn_ui:' "$APP/pubspec.yaml" || { echo "pubspec.yaml must not retain shadcn_ui" >&2; exit 1; }
! grep -Eq '^  bottom_navigator:' "$APP/pubspec.yaml" || { echo "pubspec.yaml must not retain bottom_navigator" >&2; exit 1; }
actual="$(flutter --version | awk '$1 == "Flutter" { print $2; exit }')"
[[ "$actual" == "$expected" ]] || { echo "Flutter $expected is required; found ${actual:-unknown}" >&2; exit 1; }
cd "$APP"
flutter pub get --enforce-lockfile
if [[ "${COPYPASTE_FLUTTER_STATIC_CHECKS:-1}" == 1 ]]; then
    dart format --output=none --set-exit-if-changed lib test
    flutter analyze --no-pub
fi
# package:test runs half as many suites as there are processors unless told
# otherwise; widget suites are single threaded, so use every processor.
jobs="${COPYPASTE_FLUTTER_TEST_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 2)}"
[[ "$jobs" =~ ^[1-9][0-9]*$ ]] || { echo "invalid test concurrency: $jobs" >&2; exit 1; }
# all: every suite. host-io: only suites that import dart:io, whose files,
# processes and platform checks can behave differently on this host; the
# remaining suites never reach the operating system and run on Linux.
# none: the build alone, where another job runs the suites on the same host.
# COPYPASTE_FLUTTER_COVERAGE=1 also writes coverage/lcov.info for a full run.
coverage=()
if [[ "${COPYPASTE_FLUTTER_COVERAGE:-0}" == 1 ]]; then coverage=(--coverage); fi
case "${COPYPASTE_FLUTTER_TESTS:-all}" in
    all)
        flutter test --no-pub --concurrency="$jobs" ${coverage[@]+"${coverage[@]}"} ;;
    host-io)
        suites=()
        while IFS= read -r suite; do suites+=("$suite"); done < <(grep -rlE "^import ['\"]dart:io['\"]" test --include='*_test.dart' | sort)
        (( ${#suites[@]} )) || { echo "no host-dependent Flutter suites found" >&2; exit 1; }
        echo "Running ${#suites[@]} host-dependent Flutter suites"
        flutter test --no-pub --concurrency="$jobs" "${suites[@]}" ;;
    none) ;;
    *)
        echo "COPYPASTE_FLUTTER_TESTS must be all, host-io or none" >&2; exit 1 ;;
esac
read -r -a build_arguments <<< "${COPYPASTE_FLUTTER_BUILD_ARGUMENTS:-}"
flutter build "${COPYPASTE_FLUTTER_BUILD_TARGET:?missing Flutter build target}" --debug --no-pub ${build_arguments[@]+"${build_arguments[@]}"}
