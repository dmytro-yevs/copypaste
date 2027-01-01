# AI Tools

AI Tools lets AI assistants that speak MCP (Claude, Codex, Cursor, VS Code and
other MCP clients) search your clipboard history and snippets, copy to the
clipboard and save snippets, with your approval. It is a connection to tools
you already use, not an AI model of its own.

## Platforms

- macOS 11 or later on Apple silicon
- Windows 10 version 1809 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 10 or later: manages connections only. Your phone's history reaches
  AI tools through a computer where AI Tools is on.

## Set up

1. Open **Settings → Modules**, install **AI Tools** and confirm its
   permissions.
2. In the module settings, open **Connect AI tool** and add the shown
   configuration to your AI tool (MCP JSON, Claude Code, Codex or VS Code).
   The configuration starts the CopyPaste command-line tool, `copypaste-cli`,
   by its full path in the installed app, with
   `module connect copypaste.ai-tools mcp`.
3. Restart the AI tool or open a new session.
4. The first time the tool connects, CopyPaste asks: **Allow once**,
   **Always allow** or **Deny**. The name in the prompt is the one the tool
   reports about itself, and CopyPaste cannot verify it: **Always allow**
   trusts any program that connects under that name, and the prompt and
   **Connected tools** say so.

New connections can only read. **Allow changes** in **Connected tools** also
lets the tool copy to the clipboard, pin clips and save snippets. **Revoke**
works from any of your devices.

## What a tool can do

- Tools: `list_recent`, `search_history`, `get_item`, `copy_to_clipboard`,
  `search_snippets`, `get_snippet`, `render_snippet`, `set_pinned`,
  `save_snippet` and `status`.
- Prompts: `use_last_copied_item` and `summarize_recent_copies`.

## Control what tools see

The module settings follow you to your other devices:

- **Include items from other devices** and **Excluded devices**;
- **Content kinds**: text, links, formatted text, images, and file names and
  sizes;
- **Excluded apps**;
- **History window**: the last 24 hours, 7 days, 30 days or all history.
  Pinned items stay visible.

CopyPaste itself never shares deleted, secret, credential, transient or
hidden items, and it removes secrets such as tokens, keys, card numbers and
one-time codes from the text it returns.

## Privacy

- What a tool reads leaves CopyPaste: the AI tool may send it to its own
  service. Allow only tools you trust, and narrow what they see above.
- Clipboard content returned to a tool is marked as untrusted data.
- **Limits**: 30 calls per 10 seconds and 600 per hour per tool, replies of at
  most 64 KB, and 2 MB of reads per connection before CopyPaste asks again.
- **Activity** keeps the ids and counts of recent calls on this device only
  (500 entries, 30 days), never content or queries.
- These limits apply to tools that use the CopyPaste connection; they do not
  protect against other programs running under your account.

## Troubleshooting

- **The AI tool does not list CopyPaste**: copy the configuration from
  **Connect AI tool** again, restart the tool, and check that AI Tools is
  turned on on this computer.
- **The tool's calls are refused**: open **Connected tools**. A revoked or
  denied tool must be removed and connected again; a read-only tool needs
  **Allow changes** to copy, pin or save.
- **Calls stop for a while**: the tool hit the call or read limit. Wait, or
  approve again when CopyPaste asks.
- **On Android, Connect AI tool shows no configuration**: connect your AI tool
  on a Mac, Windows or Linux computer instead.
- **Linux AppImage**: the AppImage has no fixed path, so the configuration
  names `copypaste-cli` on `PATH`. Install the deb or rpm package, which adds
  `/usr/bin/copypaste-cli`.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/ai-tools/Cargo.toml --locked`. MCP runs
over the module's `mcp` endpoint (contract in
`crates/copypaste-module-sdk/CONTRACT-v6.md`); the tool schemas are in
`src/spec.rs`.
