# Snippets

Snippets keeps reusable text and templates: signatures, replies, addresses,
code. Type an abbreviation in Quick Paste and paste the snippet; templates
fill in dates, the clipboard or your own fields as they paste.

## Platforms

- macOS 11 or later on Apple silicon
- Windows 10 version 1809 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 10 or later

The tray entry is desktop only.

## Set up

1. Open **Settings → Modules**, install **Snippets** and confirm its
   permissions.
2. Open **Settings → Snippets** and create your first snippet.

The first time it runs on a device, the module moves the snippet library the
app kept before snippets became a module. A snippet already in the module is
never overwritten, so running it on several devices is safe.

## Where it appears

- **Settings → Snippets**: search, filter by All, Pinned, a collection,
  Unfiled or Recently Deleted; create, edit, pin, reorder, move, delete and
  restore snippets; manage collections; import and export; and the two
  preferences below.
- **Quick Paste** (also the Android keyboard panel tab and the widget
  filter): a Snippets tab, and up to five snippet results above history while
  you type. A single exact abbreviation match is preselected. Templates with
  fields open a fill-in form first.
- **History**: **Save as snippet** opens the editor with the clip's text.
- **Tray and menu bar** (desktop): **New snippet**.
- **AI Tools**: the module answers the snippet search, read, render and save
  requests of AI Tools. Concealed snippets are never served, and templates
  that read the clipboard are refused.

## Templates

Turn on **Template** in the editor to use placeholders:

- `{{date}}`, `{{time}}` and `{{datetime}}`, with `format`, `style`, `locale`,
  `tz` and `offset` options;
- `{{field name="…"}}` for a value you fill in when pasting, with `label`,
  `default`, `required`, `type` and `options`;
- `{{clipboard}}` for the text you last copied (`required=true` refuses to
  paste while it is empty);
- `{{snippet abbr=…}}` to insert another snippet;
- `{{cursor}}`, `{{uuid}}` and `{{random min=… max=…}}`;
- modifiers such as `| upper` or `| trim` after any placeholder.

Renaming an abbreviation can update the templates that insert it.
`{{clipboard index=N}}` is no longer supported: it never inserted anything in
the module. Such placeholders insert nothing and are removed when you next
save the snippet.

## Preferences

- **Record pasted snippets in History** (synced, off by default).
- **Verify before using concealed snippets** (synced, off by default): asks
  for your password or biometrics before a concealed snippet opens or pastes.

## Privacy

- Your library lives in synced module records, end-to-end encrypted like the
  rest of your history. It follows you to every paired device, including
  devices where the module is not installed; there it waits until you install
  it.
- Concealed snippets are written to the clipboard as secrets, are never
  recorded in History, and their text is not indexed for search.
- The module reads the current clipboard text only while expanding a
  template that contains `{{clipboard}}`. It cannot read your history.
- Usage counts that order results stay on each device.

## Limits

- 20,000 snippets (a warning above 10,000) and 200 collections.
- Title 200 characters, abbreviation 32 characters without spaces, text
  64 KB, collection name 64 characters.
- Deleted snippets stay in Recently Deleted for 30 days, then they are erased
  on every device.
- Import reads CopyPaste bundles (optionally encrypted with a passphrase of at
  least 8 characters), JSON lists of `{name, text, keyword}` and CSV files with
  a body column: at most 50 MB and 10,000 snippets. Export writes
  `.copypaste-snippets` bundles.
- When two devices edit the same snippet offline, the replaced version is
  kept as a conflict copy.
- Snippets store plain text. Formatting that the app kept before snippets
  became a module is not used; the text of those snippets is unchanged.

## Troubleshooting

- **No Snippets tab in Quick Paste**: check in **Settings → Modules** that
  Snippets is installed and turned on.
- **`{{clipboard}}` comes out empty**: the clipboard holds no text, for
  example an image.
- **A concealed snippet asks for your password**: **Verify before using
  concealed snippets** is on.
- **"Already used by …"**: each abbreviation belongs to one snippet; choose
  another or edit the other snippet.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/snippets/Cargo.toml --locked`. Runtime
strings come from the app's translations, kept as a snapshot in `l10n/`;
`scripts/generate-strings.py` regenerates `src/strings_table.rs` from it.
