//! System power and session notifications.
//!
//! Tokio timers run on a clock that may stop while the system sleeps, so a
//! deadline that came due during sleep would otherwise fire late. Each desktop
//! OS reports resume natively: macOS through the workspace wake notification,
//! Windows through `PowerRegisterSuspendResumeNotification`, Linux through
//! logind's `PrepareForSleep(false)`. Each one sweeps the deadlines. When no
//! subscription is possible the runtime caps short sleeps instead.
//!
//! Sleep, a screen lock and a session switch end the device owner's secret
//! unlock: macOS reports them through the workspace observers, Windows through
//! the suspend callback and session-change messages.

use std::sync::{Arc, OnceLock, Weak};

use copypaste_ipc::Method;
use copypaste_runtime::{ResumeWaker, Runtime};

static WAKER: OnceLock<ResumeWaker> = OnceLock::new();
static SESSION: OnceLock<SessionEnd> = OnceLock::new();

/// Called from a native resume notification, on any thread.
pub(crate) fn resumed() {
    if let Some(waker) = WAKER.get() {
        waker.resumed();
    }
}

/// Called from a native sleep, screen-lock or session-switch notification, on
/// any thread.
#[cfg_attr(not(any(target_os = "macos", target_os = "windows")), allow(dead_code))]
pub(crate) fn session_ended() {
    if let Some(session) = SESSION.get() {
        session.lock_secrets();
    }
}

/// Subscribe to resume and session-end notifications once. Answers whether
/// resume notifications are active. Call on the daemon runtime; may block
/// briefly while the subscriptions are set up.
pub(crate) fn install(waker: ResumeWaker, runtime: &Arc<Runtime>) -> bool {
    if WAKER.set(waker).is_err() {
        return true;
    }
    let _ = SESSION.set(SessionEnd::new(runtime));
    platform::subscribe()
}

struct SessionEnd {
    runtime: Weak<Runtime>,
    handle: tokio::runtime::Handle,
}

impl SessionEnd {
    fn new(runtime: &Arc<Runtime>) -> Self {
        Self {
            runtime: Arc::downgrade(runtime),
            handle: tokio::runtime::Handle::current(),
        }
    }

    /// The same effect as a client's `LockSecrets`, including the change event.
    /// It can touch the store, so it leaves the notifying thread at once.
    fn lock_secrets(&self) -> tokio::task::JoinHandle<()> {
        let runtime = self.runtime.clone();
        self.handle.spawn_blocking(move || {
            if let Some(runtime) = runtime.upgrade() {
                runtime.request_blocking(0, Method::LockSecrets);
            }
        })
    }
}

#[cfg(target_os = "macos")]
mod platform {
    /// The workspace observer, installed before the daemon runtime, already
    /// forwards the wake notification.
    pub(super) fn subscribe() -> bool {
        crate::macos_workspace::observes_wake()
    }
}

#[cfg(target_os = "windows")]
mod platform {
    use std::ffi::c_void;
    use std::ptr;

    use windows_sys::Win32::Foundation::{ERROR_SUCCESS, HWND, LPARAM, LRESULT, WPARAM};
    use windows_sys::Win32::System::LibraryLoader::GetModuleHandleW;
    use windows_sys::Win32::System::Power::{
        PowerRegisterSuspendResumeNotification, DEVICE_NOTIFY_SUBSCRIBE_PARAMETERS,
    };
    use windows_sys::Win32::System::RemoteDesktop::{
        WTSRegisterSessionNotification, NOTIFY_FOR_THIS_SESSION,
    };
    use windows_sys::Win32::UI::WindowsAndMessaging::{
        CreateWindowExW, DefWindowProcW, DispatchMessageW, GetMessageW, RegisterClassW,
        DEVICE_NOTIFY_CALLBACK, HWND_MESSAGE, MSG, PBT_APMRESUMEAUTOMATIC, PBT_APMRESUMESUSPEND,
        PBT_APMSUSPEND, WM_WTSSESSION_CHANGE, WNDCLASSW, WTS_CONSOLE_DISCONNECT,
        WTS_REMOTE_DISCONNECT, WTS_SESSION_LOCK,
    };

    unsafe extern "system" fn on_power(
        _context: *const c_void,
        event: u32,
        _setting: *const c_void,
    ) -> u32 {
        match event {
            PBT_APMRESUMEAUTOMATIC | PBT_APMRESUMESUSPEND => super::resumed(),
            PBT_APMSUSPEND => super::session_ended(),
            _ => {}
        }
        ERROR_SUCCESS
    }

    unsafe extern "system" fn on_session(
        window: HWND,
        message: u32,
        wparam: WPARAM,
        lparam: LPARAM,
    ) -> LRESULT {
        if message == WM_WTSSESSION_CHANGE
            && matches!(
                wparam as u32,
                WTS_SESSION_LOCK | WTS_CONSOLE_DISCONNECT | WTS_REMOTE_DISCONNECT
            )
        {
            super::session_ended();
            return 0;
        }
        // SAFETY: forwards this window's own message unchanged.
        unsafe { DefWindowProcW(window, message, wparam, lparam) }
    }

    /// Session changes arrive only as window messages. A message-only window
    /// on its own thread receives them for the life of the process.
    fn watch_sessions() {
        let spawned = std::thread::Builder::new()
            .name("session-signal".into())
            .spawn(|| {
                if let Err(error) = pump_sessions() {
                    tracing::warn!(%error, "could not subscribe to session lock");
                }
            });
        if let Err(error) = spawned {
            tracing::warn!(%error, "could not subscribe to session lock");
        }
    }

    fn pump_sessions() -> std::io::Result<()> {
        let class: Vec<u16> = "CopyPasteSessionSignal\0".encode_utf16().collect();
        // SAFETY: the class name outlives the window, and this thread owns
        // the window and pumps its messages until the process exits.
        unsafe {
            let instance = GetModuleHandleW(ptr::null());
            let window_class = WNDCLASSW {
                lpfnWndProc: Some(on_session),
                hInstance: instance,
                lpszClassName: class.as_ptr(),
                ..Default::default()
            };
            if RegisterClassW(&window_class) == 0 {
                return Err(std::io::Error::last_os_error());
            }
            let window = CreateWindowExW(
                0,
                class.as_ptr(),
                ptr::null(),
                0,
                0,
                0,
                0,
                0,
                HWND_MESSAGE,
                ptr::null_mut(),
                instance,
                ptr::null(),
            );
            if window.is_null()
                || WTSRegisterSessionNotification(window, NOTIFY_FOR_THIS_SESSION) == 0
            {
                return Err(std::io::Error::last_os_error());
            }
            let mut message: MSG = std::mem::zeroed();
            while GetMessageW(&mut message, ptr::null_mut(), 0, 0) > 0 {
                DispatchMessageW(&message);
            }
        }
        Ok(())
    }

    /// A callback registration, because the daemon's message-only windows
    /// never receive the broadcast `WM_POWERBROADCAST`.
    pub(super) fn subscribe() -> bool {
        watch_sessions();
        // Registered for the life of the process, so the parameters live as
        // long and the registration handle is never closed.
        let parameters: &'static mut DEVICE_NOTIFY_SUBSCRIBE_PARAMETERS =
            Box::leak(Box::new(DEVICE_NOTIFY_SUBSCRIBE_PARAMETERS {
                Callback: Some(on_power),
                Context: std::ptr::null_mut(),
            }));
        let mut registration: *mut c_void = std::ptr::null_mut();
        // SAFETY: `parameters` is valid for the rest of the process and the
        // callback only touches thread-safe state.
        let status = unsafe {
            PowerRegisterSuspendResumeNotification(
                DEVICE_NOTIFY_CALLBACK,
                std::ptr::from_mut(parameters).cast(),
                &mut registration,
            )
        };
        if status != ERROR_SUCCESS {
            tracing::warn!(status, "could not subscribe to system resume");
        }
        status == ERROR_SUCCESS
    }
}

#[cfg(target_os = "linux")]
mod platform {
    use std::sync::mpsc;
    use std::time::Duration;

    use zbus::blocking::{Connection, Proxy};

    const SUBSCRIBE_TIMEOUT: Duration = Duration::from_secs(5);

    /// One thread parked on logind's `PrepareForSleep`; zbus blocking runs
    /// its own executor and must stay off the Tokio threads.
    pub(super) fn subscribe() -> bool {
        let (ready, subscribed) = mpsc::channel();
        let spawned = std::thread::Builder::new()
            .name("resume-signal".into())
            .spawn(move || {
                let subscription = Connection::system().and_then(|connection| {
                    let proxy = Proxy::new(
                        &connection,
                        "org.freedesktop.login1",
                        "/org/freedesktop/login1",
                        "org.freedesktop.login1.Manager",
                    )?;
                    let signals = proxy.receive_signal("PrepareForSleep")?;
                    Ok((connection, proxy, signals))
                });
                let (_connection, _proxy, signals) = match subscription {
                    Ok(subscription) => {
                        let _ = ready.send(true);
                        subscription
                    }
                    Err(error) => {
                        tracing::warn!(%error, "could not subscribe to logind resume");
                        let _ = ready.send(false);
                        return;
                    }
                };
                for message in signals {
                    if message
                        .body()
                        .deserialize::<bool>()
                        .is_ok_and(|sleeping| !sleeping)
                    {
                        super::resumed();
                    }
                }
            });
        spawned.is_ok() && subscribed.recv_timeout(SUBSCRIBE_TIMEOUT).unwrap_or(false)
    }
}

#[cfg(not(any(target_os = "macos", target_os = "windows", target_os = "linux")))]
mod platform {
    pub(super) fn subscribe() -> bool {
        false
    }
}

#[cfg(test)]
mod tests {
    use copypaste_ipc::{EventKind, Method, ResponseData};

    use super::SessionEnd;

    #[tokio::test]
    async fn a_session_end_locks_secrets_and_wakes_clients() {
        let (state, _dir) = crate::testutil::test_state("session-end");
        assert!(state.runtime.request(1, Method::UnlockSecrets).await.ok);
        let mut events = state.runtime.subscribe_events();

        SessionEnd::new(&state.runtime)
            .lock_secrets()
            .await
            .unwrap();

        assert_eq!(events.try_recv().unwrap().event, EventKind::Items);
        let reply = state.runtime.request(2, Method::GetSpoilerState).await;
        assert!(matches!(
            reply.data,
            Some(ResponseData::SpoilerState { locked: true, .. })
        ));
    }
}
