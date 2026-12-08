//! Removing an account's cloud data, or the account itself.
//!
//! The deployment side is `supabase/migrations/*_account_removal.sql`: each
//! function acts only on `auth.uid()` and is not executable by `anon`. File
//! objects live in Storage, which refuses SQL deletes, so the caller removes
//! the objects [`SupabaseRest::cloud_file_names`] lists before the rows.
use super::body::{read_capped, BodyError};
use super::{RestError, SupabaseRest};

pub const PURGE_FUNCTION: &str = "delete_my_cloud_data";
pub const DELETE_ACCOUNT_FUNCTION: &str = "delete_my_account";
pub const FILE_NAMES_FUNCTION: &str = "cloud_file_names";
/// The bucket policy caps an account at 512 objects; the function returns at
/// most this many names per call.
pub const MAX_FILE_NAMES: usize = 1024;
const FILE_NAME_BYTES: usize = 160;

#[derive(serde::Deserialize)]
struct FileName {
    name: String,
}

impl SupabaseRest {
    /// Removes every row of the caller's account. Repeating it is harmless.
    pub async fn purge_account_data(&self, token: &str) -> Result<(), RestError> {
        self.call(token, PURGE_FUNCTION).await
    }

    /// Removes the caller's rows and then the account. Every session of the
    /// account ends with it.
    pub async fn delete_account(&self, token: &str) -> Result<(), RestError> {
        self.call(token, DELETE_ACCOUNT_FUNCTION).await
    }

    /// Names of the caller's file objects.
    pub async fn cloud_file_names(&self, token: &str) -> Result<Vec<String>, RestError> {
        let url = self
            .config
            .endpoint(&format!("/rest/v1/rpc/{FILE_NAMES_FUNCTION}"));
        let body = self
            .send_reading(
                token,
                || {
                    self.http
                        .post(url.clone())
                        .header("Accept", "application/json")
                        .json(&serde_json::json!({}))
                },
                |response| async move {
                    read_capped(response, MAX_FILE_NAMES * FILE_NAME_BYTES)
                        .await
                        .map_err(|error| match error {
                            BodyError::TooLarge => RestError::Malformed,
                            BodyError::Network(error) => RestError::from_reqwest(error),
                        })
                },
            )
            .await?;
        let rows: Vec<FileName> =
            serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        if rows.len() > MAX_FILE_NAMES {
            return Err(RestError::Malformed);
        }
        Ok(rows.into_iter().map(|row| row.name).collect())
    }

    async fn call(&self, token: &str, function: &str) -> Result<(), RestError> {
        let url = self.config.endpoint(&format!("/rest/v1/rpc/{function}"));
        self.send(token, || {
            self.http
                .post(url.clone())
                .header("Prefer", "return=minimal")
                .json(&serde_json::json!({}))
        })
        .await
    }
}

#[cfg(test)]
mod tests {
    use super::super::testkit::{client, TOKEN};
    use crate::auth::stub::{header, Reply, Stub};
    use crate::rest::RestError;

    #[tokio::test]
    async fn removals_call_the_account_functions_with_the_user_token() {
        let stub = Stub::start(
            vec![
                Reply::json(200, r#"[{"name":"u/0123/00000"},{"name":"u/0123/00001"}]"#),
                Reply::empty(204),
                Reply::empty(204),
            ],
            3,
        )
        .await;
        let rest = client(&stub);
        assert_eq!(
            rest.cloud_file_names(TOKEN).await.unwrap(),
            ["u/0123/00000", "u/0123/00001"]
        );
        rest.purge_account_data(TOKEN).await.unwrap();
        rest.delete_account(TOKEN).await.unwrap();

        let requests = stub.requests().await;
        let paths: Vec<_> = requests.iter().map(|r| r.url.path().to_owned()).collect();
        assert_eq!(
            paths,
            [
                "/rest/v1/rpc/cloud_file_names",
                "/rest/v1/rpc/delete_my_cloud_data",
                "/rest/v1/rpc/delete_my_account"
            ]
        );
        for request in &requests {
            assert_eq!(request.method.as_str(), "POST");
            assert_eq!(
                header(request, "authorization"),
                Some(format!("Bearer {TOKEN}").as_str())
            );
        }
    }

    #[tokio::test]
    async fn a_refused_purge_is_reported_and_not_retried() {
        let stub = Stub::start(vec![Reply::json(403, r#"{"code":"42501"}"#)], 1).await;
        let err = client(&stub).purge_account_data(TOKEN).await.unwrap_err();
        assert!(matches!(err, RestError::Forbidden), "{err:?}");
    }
}
