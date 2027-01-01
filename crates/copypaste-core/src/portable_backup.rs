//! A backup any device can restore: the history as a sync peer would send it,
//! sealed under a passphrase instead of this device's key.
//!
//! The file is `copypaste-seal` [`FORMAT`] around a framed stream: a header
//! (format, version, record count and the settings worth carrying), then
//! every live record — clips, images, file offers and the organization
//! records behind pins, tags, notes, rules, pipelines and snippets — as its
//! sync metadata followed by its plaintext payload, then an empty frame.
//! Restoring merges each record exactly as a peer's version is merged, so
//! restoring twice, or onto a device that already has some of it, adds only
//! what is missing. File bodies and a clip's extra formats are not carried;
//! file offers and each clip's main form are.

use std::io::{self, Read, Write};
use std::ops::ControlFlow;
use std::path::{Path, PathBuf};
use std::time::Instant;

use copypaste_ipc::{ConfigData, ConfigPatch, TransferProgress, MAX_CONTENT_BYTES};
pub use copypaste_seal::SealKey;
use copypaste_seal::{Format, OpenReader, SealError, SealWriter};
use copypaste_sync_model::protocol::SyncItem;
use serde::{Deserialize, Serialize};
use zeroize::Zeroizing;

use crate::history_error::HistoryError;
use crate::storage::origin_or;
use crate::sync::{apply_remote_p2p_versions, P2pPin, RemoteVersion};
use crate::transfer::SecretRows;
use crate::{Keyring, Store, StoredItem};

/// Argon2id at 64 MiB and three passes: a backup leaves the device and can be
/// attacked offline, so it costs more than the snippet bundle.
pub const FORMAT: Format = Format {
    magic: *b"CPHIST\x00\x01",
    memory_kib: 64 * 1024,
    passes: 3,
    min_passphrase_chars: MIN_PASSPHRASE_CHARS,
};
pub const MIN_PASSPHRASE_CHARS: usize = 12;
/// The file name extension the app offers and the scheduled copies use.
pub const EXTENSION: &str = "copypaste-history";

const NAME: &str = "copypaste.history";
const VERSION: u32 = 1;
/// A record's metadata is the sync header; the cloud bounds it lower still.
const MAX_FRAME_HEADER: usize = 256 * 1024;
const PAGE: i64 = 256;
/// Records merged in one transaction, bounded by count and by payload bytes.
const APPLY_RECORDS: usize = 64;
const APPLY_BYTES: usize = 8 * 1024 * 1024;

#[derive(Serialize, Deserialize)]
struct Header {
    format: String,
    version: u32,
    created_at: i64,
    records: u64,
    #[serde(default)]
    settings: Option<ConfigPatch>,
}

/// What a restore added, and the settings the backup carried.
#[derive(Debug, Default)]
pub struct Restored {
    pub records: u64,
    /// The oldest restored stamp, for the host to publish before waking sync.
    pub floor: Option<i64>,
    pub settings: Option<ConfigPatch>,
}

/// The settings a backup carries: limits, privacy and feedback choices. Paths,
/// device links, sync transports and the private-mode state stay behind.
#[must_use]
pub fn carried_settings(config: &ConfigData) -> ConfigPatch {
    ConfigPatch {
        skip_secret: Some(config.skip_secret),
        skip_transient: Some(config.skip_transient),
        history_limit: Some(config.history_limit),
        storage_quota_bytes: Some(config.storage_quota_bytes),
        retention_days: Some(config.retention_days),
        dedup_window_secs: Some(config.dedup_window_secs),
        max_text_size_bytes: Some(config.max_text_size_bytes),
        max_image_size_bytes: Some(config.max_image_size_bytes),
        max_file_size_bytes: Some(config.max_file_size_bytes),
        notify_on_copy: Some(config.notify_on_copy),
        notification_preview: Some(config.notification_preview),
        sound_on_copy: Some(config.sound_on_copy),
        paste_queue: Some(config.paste_queue.clone()),
        file_storage: Some(config.file_storage),
        restore_clipboard_on_start: Some(config.restore_clipboard_on_start),
        secret_unlock: Some(config.secret_unlock),
        app_lock: Some(config.app_lock),
        ..ConfigPatch::default()
    }
}

/// A key kept for unattended copies, as text for the encrypted store.
#[must_use]
pub fn encode_key(key: &SealKey) -> Zeroizing<String> {
    Zeroizing::new(format!(
        "{}{}",
        hex::encode(key.salt()),
        hex::encode(key.secret())
    ))
}

/// [`encode_key`] read back; `None` for anything else.
#[must_use]
pub fn decode_key(stored: &str) -> Option<SealKey> {
    let bytes = Zeroizing::new(hex::decode(stored).ok()?);
    let (salt, key) = bytes.split_at_checked(copypaste_seal::SALT_LEN)?;
    Some(SealKey::from_parts(
        salt.try_into().ok()?,
        key.try_into().ok()?,
    ))
}

/// Derive the key a backup is sealed with from `passphrase`.
pub fn seal_key(passphrase: &str) -> Result<SealKey, HistoryError> {
    SealKey::generate(&FORMAT, passphrase).map_err(seal_error)
}

/// Write a backup named `name` into `folder` — a directory path, or a
/// platform-owned folder such as an Android tree URI, staged in `scratch` —
/// and return where it landed.
#[allow(clippy::too_many_arguments)]
pub fn backup_to_folder(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    settings: &ConfigData,
    key: &SealKey,
    folder: &str,
    name: &str,
    scratch: &Path,
) -> Result<String, HistoryError> {
    if !folder.starts_with("content://") {
        let path = Path::new(folder).join(name);
        let location = path.to_string_lossy().into_owned();
        backup_to_path(
            store,
            keyring,
            here,
            settings,
            key,
            SecretRows::Include,
            &location,
            |_| true,
        )?;
        return Ok(location);
    }
    let staged = tempfile::Builder::new()
        .prefix(".copypaste-")
        .tempfile_in(scratch)
        .map_err(write_error)?;
    write(
        store,
        keyring,
        here,
        settings,
        key,
        SecretRows::Include,
        io::BufWriter::new(staged.as_file()),
        |_| true,
    )?;
    crate::file_transfer::export_to_folder(folder, name, "application/octet-stream", staged.path())
        .map_err(|error| {
            tracing::warn!(
                ?error,
                "a scheduled backup could not be saved to its folder"
            );
            HistoryError::Backup
        })
}

/// Remove a copy [`backup_to_folder`] wrote; one already gone is fine.
pub fn remove_backup(location: &str) {
    if location.starts_with("content://") {
        crate::file_transfer::remove_from_folder(location);
    } else if let Err(error) = std::fs::remove_file(location) {
        if error.kind() != io::ErrorKind::NotFound {
            tracing::warn!(?error, "an old scheduled backup could not be removed");
        }
    }
}

fn seal_error(error: SealError) -> HistoryError {
    match error {
        SealError::WeakPassphrase => HistoryError::WeakBackupPassphrase,
        SealError::WrongPassphrase => HistoryError::WrongBackupPassphrase,
        SealError::Damaged => HistoryError::DamagedBackup,
        SealError::Malformed => HistoryError::NotPortableBackup,
        SealError::Io => HistoryError::Backup,
    }
}

fn clean_path(raw: &str) -> Result<PathBuf, HistoryError> {
    let trimmed = raw.trim();
    if trimmed.is_empty() {
        return Err(HistoryError::BadPath);
    }
    Ok(PathBuf::from(trimmed))
}

/// Write a backup to `destination`, which must not exist, and return its size.
/// The file appears only once complete; `on_progress` returning `false`
/// abandons it.
#[allow(clippy::too_many_arguments)]
pub fn backup_to_path(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    settings: &ConfigData,
    key: &SealKey,
    secrets: SecretRows,
    destination: &str,
    on_progress: impl FnMut(TransferProgress) -> bool,
) -> Result<u64, HistoryError> {
    let path = clean_path(destination)?;
    if path.exists() {
        return Err(HistoryError::Exists);
    }
    if !path.parent().is_some_and(Path::is_dir) {
        return Err(HistoryError::BackupMissingDirectory);
    }
    let pending = copypaste_fs::PendingFile::create(&path).map_err(write_error)?;
    let file = std::fs::OpenOptions::new()
        .write(true)
        .open(pending.temp_path())
        .map_err(write_error)?;
    write(
        store,
        keyring,
        here,
        settings,
        key,
        secrets,
        io::BufWriter::new(file),
        on_progress,
    )?;
    let size = std::fs::metadata(pending.temp_path()).map_or(0, |metadata| metadata.len());
    pending.publish().map_err(write_error)?;
    Ok(size)
}

fn write_error(error: io::Error) -> HistoryError {
    if error.kind() == io::ErrorKind::AlreadyExists {
        return HistoryError::Exists;
    }
    tracing::warn!(?error, "the portable backup file could not be written");
    HistoryError::Backup
}

/// Seal every live record into `out`, secret clips only with
/// [`SecretRows::Include`]; returns how many were written.
#[allow(clippy::too_many_arguments)]
pub fn write(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    settings: &ConfigData,
    key: &SealKey,
    secrets: SecretRows,
    out: impl Write,
    mut on_progress: impl FnMut(TransferProgress) -> bool,
) -> Result<u64, HistoryError> {
    let total = store.live_record_count().map_err(HistoryError::Store)?;
    let mut sealed = SealWriter::with_key(out, &FORMAT, key).map_err(seal_error)?;
    let header = Header {
        format: NAME.into(),
        version: VERSION,
        created_at: crate::now_ms(),
        records: total,
        settings: Some(carried_settings(settings)),
    };
    let header = serde_json::to_vec(&header).map_err(|_| HistoryError::Backup)?;
    frame(&mut sealed, &header).map_err(write_error)?;

    let mut progress = TransferProgress {
        processed: 0,
        total,
    };
    let mut reported: Option<Instant> = None;
    let mut cursor: Option<(i64, String)> = None;
    loop {
        let (since, after) = match &cursor {
            Some((at, id)) => (*at, Some(id.as_str())),
            None => (i64::MIN, None),
        };
        let page = store
            .version_headers_after(since, after, PAGE)
            .map_err(HistoryError::Store)?;
        let Some(last) = page.last() else { break };
        cursor = Some((last.created_at, last.id.clone()));
        for header in page.into_iter().filter(|row| !row.deleted) {
            let Some(row) = store
                .versions(std::slice::from_ref(&header.id))
                .map_err(HistoryError::Store)?
                .pop()
                .filter(|row| !row.deleted)
            else {
                continue;
            };
            if secrets == SecretRows::Omit && row.clipboard_privacy().secret {
                continue;
            }
            if write_record(store, keyring, here, row, &mut sealed)?.is_continue() {
                progress.processed += 1;
            }
            progress.total = progress.total.max(progress.processed);
            let due = reported.is_none_or(|at| at.elapsed() >= crate::transfer::PROGRESS_INTERVAL);
            if due {
                reported = Some(Instant::now());
                if !on_progress(progress) {
                    return Err(HistoryError::Abandoned);
                }
            }
        }
    }
    frame(&mut sealed, &[]).map_err(write_error)?;
    sealed
        .finish()
        .and_then(|mut out| out.flush())
        .map_err(write_error)?;
    progress.total = progress.processed;
    if !on_progress(progress) {
        return Err(HistoryError::Abandoned);
    }
    Ok(progress.processed)
}

/// One record as its sync header and plaintext payload. An unreadable row is
/// skipped, as a sync session skips it.
fn write_record(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    row: StoredItem,
    out: &mut impl Write,
) -> Result<ControlFlow<()>, HistoryError> {
    let Ok(payload) = crate::sync::open_version_bytes(keyring, &row) else {
        return Ok(ControlFlow::Break(()));
    };
    let metadata = store
        .payload_metadata_for_sync(&row)
        .map_err(HistoryError::Store)?;
    let item = SyncItem {
        content: String::new(),
        binary_content: Vec::new(),
        payload_metadata: metadata,
        source_app_bundle_id: row.app_bundle_id,
        source_app_name: row.app_name,
        origin_device_id: origin_or(&row.origin_device_id, here).to_string(),
        content_type: row.content_type,
        created_at: row.created_at,
        deleted: false,
        content_hash: row.content_hash,
        pinned: row.pinned,
        pin_order: row.pin_order,
        pin_updated_at: row.pin_updated_at,
        item_id: row.id,
        representations: Vec::new(),
        forms_at: None,
    };
    let header = serde_json::to_vec(&item).map_err(|_| HistoryError::Backup)?;
    frame(out, &header).map_err(write_error)?;
    frame(out, &payload).map_err(write_error)?;
    Ok(ControlFlow::Continue(()))
}

fn frame(out: &mut impl Write, bytes: &[u8]) -> io::Result<()> {
    let len = u32::try_from(bytes.len()).map_err(|_| io::Error::other("frame too large"))?;
    out.write_all(&len.to_be_bytes())?;
    out.write_all(bytes)
}

/// Merge the backup at `source` into this history. Nothing on this device is
/// removed: a record this device already has merges as a peer's would.
pub fn restore_from_path(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    settings: &ConfigData,
    source: &str,
    passphrase: &str,
    on_progress: impl FnMut(TransferProgress) -> bool,
) -> Result<Restored, HistoryError> {
    let path = clean_path(source)?;
    if !path.is_file() {
        return Err(HistoryError::BackupNotFound);
    }
    let file = std::fs::File::open(&path).map_err(|_| HistoryError::BackupNotFound)?;
    restore(
        store,
        keyring,
        here,
        settings,
        io::BufReader::new(file),
        passphrase,
        on_progress,
    )
}

/// [`restore_from_path`] over any reader.
pub fn restore(
    store: &Store,
    keyring: &Keyring,
    here: &str,
    settings: &ConfigData,
    input: impl Read,
    passphrase: &str,
    mut on_progress: impl FnMut(TransferProgress) -> bool,
) -> Result<Restored, HistoryError> {
    let mut opened = OpenReader::new(input, &FORMAT, passphrase).map_err(seal_error)?;
    let result = (|| {
        let header = read_frame(&mut opened, MAX_FRAME_HEADER)?;
        let header: Header =
            serde_json::from_slice(&header).map_err(|_| HistoryError::NotPortableBackup)?;
        if header.format != NAME {
            return Err(HistoryError::NotPortableBackup);
        }
        if header.version > VERSION {
            return Err(HistoryError::NewerBackup);
        }
        let mut restored = Restored {
            settings: header.settings,
            ..Restored::default()
        };
        let mut progress = TransferProgress {
            processed: 0,
            total: header.records,
        };
        let mut reported: Option<Instant> = None;
        let mut batch = Batch::default();
        loop {
            // A record's header is never empty, so an empty one ends the stream.
            let meta = read_frame(&mut opened, MAX_FRAME_HEADER)?;
            if meta.is_empty() {
                break;
            }
            let item: SyncItem =
                serde_json::from_slice(&meta).map_err(|_| HistoryError::DamagedBackup)?;
            let payload = read_frame(&mut opened, MAX_CONTENT_BYTES)?;
            batch.push(item, payload);
            progress.processed += 1;
            progress.total = progress.total.max(progress.processed);
            if batch.full() {
                batch.apply(store, keyring, here, &mut restored)?;
            }
            let due = reported.is_none_or(|at| at.elapsed() >= crate::transfer::PROGRESS_INTERVAL);
            if due {
                reported = Some(Instant::now());
                if !on_progress(progress) {
                    return Err(HistoryError::Abandoned);
                }
            }
        }
        batch.apply(store, keyring, here, &mut restored)?;
        crate::retention::enforce_retention(store, settings);
        progress.total = progress.processed;
        on_progress(progress);
        Ok(restored)
    })();
    result.map_err(|error| match opened.failure() {
        Some(failure) => seal_error(failure),
        None => error,
    })
}

/// Reads one frame, which may be empty.
fn read_frame(input: &mut impl Read, limit: usize) -> Result<Zeroizing<Vec<u8>>, HistoryError> {
    let mut len = [0_u8; 4];
    input
        .read_exact(&mut len)
        .map_err(|_| HistoryError::DamagedBackup)?;
    let len = u32::from_be_bytes(len) as usize;
    if len > limit {
        return Err(HistoryError::DamagedBackup);
    }
    let mut bytes = Zeroizing::new(vec![0; len]);
    input
        .read_exact(&mut bytes)
        .map_err(|_| HistoryError::DamagedBackup)?;
    Ok(bytes)
}

#[derive(Default)]
struct Batch {
    records: Vec<(SyncItem, Zeroizing<Vec<u8>>)>,
    bytes: usize,
}

impl Batch {
    fn push(&mut self, item: SyncItem, payload: Zeroizing<Vec<u8>>) {
        self.bytes += payload.len();
        self.records.push((item, payload));
    }

    fn full(&self) -> bool {
        self.records.len() >= APPLY_RECORDS || self.bytes >= APPLY_BYTES
    }

    fn apply(
        &mut self,
        store: &Store,
        keyring: &Keyring,
        here: &str,
        restored: &mut Restored,
    ) -> Result<(), HistoryError> {
        if self.records.is_empty() {
            return Ok(());
        }
        let mut versions = Vec::with_capacity(self.records.len());
        let mut pins = Vec::with_capacity(self.records.len());
        for (item, payload) in &self.records {
            let binary = copypaste_ipc::content_type::is_binary(&item.content_type);
            let content = if binary {
                ""
            } else {
                std::str::from_utf8(payload).map_err(|_| HistoryError::DamagedBackup)?
            };
            versions.push(RemoteVersion {
                item_id: &item.item_id,
                content,
                binary_content: binary.then_some(payload.as_slice()),
                payload_metadata: item.payload_metadata.as_deref(),
                content_type: &item.content_type,
                created_at: item.created_at,
                deleted: false,
                content_hash: Some(&item.content_hash),
                origin_device_id: &item.origin_device_id,
                app_bundle_id: item.source_app_bundle_id.as_deref(),
                app_name: item.source_app_name.as_deref(),
                representations: &[],
                forms_at: None,
            });
            pins.push(P2pPin {
                pinned: item.pinned,
                pin_order: item.pin_order,
                pin_updated_at: item.pin_updated_at,
            });
        }
        let outcomes = apply_remote_p2p_versions(store, keyring, here, &versions, &pins, &|_| {})
            .map_err(|error| {
            tracing::warn!(?error, "a portable backup page could not be merged");
            HistoryError::Restore
        })?;
        for (item, outcome) in self.records.iter().map(|(item, _)| item).zip(outcomes) {
            if outcome.any() {
                restored.records += 1;
            }
            if outcome.content {
                restored.floor = Some(
                    restored
                        .floor
                        .map_or(item.created_at, |floor| floor.min(item.created_at)),
                );
            }
        }
        self.records.clear();
        self.bytes = 0;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const T0: i64 = 1_700_000_000_000;
    /// The format's cost makes every test derivation slow; tests derive once.
    const PASSPHRASE: &str = "correct horse battery";

    struct Device {
        store: Store,
        keyring: Keyring,
        here: String,
    }

    fn device(name: &str) -> Device {
        let mut secret = [0u8; 32];
        for (slot, byte) in secret.iter_mut().zip(name.bytes().cycle()) {
            *slot = byte;
        }
        let keyring = Keyring::from_secret(&secret);
        let store = Store::open_in_memory(&keyring.db_key()).unwrap();
        let here = store.device_identity(name).unwrap().device_id;
        Device {
            store,
            keyring,
            here,
        }
    }

    fn png() -> Vec<u8> {
        use image::{ImageBuffer, ImageFormat, Rgba};
        let image = ImageBuffer::from_pixel(2, 2, Rgba([0x24u8, 0x65, 0xa8, 0xff]));
        let mut encoded = Vec::new();
        image
            .write_to(&mut io::Cursor::new(&mut encoded), ImageFormat::Png)
            .unwrap();
        encoded
    }

    fn sealed(source: &Device, key: &SealKey) -> Vec<u8> {
        let mut out = Vec::new();
        write(
            &source.store,
            &source.keyring,
            &source.here,
            &ConfigData {
                retention_days: 30,
                ..ConfigData::default()
            },
            key,
            SecretRows::Include,
            &mut out,
            |_| true,
        )
        .unwrap();
        out
    }

    /// Text, an image, a pin and a tag survive a move to a device whose key
    /// could not open the source's rows, and the carried settings come along.
    #[test]
    fn a_backup_restores_on_a_device_with_another_key() {
        let source = device("source");
        let settings = ConfigData::default();
        let text = crate::ingest_into(
            &source.store,
            &source.keyring,
            "the text clip",
            "text",
            T0,
            &settings,
        )
        .unwrap();
        let crate::Ingested::Stored(text) = text else {
            panic!("expected a new row")
        };
        let png = png();
        crate::ingest_binary_into_with_capture_source(
            &source.store,
            &source.keyring,
            &png,
            copypaste_ipc::content_type::IMAGE_PNG,
            T0 + 1,
            None,
            None,
            None,
            &settings,
        )
        .unwrap();
        source.store.set_pinned(&text.id, true).unwrap();
        let key = source.keyring.item_key();
        source
            .store
            .mutate_history_tags(
                &key,
                &copypaste_ipc::HistoryTagMutation::Save {
                    id: None,
                    name: "work".into(),
                },
            )
            .unwrap();
        let tag = source.store.history_tags(&[]).unwrap().tags[0].id.clone();
        source
            .store
            .mutate_history_tags(
                &key,
                &copypaste_ipc::HistoryTagMutation::Assign {
                    clip_ids: vec![text.id.clone()],
                    tag_ids: vec![tag.clone()],
                    assigned: true,
                },
            )
            .unwrap();

        let seal = SealKey::generate(&FORMAT, PASSPHRASE).unwrap();
        let file = sealed(&source, &seal);
        assert!(!file
            .windows(b"the text clip".len())
            .any(|window| window == b"the text clip"));

        let target = device("target");
        let mut reports = 0;
        let restored = restore(
            &target.store,
            &target.keyring,
            &target.here,
            &settings,
            file.as_slice(),
            PASSPHRASE,
            |_| {
                reports += 1;
                true
            },
        )
        .unwrap();

        assert!(reports > 0);
        assert_eq!(restored.floor, Some(T0));
        assert_eq!(restored.settings.unwrap().retention_days, Some(30));
        assert_eq!(target.store.count().unwrap(), 2);
        let copy = target.store.get(&text.id).unwrap().unwrap();
        assert!(copy.pinned);
        let opened = crate::sync::open_version(&target.keyring, &copy).unwrap();
        assert_eq!(opened.as_str(), "the text clip");
        let tags = target
            .store
            .history_tags(std::slice::from_ref(&text.id))
            .unwrap();
        assert_eq!(tags.tags[0].name, "work");
        assert_eq!(tags.assignments.get(&text.id), Some(&vec![tag]));

        let again = restore(
            &target.store,
            &target.keyring,
            &target.here,
            &settings,
            file.as_slice(),
            PASSPHRASE,
            |_| true,
        )
        .unwrap();
        assert_eq!(again.records, 0, "a second restore adds nothing");
    }

    #[test]
    fn a_wrong_passphrase_changes_nothing() {
        let source = device("source");
        crate::ingest_into(
            &source.store,
            &source.keyring,
            "secret",
            "text",
            T0,
            &ConfigData::default(),
        )
        .unwrap();
        let file = sealed(&source, &SealKey::generate(&FORMAT, PASSPHRASE).unwrap());

        let target = device("target");
        let refused = restore(
            &target.store,
            &target.keyring,
            &target.here,
            &ConfigData::default(),
            file.as_slice(),
            "not the passphrase",
            |_| true,
        );

        assert!(matches!(refused, Err(HistoryError::WrongBackupPassphrase)));
        assert_eq!(target.store.count().unwrap(), 0);
        assert!(matches!(
            SealKey::generate(&FORMAT, "short"),
            Err(SealError::WeakPassphrase)
        ));
    }
}
