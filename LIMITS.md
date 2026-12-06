# Limits

Every limit you can run into in CopyPaste, its value, and where it shows.
Sizes are binary: 1 KB is 1,024 bytes.

## History

| Limit | Value | Where it shows |
|---|---|---|
| Retention | Keep forever (default), or 1 day to 10 years | Settings → Clipboard → Retention |
| Item limit | No limit (default), or 10 to 1,000,000 clips | Settings → Clipboard → Item limit |
| Storage quota | 10 GB (default), at least 50 MB | Settings → Clipboard → Storage quota |
| Text and image copies | Up to 4 MB each | Lower with `copypaste-cli config set` |
| File copies | 64 MB (default), 1 MB to 20 GB | Settings → Clipboard → Maximum file size |
| Files in one clip | 64 | Error when more are copied |
| Editable clip | 256 KB; larger clips open read-only | Clip editor |
| Identical copies merged | Within 60 seconds (default), up to 1 day | `copypaste-cli config set --dedup-window-secs` |

While history is kept forever, only the storage quota and an item limit you set
remove clips. The Retention row says which ones apply. Pinned clips never count
against the storage quota and are never removed by any limit.

## Organizing

| Limit | Value | Where it shows |
|---|---|---|
| Tags | 500 | Tag editor error |
| Tag name | 64 characters | Tag editor error |
| Tags on a clip | Pinned clips only | Tag editor error |
| Tags shown on a History row | 8 | History |
| Content rules | 200 run; later ones are skipped | Rules list |
| Conditions and actions per rule | 20 and 8 | Rule editor |
| Rule pattern | 2,000 characters | Rule editor |
| Rule preview and apply to existing clips | 1,000 clips | Rule editor |
| Pipelines listed | 500 | Transforms |
| Pipeline name | 80 characters | Transforms |
| Excluded apps | 256 | Settings → Privacy |
| Paste queue | 1,000 entries (200 by default) | Settings → Paste queue |

## Devices and sync

| Limit | Value | Where it shows |
|---|---|---|
| Paired devices | 16 | Pairing error |
| Clock difference accepted | A clip stamped more than 24 hours ahead is skipped | Sync log |
| Cloud relay | Each clip stays 24 hours, at most 500 per account | Supabase Sync |
| Cloud file copies | 512 per device | Supabase Sync |
| Sync passphrase | At least 12 characters | Sign-in |

The cloud is a relay, not an archive: a device that stays offline longer than
24 hours gets missed clips from another device when they next meet.

## Backups and transfer

| Limit | Value | Where it shows |
|---|---|---|
| Encrypted backup | Restores only on the device that made it | Settings → Data |
| Portable backup passphrase | At least 12 characters | Settings → Data |
| Portable backup contents | Clips, images, file offers, pins, tags, notes, rules, pipelines, snippets and settings; not the bytes of copied files | Settings → Data |
| Scheduled backups kept | 1 to 50 copies (3, 7, 14 or 30 in the app) | Settings → Data |
| Pre-upgrade backups | The last 5 | Settings → Data |
| JSON import | 10,000 items per file | Import |
| Snippet import | 50 MB and 10,000 snippets per file | Snippets |
| Snippet library | 20,000 snippets in 200 collections | Snippets |
| Snippet bundle passphrase | At least 8 characters | Snippets |

## Command line

| Limit | Value |
|---|---|
| `copypaste-cli watch` and app windows watching at once | 8 |
| Portable backup passphrase | Piped on standard input; a terminal is refused so it is never shown |
