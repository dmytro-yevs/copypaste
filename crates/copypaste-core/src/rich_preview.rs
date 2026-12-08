//! A styled, bounded preview of a copy's formatted text, for every host.
//!
//! The HTML form is read, else the RTF form. Text and its character styles
//! survive; link targets, images, scripts and style sheets are dropped and
//! nothing is fetched. A preview past [`MAX_RICH_PREVIEW_TEXT_BYTES`] or
//! [`MAX_RICH_PREVIEW_RUNS`] is not offered: the client shows the plain text
//! the full item carries anyway.

use copypaste_ipc::content_type::{HTML, RICH_TEXT};
use copypaste_ipc::payload::{
    RichRun, RichStyle, MAX_RICH_PREVIEW_RUNS, MAX_RICH_PREVIEW_TEXT_BYTES,
};
use html2text::render::{TaggedLine, TextDecorator};

use crate::{ItemKey, Representation, Store};

/// HTML past this is not parsed for a preview: its document tree costs a
/// multiple of its size, and its text would be past the preview bound anyway.
const MAX_HTML_SOURCE_BYTES: usize = 1024 * 1024;

/// Heading lines are marked by a private-use character per level, the only
/// way the renderer reports a heading; the mark never reaches the preview.
const HEADING_MARK: u32 = 0xE000;

/// The preview of `item_id`'s formatted form, given the content types it
/// keeps. Every failure leaves the plain preview, so none is an error here.
#[must_use]
pub fn for_item(
    store: &Store,
    key: &ItemKey,
    item_id: &str,
    formats: &[String],
) -> Option<Vec<RichRun>> {
    let has = |kind: &str| formats.iter().any(|format| format == kind);
    if !has(HTML) && !has(RICH_TEXT) {
        return None;
    }
    [HTML, RICH_TEXT].into_iter().find_map(|kind| {
        if !has(kind) {
            return None;
        }
        let form = match store.representation(item_id, kind) {
            Ok(form) => form?,
            Err(error) => {
                tracing::warn!(?error, "a formatted preview could not be read");
                return None;
            }
        };
        match crate::representations::open(item_id, &form, key) {
            Ok(rep) => preview(&rep),
            Err(error) => {
                tracing::warn!(?error, "a formatted preview could not be opened");
                None
            }
        }
    })
}

/// The styled runs of one formatted form; `None` for any other type.
#[must_use]
pub fn preview(rep: &Representation) -> Option<Vec<RichRun>> {
    let text = rep.text()?;
    match rep.content_type.as_str() {
        HTML => of_html(text),
        RICH_TEXT => of_rtf(text),
        _ => None,
    }
}

fn of_html(html: &str) -> Option<Vec<RichRun>> {
    if html.len() > MAX_HTML_SOURCE_BYTES {
        return None;
    }
    let lines = html2text::config::with_decorator(Decorator)
        .raw_mode(true)
        .unicode_strikeout(false)
        .allow_width_overflow()
        .lines_from_read(html.as_bytes(), html.len().max(1))
        .inspect_err(|error| tracing::debug!(%error, "HTML gave no formatted preview"))
        .ok()?;
    let mut runs = Runs::default();
    for (index, line) in lines.iter().enumerate() {
        if index > 0 && !runs.push("\n", RichStyle::default()) {
            return None;
        }
        if !push_line(&mut runs, line) {
            return None;
        }
    }
    runs.finish()
}

/// One rendered line; false once the preview is past its bounds.
fn push_line(runs: &mut Runs, line: &TaggedLine<Vec<Mark>>) -> bool {
    let mut heading = 0;
    for piece in line.tagged_strings() {
        // A list or quote prefix can share the piece that holds the mark.
        let unmarked;
        let mut text = piece.s.as_str();
        if let Some(level) = text.chars().find_map(heading_level) {
            heading = level;
            unmarked = text.replace(|c: char| heading_level(c).is_some(), "");
            text = unmarked.as_str();
        }
        let mut style = RichStyle {
            heading,
            ..RichStyle::default()
        };
        for mark in &piece.tag {
            match mark {
                Mark::Plain => {}
                Mark::Emphasis => style.italic = true,
                Mark::Strong => style.bold = true,
                Mark::Strike => style.strike = true,
                Mark::Code => style.code = true,
                Mark::Link => style.link = true,
            }
        }
        if !runs.push(text, style) {
            return false;
        }
    }
    true
}

fn heading_level(mark: char) -> Option<u8> {
    u32::from(mark)
        .checked_sub(HEADING_MARK)
        .filter(|level| (1..=6).contains(level))
        .and_then(|level| u8::try_from(level).ok())
}

fn of_rtf(rtf: &str) -> Option<Vec<RichRun>> {
    let parser = rclip_rtf::Parser::new(rtf.as_bytes())
        .inspect_err(|error| tracing::debug!(?error, "RTF gave no formatted preview"))
        .ok()?;
    let mut runs = Runs::default();
    let mut decoded = [0; 4];
    for run in parser {
        let run = run.ok()?;
        let style = RichStyle {
            bold: run.props.bold,
            italic: run.props.italic,
            underline: run.props.underline,
            strike: run.props.strike,
            ..RichStyle::default()
        };
        let pushed = match run.text {
            rclip_rtf::RunText::Text(value) => runs.push(value, style),
            rclip_rtf::RunText::Char(value) => runs.push(value.encode_utf8(&mut decoded), style),
            rclip_rtf::RunText::ParagraphBreak | rclip_rtf::RunText::LineBreak => {
                runs.push("\n", RichStyle::default())
            }
        };
        if !pushed {
            return None;
        }
    }
    runs.finish()
}

/// Runs merged by style, within the preview bounds.
#[derive(Default)]
struct Runs {
    runs: Vec<RichRun>,
    bytes: usize,
}

impl Runs {
    /// False once the text or the run count is past its bound.
    fn push(&mut self, text: &str, style: RichStyle) -> bool {
        if text.is_empty() || (self.runs.is_empty() && text.trim_matches(['\n', '\r']).is_empty()) {
            return true;
        }
        self.bytes += text.len();
        if self.bytes > MAX_RICH_PREVIEW_TEXT_BYTES {
            return false;
        }
        if let Some(last) = self.runs.last_mut().filter(|last| last.style == style) {
            last.text.push_str(text);
            return true;
        }
        if self.runs.len() == MAX_RICH_PREVIEW_RUNS {
            return false;
        }
        self.runs.push(RichRun {
            text: text.to_owned(),
            style,
        });
        true
    }

    /// Without its trailing line ends; `None` when no visible text remains.
    fn finish(mut self) -> Option<Vec<RichRun>> {
        while let Some(last) = self.runs.last_mut() {
            let kept = last.text.trim_end_matches(['\n', '\r']).len();
            last.text.truncate(kept);
            if !last.text.is_empty() {
                break;
            }
            self.runs.pop();
        }
        self.runs
            .iter()
            .any(|run| !run.text.trim().is_empty())
            .then_some(self.runs)
    }
}

/// What the renderer reports around a span of text. Link targets and image
/// sources are dropped as they are reported.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
enum Mark {
    #[default]
    Plain,
    Emphasis,
    Strong,
    Strike,
    Code,
    Link,
}

#[derive(Debug, Clone, Copy)]
struct Decorator;

impl TextDecorator for Decorator {
    type Annotation = Mark;

    fn decorate_link_start(&mut self, _url: &str) -> (String, Mark) {
        (String::new(), Mark::Link)
    }

    fn decorate_link_end(&mut self) -> String {
        String::new()
    }

    fn decorate_em_start(&self) -> (String, Mark) {
        (String::new(), Mark::Emphasis)
    }

    fn decorate_em_end(&self) -> String {
        String::new()
    }

    fn decorate_strong_start(&self) -> (String, Mark) {
        (String::new(), Mark::Strong)
    }

    fn decorate_strong_end(&self) -> String {
        String::new()
    }

    fn decorate_strikeout_start(&self) -> (String, Mark) {
        (String::new(), Mark::Strike)
    }

    fn decorate_strikeout_end(&self) -> String {
        String::new()
    }

    fn decorate_code_start(&self) -> (String, Mark) {
        (String::new(), Mark::Code)
    }

    fn decorate_code_end(&self) -> String {
        String::new()
    }

    fn decorate_preformat_first(&self) -> Mark {
        Mark::Code
    }

    fn decorate_preformat_cont(&self) -> Mark {
        Mark::Code
    }

    fn decorate_image(&mut self, _src: &str, _title: &str) -> (String, Mark) {
        (String::new(), Mark::Plain)
    }

    fn header_prefix(&self, level: usize) -> String {
        u32::try_from(level.clamp(1, 6))
            .ok()
            .and_then(|level| char::from_u32(HEADING_MARK + level))
            .map(String::from)
            .unwrap_or_default()
    }

    fn quote_prefix(&self) -> String {
        "│ ".into()
    }

    fn unordered_item_prefix(&self) -> String {
        "• ".into()
    }

    fn ordered_item_prefix(&self, i: i64) -> String {
        format!("{i}. ")
    }

    fn make_subblock_decorator(&self) -> Self {
        *self
    }

    fn decorate_superscript_start(&self) -> (String, Mark) {
        (String::new(), Mark::Plain)
    }

    fn decorate_superscript_end(&self) -> String {
        String::new()
    }

    fn finalise(&mut self, _urls: Vec<String>) -> Vec<TaggedLine<Mark>> {
        Vec::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn html(body: &str) -> Option<Vec<RichRun>> {
        preview(&Representation::new(HTML, body.as_bytes().to_vec()))
    }

    fn styled(runs: &[RichRun], text: &str) -> RichStyle {
        runs.iter()
            .find(|run| run.text == text)
            .unwrap_or_else(|| panic!("no run {text:?} in {runs:?}"))
            .style
    }

    fn text(runs: &[RichRun]) -> String {
        runs.iter().map(|run| run.text.as_str()).collect()
    }

    #[test]
    fn html_keeps_character_styles_link_text_headings_and_list_markers() {
        let runs = html(
            "<h2>Title</h2><p>Say <b>bold</b> and <i>soft</i> \
             <a href=\"https://example.test/x\">here</a></p><ul><li>one</li></ul>",
        )
        .unwrap();
        assert_eq!(styled(&runs, "Title").heading, 2);
        assert!(styled(&runs, "bold").bold);
        assert!(styled(&runs, "soft").italic);
        assert!(styled(&runs, "here").link);
        let all = text(&runs);
        assert!(all.contains("• one"), "{all:?}");
        assert!(
            !all.contains("example.test"),
            "a link target leaked: {all:?}"
        );
        assert!(
            !all.contains('\u{E002}'),
            "the heading mark leaked: {all:?}"
        );
    }

    #[test]
    fn scripts_styles_and_images_leave_no_text() {
        let runs = html(
            "<style>p{color:red}</style><script>steal()</script>\
             <p>kept<img src=\"https://example.test/a.png\" alt=\"picture\"></p>",
        )
        .unwrap();
        assert_eq!(text(&runs), "kept");
        assert!(html("<img src=\"https://example.test/a.png\">").is_none());
    }

    #[test]
    fn a_preview_past_its_bound_is_not_offered() {
        let fits = "a".repeat(MAX_RICH_PREVIEW_TEXT_BYTES - 16);
        assert!(html(&format!("<p>{fits}</p>")).is_some());
        let over = "a".repeat(MAX_RICH_PREVIEW_TEXT_BYTES + 1);
        assert!(html(&format!("<p>{over}</p>")).is_none());
        let runs = "<b>x</b>y".repeat(MAX_RICH_PREVIEW_RUNS);
        assert!(html(&format!("<p>{runs}</p>")).is_none());
    }

    #[test]
    fn rtf_keeps_its_character_styles() {
        let runs = preview(&Representation::new(
            RICH_TEXT,
            br"{\rtf1\ansi plain \b bold\b0  \ul under\ulnone\par next}".to_vec(),
        ))
        .unwrap();
        assert!(styled(&runs, "bold").bold);
        assert!(styled(&runs, "under").underline);
        assert!(text(&runs).ends_with("\nnext"), "{runs:?}");
        assert!(preview(&Representation::new(RICH_TEXT, b"not rtf".to_vec())).is_none());
    }
}
