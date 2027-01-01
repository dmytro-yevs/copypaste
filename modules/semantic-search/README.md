# Semantic Search

Semantic Search lets the search in History and Quick Paste find clips by
meaning, not only by the words you typed. A language model runs on your
device; clips and searches stay there.

## Platforms

- macOS 14 or later on Apple silicon
- Windows 10 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 10 or later (arm64, arm, x86_64)

## Set up

1. Open **Settings → Modules** and install **Semantic Search**.
2. CopyPaste picks search languages from your system language and downloads
   the model for them once. To change them, open the module settings, choose
   **Search languages** and press **Save**.
   - English alone uses the English model, about 23 MiB.
   - Any other language, or several, use the Multilingual model, about
     129 MiB. It covers English, Ukrainian, German, French, Spanish, Italian,
     Portuguese, Polish, Czech, Russian, Arabic, Chinese, Japanese, Korean,
     Turkish, Dutch, Swedish, Finnish, Greek and Hindi.
3. Make sure the module is turned on.

## Use

Search in **History** or **Quick Paste** as usual. Ordinary search keeps
working while the model downloads and while your history is indexed;
matches by meaning join the results once indexing is done.

## Privacy

- The model is downloaded once from Hugging Face (`huggingface.co`) at a
  pinned revision and checked against its SHA-256 hash before use. Hugging
  Face sees the download request, such as your IP address, and nothing else.
- Clip text, searches and the search index stay on the device and are never
  sent to a service.
- The module asks for no permissions. It reads only the text CopyPaste hands
  it to index and to search.
- Turning the module off stops indexing. Removing it deletes the downloaded
  model and the index; your history stays as it is.

## Troubleshooting

- **The model does not download**: check that the device can reach
  `huggingface.co`, then press **Save** in the module settings to try again.
- **No matches by meaning yet**: indexing runs in the background after the
  download. Ordinary search works in the meantime.
- **A language is missing**: add it under **Search languages**. Choosing any
  language other than English switches to the Multilingual model.
- **Low on storage**: the Multilingual model needs about 129 MiB plus the
  index.

## For developers

This is an independent Cargo workspace that links ONNX Runtime:
`cargo test --manifest-path modules/semantic-search/Cargo.toml --locked`.
`module.json` pins each model file by URL, size and SHA-256, and
`scripts/modules/fetch-search-models.py` stages them for native
qualification.
