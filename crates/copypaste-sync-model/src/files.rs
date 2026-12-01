//! Files held by paired devices, as the store asks for them. The store decides
//! what to fetch and where it goes; the P2P node implements [`PeerFiles`].

use std::future::Future;
use std::sync::Arc;

use crate::SyncError;

/// One member of a file offer, starting at a chunk boundary.
#[derive(Debug, Clone, Copy)]
pub struct FileRange<'a> {
    pub id: &'a str,
    /// The member of a multi-file clip; 0 for a single file.
    pub file: u32,
    pub sha256: &'a str,
    pub size: u64,
    /// The first chunk to receive; non-zero resumes an earlier transfer.
    pub start_index: u64,
}

/// Explicit file retrieval from a paired device, without the transport.
pub trait PeerFiles: Send + Sync {
    /// A paired device, as the transport addresses it.
    type Peer: Send + Sync;

    /// The paired device whose stable id is `device_id`, if one is paired.
    fn paired_device(&self, device_id: &str) -> Option<Self::Peer>;

    /// Receive one member from `range.start_index`, handing `receive` each
    /// chunk, and return the sender's checksum. A source that cannot resume
    /// fails with a source error carrying
    /// [`FILE_RANGE_UNSUPPORTED`](crate::FILE_RANGE_UNSUPPORTED); the caller
    /// then restarts from chunk 0. Dropping the future cancels the transfer.
    fn download_file_range(
        &self,
        peer: &Self::Peer,
        range: FileRange<'_>,
        receive: impl FnMut(&[u8]) -> Result<(), SyncError> + Send,
    ) -> impl Future<Output = Result<String, SyncError>> + Send;
}

impl<T: PeerFiles> PeerFiles for Arc<T> {
    type Peer = T::Peer;

    fn paired_device(&self, device_id: &str) -> Option<Self::Peer> {
        T::paired_device(self, device_id)
    }

    fn download_file_range(
        &self,
        peer: &Self::Peer,
        range: FileRange<'_>,
        receive: impl FnMut(&[u8]) -> Result<(), SyncError> + Send,
    ) -> impl Future<Output = Result<String, SyncError>> + Send {
        T::download_file_range(self, peer, range, receive)
    }
}
