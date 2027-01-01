# Platform policies

Operating-system and store rules that can stop CopyPaste from installing,
updating or capturing, what the app does about each, and what to check when a
rule changes. Status as of December 2026. The owner's decisions apply: no paid
signing, no paid developer accounts and no Android Developer Console
registration.

## Android

### Developer verification

- **Rule.** Certified Android devices (Android 8+) install and update only apps
  whose package name is registered by a verified developer. In force since
  30 September 2026 for installs from participating stores in Brazil,
  Indonesia, Singapore and Thailand; expanding to all apps on certified devices
  during 2027. ADB installs are exempt, and users can turn on **Allow apps from
  unverified developers** once (24-hour wait). Updates of unregistered apps fail
  without one of the two.
  ([timeline](https://developer.android.com/developer-verification),
  [FAQ](https://developer.android.com/developer-verification/guides/faq),
  [advanced flow](https://support.google.com/android/answer/17588095))
- **What the app does.** CopyPaste is not registered. The updater reads
  `EXTRA_DEVELOPER_VERIFICATION_FAILURE_REASON` and reports an unverified
  developer or an unreachable verifier instead of a cancellation; Settings then
  links the [install guide](android/INSTALL.md) and offers the ADB command for
  the release. The signing certificate is pinned
  (`android-release-certificate-sha256` in `Cargo.toml`, checked by
  `scripts/release/verify-android-release.sh`) and the package names
  `com.copypaste.app` and `com.copypaste.app.sms` never change.
- **Re-check.** When enforcement reaches browser and file-manager installs in a
  region; the reason codes in `PackageInstaller`; that ADB stays exempt; an ADB
  way past the 24-hour wait. With a target above API 36 the installer also gets
  `Intent.EXTRA_INTENT` explaining the failure.

### Play Protect sideload blocking

- **Rule.** Enhanced fraud protection blocks installs from browsers, messengers
  and file managers when the APK requests `RECEIVE_SMS`, `READ_SMS`, a
  notification listener or accessibility; live in pilot markets and expanding.
  ([Google](https://blog.google/intl/en-in/products/launching-enhanced-fraud-protection-pilot-in-india/))
- **What the app does.** The main APK declares none of them;
  `scripts/ci/android_manifest_policy.py` fails CI (debug APK) and the release
  (every published APK) if the merged manifest gains one. SMS access lives only
  in the CopyPaste SMS companion, and SMS Codes works without it.
- **Re-check.** The capability list; any new capability (accessibility capture,
  notification access) must ship as a separate companion APK.

### Restricted settings

- **Rule.** Android 13+ keeps some settings greyed out for apps installed from a
  downloaded or local file until the user chooses **Allow restricted
  settings** in App info. ([Google](https://support.google.com/android/answer/12623953))
- **What the app does.** Setup detects such an install (`packageSource`) and
  shows the path with an **App info** button.
- **Re-check.** Which settings each Android release restricts; whether the
  overlay permission joins the list.

### Log access consent

- **Rule.** Since Android 13, `LogcatManagerService` asks the user before an app
  holding `READ_LOGS` reads other apps' logs, declines without asking while the
  app is not on screen, and remembers each answer for 60 seconds. A declined
  reader silently sees only its own lines.
  ([source](https://android.googlesource.com/platform/frameworks/base/+/refs/heads/main/services/core/java/com/android/server/logcat/LogcatManagerService.java))
- **What the app does.** The log trigger starts only while CopyPaste is
  visible. A one-shot dump tells a grant from a silent decline. Until access is
  granted (after a reboot or update, or after a decline), capture runs on the
  overlay check, and setup offers **Try again**.
- **Re-check.** The foreground rule and cache time in each Android release.

### Background restarts

- **Rule.** Apps targeting Android 12+ start foreground services from the
  background only with an exemption; `BOOT_COMPLETED` and
  `MY_PACKAGE_REPLACED` receivers are exempt, and Android 15 bars some service
  types (not `specialUse`) from `BOOT_COMPLETED`.
  ([Android](https://developer.android.com/develop/background-work/services/fgs/restrictions-bg-start))
- **What the app does.** Clipboard capture restarts after boot and after an app
  update, is sticky, and a refused foreground start stops quietly instead of
  crashing. Photo access is asked in setup, not on the first launch.
- **Re-check.** New boot-receiver type restrictions for `specialUse`.

### Device authentication

- **Rule.** `BiometricPrompt` needs the install-time permission
  `USE_BIOMETRIC`, also for the screen-lock credential. On Android 10 it refuses
  a device without biometric hardware even when the credential is allowed.
  ([Android](https://developer.android.com/reference/android/hardware/biometrics/BiometricPrompt),
  [Android 10 source](https://android.googlesource.com/platform/frameworks/base/+/refs/tags/android-10.0.0_r47/services/core/java/com/android/server/biometrics/BiometricService.java))
- **What the app does.** The main APK declares the permission, and the manifest
  policy fails without it. App lock and secret clips use `BiometricPrompt` on
  Android 11 and later and the system's confirm-credential screen on Android 10.
  A success counts only when a Keystore key that needs the owner works.
- **Re-check.** That both still accept the screen-lock credential on a device
  without biometric hardware.

### Local network permission (Android 17)

- **Rule.** Apps targeting API 37 lose local network traffic, mDNS included,
  until the user allows `ACCESS_LOCAL_NETWORK` (Nearby devices group). Lower
  targets keep an implicit grant and must neither declare nor request it.
  ([Android](https://developer.android.com/privacy-and-security/local-network-permission))
- **What the app does.** The target is still 36, so nothing is declared. The
  manifest policy fails CI once the target reaches 37 without the declaration.
  At target 37 the app asks before pairing, Devices shows a card with **Allow**
  while access is missing, and a prompt Android no longer shows opens the app's
  permissions. LAN sync uses the runtime permission rather than the
  `NsdManager` picker, which grants one device at a time.
- **Re-check.** When Flutter or the build moves `targetSdk` to 37: add the
  `uses-permission`, then test pairing, discovery and sync with the permission
  denied and revoked.

### SMS one-time-code protection (Android 17)

- **Rule.** On Android 17, WebOTP and SMS Retriever format messages reach
  SMS-reading apps only after three hours; apps targeting API 37 also get
  standard OTP messages three hours late. Google names SMS Retriever and SMS
  User Consent as the way to keep receiving codes.
  ([all apps](https://developer.android.com/about/versions/17/behavior-changes-all),
  [target 37](https://developer.android.com/about/versions/17/behavior-changes-17))
- **What the app does.** SMS Codes defaults to SMS User Consent (Quick Settings
  tile or **Wait for a code**, one Allow per message, no SMS permission). The
  companion stays as the automatic fallback and is held at target API 36 by the
  release check.
- **Re-check.** Whether consent delivery stays immediate on Android 17+; the
  companion's target before any bump.

### Other install protections

Samsung Auto Blocker and the Play Protect scan are explained in the
[install guide](android/INSTALL.md). CopyPaste ships no accessibility service,
so Android 17 Advanced Protection's accessibility limits do not apply.

## macOS

### Pasteboard privacy

- **Rule.** macOS 15.4 added `NSPasteboard.accessBehavior` and **Paste from
  Other Apps** (Ask, Allow, Deny) per app. The prompt is off by default through
  macOS 26 and 27.x; Apple has not said when it turns on.
  ([Apple](https://developer.apple.com/documentation/appkit/nspasteboard/accessbehavior-swift.enum))
- **What the app does.** The daemon reads the setting before every content
  read; Ask and Deny skip the read instead of prompting on each copy and report
  `clipboard_capture: needs_permission`. Setup and Settings show the state and
  open Privacy & Security. `changeCount` and type-only probes keep idle polls
  from reading content.
- **Re-check.** Which app name the alert and the pane show (CopyPaste or the
  daemon), the Settings link, whether Ask still alerts on every change, and any
  new API for background readers.

## Windows

### Smart App Control and signed-only modes

- **Rule.** Smart App Control blocks unsigned or unknown executables and DLLs
  unless a Trusted Root Program CA signed them; Baseline Security Mode is being
  phased in with no consumer date.
  ([Microsoft](https://learn.microsoft.com/en-us/windows/apps/develop/smart-app-control/overview))
  SignPath Foundation signs only the project's own binaries
  ([terms](https://signpath.org/terms)).
- **What the app does.** `windows/signing.json` lists every PE file the
  installer and module packages ship. The SignPath configurations and the build
  follow it, module DLLs are signed before packaging, and CI and the release
  fail on an unsigned own binary or an unlisted file. Upstream DLLs (Flutter
  engine, plugins, ONNX Runtime, Visual C++ runtime) are reported; without paid signing they stay
  as their vendors ship them.
- **Re-check.** SignPath's clause that may require signed packages to contain
  only signed files; vendor-signed Flutter, plugin and ONNX Runtime DLLs;
  CodeIntegrity event 3077 on a Smart App Control machine after each release;
  the certificate thumbprint after SignPath renewals.

## Linux

### Wayland clipboard access

- **Rule.** Background clipboard access on Wayland needs a data-control
  protocol: `ext-data-control-v1` (KWin 6.7, Sway 1.11, Hyprland, COSMIC, niri,
  labwc, river, Mir) or the deprecated `wlr-data-control-unstable-v1` (Wayfire
  0.9, older wlroots). Mutter (GNOME) supports neither.
  ([ext](https://wayland.app/protocols/ext-data-control-v1),
  [wlr](https://wayland.app/protocols/wlr-data-control-unstable-v1))
- **What the app does.** It prefers ext, then wlr, uses the CopyPaste companion
  bridge on GNOME, never falls back to XWayland, and reports a specific cause
  with the fix in setup and Settings. Supported paths and codes:
  [Linux clipboard capture](linux/clipboard-capture.md).
- **Re-check.** The wayland.app support tables each release; Mutter gaining
  ext-data-control (the GNOME companion becomes optional); KWin dropping wlr;
  data-control in sandboxes if Flatpak packaging is added.
