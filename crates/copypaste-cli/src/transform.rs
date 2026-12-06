//! `copypaste-cli transform run`: transform text and print the result.
//!
//! Two requests: the catalogue names each transform's current version, then
//! the run returns the text without touching the clipboard or history.

use copypaste_ipc::clips::Delivered;
use copypaste_ipc::transforms::{
    TransformAction, TransformInfo, TransformOp, TransformSource, TransformStep, TransformSteps,
};
use copypaste_ipc::{Method, ResponseData};
use serde_json::Value;

use crate::cli::Sample;
use crate::client::{self, expect_data};
use crate::error::CliError;
use crate::{out, out_exact, read_piped_text, secret_refusal};

/// Transform names and descriptions come back in this locale.
pub(crate) const LOCALE: &str = "en";

pub(crate) async fn run(
    transforms: &[String],
    pipeline: Option<&str>,
    params: &[(String, Value)],
    sample: &Sample,
    json: bool,
) -> Result<(), CliError> {
    let steps_or_pipeline = match pipeline {
        Some(id) => TransformSteps::Pipeline { id: id.into() },
        None => TransformSteps::Steps {
            steps: steps(transforms, params).await?,
        },
    };
    let source = match (&sample.text, &sample.item) {
        (Some(text), _) => TransformSource::Text { text: text.clone() },
        (None, Some(id)) => TransformSource::Clip { id: id.clone() },
        (None, None) => match read_piped_text()? {
            Some(text) => TransformSource::Text { text },
            None => TransformSource::Clipboard,
        },
    };
    let response = client::request(Method::Transforms {
        op: TransformOp::Run {
            source,
            steps_or_pipeline,
            action: TransformAction::Return,
            bypass_default: false,
        },
    })
    .await?;
    if json {
        let text = serde_json::to_string_pretty(&response)
            .map_err(|e| CliError::local(format!("could not render the reply as JSON: {e}")))?;
        out(&text);
    }
    let data = client::into_data(response)
        .map_err(|error| secret_refusal(sample.item.is_some(), error))?;
    let delivered: Delivered = expect_data!(data, ResponseData::Delivered, "transformed text")?;
    if !json {
        out_exact(&delivered.text.unwrap_or_default());
    }
    Ok(())
}

/// The catalogue, then one step per id at its current version.
async fn steps(ids: &[String], params: &[(String, Value)]) -> Result<Vec<TransformStep>, CliError> {
    if !params.is_empty() && ids.len() != 1 {
        return Err(CliError::local("--param needs exactly one transform"));
    }
    let catalogue = client::into_data(
        client::request(Method::Transforms {
            op: TransformOp::Catalogue {
                locale: LOCALE.into(),
            },
        })
        .await?,
    )?;
    let catalogue = expect_data!(catalogue, ResponseData::TransformCatalogue, "transforms")?;
    build_steps(&catalogue, ids, params)
}

/// Parameters apply to a single transform only, so which one they belong to
/// is never a guess.
fn build_steps(
    catalogue: &[TransformInfo],
    ids: &[String],
    params: &[(String, Value)],
) -> Result<Vec<TransformStep>, CliError> {
    let params_json = if params.is_empty() {
        String::new()
    } else {
        Value::Object(params.iter().cloned().collect()).to_string()
    };
    ids.iter()
        .map(|id| {
            let info = catalogue
                .iter()
                .find(|info| info.id == *id)
                .ok_or_else(|| {
                    CliError::local(format!(
                        "no transform {id}; `copypaste-cli transform list` shows them"
                    ))
                })?;
            Ok(TransformStep {
                transform_id: info.id.clone(),
                version: info.version,
                params_json: params_json.clone(),
                enabled: true,
            })
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;
    use copypaste_ipc::transforms::TransformFlags;

    fn info(id: &str, version: u32) -> TransformInfo {
        TransformInfo {
            id: id.into(),
            version,
            category: String::new(),
            name: id.into(),
            description: String::new(),
            example_in: String::new(),
            example_out: String::new(),
            keywords: Vec::new(),
            params: Vec::new(),
            flags: TransformFlags::default(),
        }
    }

    #[test]
    fn steps_take_the_catalogue_version_and_the_given_parameters() {
        let catalogue = [info("upper", 3), info("trim", 1)];
        let steps = build_steps(
            &catalogue,
            &["trim".into()],
            &[("mode".into(), Value::from("both"))],
        )
        .expect("known transform");
        assert_eq!(steps[0].version, 1);
        assert_eq!(steps[0].params_json, r#"{"mode":"both"}"#);
        let unknown = build_steps(&catalogue, &["nope".into()], &[]).unwrap_err();
        assert!(unknown.user_message().contains("transform list"));
    }
}
