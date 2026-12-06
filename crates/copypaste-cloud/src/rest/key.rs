//! The account's sync key descriptor: which Argon2id parameter set its
//! passphrase uses and a check value that verifies only under that key.
use super::{RestError, SupabaseRest};
use crate::crypto::key::{key_check, Kdf, SyncKey};

pub const KEY_TABLE: &str = "sync_key_descriptors";

#[derive(Debug, Clone, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
#[serde(deny_unknown_fields)]
pub struct KeyDescriptor {
    pub kdf: u16,
    pub key_check: String,
}

impl KeyDescriptor {
    pub fn new(key: &SyncKey, kdf: Kdf) -> Self {
        Self {
            kdf: kdf.id(),
            key_check: key_check(key, kdf),
        }
    }
    fn validate(&self) -> Result<(), RestError> {
        if self.kdf == 0
            || self.key_check.len() != 64
            || !self
                .key_check
                .bytes()
                .all(|b| b.is_ascii_digit() || (b'a'..=b'f').contains(&b))
        {
            return Err(RestError::Malformed);
        }
        Ok(())
    }
}

impl SupabaseRest {
    /// `None` for an account that has none yet. A project without the table
    /// answers `RestError::Rejected { status: 404 }`.
    pub async fn fetch_key_descriptor(
        &self,
        token: &str,
    ) -> Result<Option<KeyDescriptor>, RestError> {
        let url = self.config.endpoint(&format!("/rest/v1/{KEY_TABLE}"));
        let query = [
            ("select", "kdf,key_check".to_owned()),
            ("limit", "2".to_owned()),
        ];
        let body = self.fetch_capped(token, &url, &query, 1024).await?;
        let rows: Vec<KeyDescriptor> =
            serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        match rows.as_slice() {
            [] => Ok(None),
            [row] => row.validate().map(|()| Some(row.clone())),
            _ => Err(RestError::Malformed),
        }
    }
    /// Stores the descriptor; `replace` overwrites the account's current one.
    pub async fn put_key_descriptor(
        &self,
        token: &str,
        descriptor: &KeyDescriptor,
        replace: bool,
    ) -> Result<(), RestError> {
        descriptor.validate()?;
        let url = self.config.endpoint(&format!("/rest/v1/{KEY_TABLE}"));
        let resolution = if replace {
            "resolution=merge-duplicates,return=minimal"
        } else {
            "resolution=ignore-duplicates,return=minimal"
        };
        self.send(token, || {
            self.http
                .post(url.clone())
                .query(&[("on_conflict", "user_id")])
                .header("Prefer", resolution)
                .json(descriptor)
        })
        .await?;
        Ok(())
    }
}
