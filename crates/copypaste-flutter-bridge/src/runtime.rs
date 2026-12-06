//! App-owned daemon lifecycle for the desktop Flutter application.
//!
//! The application is explicit about its data directory. The manager rejects
//! the standalone CLI directory, removes endpoint and cloud overrides from the
//! child, and makes the daemon observe the app-parent pipe. Development and
//! production therefore use real platform adapters without sharing ambiguous
//! process or storage ownership with the standalone CLI.
//!
//! [`release`] hands an owned daemon its own lifetime before the app exits.
//! The endpoint is stable per data directory, so the next start finds that
//! daemon and stops it before spawning its own child: one daemon per data
//! directory, always owned by a running app.

use std::collections::HashMap;
use std::path::{Component, Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Mutex, OnceLock};

use crate::api::RuntimeError;

struct RunningRuntime {
    #[cfg(not(target_os = "android"))]
    socket_path: PathBuf,
    data_dir: PathBuf,
    #[allow(dead_code)]
    child: Child,
}

enum RuntimeSlot {
    Owned(RunningRuntime),
    #[cfg_attr(not(target_os = "linux"), allow(dead_code))]
    Attached {
        socket_path: PathBuf,
    },
}

static RUNTIME: OnceLock<Mutex<Option<RuntimeSlot>>> = OnceLock::new();
static WATCHES: OnceLock<Mutex<HashMap<u64, tokio::sync::watch::Sender<bool>>>> = OnceLock::new();
static NEXT_WATCH_ID: AtomicU64 = AtomicU64::new(1);

fn slot() -> &'static Mutex<Option<RuntimeSlot>> {
    RUNTIME.get_or_init(|| Mutex::new(None))
}

fn watches() -> &'static Mutex<HashMap<u64, tokio::sync::watch::Sender<bool>>> {
    WATCHES.get_or_init(|| Mutex::new(HashMap::new()))
}

pub(crate) fn allocate_watch() -> u64 {
    let id = NEXT_WATCH_ID.fetch_add(1, Ordering::Relaxed);
    watches()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .insert(id, tokio::sync::watch::channel(false).0);
    id
}

pub(crate) fn watch_stop_rx(id: u64) -> Result<tokio::sync::watch::Receiver<bool>, RuntimeError> {
    watches()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .get(&id)
        .map(tokio::sync::watch::Sender::subscribe)
        .ok_or_else(RuntimeError::watch_not_found)
}

pub(crate) fn cancel_watch(id: u64) {
    if let Some(sender) = watches()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .remove(&id)
    {
        let _ = sender.send(true);
    }
}

pub(crate) fn cancel_all_watches() {
    let active = std::mem::take(
        &mut *watches()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner()),
    );
    for sender in active.into_values() {
        let _ = sender.send(true);
    }
}

#[cfg(not(target_os = "android"))]
pub(crate) fn socket_path() -> Result<PathBuf, RuntimeError> {
    slot()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .as_ref()
        .map(|runtime| match runtime {
            RuntimeSlot::Owned(runtime) => runtime.socket_path.clone(),
            RuntimeSlot::Attached { socket_path } => socket_path.clone(),
        })
        .ok_or_else(RuntimeError::not_initialized)
}

/// The runtime endpoint, and the daemon process that must serve it when this
/// app started that daemon. An attached endpoint was chosen explicitly.
#[cfg(not(target_os = "android"))]
pub(crate) fn endpoint() -> Result<(PathBuf, Option<u32>), RuntimeError> {
    slot()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .as_ref()
        .map(|runtime| match runtime {
            RuntimeSlot::Owned(runtime) => (runtime.socket_path.clone(), Some(runtime.child.id())),
            RuntimeSlot::Attached { socket_path } => (socket_path.clone(), None),
        })
        .ok_or_else(RuntimeError::not_initialized)
}

pub(crate) fn desktop_endpoint() -> Result<String, RuntimeError> {
    #[cfg(target_os = "linux")]
    {
        let mut guard = slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        let Some(RuntimeSlot::Owned(runtime)) = guard.as_mut() else {
            return Err(RuntimeError::runtime_conflict());
        };
        if !matches!(runtime.child.try_wait(), Ok(None)) {
            return Err(RuntimeError::daemon_unreachable());
        }
        runtime
            .socket_path
            .to_str()
            .map(str::to_owned)
            .ok_or_else(RuntimeError::runtime_endpoint_invalid)
    }
    #[cfg(not(target_os = "linux"))]
    {
        Err(RuntimeError::runtime_attachment_unsupported())
    }
}

pub(crate) async fn attach(endpoint: String) -> Result<(), RuntimeError> {
    #[cfg(target_os = "linux")]
    {
        let socket_path = validate_attachment_endpoint(&endpoint)?;
        if slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .is_some()
        {
            return Err(RuntimeError::runtime_conflict());
        }
        let response =
            crate::client::request_at(&socket_path, copypaste_ipc::Method::Status).await?;
        if !matches!(
            response.data,
            Some(copypaste_ipc::ResponseData::Status(status))
                if status.protocol_version == copypaste_ipc::PROTOCOL_VERSION
        ) {
            return Err(RuntimeError::internal());
        }
        let mut guard = slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if guard.is_some() {
            return Err(RuntimeError::runtime_conflict());
        }
        *guard = Some(RuntimeSlot::Attached { socket_path });
        Ok(())
    }
    #[cfg(not(target_os = "linux"))]
    {
        let _ = endpoint;
        Err(RuntimeError::runtime_attachment_unsupported())
    }
}

pub(crate) async fn start(daemon_executable: String, data_dir: String) -> Result<(), RuntimeError> {
    if matches!(
        slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .as_ref(),
        Some(RuntimeSlot::Attached { .. })
    ) {
        return Err(RuntimeError::runtime_conflict());
    }
    let data_dir = validate_data_dir(&data_dir)?;
    crate::runtime_log::init(&data_dir);
    let socket_path = isolated_socket_path(&data_dir)?;
    let startup_log = open_startup_log(&data_dir)?;
    let mut startup_diagnostic = startup_log
        .try_clone()
        .map_err(|_| RuntimeError::daemon_start_failed())?;
    let exited_child = {
        let mut guard = slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        match guard.as_mut() {
            Some(RuntimeSlot::Owned(runtime)) => match runtime.child.try_wait() {
                Ok(None) => return Ok(()),
                Ok(Some(_)) | Err(_) => guard.take().and_then(|runtime| match runtime {
                    RuntimeSlot::Owned(runtime) => Some(runtime.child),
                    RuntimeSlot::Attached { .. } => None,
                }),
            },
            Some(RuntimeSlot::Attached { .. }) => return Err(RuntimeError::runtime_conflict()),
            None => None,
        }
    };
    if let Some(child) = exited_child {
        reap(child);
    }
    retire_released(&data_dir, &socket_path).await?;
    let ready = {
        let mut guard = slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if guard.is_some() {
            return Err(RuntimeError::runtime_conflict());
        }

        let mut command = Command::new(daemon_executable);
        #[cfg(windows)]
        {
            use std::os::windows::process::CommandExt;
            command.creation_flags(0x08000000); // CREATE_NO_WINDOW
        }
        let mut child = command
            .args([
                "--data-dir",
                data_dir.to_string_lossy().as_ref(),
                "--port",
                "0",
                "--foreground",
                "--app-parent",
            ])
            // Child startup must not inherit endpoint or cloud configuration
            // that could redirect the app-owned runtime.
            .env_remove("COPYPASTE_SOCKET")
            .env_remove("COPYPASTE_DATA_DIR")
            .env_remove("COPYPASTE_CLOUD_URL")
            .env_remove("COPYPASTE_CLOUD_ANON_KEY")
            .env("COPYPASTE_SOCKET", &socket_path)
            .stdin(Stdio::piped())
            .stdout(Stdio::piped())
            .stderr(startup_log)
            .spawn()
            .map_err(|error| {
                use std::io::Write as _;
                tracing::error!("daemon spawn failed: {}", error.kind());
                let _ = writeln!(startup_diagnostic, "spawn failed: {error}");
                RuntimeError::daemon_spawn_failed()
            })?;
        let Some(ready) = child.stdout.take() else {
            let _ = child.kill();
            reap(child);
            return Err(RuntimeError::daemon_start_failed());
        };
        *guard = Some(RuntimeSlot::Owned(RunningRuntime {
            #[cfg(not(target_os = "android"))]
            socket_path: socket_path.clone(),
            data_dir: data_dir.clone(),
            child,
        }));
        ready
    };

    // Keychain access on macOS is user-mediated and may legitimately take much
    // longer than an arbitrary startup deadline. The Flutter shell remains
    // available while this future waits for the daemon's readiness line; EOF
    // instead means the child exited or the application stopped it.
    let announced = tokio::task::spawn_blocking(move || read_ready_line(ready))
        .await
        .unwrap_or(false);
    if announced
        && copypaste_ipc::transport::connect(&socket_path)
            .await
            .is_ok()
    {
        adopt_log_level().await;
        return Ok(());
    }
    match owned_child_state() {
        OwnedChildState::Stopped => Err(RuntimeError::daemon_start_failed()),
        OwnedChildState::Running if announced => {
            append_startup_diagnostic(&data_dir, "endpoint", "not reachable after readiness");
            stop();
            Err(RuntimeError::daemon_start_failed())
        }
        OwnedChildState::Running => {
            append_startup_diagnostic(&data_dir, "child exited", "closed stdout before readiness");
            stop();
            Err(RuntimeError::daemon_exited_early())
        }
        OwnedChildState::Exited(status) => {
            append_startup_diagnostic(&data_dir, "child exited", status);
            stop();
            Err(RuntimeError::daemon_exited_early())
        }
    }
}

/// The app process follows the runtime's log level from its first event.
async fn adopt_log_level() {
    match crate::client::request(copypaste_ipc::Method::GetConfig).await {
        Ok(copypaste_ipc::Response {
            data: Some(copypaste_ipc::ResponseData::Config(applied)),
            ..
        }) => copypaste_runtime_log::set_level(applied.config.log_level),
        _ => tracing::warn!("could not read the log level from the runtime"),
    }
}

/// Blocks until the daemon's bounded readiness line or its stdout EOF.
fn read_ready_line(stdout: std::process::ChildStdout) -> bool {
    use std::io::{BufRead as _, Read as _};
    let limit = copypaste_ipc::APP_PARENT_READY_LINE.len() as u64 + 2;
    let mut line = String::new();
    std::io::BufReader::new(stdout.take(limit))
        .read_line(&mut line)
        .is_ok_and(|_| line.trim_end() == copypaste_ipc::APP_PARENT_READY_LINE)
}

/// Marks a daemon that [`release`] left running without an app parent.
const RELEASED_MARKER: &str = "daemon-released";
/// How long a retired daemon may take to stop listening.
const RETIRE_DEADLINE: std::time::Duration = std::time::Duration::from_secs(10);
const RETIRE_POLL: std::time::Duration = std::time::Duration::from_millis(100);

/// Makes this start the only daemon on `data_dir`. A daemon a previous app
/// process released is asked to stop; a daemon this process just stopped is
/// still draining. Either must stop listening before a new child can bind. A
/// live endpoint without the marker that does not stop belongs to another app
/// instance.
async fn retire_released(data_dir: &Path, socket_path: &Path) -> Result<(), RuntimeError> {
    let marker = data_dir.join(RELEASED_MARKER);
    if copypaste_ipc::transport::connect(socket_path).await.is_ok() {
        let released = marker.exists();
        #[cfg(not(target_os = "android"))]
        if released {
            let _ = crate::client::request_at(socket_path, copypaste_ipc::Method::Shutdown).await;
        }
        let deadline = tokio::time::Instant::now() + RETIRE_DEADLINE;
        while copypaste_ipc::transport::connect(socket_path).await.is_ok() {
            if tokio::time::Instant::now() >= deadline {
                append_startup_diagnostic(data_dir, "retire", "another daemon is still listening");
                return Err(if released {
                    RuntimeError::daemon_start_failed()
                } else {
                    RuntimeError::runtime_conflict()
                });
            }
            tokio::time::sleep(RETIRE_POLL).await;
        }
    }
    let _ = std::fs::remove_file(&marker);
    Ok(())
}

/// A macOS application-support path can exceed the Unix socket pathname limit.
/// Keep the endpoint in the app's private temporary directory while durable
/// history remains in the explicit application-support directory. The name is
/// a digest of the data directory so a released daemon stays discoverable.
fn isolated_socket_path(_data_dir: &Path) -> Result<PathBuf, RuntimeError> {
    #[cfg(unix)]
    {
        use sha2::{Digest as _, Sha256};
        use std::os::unix::ffi::OsStrExt;

        // Linux's temp dir is the shared /tmp; macOS's is already per-user.
        #[cfg(target_os = "linux")]
        let dir = std::env::var_os("XDG_RUNTIME_DIR")
            .map(PathBuf::from)
            .unwrap_or_else(|| _data_dir.to_path_buf());
        #[cfg(not(target_os = "linux"))]
        let dir = std::env::temp_dir();
        let digest = Sha256::digest(_data_dir.as_os_str().as_bytes());
        let path = dir.join(format!("cp-{}.sock", hex::encode(&digest[..8])));
        if path.as_os_str().as_bytes().len() >= 104 {
            return Err(RuntimeError::daemon_start_failed());
        }
        Ok(path)
    }
    #[cfg(not(unix))]
    {
        Ok(_data_dir.join("daemon.sock"))
    }
}

enum OwnedChildState {
    Running,
    Exited(String),
    Stopped,
}

fn owned_child_state() -> OwnedChildState {
    let mut guard = slot()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(RuntimeSlot::Owned(runtime)) = guard.as_mut() else {
        return OwnedChildState::Stopped;
    };
    match runtime.child.try_wait() {
        Ok(None) => OwnedChildState::Running,
        Ok(Some(status)) => OwnedChildState::Exited(status.to_string()),
        Err(_) => OwnedChildState::Exited("status unavailable".to_string()),
    }
}

fn append_startup_diagnostic(data_dir: &Path, stage: &str, detail: impl std::fmt::Display) {
    use std::io::Write as _;
    tracing::error!("daemon startup failed: {stage}: {detail}");
    if let Ok(mut file) = std::fs::OpenOptions::new()
        .append(true)
        .open(data_dir.join("daemon-startup.log"))
    {
        let _ = writeln!(file, "{stage}: {detail}");
    }
}

/// Captures only daemon startup diagnostics inside the isolated data directory.
/// Public bridge errors remain pathless.
fn open_startup_log(data_dir: &Path) -> Result<std::fs::File, RuntimeError> {
    std::fs::create_dir_all(data_dir).map_err(|_| RuntimeError::daemon_start_failed())?;
    let path = data_dir.join("daemon-startup.log");
    let file = std::fs::OpenOptions::new()
        .create(true)
        .truncate(true)
        .write(true)
        .open(&path)
        .map_err(|_| RuntimeError::daemon_start_failed())?;
    let _ = copypaste_fs::restrict_to_owner(&path);
    Ok(file)
}

pub(crate) fn stop() {
    cancel_all_watches();
    let child = slot()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
        .take()
        .and_then(|runtime| match runtime {
            RuntimeSlot::Owned(mut runtime) => Some({
                // Closing this pipe is the daemon's app-parent shutdown signal.
                // Take it before the child moves to the reaper so EOF is prompt.
                let _ = runtime.child.stdin.take();
                runtime.child
            }),
            RuntimeSlot::Attached { .. } => None,
        });
    if let Some(child) = child {
        reap(child);
    }
}

/// Lets the owned daemon outlive this app process.
///
/// The marker is written before the release byte, so a daemon that no longer
/// has a parent is always one the next [`start`] may retire.
pub(crate) fn release() -> Result<(), RuntimeError> {
    use std::io::Write as _;
    let mut guard = slot()
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner());
    let Some(RuntimeSlot::Owned(runtime)) = guard.as_mut() else {
        return Err(RuntimeError::not_initialized());
    };
    if !matches!(runtime.child.try_wait(), Ok(None)) {
        return Err(RuntimeError::daemon_unreachable());
    }
    let marker = runtime.data_dir.join(RELEASED_MARKER);
    std::fs::write(&marker, b"").map_err(|_| RuntimeError::internal())?;
    let released = runtime.child.stdin.take().is_some_and(|mut stdin| {
        stdin
            .write_all(&[copypaste_ipc::APP_PARENT_RELEASE_BYTE])
            .and_then(|()| stdin.flush())
            .is_ok()
    });
    if !released {
        let _ = std::fs::remove_file(&marker);
        drop(guard);
        stop();
        return Err(RuntimeError::daemon_unreachable());
    }
    cancel_all_watches();
    // Dropping a `Child` neither kills nor waits for it; the daemon now owns
    // its lifetime and the next start retires it.
    guard.take();
    Ok(())
}

/// How long the stopping daemon and the one-shot secret eraser may each take.
const ERASE_DEADLINE: std::time::Duration = std::time::Duration::from_secs(20);

/// Stops the owned daemon, deletes its data directory, and only then asks the
/// daemon executable to remove the device secret: the reverse order would
/// leave a history nobody can open.
pub(crate) async fn erase(daemon_executable: String) -> Result<(), RuntimeError> {
    let runtime = {
        let mut guard = slot()
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        match guard.take() {
            Some(RuntimeSlot::Owned(runtime)) => runtime,
            other => {
                *guard = other;
                return Err(RuntimeError::not_initialized());
            }
        }
    };
    cancel_all_watches();
    let RunningRuntime {
        #[cfg(not(target_os = "android"))]
        socket_path,
        data_dir,
        mut child,
    } = runtime;
    // Closing the app-parent pipe is the daemon's shutdown signal.
    drop(child.stdin.take());
    wait_bounded(child).await?;
    #[cfg(not(target_os = "android"))]
    if copypaste_ipc::transport::connect(&socket_path)
        .await
        .is_ok()
    {
        return Err(RuntimeError::runtime_conflict());
    }

    let removal = {
        let data_dir = data_dir.clone();
        tokio::task::spawn_blocking(move || std::fs::remove_dir_all(data_dir)).await
    };
    match removal {
        Ok(Ok(())) => {}
        Ok(Err(error)) if error.kind() == std::io::ErrorKind::NotFound => {}
        _ => return Err(RuntimeError::data_erase_failed()),
    }

    let mut command = Command::new(daemon_executable);
    #[cfg(windows)]
    {
        use std::os::windows::process::CommandExt;
        command.creation_flags(0x08000000); // CREATE_NO_WINDOW
    }
    let eraser = command
        .arg(copypaste_ipc::ERASE_DEVICE_SECRET_ARGUMENT)
        .arg(&data_dir)
        .env_remove("COPYPASTE_SOCKET")
        .env_remove("COPYPASTE_DATA_DIR")
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .map_err(|_| RuntimeError::daemon_spawn_failed())?;
    match wait_bounded(eraser).await? {
        status if status.success() => Ok(()),
        _ => Err(RuntimeError::data_erase_failed()),
    }
}

/// Waits for `child` to exit, killing it once [`ERASE_DEADLINE`] passes.
async fn wait_bounded(mut child: Child) -> Result<std::process::ExitStatus, RuntimeError> {
    let deadline = tokio::time::Instant::now() + ERASE_DEADLINE;
    loop {
        if let Some(status) = child.try_wait().map_err(|_| RuntimeError::internal())? {
            return Ok(status);
        }
        if tokio::time::Instant::now() >= deadline {
            let _ = child.kill();
            reap(child);
            return Err(RuntimeError::data_erase_failed());
        }
        tokio::time::sleep(RETIRE_POLL).await;
    }
}

/// Waits for an owned daemon after its app-parent pipe closes.
///
/// `Child::drop` does not reap a process. Use Tokio when the bridge is running
/// under FRB and a plain thread only for synchronous test/process teardown.
fn reap(mut child: Child) {
    let wait = move || {
        let _ = child.wait();
    };
    if let Ok(handle) = tokio::runtime::Handle::try_current() {
        handle.spawn_blocking(wait);
    } else {
        let _ = std::thread::Builder::new()
            .name("copypaste-daemon-reaper".into())
            .spawn(wait);
    }
}

fn validate_data_dir(value: &str) -> Result<PathBuf, RuntimeError> {
    validate_data_dir_against(value, &copypaste_ipc::data_dir())
}

#[cfg(target_os = "linux")]
fn validate_attachment_endpoint(value: &str) -> Result<PathBuf, RuntimeError> {
    use std::os::unix::fs::{FileTypeExt, MetadataExt, PermissionsExt};

    let path = PathBuf::from(value);
    if value.trim().is_empty() || !path.is_absolute() {
        return Err(RuntimeError::runtime_endpoint_invalid());
    }
    let metadata =
        std::fs::symlink_metadata(&path).map_err(|_| RuntimeError::runtime_endpoint_invalid())?;
    let mode = metadata.permissions().mode() & 0o777;
    let owner = std::fs::metadata("/proc/self")
        .map_err(|_| RuntimeError::runtime_endpoint_invalid())?
        .uid();
    (metadata.file_type().is_socket()
        && !metadata.file_type().is_symlink()
        && mode == 0o600
        && metadata.uid() == owner)
        .then_some(path)
        .ok_or_else(RuntimeError::runtime_endpoint_invalid)
}

fn validate_data_dir_against(value: &str, production: &Path) -> Result<PathBuf, RuntimeError> {
    if value.trim().is_empty() {
        return Err(RuntimeError::unsafe_data_directory());
    }
    let path = canonical_target(Path::new(value))?;
    is_isolated_from(&path, &canonical_target(production)?)
        .then_some(path)
        .ok_or_else(RuntimeError::unsafe_data_directory)
}

/// Resolves aliases for an existing directory and for a not-yet-created child.
///
/// The latter case canonicalizes the nearest existing parent and only then
/// appends ordinary path components, so `..` and a symlink parent cannot name
/// the retained production directory indirectly.
fn canonical_target(path: &Path) -> Result<PathBuf, RuntimeError> {
    let mut candidate = if path.is_absolute() {
        path.to_path_buf()
    } else {
        std::env::current_dir()
            .map_err(|_| RuntimeError::unsafe_data_directory())?
            .join(path)
    };
    let mut suffix = Vec::new();
    loop {
        match std::fs::canonicalize(&candidate) {
            Ok(mut canonical) => {
                for component in suffix.iter().rev() {
                    match Path::new(component).components().next() {
                        Some(Component::ParentDir) => {
                            if !canonical.pop() {
                                return Err(RuntimeError::unsafe_data_directory());
                            }
                        }
                        Some(Component::CurDir) => {}
                        Some(Component::Normal(name)) => canonical.push(name),
                        Some(Component::RootDir | Component::Prefix(_)) | None => {
                            return Err(RuntimeError::unsafe_data_directory())
                        }
                    }
                }
                return Ok(canonical);
            }
            Err(_) => {
                let Some(name) = candidate.file_name() else {
                    return Err(RuntimeError::unsafe_data_directory());
                };
                suffix.push(name.to_os_string());
                if !candidate.pop() {
                    return Err(RuntimeError::unsafe_data_directory());
                }
            }
        }
    }
}

fn is_isolated_from(candidate: &Path, production: &Path) -> bool {
    candidate != production && !candidate.starts_with(production)
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use super::*;

    static TEST_RUNTIME_SERIAL: OnceLock<tokio::sync::Mutex<()>> = OnceLock::new();

    async fn runtime_test_guard() -> tokio::sync::MutexGuard<'static, ()> {
        TEST_RUNTIME_SERIAL
            .get_or_init(|| tokio::sync::Mutex::new(()))
            .lock()
            .await
    }

    #[cfg(unix)]
    #[test]
    fn socket_endpoint_is_stable_per_data_directory() {
        let first = isolated_socket_path(Path::new("/data/runtime")).expect("endpoint");
        assert_eq!(
            first,
            isolated_socket_path(Path::new("/data/runtime")).expect("endpoint")
        );
        assert_ne!(
            first,
            isolated_socket_path(Path::new("/data/development-runtime")).expect("endpoint")
        );
    }

    #[tokio::test]
    async fn retiring_without_a_live_daemon_clears_a_stale_release_marker() {
        let directory = tempfile::tempdir().expect("data directory");
        let marker = directory.path().join(RELEASED_MARKER);
        std::fs::write(&marker, b"").expect("marker");

        retire_released(directory.path(), &directory.path().join("absent.sock"))
            .await
            .expect("nothing to retire");

        assert!(!marker.exists());
    }

    #[cfg(unix)]
    #[tokio::test]
    async fn erasing_stops_the_daemon_and_deletes_history_before_the_secret() {
        use std::os::unix::fs::PermissionsExt;

        let _guard = runtime_test_guard().await;
        let root = tempfile::tempdir().expect("root");
        let data_dir = root.path().join("runtime");
        std::fs::create_dir(&data_dir).expect("data directory");
        std::fs::write(data_dir.join("copypaste-v2.db"), b"history").expect("history");
        let eraser = root.path().join("daemon");
        let invocation = root.path().join("invocation");
        std::fs::write(
            &eraser,
            format!(
                "#!/bin/sh\ntest -e \"$2\" && exit 9\necho \"$1 $2\" > '{}'\n",
                invocation.display()
            ),
        )
        .expect("eraser");
        std::fs::set_permissions(&eraser, std::fs::Permissions::from_mode(0o700)).expect("mode");
        let daemon = Command::new("/bin/sh")
            .args(["-c", "cat >/dev/null"])
            .stdin(Stdio::piped())
            .spawn()
            .expect("daemon");
        *slot().lock().unwrap() = Some(RuntimeSlot::Owned(RunningRuntime {
            socket_path: root.path().join("absent.sock"),
            data_dir: data_dir.clone(),
            child: daemon,
        }));

        erase(eraser.display().to_string()).await.expect("erased");

        assert!(!data_dir.exists());
        assert_eq!(
            std::fs::read_to_string(invocation).expect("eraser ran"),
            format!("--erase-device-secret {}\n", data_dir.display())
        );
        assert!(slot().lock().unwrap().is_none());
    }

    #[cfg(target_os = "linux")]
    #[derive(Clone, Copy)]
    enum AttachmentReply {
        Status { protocol_version: u32 },
        Empty,
    }

    #[cfg(target_os = "linux")]
    async fn attached_status_server(
        reply: AttachmentReply,
        mode: u32,
    ) -> (tempfile::TempDir, PathBuf, tokio::task::JoinHandle<()>) {
        use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};

        let directory = tempfile::tempdir().expect("endpoint directory");
        let endpoint = directory.path().join("runtime.sock");
        let listener = tokio::net::UnixListener::bind(&endpoint).expect("endpoint listener");
        use std::os::unix::fs::PermissionsExt;
        std::fs::set_permissions(&endpoint, std::fs::Permissions::from_mode(mode))
            .expect("endpoint permissions");
        let server = tokio::spawn(async move {
            loop {
                let Ok((stream, _)) = listener.accept().await else {
                    return;
                };
                let (reader, mut writer) = stream.into_split();
                let mut reader = BufReader::new(reader);
                let mut line = String::new();
                if reader
                    .read_line(&mut line)
                    .await
                    .ok()
                    .filter(|read| *read > 0)
                    .is_none()
                {
                    continue;
                }
                let Ok(request) = serde_json::from_str::<copypaste_ipc::Request>(&line) else {
                    continue;
                };
                let data = match reply {
                    AttachmentReply::Status { protocol_version } => {
                        copypaste_ipc::ResponseData::Status(copypaste_ipc::StatusData {
                            runtime_watch: false,
                            capture_watch: false,
                            capture_revision: 0,
                            platform_capabilities: Default::default(),
                            sync_status: Default::default(),
                            device_name: "Attached runtime".into(),
                            device_id: None,
                            version: "test".into(),
                            protocol_version,
                            listen_addr: None,
                            device_details: None,
                            item_count: 0,
                            capture_running: true,
                            clipboard_available: true,
                            clipboard_backend: "test".into(),
                            private_mode: false,
                            private_mode_epoch: 0,
                            counters: Default::default(),
                            settings_health: None,
                        })
                    }
                    AttachmentReply::Empty => copypaste_ipc::ResponseData::Empty {},
                };
                let response = copypaste_ipc::Response::ok(request.id, data);
                let Ok(line) = serde_json::to_string(&response) else {
                    continue;
                };
                let _ = writer.write_all(format!("{line}\n").as_bytes()).await;
            }
        });
        (directory, endpoint, server)
    }

    #[test]
    fn production_data_directory_is_rejected() {
        let production = copypaste_ipc::data_dir();
        let error = validate_data_dir(production.to_string_lossy().as_ref()).unwrap_err();
        assert_eq!(error.code, "unsafe_data_directory");
    }

    #[test]
    fn isolated_socket_is_inside_the_explicit_directory() {
        let dir = tempfile::tempdir().unwrap();
        let isolated = validate_data_dir(dir.path().to_string_lossy().as_ref()).unwrap();
        assert_eq!(
            isolated.join("daemon.sock"),
            canonical_target(dir.path()).unwrap().join("daemon.sock")
        );
    }

    #[test]
    fn parent_segment_alias_of_production_is_rejected() {
        let root = tempfile::tempdir().unwrap();
        let production = root.path().join("production");
        std::fs::create_dir(&production).unwrap();
        let alias = root.path().join("other").join("..").join("production");
        assert!(matches!(
            validate_data_dir_against(alias.to_string_lossy().as_ref(), &production),
            Err(error) if error.code == "unsafe_data_directory"
        ));
    }

    #[cfg(unix)]
    #[test]
    fn symlink_alias_of_production_is_rejected() {
        let root = tempfile::tempdir().unwrap();
        let production = root.path().join("production");
        std::fs::create_dir(&production).unwrap();
        let alias = root.path().join("alias");
        std::os::unix::fs::symlink(&production, &alias).unwrap();
        assert!(matches!(
            validate_data_dir_against(alias.to_string_lossy().as_ref(), &production),
            Err(error) if error.code == "unsafe_data_directory"
        ));
    }

    #[tokio::test]
    async fn cancelling_one_quiet_watch_keeps_another_active() {
        let _guard = runtime_test_guard().await;
        let first = allocate_watch();
        let second = allocate_watch();
        let mut first_cancelled = watch_stop_rx(first).unwrap();
        let mut second_cancelled = watch_stop_rx(second).unwrap();
        let waiting = tokio::spawn(async move {
            first_cancelled
                .changed()
                .await
                .expect("watch sender stays available");
        });
        tokio::task::yield_now().await;
        cancel_watch(first);
        tokio::time::timeout(Duration::from_secs(1), waiting)
            .await
            .expect("first quiet watch cancellation returns")
            .expect("watch task does not panic");
        assert!(
            tokio::time::timeout(Duration::from_millis(20), second_cancelled.changed())
                .await
                .is_err(),
            "cancelling one watch must not stop another"
        );
        cancel_watch(second);
    }

    #[tokio::test]
    async fn isolated_test_child_uses_the_explicit_fake_clipboard_build() {
        let _guard = runtime_test_guard().await;
        let Ok(daemon) = std::env::var("COPYPASTE_TEST_DAEMON_BIN") else {
            return;
        };
        let dir = tempfile::tempdir().unwrap();
        start(daemon, dir.path().to_string_lossy().into_owned())
            .await
            .expect("the isolated daemon starts");
        let response = crate::client::request(copypaste_ipc::Method::Status)
            .await
            .expect("the isolated daemon answers status");
        let Some(copypaste_ipc::ResponseData::Status(status)) = response.data else {
            panic!("the runtime returned a status payload");
        };
        assert!(
            status.clipboard_backend.starts_with("fake"),
            "the test daemon must use its explicit fake-clipboard feature"
        );
        #[cfg(target_os = "linux")]
        assert_eq!(
            desktop_endpoint().expect("owned endpoint"),
            socket_path()
                .expect("owned socket")
                .to_string_lossy()
                .as_ref()
        );
        #[cfg(target_os = "linux")]
        {
            let conflict = attach(
                socket_path()
                    .expect("owned socket")
                    .to_string_lossy()
                    .into_owned(),
            )
            .await
            .expect_err("attachment must not replace an owned runtime");
            assert_eq!(conflict.code, "runtime_conflict");
        }
        stop();
    }

    #[cfg(target_os = "linux")]
    #[tokio::test]
    async fn attaching_an_explicit_endpoint_serves_queries_and_detaches_without_stopping_owner() {
        let _guard = runtime_test_guard().await;
        stop();
        let (_directory, endpoint, server) = attached_status_server(
            AttachmentReply::Status {
                protocol_version: copypaste_ipc::PROTOCOL_VERSION,
            },
            0o600,
        )
        .await;
        attach(endpoint.to_string_lossy().into_owned())
            .await
            .expect("attach explicit endpoint");
        let response = crate::client::request(copypaste_ipc::Method::Status)
            .await
            .expect("attached status query");
        assert!(matches!(
            response.data,
            Some(copypaste_ipc::ResponseData::Status(_))
        ));
        assert!(
            desktop_endpoint().is_err(),
            "attached endpoint is not owned"
        );

        stop();
        let response = crate::client::request_at(&endpoint, copypaste_ipc::Method::Status)
            .await
            .expect("owner remains reachable after detach");
        assert!(matches!(
            response.data,
            Some(copypaste_ipc::ResponseData::Status(_))
        ));
        server.abort();
    }

    #[cfg(target_os = "linux")]
    #[tokio::test]
    async fn attachment_rejects_invalid_and_conflicting_endpoints() {
        let _guard = runtime_test_guard().await;
        stop();
        let directory = tempfile::tempdir().expect("endpoint directory");
        let relative = attach("runtime.sock".into())
            .await
            .expect_err("relative endpoint must be rejected");
        assert_eq!(relative.code, "runtime_endpoint_invalid");
        assert!(socket_path().is_err(), "relative rejection must not attach");
        let missing = attach(
            directory
                .path()
                .join("missing.sock")
                .to_string_lossy()
                .into_owned(),
        )
        .await
        .expect_err("missing endpoint must be rejected");
        assert_eq!(missing.code, "runtime_endpoint_invalid");
        assert!(socket_path().is_err(), "missing rejection must not attach");
        let regular = directory.path().join("not-a-socket");
        std::fs::write(&regular, "not a socket").expect("regular endpoint fixture");
        let invalid = attach(regular.to_string_lossy().into_owned())
            .await
            .expect_err("regular path must be rejected");
        assert_eq!(invalid.code, "runtime_endpoint_invalid");
        assert!(
            socket_path().is_err(),
            "regular-file rejection must not attach"
        );

        let (private_directory, private_endpoint, private_server) = attached_status_server(
            AttachmentReply::Status {
                protocol_version: copypaste_ipc::PROTOCOL_VERSION,
            },
            0o600,
        )
        .await;
        let symlink = directory.path().join("endpoint-link");
        std::os::unix::fs::symlink(&private_endpoint, &symlink).expect("endpoint symlink");
        let linked = attach(symlink.to_string_lossy().into_owned())
            .await
            .expect_err("symlink endpoint must be rejected");
        assert_eq!(linked.code, "runtime_endpoint_invalid");
        assert!(socket_path().is_err(), "symlink rejection must not attach");
        private_server.abort();
        drop(private_directory);

        let (_public_directory, public_endpoint, public_server) = attached_status_server(
            AttachmentReply::Status {
                protocol_version: copypaste_ipc::PROTOCOL_VERSION,
            },
            0o644,
        )
        .await;
        let public = attach(public_endpoint.to_string_lossy().into_owned())
            .await
            .expect_err("nonprivate endpoint must be rejected");
        assert_eq!(public.code, "runtime_endpoint_invalid");
        assert!(socket_path().is_err(), "mode rejection must not attach");
        public_server.abort();

        let (_wrong_version_directory, wrong_version_endpoint, wrong_version_server) =
            attached_status_server(
                AttachmentReply::Status {
                    protocol_version: copypaste_ipc::PROTOCOL_VERSION + 1,
                },
                0o600,
            )
            .await;
        let wrong_version = attach(wrong_version_endpoint.to_string_lossy().into_owned())
            .await
            .expect_err("wrong protocol endpoint must be rejected");
        assert_eq!(wrong_version.code, "runtime_internal");
        assert!(socket_path().is_err(), "protocol rejection must not attach");
        wrong_version_server.abort();

        let (_wrong_shape_directory, wrong_shape_endpoint, wrong_shape_server) =
            attached_status_server(AttachmentReply::Empty, 0o600).await;
        let wrong_shape = attach(wrong_shape_endpoint.to_string_lossy().into_owned())
            .await
            .expect_err("wrong response endpoint must be rejected");
        assert_eq!(wrong_shape.code, "runtime_internal");
        assert!(socket_path().is_err(), "response rejection must not attach");
        wrong_shape_server.abort();

        let closed_endpoint = directory.path().join("closed.sock");
        let closed_listener =
            tokio::net::UnixListener::bind(&closed_endpoint).expect("closed socket");
        use std::os::unix::fs::PermissionsExt;
        std::fs::set_permissions(&closed_endpoint, std::fs::Permissions::from_mode(0o600))
            .expect("closed socket permissions");
        drop(closed_listener);
        let closed = attach(closed_endpoint.to_string_lossy().into_owned())
            .await
            .expect_err("closed endpoint must be unreachable");
        assert_eq!(closed.code, "daemon_unreachable");
        assert!(socket_path().is_err(), "closed endpoint must not attach");

        let (_owner_directory, endpoint, server) = attached_status_server(
            AttachmentReply::Status {
                protocol_version: copypaste_ipc::PROTOCOL_VERSION,
            },
            0o600,
        )
        .await;
        attach(endpoint.to_string_lossy().into_owned())
            .await
            .expect("first attachment");
        let conflict = attach(endpoint.to_string_lossy().into_owned())
            .await
            .expect_err("second attachment must conflict");
        assert_eq!(conflict.code, "runtime_conflict");
        let start_conflict = start(
            "unused".into(),
            directory.path().to_string_lossy().into_owned(),
        )
        .await
        .expect_err("owned start must not replace attachment");
        assert_eq!(start_conflict.code, "runtime_conflict");
        stop();
        server.abort();
    }

    #[tokio::test]
    async fn stopping_and_restarting_releases_the_owned_test_daemon() {
        let _guard = runtime_test_guard().await;
        let Ok(daemon) = std::env::var("COPYPASTE_TEST_DAEMON_BIN") else {
            return;
        };
        let dir = tempfile::tempdir().unwrap();
        let data_dir = dir.path().to_string_lossy().into_owned();
        start(daemon.clone(), data_dir.clone()).await.unwrap();
        // A live owned daemon is reused rather than duplicated.
        start(daemon.clone(), data_dir.clone()).await.unwrap();
        stop();
        for _ in 0..40 {
            if socket_path().is_err() {
                break;
            }
            tokio::time::sleep(Duration::from_millis(25)).await;
        }
        assert!(
            socket_path().is_err(),
            "stop removes the owned runtime slot"
        );
        start(daemon, data_dir).await.unwrap();
        stop();
    }

    #[tokio::test]
    async fn a_released_daemon_outlives_its_owner_until_the_next_start_retires_it() {
        let _guard = runtime_test_guard().await;
        let Ok(daemon) = std::env::var("COPYPASTE_TEST_DAEMON_BIN") else {
            return;
        };
        let dir = tempfile::tempdir().unwrap();
        let data_dir = dir.path().to_string_lossy().into_owned();
        let marker = dir.path().join(RELEASED_MARKER);
        start(daemon.clone(), data_dir.clone()).await.unwrap();
        let endpoint = socket_path().expect("owned endpoint");

        release().expect("the owned daemon is released");

        assert!(socket_path().is_err(), "release clears the owned slot");
        assert!(marker.exists());
        // The lifeline is closed; a daemon that missed the release would exit.
        tokio::time::sleep(Duration::from_millis(500)).await;
        assert!(copypaste_ipc::transport::connect(&endpoint).await.is_ok());

        // The next start replaces it: the new child can only bind once the
        // released daemon has stopped listening on the same endpoint.
        start(daemon, data_dir)
            .await
            .expect("the released daemon is retired");
        assert!(!marker.exists());
        crate::client::request(copypaste_ipc::Method::Status)
            .await
            .expect("the new owned daemon answers");
        stop();
    }
}
