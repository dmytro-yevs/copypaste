//! Space key envelopes: immutable rows, one per epoch, sender and recipient;
//! and signed announcements, one per epoch and signer.
use super::{RestError, SupabaseRest};
use copypaste_sync::space::{
    SpaceAnnouncement, SpaceEnvelope, ANNOUNCEMENT_PAGE_SIZE, MAX_ANNOUNCEMENT_BYTES,
    RECOVERY_RECIPIENT,
};

pub const SPACE_TABLE: &str = "space_key_envelopes";
pub const SPACE_PAGE_SIZE: usize = 64;
pub const SPACE_INDEX_SIZE: usize = 512;
const COLUMNS: &str = "epoch,sender,recipient,nonce,ciphertext";
pub const ANNOUNCEMENT_TABLE: &str = "space_key_announcements";
const ANNOUNCEMENT_COLUMNS: &str = "epoch,signer,statement";

#[derive(Debug, Clone, PartialEq, Eq, serde::Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SpaceIndexEntry {
    pub sender: String,
    pub recipient: String,
}

fn valid_id(id: &str) -> Result<(), RestError> {
    if id.is_empty()
        || id.len() > 128
        || !id
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
    {
        return Err(RestError::Malformed);
    }
    Ok(())
}

impl SupabaseRest {
    /// Envelopes for this device and recovery envelopes, newest epoch first.
    pub async fn fetch_space_envelopes(
        &self,
        token: &str,
        device_id: &str,
    ) -> Result<Vec<SpaceEnvelope>, RestError> {
        valid_id(device_id)?;
        let url = self.config.endpoint(&format!("/rest/v1/{SPACE_TABLE}"));
        let query = [
            ("select", COLUMNS.to_owned()),
            (
                "recipient",
                format!("in.({device_id},{RECOVERY_RECIPIENT})"),
            ),
            ("order", "epoch.desc".to_owned()),
            ("limit", SPACE_PAGE_SIZE.to_string()),
        ];
        let body = self
            .fetch_capped(
                token,
                &url,
                &query,
                SPACE_PAGE_SIZE * (copypaste_sync::space::MAX_ENVELOPE_CIPHERTEXT + 512),
            )
            .await?;
        let rows: Vec<SpaceEnvelope> =
            serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        if rows.len() > SPACE_PAGE_SIZE {
            return Err(RestError::Malformed);
        }
        Ok(rows
            .into_iter()
            .filter(|row| {
                row.is_valid()
                    && (row.recipient == device_id || row.recipient == RECOVERY_RECIPIENT)
            })
            .collect())
    }
    /// The highest epoch any envelope of the account names. Anyone who can
    /// write the account's rows can name any epoch, so this stops uploads only
    /// while a device's group does not sign its epochs, and it never makes a
    /// device trust a key.
    pub async fn newest_space_epoch(&self, token: &str) -> Result<Option<u64>, RestError> {
        #[derive(serde::Deserialize)]
        #[serde(deny_unknown_fields)]
        struct Newest {
            epoch: u64,
        }
        let url = self.config.endpoint(&format!("/rest/v1/{SPACE_TABLE}"));
        let query = [
            ("select", "epoch".to_owned()),
            ("order", "epoch.desc".to_owned()),
            ("limit", "1".to_owned()),
        ];
        let body = self.fetch_capped(token, &url, &query, 256).await?;
        let rows: Vec<Newest> = serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        if rows.len() > 1 {
            return Err(RestError::Malformed);
        }
        Ok(rows.first().map(|row| row.epoch))
    }
    /// Who already has an envelope for `epoch`.
    pub async fn fetch_space_index(
        &self,
        token: &str,
        epoch: u64,
    ) -> Result<Vec<SpaceIndexEntry>, RestError> {
        let url = self.config.endpoint(&format!("/rest/v1/{SPACE_TABLE}"));
        let query = [
            ("select", "sender,recipient".to_owned()),
            ("epoch", format!("eq.{epoch}")),
            ("limit", SPACE_INDEX_SIZE.to_string()),
        ];
        let body = self
            .fetch_capped(token, &url, &query, SPACE_INDEX_SIZE * 512)
            .await?;
        let rows: Vec<SpaceIndexEntry> =
            serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        if rows.len() > SPACE_INDEX_SIZE {
            return Err(RestError::Malformed);
        }
        Ok(rows)
    }
    pub async fn insert_space_envelopes(
        &self,
        token: &str,
        rows: &[SpaceEnvelope],
    ) -> Result<(), RestError> {
        if rows.is_empty() || rows.len() > SPACE_PAGE_SIZE || rows.iter().any(|row| !row.is_valid())
        {
            return Err(RestError::InvalidItem {
                reason: "invalid space envelope",
            });
        }
        let url = self.config.endpoint(&format!("/rest/v1/{SPACE_TABLE}"));
        self.send(token, || {
            self.http
                .post(url.clone())
                .query(&[("on_conflict", "user_id,epoch,sender,recipient")])
                .header("Prefer", "resolution=ignore-duplicates,return=minimal")
                .json(rows)
        })
        .await?;
        Ok(())
    }
    /// Signed announcements of `from_epoch` and later ones, newest first.
    pub async fn fetch_space_announcements(
        &self,
        token: &str,
        from_epoch: u64,
    ) -> Result<Vec<SpaceAnnouncement>, RestError> {
        let url = self
            .config
            .endpoint(&format!("/rest/v1/{ANNOUNCEMENT_TABLE}"));
        let query = [
            ("select", ANNOUNCEMENT_COLUMNS.to_owned()),
            ("epoch", format!("gte.{from_epoch}")),
            ("order", "epoch.desc,signer.asc".to_owned()),
            ("limit", ANNOUNCEMENT_PAGE_SIZE.to_string()),
        ];
        // A statement is JSON inside a JSON string: every quote is escaped.
        let body = self
            .fetch_capped(
                token,
                &url,
                &query,
                ANNOUNCEMENT_PAGE_SIZE * (2 * MAX_ANNOUNCEMENT_BYTES + 512),
            )
            .await?;
        let rows: Vec<SpaceAnnouncement> =
            serde_json::from_slice(&body).map_err(|_| RestError::Malformed)?;
        if rows.len() > ANNOUNCEMENT_PAGE_SIZE {
            return Err(RestError::Malformed);
        }
        Ok(rows
            .into_iter()
            .filter(SpaceAnnouncement::is_valid)
            .collect())
    }
    /// Stores one announcement; an existing one of the same epoch and signer
    /// stays as it is.
    pub async fn insert_space_announcement(
        &self,
        token: &str,
        row: &SpaceAnnouncement,
    ) -> Result<(), RestError> {
        if !row.is_valid() {
            return Err(RestError::InvalidItem {
                reason: "invalid space announcement",
            });
        }
        let url = self
            .config
            .endpoint(&format!("/rest/v1/{ANNOUNCEMENT_TABLE}"));
        self.send(token, || {
            self.http
                .post(url.clone())
                .query(&[("on_conflict", "user_id,epoch,signer")])
                .header("Prefer", "resolution=ignore-duplicates,return=minimal")
                .json(std::slice::from_ref(row))
        })
        .await?;
        Ok(())
    }
    /// Removes this device's announcements of epochs before `before_epoch`.
    pub async fn delete_space_announcements(
        &self,
        token: &str,
        signer: &str,
        before_epoch: u64,
    ) -> Result<(), RestError> {
        valid_id(signer)?;
        let url = self
            .config
            .endpoint(&format!("/rest/v1/{ANNOUNCEMENT_TABLE}"));
        let query = [
            ("signer", format!("eq.{signer}")),
            ("epoch", format!("lt.{before_epoch}")),
        ];
        self.send(token, || {
            self.http
                .delete(url.clone())
                .query(&query)
                .header("Prefer", "return=minimal")
        })
        .await?;
        Ok(())
    }
    /// Removes this device's envelopes of epochs before `epoch`.
    pub async fn delete_space_envelopes(
        &self,
        token: &str,
        sender: &str,
        before_epoch: u64,
    ) -> Result<(), RestError> {
        valid_id(sender)?;
        let url = self.config.endpoint(&format!("/rest/v1/{SPACE_TABLE}"));
        let query = [
            ("sender", format!("eq.{sender}")),
            ("epoch", format!("lt.{before_epoch}")),
        ];
        self.send(token, || {
            self.http
                .delete(url.clone())
                .query(&query)
                .header("Prefer", "return=minimal")
        })
        .await?;
        Ok(())
    }
}
