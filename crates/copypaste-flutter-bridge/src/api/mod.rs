//! Flutter-facing runtime API.
//!
//! DTOs deliberately contain only safe display data. Generated pairing
//! credentials and SAS values remain in protected platform adapters. The sole
//! secret input is a user-entered join code submitted from protected UI.

use copypaste_ipc::{Method, ResponseData};

use crate::client;
use clips::{clip, Clip};

pub mod applications;
pub mod backup;
pub mod clips;
pub mod cloud;
pub mod device_sync;
pub mod devices;
pub mod diagnostics;
pub mod error;
pub mod files;
pub mod handler;
pub mod history;
pub mod history_import;
pub mod modules;
pub mod pairing;
pub mod paste_queue;
pub mod relay;
pub mod rules;
pub mod runtime;
pub mod settings;
pub mod space;
pub mod storage;
pub mod transforms;

pub(crate) use error::RuntimeError;

/// The payload of one successful reply.
pub(crate) async fn request_data(method: Method) -> Result<ResponseData, RuntimeError> {
    client::request(method)
        .await?
        .data
        .ok_or_else(RuntimeError::internal)
}

/// The `$variant` payload of a reply to `$method`, or an internal error.
macro_rules! expect_data {
    ($method:expr, $variant:path) => {
        match crate::api::request_data($method).await? {
            $variant(value) => value,
            _ => return Err(crate::api::RuntimeError::internal()),
        }
    };
}
pub(crate) use expect_data;

pub(crate) async fn item_response(method: Method) -> Result<Clip, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Item(item)) => Ok(clip(item)),
        _ => Err(RuntimeError::internal()),
    }
}

pub(crate) async fn empty_response(method: Method) -> Result<(), RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Empty {}) => Ok(()),
        _ => Err(RuntimeError::internal()),
    }
}
