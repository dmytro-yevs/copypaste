//! Clipboard values too large for inline storage, kept as files.
//!
//! A copy none of whose forms fits inline, such as a Retina screenshot or a
//! very long text, is written once to a private folder and captured like a
//! copied file, so it takes the file storage path up to the file limit rather
//! than being dropped. Once its clip is stored, [`Spill::seal`] keeps an
//! encrypted copy in history and deletes the plaintext file; the folder keeps
//! nothing a live clip no longer needs. The capture carries its content hash,
//! which finds the clip that already keeps the same value.

use std::io::Write;
use std::path::{Path, PathBuf};

use copypaste_ipc::content_type;

use copypaste_core::file_transfer::FileTransfer;

use super::Capture;

/// The most a spilled value may hold in memory on its way to disk, whatever
/// the file limit allows.
const MAX_SPILL_BYTES: u64 = 512 * 1024 * 1024;
const FOLDER: &str = "clipboard-files";
const SETTLING: std::time::Duration = std::time::Duration::from_secs(60);

#[derive(Clone)]
pub(crate) struct Spill {
    root: PathBuf,
}

impl Spill {
    pub(crate) fn new(data_dir: &Path) -> Self {
        Self {
            root: data_dir.join(FOLDER),
        }
    }

    /// The largest value [`Self::store`] accepts under these settings.
    pub(crate) fn limit(settings: &copypaste_ipc::ConfigData) -> u64 {
        settings
            .capture_limit_bytes(content_type::FILE)
            .min(MAX_SPILL_BYTES)
    }

    /// The capture of `bytes` as a file, or `None` when they exceed the file
    /// limit or cannot be written.
    pub(crate) fn store(
        &self,
        content_type: &str,
        bytes: &[u8],
        settings: &copypaste_ipc::ConfigData,
    ) -> Option<Capture> {
        if bytes.is_empty() || bytes.len() as u64 > Self::limit(settings) {
            return None;
        }
        let (name, mime) = file_name(content_type)?;
        let folder = self.root.join(uuid::Uuid::new_v4().simple().to_string());
        let path = folder.join(name);
        let reference = path.to_str()?.to_owned();
        let written = (|| {
            create_private_dir(&self.root, true)?;
            create_private_dir(&folder, false)?;
            let mut file = copypaste_fs::create_private(&path)?;
            file.write_all(bytes)?;
            file.sync_all()
        })();
        if written.is_err() {
            tracing::warn!("a large clipboard value could not be kept as a file");
            let _ = std::fs::remove_dir_all(&folder);
            return None;
        }
        let mut capture = Capture::text(String::new());
        capture.content_type = content_type::FILE.to_owned();
        let metadata = copypaste_core::FileMetadata::with_source_reference(name, mime, reference);
        capture.file_metadata = metadata.map(|metadata| copypaste_core::FileMetadata {
            transfer: Some(FileTransfer {
                size_bytes: bytes.len() as u64,
                sha256: copypaste_core::compute_content_hash(bytes),
                source_version: None,
            }),
            ..metadata
        });
        capture.file_path = Some(path);
        Some(capture)
    }

    /// Whether `path` is one of this folder's files.
    pub(crate) fn owns(data_dir: &Path, path: &Path) -> bool {
        path.starts_with(data_dir.join(FOLDER))
    }

    /// Move the value at `path`, captured as the clip `id`, into encrypted
    /// history and delete its plaintext file. A value the clip does not
    /// reference, as after a duplicate, is deleted at once. Should the copy
    /// fail, the file stays as the clip's link, as a copied file would.
    /// `sha256` is the hash its capture carries.
    pub(crate) fn seal(
        store: &copypaste_core::Store,
        keyring: &copypaste_core::Keyring,
        id: &str,
        path: &Path,
        sha256: Option<&str>,
        settings: &copypaste_ipc::ConfigData,
    ) {
        let Some(reference) = path.to_str() else {
            return;
        };
        let referenced = store.references_file(reference).unwrap_or(true);
        let kept = referenced
            && match copypaste_core::file_reference::keep_hashed_copy(
                store, keyring, id, settings, sha256,
            ) {
                Ok(_) => store.file_copies(id).is_ok_and(|copies| !copies.is_empty()),
                Err(error) => {
                    tracing::warn!(%error, "a large clipboard value stays a plaintext file");
                    false
                }
            };
        if kept || !referenced {
            if let Some(folder) = path.parent() {
                let _ = std::fs::remove_dir_all(folder);
            }
        }
    }

    /// Delete the value at `path` unless a clip references it, as after its
    /// capture was refused or failed.
    pub(crate) fn discard(data_dir: &Path, store: &copypaste_core::Store, path: &Path) {
        let root = data_dir.join(FOLDER);
        let Some(folder) = path
            .parent()
            .filter(|folder| folder.parent() == Some(&*root))
        else {
            return;
        };
        let referenced = path
            .to_str()
            .is_none_or(|reference| store.references_file(reference).unwrap_or(true));
        if !referenced {
            let _ = std::fs::remove_dir_all(folder);
        }
    }

    /// Remove every kept value no live clip needs. Lists one folder and
    /// asks the store one indexed question per entry.
    pub(crate) fn sweep(data_dir: &Path, store: &copypaste_core::Store) {
        let Ok(entries) = std::fs::read_dir(data_dir.join(FOLDER)) else {
            return;
        };
        for entry in entries.flatten() {
            // A value spilled moments ago may not be stored yet.
            let settling = entry
                .metadata()
                .and_then(|metadata| metadata.modified())
                .ok()
                .and_then(|modified| modified.elapsed().ok())
                .is_none_or(|age| age < SETTLING);
            if settling {
                continue;
            }
            let folder = entry.path();
            let referenced = std::fs::read_dir(&folder)
                .into_iter()
                .flatten()
                .flatten()
                .any(|file| {
                    file.path()
                        .to_str()
                        .is_some_and(|reference| store.references_file(reference).unwrap_or(true))
                });
            if !referenced {
                let _ = std::fs::remove_dir_all(&folder);
            }
        }
    }
}

/// Create `path` readable by its owner only; `existing` allows a folder that
/// is already there and narrows it too.
fn create_private_dir(path: &Path, existing: bool) -> std::io::Result<()> {
    let mut builder = std::fs::DirBuilder::new();
    #[cfg(unix)]
    std::os::unix::fs::DirBuilderExt::mode(&mut builder, 0o700);
    builder.recursive(existing).create(path)?;
    #[cfg(unix)]
    if existing {
        use std::os::unix::fs::PermissionsExt as _;
        std::fs::set_permissions(path, std::fs::Permissions::from_mode(0o700))?;
    }
    #[cfg(windows)]
    copypaste_fs::restrict_tree_to_owner(path)?;
    Ok(())
}

/// The display name and MIME type a spilled value is kept under.
fn file_name(kind: &str) -> Option<(&'static str, &'static str)> {
    Some(match kind {
        content_type::TEXT | content_type::URI_LIST => ("Clipboard text.txt", "text/plain"),
        content_type::HTML => ("Clipboard text.html", "text/html"),
        content_type::RICH_TEXT => ("Clipboard text.rtf", "text/rtf"),
        content_type::IMAGE_PNG => ("Clipboard image.png", "image/png"),
        content_type::IMAGE_TIFF => ("Clipboard image.tiff", "image/tiff"),
        content_type::IMAGE_JPEG => ("Clipboard image.jpg", "image/jpeg"),
        content_type::IMAGE_GIF => ("Clipboard image.gif", "image/gif"),
        content_type::IMAGE_WEBP => ("Clipboard image.webp", "image/webp"),
        content_type::IMAGE_BMP => ("Clipboard image.bmp", "image/bmp"),
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_large_value_becomes_an_owner_only_file_capture_within_the_file_limit() {
        let dir = tempfile::tempdir().unwrap();
        let spill = Spill::new(dir.path());
        let settings = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MIN_FILE_SIZE_BYTES,
            ..Default::default()
        };
        let capture = spill
            .store(content_type::IMAGE_PNG, b"\x89PNG", &settings)
            .unwrap();
        assert_eq!(capture.content_type, content_type::FILE);
        let path = capture.file_path.unwrap();
        assert!(Spill::owns(dir.path(), &path));
        assert_eq!(std::fs::read(&path).unwrap(), b"\x89PNG");
        let metadata = capture.file_metadata.unwrap();
        assert_eq!(
            (metadata.filename.as_str(), metadata.mime_type.as_str()),
            ("Clipboard image.png", "image/png")
        );
        let too_large = vec![0; copypaste_ipc::MIN_FILE_SIZE_BYTES as usize + 1];
        assert!(spill
            .store(content_type::TEXT, &too_large, &settings)
            .is_none());
    }

    #[test]
    fn a_stored_value_moves_into_encrypted_history_and_leaves_no_plaintext() {
        let dir = tempfile::tempdir().unwrap();
        let keys = copypaste_core::Keyring::from_secret(&[5; 32]);
        let store = copypaste_core::Store::open_in_memory(&keys.db_key()).unwrap();
        let settings = copypaste_ipc::ConfigData::default();
        let path = Spill::new(dir.path())
            .store(content_type::TEXT, b"a very long text", &settings)
            .unwrap()
            .file_path
            .unwrap();
        let row = copypaste_core::file_reference::import(
            &store,
            &keys,
            path.to_str().unwrap(),
            "Clipboard text.txt",
            "text/plain",
            &settings,
            None,
        )
        .unwrap();

        Spill::seal(&store, &keys, &row.id, &path, None, &settings);

        assert!(!path.parent().unwrap().exists());
        let keys = std::sync::Arc::new(keys);
        let mut kept = copypaste_core::file_reference::source_or_copy(&store, &keys, &row.id, 0)
            .unwrap()
            .unwrap();
        assert_eq!(kept.read_chunk().unwrap(), b"a very long text");
        kept.verify().unwrap();
        let unreferenced = Spill::new(dir.path())
            .store(content_type::TEXT, b"a duplicate", &settings)
            .unwrap()
            .file_path
            .unwrap();
        Spill::seal(&store, &keys, &row.id, &unreferenced, None, &settings);
        assert!(!unreferenced.exists());
    }

    #[test]
    fn the_sweep_keeps_only_what_a_live_clip_references() {
        let dir = tempfile::tempdir().unwrap();
        let store = copypaste_core::Store::open_in_memory(&[3; 32]).unwrap();
        let spill = Spill::new(dir.path());
        let settings = copypaste_ipc::ConfigData::default();
        let orphan = spill
            .store(content_type::TEXT, b"long text", &settings)
            .unwrap()
            .file_path
            .unwrap();
        Spill::sweep(dir.path(), &store);
        assert!(orphan.exists(), "a value still settling is kept");
        open_to_set_times(orphan.parent().unwrap())
            .set_modified(std::time::SystemTime::now() - 2 * SETTLING)
            .unwrap();
        Spill::sweep(dir.path(), &store);
        assert!(!orphan.exists());
        assert!(!orphan.parent().unwrap().exists());
    }

    #[test]
    fn a_value_whose_capture_was_refused_is_deleted_at_once() {
        let dir = tempfile::tempdir().unwrap();
        let store = copypaste_core::Store::open_in_memory(&[3; 32]).unwrap();
        let settings = copypaste_ipc::ConfigData::default();
        let refused = Spill::new(dir.path())
            .store(content_type::TEXT, b"long text", &settings)
            .unwrap()
            .file_path
            .unwrap();
        let outside = dir.path().join("kept.txt");
        std::fs::write(&outside, b"not a spilled value").unwrap();

        Spill::discard(dir.path(), &store, &refused);
        Spill::discard(dir.path(), &store, &outside);

        assert!(!refused.parent().unwrap().exists());
        assert!(outside.exists());
    }

    /// A folder handle that may change the folder's times. Windows opens a
    /// folder only with backup semantics, and setting its times needs the
    /// write-attributes right that a read-only open does not ask for.
    fn open_to_set_times(folder: &Path) -> std::fs::File {
        #[cfg(windows)]
        {
            use std::os::windows::fs::OpenOptionsExt as _;
            const FILE_WRITE_ATTRIBUTES: u32 = 0x0100;
            const FILE_FLAG_BACKUP_SEMANTICS: u32 = 0x0200_0000;
            std::fs::File::options()
                .access_mode(FILE_WRITE_ATTRIBUTES)
                .custom_flags(FILE_FLAG_BACKUP_SEMANTICS)
                .open(folder)
                .unwrap()
        }
        #[cfg(not(windows))]
        std::fs::File::open(folder).unwrap()
    }
}
