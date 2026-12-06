//! Generated Flutter boundary over the existing CopyPaste runtime contracts.
//!
//! Desktop calls retain the daemon's private IPC transport. Android owns an
//! in-process history runtime and a separate bounded inference service.

// The in-process Android runtime nests file-download futures generic over
// `PeerFiles`; laying them out needs more than the default query depth.
#![recursion_limit = "256"]

pub mod api;
mod client;
mod export_file;
mod export_reader;
#[cfg(target_os = "android")]
mod inference_android;
mod native_pairing_abi;
mod protected;
mod runtime;
#[cfg(target_os = "android")]
mod runtime_android;
mod runtime_log;
mod update_throttle;

mod frb_generated;
