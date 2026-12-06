//! Reads a text-history export item by item, so a large file is never held
//! whole. The counterpart of [`crate::export_file`].

use std::fmt;
use std::io::{self, BufReader, Read};
use std::ops::ControlFlow;
use std::path::Path;

use copypaste_ipc::ExportItem;
use serde::de::{self, DeserializeSeed, IgnoredAny, MapAccess, SeqAccess, Visitor};

/// Whether the file at `path` starts like an export: a JSON object.
pub(crate) fn is_export(path: &Path) -> bool {
    let Ok(file) = std::fs::File::open(path) else {
        return false;
    };
    BufReader::new(file)
        .bytes()
        .map_while(Result::ok)
        .find(|byte| !byte.is_ascii_whitespace())
        == Some(b'{')
}

/// Hands every item of the export at `path` to `visit` until it breaks.
pub(crate) fn read_items(
    path: &Path,
    mut visit: impl FnMut(ExportItem) -> ControlFlow<()>,
) -> io::Result<()> {
    let file = BufReader::new(std::fs::File::open(path)?);
    let mut stopped = false;
    let mut deserializer = serde_json::Deserializer::from_reader(file);
    let result = de::Deserializer::deserialize_map(
        &mut deserializer,
        Document {
            visit: &mut visit,
            stopped: &mut stopped,
        },
    );
    match result {
        Ok(()) => Ok(()),
        Err(_) if stopped => Ok(()),
        Err(error) => Err(io::Error::new(io::ErrorKind::InvalidData, error)),
    }
}

struct Document<'a, F> {
    visit: &'a mut F,
    stopped: &'a mut bool,
}

impl<'de, F: FnMut(ExportItem) -> ControlFlow<()>> Visitor<'de> for Document<'_, F> {
    type Value = ();

    fn expecting(&self, formatter: &mut fmt::Formatter) -> fmt::Result {
        formatter.write_str("a CopyPaste text history export")
    }

    fn visit_map<A: MapAccess<'de>>(self, mut map: A) -> Result<(), A::Error> {
        let mut items = false;
        while let Some(key) = map.next_key::<String>()? {
            if key == "items" {
                map.next_value_seed(Items {
                    visit: &mut *self.visit,
                    stopped: &mut *self.stopped,
                })?;
                items = true;
            } else {
                map.next_value::<IgnoredAny>()?;
            }
        }
        if items {
            Ok(())
        } else {
            Err(de::Error::missing_field("items"))
        }
    }
}

struct Items<'a, F> {
    visit: &'a mut F,
    stopped: &'a mut bool,
}

impl<'de, F: FnMut(ExportItem) -> ControlFlow<()>> DeserializeSeed<'de> for Items<'_, F> {
    type Value = ();

    fn deserialize<D: de::Deserializer<'de>>(self, deserializer: D) -> Result<(), D::Error> {
        deserializer.deserialize_seq(self)
    }
}

impl<'de, F: FnMut(ExportItem) -> ControlFlow<()>> Visitor<'de> for Items<'_, F> {
    type Value = ();

    fn expecting(&self, formatter: &mut fmt::Formatter) -> fmt::Result {
        formatter.write_str("a list of exported items")
    }

    fn visit_seq<A: SeqAccess<'de>>(self, mut seq: A) -> Result<(), A::Error> {
        while let Some(item) = seq.next_element::<ExportItem>()? {
            if (self.visit)(item).is_break() {
                *self.stopped = true;
                return Err(de::Error::custom("stopped"));
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_export_streams_its_items_and_stops_when_asked() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("history.json");
        let item = |content: &str| ExportItem {
            privacy: Default::default(),
            content: content.into(),
            content_type: "text".into(),
            created_at: 1_700_000_000_000,
            pinned: false,
        };
        let data = copypaste_ipc::ExportData {
            items: vec![item("one"), item("two"), item("three")],
            skipped_non_text: 0,
            skipped_undecryptable: 0,
            skipped_secret: 0,
        };
        std::fs::write(&path, serde_json::to_vec_pretty(&data).unwrap()).unwrap();
        assert!(is_export(&path));

        let mut seen = Vec::new();
        read_items(&path, |item| {
            seen.push(item.content);
            if seen.len() == 2 {
                ControlFlow::Break(())
            } else {
                ControlFlow::Continue(())
            }
        })
        .unwrap();
        assert_eq!(seen, ["one", "two"]);

        std::fs::write(&path, b"{\"items\": [ {\"broken\": true} ]}").unwrap();
        assert!(read_items(&path, |_| ControlFlow::Continue(())).is_err());
    }
}
