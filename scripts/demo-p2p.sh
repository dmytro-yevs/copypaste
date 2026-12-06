#!/usr/bin/env bash
# End-to-end peer-sync demo: two daemons, one host, no shared state.
#
# Each daemon gets its own XDG_DATA_HOME — so its own database, its own device
# secret, its own socket and its own paired-device file — and its own peer port.
# Nothing here reaches into a database or a key: everything happens through the
# CLI, over the daemon socket, exactly as a user would drive it.
#
# Pairing decides which devices receive a history, so only the CopyPaste app
# may start or confirm it. This script shows the command line being refused;
# to see two devices sync, open CopyPaste on both, choose Devices, then Add
# device, and compare the code on both screens. `copypaste sync` then works.
#
# Discovery is expected to be unavailable in a container. That is the point of
# the explicit `--addr`: mDNS saves typing an address and nothing else, so the
# demo passes with multicast filtered, which is also the state of a locked-down
# office network.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
A_DIR="$(mktemp -d)"
B_DIR="$(mktemp -d)"
A_PORT=47701
B_PORT=47702
export COPYPASTE_EPHEMERAL_KEY=1

# Prefer the pinned toolchain, fall back to whatever `cargo` resolves to.
#
# The obvious `command -v cargo +1.96` does not test what it looks like it
# tests: bash's `command -v` takes several names and exits 0 if *any* of them
# resolves, so `cargo` alone satisfies it and the pin is applied even on a
# machine with no 1.96 installed — where every later invocation then fails with
# a rustup error instead of falling back. Ask the toolchain itself.
CARGO="cargo"
cargo +1.96 --version >/dev/null 2>&1 && CARGO="cargo +1.96"

cleanup() {
    [[ -n "${A_PID:-}" ]] && kill "$A_PID" 2>/dev/null || true
    [[ -n "${B_PID:-}" ]] && kill "$B_PID" 2>/dev/null || true
    wait "${A_PID:-}" 2>/dev/null || true
    wait "${B_PID:-}" 2>/dev/null || true
    rm -rf "$A_DIR" "$B_DIR"
}
trap cleanup EXIT

step() { printf '\n\033[1;36m▶ %s\033[0m\n' "$*"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$*"; }
fail() { printf '  \033[31m✗ %s\033[0m\n' "$*"; exit 1; }

# Every CLI call names which device it is talking to by swapping the data home.
a() { XDG_DATA_HOME="$A_DIR" COPYPASTE_SOCKET="$A_DIR/daemon.sock" "$CLI" "$@"; }
b() { XDG_DATA_HOME="$B_DIR" COPYPASTE_SOCKET="$B_DIR/daemon.sock" "$CLI" "$@"; }

# Item content on one device, one line per item. Reads `list --json` rather
# than the table so nothing depends on column widths.
contents() {
    "$@" list --limit 100 --json \
        | tr ',' '\n' \
        | grep -o '"content": *"[^"]*"' \
        | cut -d'"' -f4
}

has_item() {
    local needle="$1"
    shift
    contents "$@" | grep -qxF "$needle"
}

step "Building"
$CARGO build --release -p copypaste-daemon -p copypaste-cli \
    --features copypaste-daemon/dev-ephemeral-key 2>&1 | tail -3

DAEMON="$ROOT/target/release/copypaste-daemon"
CLI="$ROOT/target/release/copypaste"

step "Starting two daemons on separate data directories and ports"
XDG_DATA_HOME="$A_DIR" COPYPASTE_SOCKET="$A_DIR/daemon.sock" \
    "$DAEMON" --foreground --data-dir "$A_DIR" --port "$A_PORT" --device-name device-a &
A_PID=$!
XDG_DATA_HOME="$B_DIR" COPYPASTE_SOCKET="$B_DIR/daemon.sock" \
    "$DAEMON" --foreground --data-dir "$B_DIR" --port "$B_PORT" --device-name device-b &
B_PID=$!

for _ in $(seq 1 50); do
    a status >/dev/null 2>&1 && b status >/dev/null 2>&1 && break
    sleep 0.2
done
a status >/dev/null || fail "daemon A did not become ready"
b status >/dev/null || fail "daemon B did not become ready"
ok "A on port $A_PORT, B on port $B_PORT"

step "Give each device something the other has never seen"
a add "alpha one"
a add "alpha two"
b add "bravo one"
ok "A has 2 items, B has 1"

step "Credential-shaped text is stored as ordinary content"
a add "AKIAIOSFODNN7EXAMPLE"
has_item "AKIAIOSFODNN7EXAMPLE" a || fail "the text was not stored on A"
ok "stored without classification"

step "Pairing is the CopyPaste app's alone"
if a pair create >/dev/null 2>"$A_DIR/pair.err"; then
    fail "the command line started a pairing"
fi
grep -q "only the CopyPaste app" "$A_DIR/pair.err" || fail "the refusal did not name the app"
if b pair join "000000" --addr "127.0.0.1:$A_PORT" 2>/dev/null; then
    fail "the command line joined a pairing"
fi
if a peers --json | grep -q '"pairing_id"'; then
    fail "a refused pairing left a device behind"
fi
ok "refused: in CopyPaste choose Devices, then Add device, on both computers"

step "Done"
a status
b status
printf '\n\033[1;32mPeer-sync demo passed: pair the devices in CopyPaste to sync them.\033[0m\n'
