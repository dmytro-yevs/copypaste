# Module contract v8

Manifest schema 8 lets a module explain itself: a few short setup and usage
steps the app shows with the module's details, and translated search model
titles. The Rust types in this crate are the source of truth; this document
describes their semantics. Everything in `CONTRACT-v6.md` and
`CONTRACT-v7.md` still applies.

## Compatibility

- `MANIFEST_VERSION` is 8. Schema 1–7 manifests validate and load unchanged.
  `instructions` is rejected below schema 8 and omitted when empty, so v7
  JSON round-trips byte-compatibly.
- `MODULE_API_VERSION` stays 1. The native ABI, host requests, outputs and
  views are unchanged.
- Hosts with an earlier SDK refuse schema 8 manifests. A module that uses
  schema 8 needs an `app_versions` lower bound of the first app release that
  ships this SDK. `scripts/release/version.py` raises every first-party lower
  bound to the release being prepared, so first-party modules published with
  that release meet it.

## Instructions

```json
"instructions": "Open an image in History and choose Recognize image text.\nThe recognized text opens in a window, ready to copy."
```

- Plain text of at most 2048 bytes; `\n` separates lines. Write a few short
  lines: what to set up first and where the module appears in the app. Keep
  the description a one-line summary; lists show it on one line.
- The host shows the text under the description in the module's details:
  `InstalledModule.instructions` for installed modules (localized like the
  other summary strings) and the catalog entry for marketplace modules.

## Translated strings

Schema 8 adds two localization keys:

- `instructions`, accepted only when the manifest has English instructions;
- `search_provider/models/<id>/title` for the titles of search models, which
  the app shows next to the language choice.

## Marketplace catalog

`scripts/modules/catalog.py` lists `instructions` and its translations next to
`title` and `description` (at most 4000 characters each). Apps that predate
the field ignore it.
