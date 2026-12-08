//! Constants this crate must hold in step with another crate that cannot be
//! imported from here.

/// `copypaste_cloud::sync::pull::MAX_FUTURE_SKEW_MS` against
/// `copypaste_p2p::sync::plan::MAX_FUTURE_SKEW_MS`.
///
/// Both transports feed the same last-write-wins comparator, so a device that
/// refuses a stamp one way and accepts it the other converges on different
/// content per transport (manifest 05 §3.4, R-CLK-2).
#[test]
fn the_two_transports_refuse_the_same_future_stamps() {
    assert_eq!(
        copypaste_cloud::sync::MAX_FUTURE_SKEW_MS,
        copypaste_p2p::sync::MAX_FUTURE_SKEW_MS,
    );
}

/// The cloud names the endorsed roster row the way the membership store reads
/// it back, or the signed admissions never arrive.
#[test]
fn the_endorsed_roster_row_has_one_name() {
    assert_eq!(
        copypaste_sync::host::ENDORSED_GROUP_ROW_SUFFIX,
        copypaste_p2p::group::ENDORSED_ROW_SUFFIX,
    );
}

/// A provider passes on every announcement the membership store can sign.
#[test]
fn signed_key_announcements_have_one_size_limit() {
    assert_eq!(
        copypaste_sync::space::MAX_ANNOUNCEMENT_BYTES,
        copypaste_p2p::group::MAX_ANNOUNCEMENT_BYTES,
    );
}
