//! The authenticated message order for one complete peer sync session.
//!
//! One round trip of summaries, one request in each direction, items streamed
//! back in bounded batches.
//!
//! ```text
//! initiator                      responder
//!   Hello              ->
//!                      <-        Hello
//!   Summary            ->
//!                      <-        Summary
//!   Request            ->
//!                      <-        Items* Done
//!                      <-        Request
//!   Items* Done        ->
//! ```
//!
use super::application::receive_items;
use super::plan::plan_workspace;
use super::summary::{exchange_workspace, summary_key, workspace_cursor};
use super::transfer::{receive_request, serve_items};
use super::{
    SyncChannel, SyncCursor, SyncError, SyncOutcome, SyncSource, SyncStats, EXCHANGE_REVISION,
};
use crate::now_ms;
use crate::protocol::{ItemSummary, SyncMessage, VersionRange};
/// Runs the initiating half of a session to completion.
pub async fn run_initiator<C: SyncChannel, S: SyncSource>(
    chan: &mut C,
    source: &S,
    listen_addr: Option<&str>,
    cursor: SyncCursor,
) -> Result<SyncOutcome, SyncError> {
    let peer = {
        chan.send(local_hello(source, listen_addr, cursor.since_ms))
            .await?;
        recv_hello(chan, source).await?
    };

    let workspace = exchange_workspace(
        chan,
        source,
        &peer.0,
        cursor.advertise_to(peer.4, peer.7),
        crate::DeviceProfile::accepted_organization_kinds(peer.2.as_ref()),
        source.summary_workspace()?,
        true,
    )
    .await?;

    let (workspace, wanted, mut stats) = prepare_plan(workspace, SyncStats::default()).await?;
    request(chan, source, &wanted).await?;
    let applied = receive_items(chan, source, &peer.0, &wanted, &mut stats).await?;

    let (requested, _) = receive_request(chan).await?;
    let (workspace, advertised, requested) = prepare_requested(workspace, requested).await?;
    serve_items(
        chan,
        source,
        &peer.0,
        &advertised,
        requested,
        peer.5,
        &mut stats,
    )
    .await?;
    let cursor = finish_cursor(workspace, cursor.since_ms, wanted, applied).await?;

    Ok(SyncOutcome {
        stats,
        peer_device_id: peer.0,
        peer_device_name: peer.1,
        peer_profile: peer.2,
        peer_listen_addr: peer.3,
        peer_relay: peer.6,
        cursor,
    })
}

/// Runs the responding half of a session to completion.
///
/// The mirror image of [`run_initiator`]: every send here pairs with a receive
/// there, in the same order, so neither side can wait on a message the other has
/// not sent yet.
pub async fn run_responder<C: SyncChannel, S: SyncSource>(
    chan: &mut C,
    source: &S,
    listen_addr: Option<&str>,
    cursor: SyncCursor,
) -> Result<SyncOutcome, SyncError> {
    let first = chan.recv().await?;
    run_responder_from_first(chan, source, listen_addr, cursor, first).await
}

/// Continues a responder session after its authenticated first message was
/// read by the connection dispatcher. The listener needs that first message to
/// distinguish sync from a content-free liveness probe without creating a
/// second, weaker channel parser.
pub async fn run_responder_from_first<C: SyncChannel, S: SyncSource>(
    chan: &mut C,
    source: &S,
    listen_addr: Option<&str>,
    cursor: SyncCursor,
    first: SyncMessage,
) -> Result<SyncOutcome, SyncError> {
    let peer = {
        let peer = parse_hello(first, source)?;
        chan.send(local_hello(source, listen_addr, cursor.since_ms))
            .await?;
        peer
    };

    let workspace = exchange_workspace(
        chan,
        source,
        &peer.0,
        cursor.advertise_to(peer.4, peer.7),
        crate::DeviceProfile::accepted_organization_kinds(peer.2.as_ref()),
        source.summary_workspace()?,
        false,
    )
    .await?;

    let mut stats = SyncStats::default();

    let (requested, _) = receive_request(chan).await?;
    let (workspace, advertised, requested) = prepare_requested(workspace, requested).await?;
    serve_items(
        chan,
        source,
        &peer.0,
        &advertised,
        requested,
        peer.5,
        &mut stats,
    )
    .await?;

    let (workspace, wanted, mut stats) = prepare_plan(workspace, stats).await?;
    request(chan, source, &wanted).await?;
    let applied = receive_items(chan, source, &peer.0, &wanted, &mut stats).await?;
    let cursor = finish_cursor(workspace, cursor.since_ms, wanted, applied).await?;

    Ok(SyncOutcome {
        stats,
        peer_device_id: peer.0,
        peer_device_name: peer.1,
        peer_profile: peer.2,
        peer_listen_addr: peer.3,
        peer_relay: peer.6,
        cursor,
    })
}

type Wanted = std::collections::HashMap<String, ItemSummary>;
type Workspace = Box<dyn super::SummaryWorkspace>;

async fn prepare_plan(
    workspace: Workspace,
    mut stats: SyncStats,
) -> Result<(Workspace, Wanted, SyncStats), SyncError> {
    let blocking = workspace.may_block(&[]);
    let (workspace, (result, stats)) =
        super::workspace_call(workspace, blocking, move |workspace| {
            let result = plan_workspace(workspace, now_ms(), &mut stats);
            (result, stats)
        })
        .await?;
    Ok((workspace, result?, stats))
}

/// Newest first, so a limit that fills up on the way keeps the newest.
async fn request<C: SyncChannel, S: SyncSource>(
    chan: &mut C,
    source: &S,
    wanted: &Wanted,
) -> Result<(), SyncError> {
    // A tombstone is stored without the pin state it is listed with.
    let listed_from = |item: &ItemSummary| match item.deleted {
        true => item.created_at,
        false => summary_key(item),
    };
    if let Some(from_ms) = wanted.values().map(listed_from).min() {
        source.expecting(from_ms);
    }
    let mut items: Vec<_> = wanted.values().collect();
    items.sort_unstable_by_key(|item| std::cmp::Reverse(item.created_at));
    chan.send(SyncMessage::Request {
        item_ids: items.into_iter().map(|item| item.item_id.clone()).collect(),
        max_protocol_version: None,
    })
    .await
}

async fn prepare_requested(
    workspace: Workspace,
    requested: Vec<String>,
) -> Result<(Workspace, Wanted, Vec<String>), SyncError> {
    let blocking = workspace.may_block(&[]);
    let (workspace, (result, requested)) =
        super::workspace_call(workspace, blocking, move |workspace| {
            let result = requested_advertised(workspace, &requested);
            (result, requested)
        })
        .await?;
    Ok((workspace, result?, requested))
}

async fn finish_cursor(
    workspace: Workspace,
    previous: i64,
    wanted: Wanted,
    attempted: std::collections::HashSet<String>,
) -> Result<SyncCursor, SyncError> {
    let blocking = workspace.may_block(&[]);
    let (_, result) = super::workspace_call(workspace, blocking, move |workspace| {
        workspace_cursor(previous, workspace, &wanted, &attempted)
    })
    .await?;
    result
}

fn requested_advertised(
    workspace: &mut dyn super::SummaryWorkspace,
    requested: &[String],
) -> Result<Wanted, SyncError> {
    let mut advertised = std::collections::HashMap::new();
    for id in requested {
        if let Some(item) = workspace.advertised(id)? {
            advertised.insert(id.clone(), item);
        }
    }
    Ok(advertised)
}

fn local_hello<S: SyncSource>(source: &S, listen_addr: Option<&str>, since_ms: i64) -> SyncMessage {
    SyncMessage::Hello {
        protocol_version: VersionRange::SUPPORTED.min,
        max_protocol_version: VersionRange::SUPPORTED.wire_max(),
        device_id: source.device_id(),
        device_name: source.device_name(),
        profile: Some(source.device_profile()),
        listen_addr: listen_addr.map(str::to_owned),
        since_ms,
        relay: source.relay_offer(),
        exchange_revision: EXCHANGE_REVISION,
    }
}

/// The sixth field is the negotiated protocol version: the newest one both
/// halves speak, and what anything after the hello exchange may branch on.
/// The last two are the relay the peer offers and its exchange revision.
type PeerHello = (
    String,
    String,
    Option<crate::DeviceProfile>,
    Option<std::net::SocketAddr>,
    i64,
    u32,
    Option<crate::relay::RelayConfig>,
    u32,
);

/// Reads the peer's hello and fails closed on anything unexpected. The version
/// check lives in [`SyncMessage::validate`] so it covers every ingress path;
/// repeating it here also covers a channel that skipped decode-time
/// validation.
async fn recv_hello<C: SyncChannel, S: SyncSource>(
    chan: &mut C,
    source: &S,
) -> Result<PeerHello, SyncError> {
    let msg = chan.recv().await?;
    parse_hello(msg, source)
}

fn parse_hello<S: SyncSource>(msg: SyncMessage, source: &S) -> Result<PeerHello, SyncError> {
    msg.validate()?;
    match msg {
        SyncMessage::Hello {
            protocol_version,
            max_protocol_version,
            device_id,
            device_name,
            profile,
            listen_addr,
            since_ms,
            relay,
            exchange_revision,
        } => {
            let version = VersionRange::SUPPORTED.negotiate(VersionRange::from_wire(
                protocol_version,
                max_protocol_version,
            ))?;
            if device_id == source.device_id() {
                return Err(SyncError::SelfSync);
            }
            Ok((
                device_id,
                device_name,
                profile,
                // Validated, not merely parsed: this becomes the address every
                // later round dials, and it replaces one that worked.
                listen_addr
                    .and_then(|addr| addr.parse().ok())
                    .filter(crate::netif::is_dialable),
                since_ms,
                version,
                // An address this device would refuse to use is not offered.
                relay.and_then(|relay| crate::relay::RelayConfig::parse(&relay).ok()),
                exchange_revision,
            ))
        }
        other => Err(SyncError::Unexpected {
            expected: "hello",
            got: other.kind(),
        }),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::protocol::{
        content_hash, plaintext_content_hash, ProtocolError, SyncItem, MAX_CONTENT_BYTES,
        MAX_ITEMS_PER_MESSAGE, MAX_ITEM_BYTES_PER_MESSAGE, MAX_REQUEST_IDS_PER_MESSAGE,
        MAX_SUMMARIES_PER_MESSAGE, MAX_SUMMARY_PAGES_PER_SESSION, PROTOCOL_VERSION,
    };
    use crate::sync::testutil::{
        item, session, session_with, tombstone, try_session, try_session_with_listen_addresses,
        ScriptChannel, TestSource,
    };
    use std::sync::atomic::{AtomicUsize, Ordering};

    const CONVERGED: SyncCursor = SyncCursor {
        since_ms: 5_000,
        relay_floor_ms: None,
        renew: false,
    };

    #[tokio::test]
    async fn a_delete_survives_a_cursor_advance() {
        let history = vec![
            item("doomed", 800, "secret note", "dev-a"),
            item("recent", 5_000, "newer", "dev-b"),
        ];
        let a = TestSource::new("dev-a", history.clone());
        let b = TestSource::new("dev-b", history);

        a.apply(tombstone(
            "doomed",
            6_000,
            &content_hash("secret note"),
            "dev-a",
        ))
        .unwrap();

        let (oa, _) = session_with(&a, &b, CONVERGED, CONVERGED).await;

        assert!(
            b.get("doomed").expect("still known").deleted,
            "a delete stamped above the cursor must still cross it"
        );
        assert!(oa.cursor.since_ms >= CONVERGED.since_ms);
    }

    #[tokio::test]
    async fn a_relayed_delete_is_advertised_again_below_the_cursor() {
        let history = vec![
            item("doomed", 800, "secret note", "dev-a"),
            item("recent", 5_000, "newer", "dev-b"),
        ];
        let b = TestSource::new("dev-b", history.clone());
        let c = TestSource::new("dev-c", history);

        b.apply(tombstone(
            "doomed",
            900,
            &content_hash("secret note"),
            "dev-a",
        ))
        .unwrap();

        session_with(&b, &c, CONVERGED, CONVERGED).await;
        assert!(
            !c.get("doomed").expect("still known").deleted,
            "a cursor at 5000 cannot see a tombstone stamped 900 on its own"
        );

        let relaying = SyncCursor {
            since_ms: 5_000,
            relay_floor_ms: Some(900),
            renew: false,
        };
        session_with(&b, &c, relaying, CONVERGED).await;
        assert!(
            c.get("doomed").expect("still known").deleted,
            "the relay floor is what stops a delete falling below the cursor (T-3)"
        );
    }

    #[tokio::test]
    async fn pinning_an_old_item_still_crosses_the_cursor() {
        let old = item("ancient", 800, "kept", "dev-a");
        let a = TestSource::new("dev-a", vec![old.clone()]);
        let b = TestSource::new("dev-b", vec![old.clone()]);

        a.apply(SyncItem {
            representations: Vec::new(),
            pinned: true,
            pin_order: Some(1.0),
            pin_updated_at: 6_000,
            ..old
        })
        .unwrap();

        session_with(&a, &b, CONVERGED, CONVERGED).await;

        let pinned = b.get("ancient").expect("still known");
        assert!(
            pinned.pinned,
            "pin state moves on pin_updated_at, not created_at; a created_at cursor loses it"
        );
        assert_eq!(pinned.pin_updated_at, 6_000);
        assert_eq!(
            pinned.created_at, 800,
            "the content version must not be restamped"
        );
    }

    #[tokio::test]
    async fn a_converged_round_advertises_nothing() {
        let history: Vec<_> = (0..200)
            .map(|n| item(&format!("i{n:04}"), 1_000 + n as i64, "same", "dev-a"))
            .collect();
        let a = TestSource::new("dev-a", history.clone());
        let b = TestSource::new("dev-b", history);

        let (oa, ob) = session(&a, &b).await;

        assert_eq!(oa.cursor.since_ms, 1_200);
        assert!(a.summaries(oa.cursor.since_ms).unwrap().is_empty());
        assert!(b.summaries(ob.cursor.since_ms).unwrap().is_empty());
    }

    #[tokio::test]
    async fn a_blocked_kind_neither_leaves_nor_enters_and_does_not_stall_the_cursor() {
        let image = |id: &str, at: i64, origin: &str| SyncItem {
            representations: Vec::new(),
            content_type: "image/png".into(),
            ..item(id, at, id, origin)
        };
        let a = TestSource::new(
            "dev-a",
            vec![
                image("a-image", 100, "dev-a"),
                item("a-text", 200, "a", "dev-a"),
            ],
        );
        let b = TestSource::new("dev-b", vec![image("b-image", 300, "dev-b")]);
        a.block("dev-b", "image/png");

        let (oa, _) = session(&a, &b).await;

        let ids = |source: &TestSource| {
            source
                .snapshot()
                .into_iter()
                .map(|item| item.item_id)
                .collect::<Vec<_>>()
        };
        assert_eq!(ids(&a), ["a-image", "a-text"]);
        assert_eq!(ids(&b), ["a-text", "b-image"]);
        assert_eq!(oa.cursor.since_ms, 301);
    }

    /// A version the receiver refuses, here for its kind, is sent once and not
    /// in every session until something newer is copied.
    #[tokio::test]
    async fn a_refused_version_is_not_asked_for_again() {
        let a = TestSource::new("dev-a", vec![item("words", 100, "a", "dev-a")]);
        let b = TestSource::new("dev-b", Vec::new());
        b.block("dev-a", "text");

        let (oa, ob) = session(&a, &b).await;
        assert_eq!((oa.stats.sent, ob.stats.received), (1, 0));

        let (oa, _) = session_with(&a, &b, oa.cursor, ob.cursor).await;
        assert_eq!(oa.stats.sent, 0);
    }

    /// A delete that lost took the forms of `b` with it, and `a` offers only
    /// what is newer than the cursor `b` has for it.
    #[tokio::test]
    async fn a_peer_with_older_forms_is_owed_ours() {
        let with_forms = |at: i64, forms_at: i64| SyncItem {
            forms_at: Some(forms_at),
            ..item("clip", at, "same", "dev-a")
        };
        let a = TestSource::new("dev-a", vec![with_forms(100, 100)]);
        let b = TestSource::new("dev-b", vec![with_forms(200, 50)]);
        let read = SyncCursor {
            since_ms: 150,
            ..Default::default()
        };

        let (oa, ob) = session_with(&a, &b, SyncCursor::default(), read).await;

        assert_eq!(oa.cursor.relay_floor_ms, Some(100));
        assert_eq!(ob.cursor.relay_floor_ms, None);
    }

    #[tokio::test]
    async fn two_divergent_devices_converge() {
        let a = TestSource::new(
            "dev-a",
            vec![
                item("shared", 100, "same", "dev-a"),
                item("only-a", 200, "from a", "dev-a"),
            ],
        );
        let b = TestSource::new(
            "dev-b",
            vec![
                item("shared", 100, "same", "dev-a"),
                item("only-b", 300, "from b", "dev-b"),
            ],
        );

        let (oa, ob) = session(&a, &b).await;

        assert_eq!(a.snapshot(), b.snapshot(), "devices did not converge");
        assert_eq!(a.snapshot().len(), 3);
        assert_eq!(oa.peer_device_id, "dev-b");
        assert_eq!(ob.peer_device_id, "dev-a");
        assert_eq!(oa.peer_device_name, "dev-b name");
        assert_eq!(
            oa.peer_profile
                .as_ref()
                .and_then(|profile| profile.protocol_version),
            Some(PROTOCOL_VERSION)
        );
        assert_eq!(oa.stats.received, 1);
        assert_eq!(oa.stats.sent, 1);
        assert_eq!(ob.stats.received, 1);
        assert_eq!(ob.stats.sent, 1);
    }

    #[tokio::test]
    async fn a_local_floor_recovers_a_later_peer_item_from_a_slower_clock() {
        let initiator = TestSource::new(
            "joiner",
            vec![item("joiner-pre", 400, "joiner before pairing", "joiner")],
        );
        let responder = TestSource::new(
            "creator",
            vec![item(
                "creator-pre",
                100,
                "creator before pairing",
                "creator",
            )],
        );
        let (first_i, first_r) = session(&initiator, &responder).await;
        assert_eq!(first_i.cursor.since_ms, 101);
        assert_eq!(first_r.cursor.since_ms, 401);

        let (second_i, second_r) =
            session_with(&initiator, &responder, first_i.cursor, first_r.cursor).await;
        responder
            .apply(item(
                "creator-live",
                300,
                "creator after pairing",
                "creator",
            ))
            .unwrap();

        let responder_cursor = SyncCursor {
            relay_floor_ms: Some(300),
            renew: false,
            ..second_r.cursor
        };

        let (third_i, _) =
            session_with(&initiator, &responder, second_i.cursor, responder_cursor).await;

        assert!(initiator.get("creator-live").is_some());
        assert_eq!(third_i.stats.received, 1);
    }

    /// More newer-class records than one session may request must not keep an
    /// older peer from its clips: it is never offered them at all.
    #[tokio::test]
    async fn a_legacy_peer_gets_its_clips_in_one_session_and_no_newer_records() {
        use crate::sync::testutil::library_item;

        let mut history: Vec<_> = (0..1_200)
            .map(|n| library_item(&format!("library-{n:04}"), 1_000 + n, "dev-a"))
            .collect();
        history
            .extend((0..50).map(|n| item(&format!("clip-{n:02}"), 1_100 + n * 10, "c", "dev-a")));
        let a = TestSource::new("dev-a", history);
        let legacy = TestSource::legacy("dev-b", vec![]);

        let (_, first) = session(&a, &legacy).await;
        assert_eq!(first.stats.received, 50);
        assert_eq!(legacy.snapshot().len(), 50);
        assert!(legacy.get("library-0000").is_none());
        let (_, second) = session_with(&a, &legacy, CONVERGED, first.cursor).await;
        assert_eq!(second.stats.received, 0);

        let current = TestSource::new("dev-c", vec![]);
        let (_, modern) = session(&a, &current).await;
        assert_eq!(modern.stats.received, MAX_REQUEST_IDS_PER_MESSAGE);
        assert!(current
            .snapshot()
            .iter()
            .any(|item| item.item_id.starts_with("library-")));
    }

    #[tokio::test]
    async fn a_history_larger_than_one_summary_page_eventually_converges() {
        let history: Vec<_> = (0..=MAX_SUMMARIES_PER_MESSAGE)
            .map(|n| item(&format!("history-{n:05}"), n as i64, "archived", "dev-a"))
            .collect();
        let a = TestSource::new("dev-a", history);
        let b = TestSource::new("dev-b", vec![]);

        // Requests are deliberately bounded at 1,000 items, so drain enough
        // complete sessions to cover every wanted page. The oldest item is the
        // regression: it used to be absent from every summary forever.
        for _ in 0..=MAX_SUMMARIES_PER_MESSAGE.div_ceil(MAX_REQUEST_IDS_PER_MESSAGE) {
            session(&a, &b).await;
        }

        assert_eq!(a.snapshot(), b.snapshot());
        assert!(
            b.get("history-00000").is_some(),
            "old history was never advertised"
        );
        assert_eq!(b.snapshot().len(), MAX_SUMMARIES_PER_MESSAGE + 1);
    }

    #[tokio::test]
    async fn persisted_cursors_do_not_replay_the_same_request_subset() {
        let history: Vec<_> = (0..5_000)
            .map(|n| {
                item(
                    &format!("history-{n:05}"),
                    n as i64 + 1,
                    "archived",
                    "dev-a",
                )
            })
            .collect();
        let a = TestSource::new("dev-a", history);
        let b = TestSource::new("dev-b", vec![]);
        let mut left = SyncCursor::default();
        let mut right = SyncCursor::default();

        // The request cap is 1,000. Each following session must compare the
        // remote page with B's current metadata, not only A's newly advertised
        // cursor page, so it selects another 1,000 IDs.
        for _ in 0..6 {
            let (out_left, out_right) = session_with(&a, &b, left, right).await;
            left = out_left.cursor;
            right = out_right.cursor;
            if b.snapshot().len() == 5_000 {
                break;
            }
        }

        assert_eq!(b.snapshot().len(), 5_000);
        assert_eq!(a.snapshot(), b.snapshot());
    }

    #[test]
    fn comparison_rows_do_not_authorize_item_requests() {
        use crate::sync::{MemorySummaryWorkspace, SummaryWorkspace};

        let mut workspace = MemorySummaryWorkspace::default();
        workspace
            .add_comparison(&[crate::sync::testutil::summary("private", 1, "h", false)])
            .unwrap();
        let requested = requested_advertised(&mut workspace, &["private".to_owned()]).unwrap();
        assert!(requested.is_empty());
    }

    #[tokio::test]
    async fn an_origin_only_conflict_converges_during_planning() {
        let a = TestSource::new("dev-a", vec![item("x", 100, "same", "dev-a")]);
        let b = TestSource::new("dev-b", vec![item("x", 100, "same", "dev-z")]);

        session(&a, &b).await;

        assert_eq!(a.snapshot(), b.snapshot());
        assert_eq!(a.get("x").unwrap().origin_device_id, "dev-z");
    }

    #[tokio::test]
    async fn pin_order_conflicts_converge_as_authenticated_version_state() {
        let mut a_item = item("x", 100, "same", "dev-a");
        a_item.pinned = true;
        a_item.pin_order = Some(2.0);
        let mut b_item = item("x", 100, "same", "dev-z");
        b_item.pinned = true;
        b_item.pin_order = Some(1.0);
        let a = TestSource::new("dev-a", vec![a_item]);
        let b = TestSource::new("dev-b", vec![b_item]);

        session(&a, &b).await;

        assert_eq!(a.snapshot(), b.snapshot());
        let winner = a.get("x").unwrap();
        assert!(winner.pinned);
        assert_eq!(winner.pin_order, Some(1.0));
        assert_eq!(winner.origin_device_id, "dev-z");
    }

    #[tokio::test]
    async fn a_newer_p2p_unpin_clears_the_remote_order() {
        let mut pinned = item("x", 100, "same", "dev-a");
        pinned.pinned = true;
        pinned.pin_order = Some(4.0);
        let unpinned = item("x", 200, "same", "dev-b");
        let a = TestSource::new("dev-a", vec![pinned]);
        let b = TestSource::new("dev-b", vec![unpinned]);

        session(&a, &b).await;

        assert_eq!(a.snapshot(), b.snapshot());
        let winner = a.get("x").unwrap();
        assert!(!winner.pinned);
        assert_eq!(winner.pin_order, None);
    }

    #[tokio::test]
    async fn convergence_does_not_depend_on_who_initiates() {
        let mk = || {
            (
                TestSource::new("dev-a", vec![item("x", 100, "a-version", "dev-a")]),
                TestSource::new("dev-b", vec![item("x", 200, "b-version", "dev-b")]),
            )
        };

        let (a1, b1) = mk();
        session(&a1, &b1).await;

        let (a2, b2) = mk();
        let (rb, ra) = try_session(&b2, &a2).await;
        ra.unwrap();
        rb.unwrap();

        assert_eq!(a1.snapshot(), b1.snapshot());
        assert_eq!(a2.snapshot(), b2.snapshot());
        assert_eq!(
            a1.snapshot(),
            a2.snapshot(),
            "the winner changed with roles"
        );
        assert_eq!(a1.get("x").unwrap().content, "b-version");
    }

    #[tokio::test]
    async fn replaying_a_whole_session_changes_nothing() {
        let a = TestSource::new("dev-a", vec![item("only-a", 100, "a", "dev-a")]);
        let b = TestSource::new("dev-b", vec![item("only-b", 200, "b", "dev-b")]);

        session(&a, &b).await;
        let after_first = a.snapshot();

        let (oa, ob) = session(&a, &b).await;

        assert_eq!(a.snapshot(), after_first);
        assert_eq!(b.snapshot(), after_first);
        for o in [&oa, &ob] {
            assert_eq!(o.stats.sent, 0, "an item was transferred twice");
            assert_eq!(o.stats.received, 0, "an item was applied twice");
            // Every one of the peer's summaries tied and was declined. That is
            // the whole idempotency mechanism: an already-applied version
            // compares equal and loses.
            assert_eq!(o.stats.skipped, 2);
            assert_eq!(o.stats.skipped_too_large, 0);
        }
    }

    #[tokio::test]
    async fn a_third_session_after_three_way_sync_is_a_fixed_point() {
        let a = TestSource::new("dev-a", vec![item("a1", 100, "a", "dev-a")]);
        let b = TestSource::new("dev-b", vec![item("b1", 200, "b", "dev-b")]);
        let c = TestSource::new("dev-c", vec![item("c1", 300, "c", "dev-c")]);

        session(&a, &b).await;
        session(&b, &c).await;
        session(&c, &a).await;
        session(&a, &b).await;

        assert_eq!(a.snapshot(), b.snapshot());
        assert_eq!(b.snapshot(), c.snapshot());
        assert_eq!(a.snapshot().len(), 3);

        let (oa, ob) = session(&a, &b).await;
        assert_eq!((oa.stats.sent, oa.stats.received), (0, 0));
        assert_eq!((ob.stats.sent, ob.stats.received), (0, 0));
    }

    #[tokio::test]
    async fn a_delete_propagates_and_is_not_resurrected() {
        let a = TestSource::new("dev-a", vec![tombstone("x", 200, "h", "dev-a")]);
        let b = TestSource::new("dev-b", vec![item("x", 100, "still here", "dev-a")]);

        let (_, ob) = session(&a, &b).await;

        let landed = b.get("x").unwrap();
        assert!(landed.deleted, "tombstone did not land");
        assert!(landed.content.is_empty(), "tombstone carried content");
        assert_eq!(ob.stats.received, 1);

        // And the stale live copy cannot come back on a later session.
        session(&a, &b).await;
        assert!(b.get("x").unwrap().deleted);
        assert!(a.get("x").unwrap().deleted);
    }

    #[tokio::test]
    async fn a_delete_for_an_item_the_peer_never_saw_is_stored() {
        // T-3. Without this, the create below resurrects the item.
        let a = TestSource::new("dev-a", vec![tombstone("x", 200, "h", "dev-a")]);
        let b = TestSource::new("dev-b", vec![]);

        session(&a, &b).await;
        assert!(b.get("x").expect("tombstone was not stored").deleted);

        // A create for that id, stamped earlier, now has something to lose to.
        let c = TestSource::new("dev-c", vec![item("x", 100, "resurrected?", "dev-c")]);
        session(&b, &c).await;
        assert!(b.get("x").unwrap().deleted, "item was resurrected");
        assert!(c.get("x").unwrap().deleted, "delete did not propagate on");
    }

    #[tokio::test]
    async fn a_newer_edit_beats_an_older_delete() {
        // The converse of delete-wins: a tombstone is a version, not a veto.
        let a = TestSource::new("dev-a", vec![tombstone("x", 100, "h", "dev-a")]);
        let b = TestSource::new("dev-b", vec![item("x", 200, "edited later", "dev-b")]);

        session(&a, &b).await;
        assert!(!a.get("x").unwrap().deleted);
        assert_eq!(a.get("x").unwrap().content, "edited later");
    }

    #[tokio::test]
    async fn credential_shaped_text_syncs_as_ordinary_content() {
        let a = TestSource::new(
            "dev-a",
            vec![item(
                "credential-shaped",
                200,
                "AKIAIOSFODNN7EXAMPLE",
                "dev-a",
            )],
        );
        let b = TestSource::new("dev-b", vec![]);

        let (oa, ob) = session(&a, &b).await;

        assert_eq!(
            b.get("credential-shaped").unwrap().content,
            "AKIAIOSFODNN7EXAMPLE"
        );
        assert_eq!((oa.stats.sent, ob.stats.received), (1, 1));
    }

    #[tokio::test]
    async fn a_completed_session_returns_the_peer_listen_address() {
        let a = TestSource::new("dev-a", vec![]);
        let b = TestSource::new("dev-b", vec![]);
        let (from_a, from_b) = try_session_with_listen_addresses(
            &a,
            &b,
            Some("192.0.2.1:47654"),
            Some("192.0.2.2:47654"),
        )
        .await;

        assert_eq!(
            from_a.unwrap().peer_listen_addr,
            Some("192.0.2.2:47654".parse().unwrap())
        );
        assert_eq!(
            from_b.unwrap().peer_listen_addr,
            Some("192.0.2.1:47654".parse().unwrap())
        );
    }

    /// Extra formats reach a peer that reads them; a released v11 build gets
    /// the clip itself in the envelope it has always read.
    #[tokio::test]
    async fn extra_formats_reach_a_current_peer_and_a_v11_peer_still_gets_the_clip() {
        let mut rich = item("rich", 100, "Hello", "dev-a");
        rich.representations = vec![copypaste_payload::Representation::new(
            "text/html",
            b"<b>Hello</b>".to_vec(),
        )];
        let a = TestSource::new("dev-a", vec![rich.clone()]);

        let current = TestSource::new("dev-b", vec![]);
        session(&a, &current).await;
        assert_eq!(current.get("rich").unwrap(), rich);

        let mut chan = ScriptChannel::new(vec![
            SyncMessage::Hello {
                protocol_version: 11,
                max_protocol_version: None,
                device_id: "dev-v11".into(),
                device_name: "Released".into(),
                profile: None,
                listen_addr: None,
                since_ms: 0,
                relay: None,
                exchange_revision: 0,
            },
            SyncMessage::Summary {
                items: vec![],
                more: false,
            },
            SyncMessage::Request {
                item_ids: vec!["rich".into()],
                max_protocol_version: None,
            },
            SyncMessage::Done,
        ]);
        run_responder(&mut chan, &a, None, SyncCursor::default())
            .await
            .unwrap();
        let sent = chan
            .sent
            .iter()
            .find_map(|message| match message {
                SyncMessage::Items { items } => Some(items.clone()),
                _ => None,
            })
            .expect("the clip was served");
        assert_eq!(sent[0].content, "Hello");
        assert!(sent[0].representations.is_empty());
        let encoded = SyncMessage::Items { items: sent }.encode().unwrap();
        assert!(!encoded.windows(8).any(|window| window == b"\"extras\""));
    }

    #[tokio::test]
    async fn an_item_that_does_not_match_its_summary_is_dropped() {
        // The merge decision was made against the summary; the payload has to be
        // the thing that was promised.
        let a = TestSource::new("dev-a", vec![]);
        let mut lying = item("x", 100, "as promised", "dev-b");
        let promised = lying.summary();
        lying.created_at = 999_999;

        let mut chan = ScriptChannel::new(vec![
            SyncMessage::Hello {
                protocol_version: PROTOCOL_VERSION,
                max_protocol_version: None,
                device_id: "dev-b".into(),
                device_name: "B".into(),
                profile: None,
                listen_addr: None,
                since_ms: 0,
                relay: None,
                exchange_revision: 0,
            },
            SyncMessage::Summary {
                items: vec![promised],
                more: false,
            },
            SyncMessage::Items { items: vec![lying] },
            SyncMessage::Done,
            SyncMessage::Request {
                item_ids: vec![],
                max_protocol_version: None,
            },
        ]);

        let outcome = run_initiator(&mut chan, &a, None, SyncCursor::default())
            .await
            .unwrap();
        assert!(a.get("x").is_none());
        assert_eq!(outcome.stats.skipped, 1);
        assert_eq!(outcome.stats.skipped_too_large, 0);
    }

    /// The peer's `content_hash` is comparator key 2, so a peer that is believed
    /// picks that key freely — it can hand over content while claiming the hash
    /// of a *different* item and collide with it in the dedup index, making the
    /// targeted version be refused. The receiver recomputes instead.
    #[tokio::test]
    async fn an_item_whose_content_does_not_hash_to_its_claimed_hash_is_dropped() {
        let a = TestSource::new("dev-a", vec![]);
        let mut forged = item("x", 100, "attacker payload", "dev-b");
        forged.content_hash = content_hash("some other item's content");
        let promised = forged.summary();

        let mut chan = ScriptChannel::new(vec![
            SyncMessage::Hello {
                protocol_version: PROTOCOL_VERSION,
                max_protocol_version: None,
                device_id: "dev-b".into(),
                device_name: "B".into(),
                profile: None,
                listen_addr: None,
                since_ms: 0,
                relay: None,
                exchange_revision: 0,
            },
            SyncMessage::Summary {
                items: vec![promised],
                more: false,
            },
            SyncMessage::Items {
                items: vec![forged],
            },
            SyncMessage::Done,
            SyncMessage::Request {
                item_ids: vec![],
                max_protocol_version: None,
            },
        ]);

        let outcome = run_initiator(&mut chan, &a, None, SyncCursor::default())
            .await
            .unwrap();
        assert!(a.get("x").is_none(), "a forged content_hash was applied");
        assert_eq!(outcome.stats.received, 0);
        assert_eq!(outcome.stats.skipped, 1);
        assert_eq!(outcome.stats.skipped_too_large, 0);
    }

    /// The exemption that must survive the check: a tombstone carries the hash of
    /// the item it deletes and no content to hash (rule T-4), so recomputing
    /// would drop every delete.
    #[tokio::test]
    async fn a_tombstone_is_exempt_from_the_hash_check() {
        let a = TestSource::new("dev-a", vec![item("x", 100, "live version", "dev-a")]);
        let grave = tombstone("x", 200, &content_hash("live version"), "dev-b");

        let mut chan = ScriptChannel::new(vec![
            SyncMessage::Hello {
                protocol_version: PROTOCOL_VERSION,
                max_protocol_version: None,
                device_id: "dev-b".into(),
                device_name: "B".into(),
                profile: None,
                listen_addr: None,
                since_ms: 0,
                relay: None,
                exchange_revision: 0,
            },
            SyncMessage::Summary {
                items: vec![grave.summary()],
                more: false,
            },
            SyncMessage::Items { items: vec![grave] },
            SyncMessage::Done,
            SyncMessage::Request {
                item_ids: vec![],
                max_protocol_version: None,
            },
        ]);

        let outcome = run_initiator(&mut chan, &a, None, SyncCursor::default())
            .await
            .unwrap();
        assert_eq!(outcome.stats.received, 1, "the delete was dropped");
        assert!(a.get("x").is_some_and(|i| i.deleted));
    }

    #[tokio::test]
    async fn a_peer_that_never_says_done_is_cut_off() {
        let a = TestSource::new("dev-a", vec![]);
        let mut script = vec![
            SyncMessage::Hello {
                protocol_version: PROTOCOL_VERSION,
                max_protocol_version: None,
                device_id: "dev-b".into(),
                device_name: "B".into(),
                profile: None,
                listen_addr: None,
                since_ms: 0,
                relay: None,
                exchange_revision: 0,
            },
            SyncMessage::Summary {
                items: vec![],
                more: false,
            },
        ];
        // Nothing was wanted, so any stream of items is already an overrun.
        script.extend(std::iter::repeat_with(|| SyncMessage::Items { items: vec![] }).take(64));

        let mut chan = ScriptChannel::new(script);
        assert_eq!(
            run_initiator(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::PeerOverran)
        );
    }

    #[tokio::test]
    async fn a_peer_cannot_keep_the_summary_stream_open_forever() {
        let a = TestSource::new("dev-a", vec![]);
        let mut script = vec![SyncMessage::Hello {
            protocol_version: PROTOCOL_VERSION,
            max_protocol_version: None,
            device_id: "dev-b".into(),
            device_name: "B".into(),
            profile: None,
            listen_addr: None,
            since_ms: 0,
            relay: None,
            exchange_revision: 0,
        }];
        script.extend(
            (0..=MAX_SUMMARY_PAGES_PER_SESSION).map(|_| SyncMessage::Summary {
                items: vec![],
                more: true,
            }),
        );
        let mut chan = ScriptChannel::new(script);
        assert_eq!(
            run_initiator(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::TooManySummaryPages)
        );
    }

    #[tokio::test]
    async fn a_version_mismatch_fails_closed_on_both_halves() {
        let a = TestSource::new("dev-a", vec![]);
        // The peer's whole range lies above ours: no version in common.
        let stale = SyncMessage::Hello {
            protocol_version: PROTOCOL_VERSION + 1,
            max_protocol_version: Some(PROTOCOL_VERSION + 2),
            device_id: "dev-b".into(),
            device_name: "B".into(),
            profile: None,
            listen_addr: None,
            since_ms: 0,
            relay: None,
            exchange_revision: 0,
        };

        let mut chan = ScriptChannel::new(vec![stale.clone()]);
        assert_eq!(
            run_initiator(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::Protocol(ProtocolError::VersionMismatch {
                ours: PROTOCOL_VERSION,
                theirs: PROTOCOL_VERSION + 2,
            }))
        );

        let mut chan = ScriptChannel::new(vec![stale]);
        assert!(matches!(
            run_responder(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::Protocol(ProtocolError::VersionMismatch { .. }))
        ));
    }

    #[test]
    fn a_peer_stating_a_wider_range_is_spoken_to_at_the_newest_common_version() {
        let a = TestSource::new("dev-a", vec![]);
        let newer = SyncMessage::Hello {
            protocol_version: PROTOCOL_VERSION,
            max_protocol_version: Some(PROTOCOL_VERSION + 1),
            device_id: "dev-b".into(),
            device_name: "B".into(),
            profile: None,
            listen_addr: None,
            since_ms: 0,
            relay: None,
            exchange_revision: 0,
        };
        assert_eq!(parse_hello(newer, &a).unwrap().5, PROTOCOL_VERSION);
    }

    #[tokio::test]
    async fn a_peer_claiming_our_own_device_id_is_refused() {
        let a = TestSource::new("dev-a", vec![]);
        let mut chan = ScriptChannel::new(vec![SyncMessage::Hello {
            protocol_version: PROTOCOL_VERSION,
            max_protocol_version: None,
            device_id: "dev-a".into(),
            device_name: "me".into(),
            profile: None,
            listen_addr: None,
            since_ms: 0,
            relay: None,
            exchange_revision: 0,
        }]);
        assert_eq!(
            run_initiator(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::SelfSync)
        );
    }

    #[tokio::test]
    async fn a_message_out_of_turn_is_an_error() {
        let a = TestSource::new("dev-a", vec![]);
        let mut chan = ScriptChannel::new(vec![SyncMessage::Done]);
        assert_eq!(
            run_initiator(&mut chan, &a, None, SyncCursor::default()).await,
            Err(SyncError::Unexpected {
                expected: "hello",
                got: "done"
            })
        );
    }

    #[tokio::test]
    async fn many_items_are_split_into_bounded_batches() {
        let items: Vec<_> = (0..MAX_ITEMS_PER_MESSAGE * 3 + 1)
            .map(|n| {
                item(
                    &format!("i{n}"),
                    100 + n as i64,
                    &format!("body {n}"),
                    "dev-a",
                )
            })
            .collect();
        let count = items.len();
        let a = TestSource::new("dev-a", items);
        let b = TestSource::new("dev-b", vec![]);

        let (oa, ob) = session(&a, &b).await;

        assert_eq!(oa.stats.sent, count);
        assert_eq!(ob.stats.received, count);
        assert_eq!(a.snapshot(), b.snapshot());
    }

    #[tokio::test]
    async fn large_text_items_split_without_overrunning_the_receiver() {
        let big = "x".repeat(MAX_ITEM_BYTES_PER_MESSAGE / 2 + 1);
        let a = TestSource::new(
            "dev-a",
            vec![
                item("big1", 100, &big, "dev-a"),
                item("big2", 200, &big, "dev-a"),
                item("big3", 300, &big, "dev-a"),
            ],
        );
        let b = TestSource::new("dev-b", vec![]);

        let (oa, ob) = session(&a, &b).await;
        assert_eq!(oa.stats.sent, 3);
        assert_eq!(ob.stats.received, 3);
        assert_eq!(a.snapshot(), b.snapshot());
    }

    #[tokio::test]
    async fn large_binary_items_split_without_overrunning_the_receiver() {
        let bytes = vec![7; MAX_ITEM_BYTES_PER_MESSAGE / 2 + 1];
        let items: Vec<_> = ["binary-a", "binary-b", "binary-c"]
            .into_iter()
            .map(|id| SyncItem {
                representations: Vec::new(),
                forms_at: None,
                item_id: id.into(),
                content: String::new(),
                binary_content: bytes.clone(),
                payload_metadata: None,
                source_app_bundle_id: None,
                source_app_name: None,
                content_type: "image/png".into(),
                created_at: 1,
                deleted: false,
                content_hash: plaintext_content_hash(&bytes),
                origin_device_id: "dev-a".into(),
                pinned: false,
                pin_order: None,
                pin_updated_at: 0,
            })
            .collect();
        let a = TestSource::new("dev-a", items);
        let b = TestSource::new("dev-b", vec![]);

        let (oa, ob) = session(&a, &b).await;
        assert_eq!(oa.stats.sent, 3);
        assert_eq!(ob.stats.received, 3);
        assert_eq!(a.snapshot(), b.snapshot());
    }

    #[tokio::test]
    async fn an_oversized_item_is_skipped_without_failing_the_session() {
        let a = TestSource::new(
            "dev-a",
            vec![
                item("huge", 100, &"x".repeat(MAX_CONTENT_BYTES + 1), "dev-a"),
                item("fine", 200, "small", "dev-a"),
            ],
        );
        let b = TestSource::new("dev-b", vec![]);

        let (oa, ob) = session(&a, &b).await;
        assert_eq!(oa.stats.sent, 1);
        assert_eq!(ob.stats.received, 1);
        assert_eq!(oa.stats.skipped_too_large, 1);
        assert_eq!(ob.stats.skipped_too_large, 0);
        assert!(b.get("fine").is_some());
        assert!(b.get("huge").is_none());
    }

    #[tokio::test]
    async fn invalid_local_versions_do_not_block_either_direction_or_later_recovery() {
        for initiates_from_b in [false, true] {
            let mut broken = item("broken", 200, "preserved locally", "dev-a");
            broken.payload_metadata = Some(r#"{"unexpected":true}"#.into());
            let a = TestSource::new(
                "dev-a",
                vec![
                    item("before", 100, "before the refusal", "dev-a"),
                    broken.clone(),
                    item("after", 300, "after the refusal", "dev-a"),
                ],
            );
            let b = TestSource::new(
                "dev-b",
                vec![item("returning", 400, "opposite direction", "dev-b")],
            );
            let (oa, ob) = if initiates_from_b {
                let (ob, oa) = session(&b, &a).await;
                (oa, ob)
            } else {
                session(&a, &b).await
            };
            assert_eq!((oa.stats.sent, oa.stats.received), (2, 1));
            assert_eq!((ob.stats.sent, ob.stats.received), (1, 2));
            assert_eq!(oa.stats.skipped_unavailable, 1);
            assert_eq!(ob.stats.skipped_unavailable, 1);
            assert_eq!(a.get("broken"), Some(broken.clone()));
            assert!(b.get("broken").is_none());
            assert!(b.get("before").is_some());
            assert!(b.get("after").is_some());
            assert!(a.get("returning").is_some());
            assert_eq!(ob.cursor.since_ms, broken.created_at);

            let mut repaired = a.snapshot();
            repaired
                .iter_mut()
                .find(|i| i.item_id == "broken")
                .unwrap()
                .payload_metadata = None;
            let repaired = TestSource::new("dev-a", repaired);
            let (next_a, next_b) = session_with(&repaired, &b, oa.cursor, ob.cursor).await;
            assert_eq!(next_a.stats.skipped_unavailable, 0);
            assert_eq!(next_b.stats.skipped_unavailable, 0);
            assert_eq!(next_b.stats.received, 1);
            assert_eq!(repaired.snapshot(), b.snapshot());
        }
    }

    #[tokio::test]
    async fn arrival_order_does_not_change_the_outcome() {
        // Three versions of one item, applied in every order, all end the same.
        let versions = [
            item("x", 100, "first", "dev-a"),
            item("x", 200, "second", "dev-b"),
            item("x", 150, "third", "dev-c"),
        ];
        let orders = [[0, 1, 2], [2, 1, 0], [1, 2, 0], [0, 2, 1]];
        let mut results = Vec::new();
        for order in orders {
            let store = TestSource::new("dev-z", vec![]);
            for i in order {
                store.apply(versions[i].clone()).unwrap();
            }
            results.push(store.snapshot());
        }
        for r in &results {
            assert_eq!(r, &results[0], "arrival order changed the final state");
            assert_eq!(r[0].content, "second");
        }
    }

    #[tokio::test]
    async fn applying_the_same_item_twice_stores_it_once() {
        let store = TestSource::new("dev-z", vec![]);
        let v = item("x", 100, "body", "dev-a");
        assert!(store.apply(v.clone()).unwrap());
        assert!(
            !store.apply(v.clone()).unwrap(),
            "second apply stored again"
        );
        assert_eq!(store.snapshot().len(), 1);
    }

    #[tokio::test]
    async fn summary_exchange_does_not_load_the_full_history_at_once() {
        struct PagedOnly {
            inner: TestSource,
            full_loads: AtomicUsize,
            page_loads: AtomicUsize,
        }

        impl SyncSource for PagedOnly {
            fn device_id(&self) -> String {
                self.inner.device_id()
            }
            fn device_name(&self) -> String {
                self.inner.device_name()
            }
            fn summaries(&self, since_ms: i64) -> Result<Vec<ItemSummary>, SyncError> {
                self.full_loads.fetch_add(1, Ordering::SeqCst);
                self.inner.summaries(since_ms)
            }
            fn local_summaries(&self, ids: &[String]) -> Result<Vec<ItemSummary>, SyncError> {
                self.inner.local_summaries(ids)
            }
            fn summary_page(
                &self,
                since_ms: i64,
                after_id: Option<&str>,
                limit: usize,
                _organization_kinds: u32,
            ) -> Result<Vec<ItemSummary>, SyncError> {
                self.page_loads.fetch_add(1, Ordering::SeqCst);
                Ok(self.inner.page(since_ms, after_id, limit))
            }
            fn fetch(&self, ids: &[String]) -> Result<Vec<SyncItem>, SyncError> {
                self.inner.fetch(ids)
            }
            fn apply(&self, item: SyncItem) -> Result<bool, SyncError> {
                self.inner.apply(item)
            }
        }

        let history: Vec<_> = (0..50)
            .map(|n| item(&format!("i{n:02}"), 1_000 + n as i64, "body", "dev-a"))
            .collect();
        let a = PagedOnly {
            inner: TestSource::new("dev-a", history),
            full_loads: AtomicUsize::new(0),
            page_loads: AtomicUsize::new(0),
        };
        let b = PagedOnly {
            inner: TestSource::new("dev-b", vec![]),
            full_loads: AtomicUsize::new(0),
            page_loads: AtomicUsize::new(0),
        };

        let (oa, ob) = {
            use tokio::sync::mpsc;
            let (a_tx, b_rx) = mpsc::channel(8);
            let (b_tx, a_rx) = mpsc::channel(8);
            struct Mem {
                tx: mpsc::Sender<Vec<u8>>,
                rx: mpsc::Receiver<Vec<u8>>,
            }
            impl SyncChannel for Mem {
                async fn send(&mut self, msg: SyncMessage) -> Result<(), SyncError> {
                    self.tx
                        .send(msg.encode()?)
                        .await
                        .map_err(|_| SyncError::Channel("peer went away".into()))
                }
                async fn recv(&mut self) -> Result<SyncMessage, SyncError> {
                    let bytes = self
                        .rx
                        .recv()
                        .await
                        .ok_or_else(|| SyncError::Channel("peer went away".into()))?;
                    Ok(SyncMessage::decode(&bytes)?)
                }
            }
            let (oa, ob) = tokio::join!(
                async {
                    let mut ca = Mem { tx: a_tx, rx: a_rx };
                    let out = run_initiator(&mut ca, &a, None, SyncCursor::default()).await;
                    drop(ca);
                    out
                },
                async {
                    let mut cb = Mem { tx: b_tx, rx: b_rx };
                    let out = run_responder(&mut cb, &b, None, SyncCursor::default()).await;
                    drop(cb);
                    out
                }
            );
            (oa.unwrap(), ob.unwrap())
        };
        assert_eq!(oa.stats.sent, 50);
        assert_eq!(ob.stats.received, 50);
        assert_eq!(a.full_loads.load(Ordering::SeqCst), 0);
        assert_eq!(b.full_loads.load(Ordering::SeqCst), 0);
        assert!(a.page_loads.load(Ordering::SeqCst) >= 1);
        assert!(b.page_loads.load(Ordering::SeqCst) >= 1);
    }
}
