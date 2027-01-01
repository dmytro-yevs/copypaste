//! The other forms a clip keeps: named on its History row, styled in its
//! detail.

use copypaste_ipc::{ContentClass, Item, Response, ResponseData};

use crate::Runtime;

impl Runtime {
    /// Names the extra forms of a page's items with one query. A secret row
    /// leaves them out as it leaves out its text, and a failed read leaves
    /// them all out rather than failing the page.
    pub(crate) fn name_formats(&self, items: &mut [Item]) {
        let ids: Vec<&str> = items
            .iter()
            .filter(|item| !item.privacy.secret)
            .map(|item| item.id.as_str())
            .collect();
        if ids.is_empty() {
            return;
        }
        let mut formats = match self.store.representation_types(&ids) {
            Ok(formats) => formats,
            Err(error) => {
                tracing::warn!(?error, "showing a page without clip formats");
                return;
            }
        };
        for item in items.iter_mut().filter(|item| !item.privacy.secret) {
            item.formats = formats.remove(&item.id).unwrap_or_default();
        }
    }

    /// A full item reply with the clip's extra forms and, for text, the
    /// styled preview of its formatted form.
    pub(crate) fn with_formats(&self, mut response: Response) -> Response {
        let Some(ResponseData::Item(item)) = &mut response.data else {
            return response;
        };
        item.formats = match self.store.representation_types(&[item.id.as_str()]) {
            Ok(mut formats) => formats.remove(&item.id).unwrap_or_default(),
            Err(error) => {
                tracing::warn!(?error, "showing a clip without its formats");
                Vec::new()
            }
        };
        if item.content_class == ContentClass::Text {
            item.rich_preview = copypaste_core::rich_preview::for_item(
                &self.store,
                &self.keyring.item_key(),
                &item.id,
                &item.formats,
            );
        }
        response
    }
}

#[cfg(test)]
mod tests {
    use copypaste_core::{RemoteVersion, Representation};
    use copypaste_ipc::content_type::{HTML, TEXT};
    use copypaste_ipc::{Method, ResponseData};

    use crate::tests::{fixture, seed_text};

    #[test]
    fn a_page_names_each_clip_formats_and_the_detail_styles_its_html() {
        let (runtime, _dir) = fixture();
        let extras = [Representation::new(HTML, b"<b>Hello</b> world".to_vec())];
        runtime
            .source
            .apply_version(&RemoteVersion {
                representations: &extras,
                forms_at: None,
                item_id: "formatted",
                content: "Hello world",
                binary_content: None,
                payload_metadata: None,
                content_type: TEXT,
                created_at: 2,
                deleted: false,
                content_hash: None,
                origin_device_id: "remote-device",
                app_bundle_id: None,
                app_name: None,
            })
            .expect("the formatted row is stored");
        seed_text(&runtime, "plain", "plain text");

        let query = Method::HistoryQuery {
            query: copypaste_ipc::HistoryQuery::default(),
            limit: 10,
            cursor: None,
        };
        let page = match runtime.request_blocking(1, query).data {
            Some(ResponseData::Page(page)) => page,
            other => panic!("{other:?}"),
        };
        let formats = |id: &str| {
            let row = page.items.iter().find(|item| item.id == id).unwrap();
            row.formats.clone()
        };
        assert_eq!(formats("formatted"), [HTML]);
        assert!(formats("plain").is_empty());
        assert!(page.items.iter().all(|item| item.rich_preview.is_none()));

        let get = Method::Get {
            id: "formatted".into(),
        };
        let item = match runtime.request_blocking(2, get).data {
            Some(ResponseData::Item(item)) => item,
            other => panic!("{other:?}"),
        };
        assert_eq!(item.formats, [HTML]);
        let runs = item.rich_preview.expect("a styled preview");
        assert!(runs.iter().any(|run| run.text == "Hello" && run.style.bold));
    }
}
