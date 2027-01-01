use copypaste_core::{file_reference, file_transfer, FileMetadata, Keyring, Store};
use copypaste_ipc::ConfigData;

#[test]
fn restoring_a_backup_keeps_deferred_files_copyable_and_servable() {
    let dir = tempfile::tempdir().unwrap();
    let keys = Keyring::from_secret(&[76; 32]);
    let store = Store::open(&dir.path().join("history.db"), &keys.db_key()).unwrap();
    let path = dir.path().join("original.bin");
    std::fs::write(&path, b"original file bytes").unwrap();
    let row = file_reference::import(
        &store,
        &keys,
        path.to_str().unwrap(),
        "original.bin",
        "application/octet-stream",
        &ConfigData::default(),
        None,
    )
    .unwrap();
    let reference = store.file_reference(&row.id).unwrap().unwrap();
    let backup = dir.path().join("history.backup");
    store
        .backup_to(&backup, &keys.db_key(), |_, _| true)
        .unwrap();
    store.restore_from(&backup, &keys.db_key()).unwrap();
    assert_eq!(store.file_reference(&row.id).unwrap(), Some(reference));
    let mut source = file_reference::source(&store, &row.id, 0).unwrap().unwrap();
    assert_eq!(source.read_chunk().unwrap(), b"original file bytes");
    source.verify().unwrap();
    let restored = store.get(&row.id).unwrap().unwrap();
    let copy = file_transfer::prepare_copy(&store, &keys.item_key(), &restored, u64::MAX)
        .unwrap()
        .unwrap();
    assert_eq!(copy.payload.source_reference(), path.to_str());
}

#[test]
fn secrecy_changes_keep_retained_file_bytes_in_the_retention_budget() {
    let dir = tempfile::tempdir().unwrap();
    let keys = Keyring::from_secret(&[77; 32]);
    let store = Store::open_in_memory(&keys.db_key()).unwrap();
    let path = dir.path().join("retained.bin");
    std::fs::write(&path, vec![42; 32 * 1024]).unwrap();
    let row = file_transfer::import(
        &store,
        &keys,
        &path,
        FileMetadata::new("retained.bin", "application/octet-stream").unwrap(),
        copypaste_core::now_ms(),
        None,
        None,
        None,
        &ConfigData::default(),
        true,
    )
    .unwrap();
    store.set_secret(&keys, &row.id, true).unwrap();
    store.set_secret(&keys, &row.id, false).unwrap();
    copypaste_core::ingest_into(
        &store,
        &keys,
        "newest",
        "text",
        copypaste_core::now_ms() + 100,
        &ConfigData::default(),
    )
    .unwrap();
    assert_eq!(store.evict_over_byte_cap(2048).unwrap(), 1);
    assert!(store.get(&row.id).unwrap().is_none());
}

#[test]
fn a_start_removes_the_decrypted_file_of_an_interrupted_copy() {
    let dir = tempfile::tempdir().unwrap();
    let keys = Keyring::from_secret(&[79; 32]);
    let open = || Store::open(&dir.path().join("history.db"), &keys.db_key()).unwrap();
    drop(open());
    let prefix = file_transfer::COPY_FOLDER_PREFIX;
    let left = dir.path().join(format!("{prefix}crash/0a1b"));
    std::fs::create_dir_all(&left).unwrap();
    std::fs::write(left.join("private.txt"), b"private").unwrap();

    let _store = open();

    assert!(!left.parent().unwrap().exists());
}

#[test]
fn a_large_copied_image_returns_as_an_image_from_its_kept_copy() {
    use copypaste_core::{history_actions, history_item::ItemOrigin, ClipboardPayload};
    let dir = tempfile::tempdir().unwrap();
    let keys = Keyring::from_secret(&[78; 32]);
    let store = Store::open(&dir.path().join("history.db"), &keys.db_key()).unwrap();
    let folder = dir
        .path()
        .join(file_transfer::CLIPBOARD_VALUES_FOLDER)
        .join("value");
    std::fs::create_dir_all(&folder).unwrap();
    let path = folder.join("Clipboard image.png");
    let image: Vec<u8> = (0..file_transfer::CHUNK_BYTES * 2 + 9)
        .map(|index| (index % 251) as u8)
        .collect();
    std::fs::write(&path, &image).unwrap();
    let settings = ConfigData::default();
    let row = file_reference::import(
        &store,
        &keys,
        path.to_str().unwrap(),
        "Clipboard image.png",
        "image/png",
        &settings,
        None,
    )
    .unwrap();
    file_reference::keep_copy(&store, &keys, &row.id, &settings).unwrap();
    std::fs::remove_dir_all(&folder).unwrap();

    let origin = ItemOrigin {
        device_id: "local".into(),
        device_name: None,
        device_class: Default::default(),
    };
    let prepared = history_actions::prepare_copy(
        &store,
        &keys.item_key(),
        history_actions::open(&store, &keys.item_key(), &row.id).unwrap(),
        history_actions::CopyOptions {
            origin: &origin,
            local_device_id: "local",
            plain_text: false,
            allow_content_uri: false,
            max_file_size_bytes: u64::MAX,
        },
    )
    .unwrap();

    assert_eq!(prepared.content_type, "image/png");
    let ClipboardPayload::Image { bytes, .. } = prepared.payload() else {
        panic!("an image payload");
    };
    assert_eq!(**bytes, image);
}
