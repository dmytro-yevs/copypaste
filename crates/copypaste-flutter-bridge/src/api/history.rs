//! The clip history: paged queries, search, facets, group counts, tags,
//! bulk deletes, pinned order and spoiler visibility.

use copypaste_ipc::{Method, ResponseData};

use super::clips::{clip, Clip, ClipContentClass, ClipSemanticKind};
use super::devices::{device_class, DeviceClass};
use super::RuntimeError;
use crate::client;

#[derive(Debug, Clone)]
pub struct ClipPage {
    pub clips: Vec<Clip>,
    pub next_cursor: Option<String>,
    pub skipped_undecryptable: u32,
}
#[derive(Debug, Clone)]
pub struct HistoryDeviceFacet {
    pub id: String,
    pub label: String,
    pub device_class: DeviceClass,
}

#[derive(Debug, Clone)]
pub struct HistorySourceAppFacet {
    pub id: String,
    pub label: String,
    pub icon_id: Option<String>,
}
#[derive(Debug, Clone)]
pub struct HistoryFacets {
    pub origin_devices: Vec<HistoryDeviceFacet>,
    pub source_apps: Vec<HistorySourceAppFacet>,
    pub tags: Vec<HistoryTag>,
}

#[derive(Debug, Clone)]
pub struct HistoryTag {
    pub id: String,
    pub name: String,
}
#[derive(Debug, Clone)]
pub struct ClipTags {
    pub clip_id: String,
    pub tag_ids: Vec<String>,
}
#[derive(Debug, Clone)]
pub struct HistoryTags {
    pub tags: Vec<HistoryTag>,
    pub assignments: Vec<ClipTags>,
}

pub async fn history_tags(clip_ids: Vec<String>) -> Result<HistoryTags, RuntimeError> {
    let response = client::request(Method::HistoryTags { clip_ids }).await?;
    let Some(ResponseData::HistoryTags(data)) = response.data else {
        return Err(RuntimeError::internal());
    };
    Ok(HistoryTags {
        tags: data
            .tags
            .into_iter()
            .map(|tag| HistoryTag {
                id: tag.id,
                name: tag.name,
            })
            .collect(),
        assignments: data
            .assignments
            .into_iter()
            .map(|(clip_id, tag_ids)| ClipTags { clip_id, tag_ids })
            .collect(),
    })
}

pub async fn save_history_tag(id: Option<String>, name: String) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Save { id, name },
    })
    .await?;
    Ok(())
}
pub async fn delete_history_tag(id: String) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Delete { id },
    })
    .await?;
    Ok(())
}
pub async fn change_clip_tags(
    clip_ids: Vec<String>,
    tag_ids: Vec<String>,
    assigned: bool,
) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Assign {
            clip_ids,
            tag_ids,
            assigned,
        },
    })
    .await?;
    Ok(())
}

/// Rust-owned query DTO for the generated Flutter API.
///
/// It maps one-for-one to `copypaste_ipc::HistoryQuery`; no Dart model
/// reimplements filtering, ordering or cursor semantics.
#[derive(Debug, Clone)]
pub struct ClipQuery {
    pub search: Option<String>,
    pub content_classes: Vec<ClipContentClass>,
    pub semantic_kinds: Vec<ClipSemanticKind>,
    pub pinned_only: bool,
    pub origin_device_id: Option<String>,
    pub source_app_bundle_id: Option<String>,
    pub sort: ClipSort,
    pub captured_from_ms: Option<i64>,
    pub captured_before_ms: Option<i64>,
    pub tag_ids: Vec<String>,
    pub untagged_only: bool,
}

/// One displayed group of unpinned clips: `[from_ms, before_ms)` in Unix
/// milliseconds, computed by the caller from its own calendar and time zone.
#[derive(Debug, Clone)]
pub struct ClipCountRange {
    pub from_ms: i64,
    pub before_ms: i64,
}

/// Exact sizes of the groups a History list shows; `ranges` follows the
/// order of the request.
#[derive(Debug, Clone)]
pub struct ClipGroupCounts {
    pub pinned: u64,
    pub ranges: Vec<u64>,
}

#[derive(Debug, Clone, Copy)]
pub enum ClipSort {
    Newest,
    Oldest,
    Relevance,
}

pub async fn list_clips(limit: u32, cursor: Option<String>) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::List { limit, cursor }).await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn search_clips(query: String, limit: u32) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::Search { query, limit }).await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// Lazily queries the complete retained history through the daemon's unified
/// filter/sort/cursor contract.
pub async fn query_clips(
    query: ClipQuery,
    limit: u32,
    cursor: Option<String>,
) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::HistoryQuery {
        query: history_query(query),
        limit,
        cursor,
    })
    .await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// Counts the pinned clips `query` lists and its unpinned clips in each
/// range, from indexes only. `None` means the query has a filter that cannot
/// be counted exactly (text search or a kind filter); it is never an estimate.
pub async fn count_clip_groups(
    query: ClipQuery,
    ranges: Vec<ClipCountRange>,
) -> Result<Option<ClipGroupCounts>, RuntimeError> {
    let response = client::request(Method::HistoryCounts {
        query: history_query(query),
        ranges: ranges
            .into_iter()
            .map(|range| copypaste_ipc::HistoryCountRange {
                from_ms: range.from_ms,
                before_ms: range.before_ms,
            })
            .collect(),
    })
    .await?;
    match response.data {
        Some(ResponseData::HistoryCounts(counts)) => Ok(counts.map(|counts| ClipGroupCounts {
            pinned: counts.pinned,
            ranges: counts.ranges,
        })),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn history_facets() -> Result<HistoryFacets, RuntimeError> {
    let response = client::request(Method::HistoryFacets).await?;
    let Some(ResponseData::HistoryFacets(facets)) = response.data else {
        return Err(RuntimeError::internal());
    };
    let origin_devices = facets
        .origin_devices
        .into_iter()
        .map(|row| HistoryDeviceFacet {
            id: row.id,
            label: row.label,
            device_class: device_class(row.device_class),
        })
        .collect();
    let source_apps = facets
        .source_apps
        .into_iter()
        .map(|row| HistorySourceAppFacet {
            id: row.id,
            label: row.label,
            icon_id: row.icon_id,
        })
        .collect();
    Ok(HistoryFacets {
        origin_devices,
        source_apps,
        tags: facets
            .tags
            .into_iter()
            .map(|tag| HistoryTag {
                id: tag.id,
                name: tag.name,
            })
            .collect(),
    })
}

pub async fn delete_clips_through(through: Option<i64>) -> Result<u64, RuntimeError> {
    let response = client::request(Method::DeleteAll { through }).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn history_ceiling() -> Result<u64, RuntimeError> {
    let response = client::request(Method::HistoryCeiling).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
}

/// Revisioned, content-free local spoiler visibility. Never synchronized to peers.
pub struct SpoilerState {
    pub revision: u64,
    pub revealed_ids: Vec<String>,
    /// Revealing or using a secret clip that is not revealed asks the device
    /// owner first.
    pub locked: bool,
    /// Opening the app or Quick Paste asks the device owner first.
    pub app_locked: bool,
}

fn spoiler_state(response: copypaste_ipc::Response) -> Result<SpoilerState, RuntimeError> {
    match response.data {
        Some(ResponseData::SpoilerState {
            revision,
            revealed_ids,
            locked,
            app_locked,
        }) => Ok(SpoilerState {
            revision,
            revealed_ids,
            locked,
            app_locked,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// What the app reports about its lock.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AppLockAction {
    /// The device owner just verified.
    Unlock,
    /// The app is in use.
    Activity,
    /// Lock now.
    Lock,
}

/// Reports the app lock and answers the state every surface reads.
pub async fn app_lock(action: AppLockAction) -> Result<SpoilerState, RuntimeError> {
    let action = match action {
        AppLockAction::Unlock => copypaste_ipc::AppLockAction::Unlock,
        AppLockAction::Activity => copypaste_ipc::AppLockAction::Activity,
        AppLockAction::Lock => copypaste_ipc::AppLockAction::Lock,
    };
    spoiler_state(crate::client::request(Method::AppLock { action }).await?)
}

/// Records that the device owner just verified.
pub async fn unlock_secrets() -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::UnlockSecrets).await?)
}

/// Ends the secret unlock and conceals every clip.
pub async fn lock_secrets() -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::LockSecrets).await?)
}

pub async fn get_spoiler_state() -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::GetSpoilerState).await?)
}

pub async fn set_spoiler_revealed(
    id: Option<String>,
    revealed: bool,
) -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::SetSpoilerRevealed { id, revealed }).await?)
}

pub async fn reorder_pinned_clips(ids: Vec<String>) -> Result<u64, RuntimeError> {
    let response = client::request(Method::ReorderPinned { ids }).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
}

fn history_query(query: ClipQuery) -> copypaste_ipc::HistoryQuery {
    copypaste_ipc::HistoryQuery {
        search: query.search,
        content_classes: query
            .content_classes
            .into_iter()
            .map(content_class_to_ipc)
            .collect(),
        semantic_kinds: query
            .semantic_kinds
            .into_iter()
            .map(semantic_kind_to_ipc)
            .collect(),
        pinned_only: query.pinned_only,
        origin_device_id: query.origin_device_id,
        source_app_bundle_id: query.source_app_bundle_id,
        captured_from_ms: query.captured_from_ms,
        captured_before_ms: query.captured_before_ms,
        tag_ids: query.tag_ids,
        untagged_only: query.untagged_only,
        sort: match query.sort {
            ClipSort::Newest => copypaste_ipc::HistorySort::Newest,
            ClipSort::Oldest => copypaste_ipc::HistorySort::Oldest,
            ClipSort::Relevance => copypaste_ipc::HistorySort::Relevance,
        },
    }
}

fn semantic_kind_to_ipc(value: ClipSemanticKind) -> copypaste_ipc::SemanticKind {
    match value {
        ClipSemanticKind::PlainText => copypaste_ipc::SemanticKind::PlainText,
        ClipSemanticKind::Link => copypaste_ipc::SemanticKind::Link,
        ClipSemanticKind::Email => copypaste_ipc::SemanticKind::Email,
        ClipSemanticKind::Color => copypaste_ipc::SemanticKind::Color,
        ClipSemanticKind::Phone => copypaste_ipc::SemanticKind::Phone,
        ClipSemanticKind::Code => copypaste_ipc::SemanticKind::Code,
        ClipSemanticKind::Json => copypaste_ipc::SemanticKind::Json,
        ClipSemanticKind::Path => copypaste_ipc::SemanticKind::Path,
        ClipSemanticKind::Credentials => copypaste_ipc::SemanticKind::Credentials,
    }
}

fn content_class_to_ipc(value: ClipContentClass) -> copypaste_ipc::ContentClass {
    match value {
        ClipContentClass::Text => copypaste_ipc::ContentClass::Text,
        ClipContentClass::Image => copypaste_ipc::ContentClass::Image,
        ClipContentClass::File => copypaste_ipc::ContentClass::File,
        ClipContentClass::Other => copypaste_ipc::ContentClass::Other,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn history_query_preserves_semantic_filters() {
        let query = history_query(ClipQuery {
            search: Some("needle".into()),
            content_classes: Vec::new(),
            semantic_kinds: vec![ClipSemanticKind::Link, ClipSemanticKind::Color],
            pinned_only: true,
            origin_device_id: None,
            source_app_bundle_id: None,
            sort: ClipSort::Newest,
            captured_from_ms: Some(100),
            captured_before_ms: Some(200),
            tag_ids: vec!["work".into()],
            untagged_only: false,
        });

        assert_eq!(
            query.semantic_kinds,
            vec![
                copypaste_ipc::SemanticKind::Link,
                copypaste_ipc::SemanticKind::Color
            ]
        );
        assert!(query.content_classes.is_empty());
        assert!(query.pinned_only);
    }
}
