-- The other forms one copy offered beside its primary payload: formatted
-- text, a picture, links. Each is sealed under the item key with the item id
-- and its own content type as associated data. A content change or a delete
-- of the clip releases them, as it releases the clip's file bodies.
CREATE TABLE clip_representations (
    item_id      TEXT NOT NULL REFERENCES clipboard_items(id) ON DELETE CASCADE,
    content_type TEXT NOT NULL,
    ciphertext   BLOB NOT NULL,
    PRIMARY KEY (item_id, content_type)
);
CREATE TRIGGER clip_representations_release_update AFTER UPDATE OF content_ciphertext ON clipboard_items
WHEN OLD.content_ciphertext IS NOT NEW.content_ciphertext
BEGIN
    DELETE FROM clip_representations WHERE item_id = OLD.id;
END;
CREATE TRIGGER clip_representations_release_delete AFTER DELETE ON clipboard_items
BEGIN
    DELETE FROM clip_representations WHERE item_id = OLD.id;
END;
