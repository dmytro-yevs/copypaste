//! The styled preview of a copy's formatted text, carried on a full item.

use serde::{Deserialize, Serialize};

/// Most text one rich preview holds, in bytes. A longer document gets no rich
/// preview: the full item already carries its whole plain text.
pub const MAX_RICH_PREVIEW_TEXT_BYTES: usize = 64 * 1024;

/// Most runs one rich preview holds.
pub const MAX_RICH_PREVIEW_RUNS: usize = 4096;

/// Text in one style. Only the text and its look cross the wire: a link keeps
/// its text and never its target, and nothing names an image, a font or any
/// other resource a client could fetch.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct RichRun {
    pub text: String,
    #[serde(default, skip_serializing_if = "RichStyle::is_plain")]
    pub style: RichStyle,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct RichStyle {
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub bold: bool,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub italic: bool,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub underline: bool,
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub strike: bool,
    /// Inline code or a preformatted block.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub code: bool,
    /// The text of a link.
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub link: bool,
    /// Level 1 to 6 on a heading line, 0 elsewhere.
    #[serde(default, skip_serializing_if = "is_zero")]
    pub heading: u8,
}

impl RichStyle {
    #[must_use]
    pub fn is_plain(&self) -> bool {
        *self == Self::default()
    }
}

fn is_zero(value: &u8) -> bool {
    *value == 0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_plain_run_carries_only_its_text() {
        let plain = RichRun {
            text: "plain".into(),
            style: RichStyle::default(),
        };
        assert_eq!(
            serde_json::to_value(&plain).unwrap(),
            serde_json::json!({"text": "plain"})
        );
        let bold = RichRun {
            text: "bold".into(),
            style: RichStyle {
                bold: true,
                ..RichStyle::default()
            },
        };
        let encoded = serde_json::to_value(&bold).unwrap();
        assert_eq!(
            encoded,
            serde_json::json!({"text": "bold", "style": {"bold": true}})
        );
        assert_eq!(serde_json::from_value::<RichRun>(encoded).unwrap(), bold);
    }
}
