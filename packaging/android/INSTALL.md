# Install CopyPaste on Android

CopyPaste is distributed as APK files on
[GitHub Releases](https://github.com/dmytro-yevs/copypaste/releases/latest), not on
Google Play. Android's protections for apps from outside a store apply to it. This
page lists each one and what to do.

## Which file

| File | For |
| --- | --- |
| `CopyPaste-v<version>-android.apk` | Any device (universal) |
| `CopyPaste-v<version>-android-arm64.apk` | Most phones from 2017 on, smaller download |
| `CopyPaste-v<version>-android-armv7.apk` | Older 32-bit phones |
| `CopyPaste-v<version>-android-sms.apk` | Optional CopyPaste SMS companion (see [SMS codes](#sms-codes)) |

Every release is signed with the same key. The package names are
`com.copypaste.app` and `com.copypaste.app.sms`, and they never change. Check a
download with `apksigner verify --print-certs <file>.apk`: the SHA-256 certificate
digest must be
`2003b2ed9c78e9393131dcfb639499fa8f159400cea1c75e04cd45ca15ec2377`.
Android refuses an update signed with another key, so a file that fails this
check cannot replace your installed copy.

## Android developer verification

Google requires apps on certified Android devices (Android 8 and later) to come
from developers registered with Google. Enforcement started on 30 September 2026
for installs from participating stores in Brazil, Indonesia, Singapore and
Thailand, and expands to all install sources worldwide during 2027.

CopyPaste is not registered. Where enforcement reaches your device, Android
refuses to install or update it until you choose one of these:

### Option 1: allow apps from unverified developers (one time)

1. Turn on Developer options: **Settings → About phone**, tap **Build number**
   seven times.
2. Open **Settings → System → Developer options** and turn on
   **Allow apps from unverified developers**.
3. Follow the steps on screen. Android asks you to confirm nobody is coaching
   you, restart, and come back after a **one-time 24-hour wait**.
4. After the wait, confirm with your fingerprint, face or PIN, and choose to keep
   the setting on **indefinitely**. With **7 days**, updates fail again once it
   expires.
5. Install the APK, or in CopyPaste open **Settings → About → Check again** and
   update. Android still warns that the developer is unverified; tap
   **Install anyway**.

You can turn Developer options off again afterwards; the setting stays on.

### Option 2: install from a computer with ADB

ADB installs are not checked and have no waiting period.

1. On the phone, turn on Developer options (step 1 above) and then
   **USB debugging** in **Developer options**.
2. On the computer, install
   [Android platform tools](https://developer.android.com/tools/releases/platform-tools)
   and connect the phone by USB. Accept the debugging prompt on the phone.
3. Download the APK from the release page and run:

   ```sh
   adb install -r CopyPaste-v<version>-android.apk
   ```

   `-r` replaces the installed app and keeps your history and settings.

### What the app does

The in-app updater detects when Android refuses an update for verification and
says so instead of reporting a cancelled install. **Settings → About** then shows
both options: a link to this page and the ADB command for the release, ready to
copy. When Android could not reach its verification service, the updater asks you
to try again online.

## Other protections you may meet

- **Play Protect scan.** Android may offer to scan an app it has not seen
  before. Let it scan, then continue.
- **Samsung Auto Blocker.** On by default on recent Galaxy devices; it blocks
  installs from outside Google Play and Galaxy Store, in-app updates included.
  Turn it off in **Settings → Security and privacy → Auto Blocker**, install,
  then turn it back on. When it blocks an in-app update, **Settings → About**
  says so and opens the Auto Blocker screen.
- **Restricted settings.** Android 13 and later lock some settings for apps
  installed from a downloaded file. If a CopyPaste switch in system settings is
  greyed out, open **Settings → Apps → CopyPaste**, tap **⋮** and choose
  **Allow restricted settings**, then try again.
- **Nearby devices (local network).** On Android 17 and later, Android can block
  local network access until you allow it. CopyPaste asks before pairing and LAN
  sync. If you denied it, allow **Nearby devices** in
  **Settings → Apps → CopyPaste → Permissions**.

## SMS codes

The SMS Codes module copies one-time codes from new SMS messages. By default it
needs no SMS permission: tap **SMS code** in Quick Settings (or **Wait for a
code** in the module setup) before the code arrives, and Android asks once per
message whether CopyPaste may read it. This uses Google Play services.

For automatic copying without a tap, install the separate **CopyPaste SMS** app
from the same release. It alone holds SMS access, so CopyPaste itself never asks
for it. Play Protect blocks apps that read SMS when they are installed from a
browser, messenger or file manager in some countries; install the companion with
ADB there (`adb install -r CopyPaste-v<version>-android-sms.apk`). On Android 17,
messages formatted for a specific app or website (WebOTP and SMS Retriever
formats) reach SMS-reading apps only after three hours; Google names the
tap-based method (SMS User Consent) as the way to keep receiving codes.
