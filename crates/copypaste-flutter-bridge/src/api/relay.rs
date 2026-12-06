//! Relay addresses: which ones the app accepts, and whether a relay answers.
//!
//! Both run in the app process. Neither touches history or pairing keys, and
//! a test registers nothing on the relay.

use copypaste_p2p::relay::{probe, RelayConfig};
use copypaste_p2p::{RelayConfigError, RelayStatus};

/// A relay address the user typed, pasted, scanned or opened as a link.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct RelayAddressCheck {
    /// What to save, token included; absent when the input is refused.
    pub address: Option<String>,
    /// The relay's host, for display.
    pub host: Option<String>,
    /// Refused because it is `ws://` to a host outside the local network.
    pub insecure: bool,
}

/// What a relay answered to a test connection.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelayTestResult {
    Reachable,
    Unauthorized,
    Unreachable,
    Invalid,
    Insecure,
}

#[flutter_rust_bridge::frb(sync)]
pub fn check_relay_address(input: String) -> RelayAddressCheck {
    match RelayConfig::parse(&input) {
        Ok(config) => RelayAddressCheck {
            address: Some(config.address()),
            host: Some(config.host()),
            insecure: false,
        },
        Err(error) => RelayAddressCheck {
            address: None,
            host: None,
            insecure: error == RelayConfigError::Insecure,
        },
    }
}

pub async fn test_relay_address(input: String) -> RelayTestResult {
    let config = match RelayConfig::parse(&input) {
        Ok(config) => config,
        Err(RelayConfigError::Invalid) => return RelayTestResult::Invalid,
        Err(RelayConfigError::Insecure) => return RelayTestResult::Insecure,
    };
    match probe(&config).await {
        RelayStatus::Connected => RelayTestResult::Reachable,
        RelayStatus::Unauthorized => RelayTestResult::Unauthorized,
        RelayStatus::Off | RelayStatus::Connecting | RelayStatus::Unreachable => {
            RelayTestResult::Unreachable
        }
    }
}
