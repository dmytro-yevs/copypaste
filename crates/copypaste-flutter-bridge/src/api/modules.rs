//! Installed modules: list, install, update, enable, prompts and invoke.

use copypaste_ipc::{Method, ResponseData};

use super::RuntimeError;
use crate::client;

async fn module_request(operation: copypaste_ipc::ModuleOperation) -> Result<String, RuntimeError> {
    let response = client::request(Method::Modules { operation }).await?;
    match response.data {
        Some(ResponseData::Modules { json }) => Ok(json),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn modules_list() -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::List).await
}

pub async fn module_install(package_path: String) -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Install { package_path }).await
}

pub async fn module_stage_update(
    id: String,
    package_path: String,
    app_version: String,
) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::StageUpdate {
        id,
        package_path,
        app_version,
    })
    .await
    .map(|_| ())
}

/// Enabling echoes every declared capability the user confirmed, by its wire
/// name (`history_read`, …).
pub async fn module_set_enabled(
    id: String,
    enabled: bool,
    capabilities: Vec<String>,
) -> Result<(), RuntimeError> {
    let capabilities = capabilities
        .into_iter()
        .map(|name| serde_json::from_value(serde_json::Value::String(name)))
        .collect::<Result<_, _>>()
        .map_err(|_| RuntimeError::internal())?;
    module_request(copypaste_ipc::ModuleOperation::SetEnabled {
        id,
        enabled,
        capabilities,
    })
    .await
    .map(|_| ())
}

/// The app UI locale for module strings, such as `uk` or `en-US`.
pub async fn module_set_locale(locale: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::SetLocale { locale })
        .await
        .map(|_| ())
}

/// JSON list of the module prompts waiting for the user.
pub async fn module_prompts() -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Prompts).await
}

/// `None` dismisses the prompt.
pub async fn module_answer_prompt(
    prompt_id: String,
    choice: Option<String>,
) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::AnswerPrompt { prompt_id, choice })
        .await
        .map(|_| ())
}

pub async fn module_set_preferences(id: String, values_json: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::SetPreferences { id, values_json })
        .await
        .map(|_| ())
}

pub async fn module_remove(id: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Remove { id })
        .await
        .map(|_| ())
}

pub async fn module_invoke(
    id: String,
    command: String,
    arguments_json: String,
) -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Invoke {
        id,
        command,
        arguments_json,
    })
    .await
}
