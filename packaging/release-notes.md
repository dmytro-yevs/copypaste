### Before you update

- Update every device together. Cloud rows now use encrypted ids, padded sizes and companion rows for a clip's other formats, and paired devices use a new peer store format and sync protocol 12. Devices on 0.1.7 and earlier skip clips from updated devices and report items they could not decrypt; 0.1.6 and earlier cannot sync with updated devices over the network.
- Relays: a plain `ws://` relay address works only for local network addresses. Use the `wss://` address for a relay on the internet.
- The command-line client is now `copypaste-cli` on every desktop. Pairing, background downloads and saving files work only in the app. Import, backup, restore, delete all and sending clips from the command line wait for your approval in the app, which has to be running.
- `copypaste-cli doctor --json` reports 7 capabilities; `desktop_integration` and `updates` are gone.
- Supabase Sync users: apply the new migrations in `supabase/migrations` to your project before updating, for the passphrase check, password reset, account deletion and signed key changes.

### Clipboard and History

- Copies keep all their formats: HTML, RTF, images as offered and file lists are stored together, pasted together and synced to your devices. History names each clip's formats and shows formatted text with its styles.
- A copy too large to keep inline is saved as an encrypted file clip up to the file limit. Copies over the limit are counted in Settings → Diagnostics and reported when they happen.
- History keeps every clip by default. An optional item limit is in Settings → Clipboard; `LIMITS.md` lists every limit and where it applies.
- Import your history from Maccy, Alfred, Ditto, CopyQ or EcoPaste, or from a CopyPaste export, in Settings → Data, or with `copypaste-cli import --from`.
- Portable backups: an encrypted history file any of your devices can restore, on request or on a schedule, in Settings → Data.
- App lock: ask for device authentication when CopyPaste opens or after it has been idle.
- History: Select all, Undo after a delete, Clear history from the toolbar and Settings, list keyboard keys shown in the clip menu, and a hint on how to start in an empty History.
- Content rules match rich text, show where a test sample matched, and can hide a clip from integrations.

### Quick Paste and the keyboard

- Choose where Quick Paste opens: at the text caret, the pointer or the screen center. It reads the selected clip to screen readers and explains when a paste can only copy.
- A keyboard shortcuts reference opens with F1 or ⌘/ and Ctrl+/ on every desktop, and the macOS menu bar has the app's commands.
- The Android keyboard inserts GIF and WebP images as copied, so animations keep playing.

### Accessibility and interface

- CopyPaste follows the system's reduced motion and increased contrast settings, shows tooltips on keyboard focus and announces loading, empty and error states.
- Selected rows use one neutral grey highlight. Settings sections are grouped under headings, recent failures stay readable in Settings → Diagnostics, and Escape no longer leaves the current screen when there is nothing to close.
- About links to what's new, the documentation and a problem report form. Counts and lists read naturally in every language.

### Devices and sync

- Much lower battery use on Android. Devices on two networks no longer wake each other into endless sync sessions, idle devices check in every few minutes instead of every ten seconds, and with the screen off the phone sleeps between checks. New copies still arrive at once; a copy missed while a device was offline can take up to five minutes. Update every device: an older one keeps waking the others.
- A device added on another device shows who added it. Removing a device lists the devices that would leave with it, lets you keep any of them, and by default sets a new sync passphrase and signs other devices out of the cloud account.
- Away from home: run your own relay with one command (`packaging/relay`), share it with paired devices, or open `copypaste://relay` links. The relay image and Linux archives are published with each release.
- Nearby pairing answers only while you are pairing, and devices no longer advertise their OS version or model on the local network.
- Sync problems are described by what happened and what to do next, in every language, also in the activity log.

### Security

- The command line and other local programs cannot read locked secrets or change protected settings, and actions that touch files or your whole history ask you in the app first.
- macOS: the app, daemon and command-line client use the hardened runtime, the history key is released only to CopyPaste's own signed daemon, and in-app updates are re-signed before they are verified on self-signed installs.
- Revealed secret clips are hidden from screen capture, and notification image previews are kept in private files.
- Modules load only the code that passed verification, and marketplace catalogs cannot be replayed or used after they expire.
- Supabase Sync: the sync passphrase is checked for strength and at sign-in, key stretching is stronger for new accounts, cloud files expire after about 25 hours, and you can reset your password or delete your cloud data or account. Once all your devices are updated, a key change none of them signed no longer stops uploads and is reported.

### Platforms

- Android: CopyPaste Access, an optional companion app, captures copies through an accessibility service with their source app, next to ADB/Shizuku and polling. SMS codes can arrive with one tap and no SMS permission. The app asks for Nearby devices before LAN pairing, explains developer verification blocks in the updater, and keeps capture running when log access changes. See `packaging/android/INSTALL.md`.
- macOS: CopyPaste respects the paste access setting and explains when it blocks capture.
- Linux: setup and Settings name the cause when clipboard capture cannot run. The Wayland builds are published as previews.
- Windows: every shipped binary is signed, and `copypaste-cli` is on your PATH.
- Snippets and AI Tools are qualified and published with each release; modules show translated setup instructions, and AI Tools launches the bundled `copypaste-cli`.
