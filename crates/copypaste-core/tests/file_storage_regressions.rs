use copypaste_core::{
    file_reference, file_transfer, history_actions, ClipboardPayload, FileMetadata, Keyring, Store,
};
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
fn kept_copies_are_pasted_back_once_an_original_is_gone() {
    let dir = tempfile::tempdir().unwrap();
    let keys = Keyring::from_secret(&[78; 32]);
    let store = Store::open(&dir.path().join("history.db"), &keys.db_key()).unwrap();
    let settings = ConfigData::default();
    for count in [1, 2] {
        let mut files: Vec<_> = (0..count)
            .map(|index| {
                let folder = dir.path().join(format!("{count}-{index}"));
                std::fs::create_dir(&folder).unwrap();
                let path = folder.join("Clipboard image.png");
                std::fs::write(&path, format!("screenshot {index}")).unwrap();
                let path = path.to_str().unwrap();
                FileMetadata::with_source_reference("Clipboard image.png", "image/png", path)
                    .unwrap()
            })
            .collect();
        let first = files.remove(0);
        let path = first.source_reference.clone().unwrap();
        let more = files.into_iter().map(|file| (file, None)).collect();
        let row = file_reference::FileReference::prepare_set(&path, None, more, 1024)
            .unwrap()
            .publish(
                &store,
                &keys.item_key(),
                first,
                copypaste_core::now_ms(),
                None,
                None,
                None,
                &settings,
                false,
            )
            .unwrap()
            .into_item();
        file_reference::keep_copy(&store, &keys, &row.id, &settings).unwrap();
        std::fs::remove_file(&path).unwrap();
        let origin = copypaste_core::history_item::ItemOrigin {
            device_id: "local".into(),
            device_name: None,
            device_class: Default::default(),
        };
        let copy = history_actions::prepare_copy(
            &store,
            &keys.item_key(),
            history_actions::open(&store, &keys.item_key(), &row.id).unwrap(),
            history_actions::CopyOptions {
                origin: &origin,
                local_device_id: "local",
                plain_text: false,
                allow_content_uri: false,
                max_file_size_bytes: settings.max_file_size_bytes,
            },
        )
        .unwrap();
        let ClipboardPayload::File {
            metadata: Some(metadata),
            ..
        } = copy.payload()
        else {
            panic!("a file clip stays a file clip");
        };
        // The offers tell the clipboard to stage the scoped files before they go.
        let members: Vec<_> = (0..count - 1)
            .map(|index| metadata.offered_member(index).unwrap())
            .collect();
        for (index, file) in std::iter::once(metadata).chain(&members).enumerate() {
            let pasted = std::fs::read(file.source_reference.as_ref().unwrap()).unwrap();
            assert_eq!(pasted, format!("screenshot {index}").into_bytes());
            let offer = file.transfer.as_ref().unwrap();
            assert!(offer.is_valid() && offer.sha256.len() == 64);
        }
    }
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
