//! One form of a copy, shared by capture, storage and every sync transport.

use zeroize::Zeroizing;

/// One representation's bytes under its shared content type.
#[derive(Clone, PartialEq, Eq)]
pub struct Representation {
    pub content_type: String,
    pub bytes: Zeroizing<Vec<u8>>,
    /// The version stamp of the copy this form was captured with, which orders
    /// two forms of one content. 0 when unknown.
    pub captured_at: i64,
}

impl Representation {
    #[must_use]
    pub fn new(content_type: &str, bytes: Vec<u8>) -> Self {
        Self {
            content_type: content_type.to_owned(),
            bytes: Zeroizing::new(bytes),
            captured_at: 0,
        }
    }

    /// The bytes as text, for a textual type holding valid UTF-8.
    #[must_use]
    pub fn text(&self) -> Option<&str> {
        copypaste_ipc::content_type::is_text(&self.content_type)
            .then(|| std::str::from_utf8(&self.bytes).ok())
            .flatten()
    }
}

/// Clipboard content never reaches a log: only the type and size do.
impl std::fmt::Debug for Representation {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Representation")
            .field("content_type", &self.content_type)
            .field("bytes", &self.bytes.len())
            .field("captured_at", &self.captured_at)
            .finish()
    }
}
