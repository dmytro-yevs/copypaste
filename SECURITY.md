# Security

Report vulnerabilities through the repository's private security advisory channel.
Include the affected version and platform, reproduction steps using synthetic data,
and the impact.

CopyPaste encrypts stored history, keeps keys in the platform keystore, and respects
private and confidential clipboard markers when the operating system provides them.
Pairing requires both devices to confirm the same code. Modules are trusted native
extensions and are not sandboxed.

OCR and semantic-search inference run locally. Clipboard history synchronizes
only with paired devices or, when enabled, through Supabase Sync. Supabase Sync
encrypts content before upload. In Copy file storage mode, files of up to 64 MiB
are also uploaded as encrypted objects with opaque names and deleted after
24 hours.

## Threat model

CopyPaste protects your history from:

- other user accounts on the same device: the history database is encrypted
  with a key held in the platform keystore, and the local daemon endpoint is
  reachable only from your account;
- the network: paired devices talk end to end, and pairing needs both devices
  to confirm the same code;
- the operator of the sync server: see the next section;
- anyone holding a copy of your files, or a locked or switched-off device,
  without access to your account's keystore.

It does not protect against code that already runs under your account on an
unlocked desktop (macOS, Windows or Linux). Such code can read the system
clipboard and the screen, use your keystore, and talk to the CopyPaste daemon
the way the command-line tool does. CopyPaste narrows what it gets this way:

- While secrets are locked, the daemon gives secret clips only to the
  CopyPaste app, which verifies you itself. Any other program, the
  command-line tool included, is refused, and its text exports leave secret
  clips out. While secrets are unlocked ("Once per session" or a timed
  unlock), or a clip is revealed, any local program can read it. With
  "Verify every time", other programs never get a secret clip.
- Only the app can pair devices, sign in to sync or change its server,
  unlock secrets, save or download to a path it names, or change the settings that
  decide what is protected. Clearing history, backup, restore, sending clips
  and importing a file from another program wait until you allow them in the
  app.
- The app talks only to the daemon process it started.

How the daemon recognises the app limits these rules. On macOS it checks the
app's code signature, on Windows the app's signer and location, and on Linux
only its location. Code running as you can defeat each of these, so the rules
guard against mistakes and casual misuse, not against malware.

On macOS there is no Apple Developer ID. The installer re-signs the app and
its keychain helper on your Mac with a certificate created there, so
Accessibility and the keychain entry that holds your history key keep working
across updates. The helper gives the history key only to a daemon whose code
is listed in a manifest that each release signs and ships inside the app; the
daemon keeps the signature the release gave it. The app, the daemon and the
command-line tool run with the hardened runtime, which makes macOS ignore
`DYLD_*` injection variables and refuse debuggers. With no Team ID, library
validation is off for the app and the daemon, which load Flutter, plugin and
module libraries. The signing keychain's password is stored in a file your
account can read, so updates can sign without asking you. Any program running
as you can therefore sign code that the daemon accepts as the CopyPaste app
and that likely inherits its Accessibility permission, but not code that
receives the history key. A daemon from an older release still receives the
key when run from that release's app.

Modules run inside the daemon with its rights. AI tools connected through
AI Tools report their own names, which CopyPaste cannot verify.

## What the Supabase project can see

Supabase Sync encrypts each clip together with its content type, file name,
MIME type, file size and SHA-256, privacy and credential flags, and source
application name, bundle id and icon, under a key derived from the sync
passphrase. Whoever operates or can read the Supabase project still sees:

- the account email and user id;
- for each clip version: its item id, version time, origin device id, deleted
  flag, key epoch, and ciphertext size, which is close to the content size;
- the content type of a deleted clip;
- device ids and key epochs in the device-group and space-key tables, and the
  sizes and times of encrypted roster rows, key envelopes and file objects;
- connection metadata such as IP addresses and request times.

Item ids of images, files and organization records are derived from content or
from other ids. Equal images or files copied on two devices therefore share an
id, a server that guesses a file can confirm it, and the server can tell which
clips are pinned, tagged or annotated.

Clips uploaded by CopyPaste 0.1.4 and earlier keep their content type, payload
metadata and source application in plaintext columns until the 24-hour
retention removes them. Update all devices: 0.1.4 and earlier cannot open clips
from updated devices, skip them, and report items they could not decrypt.
