//! Linux clipboard representation policy, without display-server I/O.
//!
//! X11 targets, Wayland MIME types and the compositor bridges share one
//! vocabulary of native names. [`NATIVE`] maps it onto the shared content
//! types in both directions: capture reads what [`read_forms`] asks for, and
//! a write offers every form under every name of its type.

use copypaste_core::representations::{self, Assembled, Limits};
use copypaste_core::Representation;
use copypaste_ipc::content_type::{
    FILE, HTML, IMAGE_BMP, IMAGE_GIF, IMAGE_JPEG, IMAGE_PNG, IMAGE_TIFF, IMAGE_WEBP, RICH_TEXT,
    TEXT, URI_LIST,
};

/// A list of URIs: a file copy when every entry is a local file, links
/// otherwise.
pub(super) const URI_LIST_NAME: &str = "text/uri-list";

/// Every native name and the content type it carries. Within a type the
/// earlier name is read first, and a writer that names a form once uses the
/// first.
pub(super) static NATIVE: [(&str, &str); 15] = [
    ("text/plain;charset=utf-8", TEXT),
    ("UTF8_STRING", TEXT),
    ("text/plain", TEXT),
    ("TEXT", TEXT),
    ("STRING", TEXT),
    ("text/html", HTML),
    ("text/rtf", RICH_TEXT),
    ("application/rtf", RICH_TEXT),
    (URI_LIST_NAME, URI_LIST),
    ("image/png", IMAGE_PNG),
    ("image/gif", IMAGE_GIF),
    ("image/jpeg", IMAGE_JPEG),
    ("image/webp", IMAGE_WEBP),
    ("image/tiff", IMAGE_TIFF),
    ("image/bmp", IMAGE_BMP),
];

/// One form to offer: the native names it answers to and its bytes.
pub(super) type Form = (Vec<&'static str>, Vec<u8>);

/// Every native name a form of `content_type` is offered under. Files are
/// offered as the URI list of their copies.
pub(super) fn native_names(content_type: &str) -> impl Iterator<Item = &'static str> + '_ {
    let shared = if content_type == FILE {
        URI_LIST
    } else {
        content_type
    };
    NATIVE
        .iter()
        .filter(move |&&(_, kind)| kind == shared)
        .map(|&(name, _)| name)
}

pub(super) fn text_form(text: &str) -> Form {
    (native_names(TEXT).collect(), text.as_bytes().to_vec())
}

/// The forms of one write, primary first, each with its native names. A
/// form without one is left out, and so is a file, which needs metadata only
/// a single write carries; `None` when that is the primary.
pub(super) fn named_forms(forms: &[(&str, &[u8])]) -> Option<Vec<Form>> {
    let mut named = Vec::with_capacity(forms.len());
    for (index, &(kind, bytes)) in forms.iter().enumerate() {
        let names: Vec<&'static str> = native_names(kind).collect();
        if kind == FILE || names.is_empty() {
            if index == 0 {
                return None;
            }
            continue;
        }
        named.push((names, bytes.to_vec()));
    }
    Some(named)
}

/// Whether a password-manager hint marks its copy as secret. An empty one does
/// too: GTK 4 offers the hint but cannot send it, as its name is no MIME type.
pub(super) fn marks_secret(hint: &[u8]) -> bool {
    hint.is_empty() || hint.eq_ignore_ascii_case(b"secret")
}

/// What reading one native form returned.
pub(super) enum Fetched {
    Bytes(Vec<u8>),
    /// Larger than the cap it was read with; nothing of it is kept.
    TooLarge,
    /// Refused or unreadable. The copy's other forms are still read.
    Missing,
}

/// One copy as read, before an oversized value is kept as a file.
pub(super) enum Forms {
    /// Local files, as the URI list naming them.
    Files(Vec<u8>),
    Assembled(Assembled),
    /// Nothing fitted inline: the first oversized form, read again within
    /// the spill cap.
    Oversized(Representation),
    /// Nothing fitted inline, nor within the spill cap.
    TooLarge,
}

/// Read every form of one copy through `fetch(native name, cap)`, which
/// returns `None` to abandon the copy, as when its selection changed.
///
/// Each form is read once within its own cap. A URI list is read first:
/// local files stand alone. Only when nothing fits inline is the first
/// oversized form read again, within `spill_cap`, to be kept as a file.
pub(super) fn read_forms(
    offered: impl Fn(&str) -> bool,
    settings: &copypaste_ipc::ConfigData,
    spill_cap: usize,
    mut fetch: impl FnMut(&'static str, usize) -> Option<Fetched>,
) -> Option<Forms> {
    let mut links = None;
    if offered(URI_LIST_NAME) {
        match fetch(URI_LIST_NAME, capture_limit(settings, FILE))? {
            Fetched::Bytes(bytes) if local_file_urls(&bytes).is_some() => {
                return Some(Forms::Files(bytes));
            }
            Fetched::Missing => {}
            fetched => links = Some(fetched),
        }
    }
    let has_links = links.is_some();
    let name = |kind: &str| {
        NATIVE
            .iter()
            .find(|&&(name, native)| native == kind && offered(name))
            .map(|&(name, _)| name)
    };
    let plan = representations::read_plan(
        NATIVE
            .iter()
            .filter(|&&(name, kind)| offered(name) && (kind != URI_LIST || has_links))
            .map(|&(_, kind)| kind),
    );
    let mut read = Vec::with_capacity(plan.len());
    let mut oversized = None;
    for kind in plan {
        let cap = capture_limit(settings, kind);
        let fetched = match kind {
            URI_LIST => links.take()?,
            _ => fetch(name(kind)?, cap)?,
        };
        match fetched {
            Fetched::Bytes(bytes) if bytes.len() <= cap => {
                read.push(Representation::new(kind, decoded(kind, bytes)));
            }
            Fetched::Bytes(_) | Fetched::TooLarge => {
                oversized.get_or_insert(kind);
            }
            Fetched::Missing => {}
        }
    }
    if let Some(assembled) = representations::assemble(read, Limits::new(settings)) {
        return Some(Forms::Assembled(assembled));
    }
    let kind = oversized?;
    if spill_cap <= capture_limit(settings, kind) {
        return Some(Forms::TooLarge);
    }
    Some(match fetch(name(kind)?, spill_cap)? {
        Fetched::Bytes(bytes) if bytes.len() <= spill_cap => {
            Forms::Oversized(Representation::new(kind, decoded(kind, bytes)))
        }
        Fetched::Bytes(_) | Fetched::TooLarge => Forms::TooLarge,
        Fetched::Missing => return None,
    })
}

fn decoded(content_type: &str, bytes: Vec<u8>) -> Vec<u8> {
    if content_type == HTML {
        decode_html(bytes)
    } else {
        bytes
    }
}

/// HTML as UTF-8. Firefox and Chromium sometimes publish it as UTF-16 behind
/// a byte order mark.
fn decode_html(bytes: Vec<u8>) -> Vec<u8> {
    let unit: fn([u8; 2]) -> u16 = match bytes.get(..2) {
        Some([0xff, 0xfe]) => u16::from_le_bytes,
        Some([0xfe, 0xff]) => u16::from_be_bytes,
        _ => return bytes,
    };
    let units = bytes[2..]
        .chunks_exact(2)
        .map(|pair| unit([pair[0], pair[1]]));
    char::decode_utf16(units)
        .map(|decoded| decoded.unwrap_or(char::REPLACEMENT_CHARACTER))
        .collect::<String>()
        .into_bytes()
}

pub(super) fn capture_limit(settings: &copypaste_ipc::ConfigData, content_type: &str) -> usize {
    settings
        .capture_limit_bytes(content_type)
        .min(copypaste_ipc::MAX_CONTENT_BYTES as u64) as usize
}

/// Every URI of a list of local files, in order, or `None` when any is not one.
pub(super) fn local_file_urls(bytes: &[u8]) -> Option<Vec<url::Url>> {
    let urls = std::str::from_utf8(bytes)
        .ok()?
        .lines()
        .filter(|line| !line.is_empty() && !line.starts_with('#'))
        .map(local_file_url)
        .collect::<Option<Vec<_>>>()?;
    (1..=copypaste_payload::MAX_FILES_PER_CLIP)
        .contains(&urls.len())
        .then_some(urls)
}

fn local_file_url(uri: &str) -> Option<url::Url> {
    let url = url::Url::parse(uri).ok()?;
    (url.scheme() == "file"
        && url
            .host_str()
            .is_none_or(|host| host.is_empty() || host.eq_ignore_ascii_case("localhost"))
        && url.username().is_empty()
        && url.password().is_none()
        && url.port().is_none()
        && url.query().is_none()
        && url.fragment().is_none())
    .then_some(url)
}

/// A `text/uri-list` body for local paths; one path keeps its bare URI.
pub(super) fn uri_list(paths: &[std::path::PathBuf]) -> Option<Vec<u8>> {
    let uris = paths
        .iter()
        .map(|path| url::Url::from_file_path(path).ok().map(String::from))
        .collect::<Option<Vec<_>>>()?;
    Some(uris.join("\r\n").into_bytes())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn an_unreadable_password_manager_hint_still_marks_a_secret() {
        assert!(marks_secret(b"secret") && marks_secret(b""));
        assert!(!marks_secret(b"public"));
    }

    fn bytes(value: &[u8]) -> Option<Fetched> {
        Some(Fetched::Bytes(value.to_vec()))
    }

    #[test]
    fn a_local_file_list_stands_alone_and_a_link_list_rides_beside_its_text() {
        let settings = copypaste_ipc::ConfigData::default();
        let offered = |name: &str| matches!(name, URI_LIST_NAME | "UTF8_STRING");
        let mut asked = Vec::new();
        let files = read_forms(offered, &settings, usize::MAX, |name, _| {
            asked.push(name);
            bytes(b"file:///tmp/a\r\nfile:///tmp/b\r\n")
        });
        assert!(matches!(files, Some(Forms::Files(_))));
        assert_eq!(asked, [URI_LIST_NAME]);

        asked.clear();
        let links = read_forms(offered, &settings, usize::MAX, |name, _| {
            asked.push(name);
            match name {
                URI_LIST_NAME => bytes(b"https://example.test/a\r\n"),
                _ => bytes(b"Example"),
            }
        });
        let Some(Forms::Assembled(set)) = links else {
            panic!("a link list is kept with its text");
        };
        assert_eq!(set.primary, Representation::new(TEXT, b"Example".to_vec()));
        assert_eq!(set.extras[0].content_type, URI_LIST);
        assert_eq!(asked, [URI_LIST_NAME, "UTF8_STRING"], "each read once");
    }

    #[test]
    fn text_is_read_through_its_most_faithful_offered_name() {
        let settings = copypaste_ipc::ConfigData::default();
        let mut asked = Vec::new();
        read_forms(
            |name| matches!(name, "STRING" | "TEXT" | "text/plain" | "UTF8_STRING"),
            &settings,
            usize::MAX,
            |name, _| {
                asked.push(name);
                bytes(b"text")
            },
        );
        assert_eq!(asked, ["UTF8_STRING"]);
    }

    #[test]
    fn html_published_as_utf16_is_kept_as_utf8() {
        assert_eq!(
            decode_html(b"\xff\xfe<\0b\0>\0\xe9\0".to_vec()),
            "<b>é".as_bytes()
        );
        assert_eq!(decode_html(b"\xfe\xff\0<\0b\0>".to_vec()), b"<b>");
        assert_eq!(decode_html(b"<b>".to_vec()), b"<b>");
    }

    #[test]
    fn every_form_is_offered_under_every_name_of_its_type() {
        let written: [(&str, &[u8]); 6] = [
            (TEXT, b"t"),
            (HTML, b"h"),
            (RICH_TEXT, b"r"),
            (URI_LIST, b"u"),
            (IMAGE_WEBP, b"w"),
            ("application/x-unknown", b"x"),
        ];
        let forms = named_forms(&written).unwrap();
        let names: Vec<_> = forms.iter().map(|(names, _)| names.as_slice()).collect();
        assert_eq!(
            names,
            [
                &[
                    "text/plain;charset=utf-8",
                    "UTF8_STRING",
                    "text/plain",
                    "TEXT",
                    "STRING"
                ][..],
                &["text/html"],
                &["text/rtf", "application/rtf"],
                &[URI_LIST_NAME],
                &["image/webp"],
            ]
        );
        assert_eq!(native_names(FILE).collect::<Vec<_>>(), [URI_LIST_NAME]);
        let unnamed_primary: [(&str, &[u8]); 2] = [("application/x-unknown", b"x"), (TEXT, b"t")];
        assert!(named_forms(&unnamed_primary).is_none());
    }

    #[test]
    fn only_a_copy_with_nothing_inline_reads_its_oversized_form_again() {
        let settings = copypaste_ipc::ConfigData {
            max_text_size_bytes: 10,
            ..Default::default()
        };
        let offered = |name: &str| name == "UTF8_STRING";
        let mut caps = Vec::new();
        let mut fetch = |_, cap| {
            caps.push(cap);
            Some(if cap < 100 {
                Fetched::TooLarge
            } else {
                Fetched::Bytes(vec![b'a'; 100])
            })
        };
        let spilled = read_forms(offered, &settings, 1000, &mut fetch);
        assert!(matches!(spilled, Some(Forms::Oversized(form)) if form.bytes.len() == 100));
        let refused = read_forms(offered, &settings, 10, &mut fetch);
        assert!(matches!(refused, Some(Forms::TooLarge)));
        assert_eq!(caps, [10, 1000, 10]);
    }

    #[test]
    fn file_body_allowance_cannot_expand_native_uri_metadata_read() {
        let settings = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MAX_FILE_SIZE_BYTES,
            ..Default::default()
        };
        assert_eq!(
            capture_limit(&settings, copypaste_ipc::content_type::FILE),
            copypaste_ipc::MAX_CONTENT_BYTES
        );
        let smaller = copypaste_ipc::ConfigData {
            max_text_size_bytes: 1234,
            max_image_size_bytes: 5678,
            ..settings
        };
        assert_eq!(
            capture_limit(&smaller, copypaste_ipc::content_type::TEXT),
            1234
        );
        assert_eq!(
            capture_limit(&smaller, copypaste_ipc::content_type::IMAGE_TIFF),
            5678
        );
    }

    #[test]
    fn one_local_uri_ignores_list_comments_and_empty_lines() {
        let urls = local_file_urls(b"# copied files\r\n\r\nfile:///tmp/%D0%A3%D0%BA%D1%80%D0%B0%D1%97%D0%BD%D0%B0.txt\r\n\r\n").unwrap();
        assert_eq!(urls.len(), 1);
        assert_eq!(urls[0].scheme(), "file");
        assert_eq!(
            urls[0].path(),
            "/tmp/%D0%A3%D0%BA%D1%80%D0%B0%D1%97%D0%BD%D0%B0.txt"
        );
        assert!(local_file_urls(b"# no files\n\n").is_none());
    }

    #[test]
    fn files_copied_together_keep_their_order_and_reject_any_nonlocal_member() {
        let urls = local_file_urls(b"file:///tmp/b\r\nfile:///tmp/a\r\n").unwrap();
        let paths: Vec<_> = urls.iter().map(|url| url.path()).collect();
        assert_eq!(paths, ["/tmp/b", "/tmp/a"]);
        assert!(local_file_urls(b"file:///tmp/a\nhttps://example.test/b\n").is_none());
        let paths = urls
            .iter()
            .map(|url| url.to_file_path().unwrap())
            .collect::<Vec<_>>();
        assert_eq!(uri_list(&paths).unwrap(), b"file:///tmp/b\r\nfile:///tmp/a");
    }

    #[test]
    fn file_uris_follow_the_macos_local_url_gate() {
        for uri in [
            "file:///tmp/a?download=1",
            "file:///tmp/a#fragment",
            "https://example.test/a",
            "file://remote.example/tmp/a",
            "file://user:password@localhost/tmp/a",
            "file://localhost:123/tmp/a",
        ] {
            assert!(local_file_urls(uri.as_bytes()).is_none(), "{uri}");
        }
        assert!(local_file_urls(b"file:///tmp/local").is_some());
        assert!(local_file_urls(b"file://localhost/tmp/local").is_some());
    }
}
