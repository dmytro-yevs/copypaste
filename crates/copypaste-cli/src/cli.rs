//! The command surface: every verb, flag and default, in one place.
//!
//! Separated from `main` so that the mapping onto [`copypaste_ipc::Method`] and
//! the rendering of a reply are readable without scrolling past three hundred
//! lines of `#[arg]`. The tests that pin the defaults and the required
//! arguments move with the definitions they are about.

#[cfg(any(windows, test))]
use clap::error::ErrorKind;
use clap::{Args, Parser, Subcommand, ValueEnum};
use copypaste_ipc::import_sources::ImportSource;
use copypaste_ipc::{
    ConfigPatch, ContentClass, EventKindFilter, HistoryQuery, HistorySort, LibraryKinds,
    DEFAULT_LIST_PAGE, DEFAULT_SEARCH_PAGE,
};
use std::path::PathBuf;

/// The one name the tool has on every desktop: `copypaste` is the app itself
/// on Linux and Windows.
pub(crate) const BIN_NAME: &str = "copypaste-cli";

#[derive(Parser, Debug)]
#[command(
    name = BIN_NAME,
    bin_name = BIN_NAME,
    version,
    about = "Clipboard history, from the terminal.",
    long_about = "Clipboard history, from the terminal.\n\n\
                  Works with the CopyPaste app, which must be running."
)]
pub(crate) struct Cli {
    /// Print the daemon's raw response as JSON, for scripting.
    #[arg(long, global = true)]
    pub(crate) json: bool,

    #[command(subcommand)]
    pub(crate) command: Command,
}

#[derive(Subcommand, Debug)]
pub(crate) enum Command {
    /// Show recent clipboard items, newest first. Pinned items sort ahead.
    List {
        /// How many items to show.
        #[arg(long, short = 'n', default_value_t = DEFAULT_LIST_PAGE, value_parser = clap::value_parser!(u32).range(1..))]
        limit: u32,
        /// Continue from where a previous `list` stopped.
        ///
        /// A marker, not a row number: the history grows at the top while it is
        /// being read, so skipping N rows would show one twice and another not
        /// at all. `list` prints the marker for the next page when there is one.
        #[arg(long)]
        cursor: Option<String>,
        #[command(flatten)]
        filter: HistoryFilter,
    },

    /// Full-text search over clipboard history.
    Search {
        /// What to search for.
        query: String,
        /// How many matches to show.
        #[arg(long, short = 'n', default_value_t = DEFAULT_SEARCH_PAGE, value_parser = clap::value_parser!(u32).range(1..))]
        limit: u32,
    },

    /// Print one item's content to stdout.
    ///
    /// Text is written exactly as stored. An image or a file is not text:
    /// `get` says so on stderr and exits 3; `copy` puts it on the clipboard.
    Get {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Add an item to history without going through the clipboard.
    Add {
        /// The text to add. Read from stdin when omitted.
        text: Option<String>,
    },

    /// Put an item back on the system clipboard.
    Copy {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Delete one item.
    Delete {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Delete every item. This cannot be undone.
    Clear {
        /// Skip the confirmation prompt.
        #[arg(long)]
        yes: bool,
    },

    /// Pin an item so it stays at the top and survives `clear`.
    Pin {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Remove a pin.
    Unpin {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Mark an item secret: concealed in the app and kept from integrations.
    Secret {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Remove an item's secret mark.
    Unsecret {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
    },

    /// Tags for pinned items.
    Tag {
        #[command(subcommand)]
        action: TagAction,
    },

    /// Show private mode, or turn it on or off. While it is on, nothing is
    /// captured.
    Private {
        #[arg(value_enum)]
        state: Option<Switch>,
    },

    /// Set the order pinned items are shown in.
    ///
    /// Takes the whole pinned list, first to last. Ids that are not pinned, or
    /// no longer exist, are ignored; pinned items not named keep their order
    /// and move behind the ones that are.
    ///
    /// Pin state and ordering synchronize with paired devices and cloud.
    Reorder {
        /// The pinned item ids, in the order wanted.
        #[arg(required = true, num_args = 1..)]
        ids: Vec<String>,
    },

    /// Report whether the daemon is running and what it is doing.
    Status,

    /// Diagnose platform capabilities without exposing clipboard contents.
    Doctor,

    /// Stop the daemon.
    ///
    /// It finishes what it is doing, removes its socket, and exits — the same
    /// unwind a `SIGTERM` produces. History is untouched.
    Shutdown {
        /// Wait until the Windows daemon process has exited successfully.
        #[cfg(windows)]
        #[arg(long)]
        wait_for_exit: bool,
    },

    /// Your space of devices: members, invitations and removal.
    ///
    /// Removing a device removes it on every member and rotates the cloud
    /// key, so it cannot read anything synced afterwards.
    Space {
        #[command(subcommand)]
        action: Option<SpaceAction>,
    },

    /// Pair this device with another one. Use `space` instead.
    #[command(hide = true)]
    Pair {
        #[command(subcommand)]
        action: PairAction,
    },

    /// List paired devices. Use `space` instead.
    #[command(hide = true)]
    Peers,

    /// Forget a paired device.
    ///
    /// Local and one-sided: the other device keeps its half until it also
    /// unpairs. The code that made the pairing still works, so re-entering it
    /// pairs the two devices again — use `revoke` for a device you no longer
    /// have. Use `space remove` instead.
    #[command(hide = true)]
    Unpair {
        /// The pairing id, as shown by `copypaste-cli peers`.
        pairing_id: String,
    },

    /// Cut a device off for good, so its code can never be used again.
    ///
    /// What a lost or stolen device needs, and what `unpair` deliberately is
    /// not: the pairing id is refused from here on, so a code that was written
    /// down or a stale copy of the device list cannot bring the pairing back.
    /// It cannot be undone, and the other device is not told — pairing the two
    /// again means a new code on both. Use `space remove` instead.
    #[command(hide = true)]
    Revoke {
        /// The pairing id, as shown by `copypaste-cli peers`.
        pairing_id: String,

        /// Skip the confirmation prompt.
        #[arg(long)]
        yes: bool,
    },

    /// Sync clipboard history with paired devices.
    Sync {
        /// Sync with one device instead of all of them.
        #[arg(long, value_name = "PAIRING_ID")]
        peer: Option<String>,
    },

    /// Send one item to paired devices now, even while sync is paused.
    Send {
        /// The item id, as shown by `copypaste-cli list`.
        id: String,
        /// A device to send to; repeat for several.
        #[arg(long = "to", value_name = "PAIRING_ID", required = true)]
        to: Vec<String>,
    },

    /// Pause automatic sync, everywhere or with one device. Sending with
    /// `copypaste-cli send` still works.
    Pause {
        /// Pause only this device.
        #[arg(long, value_name = "PAIRING_ID")]
        peer: Option<String>,
    },

    /// Resume automatic sync paused with `copypaste-cli pause`.
    Resume {
        /// Resume only this device.
        #[arg(long, value_name = "PAIRING_ID")]
        peer: Option<String>,
    },

    /// Sync clipboard history through a cloud account.
    ///
    /// Set up Supabase Sync and sign in from the CopyPaste app, under
    /// Settings → Modules → Supabase Sync.
    Cloud {
        #[command(subcommand)]
        action: CloudAction,
    },

    /// Show devices visible on the local network.
    Discover {
        /// Re-advertise and browse again before answering.
        #[arg(long)]
        rescan: bool,
    },

    /// Write clipboard history to a file, as JSON.
    Export {
        /// Where to write. Written to stdout when omitted.
        #[arg(long, short = 'o', value_name = "FILE")]
        output: Option<PathBuf>,
        /// Export at most this many items, newest first. All of them by default.
        #[arg(long, short = 'n', default_value_t = 0)]
        limit: u32,
    },

    /// Read a file written by `copypaste-cli export` back into history, or
    /// import the history another clipboard manager keeps on this device.
    Import {
        /// The file to read. Read from stdin when omitted.
        #[arg(conflicts_with = "from")]
        file: Option<PathBuf>,
        /// The clipboard manager to import from: maccy, alfred, ditto, copyq
        /// or ecopaste. Its store is read, never changed.
        #[arg(long, value_parser = parse_import_source)]
        from: Option<ImportSource>,
        /// That manager's store, when it is not in its usual place: a database
        /// file, or for CopyQ a tab file or its folder.
        #[arg(long, requires = "from")]
        path: Option<PathBuf>,
    },

    /// Copy the encrypted database to a file.
    ///
    /// The backup is readable only with this device's key, and only by this
    /// user. With --portable it is sealed with a passphrase read from the
    /// first line of standard input instead, and any device can restore it.
    /// It will not overwrite an existing file.
    Backup {
        /// Where to write the backup.
        dest: PathBuf,
        /// Seal with a passphrase (at least 12 characters) piped on stdin.
        #[arg(long)]
        portable: bool,
    },

    /// Replace this device's history with a backup.
    ///
    /// The backup is checked against this device's key before anything is
    /// replaced, so a damaged or foreign file leaves history untouched. With
    /// --portable the backup's clips are added to this history instead, and
    /// its passphrase is read from the first line of standard input.
    Restore {
        /// The backup to read.
        src: PathBuf,
        /// Skip the confirmation prompt.
        #[arg(long)]
        yes: bool,
        /// Add a passphrase-sealed backup's clips; nothing is replaced.
        #[arg(long)]
        portable: bool,
    },

    /// Read or change the daemon's settings.
    Config {
        #[command(subcommand)]
        action: ConfigAction,
    },

    /// Print a line every time history changes, until interrupted.
    ///
    /// A push subscription, not a poll: the daemon writes when something
    /// happens and this process is idle in between.
    Watch {
        /// Watch these kinds of change instead; repeat for several.
        #[arg(long = "kind", value_enum, value_name = "KIND")]
        kinds: Vec<WatchKind>,
    },

    /// The Paste Queue on this device.
    Queue {
        #[command(subcommand)]
        action: Option<QueueAction>,
    },

    /// Text transforms and saved pipelines.
    Transform {
        #[command(subcommand)]
        action: TransformAction,
    },

    /// Content rules.
    Rules {
        #[command(subcommand)]
        action: Option<RulesAction>,
    },

    /// Local storage use and pre-upgrade backups.
    Storage {
        #[command(subcommand)]
        action: Option<StorageAction>,
    },

    /// Print a shell completion script.
    Completions {
        #[arg(value_enum)]
        shell: clap_complete::Shell,
    },

    /// Print the manual page as roff.
    #[command(hide = true)]
    Man,

    /// Work with installed modules.
    Module {
        #[command(subcommand)]
        action: ModuleAction,
    },
}

/// On or off.
#[derive(ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum Switch {
    On,
    Off,
}

impl Switch {
    pub(crate) fn on(self) -> bool {
        self == Self::On
    }
}

/// Filters for `list`. Any of them makes it a filtered query.
#[derive(Args, Debug, Default, Clone, PartialEq, Eq)]
pub(crate) struct HistoryFilter {
    /// Only this kind of content; repeat for several.
    #[arg(long = "type", value_enum, value_name = "TYPE")]
    pub(crate) types: Vec<ContentType>,
    /// Only pinned items.
    #[arg(long)]
    pub(crate) pinned: bool,
    /// Only items copied in this application, by bundle or package id.
    #[arg(long, value_name = "APP_ID")]
    pub(crate) app: Option<String>,
    /// Only pinned items with this tag, by id from `tag list`; repeat for several.
    #[arg(long = "tag", value_name = "TAG_ID")]
    pub(crate) tags: Vec<String>,
    /// Only pinned items without a tag.
    #[arg(long, conflicts_with = "tags")]
    pub(crate) untagged: bool,
    /// Only items newer than this age, such as 30m, 12h, 7d or 2w.
    #[arg(long, value_name = "AGE", value_parser = parse_age)]
    pub(crate) newer_than: Option<i64>,
    /// Only items older than this age.
    #[arg(long, value_name = "AGE", value_parser = parse_age)]
    pub(crate) older_than: Option<i64>,
    /// Oldest first.
    #[arg(long)]
    pub(crate) oldest: bool,
}

impl HistoryFilter {
    pub(crate) fn is_active(&self) -> bool {
        *self != Self::default()
    }

    /// The server-side query, with ages measured back from `now_ms`.
    pub(crate) fn query(&self, now_ms: i64) -> HistoryQuery {
        HistoryQuery {
            content_classes: self.types.iter().map(|kind| kind.class()).collect(),
            pinned_only: self.pinned,
            source_app_bundle_id: self.app.clone(),
            captured_from_ms: self.newer_than.map(|age| now_ms - age),
            captured_before_ms: self.older_than.map(|age| now_ms - age),
            tag_ids: self.tags.clone(),
            untagged_only: self.untagged,
            sort: if self.oldest {
                HistorySort::Oldest
            } else {
                HistorySort::Newest
            },
            ..HistoryQuery::default()
        }
    }
}

#[derive(ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum ContentType {
    Text,
    Image,
    File,
    Other,
}

impl ContentType {
    fn class(self) -> ContentClass {
        match self {
            Self::Text => ContentClass::Text,
            Self::Image => ContentClass::Image,
            Self::File => ContentClass::File,
            Self::Other => ContentClass::Other,
        }
    }
}

/// An age such as `90s`, `30m`, `12h`, `7d` or `2w`, in milliseconds.
fn parse_age(raw: &str) -> Result<i64, String> {
    let unit_at = raw.len().saturating_sub(1);
    let (count, unit) = raw.split_at(unit_at);
    let seconds: i64 = match unit {
        "s" => 1,
        "m" => 60,
        "h" => 3_600,
        "d" => 86_400,
        "w" => 604_800,
        _ => return Err("use a number and a unit: s, m, h, d or w, such as 7d".into()),
    };
    count
        .parse::<i64>()
        .ok()
        .filter(|count| *count > 0)
        .and_then(|count| count.checked_mul(seconds * 1_000))
        .ok_or_else(|| "use a positive number before the unit, such as 7d".into())
}

/// What `watch --kind` subscribes to.
#[derive(ValueEnum, Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum WatchKind {
    /// History changes.
    Items,
    /// Paired devices and pairing.
    Devices,
    /// The Paste Queue.
    PasteQueue,
    /// Rules, pipelines and transform settings.
    Library,
    /// Progress of long operations.
    Progress,
    /// Module prompts waiting for an answer.
    ModulePrompts,
    /// Capture state, including private mode.
    Capture,
    /// File transfers.
    Transfers,
}

impl WatchKind {
    pub(crate) fn filter(self) -> EventKindFilter {
        match self {
            Self::Items => EventKindFilter::Items,
            Self::Devices => EventKindFilter::Peers,
            Self::PasteQueue => EventKindFilter::PasteQueue,
            Self::Library => EventKindFilter::Library {
                kinds: LibraryKinds::all(),
            },
            Self::Progress => EventKindFilter::Progress,
            Self::ModulePrompts => EventKindFilter::ModulePrompt,
            Self::Capture => EventKindFilter::Status,
            Self::Transfers => EventKindFilter::Transfers,
        }
    }
}

#[derive(Subcommand, Debug)]
pub(crate) enum TagAction {
    /// List tags with their ids.
    List,
    /// Create a tag.
    Create { name: String },
    /// Rename a tag.
    Rename { id: String, name: String },
    /// Delete a tag. The items stay pinned.
    Delete { id: String },
    /// Tag pinned items.
    Add {
        /// The tag id, as shown by `copypaste-cli tag list`.
        tag_id: String,
        /// Pinned item ids.
        #[arg(required = true, num_args = 1..)]
        ids: Vec<String>,
    },
    /// Remove a tag from items.
    Remove {
        /// The tag id, as shown by `copypaste-cli tag list`.
        tag_id: String,
        /// Item ids.
        #[arg(required = true, num_args = 1..)]
        ids: Vec<String>,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum QueueAction {
    /// Show the queue. The default.
    Show,
    /// Add items to the end of the queue.
    Add {
        /// Item ids, as shown by `copypaste-cli list`.
        #[arg(required = true, num_args = 1..)]
        ids: Vec<String>,
    },
    /// Remove entries from the queue.
    Remove {
        /// Entry ids, as shown by `copypaste-cli queue`.
        #[arg(required = true, num_args = 1..)]
        entry_ids: Vec<String>,
    },
    /// Empty the queue.
    Clear,
    /// Start or stop adding every copy to the queue.
    Collect {
        #[arg(value_enum)]
        state: Switch,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum TransformAction {
    /// List the built-in transforms.
    List,
    /// List saved pipelines.
    Pipelines,
    /// Transform text and print the result. Nothing is copied or saved.
    ///
    /// The text comes from --text, an item (--item), stdin, or else the
    /// clipboard.
    Run {
        /// Transform ids from `transform list`, applied in order.
        #[arg(required_unless_present = "pipeline", conflicts_with = "pipeline")]
        transforms: Vec<String>,
        /// Run a saved pipeline, by id from `transform pipelines`.
        #[arg(long, value_name = "PIPELINE_ID")]
        pipeline: Option<String>,
        /// A parameter of a single transform; repeat for several.
        #[arg(long = "param", value_name = "KEY=VALUE", value_parser = parse_param)]
        params: Vec<(String, serde_json::Value)>,
        #[command(flatten)]
        sample: Sample,
    },
}

/// Where a transform or a rule test reads its text. Stdin when neither is
/// given.
#[derive(Args, Debug, Default, Clone, PartialEq, Eq)]
pub(crate) struct Sample {
    /// Use this text.
    #[arg(long, conflicts_with = "item")]
    pub(crate) text: Option<String>,
    /// Use this item, by id from `copypaste-cli list`.
    #[arg(long, value_name = "ITEM_ID")]
    pub(crate) item: Option<String>,
}

/// `KEY=VALUE`, with VALUE read as JSON when it parses and as text otherwise.
fn parse_param(raw: &str) -> Result<(String, serde_json::Value), String> {
    let (key, value) = raw
        .split_once('=')
        .filter(|(key, _)| !key.is_empty())
        .ok_or("use KEY=VALUE")?;
    let value = serde_json::from_str(value).unwrap_or_else(|_| value.into());
    Ok((key.to_string(), value))
}

#[derive(Subcommand, Debug)]
pub(crate) enum RulesAction {
    /// List rules. The default.
    List,
    /// Turn a rule on.
    Enable {
        /// The rule id, as shown by `copypaste-cli rules`.
        id: String,
    },
    /// Turn a rule off.
    Disable {
        /// The rule id, as shown by `copypaste-cli rules`.
        id: String,
    },
    /// Show how a rule treats a text or an item, changing nothing.
    Test {
        /// The rule id, as shown by `copypaste-cli rules`.
        id: String,
        #[command(flatten)]
        sample: Sample,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum StorageAction {
    /// What history, files and caches take on disk. The default.
    Usage,
    /// Copies kept before data-format upgrades. `restore` takes their path.
    Backups,
}

#[derive(Subcommand, Debug)]
pub(crate) enum ModuleAction {
    /// Relay stdin and stdout to a module endpoint, one message per line.
    ///
    /// Meant to be launched by another program, such as an MCP client. The
    /// relay knows nothing of the protocol: each stdin line is sent to the
    /// module as one message, and each module message is written as one line.
    /// It ends when stdin closes or the module closes the connection.
    Connect {
        /// The module id, for example `copypaste.ai-tools`.
        id: String,
        /// The endpoint the module declares, for example `mcp`.
        endpoint: String,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum ConfigAction {
    /// Print every setting and its value.
    Show,
    /// Change one or more settings. A rejected value changes nothing.
    Set {
        /// How often the clipboard is polled, in milliseconds.
        #[arg(long)]
        poll_interval_ms: Option<u64>,
        /// How many items to keep before evicting the oldest unpinned ones.
        /// 0 keeps every item.
        #[arg(long)]
        history_limit: Option<u32>,
        /// Maximum bytes held by unpinned items. Minimum: 50 MiB.
        #[arg(long)]
        storage_quota_bytes: Option<u64>,
        /// Delete items older than this many days. 0 disables it.
        #[arg(long)]
        retention_days: Option<u32>,
        /// Treat two identical copies within this many seconds as one item.
        #[arg(long)]
        dedup_window_secs: Option<u32>,
        /// Ignore text copies larger than this many bytes. Minimum: 64 KiB.
        #[arg(long)]
        max_text_size_bytes: Option<u64>,
        /// Ignore encoded images larger than this many bytes. Minimum: 1 MiB.
        #[arg(long)]
        max_image_size_bytes: Option<u64>,
        /// Ignore files larger than this many bytes. Range: 1 MiB-20 GiB.
        #[arg(long)]
        max_file_size_bytes: Option<u64>,
        /// Maximum decoded image memory in MiB. Minimum: 1 MiB.
        #[arg(long)]
        max_decoded_image_mb: Option<u32>,
        /// Bundle ids never to capture from, comma-separated. Empty clears it.
        #[arg(long, value_name = "IDS")]
        excluded_apps: Option<String>,
        /// Whether to advertise this device on the LAN.
        #[arg(long)]
        lan_visibility: Option<bool>,
        /// Master switch for every sync transport.
        #[arg(long)]
        sync_enabled: Option<bool>,
        /// Post a notification when something is captured in the background.
        ///
        /// The daemon records the preference; the app is what posts it, because
        /// an unbundled background process cannot.
        #[arg(long)]
        notify_on_copy: Option<bool>,
        /// Include clipboard content in capture notifications.
        #[arg(long)]
        notification_preview: Option<bool>,
        /// Play platform feedback after a successful capture or app-owned copy.
        #[arg(long)]
        sound_on_copy: Option<bool>,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum CloudAction {
    /// Only the CopyPaste app can sign in; this says where.
    #[command(hide = true)]
    SignIn {
        #[arg(long = "email", short = 'e', value_name = "EMAIL")]
        _email: Option<String>,
    },

    /// Forget the account, its tokens and the sync key on this device.
    ///
    /// Local history is untouched, and the daemon keeps the deployment it is
    /// configured with.
    SignOut,

    /// Whether cloud sync is configured, signed in, and when it last ran.
    Status,

    /// Run one cloud sync round now instead of waiting for the poll.
    Sync,
}

#[derive(Subcommand, Debug)]
pub(crate) enum SpaceAction {
    /// Show this device's space: members, cloud key and recovery.
    Status,
    /// Show a code another device enters to join this space.
    Invite,
    /// Join another device's space with the code it shows.
    Join {
        /// The code shown by `copypaste-cli space invite` on the other device.
        code: String,
        /// Where that device is listening, as `host:port`.
        #[arg(long, value_name = "HOST:PORT")]
        addr: String,
    },
    /// Confirm that the security code matches on both devices.
    Confirm,
    /// Reject the join because the security code does not match.
    Reject,
    /// Remove a device from the space on every member.
    ///
    /// Set a new sync passphrase afterwards in the CopyPaste app, so the old
    /// one no longer recovers the new cloud key.
    Remove {
        /// The pairing id, as shown by `copypaste-cli space`.
        pairing_id: String,
        /// Only the CopyPaste app can set a new sync passphrase.
        #[arg(long, hide = true)]
        new_passphrase: bool,
        /// Also end the cloud account session on every other device.
        #[arg(long)]
        sign_out_others: bool,
        /// Skip the confirmation prompt.
        #[arg(long)]
        yes: bool,
    },
    /// Leave this space.
    Leave {
        /// Skip the confirmation prompt.
        #[arg(long)]
        yes: bool,
    },
}

#[derive(Subcommand, Debug)]
pub(crate) enum PairAction {
    /// Mint a pairing code on this device, to be entered on the other one.
    ///
    /// The code is a secret — anyone who has it can pair with this device — and
    /// it is shown exactly once. It is never written to a log or stored in
    /// readable form.
    Create,

    /// Join the ceremony started on another device.
    Join {
        /// The code shown by `copypaste-cli pair create` on the other device.
        code: String,
        /// Where that device is listening, as `host:port`.
        #[arg(long, value_name = "HOST:PORT")]
        addr: String,
    },

    /// Show the current ceremony state and handshake-bound security code.
    Progress,

    /// Confirm that the security code matches the other device.
    Confirm,

    /// Reject the current ceremony because the security code does not match.
    Reject,

    /// Cancel the current ceremony or unused invitation.
    Cancel,
}

fn parse_import_source(value: &str) -> Result<ImportSource, String> {
    ImportSource::from_id(&value.to_ascii_lowercase()).ok_or_else(|| {
        let known: Vec<_> = ImportSource::ALL.iter().map(|source| source.id()).collect();
        format!("expected one of: {}", known.join(", "))
    })
}

/// Turn the `config set` flags into a patch. Absent flags are absent fields, so
/// setting one setting leaves the rest alone.
pub(crate) fn config_patch(action: &ConfigAction) -> ConfigPatch {
    let ConfigAction::Set {
        poll_interval_ms,
        history_limit,
        storage_quota_bytes,
        retention_days,
        dedup_window_secs,
        max_text_size_bytes,
        max_image_size_bytes,
        max_file_size_bytes,
        max_decoded_image_mb,
        excluded_apps,
        lan_visibility,
        sync_enabled,
        notify_on_copy,
        notification_preview,
        sound_on_copy,
    } = action
    else {
        return ConfigPatch::default();
    };
    ConfigPatch {
        private_mode: None,
        skip_secret: None,
        skip_transient: None,
        poll_interval_ms: *poll_interval_ms,
        history_limit: *history_limit,
        storage_quota_bytes: *storage_quota_bytes,
        retention_days: *retention_days,
        dedup_window_secs: *dedup_window_secs,
        max_text_size_bytes: *max_text_size_bytes,
        max_image_size_bytes: *max_image_size_bytes,
        max_file_size_bytes: *max_file_size_bytes,
        max_decoded_image_mb: *max_decoded_image_mb,
        excluded_app_bundle_ids: excluded_apps.as_ref().map(|raw| {
            raw.split(',')
                .map(str::trim)
                .filter(|id| !id.is_empty())
                .map(str::to_string)
                .collect()
        }),
        lan_visibility: *lan_visibility,
        sync_enabled: *sync_enabled,
        instant_clipboard: None,
        device_sync: None,
        notify_on_copy: *notify_on_copy,
        notification_preview: *notification_preview,
        sound_on_copy: *sound_on_copy,
        paste_queue: None,
        file_storage: None,
        file_save_folder: None,
        auto_download_files: None,
        restore_clipboard_on_start: None,
        relay_url: None,
        port_mapping: None,
        log_level: None,
        secret_unlock: None,
        app_lock: None,
    }
}

pub(crate) fn parse_cli() -> Cli {
    try_parse_cli_from(std::env::args_os()).unwrap_or_else(|error| error.exit())
}

pub(crate) fn try_parse_cli_from<I, T>(args: I) -> Result<Cli, clap::Error>
where
    I: IntoIterator<Item = T>,
    T: Into<std::ffi::OsString> + Clone,
{
    let cli = Cli::try_parse_from(args)?;
    #[cfg(windows)]
    validate_windows_shutdown_json(&cli)?;
    Ok(cli)
}

// Global flags may appear on either side of a subcommand, so validate their parsed value.
#[cfg(any(windows, test))]
fn validate_windows_shutdown_json_args(json: bool, wait_for_exit: bool) -> Result<(), clap::Error> {
    if json && wait_for_exit {
        return Err(clap::Error::raw(
            ErrorKind::ArgumentConflict,
            "--wait-for-exit cannot be used with --json",
        ));
    }
    Ok(())
}

#[cfg(windows)]
fn validate_windows_shutdown_json(cli: &Cli) -> Result<(), clap::Error> {
    let Command::Shutdown { wait_for_exit } = &cli.command else {
        return Ok(());
    };
    validate_windows_shutdown_json_args(cli.json, *wait_for_exit)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[derive(Parser)]
    #[command(name = "copypaste")]
    struct WindowsCliFixture {
        #[arg(long, global = true)]
        json: bool,
        #[command(subcommand)]
        command: WindowsFixtureCommand,
    }

    #[derive(Subcommand)]
    enum WindowsFixtureCommand {
        Shutdown {
            #[arg(long)]
            wait_for_exit: bool,
        },
    }

    /// Help, usage and errors use the one name the tool has on every
    /// desktop, even when Cargo built the file as `copypaste`.
    #[test]
    fn the_tool_names_itself_copypaste_cli() {
        use clap::CommandFactory;
        assert!(Cli::command()
            .render_usage()
            .to_string()
            .contains("copypaste-cli"));
        let error = Cli::try_parse_from(["copypaste", "nope"])
            .unwrap_err()
            .to_string();
        assert!(error.contains("copypaste-cli"), "{error}");
    }

    #[test]
    fn list_filters_become_one_history_query() {
        const DAY: i64 = 86_400_000;
        let cli = Cli::try_parse_from([
            "copypaste-cli",
            "list",
            "--type",
            "image",
            "--pinned",
            "--newer-than",
            "2d",
            "--oldest",
        ])
        .expect("filters parse");
        let Command::List { filter, .. } = cli.command else {
            panic!("expected list");
        };
        assert!(filter.is_active());
        let query = filter.query(10 * DAY);
        assert_eq!(query.content_classes, vec![ContentClass::Image]);
        assert!(query.pinned_only);
        assert_eq!(query.captured_from_ms, Some(8 * DAY));
        assert_eq!(query.sort, HistorySort::Oldest);
        assert!(!HistoryFilter::default().is_active());
        for bad in ["7", "7x", "0d", "-1h"] {
            assert!(parse_age(bad).is_err(), "{bad}");
        }
    }

    #[test]
    fn page_defaults_come_from_the_ipc_contract() {
        let Command::List { limit, .. } = Cli::try_parse_from(["copypaste", "list"])
            .expect("list parses with no flags")
            .command
        else {
            panic!("expected list");
        };
        assert_eq!(limit, DEFAULT_LIST_PAGE);

        let Command::Search { limit, .. } = Cli::try_parse_from(["copypaste", "search", "query"])
            .expect("search parses with no flags")
            .command
        else {
            panic!("expected search");
        };
        assert_eq!(limit, DEFAULT_SEARCH_PAGE);
    }

    #[test]
    fn windows_global_json_conflict_covers_every_flag_order() {
        for args in [
            ["copypaste", "--json", "shutdown", "--wait-for-exit"],
            ["copypaste", "shutdown", "--json", "--wait-for-exit"],
            ["copypaste", "shutdown", "--wait-for-exit", "--json"],
        ] {
            let fixture = WindowsCliFixture::try_parse_from(args)
                .expect("global JSON parses in either position");
            let WindowsFixtureCommand::Shutdown { wait_for_exit } = fixture.command;
            assert!(fixture.json && wait_for_exit);
            assert_eq!(
                validate_windows_shutdown_json_args(fixture.json, wait_for_exit)
                    .unwrap_err()
                    .kind(),
                ErrorKind::ArgumentConflict,
            );
        }

        let fixture = WindowsCliFixture::try_parse_from(["copypaste", "shutdown", "--json"])
            .expect("ordinary JSON shutdown remains valid");
        assert!(fixture.json);
        assert!(matches!(
            fixture.command,
            WindowsFixtureCommand::Shutdown {
                wait_for_exit: false
            }
        ));
        assert!(validate_windows_shutdown_json_args(fixture.json, false).is_ok());
    }

    #[test]
    fn config_set_maps_every_flag_to_the_patch() {
        let cli = Cli::try_parse_from([
            "copypaste",
            "config",
            "set",
            "--poll-interval-ms",
            "250",
            "--history-limit",
            "400",
            "--storage-quota-bytes",
            "52428800",
            "--retention-days",
            "30",
            "--dedup-window-secs",
            "15",
            "--max-text-size-bytes",
            "10485760",
            "--max-image-size-bytes",
            "67108864",
            "--max-file-size-bytes",
            "104857600",
            "--max-decoded-image-mb",
            "50",
            "--excluded-apps",
            "com.example.One, , org.example.Two",
            "--lan-visibility",
            "true",
            "--sync-enabled",
            "false",
            "--notify-on-copy",
            "true",
            "--sound-on-copy",
            "false",
            "--notification-preview",
            "false",
        ])
        .expect("config flags should parse");
        let Command::Config { action } = cli.command else {
            panic!("expected config command");
        };

        assert_eq!(
            config_patch(&action),
            ConfigPatch {
                private_mode: None,
                skip_secret: None,
                skip_transient: None,
                poll_interval_ms: Some(250),
                history_limit: Some(400),
                storage_quota_bytes: Some(52_428_800),
                retention_days: Some(30),
                dedup_window_secs: Some(15),
                max_text_size_bytes: Some(10_485_760),
                max_image_size_bytes: Some(67_108_864),
                max_file_size_bytes: Some(104_857_600),
                max_decoded_image_mb: Some(50),
                excluded_app_bundle_ids: Some(vec![
                    "com.example.One".to_string(),
                    "org.example.Two".to_string(),
                ]),
                lan_visibility: Some(true),
                sync_enabled: Some(false),
                instant_clipboard: None,
                device_sync: None,
                notify_on_copy: Some(true),
                notification_preview: Some(false),
                sound_on_copy: Some(false),
                paste_queue: None,
                file_storage: None,
                file_save_folder: None,
                auto_download_files: None,
                restore_clipboard_on_start: None,
                relay_url: None,
                port_mapping: None,
                log_level: None,
                secret_unlock: None,
                app_lock: None,
            }
        );
    }
}
