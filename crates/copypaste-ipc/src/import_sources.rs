//! Importing the history another clipboard manager keeps on this device.
//!
//! The daemon reads the other manager's store; clients name a source and,
//! optionally, a store file chosen by the user. No path is ever echoed back.

use serde::{Deserialize, Serialize};

/// A clipboard manager whose stored history can be imported.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum ImportSource {
    Maccy,
    Alfred,
    Ditto,
    Copyq,
    Ecopaste,
}

impl ImportSource {
    pub const ALL: [Self; 5] = [
        Self::Maccy,
        Self::Alfred,
        Self::Ditto,
        Self::Copyq,
        Self::Ecopaste,
    ];

    /// The wire and command-line spelling.
    #[must_use]
    pub fn id(self) -> &'static str {
        match self {
            Self::Maccy => "maccy",
            Self::Alfred => "alfred",
            Self::Ditto => "ditto",
            Self::Copyq => "copyq",
            Self::Ecopaste => "ecopaste",
        }
    }

    /// The product name, which is not translated.
    #[must_use]
    pub fn name(self) -> &'static str {
        match self {
            Self::Maccy => "Maccy",
            Self::Alfred => "Alfred",
            Self::Ditto => "Ditto",
            Self::Copyq => "CopyQ",
            Self::Ecopaste => "EcoPaste",
        }
    }

    #[must_use]
    pub fn from_id(id: &str) -> Option<Self> {
        Self::ALL.into_iter().find(|source| source.id() == id)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "op", rename_all = "snake_case")]
pub enum ImportSourceOp {
    /// Sources whose store exists at its usual place on this device.
    Detect,
    /// How many clips a store holds and when they were copied, read without
    /// importing. Without `source`, the format of `path` is recognised.
    Preview {
        #[serde(default)]
        source: Option<ImportSource>,
        #[serde(default)]
        path: Option<String>,
    },
    /// Import a store through the normal ingest path, answered with
    /// [`crate::ResponseData::Progress`] frames and a final
    /// [`crate::ResponseData::Import`]. Closing the stream stops the import;
    /// clips stored before that stay.
    Run {
        source: ImportSource,
        #[serde(default)]
        path: Option<String>,
    },
}

impl ImportSourceOp {
    #[must_use]
    pub fn streams_progress(&self) -> bool {
        matches!(self, Self::Run { .. })
    }
}

impl crate::OpGates for ImportSourceOp {
    fn requires_ready(&self) -> bool {
        matches!(self, Self::Run { .. })
    }

    fn interactive(&self) -> bool {
        false
    }

    fn blocking_weight(&self) -> u32 {
        match self {
            Self::Run { .. } => crate::limits::content_weight_units(8),
            _ => 0,
        }
    }

    fn is_long_running(&self) -> bool {
        !matches!(self, Self::Detect)
    }

    fn privileged(&self) -> bool {
        false
    }

    fn streams_progress(&self) -> bool {
        ImportSourceOp::streams_progress(self)
    }
}

/// A source found on this device.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct DetectedImportSource {
    pub source: ImportSource,
    /// The identifier capture attribution uses for the manager itself on this
    /// platform, so a client can show its installed icon.
    #[serde(default)]
    pub app_id: Option<String>,
}

/// What an import of a store would read.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct ImportPreview {
    pub source: ImportSource,
    pub count: u64,
    #[serde(default)]
    pub oldest_ms: Option<i64>,
    #[serde(default)]
    pub newest_ms: Option<i64>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_source_round_trips_through_its_id() {
        for source in ImportSource::ALL {
            assert_eq!(ImportSource::from_id(source.id()), Some(source));
            assert_eq!(
                serde_json::to_value(source).unwrap(),
                serde_json::Value::String(source.id().into())
            );
        }
    }
}
