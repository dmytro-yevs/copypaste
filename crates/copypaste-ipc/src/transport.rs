//! The local IPC endpoint, as a type the daemon, the CLI and the app can all
//! name without knowing what it is underneath.
//!
//! Unix is a `0600` socket at [`socket_path`](crate::socket_path); Windows is a
//! named pipe, and [`pipe`] is where the two differ.
//!
//! **Binding is not here.** The daemon owns that policy — refusing to steal a
//! live endpoint, the `flock` critical section, the `0600` mode, and on Windows
//! the access list every pipe instance is created with. This module owns only
//! what a bound endpoint and a dialled connection *are*.

use std::io;
use std::path::Path;
use std::pin::Pin;
use std::task::{Context, Poll};

use tokio::io::{AsyncRead, AsyncWrite, ReadBuf};

#[cfg(windows)]
pub mod pipe;

/// What a caller is told when the platform has no transport.
///
/// It names no path: the socket path discloses the local username
/// (security requirement), and this string reaches a user through the CLI's
/// and the app's connect-failure paths.
pub const MSG_UNSUPPORTED: &str = "local IPC is not implemented on this platform yet";

/// The one failure a platform with no transport returns.
///
/// `io::ErrorKind::Unsupported` rather than a new error enum: every caller of
/// this module already handles `io::Error`, and a bespoke type would have to be
/// threaded through three crates to say one thing.
pub fn unsupported() -> io::Error {
    io::Error::new(io::ErrorKind::Unsupported, MSG_UNSUPPORTED)
}

#[cfg(unix)]
mod imp {
    pub type Listener = tokio::net::UnixListener;
    pub type Stream = tokio::net::UnixStream;
    pub type ReadHalf = tokio::net::unix::OwnedReadHalf;
    pub type WriteHalf = tokio::net::unix::OwnedWriteHalf;
}

// A pipe has no `into_split` of its own, so the halves are `tokio::io::split`'s
// and the two platforms' half types are not the same shape.
#[cfg(windows)]
mod imp {
    pub type Listener = super::pipe::Listener;
    pub type Stream = super::pipe::Stream;
    pub type ReadHalf = tokio::io::ReadHalf<super::pipe::Stream>;
    pub type WriteHalf = tokio::io::WriteHalf<super::pipe::Stream>;
}

// `Infallible` is uninhabited, so no value of any type below can exist on a
// third platform and `match self.0 {}` proves each body dead rather than
// panicking in one.
#[cfg(not(any(unix, windows)))]
mod imp {
    pub type Listener = std::convert::Infallible;
    pub type Stream = std::convert::Infallible;
    pub type ReadHalf = std::convert::Infallible;
    pub type WriteHalf = std::convert::Infallible;
}

/// A bound endpoint, accepting connections.
#[derive(Debug)]
pub struct Listener(imp::Listener);

/// One accepted or dialled connection.
#[derive(Debug)]
pub struct Stream(imp::Stream);

/// The read half of a [`Stream`], owned rather than borrowed so it can move
/// into the task serving it.
#[derive(Debug)]
pub struct OwnedReadHalf(imp::ReadHalf);

/// The write half of a [`Stream`].
#[derive(Debug)]
pub struct OwnedWriteHalf(imp::WriteHalf);

/// Wrap a listener the daemon has already bound and locked down.
#[cfg(unix)]
impl From<tokio::net::UnixListener> for Listener {
    fn from(listener: tokio::net::UnixListener) -> Self {
        Self(listener)
    }
}

/// As above: the daemon has already created the first instance, which is what
/// makes it the only daemon.
#[cfg(windows)]
impl From<pipe::Listener> for Listener {
    fn from(listener: pipe::Listener) -> Self {
        Self(listener)
    }
}

impl Listener {
    /// Wait for the next connection.
    pub async fn accept(&self) -> io::Result<Stream> {
        #[cfg(unix)]
        {
            self.0.accept().await.map(|(stream, _)| Stream(stream))
        }
        #[cfg(windows)]
        {
            self.0.accept().await.map(Stream)
        }
        #[cfg(not(any(unix, windows)))]
        {
            match self.0 {}
        }
    }
}

/// Dial the endpoint at `path`, refusing one served by another account: the
/// endpoint carries credentials and history, so whoever answers must be us.
pub async fn connect(path: &Path) -> io::Result<Stream> {
    #[cfg(unix)]
    {
        let stream = tokio::net::UnixStream::connect(path).await?;
        ensure_own_uid(stream.peer_cred()?.uid())?;
        Ok(Stream(stream))
    }
    #[cfg(windows)]
    {
        pipe::connect(path).await.map(Stream)
    }
    #[cfg(not(any(unix, windows)))]
    {
        let _ = path;
        Err(unsupported())
    }
}

/// [`connect`], also refusing an endpoint that process `pid` does not serve.
/// A client that started the daemon itself knows that process, so another
/// process of the same account cannot answer in its place.
pub async fn connect_served_by(path: &Path, pid: u32) -> io::Result<Stream> {
    let stream = connect(path).await?;
    if stream.server_pid()? == Some(pid) {
        Ok(stream)
    } else {
        Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            MSG_UNEXPECTED_SERVER,
        ))
    }
}

/// What a caller is told when the endpoint belongs to another account.
pub const MSG_FOREIGN_ENDPOINT: &str = "the local IPC endpoint belongs to another account";

/// What a caller is told when another process serves its own daemon's endpoint.
pub const MSG_UNEXPECTED_SERVER: &str = "the local IPC endpoint is served by another process";

#[cfg(any(unix, windows))]
pub(crate) fn foreign_endpoint() -> io::Error {
    io::Error::new(io::ErrorKind::PermissionDenied, MSG_FOREIGN_ENDPOINT)
}

#[cfg(unix)]
fn ensure_own_uid(peer: u32) -> io::Result<()> {
    if peer == rustix::process::geteuid().as_raw() {
        Ok(())
    } else {
        Err(foreign_endpoint())
    }
}

impl Stream {
    /// Returns the connected named-pipe server's process id.
    #[cfg(windows)]
    pub fn peer_process_id(&self) -> io::Result<u32> {
        self.0.server_process_id()
    }

    /// Returns the connected named-pipe client's process id, for the server
    /// end deciding who it is talking to.
    #[cfg(windows)]
    pub fn client_process_id(&self) -> io::Result<u32> {
        self.0.client_process_id()
    }

    /// Returns the peer's process id as the kernel recorded it at connect time.
    #[cfg(unix)]
    pub fn peer_pid(&self) -> io::Result<Option<i32>> {
        Ok(self.0.peer_cred()?.pid())
    }

    /// The process serving the endpoint this client dialled.
    pub fn server_pid(&self) -> io::Result<Option<u32>> {
        #[cfg(unix)]
        {
            Ok(self.peer_pid()?.and_then(|pid| u32::try_from(pid).ok()))
        }
        #[cfg(windows)]
        {
            self.peer_process_id().map(Some)
        }
        #[cfg(not(any(unix, windows)))]
        {
            match self.0 {}
        }
    }

    pub fn into_split(self) -> (OwnedReadHalf, OwnedWriteHalf) {
        #[cfg(unix)]
        {
            let (reader, writer) = self.0.into_split();
            (OwnedReadHalf(reader), OwnedWriteHalf(writer))
        }
        #[cfg(windows)]
        {
            let (reader, writer) = tokio::io::split(self.0);
            (OwnedReadHalf(reader), OwnedWriteHalf(writer))
        }
        #[cfg(not(any(unix, windows)))]
        {
            match self.0 {}
        }
    }

    /// A connected pair, for tests that need both ends without a bound
    /// endpoint.
    #[cfg(unix)]
    pub fn pair() -> io::Result<(Self, Self)> {
        let (a, b) = tokio::net::UnixStream::pair()?;
        Ok((Self(a), Self(b)))
    }

    /// As above. Async because a pipe pair is only connected once
    /// `ConnectNamedPipe` has been through the reactor, and `socketpair` needs
    /// no such step.
    #[cfg(windows)]
    pub async fn pair() -> io::Result<(Self, Self)> {
        let (a, b) = pipe::pair().await?;
        Ok((Self(a), Self(b)))
    }
}

/// The socket itself, for peer lookups the transport does not wrap (the macOS
/// audit token).
#[cfg(unix)]
impl std::os::fd::AsFd for Stream {
    fn as_fd(&self) -> std::os::fd::BorrowedFd<'_> {
        std::os::fd::AsFd::as_fd(&self.0)
    }
}

macro_rules! delegate_read {
    ($t:ty) => {
        impl AsyncRead for $t {
            fn poll_read(
                self: Pin<&mut Self>,
                cx: &mut Context<'_>,
                buf: &mut ReadBuf<'_>,
            ) -> Poll<io::Result<()>> {
                #[cfg(any(unix, windows))]
                {
                    Pin::new(&mut self.get_mut().0).poll_read(cx, buf)
                }
                #[cfg(not(any(unix, windows)))]
                {
                    let _ = (cx, buf);
                    match self.0 {}
                }
            }
        }
    };
}

macro_rules! delegate_write {
    ($t:ty) => {
        impl AsyncWrite for $t {
            fn poll_write(
                self: Pin<&mut Self>,
                cx: &mut Context<'_>,
                buf: &[u8],
            ) -> Poll<io::Result<usize>> {
                #[cfg(any(unix, windows))]
                {
                    Pin::new(&mut self.get_mut().0).poll_write(cx, buf)
                }
                #[cfg(not(any(unix, windows)))]
                {
                    let _ = (cx, buf);
                    match self.0 {}
                }
            }

            fn poll_flush(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
                #[cfg(any(unix, windows))]
                {
                    Pin::new(&mut self.get_mut().0).poll_flush(cx)
                }
                #[cfg(not(any(unix, windows)))]
                {
                    let _ = cx;
                    match self.0 {}
                }
            }

            fn poll_shutdown(self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<io::Result<()>> {
                #[cfg(any(unix, windows))]
                {
                    Pin::new(&mut self.get_mut().0).poll_shutdown(cx)
                }
                #[cfg(not(any(unix, windows)))]
                {
                    let _ = cx;
                    match self.0 {}
                }
            }
        }
    };
}

delegate_read!(Stream);
delegate_write!(Stream);
delegate_read!(OwnedReadHalf);
delegate_write!(OwnedWriteHalf);

#[cfg(test)]
mod tests {
    use super::*;

    /// The message reaches users, so the privacy contract applies to it whether or not a
    /// platform is currently returning it.
    #[cfg(unix)]
    #[test]
    fn an_endpoint_served_by_another_uid_is_refused() {
        let ours = rustix::process::geteuid().as_raw();
        assert!(ensure_own_uid(ours).is_ok());
        let err = ensure_own_uid(ours.wrapping_add(1)).expect_err("foreign uid");
        assert_eq!(err.kind(), io::ErrorKind::PermissionDenied);
    }

    #[test]
    fn the_unsupported_failure_names_no_path() {
        let err = unsupported();
        assert_eq!(err.kind(), io::ErrorKind::Unsupported);
        let shown = err.to_string();
        assert!(!shown.contains('/') && !shown.contains('\\'), "{shown}");
    }

    /// A client that started the daemon accepts only that process.
    #[cfg(unix)]
    #[tokio::test]
    async fn an_endpoint_served_by_another_process_is_refused() {
        let dir = tempfile::tempdir().unwrap();
        let cwd = std::env::current_dir().unwrap();
        let socket_dir = dir.path().strip_prefix(&cwd).unwrap_or(dir.path());
        let path = socket_dir.join("p.sock");
        let _listener: Listener = tokio::net::UnixListener::bind(&path).unwrap().into();

        let own = std::process::id();
        assert!(connect_served_by(&path, own).await.is_ok());
        let refused = connect_served_by(&path, own.wrapping_add(1))
            .await
            .expect_err("another process");
        assert_eq!(refused.kind(), io::ErrorKind::PermissionDenied);
        assert_eq!(refused.to_string(), MSG_UNEXPECTED_SERVER);
    }

    #[cfg(unix)]
    #[tokio::test]
    async fn a_bound_endpoint_round_trips_bytes_through_the_seam() {
        use tokio::io::{AsyncReadExt, AsyncWriteExt};

        let dir = tempfile::tempdir().unwrap();
        // Keep Unix socket names short when TMPDIR is beneath the test cwd.
        let cwd = std::env::current_dir().unwrap();
        let socket_dir = dir.path().strip_prefix(&cwd).unwrap_or(dir.path());
        let path = socket_dir.join("t.sock");
        let listener: Listener = tokio::net::UnixListener::bind(&path).unwrap().into();

        let dialled = tokio::spawn(async move {
            let mut client = connect(&path).await.unwrap();
            client.write_all(b"ping\n").await.unwrap();
        });

        let accepted = listener.accept().await.unwrap();
        let (mut reader, _writer) = accepted.into_split();
        let mut got = [0u8; 5];
        reader.read_exact(&mut got).await.unwrap();
        assert_eq!(&got, b"ping\n");
        dialled.await.unwrap();
    }

    /// The halves are `tokio::io::split`'s here rather than the stream's own,
    /// so that they still carry bytes is worth one test of its own.
    #[cfg(windows)]
    #[tokio::test]
    async fn a_pair_round_trips_bytes_through_the_seam() {
        use tokio::io::{AsyncReadExt, AsyncWriteExt};

        let (server, client) = Stream::pair().await.unwrap();
        let (_reader, mut writer) = client.into_split();
        let (mut reader, _writer) = server.into_split();

        writer.write_all(b"ping\n").await.unwrap();
        let mut got = [0u8; 5];
        reader.read_exact(&mut got).await.unwrap();
        assert_eq!(&got, b"ping\n");
    }

    #[cfg(not(any(unix, windows)))]
    #[tokio::test]
    async fn dialling_reports_the_platform_rather_than_a_missing_endpoint() {
        let err = connect(Path::new("anything")).await.unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::Unsupported);
    }
}
