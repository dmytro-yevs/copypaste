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
- connection metadata such as IP addresses and request times.

Item ids of images, files and organization records are derived from content or
from other ids. Equal images or files copied on two devices therefore share an
id, a server that guesses a file can confirm it, and the server can tell which
clips are pinned, tagged or annotated.

Clips uploaded by CopyPaste 0.1.4 and earlier keep their content type, payload
metadata and source application in plaintext columns until the 24-hour
retention removes them. Update all devices: 0.1.4 and earlier cannot open clips
from updated devices, skip them, and report items they could not decrypt.

## What a relay can see

A self-hosted relay forwards the same end-to-end encrypted session that paired
devices use on the local network. It never receives clipboard content, item
metadata, device names or pairing keys, and it stores nothing. It does see
device IP addresses, when devices are online, how many pairings each device
has, how many bytes each session moves, and its access token. The app sends
that token in the first WebSocket message rather than the URL, so proxies do
not log it, and accepts plain `ws://` only for local addresses. See
[packaging/relay](packaging/relay/README.md).
