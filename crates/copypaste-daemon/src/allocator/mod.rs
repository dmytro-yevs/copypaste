//! One allocator policy for the daemon and its workers, per platform.
//!
//! [`configure_before_runtime`] selects how the system allocator retains
//! memory before any thread starts. [`release_after_burst`] returns what a
//! burst of captures freed once the burst is over, so an idle daemon holds
//! what is live and not its largest recent working set.

#[cfg(all(target_os = "linux", target_env = "gnu"))]
mod glibc;
#[cfg(target_os = "macos")]
mod macos;

pub(crate) fn configure_before_runtime() -> anyhow::Result<()> {
    #[cfg(target_os = "macos")]
    macos::configure_before_runtime()?;
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    glibc::configure_before_runtime();
    Ok(())
}

/// Called on the runtime after each stored capture.
///
/// Only glibc has a measured need: macOS runs without its large-block cache
/// and Windows has not shown retained memory in the daemon.
pub(crate) fn release_after_burst() {
    #[cfg(all(target_os = "linux", target_env = "gnu"))]
    quiet::release_when_quiet(glibc::release_freed);
}

#[cfg(all(target_os = "linux", target_env = "gnu"))]
mod quiet {
    use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
    use std::time::Duration;

    /// How long captures must stay quiet before freed memory is returned.
    const QUIET: Duration = Duration::from_secs(5);

    static BURST: AtomicU64 = AtomicU64::new(0);
    static WAITING: AtomicBool = AtomicBool::new(false);

    /// One waiter outlives the burst; captures that arrive while it waits
    /// only move its deadline.
    pub(super) fn release_when_quiet(release: fn()) {
        BURST.fetch_add(1, Ordering::Relaxed);
        if WAITING.swap(true, Ordering::AcqRel) {
            return;
        }
        tokio::spawn(async move {
            loop {
                let seen = BURST.load(Ordering::Relaxed);
                tokio::time::sleep(QUIET).await;
                if BURST.load(Ordering::Relaxed) == seen {
                    break;
                }
            }
            WAITING.store(false, Ordering::Release);
            let _ = tokio::task::spawn_blocking(release).await;
        });
    }
}
