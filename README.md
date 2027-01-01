<div align="center">

<img src="apps/copypaste_flutter/assets/brand/copypaste.png" width="96" alt="CopyPaste logo">

# CopyPaste

**Encrypted clipboard history that syncs between your Mac, Windows PC, Linux desktop and Android phone, with no account and no server required.**

[![Latest release][badge-release]][releases]
[![CI][badge-ci]][ci]
[![License][badge-license]](#license)

[Website][website] · [Download](#install) · [Features](#features) · [Modules](#modules) · [Sync](#how-sync-works) · [Security](#security-and-privacy) · [Compare](#how-it-compares) · [Build](#build-from-source)

<img src=".github/media/demo.gif" width="860" alt="CopyPaste keeps text, images, files and code in its History, and a clip copied on the Mac appears in the History on an Android phone">

</div>

## Highlights

- **Everything you copy, searchable.** Text, links, code, colors, images and files, with the app they came from, encrypted on disk.
- **Quick Paste on desktop.** One shortcut opens a searchable picker over any app and pastes the clip you choose.
- **Your devices, synced directly.** Pair with a QR code or a code. Devices sync over the local network, through a relay you host, or through your own Supabase project. Every route is end-to-end encrypted.
- **Secrets stay hidden.** Detected passwords, tokens and card numbers are kept but masked until you unlock them with Touch ID, Windows Hello or the Android screen lock.
- **Only what you need.** OCR, semantic search, snippets, AI tools, SMS codes and cloud sync are optional modules that you install when you want them.

| Quick Paste | Android | Secret clips | Text in images |
| :---: | :---: | :---: | :---: |
| <img src=".github/media/quick-paste.png" width="200" alt="Quick Paste picker listing recent clips with number shortcuts"> | <img src=".github/media/android-history.png" width="170" alt="History on Android showing clips copied on a Mac"> | <img src=".github/media/secrets.png" width="220" alt="A copied token is masked in History and labelled Credentials"> | <img src=".github/media/ocr.png" width="260" alt="The OCR module shows the text it read from an image"> |

## Features

### Capture and History

- Captures text, images, files and screenshots, and keeps the source app and device of each clip. A copy keeps all its formats, such as HTML and RTF beside plain text, and pastes and syncs with them.
- Recognizes links, e-mail addresses, phone numbers, colors, code, JSON and paths, with previews for images, code, colors and files.
- Full-text search with filters for date, type, source app, device and tag. History is grouped by day.
- Pin clips, reorder pins and tag them. Select many clips to pin, tag, delete, share or queue them at once.
- Edit a clip before you paste it, or add a clip by hand.
- Retention by age (7 days to forever), an optional item limit, a storage quota and a maximum file size. Pinned clips are always kept. [LIMITS.md](LIMITS.md) lists every limit.
- Encrypted backups, portable backups any of your devices can restore, on request or on a schedule, an automatic backup before every data upgrade, and export of text history.
- Import history from Maccy, Alfred, Ditto, CopyQ, EcoPaste or a CopyPaste export; [IMPORT.md](crates/copypaste-core/src/transfer/IMPORT.md) says what carries over.

### Paste

- **Quick Paste** (macOS, Windows, Linux) opens with <kbd>⌘</kbd> <kbd>⇧</kbd> <kbd>C</kbd> or <kbd>Ctrl</kbd> <kbd>Shift</kbd> <kbd>C</kbd>. Type to search, press <kbd>Enter</kbd> to paste, <kbd>Shift</kbd> <kbd>Enter</kbd> to paste as plain text, or <kbd>⌘</kbd> <kbd>1</kbd>–<kbd>9</kbd> (<kbd>Ctrl</kbd> on Windows and Linux) for one of the first nine clips. Change any shortcut in **Settings → Shortcuts**.
- **Paste Queue** collects several copies and pastes them back one by one or all at once, in order or reversed, with the separator you choose.
- **Text transforms**: more than 60, including case changes, line cleanup, encoding and decoding, hashes, JSON and XML formatting, JSON to YAML, CSV to JSON, JWT decoding, timestamps and removing tracking from links. Chain them into pipelines and set a default per app.
- The menu bar or tray shows recent clips, copies the latest clip from another device and pauses capture for a while.

### Privacy controls

- **Content rules** match text, type, source app or size and then skip the copy, mark it secret, tag it, transform it or delete it after a while. Built-in rules mark credentials and payment cards as secret. Test a rule on sample text before you save it.
- **Secret clips** stay masked in History, Quick Paste, notifications and the tray until you unlock them.
- **Excluded apps** are never captured. Pick them from a list of installed apps.
- Copies that other apps mark as secret or temporary, such as those from password managers, can be skipped in **Settings → Privacy**.
- Block screenshots and screen recording of the CopyPaste window on macOS, Windows and Android.

### Sync and devices

- Pair with a QR code or an 8-character code. Both devices show the same verification code, and you confirm it on each.
- Send chosen clips to chosen devices, pause sync per device, choose which kinds of content each device receives, or let clips from other devices land straight on this clipboard.
- Files copied on one device can be downloaded on another, automatically or on demand, with resumable transfers.
- Pins, tags and edits merge field by field, so changes made on two devices do not overwrite each other.
- Removing a device removes it everywhere and rotates the cloud key, so it cannot read anything synced later.

### Android

- A clipboard panel in the CopyPaste keyboard, Quick Settings tiles, a home-screen widget and pinned shortcuts.
- **Transform** and **Add to Paste Queue** in the text selection menu of any app, and **Share to CopyPaste**.
- Android restricts background clipboard access. Onboarding explains the options: a one-time setup with Shizuku or `adb`, the optional CopyPaste Access app, the "display over other apps" permission, or the CopyPaste keyboard.

### General

- 12 languages: English, Chinese, French, German, Italian, Japanese, Korean, Polish, Portuguese, Spanish, Turkish and Ukrainian.
- Light, dark or system theme with accent colors.
- Starts at login, keeps capturing while the window is closed, and checks the signature of every update before installing it.
- A command-line client on desktop: `copypaste-cli list`, `search`, `copy`, `pin`, `send`, `watch`, `export`, `import`, `backup`, `doctor` and more, with `--json` output for scripts. Actions that touch files or your whole history ask you in the app first.

## Modules

Modules are optional and not installed by default. Install, update and remove them from **Settings → Modules**. Every package is signature-checked before it installs and before each load. Modules run as trusted native code and are not sandboxed.

| Module | What it does | Platforms |
| --- | --- | --- |
| [OCR](modules/ocr/README.md) | Reads text from images on the device, in Latin, Cyrillic, CJK, Arabic, Indic and other scripts. | macOS, Windows, Linux, Android |
| [Semantic Search](modules/semantic-search/README.md) | Finds clips by meaning with a local model, in History and Quick Paste. | macOS, Windows, Linux, Android |
| [SMS Codes](modules/sms-codes/README.md) | Copies verification codes from new SMS messages, through the separate CopyPaste SMS app. CopyPaste itself never asks for SMS access. | Android |
| [Supabase Sync](modules/supabase/README.md) | End-to-end encrypted sync through your own Supabase project, for devices that are rarely online at the same time. | macOS, Windows, Linux, Android |
| [Snippets](modules/snippets/README.md) | Reusable text and templates with collections, abbreviations, concealed snippets, and import and export. Synced end-to-end encrypted. | macOS, Windows, Linux, Android |
| [AI Tools](modules/ai-tools/README.md) | Lets MCP clients such as Claude, Codex, Cursor and VS Code search your history and snippets, with your approval for each connected tool. | Desktop; Android manages connections |

<img src=".github/media/modules.png" width="700" alt="Settings, Modules: the marketplace lists AI Tools, OCR and Semantic Search">

## Install

Download from [GitHub Releases][releases] only. Every app download has a `.sha256` checksum and a `.sig` signature next to it.

| Platform | Download | Requirements |
| --- | --- | --- |
| macOS | `CopyPaste-v<version>-macos-arm64.dmg`, Homebrew, or the install script | Apple silicon, macOS 14 or later |
| Windows | `CopyPaste-v<version>-windows-x86_64-setup.exe` | Windows 10 or 11, x64 |
| Linux | `.AppImage`, `.deb` or `.rpm` (`-linux-x86_64`) | x86_64, glibc 2.39 or later, such as Ubuntu 24.04 or Fedora 40 |
| Android | `-android-arm64.apk` for most phones, `-android-armv7.apk` for older 32-bit phones, `-android.apk` (universal, much larger) for anything else | Android 10 or later |

### macOS

With Homebrew:

```bash
brew tap dmytro-yevs/copypaste
```

```bash
brew install --cask copypaste
```

Or with the [install script](scripts/install.sh), which downloads the release DMG, checks it against the published SHA-256, and copies `CopyPaste.app` into `/Applications` (or `~/Applications` when `/Applications` is not writable):

```bash
curl -fsSL https://raw.githubusercontent.com/dmytro-yevs/copypaste/main/scripts/install.sh | sh
```

Options go after `sh -s --`: `--version v0.1.7`, `--dir ~/Applications`, or `--dry-run` to download and verify without installing.

CopyPaste is not notarized by Apple. Both install paths re-sign the app with a local identity on your Mac, so it opens without a Gatekeeper prompt. If you download the DMG in a browser instead, macOS blocks the first launch: open **System Settings → Privacy & Security** and choose **Open Anyway**.

### Windows

Download `CopyPaste-v<version>-windows-x86_64-setup.exe` from the [latest release][releases] and run it. Until the installer carries a publicly trusted signature, SmartScreen may show "Windows protected your PC": choose **More info → Run anyway**. CopyPaste updates itself from then on.

### Linux

Download the package for your distribution from the [latest release][releases], then:

```bash
sudo apt install ./CopyPaste-v<version>-linux-x86_64.deb
```

```bash
sudo dnf install ./CopyPaste-v<version>-linux-x86_64.rpm
```

Or run the AppImage directly:

```bash
chmod +x CopyPaste-v<version>-linux-x86_64.AppImage && ./CopyPaste-v<version>-linux-x86_64.AppImage
```

On GNOME 46 to 51 with Wayland, setup turns on the CopyPaste extension that comes with the app; sign out and back in once so that GNOME loads it. GNOME and most other Wayland desktops do not say which app a copy came from, so there copies have no source app, and capture stops while **Settings → Privacy → Excluded apps** has entries.

Each release is qualified on Ubuntu 24.04 with GNOME. The packages install `copypaste` (the app) and `copypaste-cli` (the command-line client) into `/usr/bin`.

### Android

Download the APK for your device from the [latest release][releases] and open it. The in-app updater picks the matching APK by itself later. CopyPaste is not on Google Play, so the device's protection may step in:

- **Play Protect** may offer to scan an app it has not seen before. Let it scan, then continue.
- **Samsung Auto Blocker** blocks installs from outside Google Play and Galaxy Store, in-app updates included. Turn it off in **Settings → Security and privacy → Auto Blocker**, install, then turn it back on.
- **Developer verification.** Since 30 September 2026, certified devices in Brazil, Indonesia, Singapore and Thailand install apps only from developers verified by Google. If the install is refused there, use `adb install <file>.apk`, or Android's advanced flow for unverified apps, which adds a one-day wait.
- **CopyPaste SMS**, the companion app that only the SMS Codes module needs, cannot be installed from a browser, messenger or file manager in some countries, because Play Protect blocks apps that read SMS when they come from those sources.
- **CopyPaste Access** (`CopyPaste-v<version>-android-access.apk`, optional, same release and signing key) is one more background capture method next to ADB/Shizuku and polling: its accessibility service notices copies, so CopyPaste saves them with their source app and skips an excluded app instead of pausing capture. It reads only the app in front, the label of a tapped control and "copied" notices, and keeps nothing. On Android 13 and later, Android may block turning it on for an app installed from a file: open **Settings → Apps → CopyPaste Access → ⋮ → Allow restricted settings**, then turn it on in **Settings → Accessibility**. Where Play Protect blocks accessibility apps from a browser, messenger or file manager, or Advanced Protection turns them off, use ADB, Shizuku or polling capture.

[packaging/android/INSTALL.md](packaging/android/INSTALL.md) walks through each of these step by step, and [PLATFORM_POLICIES.md](packaging/PLATFORM_POLICIES.md) lists the platform rules CopyPaste prepares for.

### Verify a download

```bash
shasum -a 256 -c CopyPaste-v<version>-macos-arm64.dmg.sha256
```

On Linux use `sha256sum -c` with the same file. On Windows, compare the output of `Get-FileHash CopyPaste-v<version>-windows-x86_64-setup.exe` with the `.sha256` file.

### Command-line client

Every desktop app includes the `copypaste-cli` command-line client, with shell completions and a man page, and puts it on your `PATH`: the Homebrew cask links it, the Linux packages install it into `/usr/bin`, and the Windows installer adds its folder to your user `PATH`. For an app installed from the DMG, the formula installs the same client:

```bash
brew install copypaste-cli
```

The client talks to the daemon the app runs, so it works while CopyPaste is running.

## Quick start

1. **Install** CopyPaste and open it. Onboarding walks you through the permissions your platform needs.
2. **Copy something.** It appears in History right away, encrypted on this device.
3. **Pair another device** from **Devices** with a QR code or a code, and confirm the verification code on both screens.
4. **Add modules** you want from **Settings → Modules**.

## How sync works

```mermaid
flowchart LR
    subgraph lan["Same network"]
        mac["macOS"] <-->|"mDNS + Noise"| win["Windows"]
        win <-->|"mDNS + Noise"| phone["Android"]
    end
    relay{{"Relay you host"}}
    cloud[("Your Supabase project")]
    away["Devices on other networks"]
    lan <==>|"direct QUIC, introduced by the relay"| away
    lan <-.->|"forwarding only if no direct path"| relay
    relay <-.-> away
    lan <-.->|"encrypted on the device"| cloud
    cloud <-.-> away
```

1. **Same network.** Paired devices find each other with mDNS and sync over a Noise-encrypted channel keyed by the pairing. No server, no account.
2. **Different networks.** A small [relay you host](crates/copypaste-relay/README.md) introduces your devices so they connect directly over QUIC, and forwards opaque encrypted frames only when no direct path exists. It stores nothing.
3. **Cloud, optional.** The [Supabase Sync](modules/supabase/README.md) module stores encrypted history in your own Supabase project. Content is encrypted on the device with keys protected by your sync passphrase, which never leaves the device.

Away from home, pick a path in **Settings → Sync → Away from home**: your own relay (one command sets it up with HTTPS on a VPS or a Raspberry Pi, see [packaging/relay](packaging/relay/README.md); paired devices offer to use it too), the Supabase Sync module, or router port mapping (UPnP). CopyPaste runs no relay or sync server of its own.

## Security and privacy

| | Protection |
| --- | --- |
| History on disk | SQLCipher database plus XChaCha20-Poly1305 encryption of each clip. Keys live in the platform keystore. |
| Device to device | A Noise session keyed by the pairing, on the local network and through the relay alike. |
| Relay | Sees IP addresses, online times, pairing counts and byte counts. Never sees clipboard content, metadata, device names or keys. |
| Cloud | Encrypted on the device before upload. The Supabase project stores ciphertext; [SECURITY.md](SECURITY.md) lists exactly what its operator can see. |
| OCR and semantic search | Run on the device. Models, queries and clip text stay local. |
| Telemetry | None. Diagnostics stay on the device until you export them, and clipboard content is never logged. |
| Network | GitHub for updates and the module catalog, Hugging Face when Semantic Search downloads a model, and the relay or Supabase project you set up. |

Report vulnerabilities privately as described in [SECURITY.md](SECURITY.md).

## How it compares

Most clipboard tools are either a history manager that stays on one computer or a sync tool that mirrors the current clipboard. CopyPaste keeps a full, searchable history on every device and keeps it in sync. It has no iOS app.

| | CopyPaste | Maccy | Ditto | CopyQ | CrossPaste | ClipCascade |
| --- | --- | --- | --- | --- | --- | --- |
| Platforms | macOS, Windows, Linux, Android | macOS | Windows | macOS, Windows, Linux | macOS, Windows, Linux, Android, iOS | macOS, Windows, Linux, Android |
| Searchable history | Yes | Yes | Yes | Yes | Yes | No |
| Sync between devices | Local network, your relay, your Supabase | No | Sends to configured PCs | No | Local network | Through a server |
| End-to-end encrypted sync | Always | — | Shared password | — | Optional | Optional |
| History encrypted on disk | Always | No | No | Optional | Not documented | No history |
| Secret clips behind biometrics | Yes | No | No | No | No | No |
| Needs an account or server | No | No | No | No | No | Yes |

<sub>Based on each project's own documentation in November 2026.</sub>

## Feedback

Report bugs and request features in [GitHub Issues](https://github.com/dmytro-yevs/copypaste/issues). The bug form asks for your version, platform and a diagnostics export from **Settings → Diagnostics**.

## Build from source

CopyPaste is a Rust workspace with a Flutter app on top, connected through `flutter_rust_bridge`. On desktop a separate `copypaste-daemon` process owns capture, the encrypted store and sync; on Android the same Rust runtime runs inside the app.

```text
apps/copypaste_flutter   Flutter app
crates/                  Rust core: storage, crypto, sync, P2P, cloud, daemon, CLI, relay
modules/                 First-party optional modules, each its own Cargo workspace
```

You need the Rust toolchain from `rust-toolchain.toml` and the Flutter version in `.flutter-version`.

```bash
cargo test --workspace --locked
```

```bash
cd apps/copypaste_flutter && flutter pub get --enforce-lockfile && flutter test --no-pub
```

Run the desktop app in development. The script builds the debug daemon first; the Rust bridge library is built by the Flutter native-assets hook:

```bash
cd apps/copypaste_flutter && ../../scripts/flutter-dev run -d macos
```

## License

Licensed under either of [Apache License 2.0](LICENSE-APACHE) or [MIT](LICENSE-MIT), at your option.

[releases]: https://github.com/dmytro-yevs/copypaste/releases/latest
[website]: https://dmytro-yevs.github.io/copypaste/
[ci]: https://github.com/dmytro-yevs/copypaste/actions/workflows/ci.yml
[badge-release]: https://img.shields.io/github/v/release/dmytro-yevs/copypaste?style=flat-square&label=release
[badge-ci]: https://img.shields.io/github/actions/workflow/status/dmytro-yevs/copypaste/ci.yml?branch=main&style=flat-square&label=CI
[badge-license]: https://img.shields.io/badge/license-MIT%20%7C%20Apache--2.0-blue?style=flat-square
