# Supabase Sync

Supabase Sync is an optional module for encrypted clipboard synchronization.
Install it from **Settings → Modules**, enter your Supabase project URL and
publishable key, then sign in and set a sync passphrase. Use the same account
and passphrase on every device.

Your passphrase stays on the device. Choose a long one, such as four or more
random words, that differs from the account password; a weak or common
passphrase is refused. A wrong passphrase is reported at sign-in. When you
remove a device, set a new passphrase and sign other devices out: the removed
device knows the old passphrase. Disabling the module stops synchronization;
removing it clears its account data but keeps local clipboard history.

Apply every migration in `supabase/migrations` to your project. Without the
sync key descriptor table, accounts keep the older, cheaper key stretching and
a wrong passphrase is not detected.

With **File storage → Keep a copy** in Settings, files you copy (up to 64 MiB)
are also uploaded encrypted, so your other devices can download them while this
device is offline. They are deleted from Supabase when the clip is deleted, when
you sign out, or about 25 hours after upload by any of your signed-in devices.

Clips stay in Supabase for 24 hours. The project's migrations schedule that
clean-up with the pg_cron extension; enable it before applying them. The schema
audit (`supabase/tests/01_schema_audit.sql`) fails while it is not scheduled.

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
- for each clip version: an encrypted id, version time, the device that wrote
  it, whether it is deleted, the key epoch, and the encrypted size rounded up to
  a size bucket;
- the content type of a deleted clip;
- device ids and key epochs used to share the sync key between your devices,
  and the sizes and times of encrypted file objects;
- which key-stretching settings your passphrase uses, and a check value that
  lets someone test a guess at the passphrase, at a cost of 64 MiB of memory
  per guess for accounts set up with this version;
- network details such as IP addresses and request times.

Ids of images, files, tags, pins and notes are derived from their content or
from other ids, so they are sent encrypted under the current sync key. Your
project cannot link equal images or files across accounts or confirm a guessed
file, and cannot tell which clips are pinned, tagged or annotated.

Update all devices. Clips uploaded by CopyPaste 0.1.4 and earlier keep their
metadata unencrypted, and by 0.1.7 and earlier their ids and exact sizes, until
Supabase deletes them after 24 hours. Devices on 0.1.7 and earlier cannot open
clips from updated devices; they skip them and report items they could not
decrypt.
