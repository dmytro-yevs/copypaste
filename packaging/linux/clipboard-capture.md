# Linux clipboard capture paths

Linux is a supported production platform. The daemon picks one capture path
when it starts and probes again every five seconds while that path is down.
A Wayland session never falls back to XWayland: XWayland only sees copies
made by X11 apps, so that fallback would capture some copies silently and miss
the rest.

| Session | Path | Daemon backend | Source app |
|---|---|---|---|
| X11 (any desktop) | XFixes 2 selection events | `linux-x11-system-clipboard` | yes |
| Wayland with `ext-data-control-v1` (KWin 6.7, Sway 1.11, Hyprland, COSMIC, niri, labwc, river, Mir) | data-control | `linux-wayland-data-control` | no |
| Wayland with only `wlr-data-control-unstable-v1` (Wayfire 0.9, older wlroots compositors) | data-control | `linux-wayland-data-control` | no |
| GNOME on Wayland (Mutter has no data-control) | CopyPaste GNOME companion bridge (`app.copypaste.GnomeIntegration`) | `linux-gnome-wayland-clipboard` | with the compositor runtime |
| KDE Plasma with the patched KWin bridge | KWin bridge (`org.kde.KWin`) | `linux-kwin-wayland-clipboard` | yes |

The daemon prefers `ext-data-control-v1` and binds the deprecated wlr protocol
only when the compositor lacks the extension.

## Basic capture

Data-control and a stock GNOME Shell do not say which app a copy comes from.
Setup and Settings call this basic capture: every format is captured, the
source app stays empty, and `source_attribution` is `unsupported`. Source app
exclusions need a path that names the source app, so capture stops while any
exclusion is set: nothing is read, `clipboard_capture` is `needs_companion`,
the header shows Blocked and opens the setting that names the cause, and
`copypaste-cli status` and `watch` say that capture is held. Pause keeps
working.

On GNOME the packaged extension reads the clipboard through
`Meta.Selection` and sends the daemon one `OwnerChanged` signal for each
change, without polling. The daemon then asks for one format at a time. For a
Wayland app the Shell answers with the pipe the app writes into, so the daemon
reads the value itself. For an X11 app and for values Mutter holds, the Shell
writes into a file in memory that the daemon passes, sealed at the size the
daemon accepts. No value travels through D-Bus, so the size limits are the same
as on other systems. The Shell copies in pieces, which it frees at its next
garbage collection, instead of with `g_output_stream_splice_async`: since GLib
2.90 that function starts a read inside the callback of the one before, which
Mutter's X11 stream drops (`meta_x11_selection_input_stream_flush` in 51.0).

In the other direction Mutter writes a value into the pipe of the reading app on
the main loop of the Shell, and that pipe is a blocking one. Since GLib 2.90 it
writes 256 KiB at a time, so the desktop freezes when the app waits for the Shell
instead of reading (<https://gitlab.gnome.org/GNOME/mutter/-/issues/5301>). Two
things keep CopyPaste out of this:

- The source of the native library returns at most `PIPE_BUF` bytes per read,
  which fit into any pipe that polls as writable.
- CopyPaste windows never fetch the clipboard to enable Paste. Flutter's Linux
  engine does so on every focus, so `LinuxClipboardBinding` asks the runner,
  which looks at the names of the formats.

A text that Mutter or an X11 app holds still goes through the pipe in large
writes when the user pastes it into any Wayland app.

All formats of one copy share a deadline of 3 seconds; what a stalled writer did
not deliver by then is left out. A copy that delivered nothing is read once
more, because some X11 apps answer only one large request at a time and Mutter
asks first. The writer status in each signal is one of:

| Status | Meaning |
|---|---|
| `verified` | The patched Mutter named the writer |
| `no-client`, `no-app-id`, `ambiguous` | The patched Mutter could not name this writer |
| `unsupported` | Stock Mutter: no writer is ever named |
| `restored` | The writer exited and Mutter offers its last text or image again |

A restored value has lost its password-manager hint, so the daemon keeps what
it decided about the original instead of treating the value as a new copy. An
empty `x-kde-passwordManagerHint` counts as a secret, because GTK 4 apps can
offer the hint but not send its value.

The compositor runtime package adds a GNOME session with a patched Mutter that
exports `meta_selection_source_get_writer_identity`. The same extension finds
it when it starts and reports verified source apps, so exclusions work there.

Compositor support is from <https://wayland.app/protocols/ext-data-control-v1>
and <https://wayland.app/protocols/wlr-data-control-unstable-v1> (checked
2026-12-06). Mutter 51, Weston and GameScope expose neither protocol.

### GNOME versions

The extension supports GNOME Shell 46 to 51 (`shell-version` in its
`metadata.json`). One build of its native library serves all of them. GJS cannot
implement `MetaSelectionSource` itself, because `read_async` takes a callback
(`gjs/gi/function.cpp`), and Mutter's own `MetaSelectionSourceMemory` offers a
single format. The library therefore adds a source with several formats. It does
not link to Mutter, and compares the size of the class and instance with the
running Mutter before use; `meta-selection.h` and `meta-selection-source.h` are
identical from Mutter 46.9 to 51.2. Build it with `libmutter-14` or any later
version.

What differs between versions is `GIRepository`: GNOME 49 moved to 3.0, where the
typelib search path belongs to an instance.

| GNOME Shell | How it was checked (2026-12-31) |
|---|---|
| 46 (Ubuntu 24.04), 50.1 (Ubuntu 26.04.1), 51.0 (Ubuntu 26.10) | Real sessions: text, HTML, files, 15 MB images, 100 KB to 15 MB from a GTK 3 X11 app that stays open, an X11 app that stalls, a secret, an exclusion, paste-back and Quick Paste |
| 47, 48, 49 | Source comparison only: the Mutter and Shell APIs the extension calls did not change between 46.9 and 50.7 |

On any other version setup says that GNOME is not supported yet and lets the
user finish; Settings → Clipboard shows the same text. To add a version, compare
the two headers above and the APIs the extension calls, run the checks at the
end of this page in a real session, and extend `shell-version` and
`supportedShellVersions` in `manifest.json`.

### Who may read the clipboard

The bridge answers only a caller that has the user's UID, owns
`app.copypaste.Daemon`, and runs the CopyPaste daemon according to
`/proc/<pid>/exe`. The extension of a deb or rpm accepts only
`/usr/lib/copypaste/copypaste-daemon`. A copy in the user's own extension
folder, which an AppImage or a developer installs, accepts any executable named
`copypaste-daemon`, because its path is not fixed.

This keeps out other programs that take the bus name, by mistake or to read
copies. It does not stop a program of the same user that sets out to read them:
such a program can start the real daemon with its own code preloaded, change the
extension in the user's folder, or read the clipboard as a focused window does.
Linux desktops give no protection between unsandboxed programs of one user.

## When capture cannot run

The daemon reports the cause as a code in `reason` of the `clipboard_capture`
capability on `status` (also shown by `copypaste-cli doctor`). Setup and
Settings → Clipboard → Clipboard access show one line with the fix. While the
capture loop runs, the header shows Blocked and `copypaste-cli` says held for
every state of the capability except `available`.

| Code | Cause | What the user is told to do |
|---|---|---|
| `linux-no-display` | Neither a Wayland nor an X11 display | Run CopyPaste in a desktop session |
| `linux-wayland-unreachable` | Wayland session, socket cannot be opened | Restart CopyPaste |
| `linux-xwayland-only` | Wayland session, only `DISPLAY` reachable | Start CopyPaste from the desktop |
| `linux-data-control-missing` | Compositor exposes no data-control protocol | Use an X11 session |
| `linux-companion-required` | GNOME, or a bridge adapter whose bridge is gone | Open setup, then sign out and back in; on an unsupported GNOME version, look for a CopyPaste update |
| `linux-companion-outdated` | The loaded extension speaks another protocol version | After a deb or rpm update: sign out and back in. AppImage: open setup, which updates the extension, then sign out and back in |
| `linux-no-seat` | Protocol bound, compositor reports no `wl_seat` | Sign out and back in |
| `linux-sandboxed` | Flatpak or Snap sandbox hides the protocol or socket | Install the deb or AppImage |
| `linux-x11-unreachable` | X11 display cannot be opened or was lost | Restart CopyPaste |
| `linux-xfixes-missing` | X server lacks XFixes 2 | Update it or use Wayland |
| `linux-disconnected` | A working connection dropped; reconnecting | Nothing; it reconnects |

The daemon also logs each new cause once (`clipboard capture is blocked`,
field `reason`).

## Checking on real sessions

- GNOME on Wayland without the companion: setup shows
  `linux-companion-required` with Open setup, which turns on the packaged
  extension. GNOME Shell finds a newly installed extension only at login, so
  setup asks to sign out; after the next login it shows that basic capture is
  on. An update that raises `version` in `metadata.json` (the bridge protocol)
  also runs only after the next login, and setup says so until then. Adding a
  source exclusion pauses capture and says to remove it. In the
  session of the compositor runtime package it shows Ready.
- KDE Plasma 6.7 and Sway or Hyprland: basic capture over data-control; adding
  a source exclusion pauses capture with the companion message.
- An X11 session on any desktop: Ready over XFixes.
- `env -u WAYLAND_DISPLAY` in a Wayland session: `linux-xwayland-only`.
