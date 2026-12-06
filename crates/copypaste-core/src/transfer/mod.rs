//! Getting history out of a device and back into one.
//!
//! Here rather than in the daemon because Android has no daemon: the app links
//! this crate in its own process and calls the same two functions the IPC
//! handlers call. A second export that forgot a skip count would drift from the
//! product contract.
//!
//! # An export says what it left out
//!
//! Three counts come back beside the items, always, including when they are
//! zero. `CopyPaste-93yr`: a file that quietly contains fewer items than the history
//! it was taken from is worse than one that says so, because the user only
//! finds out when they need it.
//!
//! # An import is an ingest, not an insert
//!
//! Every item goes through [`crate::ingest_into`] — the same path a capture
//! takes. A malformed batch is refused whole, before anything is written.
//! Another manager's store is read by [`sources`] and imported clip by clip
//! by [`import_source`], where a damaged row is counted rather than fatal.

mod export;
mod import;
mod source_import;
pub mod sources;

pub use export::{
    export, export_chunks, ExportError, SecretRows, EXPORT_CHUNK_BYTES, PROGRESS_INTERVAL,
};
pub use import::{
    import, import_with_current_retention, import_with_current_retention_outcome, ImportError,
    ImportOutcome, MAX_IMPORT_ITEMS,
};
pub use source_import::{import_source, ImportSubject, RuleDecision};

#[cfg(test)]
mod testkit;
