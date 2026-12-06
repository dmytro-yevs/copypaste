//! Starting up and shutting down: what `main` does around the work itself.

use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::OnceLock;

use crate::server;
use anyhow::Context;
use tokio::sync::watch;
use tracing::{info, warn};

/// `canonical`'s filename, under `dir`. What `--data-dir` relocates.
///
/// The names come from `copypaste_ipc` rather than literals here: a second
/// definition is a second thing to keep in step. The fallback is unreachable —
/// both resolvers end in a filename — and keeps the real path rather than
/// opening a directory.
pub fn relocate(canonical: &std::path::Path, dir: &std::path::Path) -> PathBuf {
    canonical
        .file_name()
        .map_or_else(|| canonical.to_path_buf(), |name| dir.join(name))
}
/// The command-line tool installed beside this daemon, which modules name in
/// their setup text. `None` inside an AppImage, whose mount point changes on
/// every launch.
pub fn bundled_cli() -> Option<PathBuf> {
    if std::env::var_os("APPIMAGE").is_some() {
        return None;
    }
    let exe = std::env::current_exe().ok()?;
    let cli = exe.with_file_name(if cfg!(windows) {
        "copypaste-cli.exe"
    } else {
        "copypaste-cli"
    });
    cli.is_file().then_some(cli)
}

/// A startup failure that has a fixed sentence holds the socket instead of
/// exiting, so the app hears the condition rather than inferring a crash.
///
/// Every other failure exits exactly as before: there is nothing a client could
/// be told that is more use than the exit status and the log line.
pub async fn halt_or_fail<E>(
    socket_path: &std::path::Path,
    error: E,
    doing: &str,
) -> anyhow::Result<()>
where
    E: crate::server::messages::Refusal + std::error::Error + Send + Sync + 'static,
{
    let Some(refusal) = error.refusal() else {
        return Err(anyhow::Error::new(error).context(doing.to_string()));
    };
    warn!(error = %error, doing, "cannot serve a history; holding the socket to say why");

    let stop = watch::channel(false).0;
    let served = tokio::spawn(server::serve_halted(
        server::bind(socket_path)?,
        refusal,
        stop.clone(),
    ));
    announce_listening();
    wait_for_shutdown(stop.subscribe()).await?;
    let _ = stop.send(true);
    if let Err(e) = served.await {
        warn!(error = ?e, "the halted ipc server did not shut down cleanly");
    }
    remove_socket(socket_path);
    Ok(())
}

pub fn remove_socket(socket_path: &std::path::Path) {
    match std::fs::remove_file(socket_path) {
        Ok(()) => {}
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => {}
        Err(e) => warn!(error = %e, "could not remove the socket on shutdown"),
    }
}

/// Resolves on SIGINT, SIGTERM, or a client's `shutdown` request.
///
/// launchd sends SIGTERM; a terminal sends SIGINT; the app sends the IPC verb,
/// because it cannot signal a process it did not start. All three must unwind
/// the same way — an aborted process leaves the socket file behind and the next
/// start has to treat it as stale.
#[cfg(unix)]
pub async fn wait_for_shutdown(mut requested: watch::Receiver<bool>) -> anyhow::Result<()> {
    use tokio::signal::unix::{signal, SignalKind};

    let mut sigterm = signal(SignalKind::terminate()).context("install the SIGTERM handler")?;
    let mut sigint = signal(SignalKind::interrupt()).context("install the SIGINT handler")?;
    let mut parent_gone = listen_for_lost_parent();
    tokio::select! {
        _ = sigterm.recv() => info!("received SIGTERM"),
        _ = sigint.recv() => info!("received SIGINT"),
        _ = requested.wait_for(|stopping| *stopping) => info!("shutdown was requested over ipc"),
        _ = parent_gone.wait_for(|gone| *gone) => info!("the app parent is gone"),
    }
    Ok(())
}

/// The same three ways in, spelled in console control events.
///
/// Windows has no SIGTERM: the Service Control Manager and a closing console
/// both arrive as `CTRL_CLOSE`/`CTRL_SHUTDOWN`, and the process is killed a few
/// seconds later whatever the handler does — so the teardown this unblocks has
/// to stay short.
#[cfg(windows)]
pub async fn wait_for_shutdown(mut requested: watch::Receiver<bool>) -> anyhow::Result<()> {
    use tokio::signal::windows::{ctrl_break, ctrl_close, ctrl_shutdown};

    let mut closing = ctrl_close().context("install the console-close handler")?;
    let mut stopping = ctrl_shutdown().context("install the system-shutdown handler")?;
    let mut interrupted = ctrl_break().context("install the Ctrl-Break handler")?;
    let mut parent_gone = listen_for_lost_parent();
    tokio::select! {
        _ = tokio::signal::ctrl_c() => info!("received Ctrl-C"),
        _ = interrupted.recv() => info!("received Ctrl-Break"),
        _ = closing.recv() => info!("the console is closing"),
        _ = stopping.recv() => info!("the system is shutting down"),
        _ = requested.wait_for(|stopping| *stopping) => info!("shutdown was requested over ipc"),
        _ = parent_gone.wait_for(|gone| *gone) => info!("the app parent is gone"),
    }
    Ok(())
}

static APP_PARENT: AtomicBool = AtomicBool::new(false);

/// Set once [`wait_for_shutdown`] listens for a lost app parent.
static SHUTDOWN_LISTENING: AtomicBool = AtomicBool::new(false);

fn app_parent_gone() -> &'static watch::Sender<bool> {
    static GONE: OnceLock<watch::Sender<bool>> = OnceLock::new();
    GONE.get_or_init(|| watch::channel(false).0)
}

fn listen_for_lost_parent() -> watch::Receiver<bool> {
    let gone = app_parent_gone().subscribe();
    SHUTDOWN_LISTENING.store(true, Ordering::SeqCst);
    gone
}

/// Stop because the app parent is gone. Once the orderly path listens, take
/// it: `exit` runs the SQLCipher and OpenSSL exit handlers while blocking work
/// on other threads may still hold the store. Before that, startup has not
/// bound the socket or started capture, so exiting at once is still right.
#[cfg(any(unix, windows))]
fn stop_for_lost_parent() {
    if SHUTDOWN_LISTENING.load(Ordering::SeqCst) {
        app_parent_gone().send_replace(true);
    } else {
        std::process::exit(0);
    }
}

/// Tells the bundled desktop app, over the stdout pipe it awaits, that the IPC
/// endpoint is accepting connections. Nothing else writes to stdout.
pub fn announce_listening() {
    use std::io::Write as _;
    if APP_PARENT.load(Ordering::Relaxed) {
        let mut stdout = std::io::stdout().lock();
        let _ = writeln!(stdout, "{}", copypaste_ipc::APP_PARENT_READY_LINE);
        let _ = stdout.flush();
    }
}

/// Start observing the stdin pipe the bundled desktop app passes to its daemon.
/// A CLI invocation never sets the hidden flag, so it does not acquire this
/// watcher and its stdin remains untouched.
#[cfg(any(unix, windows))]
pub fn watch_app_parent(enabled: bool) -> anyhow::Result<()> {
    if !enabled {
        return Ok(());
    }
    APP_PARENT.store(true, Ordering::Relaxed);
    std::thread::Builder::new()
        .name("copypaste-parent-liveness".into())
        .spawn(move || match wait_for_app_parent(std::io::stdin()) {
            Ok(AppParentSignal::Released) => {
                info!("the app released this daemon; it keeps running without it");
            }
            Ok(AppParentSignal::Closed) => {
                // The app owns the write end of the inherited stdin pipe on
                // macOS and Windows. EOF means it died or released ownership
                // before startup completed, so this daemon cannot stay alive.
                stop_for_lost_parent();
            }
            Err(error) => {
                warn!(%error, "could not read the app parent-liveness pipe; stopping the daemon");
                stop_for_lost_parent();
            }
        })
        .context("start the app parent-liveness watcher")?;
    Ok(())
}

#[cfg(any(unix, windows))]
#[derive(Debug, PartialEq, Eq)]
enum AppParentSignal {
    Closed,
    Released,
}

#[cfg(any(unix, windows))]
fn wait_for_app_parent(mut reader: impl std::io::Read) -> std::io::Result<AppParentSignal> {
    let mut byte = [0_u8; 1];
    loop {
        match reader.read(&mut byte) {
            Ok(0) => return Ok(AppParentSignal::Closed),
            Ok(_) if byte[0] == copypaste_ipc::APP_PARENT_RELEASE_BYTE => {
                return Ok(AppParentSignal::Released)
            }
            Ok(_) => warn!("the app parent-liveness pipe sent data; ignoring it"),
            Err(error) if error.kind() == std::io::ErrorKind::Interrupted => continue,
            Err(error) => return Err(error),
        }
    }
}

#[cfg(not(any(unix, windows)))]
pub fn watch_app_parent(_enabled: bool) -> anyhow::Result<()> {
    Ok(())
}

#[cfg(test)]
mod tests {
    #[cfg(any(unix, windows))]
    #[test]
    fn app_parent_eof_is_a_terminal_liveness_signal() {
        let signal = super::wait_for_app_parent(std::io::Cursor::new(Vec::<u8>::new()))
            .expect("EOF from the app-owned pipe requests daemon exit");
        assert_eq!(signal, super::AppParentSignal::Closed);
    }

    #[cfg(any(unix, windows))]
    #[test]
    fn app_parent_release_byte_keeps_the_daemon_running() {
        let pipe = std::io::Cursor::new(vec![b'x', copypaste_ipc::APP_PARENT_RELEASE_BYTE]);
        let signal = super::wait_for_app_parent(pipe).expect("a released pipe");
        assert_eq!(signal, super::AppParentSignal::Released);
    }

    #[cfg(any(unix, windows))]
    #[tokio::test]
    async fn a_lost_app_parent_unwinds_through_the_listening_shutdown() {
        use std::sync::atomic::Ordering;
        let (_requested, never) = tokio::sync::watch::channel(false);
        let waiting = tokio::spawn(super::wait_for_shutdown(never));
        while !super::SHUTDOWN_LISTENING.load(Ordering::SeqCst) {
            tokio::task::yield_now().await;
        }
        super::stop_for_lost_parent();
        let stopped = tokio::time::timeout(std::time::Duration::from_secs(5), waiting).await;
        super::app_parent_gone().send_replace(false);
        stopped
            .expect("shutdown resolves")
            .expect("join")
            .expect("handlers install");
    }
}
