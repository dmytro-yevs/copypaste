//! The CopyPaste daemon.
//!
//! `clipboard` uses `unsafe` for NSPasteboard through `objc2`, so this crate
//! cannot forbid it globally.

mod capture;
mod cli;
mod clipboard;
mod erase;
mod host;
#[cfg(all(target_os = "linux", target_env = "gnu"))]
mod linux_allocator;
#[cfg(target_os = "macos")]
mod macos_allocator;
#[cfg(target_os = "macos")]
mod macos_workspace;
mod meta;
mod notify;
#[cfg(test)]
mod p2p;
mod power;
mod runtime;
#[cfg(test)]
mod runtime_tests;
mod server;
mod shutdown;
mod startup;
mod state;
#[cfg(test)]
mod sync;

#[cfg(test)]
mod testutil;

use std::sync::Arc;

use anyhow::Context;
use clap::Parser;
use copypaste_core::{Keyring, Store};
use copypaste_runtime::{Meta, Settings};
use tracing::{info, warn};

use crate::cli::Args;
#[cfg(not(target_os = "macos"))]
use crate::runtime::run_with_bounded_shutdown;
use crate::startup::{
    announce_listening, halt_or_fail, relocate, wait_for_shutdown, watch_app_parent,
};

pub use crate::state::AppState;

/// Reported by `status`. Single source: the crate version.
pub const DAEMON_VERSION: &str = env!("CARGO_PKG_VERSION");

fn main() -> anyhow::Result<()> {
    #[cfg(target_os = "macos")]
    macos_allocator::configure_before_runtime()?;
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    linux_allocator::configure_before_runtime();
    // The app that starts this daemon names its endpoint through the
    // environment, and so do isolated instances.
    copypaste_ipc::paths::honour_environment();

    if std::env::args_os()
        .nth(1)
        .is_some_and(|arg| arg == "--inference-worker")
    {
        return copypaste_modules::run_inference_worker(
            std::io::stdin().lock(),
            std::io::stdout().lock(),
        )
        .map_err(Into::into);
    }
    let mut arguments = std::env::args_os().skip(1);
    if arguments.next().is_some_and(|arg| arg == erase::ARGUMENT) {
        return erase::erase_device_secret(arguments.next());
    }
    #[cfg(target_os = "macos")]
    let result = macos_workspace::run(run());
    #[cfg(not(target_os = "macos"))]
    let result = run_with_bounded_shutdown(run());
    // The runtime is gone, but a blocking closure it started may still hold the
    // store. Returning runs the SQLCipher and OpenSSL exit handlers, which free
    // memory such a closure would then read. The runtime log is closed by now;
    // the app keeps the daemon's stderr in its startup log.
    if !Store::wait_for_all_closed(STORE_CLOSE_BUDGET) {
        eprintln!("the history database was still in use when the daemon exited");
    }
    result
}

/// How long exit waits for blocking work to finish with the store. Admitted
/// requests and loops were already drained, so this is normally immediate.
const STORE_CLOSE_BUDGET: std::time::Duration = std::time::Duration::from_secs(2);

async fn run() -> anyhow::Result<()> {
    let args = Args::parse();
    // Start this before opening durable state. If the app died during its own
    // startup, EOF is noticed while the daemon is still coming up rather than
    // only after it has bound the socket and started capture.
    watch_app_parent(args.app_parent)?;

    // `--data-dir` moves both defaults; an explicit `COPYPASTE_SOCKET` still
    // wins so every process can name the same isolated instance.
    let db_path = args
        .data_dir
        .as_ref()
        .map_or_else(copypaste_ipc::database_path, |dir| {
            relocate(&copypaste_ipc::database_path(), dir)
        });
    let socket_path = copypaste_ipc::paths::socket_path_for_data_dir(args.data_dir.as_deref());
    // One derivation of "the data directory", used by everything that lives
    // beside the database: the paired-device file, so an isolated instance has
    // isolated pairings too, and the device secret, so it cannot be left behind
    // when `--data-dir` moves the history (security review F-11). A second
    // derivation is how the secret ends up somewhere the next start does not
    // look.
    let data_dir = db_path
        .parent()
        .unwrap_or_else(|| std::path::Path::new("."))
        .to_path_buf();
    let peers_path = data_dir.join(copypaste_p2p::peers::DEFAULT_FILE_NAME);
    std::fs::create_dir_all(&data_dir).context("create the data directory")?;
    let _runtime_log = copypaste_runtime_log::init(
        &data_dir.join("logs"),
        copypaste_runtime_log::Process::Daemon,
    )
    .context("initialize runtime logging")?;
    info!("daemon process started pid={}", std::process::id());

    if !args.foreground {
        warn!(
            "running in the foreground; the daemon does not fork — leave \
             backgrounding to the service manager (launchd) and pass \
             --foreground to silence this notice"
        );
    }

    // Order matters: the keyring unlocks the database key, the database is
    // opened with it, and neither the socket nor the capture loop exists until
    // both succeeded. A daemon that cannot store what it captures should not
    // start capturing.
    //
    // A device key failure with a fixed sentence does not exit here. Exiting leaves the app with no
    // socket to ask, so it reports the service as merely down and offers to
    // start it again; see `server::halted`.
    let keyring = match Keyring::load_or_create(&data_dir) {
        Ok(keyring) => Arc::new(keyring),
        Err(e) => return halt_or_fail(&socket_path, e, "unlock the keyring").await,
    };
    let store = match Store::open(&db_path, &keyring.db_key()) {
        Ok(store) => store,
        Err(e) => return halt_or_fail(&socket_path, e, "open the history database").await,
    };
    copypaste_core::file_transfer::upgrade_legacy(&store, &keyring.item_key())
        .context("upgrade retained file offers")?;
    // Peer sync. The identity is minted in the database the store just opened,
    // so it must come second; the peer file and discovery do not
    // depend on either.
    let meta = Meta::open_system(&store).context("resolve this device's identity")?;
    if let Some(name) = args.device_name.as_deref() {
        meta.set_device_name(name).context("set the device name")?;
    }
    let settings = Arc::new(Settings::load(&store));
    let source = clipboard::new_source_for_settings(&data_dir, &settings.get())
        .context("initialize the clipboard backend")?;
    let peers = copypaste_runtime::peer_store::open(&store, &keyring, &peers_path)
        .context("open the paired-device list")?;
    let device_name = meta.device_name();
    if !settings.get().lan_visibility {
        info!("LAN visibility is off; not advertising and not browsing");
    }
    let device_id = meta.device_id().to_string();

    let state = Arc::new(AppState::open(state::Opened {
        db_path: db_path.clone(),
        store,
        keyring,
        meta,
        settings,
        peers,
        port: args.port,
        clipboard: source,
    })?);
    state.set_ready(true);
    if let Err(error) = state.runtime.modules().set_cli_path(startup::bundled_cli()) {
        warn!(%error, "modules will not be told where the command-line tool is");
    }
    info!(
        version = DAEMON_VERSION,
        backend = state.backend_name(),
        %device_id,
        %device_name,
        peer_port = args.port,
        "daemon starting"
    );

    let listener = server::bind(&socket_path)?;
    let shutdown_rx = state.shutdown_rx();

    let device_names = tokio::spawn(meta::run_name_refresh(
        Arc::clone(&state),
        shutdown_rx.clone(),
    ));
    // Before capture starts, so the restored clip is a known self-write.
    let restoring = Arc::clone(&state);
    let _ =
        tokio::task::spawn_blocking(move || restoring.runtime.restore_clipboard_on_start()).await;
    let capture = tokio::spawn(capture::run(Arc::clone(&state), shutdown_rx.clone()));
    // The peer port and the outgoing scheduler run only while sync is on.
    let peer_network = state
        .runtime
        .start_peer_network()
        .context("start peer networking once")?;
    // A peer port already in use is not fatal: the rest of the daemon is still
    // worth running, and this device can still sync by dialling out.
    if state.runtime.start_peer_session().await.is_err() {
        warn!(
            port = args.port,
            "could not bind the peer port; not accepting peers"
        );
    }
    let module_sync = state
        .start_module_sync()
        .context("start module sync once")?;
    let deadlines = state
        .runtime
        .start_deadlines()
        .context("start the deadline task once")?;
    let downloads = state.runtime.start_download_resume();
    let waker = state.runtime.resume_waker();
    let runtime = Arc::clone(&state.runtime);
    let resume = tokio::task::spawn_blocking(move || power::install(waker, &runtime))
        .await
        .unwrap_or(false);
    if !resume {
        warn!("no system resume signal; deadlines due within the hour are re-checked every minute");
    }
    state.runtime.set_resume_signal(resume);
    let server = tokio::spawn(server::run(listener, Arc::clone(&state), shutdown_rx));
    announce_listening();

    // Either a signal or a client asking. One path out, so the IPC verb
    // unwinds exactly as SIGTERM does rather than through a second teardown
    // nobody exercises.
    wait_for_shutdown(state.shutdown_rx()).await?;
    info!("shutting down");
    state.set_ready(false);
    state.request_shutdown();

    // Each loop finishes the unit of work it is in before observing the signal,
    // so a capture already past the clipboard read still reaches the database —
    // but the wait for them is bounded, because the peer flush and the socket
    // removal below are what a killed daemon never reaches.
    let loops = vec![
        ("device names", device_names),
        ("module sync", module_sync),
        ("peer network", peer_network),
        ("deadlines", deadlines),
    ];
    let mut loops = loops;
    loops.extend(downloads.map(|task| ("download resume", task)));
    shutdown::stop_loops(loops).await;
    let capture_result = capture
        .await
        .context("join the critical clipboard capture task")
        .and_then(|result| result.context("finish the critical clipboard capture task"));
    state.wait_for_admitted_requests().await;
    let flush_result =
        shutdown::flush_peers_before_listener_release(&state, || state.release_drain_listener())
            .await;
    let server_result = server.await.context("join the IPC listener task");
    shutdown::release_endpoint(&socket_path);
    capture_result?;
    flush_result?;
    server_result?;
    info!("daemon process stopped pid={}", std::process::id());
    Ok(())
}
