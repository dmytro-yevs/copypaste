# CopyPaste {{VERSION}}

## Downloads

| macOS | Windows | Linux | Android |
| --- | --- | --- | --- |
| [arm64]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-macos-arm64.dmg) | [x86_64]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-windows-x86_64-setup.exe) | [AppImage]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-linux-x86_64.AppImage) · [deb]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-linux-x86_64.deb) · [rpm]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-linux-x86_64.rpm) | [arm64]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-android-arm64.apk) · [armv7]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-android-armv7.apk) · [Universal]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-android.apk) · [CopyPaste Access]({{DOWNLOAD_BASE}}/CopyPaste-v{{VERSION}}-android-access.apk) |

Most Android phones need the arm64 APK; armv7 is for older 32-bit phones, and the much larger universal APK runs on any device. Each download has a `.sha256` checksum and a `.sig` signature next to it. The `copypaste-compositor-runtime` files are an opt-in GNOME session package, which lets CopyPaste name the app of each copy, with its license and build records, and the other `.json` files are release qualification records; installing CopyPaste needs neither.

Self-hosted sync relay: `ghcr.io/dmytro-yevs/copypaste-relay:{{VERSION}}`, or the `copypaste-relay` Linux archives below. The setup guide is `packaging/relay` in the repository.

## Changes

{{CHANGES}}
