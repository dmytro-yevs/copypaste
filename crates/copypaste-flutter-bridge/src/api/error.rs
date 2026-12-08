//! The error every fallible bridge call returns to Dart.

#[derive(Debug, Clone)]
pub struct RuntimeError {
    pub code: String,
    pub message: String,
}

impl RuntimeError {
    pub(crate) fn daemon_unreachable() -> Self {
        Self {
            code: "daemon_unreachable".into(),
            message: "CopyPaste is not running.".into(),
        }
    }

    #[cfg(not(target_os = "android"))]
    pub(crate) fn timeout() -> Self {
        Self {
            code: "runtime_timeout".into(),
            message: "CopyPaste did not respond in time.".into(),
        }
    }

    pub(crate) fn internal() -> Self {
        Self {
            code: "runtime_internal".into(),
            message: "CopyPaste could not complete the request.".into(),
        }
    }

    pub(crate) fn export_write_failed() -> Self {
        Self {
            code: "export_write_failed".into(),
            message: "The text history export could not be saved.".into(),
        }
    }

    pub(crate) fn unreadable_export() -> Self {
        Self {
            code: "import_unreadable".into(),
            message: "The file is not a CopyPaste text history export.".into(),
        }
    }

    pub(crate) fn cancelled() -> Self {
        Self {
            code: "cancelled".into(),
            message: "The operation was cancelled.".into(),
        }
    }

    pub(crate) fn not_initialized() -> Self {
        Self {
            code: "runtime_not_initialized".into(),
            message: "CopyPaste is starting.".into(),
        }
    }

    pub(crate) fn runtime_conflict() -> Self {
        Self {
            code: "runtime_conflict".into(),
            message: "CopyPaste runtime ownership is already configured.".into(),
        }
    }

    #[cfg_attr(not(target_os = "linux"), allow(dead_code))]
    pub(crate) fn runtime_endpoint_invalid() -> Self {
        Self {
            code: "runtime_endpoint_invalid".into(),
            message: "CopyPaste runtime endpoint is invalid.".into(),
        }
    }

    #[cfg_attr(target_os = "linux", allow(dead_code))]
    pub(crate) fn runtime_attachment_unsupported() -> Self {
        Self {
            code: "runtime_attachment_unsupported".into(),
            message: "CopyPaste runtime attachment is unavailable on this platform.".into(),
        }
    }

    pub(crate) fn unsafe_data_directory() -> Self {
        Self {
            code: "unsafe_data_directory".into(),
            message: "CopyPaste runtime data directory is invalid.".into(),
        }
    }

    pub(crate) fn daemon_start_failed() -> Self {
        Self {
            code: "daemon_start_failed".into(),
            message: "CopyPaste could not start its runtime.".into(),
        }
    }

    pub(crate) fn daemon_spawn_failed() -> Self {
        Self {
            code: "daemon_spawn_failed".into(),
            message: "CopyPaste could not launch its runtime helper.".into(),
        }
    }

    pub(crate) fn daemon_exited_early() -> Self {
        Self {
            code: "daemon_exited_early".into(),
            message: "CopyPaste runtime helper exited during startup.".into(),
        }
    }

    pub(crate) fn ceremony_not_found() -> Self {
        Self {
            code: "pairing_ceremony_not_found".into(),
            message: "That pairing ceremony is no longer active.".into(),
        }
    }

    pub(crate) fn watch_not_found() -> Self {
        Self {
            code: "runtime_watch_not_found".into(),
            message: "That runtime watch is no longer active.".into(),
        }
    }

    pub(crate) fn data_erase_failed() -> Self {
        Self {
            code: "data_erase_failed".into(),
            message: "CopyPaste could not delete all of its data.".into(),
        }
    }

    pub(crate) fn from_daemon(code: String, message: String) -> Self {
        Self { code, message }
    }
}

impl std::fmt::Display for RuntimeError {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(&self.message)
    }
}

impl std::error::Error for RuntimeError {}
