//! The versioned snippet bundle format and its passphrase encryption.
//!
//! A bundle is one JSON object: `format`, `version`, `collections` and
//! `snippets`, with stable ids and no usage data. An encrypted bundle is that
//! JSON sealed by `copypaste-seal` under [`SEAL`]. Both directions stream, so
//! neither the file nor the whole plaintext is held in memory. Errors carry no
//! content.

use std::io::{self, Read, Write};

use copypaste_seal::{Format, OpenReader, SealError, SealWriter};
use serde::{Deserialize, Serialize};
use zeroize::{Zeroize, ZeroizeOnDrop};

use crate::library::LibraryError;

pub(crate) const FORMAT: &str = "copypaste.snippets";
pub(crate) const VERSION: u32 = 1;
/// Largest file an import reads, plaintext or sealed.
pub(crate) const MAX_IMPORT_BYTES: u64 = 50 * 1024 * 1024;
pub(crate) const MAX_IMPORT_ROWS: usize = 10_000;
/// Counted in characters, so a short passphrase in any script is judged alike.
pub(crate) const MIN_PASSPHRASE_CHARS: usize = 8;
/// Collections one bundle may describe; the library itself holds at most 200.
pub(crate) const MAX_BUNDLE_COLLECTIONS: usize = 1_000;
/// The look of an imported collection whose file names none.
pub(crate) const DEFAULT_COLLECTION_ICON: &str = "folder";
pub(crate) const DEFAULT_COLLECTION_ACCENT: &str = "neutral";

/// The last magic byte is the sealing version. Argon2id at the cloud
/// passphrase's cost (19 MiB, 2 passes, 1 lane): the same floor, paid once
/// per import or export.
pub(crate) const SEAL: Format = Format {
    magic: *b"CPSNIPS\x01",
    memory_kib: 19_456,
    passes: 2,
    min_passphrase_chars: MIN_PASSPHRASE_CHARS,
};
/// Sealing overhead a sealed file may add over [`MAX_IMPORT_BYTES`].
pub(crate) const SEALED_OVERHEAD: u64 = Format::overhead(MAX_IMPORT_BYTES);

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, Zeroize, ZeroizeOnDrop)]
pub(crate) struct BundleCollection {
    pub(crate) id: String,
    pub(crate) name: String,
    #[serde(default)]
    pub(crate) icon: Option<String>,
    #[serde(default)]
    pub(crate) accent: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize, Zeroize, ZeroizeOnDrop)]
pub(crate) struct BundleSnippet {
    pub(crate) id: String,
    #[serde(default)]
    pub(crate) collection_id: Option<String>,
    #[serde(default)]
    pub(crate) title: String,
    #[serde(default)]
    pub(crate) abbreviation: Option<String>,
    #[serde(default)]
    pub(crate) template: bool,
    #[serde(default)]
    pub(crate) pinned: bool,
    #[serde(default)]
    pub(crate) concealed: bool,
    pub(crate) body_text: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub(crate) body_rich: Option<String>,
}

#[derive(Debug)]
pub(crate) enum TransferError {
    /// The cause is not kept: messages never name paths.
    Io,
    PassphraseRequired,
    WrongPassphrase,
    WeakPassphrase,
    Damaged,
    Malformed,
    UnsupportedVersion,
    MissingColumns,
    TooLarge,
    TooManyRows,
    Library(LibraryError),
}

impl From<io::Error> for TransferError {
    fn from(_: io::Error) -> Self {
        Self::Io
    }
}

impl From<LibraryError> for TransferError {
    fn from(error: LibraryError) -> Self {
        Self::Library(error)
    }
}

impl From<copypaste_module_sdk::HostError> for TransferError {
    fn from(error: copypaste_module_sdk::HostError) -> Self {
        Self::Library(LibraryError::Host(error))
    }
}

impl TransferError {
    /// The message the runtime showed; paths and passphrases never appear.
    pub(crate) fn message(&self) -> String {
        match self {
            Self::Io => "The file could not be read or written.".into(),
            Self::PassphraseRequired => "This file is encrypted. Enter its passphrase.".into(),
            Self::WrongPassphrase => "The passphrase does not open this file.".into(),
            Self::WeakPassphrase => "A passphrase needs at least 8 characters.".into(),
            Self::Damaged => "The encrypted file is damaged.".into(),
            Self::Malformed => "The file is not in the chosen format.".into(),
            Self::UnsupportedVersion => "The file was made by a newer version of CopyPaste.".into(),
            Self::MissingColumns => "The CSV file needs a body column.".into(),
            Self::TooLarge => "The file is larger than 50 MB.".into(),
            Self::TooManyRows => "The file has more than 10,000 snippets.".into(),
            Self::Library(error) => error.message(),
        }
    }
}

impl From<SealError> for TransferError {
    fn from(error: SealError) -> Self {
        match error {
            SealError::Io => Self::Io,
            SealError::WeakPassphrase => Self::WeakPassphrase,
            SealError::WrongPassphrase => Self::WrongPassphrase,
            SealError::Damaged => Self::Damaged,
            SealError::Malformed => Self::Malformed,
        }
    }
}

/// Whether a file starting with `prefix` is a sealed bundle.
pub(crate) fn is_sealed(prefix: &[u8]) -> bool {
    SEAL.is_sealed(prefix)
}

pub(crate) fn check_passphrase(passphrase: &str) -> Result<(), TransferError> {
    Ok(SEAL.check_passphrase(passphrase)?)
}

/// Seals everything written to the returned writer under `passphrase`.
pub(crate) fn seal<W: Write>(inner: W, passphrase: &str) -> Result<SealWriter<W>, TransferError> {
    Ok(SealWriter::new(inner, &SEAL, passphrase)?)
}

/// Opens a sealed bundle; a chunk that fails is reported by `failure`.
pub(crate) fn open<R: Read>(inner: R, passphrase: &str) -> Result<OpenReader<R>, TransferError> {
    Ok(OpenReader::new(inner, &SEAL, passphrase)?)
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Bundles sealed before the format moved to `copypaste-seal` still open:
    /// the magic and the key cost are unchanged.
    #[test]
    fn a_bundle_round_trips_and_names_a_wrong_passphrase() {
        let mut writer = seal(Vec::new(), "correct horse").unwrap();
        writer
            .write_all(br#"{"format":"copypaste.snippets"}"#)
            .unwrap();
        let sealed = writer.finish().unwrap();
        assert!(sealed.starts_with(b"CPSNIPS\x01"));

        let mut opened = Vec::new();
        open(sealed.as_slice(), "correct horse")
            .unwrap()
            .read_to_end(&mut opened)
            .unwrap();
        assert_eq!(opened, br#"{"format":"copypaste.snippets"}"#);

        let mut reader = open(sealed.as_slice(), "wrong horse!").unwrap();
        assert!(reader.read_to_end(&mut Vec::new()).is_err());
        assert!(matches!(
            reader.failure().map(TransferError::from),
            Some(TransferError::WrongPassphrase)
        ));
        assert!(matches!(
            seal(Vec::new(), "short"),
            Err(TransferError::WeakPassphrase)
        ));
    }
}
