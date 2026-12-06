# Supabase Sync

Supabase Sync is an optional module for encrypted clipboard synchronization.
Install it from **Settings → Modules**, enter your Supabase project URL and
publishable key, then sign in and set a sync passphrase. Use the same account
and passphrase on every device.

Your passphrase stays on the device. Disabling the module stops synchronization;
removing it clears its account data but keeps local clipboard history.

With **File storage → Keep a copy** in Settings, files you copy (up to 64 MiB)
are also uploaded encrypted, so your other devices can download them while this
device is offline. They are deleted from Supabase after 24 hours, when the clip
is deleted, or when you sign out.

## Password and account

- **Forgot password** emails a code; **Reset password** sets a new password with
  it. Your other devices then need the new password to sign in again.
- **Delete cloud data** removes this account's synced clips, files and device
  keys from Supabase. Devices that stay signed in keep syncing new clips.
- **Delete account** removes the cloud data and the account, then signs this
  device out. Local history stays on every device.

Both deletions ask for the account password and cannot be undone.

Your project needs the migrations in `supabase/migrations`, and its
**Authentication → Email Templates → Reset Password** template must include the
code, for example `Your code: {{ .Token }}`. The local development stack uses
`supabase/templates/recovery.html`.

## What your Supabase project can see

Each clip is encrypted together with its content type, file name, MIME type,
file size and checksum, privacy and credential flags, and source application
name, bundle id and icon. Your project can still see:

- your account email and user id;
- for each clip version: its id, version time, the device that wrote it, whether
  it is deleted, the key epoch, and the encrypted size;
- the content type of a deleted clip;
- device ids and key epochs used to share the sync key between your devices,
  and the sizes and times of encrypted file objects;
- network details such as IP addresses and request times.

Ids of images, files, tags, pins and notes are derived from their content or
from other ids. Your project can tell when two devices copied the same image or
file, and which clips are pinned, tagged or annotated.

Update all devices. Clips uploaded by CopyPaste 0.1.4 and earlier keep their
metadata unencrypted until Supabase deletes them after 24 hours. Devices on
0.1.4 and earlier cannot open clips from updated devices; they skip them and
report items they could not decrypt.
