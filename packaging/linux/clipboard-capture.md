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
| GNOME on Wayland (Mutter has no data-control) | CopyPaste GNOME companion bridge (`app.copypaste.GnomeIntegration`) | `linux-gnome-wayland-clipboard` | yes |
| KDE Plasma with the patched KWin bridge | KWin bridge (`org.kde.KWin`) | `linux-kwin-wayland-clipboard` | yes |

The daemon prefers `ext-data-control-v1` and binds the deprecated wlr protocol
only when the compositor lacks the extension. Source app exclusions need a
path that names the source app; on data-control alone capture stops while
exclusions are set, and the app says so.

Compositor support is from <https://wayland.app/protocols/ext-data-control-v1>
and <https://wayland.app/protocols/wlr-data-control-unstable-v1> (checked
2026-12-06). Mutter 51, Weston and GameScope expose neither protocol.

## When capture cannot run

The daemon reports the cause as a code in `reason` of the `clipboard_capture`
capability on `status` (also shown by `copypaste-cli doctor`). Setup and
Settings → Clipboard → Clipboard access show one line with the fix.

| Code | Cause | What the user is told to do |
|---|---|---|
| `linux-no-display` | Neither a Wayland nor an X11 display | Run CopyPaste in a desktop session |
| `linux-wayland-unreachable` | Wayland session, socket cannot be opened | Restart CopyPaste |
| `linux-xwayland-only` | Wayland session, only `DISPLAY` reachable | Start CopyPaste from the desktop |
| `linux-data-control-missing` | Compositor exposes no data-control protocol | Use an X11 session |
| `linux-companion-required` | GNOME, or a bridge adapter whose bridge is gone | Open setup to add the companion |
| `linux-companion-outdated` | Bridge answers with another protocol version | Open setup to update the companion |
| `linux-no-seat` | Protocol bound, compositor reports no `wl_seat` | Sign out and back in |
| `linux-sandboxed` | Flatpak or Snap sandbox hides the protocol or socket | Install the deb or AppImage |
| `linux-x11-unreachable` | X11 display cannot be opened or was lost | Restart CopyPaste |
| `linux-xfixes-missing` | X server lacks XFixes 2 | Update it or use Wayland |
| `linux-disconnected` | A working connection dropped; reconnecting | Nothing; it reconnects |

The daemon also logs each new cause once (`clipboard capture is blocked`,
field `reason`).

## Checking on real sessions

- GNOME on Wayland without the companion: setup shows
  `linux-companion-required` with Open setup; after enabling the companion,
  Check again shows Ready and copies are captured with their source app.
- KDE Plasma 6.7 and Sway or Hyprland: Ready over data-control; adding a
  source exclusion pauses capture with the companion message.
- An X11 session on any desktop: Ready over XFixes.
- `env -u WAYLAND_DISPLAY` in a Wayland session: `linux-xwayland-only`.
