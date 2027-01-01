//! One optional background indexer and foreground query cache per host.

use crate::{manager::SearchConfiguration, ModuleError, ModuleManager};
use copypaste_core::{
    storage::ResourceRevisions, HistoryCursor, HistoryPage, HistoryQuery, SemanticMatches,
    SemanticNext, SemanticWork, Store, StoreError,
};
use copypaste_module_sdk::{validate_embeddings, ModuleOutput};
use std::{
    collections::{BTreeMap, VecDeque},
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc, Condvar, Mutex,
    },
    thread::JoinHandle,
    time::{Duration, Instant},
};

struct CachedQuery {
    scope: String,
    text: String,
    vector: Option<Vec<f32>>,
    completed: Instant,
}

#[derive(Clone)]
struct PendingQuery {
    scope: String,
    text: String,
}
#[derive(Default)]
struct QueryQueue {
    queued: VecDeque<PendingQuery>,
    active: Option<PendingQuery>,
}

#[derive(Clone, Debug, Eq, PartialEq)]
struct SemanticRevision {
    generation: String,
    semantic: i64,
}

impl From<ResourceRevisions> for SemanticRevision {
    fn from(revision: ResourceRevisions) -> Self {
        Self {
            generation: revision.generation,
            semantic: revision.semantic,
        }
    }
}

#[derive(Default)]
struct WakeState {
    background_generation: u64,
    urgent_generation: u64,
    observed_revision: Option<SemanticRevision>,
}

fn settled_after_no_work(
    examined: SemanticRevision,
    prune: Result<(), StoreError>,
) -> Option<SemanticRevision> {
    prune.ok().map(|()| examined)
}

const QUERY_CAPACITY: usize = 32;
#[cfg(not(test))]
const FIRST_RETRY_DELAY: Duration = Duration::from_secs(5);
/// Short enough for tests to see several retries of the real loop.
#[cfg(test)]
const FIRST_RETRY_DELAY: Duration = Duration::from_millis(300);
const MAX_RETRY_DELAY: Duration = Duration::from_secs(30 * 60);

/// How often an idle index looks at the history revision for writes it was
/// not told about. The look is one row; nothing else runs at rest.
const MAINTENANCE: Duration = Duration::from_secs(5);
/// The gap left for UI work between two fragments.
const FRAGMENT_YIELD: Duration = Duration::from_millis(15);
/// Passage that any working model embeds. It tells a clip the model cannot
/// take from a model that is out of service.
const MODEL_CHECK: &str = "search";

/// A delay that doubles with every failed attempt.
struct Retry {
    failures: u32,
    at: Instant,
}

impl Retry {
    fn new(now: Instant) -> Self {
        Self {
            failures: 0,
            at: now,
        }
    }

    /// An attempt ahead of time, made for a new clip, leaves the schedule as is.
    fn failed(&mut self, now: Instant, longest: Duration) {
        if now >= self.at {
            self.at = now
                + FIRST_RETRY_DELAY
                    .saturating_mul(1 << self.failures.min(16))
                    .min(longest);
            self.failures = self.failures.saturating_add(1);
        }
    }
}

type ClipKey = (String, String);

/// When failed work is tried again. A clip that fails while the model works
/// waits on its own and the others go ahead. A broken model or database is an
/// outage: it is no clip's fault, and one schedule covers the whole index.
#[derive(Default)]
struct IndexBackoff {
    clips: Vec<(ClipKey, Retry)>,
    outage: Option<Retry>,
}

impl IndexBackoff {
    fn next_due(&self) -> Option<Instant> {
        match &self.outage {
            Some(outage) => Some(outage.at),
            None => self.clips.iter().map(|(_, retry)| retry.at).min(),
        }
    }

    fn suspended(&self, now: Instant) -> bool {
        self.outage.as_ref().is_some_and(|outage| now < outage.at)
    }

    /// The failed clips that may be tried again, the longest due first, and
    /// those that still wait.
    fn failed_clips(&self, now: Instant) -> (Vec<ClipKey>, Vec<ClipKey>) {
        let (mut due, waiting): (Vec<_>, Vec<_>) =
            self.clips.iter().partition(|(_, retry)| now >= retry.at);
        due.sort_by_key(|(_, retry)| retry.at);
        let keys =
            |clips: Vec<&(ClipKey, Retry)>| clips.into_iter().map(|(key, _)| key.clone()).collect();
        (keys(due), keys(waiting))
    }

    fn has_failed(&self, key: &ClipKey) -> bool {
        self.clips.iter().any(|(clip, _)| clip == key)
    }

    fn clip_failed(&mut self, key: ClipKey, now: Instant) {
        self.outage = None;
        if !self.has_failed(&key) {
            self.clips.push((key.clone(), Retry::new(now)));
        }
        // In the long run all failing clips together cost one attempt per
        // MAX_RETRY_DELAY, however many there are.
        let longest = MAX_RETRY_DELAY.saturating_mul(self.clips.len() as u32);
        if let Some((_, retry)) = self.clips.iter_mut().find(|(clip, _)| clip == &key) {
            retry.failed(now, longest);
        }
    }

    fn clip_indexed(&mut self, key: &ClipKey) {
        self.clips.retain(|(clip, _)| clip != key);
        self.outage = None;
    }

    fn out_of_service(&mut self, now: Instant) {
        self.outage
            .get_or_insert_with(|| Retry::new(now))
            .failed(now, MAX_RETRY_DELAY);
    }

    /// Nothing can be tried at `now`: a clip that was due and yet not offered
    /// has been deleted, edited or indexed elsewhere.
    fn settled(&mut self, now: Instant) {
        self.clips.retain(|(_, retry)| now < retry.at);
        self.outage = None;
    }
}

/// What became of one fragment.
enum Indexed {
    Saved,
    /// The clip was deleted or edited meanwhile; the next choice sees that.
    Outdated,
    /// The model works but cannot take this clip.
    Failed,
    /// The model or the database does not work at all.
    OutOfService,
}

pub(crate) type ChangeCallback = Arc<dyn Fn() + Send + Sync>;

pub(crate) struct SearchBinding {
    pub store: Store,
    pub changed: ChangeCallback,
}

pub(crate) struct SemanticSearch {
    store: Store,
    manager: Arc<ModuleManager>,
    changed: ChangeCallback,
    stopped: AtomicBool,
    ready: AtomicBool,
    wake: (Mutex<WakeState>, Condvar),
    worker: Mutex<Option<JoinHandle<()>>>,
    queries: Mutex<VecDeque<CachedQuery>>,
    pending: Mutex<QueryQueue>,
    /// How many times the loop asked the store for work.
    #[cfg(test)]
    work_queries: std::sync::atomic::AtomicUsize,
}

impl SemanticSearch {
    pub fn start(manager: Arc<ModuleManager>, binding: &SearchBinding) -> Arc<Self> {
        let owner = Arc::new(Self {
            store: binding.store.clone(),
            manager,
            changed: Arc::clone(&binding.changed),
            stopped: AtomicBool::new(false),
            ready: AtomicBool::new(false),
            wake: (
                Mutex::new(WakeState {
                    // A new service always indexes the existing durable history.
                    background_generation: 1,
                    ..WakeState::default()
                }),
                Condvar::new(),
            ),
            worker: Mutex::new(None),
            queries: Mutex::new(VecDeque::new()),
            pending: Mutex::new(QueryQueue::default()),
            #[cfg(test)]
            work_queries: std::sync::atomic::AtomicUsize::new(0),
        });
        let service = Arc::clone(&owner);
        let worker = std::thread::Builder::new()
            .name("semantic-index".into())
            .spawn(move || service.index_loop());
        if let Ok(worker) = worker {
            *owner
                .worker
                .lock()
                .unwrap_or_else(|error| error.into_inner()) = Some(worker);
        }
        owner
    }

    pub fn notify(&self) {
        let mut wake = self
            .wake
            .0
            .lock()
            .unwrap_or_else(|error| error.into_inner());
        wake.urgent_generation = wake.urgent_generation.wrapping_add(1);
        drop(wake);
        self.wake.1.notify_one();
    }

    /// Wake idle indexing only when durable semantic input changed. This is a
    /// level-triggered hint; the five-second maintenance wake covers writes by
    /// another process or Store instance.
    pub fn history_changed(&self) {
        let Ok(revision) = self.store.resource_revisions() else {
            return;
        };
        let revision = SemanticRevision::from(revision);
        let mut wake = self
            .wake
            .0
            .lock()
            .unwrap_or_else(|error| error.into_inner());
        if wake.observed_revision.as_ref() == Some(&revision) {
            return;
        }
        wake.observed_revision = Some(revision);
        wake.background_generation = wake.background_generation.wrapping_add(1);
        drop(wake);
        self.wake.1.notify_one();
    }

    fn observe_revision(&self, revision: SemanticRevision) {
        if let Ok(mut wake) = self.wake.0.lock() {
            wake.observed_revision = Some(revision);
        }
    }

    pub fn shutdown(&self) {
        self.stopped.store(true, Ordering::Release);
        if let Ok(mut wake) = self.wake.0.lock() {
            wake.urgent_generation = wake.urgent_generation.wrapping_add(1);
        }
        self.wake.1.notify_all();
        self.manager.stop_inference();
        self.store.clear_semantic_cache();
        self.queries
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .clear();
        if let Some(worker) = self
            .worker
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .take()
        {
            let _ = worker.join();
        }
    }

    fn embeddings(
        &self,
        config: &SearchConfiguration,
        role: &str,
        text: &str,
    ) -> Result<Vec<Vec<f32>>, ModuleError> {
        let result = self.manager.invoke(
            &config.id,
            &config.command,
            BTreeMap::from([
                ("text".into(), serde_json::Value::String(text.into())),
                ("role".into(), serde_json::Value::String(role.into())),
            ]),
        )?;
        let ModuleOutput::Embeddings { model_id, vectors } = result else {
            return Err(ModuleError::Invalid(
                "The search module returned an invalid embedding.".into(),
            ));
        };
        if model_id != config.model.id || !validate_embeddings(&vectors, config.model.dimensions) {
            return Err(ModuleError::Invalid(
                "The search module returned an invalid embedding.".into(),
            ));
        }
        Ok(vectors)
    }

    pub fn query(
        &self,
        query: &HistoryQuery,
        after: Option<&HistoryCursor>,
        limit: u32,
        budget: usize,
        device: Option<&str>,
    ) -> Result<HistoryPage, StoreError> {
        self.query_with(query, |matches| {
            self.store
                .query_history_with_semantic(query, after, limit, budget, device, matches)
        })
    }

    pub fn query_previews(
        &self,
        query: &HistoryQuery,
        after: Option<&HistoryCursor>,
        limit: u32,
        budget: usize,
        device: Option<&str>,
        preview_keys: (&copypaste_core::ItemKey, &copypaste_core::PreviewKey),
    ) -> Result<copypaste_core::HistoryPreviewPage, StoreError> {
        self.query_with(query, |matches| {
            self.store.query_history_previews_with_semantic(
                query,
                after,
                limit,
                budget,
                device,
                matches,
                preview_keys,
            )
        })
    }

    fn query_with<T>(
        &self,
        query: &HistoryQuery,
        run: impl Fn(Option<&SemanticMatches>) -> Result<T, StoreError>,
    ) -> Result<T, StoreError> {
        let config = self.manager.search_configuration().ok().flatten();
        let Some(config) = config.filter(|_| {
            query
                .search
                .as_deref()
                .is_some_and(|text| text.chars().any(char::is_alphanumeric))
        }) else {
            return run(None);
        };
        let text = query
            .search
            .as_deref()
            .unwrap_or_default()
            .chars()
            .take(1024)
            .collect::<String>();
        let (vector, retry) = {
            let cache = self
                .queries
                .lock()
                .unwrap_or_else(|error| error.into_inner());
            match cache
                .iter()
                .find(|entry| entry.scope == config.scope && entry.text == text)
            {
                Some(entry) => (
                    entry.vector.clone(),
                    entry.vector.is_none() && entry.completed.elapsed() >= Duration::from_secs(5),
                ),
                None => (None, true),
            }
        };
        if retry {
            let mut pending = self
                .pending
                .lock()
                .unwrap_or_else(|error| error.into_inner());
            if !pending
                .queued
                .iter()
                .any(|entry| entry.scope == config.scope && entry.text == text)
                && !pending
                    .active
                    .as_ref()
                    .is_some_and(|entry| entry.scope == config.scope && entry.text == text)
            {
                pending.queued.push_front(PendingQuery {
                    scope: config.scope.clone(),
                    text,
                });
                let capacity = QUERY_CAPACITY - usize::from(pending.active.is_some());
                pending.queued.truncate(capacity);
            }
            drop(pending);
            self.notify();
        }
        // Foreground reads never load a model or wait for inference. Cached
        // query vectors remain usable after the inference process has exited.
        let matches = vector
            .and_then(|vector| {
                self.store
                    .semantic_matches(&config.scope, &vector, config.model.minimum_similarity)
                    .ok()
            })
            .unwrap_or_else(|| SemanticMatches {
                scope: config.scope.clone(),
                scores: Vec::new().into(),
            });
        // Revalidate admission after inference. Disabled modules contribute no
        // late results, while ordinary lexical search remains available.
        self.manager
            .search_lease(&config, || Ok(run(Some(&matches))))
            .unwrap_or_else(|_| {
                self.store.clear_semantic_cache();
                run(None)
            })
    }

    /// Embeds and saves one fragment, and finds out whose fault a failure is.
    fn index_fragment(
        &self,
        config: &SearchConfiguration,
        work: &SemanticWork,
        backoff: &IndexBackoff,
    ) -> Indexed {
        // Shutdown cancels inference; that must not start another worker.
        let model_works = || {
            !self.stopped.load(Ordering::Acquire)
                && self.embeddings(config, "passage", MODEL_CHECK).is_ok()
        };
        // After an outage the model goes first, so that no clip is blamed.
        if backoff.outage.is_some() && !model_works() {
            return Indexed::OutOfService;
        }
        let Ok(vectors) = self.embeddings(config, "passage", &work.text) else {
            // A clip that failed before needs no second worker start to tell.
            let key = (work.item_id.clone(), work.content_hash.clone());
            return if backoff.has_failed(&key) || model_works() {
                Indexed::Failed
            } else {
                Indexed::OutOfService
            };
        };
        match self.manager.search_lease(config, || {
            self.store
                .save_semantic_work(&config.id, &config.scope, work, &vectors)
                .map_err(|_| ModuleError::State)
        }) {
            Ok(true) => Indexed::Saved,
            Ok(false) => Indexed::Outdated,
            Err(_) => Indexed::OutOfService,
        }
    }

    fn index_loop(&self) {
        let mut current = String::new();
        let mut settled_revision = None;
        let mut handled_background = 0;
        let mut indexing = false;
        let mut dirty = false;
        let mut backoff = IndexBackoff::default();
        // The revision of the last attempt: an outage yields only to newer input.
        let mut attempted = None;
        let mut last_maintenance = Instant::now() - MAINTENANCE;
        while !self.stopped.load(Ordering::Acquire) {
            let (iteration_background, iteration_urgent) = self
                .wake
                .0
                .lock()
                .map(|wake| (wake.background_generation, wake.urgent_generation))
                .unwrap_or((handled_background, 0));
            let config = self.manager.search_configuration().ok().flatten();
            let mut did_work = false;
            // How long to wait when it is not until the next retry.
            let mut wait = None;
            if let Some(config) = config {
                let scope_changed = current != config.scope;
                if scope_changed {
                    self.ready.store(false, Ordering::Release);
                    if !current.is_empty() {
                        self.manager.stop_inference();
                    }
                    current = config.scope.clone();
                    settled_revision = None;
                    backoff = IndexBackoff::default();
                    attempted = None;
                    indexing = true;
                    self.store.clear_semantic_cache();
                    self.queries
                        .lock()
                        .unwrap_or_else(|error| error.into_inner())
                        .clear();
                }
                let pending = {
                    let mut pending = self
                        .pending
                        .lock()
                        .unwrap_or_else(|error| error.into_inner());
                    pending.queued.retain(|entry| entry.scope == config.scope);
                    let next = pending.queued.pop_front();
                    pending.active = next.clone();
                    next
                };
                if let Some(query) = pending {
                    let vector = self
                        .embeddings(&config, "query", &query.text)
                        .ok()
                        .filter(|vectors| vectors.len() == 1)
                        .and_then(|mut vectors| vectors.pop());
                    let published = self
                        .manager
                        .search_lease(&config, || {
                            let mut cache = self
                                .queries
                                .lock()
                                .unwrap_or_else(|error| error.into_inner());
                            cache.retain(|entry| {
                                entry.scope != config.scope || entry.text != query.text
                            });
                            cache.push_back(CachedQuery {
                                scope: config.scope.clone(),
                                text: query.text,
                                vector,
                                completed: Instant::now(),
                            });
                            while cache.len() > QUERY_CAPACITY {
                                cache.pop_front();
                            }
                            Ok(())
                        })
                        .is_ok();
                    self.pending
                        .lock()
                        .unwrap_or_else(|error| error.into_inner())
                        .active = None;
                    if published {
                        (self.changed)();
                    }
                    did_work = true;
                    wait = Some(FRAGMENT_YIELD);
                } else {
                    let now = Instant::now();
                    let maintenance_due = last_maintenance.elapsed() >= MAINTENANCE;
                    let retry_due = backoff.next_due().is_some_and(|due| now >= due);
                    let suspended = backoff.suspended(now);
                    let should_check = (indexing && !suspended)
                        || scope_changed
                        || iteration_background != handled_background
                        || maintenance_due
                        || retry_due;
                    if should_check {
                        handled_background = iteration_background;
                        last_maintenance = now;
                        match self.store.resource_revisions() {
                            Ok(revision) => {
                                let revision = SemanticRevision::from(revision);
                                self.observe_revision(revision.clone());
                                let revision_changed = settled_revision.as_ref() != Some(&revision);
                                // A new clip is tried at once, even in an outage.
                                let wanted = scope_changed
                                    || retry_due
                                    || if suspended {
                                        attempted.as_ref() != Some(&revision)
                                    } else {
                                        indexing || revision_changed
                                    };
                                if wanted {
                                    attempted = Some(revision.clone());
                                    #[cfg(test)]
                                    self.work_queries.fetch_add(1, Ordering::SeqCst);
                                    let (due, waiting) = backoff.failed_clips(now);
                                    match self.store.next_semantic_work(
                                        &config.scope,
                                        &due,
                                        &waiting,
                                    ) {
                                        Ok(SemanticNext::Work(work)) => {
                                            let key =
                                                (work.item_id.clone(), work.content_hash.clone());
                                            indexing = true;
                                            match self.index_fragment(&config, &work, &backoff) {
                                                Indexed::Saved => {
                                                    backoff.clip_indexed(&key);
                                                    if let Ok(revision) =
                                                        self.store.resource_revisions()
                                                    {
                                                        self.observe_revision(revision.into());
                                                    }
                                                    did_work = true;
                                                    dirty = true;
                                                    if !self.ready.swap(true, Ordering::AcqRel) {
                                                        (self.changed)();
                                                        dirty = false;
                                                    }
                                                    wait = Some(FRAGMENT_YIELD);
                                                }
                                                Indexed::Outdated => wait = Some(FRAGMENT_YIELD),
                                                Indexed::Failed => {
                                                    backoff.clip_failed(key, Instant::now());
                                                    wait = Some(FRAGMENT_YIELD);
                                                }
                                                Indexed::OutOfService => {
                                                    backoff.out_of_service(Instant::now());
                                                }
                                            }
                                        }
                                        Ok(SemanticNext::Unreadable {
                                            item_id,
                                            content_hash,
                                        }) => {
                                            backoff.clip_failed((item_id, content_hash), now);
                                            indexing = true;
                                            wait = Some(FRAGMENT_YIELD);
                                        }
                                        Ok(SemanticNext::Deferred | SemanticNext::Done) => {
                                            // Pruning is meaningful only after a durable
                                            // input or scope change. At rest, it would
                                            // repeatedly wake SQLite and invalidate caches.
                                            if let Some(settled) = settled_after_no_work(
                                                revision,
                                                self.store.prune_semantic_index(
                                                    &config.id,
                                                    &config.scope,
                                                ),
                                            ) {
                                                // Settle only the revision examined before
                                                // this no-work pass. A concurrent write (or
                                                // the prune itself) must force another pass.
                                                // Clips that wait for a retry do not keep
                                                // the index unsettled: they are retried when
                                                // due, and everything else is searchable.
                                                settled_revision = Some(settled);
                                                indexing = false;
                                                backoff.settled(now);
                                                self.ready.store(true, Ordering::Release);
                                            } else {
                                                indexing = true;
                                                self.ready.store(false, Ordering::Release);
                                                backoff.out_of_service(now);
                                            }
                                        }
                                        Err(_) => {
                                            // A transient Store error is never evidence
                                            // that indexing is complete.
                                            indexing = true;
                                            self.ready.store(false, Ordering::Release);
                                            backoff.out_of_service(now);
                                        }
                                    }
                                }
                            }
                            Err(_) => {
                                indexing = true;
                                self.ready.store(false, Ordering::Release);
                                // This read is the maintenance look itself.
                                wait = Some(MAINTENANCE);
                            }
                        }
                    }
                }
                if !did_work && dirty {
                    (self.changed)();
                    dirty = false;
                }
            } else {
                if !current.is_empty() {
                    self.ready.store(false, Ordering::Release);
                    current.clear();
                    settled_revision = None;
                    backoff = IndexBackoff::default();
                    indexing = false;
                    self.manager.stop_inference();
                    self.store.clear_semantic_cache();
                    *self
                        .pending
                        .lock()
                        .unwrap_or_else(|error| error.into_inner()) = QueryQueue::default();
                    self.queries
                        .lock()
                        .unwrap_or_else(|error| error.into_inner())
                        .clear();
                }
                // A foreground request can arrive after configuration was read.
                // Its bounded queue must not retain obsolete text while search is
                // disabled, even before this worker has selected a scope.
                *self
                    .pending
                    .lock()
                    .unwrap_or_else(|error| error.into_inner()) = QueryQueue::default();
            }
            self.wait_for_wake(
                wait.unwrap_or_else(|| {
                    // Sleep to the next retry when it comes before maintenance.
                    backoff.next_due().map_or(MAINTENANCE, |due| {
                        due.saturating_duration_since(Instant::now())
                            .min(MAINTENANCE)
                    })
                }),
                did_work,
                iteration_background,
                iteration_urgent,
            );
        }
    }

    fn wait_for_wake(&self, delay: Duration, yielded_fragment: bool, background: u64, urgent: u64) {
        if let Ok(wake) = self.wake.0.lock() {
            // A completed fragment reserves this small interval for UI work.
            // Background history notifications are observed afterwards;
            // foreground queries and shutdown may interrupt immediately.
            let _ = self.wake.1.wait_timeout_while(wake, delay, |state| {
                !self.stopped.load(Ordering::Acquire)
                    && state.urgent_generation == urgent
                    && (yielded_fragment || state.background_generation == background)
            });
        }
    }
}

#[cfg(test)]
mod native_tests {
    use super::*;
    use copypaste_module_sdk::{ModuleManifest, ModuleTarget};
    use sha2::{Digest, Sha256};
    use std::{
        fs,
        io::{Cursor, Write},
        path::PathBuf,
    };

    #[test]
    #[ignore = "requires explicitly staged native library, ONNX runtime, and both model profiles"]
    fn signed_semantic_package_indexes_real_models_and_respects_lifecycle() {
        let models =
            PathBuf::from(std::env::var("COPYPASTE_SEMANTIC_MODELS").expect("staged models"));
        let library =
            PathBuf::from(std::env::var("COPYPASTE_SEMANTIC_LIBRARY").expect("native module"));
        let runtime =
            PathBuf::from(std::env::var("COPYPASTE_SEMANTIC_RUNTIME").expect("native runtime"));
        let root = PathBuf::from(env!("CARGO_MANIFEST_DIR"))
            .parent()
            .unwrap()
            .parent()
            .unwrap()
            .to_owned();
        let source = root.join("modules/semantic-search");
        let target = ModuleTarget::current().expect("native shipped platform");
        let extension = if cfg!(windows) {
            "dll"
        } else if cfg!(target_os = "macos") {
            "dylib"
        } else {
            "so"
        };
        let entry = format!("bin/module.{extension}");
        let runtime_name = if cfg!(windows) {
            "onnxruntime.dll"
        } else if cfg!(target_os = "macos") {
            "libonnxruntime.dylib"
        } else {
            "libonnxruntime.so"
        };
        let files = vec![
            (entry.clone(), library),
            (format!("bin/{runtime_name}"), runtime),
            (
                "assets/search-models.json".into(),
                source.join("assets/search-models.json"),
            ),
        ];
        let mut json: serde_json::Value =
            serde_json::from_slice(&fs::read(source.join("module.json")).unwrap()).unwrap();
        json["target"] = serde_json::to_value(target).unwrap();
        json["entrypoint"] = entry.into();
        json["files"] = serde_json::json!(files.iter().map(|(name, path)| {
            let bytes = fs::read(path).unwrap();
            serde_json::json!({"path":name,"size_bytes":bytes.len(),"sha256":hex::encode(Sha256::digest(&bytes))})
        }).collect::<Vec<_>>());
        let manifest: ModuleManifest = serde_json::from_value(json.clone()).unwrap();
        let provider = manifest.search_provider.as_ref().unwrap();
        let key = minisign::KeyPair::generate_unencrypted_keypair().unwrap();
        let bytes = serde_json::to_vec(&json).unwrap();
        let signature = minisign::sign(
            Some(&key.pk),
            &key.sk,
            Cursor::new(&bytes),
            Some("file:manifest.json"),
            None,
        )
        .unwrap()
        .to_string();
        let directory = tempfile::tempdir().unwrap();
        let package = directory.path().join("semantic.cpmodule");
        let mut archive = zip::ZipWriter::new(fs::File::create(&package).unwrap());
        let options = zip::write::SimpleFileOptions::default()
            .compression_method(zip::CompressionMethod::Stored);
        for (name, bytes) in [
            ("manifest.json", bytes.as_slice()),
            ("manifest.json.sig", signature.as_bytes()),
        ] {
            archive.start_file(name, options).unwrap();
            archive.write_all(bytes).unwrap();
        }
        for (name, path) in files {
            archive.start_file(name, options).unwrap();
            std::io::copy(&mut fs::File::open(path).unwrap(), &mut archive).unwrap();
        }
        archive.finish().unwrap();
        let data = directory.path().join("host");
        let manager = Arc::new(
            ModuleManager::open(
                &data,
                env!("CARGO_PKG_VERSION"),
                target,
                &key.pk.to_base64(),
            )
            .unwrap(),
        );
        manager.set_inference_launcher(Arc::new(crate::DesktopInferenceLauncher::new(
            PathBuf::from(
                std::env::var_os("COPYPASTE_INFERENCE_WORKER").expect("candidate inference worker"),
            ),
        )));
        assert!(!manager.install(&package).unwrap().enabled);
        for model in &provider.models {
            let destination =
                crate::resources::directory(&data.join("data").join(&manifest.id), model);
            fs::create_dir_all(&destination).unwrap();
            for file in &model.files {
                fs::copy(
                    models.join(&model.id).join(&file.path),
                    destination.join(&file.path),
                )
                .unwrap();
            }
        }
        let keys = copypaste_core::Keyring::from_secret(&[41; 32]);
        let store = Store::open(&directory.path().join("history.db"), &keys.db_key()).unwrap();
        let texts = [
            "Apartment lease rent for October",
            "Chocolate cake recipe with walnuts",
            "Оренда квартири за жовтень",
            "Рецепт шоколадного торта з горіхами",
        ];
        let mut ids = Vec::new();
        for (index, text) in texts.iter().enumerate() {
            let id = format!("fixture-{index}");
            let (nonce, ciphertext) =
                copypaste_core::encrypt(text.as_bytes(), &keys.item_key(), &id).unwrap();
            ids.push(
                store
                    .insert(copypaste_core::NewItem {
                        id,
                        content_ciphertext: ciphertext,
                        nonce,
                        content_type: "text".into(),
                        content_hash: copypaste_core::compute_content_hash(text.as_bytes()),
                        search_text: Some((*text).into()),
                        created_at: index as i64,
                        app_bundle_id: None,
                        app_name: None,
                        payload_metadata: None,
                    })
                    .unwrap()
                    .id,
            );
        }
        manager
            .set_preferences(
                &manifest.id,
                BTreeMap::from([("languages".into(), serde_json::json!(["en"]))]),
            )
            .unwrap();
        manager.set_enabled(&manifest.id, true, &[]).unwrap();
        let service = SemanticSearch::start(
            Arc::clone(&manager),
            &SearchBinding {
                store: store.clone(),
                changed: Arc::new(|| {}),
            },
        );
        for (languages, query, relevant, excluded) in [
            (
                vec!["en"],
                "paying for housing",
                vec![ids[0].clone()],
                vec![ids[1].clone()],
            ),
            (
                vec!["uk", "en"],
                "оплата житла",
                vec![ids[0].clone(), ids[2].clone()],
                vec![ids[1].clone(), ids[3].clone()],
            ),
        ] {
            manager
                .set_preferences(
                    &manifest.id,
                    BTreeMap::from([("languages".into(), serde_json::json!(languages))]),
                )
                .unwrap();
            let scope = manager.search_configuration().unwrap().unwrap().scope;
            service.notify();
            let started = Instant::now();
            while store.semantic_work(&scope).unwrap().is_some()
                || !service.ready.load(Ordering::Acquire)
            {
                assert!(
                    started.elapsed() < Duration::from_secs(20),
                    "native indexing must complete"
                );
                std::thread::sleep(Duration::from_millis(20));
            }
            let query = HistoryQuery {
                search: Some(query.into()),
                sort: copypaste_core::HistorySort::Relevance,
                ..Default::default()
            };
            assert!(store
                .search(query.search.as_deref().unwrap(), 10)
                .unwrap()
                .is_empty());
            let _ = service.query(&query, None, 10, usize::MAX, None).unwrap();
            let started = Instant::now();
            while !service.queries.lock().unwrap().iter().any(|entry| {
                entry.scope == scope
                    && Some(entry.text.as_str()) == query.search.as_deref()
                    && entry.vector.is_some()
            }) {
                assert!(
                    started.elapsed() < Duration::from_secs(20),
                    "native query embedding must complete"
                );
                std::thread::sleep(Duration::from_millis(20));
            }
            let page = service.query(&query, None, 10, usize::MAX, None).unwrap();
            let found: Vec<_> = page.items.iter().map(|item| item.id.clone()).collect();
            for id in relevant {
                assert!(
                    found.contains(&id),
                    "semantic result missing: {id}, got {found:?}"
                );
            }
            for id in excluded {
                assert!(!found.contains(&id), "unrelated result: {id}");
            }
        }
        manager.set_enabled(&manifest.id, false, &[]).unwrap();
        let query = HistoryQuery {
            search: Some("оплата житла".into()),
            sort: copypaste_core::HistorySort::Relevance,
            ..Default::default()
        };
        assert!(service
            .query(&query, None, 10, usize::MAX, None)
            .unwrap()
            .items
            .is_empty());
        manager.remove(&manifest.id).unwrap();
        store.clear_semantic_index(&manifest.id).unwrap();
        assert!(
            manager.list().unwrap().is_empty(),
            "worker-owned code must not require an application restart"
        );
        service.shutdown();
    }
}

#[cfg(test)]
#[path = "semantic_search_tests.rs"]
mod tests;
