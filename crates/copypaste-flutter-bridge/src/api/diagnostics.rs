//! Runtime diagnostics: a paged view of the redacted app and daemon logs, and
//! the bounded support export. Android has no daemon, so it lists the app only.

use std::io::Write as _;
use std::path::{Path, PathBuf};

use copypaste_runtime_log::{LogLevel, Process, RuntimeEvent, RuntimeLogQuery};

use super::RuntimeError;

const INCLUDES_DAEMON: bool = cfg!(not(target_os = "android"));

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DiagnosticLevel {
    Error,
    Warn,
    Info,
    Debug,
    Trace,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DiagnosticProcess {
    App,
    Daemon,
}

#[derive(Debug, Clone)]
pub struct DiagnosticEvent {
    pub timestamp_ms: i64,
    pub level: DiagnosticLevel,
    pub process: DiagnosticProcess,
    pub target: String,
    pub message: String,
}

/// App-side events recorded in the runtime log. A fixed set, never free text,
/// so only these literal messages can reach the log from Dart.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AppLogEvent {
    UpdateCheckStarted,
    UpdateUpToDate,
    UpdateAvailable,
    UpdateUnavailable,
    UpdateDownloading,
    UpdateInstalling,
    UpdateRestartRequired,
    UpdateFailed,
}

pub fn record_app_event(event: AppLogEvent) {
    match event {
        AppLogEvent::UpdateCheckStarted => tracing::debug!("update check started"),
        AppLogEvent::UpdateUpToDate => tracing::info!("update check: up to date"),
        AppLogEvent::UpdateAvailable => tracing::info!("update check: an update is available"),
        AppLogEvent::UpdateUnavailable => {
            tracing::info!("update check: updates are unavailable on this installation");
        }
        AppLogEvent::UpdateDownloading => tracing::info!("update download started"),
        AppLogEvent::UpdateInstalling => tracing::info!("update install started"),
        AppLogEvent::UpdateRestartRequired => tracing::info!("update installed; restart required"),
        AppLogEvent::UpdateFailed => tracing::warn!("update check or install failed"),
    }
}

/// Where Dart caught an error that nothing else handled.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DartErrorSite {
    /// `FlutterError.onError`: build, layout, paint and gesture callbacks.
    Framework,
    /// `PlatformDispatcher.onError`: errors no zone or callback handled.
    PlatformDispatcher,
}

/// The class of an uncaught Dart error. Its message, stack and any value it
/// carries stay in Dart: logs are exported for support, and those can hold
/// clip content or paths.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DartErrorType {
    FlutterError,
    AssertionError,
    TypeError,
    RangeError,
    ArgumentError,
    StateError,
    UnsupportedError,
    NoSuchMethodError,
    ConcurrentModificationError,
    /// A failure this bridge returned or a Rust panic.
    BridgeError,
    FormatException,
    TimeoutException,
    PlatformException,
    IoException,
    OtherError,
    OtherException,
    /// A thrown value that is neither an `Error` nor an `Exception`.
    Other,
}

impl DartErrorType {
    fn name(self) -> &'static str {
        match self {
            Self::FlutterError => "FlutterError",
            Self::AssertionError => "AssertionError",
            Self::TypeError => "TypeError",
            Self::RangeError => "RangeError",
            Self::ArgumentError => "ArgumentError",
            Self::StateError => "StateError",
            Self::UnsupportedError => "UnsupportedError",
            Self::NoSuchMethodError => "NoSuchMethodError",
            Self::ConcurrentModificationError => "ConcurrentModificationError",
            Self::BridgeError => "bridge error",
            Self::FormatException => "FormatException",
            Self::TimeoutException => "TimeoutException",
            Self::PlatformException => "PlatformException",
            Self::IoException => "IOException",
            Self::OtherError => "other Error",
            Self::OtherException => "other Exception",
            Self::Other => "non-error value",
        }
    }
}

impl DartErrorSite {
    fn name(self) -> &'static str {
        match self {
            Self::Framework => "a framework callback",
            Self::PlatformDispatcher => "the platform dispatcher",
        }
    }
}

/// Records an uncaught Dart error by its class and handler only, so the line
/// is one of a fixed set like the [`AppLogEvent`] messages.
pub fn record_dart_error(error_type: DartErrorType, site: DartErrorSite) {
    tracing::error!("uncaught Dart {} in {}", error_type.name(), site.name());
}

/// One page, newest first. `next_cursor` is opaque and `None` at the end.
#[derive(Debug, Clone)]
pub struct DiagnosticPage {
    pub events: Vec<DiagnosticEvent>,
    pub next_cursor: Option<String>,
}

/// Reads one bounded page; a filter change must restart from `cursor: None`.
pub async fn diagnostic_events(
    cursor: Option<String>,
    level: Option<DiagnosticLevel>,
    process: Option<DiagnosticProcess>,
    query: Option<String>,
    limit: u32,
) -> Result<DiagnosticPage, RuntimeError> {
    let dir = log_dir()?;
    let query = RuntimeLogQuery {
        cursor,
        level: level.map(log_level),
        process: process.map(log_process),
        query,
        limit: limit as usize,
    };
    let page = tokio::task::spawn_blocking(move || {
        copypaste_runtime_log::list(&dir, &query, INCLUDES_DAEMON)
    })
    .await
    .map_err(|_| RuntimeError::internal())?
    .map_err(|_| unavailable())?;
    Ok(DiagnosticPage {
        events: page.events.into_iter().map(event).collect(),
        next_cursor: page.next_cursor,
    })
}

/// Writes the bounded, redacted support text to `path`, replacing it whole.
pub async fn export_diagnostics(path: String) -> Result<(), RuntimeError> {
    let dir = log_dir()?;
    tokio::task::spawn_blocking(move || write_export(&dir, Path::new(&path)))
        .await
        .map_err(|_| RuntimeError::internal())?
        .map_err(|_| RuntimeError {
            code: "diagnostics_export_failed".into(),
            message: "The diagnostics could not be saved.".into(),
        })
}

fn write_export(dir: &Path, path: &Path) -> std::io::Result<()> {
    let mut file = copypaste_fs::PendingFile::create(path)?;
    writeln!(
        file,
        "CopyPaste {} diagnostics ({} {})",
        env!("CARGO_PKG_VERSION"),
        std::env::consts::OS,
        std::env::consts::ARCH
    )?;
    let mut processes = vec![Process::App];
    if INCLUDES_DAEMON {
        processes.push(Process::Daemon);
    }
    for process in processes {
        let name = match process {
            Process::App => "app",
            Process::Daemon => "daemon",
        };
        writeln!(file, "\n== {name} ==")?;
        copypaste_runtime_log::export(dir, process, &mut file)?;
    }
    file.publish()
}

fn log_dir() -> Result<PathBuf, RuntimeError> {
    crate::runtime_log::dir()
        .map(Path::to_path_buf)
        .ok_or_else(unavailable)
}

fn unavailable() -> RuntimeError {
    RuntimeError {
        code: "diagnostics_unavailable".into(),
        message: "Diagnostics are unavailable.".into(),
    }
}

fn event(event: RuntimeEvent) -> DiagnosticEvent {
    DiagnosticEvent {
        timestamp_ms: i64::try_from(event.timestamp_ms).unwrap_or(i64::MAX),
        level: match event.level {
            LogLevel::Error => DiagnosticLevel::Error,
            LogLevel::Warn => DiagnosticLevel::Warn,
            LogLevel::Info => DiagnosticLevel::Info,
            LogLevel::Debug => DiagnosticLevel::Debug,
            LogLevel::Trace => DiagnosticLevel::Trace,
        },
        process: match event.process {
            Process::App => DiagnosticProcess::App,
            Process::Daemon => DiagnosticProcess::Daemon,
        },
        target: event.target,
        message: event.message,
    }
}

fn log_level(level: DiagnosticLevel) -> LogLevel {
    match level {
        DiagnosticLevel::Error => LogLevel::Error,
        DiagnosticLevel::Warn => LogLevel::Warn,
        DiagnosticLevel::Info => LogLevel::Info,
        DiagnosticLevel::Debug => LogLevel::Debug,
        DiagnosticLevel::Trace => LogLevel::Trace,
    }
}

fn log_process(process: DiagnosticProcess) -> Process {
    match process {
        DiagnosticProcess::App => Process::App,
        DiagnosticProcess::Daemon => Process::Daemon,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn export_writes_both_redacted_sections_and_skips_unrelated_files() {
        let dir = tempfile::tempdir().unwrap();
        std::fs::write(
            dir.path().join("app.2026-11-15.000001.log"),
            "100 INFO copypaste::ui: opened /Users/alice/notes.txt\n",
        )
        .unwrap();
        std::fs::write(
            dir.path().join("daemon.2026-11-15.000001.log"),
            "200 WARN copypaste::sync: peer unreachable\n",
        )
        .unwrap();
        std::fs::write(dir.path().join("daemon-startup.log"), "raw stderr").unwrap();
        let out = dir.path().join("support.txt");

        write_export(dir.path(), &out).unwrap();

        let text = std::fs::read_to_string(out).unwrap();
        assert!(text.starts_with("CopyPaste "));
        assert!(text.contains("== app ==\n100 INFO copypaste::ui: opened <path>"));
        assert!(!text.contains("alice"));
        assert!(!text.contains("raw stderr"));
        assert_eq!(text.contains("peer unreachable"), INCLUDES_DAEMON);
    }

    const DART_ERROR_TYPES: [DartErrorType; 17] = [
        DartErrorType::FlutterError,
        DartErrorType::AssertionError,
        DartErrorType::TypeError,
        DartErrorType::RangeError,
        DartErrorType::ArgumentError,
        DartErrorType::StateError,
        DartErrorType::UnsupportedError,
        DartErrorType::NoSuchMethodError,
        DartErrorType::ConcurrentModificationError,
        DartErrorType::BridgeError,
        DartErrorType::FormatException,
        DartErrorType::TimeoutException,
        DartErrorType::PlatformException,
        DartErrorType::IoException,
        DartErrorType::OtherError,
        DartErrorType::OtherException,
        DartErrorType::Other,
    ];

    /// The message column of each line the production formatter wrote.
    fn logged_messages(record: impl FnOnce()) -> Vec<String> {
        let ((), log) = copypaste_runtime_log::test_support::capture(record);
        log.lines()
            .map(|line| {
                let mut columns = line.splitn(4, ' ');
                let (_, level, target) = (columns.next(), columns.next(), columns.next());
                assert_eq!(level, Some("ERROR"), "{line}");
                assert_eq!(target, Some("copypaste_flutter_bridge::api::diagnostics:"));
                columns.next().unwrap_or_default().to_owned()
            })
            .collect()
    }

    #[test]
    fn a_dart_error_line_names_only_its_class_and_handler() {
        let messages = logged_messages(|| {
            record_dart_error(DartErrorType::TypeError, DartErrorSite::Framework);
            record_dart_error(DartErrorType::Other, DartErrorSite::PlatformDispatcher);
        });

        assert_eq!(
            messages,
            [
                "uncaught Dart TypeError in a framework callback",
                "uncaught Dart non-error value in the platform dispatcher",
            ]
        );
    }

    #[test]
    fn every_dart_error_line_is_a_fixed_phrase_the_scrubber_keeps() {
        for site in [DartErrorSite::Framework, DartErrorSite::PlatformDispatcher] {
            for error_type in DART_ERROR_TYPES {
                let messages = logged_messages(|| record_dart_error(error_type, site));
                // The formatter scrubs paths, so an unchanged line passed it.
                let expected = format!("uncaught Dart {} in {}", error_type.name(), site.name());
                assert_eq!(messages, [expected.as_str()]);
            }
        }
    }
}
