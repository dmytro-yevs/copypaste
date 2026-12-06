# Importing history

CopyPaste can import the clipboard history another clipboard manager keeps on
the same computer, and a text history file written by CopyPaste's own export.

- **App:** Settings → Data → Import history. On macOS, Windows and Linux the
  dialog lists the clipboard managers found on this computer and offers
  **Choose file…** for a history store or export file anywhere. It shows how
  many clips the history holds and when they were copied before anything is
  imported, then imports with progress and a Cancel button. On Android, Import
  opens the system file picker for a CopyPaste text export.
- **CLI:** `copypaste-cli import --from <source> [--path <file>]`, where `<source>`
  is `maccy`, `alfred`, `ditto`, `copyq` or `ecopaste`. `--path` names the store
  when it is not in its usual place; the import starts once you approve it in
  the app. `copypaste-cli import [file]` still reads a CopyPaste export. Add
  `--json` for the result as JSON.

## Supported clipboard managers

| Source | Platforms | Usual store |
|---|---|---|
| Maccy | macOS | `~/Library/Containers/org.p0deje.Maccy/Data/Library/Application Support/Maccy/Storage.sqlite` |
| Alfred | macOS | `~/Library/Application Support/Alfred/Databases/clipboard.alfdb` (also `Alfred 3`) |
| Ditto | Windows | `%APPDATA%\Ditto\Ditto.db`, or the Microsoft Store and Chocolatey folders under `%LOCALAPPDATA%` |
| CopyQ | macOS, Windows, Linux | the `copyq_tab_*.dat` files in CopyQ's data folder, or in its configuration folder for older versions |
| EcoPaste 1.x | macOS, Windows | `com.ayangweb.eco-paste/prod/db/clipboard.db` in the local application data folder |

**Choose file…** recognises each format from the file itself, so a store kept
elsewhere, copied from another computer or from a portable install can be
imported too. For CopyQ choose one tab file; the CLI also accepts its folder.

## What is carried over

| | Text | Rich text and HTML | Images | Files | Copy time | Pins | Source app |
|---|---|---|---|---|---|---|---|
| Maccy | yes | yes | PNG, TIFF, JPEG | yes | last copy | pinned items | bundle ID |
| Alfred | yes | no | yes | no | yes | none kept | app name |
| Ditto | yes | RTF | PNG, bitmaps | yes | yes | sticky clips | none kept |
| CopyQ | yes | HTML | yes | yes | see below | pinned items | none kept |
| EcoPaste | yes | RTF, HTML | yes | yes | yes | pinned and favourite | bundle ID or program |

Each clip becomes what a copy of it would have become: files first, then plain
text, then an image, then rich text, then HTML. A file clip links to the
original file, so a file that no longer exists is skipped. CopyQ does not
record when a clip was copied; its clips are dated from the tab file's last
change, one second apart, newest first. EcoPaste marks some clips sensitive;
they arrive as secrets.

Not carried over: Alfred file lists, CopyQ tabs that CopyQ encrypts or
synchronises with a folder, EcoPaste 0.x histories, notes, tags and groups.

## How clips are stored

- The other manager's files are only read. A database is copied, with its
  write-ahead log, to a private temporary folder that is removed afterwards,
  so a store the other app has open is never locked or changed.
- Rows are read one at a time. A text or image larger than the size limits in
  Settings is skipped without being loaded.
- Each clip goes through the same path as a copy: a clip already in History is
  a duplicate and is not stored twice, so importing the same history again adds
  nothing. Credential detection marks passwords and tokens as secrets and never
  leaves them out. Content rules run as they do on a copy, so a rule can skip,
  mark, tag, expire or transform an imported clip.
- A damaged or unsupported row is counted and skipped; the rest still imports.
  The result counts what was imported and what was skipped.
- Cancel stops the import after the current batch. Clips imported before that
  stay in History.

## CopyPaste text export

An export from Settings → Data → Export text history, or from `copypaste
export`, imports through the same `Import` request the CLI uses, read in
batches of at most 500 clips. It keeps each clip's copy time, pin and secret
mark. Content rules do not run on it: its clips were already stored by
CopyPaste once.
