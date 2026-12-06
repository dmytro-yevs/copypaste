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

Item ids of images, files and organization records are derived from content or
from other ids. Equal images or files copied on two devices therefore share an
id, a server that guesses a file can confirm it, and the server can tell which
clips are pinned, tagged or annotated.

Clips uploaded by CopyPaste 0.1.4 and earlier keep their content type, payload
metadata and source application in plaintext columns until the 24-hour
retention removes them. Update all devices: 0.1.4 and earlier cannot open clips
from updated devices, skip them, and report items they could not decrypt.
