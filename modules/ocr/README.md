# OCR

OCR reads the text in an image on your device. Open an image in History,
choose **Recognize image text**, and copy the text from the window that
opens. Recognition works offline.

## Platforms

- macOS 14 or later on Apple silicon
- Windows 10 or later, x64
- Linux x86_64 with glibc 2.39 or later (the GNOME X11 release scope)
- Android 10 or later (arm64, arm, x86_64)

Intel Macs, Windows on ARM and Linux arm64 show the module as not available
for the device.

## Set up

1. Open **Settings → Modules** and install **OCR**.
2. That is all. OCR has no settings and asks for no permissions.

## Use

- In **History**, open an image and choose **Recognize image text** in its
  details. The text opens in **Image text**, ready to copy.
- The module detects the writing system for each line: Latin, Cyrillic,
  Chinese and Japanese, Korean, Arabic, Thai, Greek, Tamil, Telugu and
  Devanagari.
- It reads PNG, JPEG, WebP, TIFF and BMP images up to 64 MB.

## Privacy

- Recognition runs on the device. Images and recognized text are never sent
  to a service.
- The models (PaddleOCR PP-OCRv5, Apache-2.0) and ONNX Runtime come inside the
  signed module package. The module downloads nothing.
- The module sees only the image you ask it to read, passed as a temporary
  copy that CopyPaste deletes afterwards. It has no access to your history or
  clipboard and keeps no data.

## Troubleshooting

- **"OCR is unavailable"**: check in **Settings → Modules** that OCR is
  installed and turned on. If it shows an error, remove it and install it
  again.
- **"No text found"**: the text may be too small, blurred or rotated. Try a
  sharper or larger image.
- **The first recognition is slow**: the models load on first use and again
  after the module has been idle.

## For developers

This is an independent Cargo workspace:
`cargo test --manifest-path modules/ocr/Cargo.toml --locked`. The models are
pinned by SHA-256 in `assets/model-sources.json` and fetched by
`scripts/fetch-models.py`; `scripts/fetch-runtime.py` and
`scripts/prepare-runtime.py` stage ONNX Runtime, and `scripts/package-ocr.sh`
builds the package. Third-party notices are in
`assets/THIRD_PARTY_NOTICES.md`.
