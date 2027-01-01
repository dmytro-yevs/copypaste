-- When each form was captured, as the version stamp of its copy. 0 is unknown
-- and older than any stamp.
ALTER TABLE clip_representations ADD COLUMN captured_at INTEGER NOT NULL DEFAULT 0;
-- Tells two forms captured in one millisecond apart. 0 is unknown.
ALTER TABLE clip_representations ADD COLUMN digest INTEGER NOT NULL DEFAULT 0;

-- The stamp of the newest copy whose forms are all known here, so a copy
-- without any can be told from one whose forms were never delivered. Released
-- with the forms it describes.
CREATE TABLE clip_form_sets (
    item_id     TEXT PRIMARY KEY REFERENCES clipboard_items(id) ON DELETE CASCADE,
    captured_at INTEGER NOT NULL,
    -- The sum of the digests of the forms.
    tag         INTEGER NOT NULL DEFAULT 0
) WITHOUT ROWID;
-- Until now a clip held forms its version was copied with, or fewer of them
-- where a policy withheld one: the tag tells such sets apart by their types.
UPDATE clip_representations SET captured_at =
    (SELECT created_at FROM clipboard_items WHERE id = clip_representations.item_id);
INSERT INTO clip_form_sets (item_id, captured_at, tag)
    SELECT item_id, captured_at, SUM(CASE content_type
        WHEN 'text/html' THEN 1 WHEN 'text/rtf' THEN 2 WHEN 'text/uri-list' THEN 4 ELSE 8 END)
    FROM clip_representations GROUP BY item_id;
CREATE TRIGGER clip_form_sets_release_update AFTER UPDATE OF content_ciphertext ON clipboard_items
WHEN OLD.content_ciphertext IS NOT NEW.content_ciphertext
BEGIN
    DELETE FROM clip_form_sets WHERE item_id = OLD.id;
END;
CREATE TRIGGER clip_form_sets_release_delete AFTER DELETE ON clipboard_items
BEGIN
    DELETE FROM clip_form_sets WHERE item_id = OLD.id;
END;
