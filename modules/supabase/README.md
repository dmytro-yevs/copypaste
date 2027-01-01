# Supabase Sync

Supabase Sync keeps your clipboard history in step across your devices
through a Supabase project you own. Clips are encrypted on your devices with a
key from your sync passphrase before they leave them; the project only relays
and briefly stores the encrypted data.

## Platforms

- macOS 11 or later on Apple silicon
- Windows 10 version 1809 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 10 or later

## Set up your Supabase project (once)

1. Create a free project at [supabase.com](https://supabase.com).
2. Apply the CopyPaste schema in `supabase/migrations` of this repository,
   ideally from the tag of your CopyPaste release. With the Supabase CLI:

   ```sh
   supabase link --project-ref <your-project-ref>
   supabase db push
   ```

   Without the CLI, run each file of `supabase/migrations` in file-name order
   in the project's SQL editor. Without the sync key descriptor table,
   accounts keep the older, cheaper key stretching and a wrong passphrase is
   not detected. Without the key announcement table, a made-up key change
   written with the account password still stops uploads.
3. Check that cleanup is scheduled: `select jobname, schedule, active from
   cron.job;` lists `copypaste-retention`. If the migration warned that
   pg_cron is missing, enable the pg_cron extension and run that migration
   again. The schema audit (`supabase/tests/01_schema_audit.sql`) fails while
   it is not scheduled.
4. Keep email sign-ups enabled. Email confirmation is recommended; with it
   on, confirm the address before you sign in.
5. In **Authentication → Email Templates → Reset Password**, include the
   code, for example `Your code: {{ .Token }}`. The local development stack
   uses `supabase/templates/recovery.html`.

## Set up CopyPaste

1. Open **Settings → Modules**, install **Supabase Sync** and turn it on.
2. In its settings, enter the **Supabase project URL**
   (`https://<your-project-ref>.supabase.co`) and the **Supabase publishable
   key** (the legacy anon key also works), then press **Save**.
3. On the first device, run **Create account** with your email, an account
   password and a sync passphrase of at least 12 characters. Choose one such
   as four or more random words, that differs from the account password; a
   weak or common passphrase is refused.
4. On each other device, run **Sign in** with the same email, password and
   passphrase. A wrong passphrase is reported at sign-in. A device already in
   your space (**Settings → Devices**) can leave the passphrase empty and get
   the key from your other devices.

## Use

Sync runs in the background. **Sync now** uploads and downloads at once, and
**Account status** shows the account and the state of sync.

- **Change sync passphrase** sets a new passphrase for adding devices. Use it
  after you remove a device: the removed device knows the old passphrase.
- **Sign out other devices** ends the account session everywhere else; those
  devices need the account password again.
- **Sign out** forgets the account session and the sync key on this device.

With **File storage → Keep a copy** in Settings, files you copy (up to
64 MiB) are also uploaded encrypted, so your other devices can download them
while this device is offline.

## Password and account

- **Forgot password** emails a code; **Reset password** sets a new password
  with it. Your other devices then need the new password to sign in again.
- **Delete cloud data** removes this account's synced clips, files and device
  keys from Supabase. Devices that stay signed in keep syncing new clips.
- **Delete account** removes the cloud data and the account, then signs this
  device out. Local history stays on every device.

Both deletions ask for the account password and cannot be undone.

## Privacy

Your passphrase never leaves the device. The project keeps each account's
newest 500 clips for at most 24 hours. Uploaded files are deleted when the
clip is deleted, when you sign out, or about 25 hours after upload by any of
your signed-in devices. Turning the module off stops sync; removing it clears
its account data on this device and keeps your local history.

### What your Supabase project can see

Each clip is encrypted together with its content type, file name, MIME type,
file size and checksum, privacy and credential flags, and source application
name, bundle id and icon. Your project can still see:

- your account email and user id;
- for each clip version: an encrypted id, version time, the device that wrote
  it, whether it is deleted, the key epoch, and the encrypted size rounded up
  to a size bucket;
- the content type of a deleted clip;
- device ids and key epochs used to share the sync key between your devices,
  and the sizes and times of encrypted file objects;
- signed statements of which device holds which key epoch, which devices it
  was shared with, and when;
- which key-stretching settings your passphrase uses, and a check value that
  lets someone test a guess at the passphrase, at a cost of 64 MiB of memory
  per guess for accounts set up with this version;
- network details such as IP addresses and request times.

Ids of images, files, tags, pins and notes are derived from their content or
from other ids, so they are sent encrypted under the current sync key. Your
project cannot link equal images or files across accounts or confirm a guessed
file, and cannot tell which clips are pinned, tagged or annotated.

## Troubleshooting

- **"Set both the Supabase project URL and publishable key."** Fill in both
  fields in the module settings and press **Save**.
- **"The Supabase project URL must use HTTPS."** Use the `https://` URL from
  the project settings.
- **"Confirm your email, then sign in."** Open the confirmation email from
  Supabase, then run **Sign in**.
- **"Use a sync passphrase of at least 12 characters."** Choose a longer
  passphrase.
- **"This sync passphrase is easy to guess."** Use four or more random words.
- **"The sync backend could not be reached."** Check the connection. Supabase
  pauses free projects after a period without activity; resume the project
  in its dashboard.
- **"Ignored a sync key change none of your devices signed."** Something
  with access to the account wrote it; sync goes on. Change the account
  password and run **Sign out other devices**. Until every device in your
  space runs this version, and on a device alone in its space, such a change
  still stops uploads.
- **Sync fails right after setup**: the schema is probably missing or out of
  date. Apply `supabase/migrations` again; `supabase db push` applies only
  the new files.
- **Older devices**: update every device. Clips uploaded by CopyPaste 0.1.4
  and earlier keep their metadata unencrypted, and by 0.1.7 and earlier their
  ids and exact sizes, until Supabase deletes them after 24 hours. Devices on
  0.1.7 and earlier cannot open clips from updated devices; they skip them and
  report items they could not decrypt.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/supabase/Cargo.toml --locked`. The schema,
its SQL tests and a local stack live in `supabase/` (`supabase start`,
`./supabase/dev/verify-schema.sh`).
