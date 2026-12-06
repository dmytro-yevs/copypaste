use super::protocol::{read_frame, write_frame, InferenceReply, InferenceRequest};
use crate::{
    bridge::HostAccess,
    native::{LoadSpec, ModuleInstance},
    package::PackageVerifier,
    ModuleError,
};
use copypaste_module_sdk::resolve_fields;
use std::io::{Read, Write};

/// Serves authenticated search and OCR modules over an inherited private channel.
/// EOF ends the worker; no database, key store, clipboard, or listener is opened.
pub fn run_inference_worker(
    mut reader: impl Read,
    mut writer: impl Write,
) -> Result<(), ModuleError> {
    let instance = ModuleInstance::new("inference", Default::default());
    let mut context_key = None;
    while let Some(request) = read_frame::<InferenceRequest>(&mut reader)? {
        let key = serde_json::to_vec(&(
            &request.package_dir,
            &request.data_dir,
            &request.id,
            &request.invocation.command,
            &request.invocation.preferences,
        ))
        .map_err(|_| ModuleError::State)?;
        if context_key
            .as_ref()
            .is_some_and(|previous| previous != &key)
        {
            return Err(ModuleError::State);
        }
        context_key = Some(key);
        let reply: InferenceReply = invoke(&instance, &request)
            .map_err(|_| "The inference worker could not complete the request.".into());
        write_frame(&mut writer, &reply)?;
    }
    Ok(())
}

fn invoke(
    instance: &ModuleInstance,
    request: &InferenceRequest,
) -> Result<copypaste_module_sdk::ModuleOutput, ModuleError> {
    // The worker runs as this application's own signed binary, so whoever
    // starts it must not choose the key its code is verified with.
    if !trusted_key(&request.identity.public_key) {
        return Err(ModuleError::State);
    }
    let verifier = PackageVerifier::new(
        &request.identity.public_key,
        &request.identity.app_version,
        request.identity.target,
    )?;
    let manifest = verifier.installed(&request.package_dir, false)?;
    let allowed = manifest
        .search_provider
        .as_ref()
        .is_some_and(|provider| provider.command == request.invocation.command)
        || super::is_ocr_command(&manifest.id, &request.invocation.command);
    if manifest.id != request.id || !allowed {
        return Err(ModuleError::State);
    }
    let command = manifest
        .commands
        .iter()
        .find(|command| command.id == request.invocation.command)
        .ok_or(ModuleError::State)?;
    resolve_fields(&command.arguments, &request.invocation.arguments)?;
    resolve_fields(&manifest.preferences, &request.invocation.preferences)?;
    instance.invoke(
        LoadSpec {
            verifier: &verifier,
            package_dir: &request.package_dir,
            data_dir: &request.data_dir,
            preferences: &request.invocation.preferences,
            access: HostAccess {
                sync: None,
                sync_provider: false,
                capabilities: Vec::new(),
                preference_fields: Vec::new(),
                storage: None,
                provides: Vec::new(),
            },
        },
        &request.invocation,
    )
}

/// Only the release key, unless tests sign packages with their own.
fn trusted_key(public_key: &str) -> bool {
    cfg!(feature = "test-support") || public_key == crate::MODULE_RELEASE_PUBLIC_KEY
}

#[cfg(all(test, not(feature = "test-support")))]
mod tests {
    use super::*;

    #[test]
    fn a_worker_refuses_packages_signed_by_a_key_its_caller_chose() {
        assert!(trusted_key(crate::MODULE_RELEASE_PUBLIC_KEY));
        assert!(!trusted_key(
            "RWQf6LRCGA9i53mlYecO4IzT51TGPpvWucNSCh1CBM0QTaLn73Y7GFO3"
        ));
    }
}
