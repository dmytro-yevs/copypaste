# Supabase Sync

Supabase Sync keeps your clipboard history in step across your devices
through a Supabase project you own. Clips are encrypted on your devices with a
key from your sync passphrase before they leave them; the project only relays
and briefly stores the encrypted data.

## Platforms

- macOS 11 or later on Apple silicon
- Windows 10 version 1809 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 7 or later

## Set up your Supabase project (once)

1. Create a free project at [supabase.com](https://supabase.com).
2. Apply the CopyPaste schema in `supabase/migrations` of this repository,
   ideally from the tag of your CopyPaste release. With the Supabase CLI:

   ```sh
   supabase link --project-ref <your-project-ref>
   supabase db push
   ```

   Without the CLI, run each file of `supabase/migrations` in file-name order
   in the project's SQL editor.
3. Check that cleanup is scheduled: `select jobname, schedule, active from
   cron.job;` lists `copypaste-retention`. If the migration warned that
   pg_cron is missing, enable the pg_cron extension and run that migration
   again.
4. Keep email sign-ups enabled. Email confirmation is recommended; with it
   on, confirm the address before you sign in.

## Set up CopyPaste

1. Open **Settings → Modules**, install **Supabase Sync** and turn it on.
2. In its settings, enter the **Supabase project URL**
   (`https://<your-project-ref>.supabase.co`) and the **Supabase publishable
   key** (the legacy anon key also works), then press **Save**.
3. On the first device, run **Create account** with your email, an account
   password and a sync passphrase of at least 12 characters.
4. On each other device, run **Sign in** with the same email, password and
   passphrase. A device already in your space (**Settings → Devices**) can
   leave the passphrase empty and get the key from your other devices.

## Use

Sync runs in the background. **Sync now** uploads and downloads at once, and
**Account status** shows the account and the state of sync.

- **Change sync passphrase** sets a new passphrase for adding devices. Use it
  after you remove a device.
- **Sign out other devices** ends the account session everywhere else; those
  devices need the account password again.
- **Sign out** forgets the account session and the sync key on this device.

With **File storage → Keep a copy** in Settings, files you copy (up to
64 MiB) are also uploaded encrypted, so your other devices can download them
while this device is offline.

## Privacy

Your passphrase never leaves the device. The project keeps each account's
newest 500 clips for at most 24 hours; uploaded files are deleted after
24 hours, when the clip is deleted, or when you sign out. Turning the module
off stops sync; removing it clears its account data on this device and keeps
your local history.

### What your Supabase project can see

Each clip is encrypted together with its content type, file name, MIME type,
file size and checksum, privacy and credential flags, and source application
name, bundle id and icon. Your project can still see:

- your account email and user id;
- for each clip version: its id, version time, the device that wrote it,
  whether it is deleted, the key epoch, and the encrypted size;
- the content type of a deleted clip;
- device ids and key epochs used to share the sync key between your devices,
  and the sizes and times of encrypted file objects;
- network details such as IP addresses and request times.

Ids of images, files, tags, pins and notes are derived from their content or
from other ids. Your project can tell when two devices copied the same image
or file, and which clips are pinned, tagged or annotated.

## Troubleshooting

- **"Set both the Supabase project URL and publishable key."** Fill in both
  fields in the module settings and press **Save**.
- **"The Supabase project URL must use HTTPS."** Use the `https://` URL from
  the project settings.
- **"Confirm your email, then sign in."** Open the confirmation email from
  Supabase, then run **Sign in**.
- **"Use a sync passphrase of at least 12 characters."** Choose a longer
  passphrase.
- **"The sync backend could not be reached."** Check the connection. Supabase
  pauses free projects after a period without activity; resume the project
  in its dashboard.
- **Sync fails right after setup**: the schema is probably missing or out of
  date. Apply `supabase/migrations` again; `supabase db push` applies only
  the new files.
- **Older devices**: update every device. Clips uploaded by CopyPaste 0.1.4
  and earlier keep their metadata unencrypted until Supabase deletes them
  after 24 hours. Devices on 0.1.4 and earlier cannot open clips from updated
  devices; they skip them and report items they could not decrypt.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/supabase/Cargo.toml --locked`. The schema,
its SQL tests and a local stack live in `supabase/` (`supabase start`,
`./supabase/dev/verify-schema.sh`).
