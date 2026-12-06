# CopyPaste

CopyPaste keeps encrypted clipboard history on macOS, Android, Windows, and Linux.
It supports search, Quick Paste, private capture controls, device pairing, and
optional OCR, semantic search, SMS Codes, and Supabase Sync modules.

Download the latest release from [GitHub Releases](https://github.com/dmytro-yevs/copypaste/releases).

## Install on macOS

CopyPaste for macOS needs Apple silicon and macOS 14 or later. Install it with Homebrew:

```bash
brew tap dmytro-yevs/copypaste
```

```bash
brew install --cask copypaste
```

Or with the [install script](scripts/install.sh), which downloads the release DMG,
checks it against the published SHA-256 checksum, and copies `CopyPaste.app` into
`/Applications`, or `~/Applications` when `/Applications` is not writable:

```bash
curl -fsSL https://raw.githubusercontent.com/dmytro-yevs/copypaste/main/scripts/install.sh | sh
```

Options go after `sh -s --`: `--version v0.1.0`, `--dir ~/Applications`, or
`--dry-run` to download and verify without installing.

CopyPaste is not notarized, because Apple notarization requires a paid Apple
Developer Program membership. Both install paths re-sign the app with a local
identity on your Mac, and it opens without a Gatekeeper prompt. If you download
the DMG in a browser instead, macOS blocks the first launch: open
**System Settings → Privacy & Security** and choose **Open Anyway**.

## Install on Windows

Once CopyPaste is published to winget, install it on Windows (x64) with:

```powershell
winget install CopyPaste.CopyPaste
```

`winget upgrade CopyPaste.CopyPaste` updates it. Maintainers: see the
[Windows release setup](packaging/windows/README.md) for signing and winget publication.

## Install on Android

Download `CopyPaste-v<version>-android.apk` from the
[latest release](https://github.com/dmytro-yevs/copypaste/releases/latest) and open
it. CopyPaste is not on Google Play, so the device's protection may step in:

- **Play Protect scan.** Android may offer to scan an app it has not seen before.
  Let it scan, then continue the install.
- **Samsung Auto Blocker.** On recent Galaxy devices it is on by default and blocks
  installs from outside Google Play and Galaxy Store, in-app updates included. Turn
  it off in **Settings → Security and privacy → Auto Blocker**, install, then turn it
  back on.
- **Developer verification.** Since 30 September 2026, certified devices in Brazil,
  Indonesia, Singapore, and Thailand install apps only from developers verified by
  Google. If the install is refused there, use `adb install <file>.apk`, or Android's
  advanced flow for unverified apps, which adds a one-day wait.
- **CopyPaste SMS.** In some countries Play Protect blocks apps that read SMS when
  they come from a browser, messenger, or file manager, so the SMS companion app
  cannot be installed there that way. Only the SMS Codes module needs it.
- **CopyPaste Access.** An optional second app from the same release,
  `CopyPaste-v<version>-android-access.apk`, signed with the same key. It is one more
  background capture method next to ADB/Shizuku and polling: its accessibility
  service notices copies, so CopyPaste saves them with their source app and an
  excluded app is skipped instead of pausing capture. It reads only the app in
  front, the label of a tapped control, and "copied" notices, and keeps nothing.
  On Android 13 and later, turning it on may be blocked for an app installed from a
  file: open **Settings → Apps → CopyPaste Access → ⋮ → Allow restricted settings**,
  then turn it on in **Settings → Accessibility**. In some countries Play Protect
  blocks accessibility apps installed from a browser, messenger, or file manager, and
  Android's Advanced Protection turns off accessibility services that are not
  accessibility tools; use ADB, Shizuku, or polling capture there.

## History organization

History supports local-calendar date ranges, quick periods, and combined server-side
search, source, device, type, and tag filters before pagination. Pinned clips can
have multiple tags; unpinning retains their tag assignments. Tag definitions,
assignments, pin state, and pin order synchronize through the existing encrypted
P2P and optional cloud transports without changing a clip's capture timestamp.

Organization is stored separately from clipboard content. Each tag, membership,
and pin has an independent last-write-wins version, including removals, so
concurrent edits to different assignments do not overwrite one another. Backups
include organization; text exports contain clipboard content only. Update all
devices to use organization features. Older clients preserve organization as
opaque unsupported binary records rather than treating it as pasteable text.
Cloud synchronization continues to follow the configured server retention policy.

## Modules

- **OCR** reads text from images locally.
- **Semantic Search** finds related clips locally.
- **SMS Codes** copies verification codes from new Android SMS messages. CopyPaste itself never requests SMS access: only **CopyPaste SMS**, a separate small app from the same release signed with the same key, does.
- **Supabase Sync** synchronizes encrypted history through your Supabase project.
