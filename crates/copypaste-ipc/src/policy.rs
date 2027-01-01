//! How every host treats each method before running it.
//!
//! [`Method::policy`] is the one classification. Its `match` has no wildcard
//! arm, so a new method does not compile until someone writes its policy.

use crate::import_sources::ImportSourceOp;
use crate::limits::{content_weight_units, frame_weight_units, MAX_PAGE_CONTENT_BYTES};
use crate::{Method, ModuleOperation, OpGates};

/// What the daemon and the runtime need to know about one method.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct MethodPolicy {
    /// Needs an open database.
    pub requires_ready: bool,
    /// Served only to the CopyPaste app, never to the CLI or another client.
    pub privileged: bool,
    /// Another client runs it only after the user approves it in the app.
    pub app_confirms: bool,
    /// The daemon must settle whether the caller is the app: privileged verbs,
    /// plus module work whose outcome depends on it.
    pub needs_caller_identity: bool,
    /// Awaited on the reactor rather than run on a blocking worker.
    pub runs_on_reactor: bool,
    /// Runs in the small admission pool kept for user-facing actions.
    pub interactive: bool,
    /// Admission units in MiB; zero bypasses the payload pool.
    pub blocking_weight: u32,
    /// Needs the long client budget: history-wide I/O, a network round trip,
    /// or a human comparing a SAS. Shared by every client so one does not
    /// cancel work another waits for (manifest 04 §3.4).
    pub long_running: bool,
    /// Replies with interim frames, then one final reply or error.
    pub streams_progress: bool,
}

/// Admission units of a page reply.
const PAGE_UNITS: u32 = (4 * MAX_PAGE_CONTENT_BYTES / (1024 * 1024)) as u32;

impl MethodPolicy {
    /// Needs the database and runs on a blocking worker.
    const STORE: Self = Self {
        requires_ready: true,
        privileged: false,
        app_confirms: false,
        needs_caller_identity: false,
        runs_on_reactor: false,
        interactive: false,
        blocking_weight: 0,
        long_running: false,
        streams_progress: false,
    };
    const REACTOR: Self = Self {
        runs_on_reactor: true,
        ..Self::STORE
    };
    /// Answered before the database is ready.
    const UNGATED: Self = Self {
        requires_ready: false,
        ..Self::STORE
    };
    const INTERACTIVE: Self = Self {
        interactive: true,
        blocking_weight: content_weight_units(4),
        ..Self::STORE
    };

    const fn weighs(self, blocking_weight: u32) -> Self {
        Self {
            blocking_weight,
            ..self
        }
    }
    const fn long(self) -> Self {
        Self {
            long_running: true,
            ..self
        }
    }
    const fn streamed(self) -> Self {
        Self {
            streams_progress: true,
            ..self
        }
    }
    const fn on_reactor(self) -> Self {
        Self {
            runs_on_reactor: true,
            ..self
        }
    }
    const fn identified(self) -> Self {
        Self {
            needs_caller_identity: true,
            ..self
        }
    }
    const fn app_only(self) -> Self {
        Self {
            privileged: true,
            needs_caller_identity: true,
            ..self
        }
    }
    /// Waiting for the user's answer needs the long client budget.
    const fn app_confirms(self) -> Self {
        Self {
            app_confirms: true,
            needs_caller_identity: true,
            long_running: true,
            ..self
        }
    }

    fn feature(op: &dyn OpGates) -> Self {
        Self {
            requires_ready: op.requires_ready(),
            privileged: op.privileged(),
            app_confirms: false,
            needs_caller_identity: op.privileged(),
            runs_on_reactor: false,
            interactive: op.interactive(),
            blocking_weight: op.blocking_weight(),
            long_running: op.is_long_running(),
            streams_progress: op.streams_progress(),
        }
    }

    fn module(operation: &ModuleOperation) -> Self {
        let (long, identified) = match operation {
            ModuleOperation::List
            | ModuleOperation::SetLocale { .. }
            | ModuleOperation::Prompts
            | ModuleOperation::AnswerPrompt { .. } => (false, false),
            ModuleOperation::Install { .. }
            | ModuleOperation::StageUpdate { .. }
            | ModuleOperation::SetEnabled { .. }
            | ModuleOperation::SetPreferences { .. }
            | ModuleOperation::Remove { .. } => (true, false),
            // An `app_only` command or a privileged endpoint depends on it.
            ModuleOperation::Invoke { .. } => (true, true),
            ModuleOperation::Connect { .. } => (false, true),
        };
        let mut policy = Self::REACTOR;
        policy.long_running = long;
        policy.needs_caller_identity = identified;
        if operation.privileged() {
            policy = policy.app_only();
        }
        policy
    }
}

/// What another local client asks the user to approve in the app.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClientApproval {
    ImportFile,
    DeleteAll,
    Backup,
    Restore,
    SendClips,
    /// Add a portable backup's clips to history.
    RestoreAdd,
    /// Import the history another clipboard manager keeps.
    ImportHistory,
}

impl ClientApproval {
    /// The stable name the app maps to its own words.
    #[must_use]
    pub const fn as_str(self) -> &'static str {
        match self {
            Self::ImportFile => "import_file",
            Self::DeleteAll => "delete_all",
            Self::Backup => "backup",
            Self::Restore => "restore",
            Self::SendClips => "send_clips",
            Self::RestoreAdd => "restore_add",
            Self::ImportHistory => "import_history",
        }
    }
}

impl Method {
    /// The approval an [`MethodPolicy::app_confirms`] method asks for, with
    /// the one detail the user sees: a file name, never its folder, or a
    /// count of clips.
    #[must_use]
    pub fn client_approval(&self) -> Option<(ClientApproval, String)> {
        let file_name = |path: &str| {
            std::path::Path::new(path)
                .file_name()
                .map(|name| name.to_string_lossy().into_owned())
                .unwrap_or_default()
        };
        match self {
            Self::ImportFile { filename, .. } => {
                Some((ClientApproval::ImportFile, file_name(filename)))
            }
            Self::DeleteAll { .. } => Some((ClientApproval::DeleteAll, String::new())),
            Self::Backup { dest_path } => Some((ClientApproval::Backup, file_name(dest_path))),
            Self::Restore { src_path, .. } => Some((ClientApproval::Restore, file_name(src_path))),
            Self::SendClips { item_ids, .. } => {
                Some((ClientApproval::SendClips, item_ids.len().to_string()))
            }
            Self::PortableBackupStream { dest_path, .. } => {
                Some((ClientApproval::Backup, file_name(dest_path)))
            }
            Self::PortableRestoreStream { src_path, .. } => {
                Some((ClientApproval::RestoreAdd, file_name(src_path)))
            }
            Self::ImportSources {
                op: ImportSourceOp::Run { source, .. },
            } => Some((ClientApproval::ImportHistory, source.name().to_owned())),
            _ => None,
        }
    }

    /// How every host treats this method; see [`MethodPolicy`].
    #[must_use]
    pub fn policy(&self) -> MethodPolicy {
        type P = MethodPolicy;
        match self {
            Self::Modules { operation } => P::module(operation),
            Self::Clips { op } => P::feature(op),
            Self::PasteQueue { op } => P::feature(op),
            Self::Transforms { op } => P::feature(op),
            Self::Rules { op } => P::feature(op),
            Self::Storage { op } => P::feature(op),
            // Another app's store is read with this app's file access.
            Self::ImportSources { op } => match op {
                ImportSourceOp::Detect => P::feature(op),
                ImportSourceOp::Preview { .. } => P::feature(op).app_only(),
                ImportSourceOp::Run { .. } => P::feature(op).app_confirms(),
            },

            // `Status` is how a client, and the next daemon deciding whether
            // this socket is stale, learns the daemon's state (manifest 04
            // §6.1); `Shutdown` must stop a daemon whose database will not open.
            Self::Status | Self::Shutdown => P::UNGATED,
            Self::GetConfig
            | Self::SetConfig { .. }
            | Self::GetPrivateMode
            | Self::SetPrivateMode { .. } => P::UNGATED,
            // Discovery is a network table held in memory.
            Self::Discovered | Self::Rescan => P::UNGATED.on_reactor(),

            Self::FileOperations { .. }
            | Self::DownloadedFile { .. }
            | Self::SetDeviceName { .. }
            | Self::HistoryCounts { .. }
            | Self::HistoryTags { .. }
            | Self::MutateHistoryTags { .. }
            | Self::ImagePreview { .. }
            | Self::HistoryCeiling
            | Self::GetSpoilerState
            | Self::SetSpoilerRevealed { .. }
            | Self::LockSecrets
            | Self::ReorderPinned { .. } => P::STORE,
            // Intercepted by the daemon's listener before dispatch, which
            // keeps watcher slots for the app.
            Self::Watch | Self::WatchRuntime | Self::WatchEvents { .. } => P::STORE.identified(),
            Self::List { .. }
            | Self::Search { .. }
            | Self::HistoryQuery { .. }
            | Self::HistoryFacets => P::STORE.weighs(PAGE_UNITS),
            // Up to three chunks: queued, being written, and being read.
            Self::Get { .. } => P::STORE.weighs(content_weight_units(8)),
            Self::ExportStream => P::STORE.weighs(content_weight_units(8)).long().streamed(),
            Self::SourceAppIcon { .. } => P::STORE.weighs(8),
            Self::Export { .. } => P::STORE.weighs(frame_weight_units(2)),
            Self::Import { .. } => P::STORE.weighs(frame_weight_units(2)).long(),
            // These read or write a path the caller names with this app's file
            // access, or replace or erase history, so another local client
            // runs them only after the user approves it in the app, and never
            // the ones no client command needs.
            Self::ImportFile { .. } => P::STORE.weighs(frame_weight_units(2)).app_confirms(),
            Self::DeleteAll { .. } => P::STORE.app_confirms(),
            Self::Backup { .. } | Self::Restore { .. } => P::STORE.long().app_confirms(),
            Self::PortableBackupStream { .. } | Self::PortableRestoreStream { .. } => {
                P::STORE.long().streamed().app_confirms()
            }
            Self::ImportFileReference { .. } => P::STORE.app_only(),
            Self::SaveFile { .. } => P::STORE.long().app_only(),
            Self::BackupStream { .. } => P::STORE.long().streamed().app_only(),
            // A schedule writes history, sealed with a passphrase its caller
            // picks, to a folder its caller picks; deriving a key takes a
            // deliberate second.
            Self::BackupSchedule { .. } => P::STORE.long().app_only(),
            // A kept or downloaded file is read whole, and may be written out.
            Self::Copy { .. } => P::INTERACTIVE.long(),
            Self::CopyPlainText { .. }
            | Self::CopyText { .. }
            | Self::Add { .. }
            | Self::Delete { .. }
            | Self::Pin { .. }
            | Self::SetSecret { .. } => P::INTERACTIVE,

            // Peer verbs read and write history, and pairing needs the device
            // identity kept in the same database.
            Self::CancelFileDownload { .. }
            | Self::PairProgress
            | Self::PairCancel
            | Self::Unpair { .. }
            | Self::Revoke { .. }
            | Self::Peers
            | Self::Space
            | Self::SpaceLeave => P::REACTOR,
            Self::SyncNow { .. } => P::REACTOR.long(),
            // Pairing decides which devices receive this device's history, as
            // the cloud endpoint does below, and sending picks one of them. A
            // background download writes wherever its caller names.
            Self::PairCreateInvite | Self::StartFileDownload { .. } => P::REACTOR.app_only(),
            Self::PairJoin { .. } | Self::PairNearby { .. } | Self::PairConfirm { .. } => {
                P::REACTOR.long().app_only()
            }
            Self::SendClips { .. } => P::REACTOR.app_confirms(),

            // Cloud verbs invoke the sync provider module on the caller's
            // behalf and keep their cursors in the database. `CloudStatus`
            // answers before readiness, for the same reason `Status` does.
            Self::CloudStatus => P::UNGATED.on_reactor().identified(),
            Self::CloudSignOut | Self::CloudSignOutOthers => P::REACTOR.identified(),
            Self::CloudSyncNow => P::REACTOR.identified().long(),
            // Only the app verifies the device owner, so only it may say so.
            Self::UnlockSecrets | Self::AppLock { .. } => P::STORE.app_only(),
            Self::CloudSignIn { .. }
            | Self::CloudSignUp { .. }
            | Self::CloudChangePassphrase { .. } => P::REACTOR.app_only().long(),
        }
    }
}
