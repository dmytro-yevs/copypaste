#!/usr/bin/env bash
# Run the maintained native X11 clipboard fixture in an isolated Xvfb server.
set -euo pipefail

fixture_root=$(mktemp -d)
display_number=${COPYPASTE_X11_FIXTURE_DISPLAY:-:97}
xvfb_pid=''
cleanup() {
  if [[ -n "$xvfb_pid" ]]; then
    kill "$xvfb_pid" 2>/dev/null || true
    wait "$xvfb_pid" 2>/dev/null || true
  fi
  rm -rf "$fixture_root"
}
trap cleanup EXIT

Xvfb "$display_number" -screen 0 1280x800x24 -nolisten tcp >/tmp/copypaste-x11-fixture.log 2>&1 &
xvfb_pid=$!
for _ in $(seq 1 100); do
  if xdpyinfo -display "$display_number" >/dev/null 2>&1; then
    break
  fi
  sleep 0.02
done
xdpyinfo -display "$display_number" >/dev/null

export DISPLAY="$display_number"
export GDK_BACKEND=x11
export XDG_DATA_HOME="$fixture_root"
export COPYPASTE_X11_FIXTURE=1
python3 scripts/release/linux-clipboard-provider.py --build-helper "$fixture_root/linux-clipboard-provider"
export COPYPASTE_GTK_CLIPBOARD_PROVIDER="$fixture_root/linux-clipboard-provider"
# GTK initializes accessibility over D-Bus before publishing clipboard readiness.
# Keep that service on an owned bus instead of inheriting the runner's session,
# and activate it before the first fixture so its cold start is not charged to
# that fixture's provider readiness deadline.
dbus-run-session -- bash -c '
  dbus-send --session --print-reply --dest=org.a11y.Bus /org/a11y/bus org.a11y.Bus.GetAddress >/dev/null 2>&1 || true
  exec cargo test --locked -p copypaste-daemon live_x11_fixture -- --test-threads=1 --nocapture
' | tee "$fixture_root/test.log"
grep -q 'test result: ok. 13 passed' "$fixture_root/test.log"

kill "$xvfb_pid" 2>/dev/null || true
wait "$xvfb_pid" 2>/dev/null || true
xvfb_pid=''
disconnect_display=:98
Xvfb "$disconnect_display" -screen 0 1280x800x24 -nolisten tcp >/tmp/copypaste-x11-disconnect-fixture.log 2>&1 &
xvfb_pid=$!
for _ in $(seq 1 100); do
  if xdpyinfo -display "$disconnect_display" >/dev/null 2>&1; then
    break
  fi
  sleep 0.02
done
xdpyinfo -display "$disconnect_display" >/dev/null
export DISPLAY="$disconnect_display"
export COPYPASTE_X11_FIXTURE_XVFB_PID="$xvfb_pid"
cargo test --locked -p copypaste-daemon clipboard::linux::tests::x11_worker_clears_availability_after_x_server_disconnect -- --exact --test-threads=1 --nocapture | tee "$fixture_root/disconnect.log"
grep -q 'test result: ok. 1 passed' "$fixture_root/disconnect.log"
