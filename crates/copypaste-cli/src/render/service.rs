//! Rendering for everything that is not a list of things: the daemon's state,
//! its settings, a cloud round, one change event, and what an export left out.
//!
//! Split from the tables in [`super`] on the same line the output itself
//! divides: a table is a row per record and reads left to right, a block is a
//! label per line and reads top to bottom.

use copypaste_ipc::{
    CloudStatusData, CloudSyncData, ConfigApplied, EventData, EventKind, ExportData,
    RuntimeEventData, StatusData, PROTOCOL_VERSION,
};

use super::relative_time;

/// What an export left behind, for stderr.
///
pub fn export_summary(export: &ExportData) -> String {
    let mut lines = vec![format!(
        "exported {} items; skipped {} non-text, {} unreadable",
        export.items.len(),
        export.skipped_non_text,
        export.skipped_undecryptable,
    )];
    if export.skipped_secret > 0 {
        lines.push(format!(
            "left out {} secret items while secrets are locked; unlock them in CopyPaste to include them",
            export.skipped_secret
        ));
    }
    lines.push(String::new());
    lines.join("\n")
}

/// Render the daemon's settings, and anything that needs a restart.
pub fn config_text(applied: &ConfigApplied) -> String {
    let config = &applied.config;
    let mut lines = vec![
        setting("private mode", yes_no(config.private_mode)),
        setting("poll interval", format!("{} ms", config.poll_interval_ms)),
        setting(
            "history limit",
            match config.history_limit {
                0 => "none".to_string(),
                items => format!("{items} items"),
            },
        ),
        setting(
            "storage quota",
            format!("{} bytes", config.storage_quota_bytes),
        ),
        setting(
            "retention",
            match config.retention_days {
                0 => "off".to_string(),
                days => format!("{days} days"),
            },
        ),
        setting("dedup window", format!("{} s", config.dedup_window_secs)),
        setting(
            "max text size",
            format!("{} bytes", config.max_text_size_bytes),
        ),
        setting(
            "max image size",
            format!("{} bytes", config.max_image_size_bytes),
        ),
        setting(
            "max file size",
            format!("{} bytes", config.max_file_size_bytes),
        ),
        setting(
            "decoded image cap",
            format!("{} MiB", config.max_decoded_image_mb),
        ),
        setting(
            "excluded apps",
            if config.excluded_app_bundle_ids.is_empty() {
                "none".to_string()
            } else {
                config.excluded_app_bundle_ids.join(", ")
            },
        ),
        setting("lan visibility", yes_no(config.lan_visibility)),
        setting("sync", yes_no(config.sync_enabled)),
        setting("notify on copy", yes_no(config.notify_on_copy)),
        setting("content preview", yes_no(config.notification_preview)),
        setting("sound on copy", yes_no(config.sound_on_copy)),
    ];

    if !applied.restart_required.is_empty() {
        lines.push(String::new());
        lines.push(format!(
            "changed, but not yet in effect: {}. Restart the daemon to apply.",
            applied.restart_required.join(", ")
        ));
    }
    lines.join("\n")
}

fn setting(name: &str, value: String) -> String {
    format!("{name:<16} {value}")
}

fn yes_no(value: bool) -> String {
    if value { "on" } else { "off" }.to_string()
}

/// One line per change event, for `copypaste-cli watch`.
pub fn event_text(event: &EventData) -> String {
    match event.event {
        // The capture case is called out because it is the one a person
        // watching the stream is usually waiting for, and because it is what
        // the notification and the sound are gated on (parity finding 18).
        EventKind::Items if event.captured => {
            format!("captured an item ({} in history)", event.item_count)
        }
        EventKind::Items => format!("items changed ({} in history)", event.item_count),
        EventKind::Peers => "paired devices changed".to_string(),
        EventKind::PasteQueue => "paste queue changed".to_string(),
        EventKind::Library => "rules or transforms changed".to_string(),
        EventKind::Progress => match &event.operation {
            Some(progress) => format!("progress {}/{}", progress.done, progress.total),
            None => "progress".to_string(),
        },
        EventKind::ModulePrompt => format!(
            "module prompts changed ({} waiting)",
            event.module_prompts.unwrap_or(0)
        ),
    }
}

/// One line per frame of `copypaste-cli watch --kind`.
pub fn runtime_event_text(event: &RuntimeEventData) -> String {
    let mut parts = Vec::new();
    if let Some(change) = &event.change {
        parts.push(event_text(change));
    }
    if let Some(status) = &event.capture {
        parts.push(if status.private_mode {
            "private mode is on; nothing is captured".to_string()
        } else if !status.capture_running {
            "capture stopped".to_string()
        } else if let Some(reason) = held_capture(status) {
            format!("capture is held: {reason}")
        } else {
            "capturing".to_string()
        });
    }
    if event.file_operation.is_some() || event.progress.is_some() {
        parts.push("file transfers changed".to_string());
    }
    parts.join("; ")
}

/// Why nothing is captured although the capture loop runs. A platform adapter
/// reports its cause as a stable code; the app explains it and offers the fix.
fn held_capture(status: &StatusData) -> Option<String> {
    let reason = status
        .held_capture()?
        .reason
        .as_deref()
        .unwrap_or("unknown cause");
    Some(if reason.contains(' ') {
        reason.trim_end_matches('.').to_owned()
    } else {
        format!("{reason} (see Settings → Clipboard in the CopyPaste app)")
    })
}

/// Render `status` as an aligned key/value block.
pub fn status_text(status: &StatusData) -> String {
    let mut lines = vec![
        format!("{:<12} {}", "daemon", "running"),
        format!("{:<12} {}", "version", status.version),
        format!(
            "{:<12} {} (this CLI: {})",
            "protocol", status.protocol_version, PROTOCOL_VERSION
        ),
        format!("{:<12} {}", "items", status.item_count),
        format!(
            "{:<12} {}",
            "capture",
            if !status.capture_running {
                "stopped".to_string()
            } else if let Some(reason) = held_capture(status) {
                format!("held: {reason}")
            } else {
                "running".to_string()
            }
        ),
        format!("{:<12} {}", "clipboard", clipboard_backend(status)),
    ];

    if status.protocol_version != PROTOCOL_VERSION {
        // Manifest 04 §6.2: a client must not silently continue across a
        // protocol difference.
        lines.push(String::new());
        lines.push(
            "warning: the daemon and this CLI speak different IPC protocol versions. \
             Upgrade both to the same release and restart the daemon."
                .to_string(),
        );
    }

    lines.join("\n")
}

/// Render cloud sync status as an aligned key/value block.
///
/// Names no URL and no token: `configured` is the only thing a user needs to
/// know about the deployment, and printing the project URL puts it in every
/// screenshot of a bug report.
pub fn cloud_status_text(status: &CloudStatusData, now_ms: i64) -> String {
    if !status.configured {
        return format!(
            "cloud sync is not set up on this device\n\n\
             Set it up in the CopyPaste app, under {}.",
            crate::SYNC_SETTINGS
        );
    }

    let mut lines = vec![
        format!("{:<12} {}", "configured", "yes"),
        format!(
            "{:<12} {}",
            "account",
            status.email.as_deref().unwrap_or("signed out")
        ),
        format!(
            "{:<12} {}",
            "sync key",
            if status.key_ready {
                "unlocked"
            } else {
                "locked — sign in to derive it"
            }
        ),
        format!(
            "{:<12} {}",
            "last sync",
            match status.last_sync_ms {
                Some(ms) => relative_time(ms, now_ms),
                None => "never".to_string(),
            }
        ),
        format!("{:<12} {}s", "polling", status.poll_interval_secs),
    ];
    if let Some(error) = &status.last_error {
        lines.push(format!("{:<12} {}", "last error", error));
    }
    if !status.signed_in {
        lines.push(String::new());
        lines.push(format!(
            "Sign in from the CopyPaste app, under {}.",
            crate::SYNC_SETTINGS
        ));
    }
    lines.join("\n")
}

/// Render one cloud round.
///
pub fn cloud_sync_text(stats: &CloudSyncData) -> String {
    let mut lines = vec![
        format!("{:<12} {}", "uploaded", stats.uploaded),
        format!("{:<12} {}", "deleted", stats.tombstoned),
        format!("{:<12} {}", "downloaded", stats.downloaded),
        format!("{:<12} {}", "applied", stats.applied),
    ];
    if stats.skipped_undecryptable > 0 {
        lines.push(format!(
            "{:<12} {} (not readable with this sync passphrase)",
            "skipped", stats.skipped_undecryptable
        ));
    }
    if stats.skipped_forged > 0 {
        // Not a skip like the others, and it must not read like one: every
        // other line here describes this device's own decision, and this one
        // describes somebody writing into the account.
        lines.push(format!(
            "{:<12} {} (metadata signature did not verify — something wrote to \
             this account without the sync passphrase)",
            "refused", stats.skipped_forged
        ));
    }
    if stats.skipped_future > 0 {
        lines.push(format!(
            "{:<12} {} (stamped implausibly far in the future)",
            "refused", stats.skipped_future
        ));
    }
    if stats.skipped_too_large > 0 {
        // Withheld, not lost: the items are still on this device in full. The
        // sentence says so, because "skipped" alone reads like a deletion.
        lines.push(format!(
            "{:<12} {} (too large to sync; kept on this device)",
            "withheld", stats.skipped_too_large
        ));
    }
    lines.join("\n")
}

/// The backend string, annotated when it is not the real system clipboard.
///
/// `StatusData::clipboard_backend` exists so a demo cannot be mistaken for the
/// real thing; passing it through unannotated would defeat that.
fn clipboard_backend(status: &StatusData) -> String {
    let backend = &status.clipboard_backend;
    let lowered = backend.to_ascii_lowercase();
    if lowered.contains("fake") || lowered.contains("mock") || lowered.contains("null") {
        format!("{backend} (not the system clipboard)")
    } else {
        backend.clone()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use copypaste_ipc::{CapabilityState, PlatformCapability};

    fn status(protocol_version: u32, backend: &str) -> StatusData {
        StatusData {
            runtime_watch: false,
            capture_watch: false,
            capture_revision: 0,
            platform_capabilities: Default::default(),
            sync_status: Default::default(),
            device_name: "Test device".into(),
            device_id: None,
            version: "2.0.0-alpha.1".into(),
            protocol_version,
            listen_addr: None,
            device_details: None,
            item_count: 42,
            capture_running: true,
            clipboard_available: true,
            clipboard_backend: backend.into(),
            private_mode: false,
            private_mode_epoch: 0,
            counters: copypaste_ipc::DiagnosticCounters::default(),
            settings_health: None,
        }
    }

    #[test]
    fn held_capture_is_reported_with_its_cause() {
        let mut held = status(PROTOCOL_VERSION, "linux-gnome-wayland-clipboard");
        for (state, reason, shown) in [
            (
                CapabilityState::NeedsPermission,
                "Paste from Other Apps is set to Ask; copies are not read.",
                "held: Paste from Other Apps is set to Ask; copies are not read",
            ),
            (
                CapabilityState::NeedsCompanion,
                "linux-companion-required",
                "held: linux-companion-required (see",
            ),
            (
                CapabilityState::Error,
                "linux-disconnected",
                "held: linux-disconnected (see",
            ),
        ] {
            held.platform_capabilities.insert(
                PlatformCapability::ClipboardCapture,
                copypaste_ipc::CapabilityStatus {
                    state,
                    backend: None,
                    reason: Some(reason.into()),
                    permissions: Vec::new(),
                    guarantee: copypaste_ipc::CapabilityGuarantee::None,
                    mime_types: Vec::new(),
                    max_bytes: None,
                },
            );
            assert!(status_text(&held).contains(shown));
            let event = RuntimeEventData {
                file_operation: None,
                change: None,
                progress: None,
                capture: Some(held.clone()),
            };
            assert!(runtime_event_text(&event).contains(&format!("capture is {shown}")));
        }
    }

    #[test]
    fn status_reports_the_essentials() {
        let text = status_text(&status(PROTOCOL_VERSION, "macos-pasteboard"));
        assert!(text.contains("2.0.0-alpha.1"), "{text}");
        assert!(text.contains("42"), "{text}");
        assert!(text.contains("running"), "{text}");
        assert!(!text.contains("warning"), "{text}");
    }

    #[test]
    fn status_warns_on_a_protocol_difference() {
        let text = status_text(&status(PROTOCOL_VERSION + 1, "macos-pasteboard"));
        assert!(text.contains("warning"), "{text}");
        assert!(text.contains("different IPC protocol versions"), "{text}");
    }

    #[test]
    fn status_flags_a_fake_clipboard_backend() {
        let text = status_text(&status(PROTOCOL_VERSION, "fake"));
        assert!(text.contains("not the system clipboard"), "{text}");
    }

    #[test]
    fn status_never_prints_a_path() {
        let text = status_text(&status(PROTOCOL_VERSION, "macos-pasteboard"));
        assert!(!text.contains('/'), "{text}");
    }

    /// Every setting the daemon has must be printable, or `config show` is a
    /// list a user cannot trust to be complete.
    #[test]
    fn config_shows_every_payload_limit_and_copy_feedback_switch() {
        let applied = ConfigApplied {
            config: copypaste_ipc::ConfigData {
                max_text_size_bytes: 10_485_760,
                max_image_size_bytes: 67_108_864,
                max_file_size_bytes: 104_857_600,
                max_decoded_image_mb: 50,
                notify_on_copy: true,
                ..Default::default()
            },
            restart_required: Vec::new(),
            storage_usage: None,
        };
        let text = config_text(&applied);
        assert!(text.contains("max text size    10485760 bytes"), "{text}");
        assert!(text.contains("max image size   67108864 bytes"), "{text}");
        assert!(text.contains("max file size    104857600 bytes"), "{text}");
        assert!(text.contains("decoded image cap 50 MiB"), "{text}");
        assert!(text.contains("notify on copy   on"), "{text}");
        assert!(text.contains("sound on copy    on"), "{text}");
        assert!(text.contains("content preview  on"), "{text}");
    }

    /// Setup and sign-in happen in the app, so neither hint names a command
    /// line flag or a daemon option.
    #[test]
    fn cloud_status_points_to_the_app_for_setup_and_sign_in() {
        let mut status = CloudStatusData {
            configured: false,
            signed_in: false,
            key_ready: false,
            email: None,
            last_sync_ms: None,
            last_error: None,
            poll_interval_secs: 30,
            unreadable_uploads: 0,
        };
        for configured in [false, true] {
            status.configured = configured;
            let text = cloud_status_text(&status, 0);
            assert!(text.contains("CopyPaste app"), "{text}");
            assert!(text.contains(crate::SYNC_SETTINGS), "{text}");
            assert!(!text.contains("--"), "{text}");
        }
    }

    fn stats() -> CloudSyncData {
        CloudSyncData {
            uploaded: 0,
            tombstoned: 0,
            downloaded: 0,
            applied: 0,
            skipped_undecryptable: 0,
            skipped_forged: 0,
            skipped_future: 0,
            skipped_too_large: 0,
        }
    }

    /// The one count here that is not about this device's own choices.
    #[test]
    fn a_round_says_when_a_row_was_written_without_the_passphrase() {
        let quiet = cloud_sync_text(&stats());
        assert!(!quiet.contains("signature"), "{quiet}");

        let loud = cloud_sync_text(&CloudSyncData {
            skipped_forged: 1,
            ..stats()
        });
        assert!(loud.contains("sync passphrase"), "{loud}");
        assert!(!loud.contains('/'), "no path may appear: {loud}");
    }

    /// An item over the cap will never reach the account. A round that says
    /// nothing about it is indistinguishable from one that uploaded everything.
    #[test]
    fn a_round_says_when_something_was_too_large_to_carry() {
        let quiet = cloud_sync_text(&stats());
        assert!(!quiet.contains("too large"), "{quiet}");

        let loud = cloud_sync_text(&CloudSyncData {
            skipped_too_large: 2,
            ..stats()
        });
        assert!(loud.contains("too large to sync"), "{loud}");
        assert!(
            loud.contains("kept on this device"),
            "withholding must not read as deletion: {loud}"
        );
    }

    #[test]
    fn a_capture_event_reads_differently_from_any_other_change() {
        let captured = event_text(&EventData {
            captured: true,
            captured_item_id: Some("captured-item".into()),
            ..EventData::change(EventKind::Items, 3)
        });
        assert!(captured.contains("captured"), "{captured}");

        let other = event_text(&EventData::change(EventKind::Items, 3));
        assert!(!other.contains("captured"), "{other}");
    }
}
