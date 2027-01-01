-- Dedup is a rule for copies made here. A version from another device is
-- merged by its id alone: refusing one because a clip here is alike left the
-- devices with different histories, and was asked for again in every session.
DROP INDEX idx_items_dedup;
CREATE UNIQUE INDEX idx_items_dedup
    ON clipboard_items(content_hash, content_type, created_at / 60000)
    WHERE deleted = 0 AND content_hash <> '' AND origin_device_id = ''
        AND id NOT LIKE 'file-import-%';
