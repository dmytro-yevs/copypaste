# Security

Report vulnerabilities through the repository's private security advisory channel.
Include the affected version and platform, reproduction steps using synthetic data,
and the impact.

CopyPaste encrypts stored history, keeps keys in the platform keystore, and respects
private and confidential clipboard markers when the operating system provides them.
Pairing requires both devices to confirm the same code; its digits bind nonces
both devices committed to before either revealed its own. Pairing with versions
before 0.1.8 uses digits from the handshake alone, and so does short-code pairing
when someone who knows the code and sits on the network path makes each device
look like an older one to the other. A device answers a nearby
pairing request only while it shows Add device. Modules are trusted native
extensions and are not sandboxed.

A device learned from another device's roster is accepted only with an admission
signed by a device that confirmed it by pairing. Every device marks a device
added elsewhere as new, names who added it, and lists it in notifications until
it is opened. Removing a device also removes the devices only it confirmed; the
removal dialog lists them. Signing in to the cloud account with the sync
passphrase also admits a device, so whoever holds both can add one; it is shown
as joined with the account.

On the local network a device advertises its name, app and protocol version,
platform, device class, operating system name, the ids of its pairings and a
hash of its device-group key. The ids and the hash are stable, so they link the
device across networks. A relay must use `wss://` unless it runs on the same
computer.

OCR and semantic-search inference run locally. Clipboard history synchronizes
only with paired devices or, when enabled, through Supabase Sync. Supabase Sync
encrypts content before upload. In Copy file storage mode, files of up to 64 MiB
are also uploaded as encrypted objects with opaque names; any signed-in device
of the account deletes them about 25 hours after upload.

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
  unlock secrets, save or download to a path it names, schedule backups,
  or change the settings that decide what is protected. Clearing history,
  backup, restore, portable backups, sending clips, importing a file and
  importing another clipboard manager's history wait until you allow them in
  the app. A portable backup another program asks for leaves locked secret
  clips out, and restoring one does not change protected settings.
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
- for each clip version: an opaque row id, version time, origin device id,
  deleted flag, key epoch, and ciphertext size rounded up to a size bucket
  (256-byte steps up to 4 KiB, then at most 12 % above the content size);
- the content type of a deleted clip;
- device ids and key epochs in the device-group and space-key tables, and the
  sizes and times of encrypted roster rows (two per device: the second, named
  with an `__endorsed` suffix, also carries admission signatures), key
  envelopes and file objects;
- signed key announcements: which device holds which key epoch, which devices
  that epoch was sealed to, and when;
- which Argon2id parameter set stretches the sync passphrase, and a check value
  derived from the key;
- connection metadata such as IP addresses and request times.

The sync passphrase is what stands between the project and the content: the
check value, rows of the first key epoch and passphrase envelopes each let a
guess be tested offline. A new account or a new passphrase is stretched with
Argon2id at 64 MiB and three passes; accounts from earlier versions keep 19 MiB
and two passes until their passphrase changes. A new passphrase must not be the
account password, which the account service receives, or a common or simple
password. A device whose key is older than the newest epoch in the account
uploads nothing until it has the current key.

Any session of the account can write a row that names a later epoch. Each
device therefore signs, with its device-group key, the epoch it holds, the
device that created it, the devices it was sealed to and the account. Once
every other member of its group has signed that its key is sealed to a device,
that device waits only for an epoch a current member signed; a made-up one, or
one signed by a removed device, no longer stops its uploads and is reported in
the account status. A device alone in its group, one signed in with a
passphrase the space has replaced, which no member sealed a key to, or one in a
group with a device on 0.1.7 or earlier, cannot tell them apart and still
waits. A session can also delete rows, which can keep a device that missed a
key change uploading under the older key until it learns of the change; ending
other sessions and changing the account password after a removal narrow that
window.

Item ids of images, files and organization records are derived from content or
from other ids. They reach the project only encrypted under the current key
epoch as row ids: one item keeps its row id within an epoch, so the project can
tell that two devices wrote the same item, but it cannot link equal images or
files across accounts or epochs, confirm a guessed file, or tell which clips are
pinned, tagged or annotated.

Rows are kept for 24 hours and file objects for about 25 hours. Row retention
is a scheduled database job (pg_cron); the schema audit fails while it is not
scheduled.

Clips uploaded by CopyPaste 0.1.4 and earlier keep their content type, payload
metadata and source application in plaintext columns until the 24-hour
retention removes them; clips uploaded by 0.1.7 and earlier keep their item ids
and exact sizes. Update all devices: 0.1.7 and earlier cannot open clips from
updated devices, skip them, and report items they could not decrypt.

## What a relay can see

A self-hosted relay forwards the same end-to-end encrypted session that paired
devices use on the local network. It never receives clipboard content, item
metadata, device names or pairing keys, and it stores nothing. It does see
device IP addresses, when devices are online, how many pairings each device
has, how many bytes each session moves, and its access token. The app sends
that token in the first WebSocket message rather than the URL, so proxies do
not log it, and accepts plain `ws://` only for local addresses. See
[packaging/relay](packaging/relay/README.md).
