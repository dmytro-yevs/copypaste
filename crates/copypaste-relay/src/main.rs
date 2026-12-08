use std::io::IsTerminal;
use std::net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr};
use std::process::ExitCode;
use std::time::Duration;

use clap::Parser;
use copypaste_relay::{observe, serve, Config};
use tokio::net::{TcpListener, TcpStream, UdpSocket};
use tracing_subscriber::EnvFilter;

/// How long `--health-check` waits for the WebSocket upgrade.
const HEALTH_CHECK_TIMEOUT: Duration = Duration::from_secs(3);

/// CopyPaste sync relay. Terminate TLS in a reverse proxy for `wss://`.
#[derive(Parser)]
#[command(version)]
struct Args {
    #[arg(long, env = "COPYPASTE_RELAY_LISTEN", default_value = "0.0.0.0:8080")]
    listen: SocketAddr,
    /// Shared secret clients must present (`?token=` in the relay URL).
    #[arg(long, env = "COPYPASTE_RELAY_TOKEN")]
    token: Option<String>,
    #[arg(long, env = "COPYPASTE_RELAY_MAX_CONNECTIONS", default_value_t = 1024)]
    max_connections: usize,
    #[arg(long, env = "COPYPASTE_RELAY_MAX_PER_IP", default_value_t = 32)]
    max_connections_per_ip: usize,
    /// Total MiB one relayed session may forward.
    #[arg(long, env = "COPYPASTE_RELAY_SESSION_MIB", default_value_t = 256)]
    session_mib: u64,
    /// KiB per second per session direction; 0 disables the limit.
    #[arg(long, env = "COPYPASTE_RELAY_RATE_KIB", default_value_t = 4096)]
    rate_kib: u64,
    /// UDP address of the observer that lets devices connect directly; empty
    /// turns direct paths off.
    #[arg(
        long,
        env = "COPYPASTE_RELAY_UDP_LISTEN",
        default_value = "0.0.0.0:3478"
    )]
    udp_listen: String,
    /// Where devices reach the observer when it differs from the relay host,
    /// as `host:port` (for example when TLS goes through a proxy).
    #[arg(long, env = "COPYPASTE_RELAY_UDP_PUBLIC")]
    udp_public: Option<String>,
    /// Check that a relay answers on `--listen`, then exit: 0 when it does,
    /// 1 when it does not. For container and service health checks.
    #[arg(long)]
    health_check: bool,
}

/// What the arguments ask for, before any socket is bound.
struct Plan {
    listen: SocketAddr,
    udp_listen: Option<String>,
    udp_public: Option<String>,
    config: Config,
}

impl Args {
    fn plan(self) -> Plan {
        Plan {
            listen: self.listen,
            udp_listen: Some(self.udp_listen).filter(|addr| !addr.is_empty()),
            udp_public: self.udp_public.filter(|public| !public.is_empty()),
            config: Config {
                token: self.token.filter(|token| !token.is_empty()),
                max_connections: self.max_connections,
                max_connections_per_ip: self.max_connections_per_ip,
                session_bytes: self.session_mib.saturating_mul(1024 * 1024),
                session_bytes_per_sec: self.rate_kib.saturating_mul(1024),
                ..Config::default()
            },
        }
    }
}

#[tokio::main(flavor = "current_thread")]
async fn main() -> std::io::Result<ExitCode> {
    let args = Args::parse();
    if args.health_check {
        return Ok(if answers(args.listen).await {
            ExitCode::SUCCESS
        } else {
            ExitCode::FAILURE
        });
    }
    tracing_subscriber::fmt()
        .with_ansi(std::io::stdout().is_terminal())
        .with_env_filter(EnvFilter::try_from_default_env().unwrap_or_else(|_| "info".into()))
        .init();
    let plan = args.plan();
    let listener = TcpListener::bind(plan.listen).await?;
    let udp = match &plan.udp_listen {
        Some(addr) => Some(UdpSocket::bind(addr).await?),
        None => None,
    };
    let observe_at = match (&udp, plan.udp_public) {
        (Some(_), Some(public)) => Some(public),
        (Some(socket), None) => Some(format!(":{}", socket.local_addr()?.port())),
        (None, _) => None,
    };
    let (stop, stopped) = tokio::sync::watch::channel(false);
    if let Some(socket) = udp {
        let mut stopped = stopped.clone();
        tokio::spawn(observe(socket, async move {
            let _ = stopped.changed().await;
        }));
    }
    let config = Config {
        observe: observe_at,
        ..plan.config
    };
    serve(listener, config, shutdown_requested()).await;
    let _ = stop.send(true);
    // Give closing sockets a moment to flush their close frames.
    tokio::time::sleep(Duration::from_millis(50)).await;
    Ok(ExitCode::SUCCESS)
}

/// Ctrl-C, or SIGTERM from `docker stop` and systemd.
async fn shutdown_requested() {
    #[cfg(unix)]
    {
        use tokio::signal::unix::{signal, SignalKind};
        if let Ok(mut terminate) = signal(SignalKind::terminate()) {
            tokio::select! {
                _ = tokio::signal::ctrl_c() => {}
                _ = terminate.recv() => {}
            }
            return;
        }
    }
    let _ = tokio::signal::ctrl_c().await;
}

/// Where a health check on this host reaches a relay listening on `listen`.
fn health_target(listen: SocketAddr) -> SocketAddr {
    match listen.ip() {
        IpAddr::V4(ip) if ip.is_unspecified() => (Ipv4Addr::LOCALHOST, listen.port()).into(),
        IpAddr::V6(ip) if ip.is_unspecified() => (Ipv6Addr::LOCALHOST, listen.port()).into(),
        _ => listen,
    }
}

/// Whether a relay on `listen` completes a WebSocket upgrade in time. The
/// probe sends no hello, so the relay drops it without registering anything.
async fn answers(listen: SocketAddr) -> bool {
    let target = health_target(listen);
    let upgrade = async {
        let stream = TcpStream::connect(target).await.ok()?;
        let (mut socket, _) = tokio_tungstenite::client_async(format!("ws://{target}/"), stream)
            .await
            .ok()?;
        let _ = socket.close(None).await;
        Some(())
    };
    matches!(
        tokio::time::timeout(HEALTH_CHECK_TIMEOUT, upgrade).await,
        Ok(Some(()))
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn parse(args: &[&str]) -> Plan {
        Args::try_parse_from(["copypaste-relay"].iter().chain(args))
            .unwrap()
            .plan()
    }

    #[test]
    fn empty_values_turn_the_token_and_the_observer_off() {
        let plan = parse(&["--token", "", "--udp-listen", "", "--udp-public", ""]);
        assert_eq!(plan.config.token, None);
        assert_eq!(plan.udp_listen, None);
        assert_eq!(plan.udp_public, None);

        let plan = parse(&["--token", "s3cret", "--udp-listen", "0.0.0.0:3478"]);
        assert_eq!(plan.config.token.as_deref(), Some("s3cret"));
        assert_eq!(plan.udp_listen.as_deref(), Some("0.0.0.0:3478"));
    }

    #[test]
    fn limits_convert_to_bytes() {
        let plan = parse(&["--session-mib", "2", "--rate-kib", "0"]);
        assert_eq!(plan.config.session_bytes, 2 * 1024 * 1024);
        assert_eq!(plan.config.session_bytes_per_sec, 0);
    }

    #[test]
    fn health_checks_reach_a_wildcard_listener_on_loopback() {
        let any: SocketAddr = "0.0.0.0:8080".parse().unwrap();
        assert_eq!(health_target(any), "127.0.0.1:8080".parse().unwrap());
        let any6: SocketAddr = "[::]:8080".parse().unwrap();
        assert_eq!(health_target(any6), "[::1]:8080".parse().unwrap());
        let fixed: SocketAddr = "192.0.2.4:9000".parse().unwrap();
        assert_eq!(health_target(fixed), fixed);
    }

    #[tokio::test]
    async fn the_health_check_passes_only_while_a_relay_listens() {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let (stop, stopped) = tokio::sync::oneshot::channel::<()>();
        let relay = tokio::spawn(serve(listener, Config::default(), async {
            let _ = stopped.await;
        }));
        assert!(answers(addr).await);
        let _ = stop.send(());
        relay.await.unwrap();
        assert!(!answers(addr).await);
    }
}
