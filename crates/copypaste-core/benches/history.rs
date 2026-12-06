//! Reading the history: what the app's list poll costs the daemon.
//!
//! The app fetches `PAGE_SIZE = 200` and re-fetches on a timer, and the daemon
//! answers by decrypting every row in the page — so the page fetch and the
//! decrypt are measured separately, and the keyset seek is measured against
//! the `LIMIT/OFFSET` it replaced at the same depth.

use std::hint::black_box;

use criterion::{criterion_group, criterion_main, BenchmarkId, Criterion, Throughput};

use copypaste_core::{ItemCursor, Store};

mod support;
use support::{decrypt_page, fill, keyring};

/// Fixed benchmark page size. The new UI must choose and validate its own
/// pagination contract.
const PAGE: u32 = 200;
/// Row size for the fixtures: a URL, a paragraph, a stack frame.
const ROW_BYTES: usize = 512;
/// The item cap earlier builds applied, and the depth most lists stay within;
/// with no item limit, only the storage quota bounds a list.
const HISTORIES: [usize; 2] = [1_000, 10_000];

/// The cursor `pages` pages into the list, and the rows of that page.
fn seek(store: &Store, pages: usize) -> Option<ItemCursor> {
    let mut cursor = None;
    for _ in 0..pages {
        let page = store.list_from(cursor.as_ref(), PAGE).expect("page");
        cursor = page.next;
        cursor.as_ref()?;
    }
    cursor
}

fn pages(c: &mut Criterion) {
    let keyring = keyring();
    let mut group = c.benchmark_group("history/page");
    group.throughput(Throughput::Elements(u64::from(PAGE)));

    for history in HISTORIES {
        let dir = tempfile::tempdir().expect("tempdir");
        let store = support::store_in(dir.path());
        fill(&store, &keyring, history, ROW_BYTES);
        let deep = seek(&store, history / PAGE as usize - 1);

        group.bench_with_input(
            BenchmarkId::new("keyset_first", history),
            &history,
            |b, _| {
                b.iter(|| store.list_from(None, black_box(PAGE)).expect("page"));
            },
        );
        group.bench_with_input(
            BenchmarkId::new("keyset_last", history),
            &history,
            |b, _| {
                b.iter(|| {
                    store
                        .list_from(deep.as_ref(), black_box(PAGE))
                        .expect("page")
                });
            },
        );
        // The construction keyset pagination replaced (`CopyPaste-8ebg.57`).
        // Kept as a bench, not as a caller: it is what "why keyset" costs.
        let last_offset = (history as u32).saturating_sub(PAGE);
        group.bench_with_input(
            BenchmarkId::new("offset_last", history),
            &history,
            |b, _| {
                b.iter(|| store.list(black_box(PAGE), last_offset).expect("list"));
            },
        );
    }
    group.finish();
}

/// The AEAD open the daemon does per row before a page goes on the wire.
fn decrypt(c: &mut Criterion) {
    let keyring = keyring();
    let dir = tempfile::tempdir().expect("tempdir");
    let store = support::store_in(dir.path());
    fill(&store, &keyring, 1_000, ROW_BYTES);
    let page = store.list_from(None, PAGE).expect("page").items;

    let mut group = c.benchmark_group("history/decrypt_page");
    group.throughput(Throughput::Bytes((PAGE as usize * ROW_BYTES) as u64));
    group.bench_function("200x512B", |b| {
        b.iter(|| decrypt_page(&keyring, black_box(&page)));
    });
    group.finish();
}

fn search(c: &mut Criterion) {
    let keyring = keyring();
    let mut group = c.benchmark_group("history/search");
    for history in HISTORIES {
        let dir = tempfile::tempdir().expect("tempdir");
        let store = support::store_in(dir.path());
        fill(&store, &keyring, history, ROW_BYTES);

        // A token every row carries, so the index does the most work it can.
        group.bench_with_input(BenchmarkId::new("common", history), &history, |b, _| {
            b.iter(|| store.search(black_box("quick"), 500).expect("search"));
        });
        // A token exactly one row carries.
        group.bench_with_input(BenchmarkId::new("unique", history), &history, |b, _| {
            b.iter(|| store.search(black_box("clipping"), 500).expect("search"));
        });
        for (name, query) in [
            ("typo", "quik"),
            ("infix", "ipping"),
            ("multi_word", "quik brwon fox"),
            ("no_match", "unfindableword"),
        ] {
            group.bench_with_input(BenchmarkId::new(name, history), &history, |b, _| {
                b.iter(|| store.search(black_box(query), 50).expect("search"));
            });
        }
        let query = copypaste_core::HistoryQuery {
            search: Some("quik brwon fox".into()),
            sort: copypaste_core::HistorySort::Relevance,
            ..Default::default()
        };
        group.bench_with_input(
            BenchmarkId::new("ranked_page", history),
            &history,
            |b, _| {
                b.iter(|| {
                    store
                        .query_history_bounded(black_box(&query), None, 50, 64 * 1024)
                        .expect("search page")
                });
            },
        );
    }
    group.finish();
}

fn count(c: &mut Criterion) {
    let keyring = keyring();
    let mut group = c.benchmark_group("history/count");
    for history in HISTORIES {
        let dir = tempfile::tempdir().expect("tempdir");
        let store = support::store_in(dir.path());
        fill(&store, &keyring, history, ROW_BYTES);
        // Every `status` call, and the app polls that every 2 s.
        group.bench_with_input(BenchmarkId::new("count", history), &history, |b, _| {
            b.iter(|| store.count().expect("count"));
        });
    }
    group.finish();
}

/// Stress spelling expansion with a much less repetitive vocabulary than the
/// normal paragraph fixture: eight distinct alphabetic words per retained clip.
fn vocabulary_search(c: &mut Criterion) {
    let keyring = keyring();
    let dir = tempfile::tempdir().expect("tempdir");
    let store = support::store_in(dir.path());
    for index in 0..10_000 {
        let mut text = support::clipping(ROW_BYTES, index);
        for word in 0..8 {
            text.push_str(" topic");
            let mut code = index * 8 + word;
            for _ in 0..4 {
                text.push(char::from(b'a' + (code % 26) as u8));
                code /= 26;
            }
        }
        store
            .insert(support::row(&keyring, &text, support::T0 + index as i64))
            .expect("insert");
    }
    let mut group = c.benchmark_group("history/search_vocabulary");
    for (name, query) in [
        ("rare_word", "topicaaab"),
        ("multi_word", "quik brwon fox"),
        ("no_match", "unfindableword"),
    ] {
        group.bench_function(name, |b| {
            b.iter(|| store.search(black_box(query), 50).expect("search"));
        });
    }
    group.finish();
}

criterion_group!(benches, pages, decrypt, search, count, vocabulary_search);
criterion_main!(benches);
