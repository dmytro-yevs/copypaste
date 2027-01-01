//! Session-local summary storage, separate from the authenticated wire model.

use std::collections::{HashMap, HashSet};

use super::SyncError;
use crate::protocol::ItemSummary;

/// A session-owned snapshot of exactly the summaries sent and received.
/// Implementations may spill to protected storage. All rows, including duplicate
/// remote IDs, are retained in wire order until the session completes.
pub trait SummaryWorkspace: Send {
    /// Whether the next operation may perform blocking storage work.
    fn may_block(&self, _incoming: &[ItemSummary]) -> bool {
        false
    }
    fn add_advertised(&mut self, items: &[ItemSummary]) -> Result<(), SyncError>;
    /// Local metadata captured for IDs in one remote page. This comparison
    /// snapshot must never grant permission to serve an unadvertised row.
    fn add_comparison(&mut self, items: &[ItemSummary]) -> Result<(), SyncError>;
    fn add_remote(&mut self, items: &[ItemSummary]) -> Result<(), SyncError>;
    fn remote_page(
        &mut self,
        after: u64,
        limit: usize,
    ) -> Result<Vec<(u64, ItemSummary)>, SyncError>;
    fn advertised(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError>;
    fn comparison(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError>;
    fn wanted(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError>;
    fn set_wanted(&mut self, item: &ItemSummary) -> Result<(), SyncError>;
    fn remote_wins(&mut self, item: &ItemSummary) -> Result<bool, SyncError> {
        Ok(match self.comparison(&item.item_id)? {
            None => true,
            Some(local) => super::merge::remote_version_wins(&local, item),
        })
    }
    fn consider_wanted(&mut self, item: &ItemSummary) -> Result<bool, SyncError> {
        if self.wanted(&item.item_id)?.is_some_and(|seen| {
            super::merge_decision_by_summary(&seen, item) != super::MergeDecision::TakeRemote
        }) {
            return Ok(false);
        }
        self.set_wanted(item)?;
        Ok(true)
    }
    fn defer(&mut self, id: &str) -> Result<(), SyncError>;
    fn is_deferred(&mut self, id: &str) -> Result<bool, SyncError>;
    /// Keep at most `limit` newest wanted IDs; mark the rest as deferred.
    fn finish_plan(&mut self, limit: usize) -> Result<(Vec<ItemSummary>, usize), SyncError>;
}

/// Default backend for in-memory/test sources. Production sources may override
/// the factory to use bounded, encrypted session storage.
#[derive(Default)]
pub struct MemorySummaryWorkspace {
    advertised: HashMap<String, ItemSummary>,
    comparison: HashMap<String, ItemSummary>,
    remote: Vec<ItemSummary>,
    wanted: HashMap<String, ItemSummary>,
    deferred: HashSet<String>,
}

impl MemorySummaryWorkspace {
    /// Move an existing small session into another backend in bounded batches.
    /// If the target fails, the session must fail rather than omit summaries.
    pub fn spill_into(mut self, target: &mut dyn SummaryWorkspace) -> Result<(), SyncError> {
        let mut batch = Vec::with_capacity(256);
        for (_, item) in self.advertised.drain() {
            batch.push(item);
            if batch.len() == 256 {
                target.add_advertised(&batch)?;
                batch.clear();
            }
        }
        target.add_advertised(&batch)?;
        batch.clear();
        for (_, item) in self.comparison.drain() {
            batch.push(item);
            if batch.len() == 256 {
                target.add_comparison(&batch)?;
                batch.clear();
            }
        }
        target.add_comparison(&batch)?;
        batch.clear();
        for item in self.remote.drain(..) {
            batch.push(item);
            if batch.len() == 256 {
                target.add_remote(&batch)?;
                batch.clear();
            }
        }
        target.add_remote(&batch)?;
        for (_, item) in self.wanted.drain() {
            target.set_wanted(&item)?;
        }
        for id in self.deferred.drain() {
            target.defer(&id)?;
        }
        Ok(())
    }
}

impl SummaryWorkspace for MemorySummaryWorkspace {
    fn remote_wins(&mut self, item: &ItemSummary) -> Result<bool, SyncError> {
        Ok(match self.comparison.get(&item.item_id) {
            None => true,
            Some(local) => super::merge::remote_version_wins(local, item),
        })
    }
    fn consider_wanted(&mut self, item: &ItemSummary) -> Result<bool, SyncError> {
        if self.wanted.get(&item.item_id).is_some_and(|seen| {
            super::merge_decision_by_summary(seen, item) != super::MergeDecision::TakeRemote
        }) {
            return Ok(false);
        }
        self.wanted.insert(item.item_id.clone(), item.clone());
        Ok(true)
    }
    fn add_advertised(&mut self, items: &[ItemSummary]) -> Result<(), SyncError> {
        for item in items {
            self.advertised.insert(item.item_id.clone(), item.clone());
        }
        Ok(())
    }
    fn add_comparison(&mut self, items: &[ItemSummary]) -> Result<(), SyncError> {
        for item in items {
            self.comparison.insert(item.item_id.clone(), item.clone());
        }
        Ok(())
    }
    fn add_remote(&mut self, items: &[ItemSummary]) -> Result<(), SyncError> {
        self.remote.extend_from_slice(items);
        Ok(())
    }
    fn remote_page(
        &mut self,
        after: u64,
        limit: usize,
    ) -> Result<Vec<(u64, ItemSummary)>, SyncError> {
        Ok(self
            .remote
            .iter()
            .enumerate()
            .skip(after as usize)
            .take(limit)
            .map(|(i, item)| ((i + 1) as u64, item.clone()))
            .collect())
    }
    fn advertised(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
        Ok(self.advertised.get(id).cloned())
    }
    fn comparison(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
        Ok(self.comparison.get(id).cloned())
    }
    fn wanted(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
        Ok(self.wanted.get(id).cloned())
    }
    fn set_wanted(&mut self, item: &ItemSummary) -> Result<(), SyncError> {
        self.wanted.insert(item.item_id.clone(), item.clone());
        Ok(())
    }
    fn defer(&mut self, id: &str) -> Result<(), SyncError> {
        self.deferred.insert(id.to_owned());
        Ok(())
    }
    fn is_deferred(&mut self, id: &str) -> Result<bool, SyncError> {
        Ok(self.deferred.contains(id))
    }
    fn finish_plan(&mut self, limit: usize) -> Result<(Vec<ItemSummary>, usize), SyncError> {
        let mut ordered: Vec<_> = self.wanted.values().cloned().collect();
        ordered.sort_unstable_by_key(|s| std::cmp::Reverse(s.created_at));
        let dropped = ordered.len().saturating_sub(limit);
        for item in ordered.iter().skip(limit) {
            self.deferred.insert(item.item_id.clone());
        }
        ordered.truncate(limit);
        Ok((ordered, dropped))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn summary(id: &str, created_at: i64, hash: &str, deleted: bool) -> ItemSummary {
        ItemSummary {
            item_id: id.into(),
            created_at,
            deleted,
            content_hash: hash.into(),
            origin_device_id: "test-device".into(),
            pinned: false,
            pin_order: None,
            pin_updated_at: 0,
            forms_at: None,
            picture_form: false,
            forms_tag: 0,
        }
    }

    /// A delete keeps the pinned row's `pin_updated_at` on the sender's
    /// tombstone, while a receiver stores a remote tombstone with no pin stamp.
    /// Planning must not want that tombstone for its pin stamp: apply declines
    /// it, so the peer would send it every session.
    #[test]
    fn a_tombstone_pin_stamp_does_not_make_it_a_winner() {
        let stored = summary("deleted", 500, "h", true);
        let mut sent = stored.clone();
        sent.pin_updated_at = 400;
        let mut workspace = MemorySummaryWorkspace::default();
        workspace.add_comparison(&[stored]).unwrap();
        assert!(!workspace.remote_wins(&sent).unwrap());

        let live = summary("live", 500, "h", false);
        let mut pinned = live.clone();
        pinned.pinned = true;
        pinned.pin_order = Some(1.0);
        pinned.pin_updated_at = 400;
        workspace.add_comparison(&[live]).unwrap();
        assert!(workspace.remote_wins(&pinned).unwrap());
    }
}
