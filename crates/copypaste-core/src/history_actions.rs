//! Authenticated copy and save policy shared by all platform hosts.
use crate::history_error::HistoryError;
use crate::history_item::{self, ItemOrigin};
use crate::ingest::IngestError;
use crate::{ClipboardPayload, ItemKey, Keyring, Store, StoredItem};
use std::path::Path;

pub struct OpenedItem {
    row: StoredItem,
    payload: ClipboardPayload,
    image_as_file: bool,
}

impl OpenedItem {
    pub fn row(&self) -> &StoredItem {
        &self.row
    }
    /// Copy a large image as its file, for a clipboard that cannot hold it.
    pub fn with_image_as_file(self) -> Self {
        Self {
            image_as_file: true,
            ..self
        }
    }
    pub fn into_item(self, origin: &ItemOrigin, local_device_id: &str) -> copypaste_ipc::Item {
        history_item::from_payload(&self.row, &self.payload, origin, local_device_id, false)
    }
}

pub fn open(store: &Store, key: &ItemKey, id: &str) -> Result<OpenedItem, HistoryError> {
    let row = store
        .get(id)
        .map_err(HistoryError::Store)?
        .ok_or(HistoryError::NotFound)?;
    let payload = ClipboardPayload::open(&row, key).map_err(HistoryError::Decrypt)?;
    if oversized_text(&payload) {
        return Err(HistoryError::ContentTooLarge);
    }
    Ok(OpenedItem {
        row,
        payload,
        image_as_file: false,
    })
}

pub fn oversized_text(payload: &ClipboardPayload) -> bool {
    matches!(payload, ClipboardPayload::Text(_))
        && payload.byte_len() > copypaste_ipc::MAX_CONTENT_BYTES
}

pub struct CopyOptions<'a> {
    pub origin: &'a ItemOrigin,
    pub local_device_id: &'a str,
    pub plain_text: bool,
    pub allow_content_uri: bool,
    pub max_file_size_bytes: u64,
}

/// Owns staged plaintext until the native clipboard writer has consumed it.
pub struct PreparedCopy {
    pub item: copypaste_ipc::Item,
    pub content_type: String,
    payload: ClipboardPayload,
    staged: Option<crate::file_transfer::PreparedFileCopy>,
    extras: Vec<crate::Representation>,
    pin: Option<PinnedSource>,
}

/// A copied text pin, recorded in History as its own row once the copy lands.
struct PinnedSource {
    row: StoredItem,
    local_device_id: String,
}

impl PreparedCopy {
    pub fn payload(&self) -> &ClipboardPayload {
        self.staged
            .as_ref()
            .map_or(&self.payload, |file| &file.payload)
    }

    /// The copy's other forms, written with the payload so the target picks
    /// the richest it supports. Empty for a plain-text copy.
    pub fn extras(&self) -> &[crate::Representation] {
        &self.extras
    }

    /// Whether this is an image that history keeps as a file for its size.
    pub fn is_large_image(&self) -> bool {
        self.item.content_type == copypaste_ipc::content_type::FILE
            && matches!(self.payload, ClipboardPayload::Image { .. })
    }
}

pub fn prepare_copy(
    store: &Store,
    key: &ItemKey,
    opened: OpenedItem,
    options: CopyOptions<'_>,
) -> Result<PreparedCopy, HistoryError> {
    let OpenedItem {
        row,
        mut payload,
        image_as_file,
    } = opened;
    if options.plain_text && !matches!(payload, ClipboardPayload::Text(_)) {
        return Err(HistoryError::Unsupported);
    }
    let item = history_item::from_payload(
        &row,
        &payload,
        options.origin,
        options.local_device_id,
        false,
    );
    if options.plain_text {
        if let ClipboardPayload::Text(text) = &mut payload {
            *text = crate::rich_text::plain_text(&row.content_type, text)?.into();
        }
    } else if !options.allow_content_uri && !image_as_file {
        // Android publishes the file itself under its image type.
        if let Some(image) = crate::file_transfer::clipboard_image(store, key, &row, &payload)? {
            payload = image;
        }
    }
    let references = if crate::file_transfer::offer(&payload).is_some() {
        store
            .file_references(&row.id)
            .map_err(crate::file_transfer::FileTransferError::from)?
    } else {
        Vec::new()
    };
    let local_reference = !references.is_empty();
    let staged = if options.plain_text || crate::file_transfer::offer(&payload).is_none() {
        None
    } else if local_reference {
        crate::file_transfer::kept_copies(store, key, &row, &payload)?
    } else {
        crate::file_transfer::prepare_copy(store, key, &row, options.max_file_size_bytes)?
    };
    if let ClipboardPayload::File {
        metadata: Some(metadata),
        bytes,
    } = &mut payload
    {
        let available = crate::origin_or(&row.origin_device_id, options.local_device_id)
            == options.local_device_id
            && metadata.source_reference.as_deref().is_some_and(|source| {
                (options.allow_content_uri && source.starts_with("content://"))
                    || history_item::source_available(source)
            });
        if !available {
            metadata.source_reference = None;
        }
        if local_reference && staged.is_none() {
            if !available {
                return Err(crate::file_transfer::FileTransferError::SourceMissing.into());
            }
            // Native paste-back publishes the original reference, not the
            // encrypted offer descriptor or a newly materialized file body.
            bytes.clear();
            metadata.transfer = None;
            metadata.more_references = references
                .into_iter()
                .skip(1)
                .map(|(reference, _, _)| reference)
                .collect();
            if !metadata.more_references.iter().all(|source| {
                (options.allow_content_uri && source.starts_with("content://"))
                    || history_item::source_available(source)
            }) {
                return Err(crate::file_transfer::FileTransferError::SourceMissing.into());
            }
        }
    }
    let extras = if options.plain_text
        || !matches!(
            payload,
            ClipboardPayload::Text(_) | ClipboardPayload::Image { .. }
        ) {
        Vec::new()
    } else {
        crate::representations::open_all(store, key, &row.id).map_err(HistoryError::Store)?
    };
    let content_type = if options.plain_text {
        copypaste_ipc::content_type::TEXT.to_owned()
    } else if let ClipboardPayload::Image { content_type, .. } = &payload {
        content_type.clone()
    } else {
        row.content_type.clone()
    };
    let pin = (row.pinned && matches!(payload, ClipboardPayload::Text(_))).then(|| PinnedSource {
        row: StoredItem {
            content_ciphertext: Vec::new(),
            ..row
        },
        local_device_id: options.local_device_id.to_owned(),
    });
    Ok(PreparedCopy {
        item,
        content_type,
        payload,
        staged,
        extras,
        pin,
    })
}

/// Commit recency only after the platform has successfully written the clipboard.
/// A copied pin keeps its slot; the text it put there becomes a History row.
pub fn finish_copy(
    store: &Store,
    keyring: &Keyring,
    settings: &dyn Fn() -> copypaste_ipc::ConfigData,
    mut prepared: PreparedCopy,
    origin_of: impl FnOnce(&StoredItem) -> ItemOrigin,
) -> Result<copypaste_ipc::Item, HistoryError> {
    if let (Some(pin), ClipboardPayload::Text(text)) = (&prepared.pin, prepared.payload()) {
        if let Some(row) = record_pinned_copy(
            store,
            keyring,
            settings,
            &pin.row,
            text.as_str(),
            &prepared.content_type,
            prepared.extras(),
        )? {
            let origin = origin_of(&row);
            return Ok(history_item::from_payload(
                &row,
                prepared.payload(),
                &origin,
                &pin.local_device_id,
                false,
            ));
        }
    }
    prepared.item.created_at = note_copy(store, &prepared.item.id)?;
    Ok(prepared.item)
}

/// Records text copied from a pin through the capture path, with the pin's
/// privacy and source app. `None` when that path refuses the text.
fn record_pinned_copy(
    store: &Store,
    keyring: &Keyring,
    settings: &dyn Fn() -> copypaste_ipc::ConfigData,
    pin: &StoredItem,
    text: &str,
    content_type: &str,
    extras: &[crate::Representation],
) -> Result<Option<StoredItem>, HistoryError> {
    let metadata = pin
        .payload_metadata
        .as_deref()
        .and_then(|json| crate::PayloadMetadata::from_json(json, &pin.content_type))
        .map(|metadata| crate::PayloadMetadata {
            file: None,
            source_app_icon: None,
            ..metadata
        })
        .unwrap_or_else(|| crate::PayloadMetadata {
            privacy: pin.clipboard_privacy(),
            ..Default::default()
        });
    let classified =
        metadata.credentials || !metadata.privacy.is_empty() || metadata.secret_override.is_some();
    match crate::ingest::ingest_text_with_rules(
        store,
        keyring,
        text,
        content_type,
        crate::now_ms(),
        pin.app_bundle_id.as_deref(),
        pin.app_name.as_deref(),
        classified.then_some(&metadata),
        &settings(),
        settings,
        &crate::rules::apply::CaptureEffects::default(),
        extras,
    ) {
        Ok(ingested) => Ok(Some(ingested.into_item())),
        Err(IngestError::Empty | IngestError::TooLarge | IngestError::InvalidMetadata) => Ok(None),
        Err(IngestError::Crypto(error)) => Err(HistoryError::Decrypt(error)),
        Err(IngestError::Storage(error)) => Err(HistoryError::Store(error)),
    }
}

/// Called only after a native writer has successfully copied content from this row.
pub fn note_copy(store: &Store, id: &str) -> Result<i64, HistoryError> {
    store
        .promote_copied(id, crate::now_ms())
        .map_err(HistoryError::Store)?
        .ok_or(HistoryError::NotFound)
}

/// Copy a selected or derived text representation, preserving the source row.
/// Metadata-only validation avoids loading an image/file body for an OCR copy.
pub fn copy_text(
    store: &Store,
    keyring: &Keyring,
    settings: &dyn Fn() -> copypaste_ipc::ConfigData,
    id: &str,
    text: &str,
    write: impl FnOnce(&ClipboardPayload) -> Result<(), crate::ClipboardWriteError>,
) -> Result<i64, HistoryError> {
    copy_text_classified(store, keyring, settings, id, text, |payload, _| {
        write(payload)
    })
}

/// Derived copies carry their source classification to native clipboard hosts.
pub fn copy_text_classified(
    store: &Store,
    keyring: &Keyring,
    settings: &dyn Fn() -> copypaste_ipc::ConfigData,
    id: &str,
    text: &str,
    write: impl FnOnce(&ClipboardPayload, bool) -> Result<(), crate::ClipboardWriteError>,
) -> Result<i64, HistoryError> {
    let source = store
        .live_row_metadata(id)
        .map_err(HistoryError::Store)?
        .ok_or(HistoryError::NotFound)?;
    if text.len() > copypaste_ipc::MAX_CONTENT_BYTES {
        return Err(HistoryError::ContentTooLarge);
    }
    write(
        &ClipboardPayload::Text(text.to_owned().into()),
        source.clipboard_privacy().secret,
    )?;
    if source.pinned {
        let content_type = copypaste_ipc::content_type::TEXT;
        if let Some(row) =
            record_pinned_copy(store, keyring, settings, &source, text, content_type, &[])?
        {
            return Ok(row.created_at);
        }
    }
    note_copy(store, id)
}

pub fn save_file(
    store: &Store,
    key: &ItemKey,
    id: &str,
    raw_destination: &str,
    max_file_size_bytes: u64,
) -> Result<(), HistoryError> {
    let destination = raw_destination.trim();
    if destination.is_empty() {
        return Err(HistoryError::BadPath);
    }
    let path = Path::new(destination);
    if path.exists() {
        return Err(HistoryError::Exists);
    }
    if path.parent().is_none_or(|parent| !parent.is_dir()) {
        return Err(HistoryError::MissingDirectory);
    }
    let opened = open(store, key, id)?;
    if crate::file_transfer::offer(&opened.payload).is_some() {
        return crate::file_transfer::save_local(store, key, id, path, max_file_size_bytes, || {
            false
        })
        .map_err(HistoryError::File);
    }
    if !matches!(
        opened.payload,
        ClipboardPayload::Image { .. } | ClipboardPayload::File { .. }
    ) {
        return Err(HistoryError::Unsupported);
    }
    opened
        .payload
        .save_file_to(path)
        .map_err(|error| match error.kind() {
            std::io::ErrorKind::AlreadyExists => HistoryError::Exists,
            std::io::ErrorKind::NotFound => HistoryError::MissingDirectory,
            _ => HistoryError::Save,
        })
}
