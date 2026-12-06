//! Where things live on disk.
//!
//! One resolver per path, in one place; duplicating the socket path across
//! files and its own module doc admitted it.

use std::ffi::OsString;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};

const SOCKET_ENV: &str = "COPYPASTE_SOCKET";
const DATA_DIR_ENV: &str = "COPYPASTE_DATA_DIR";

static ENVIRONMENT_HONOURED: AtomicBool = AtomicBool::new(false);

/// Lets `COPYPASTE_SOCKET` and `COPYPASTE_DATA_DIR` relocate this process's
/// endpoint and storage; debug builds always honour them. A release binary
/// opts in only where that is the point: the daemon takes its endpoint from
/// the app that starts it, and the CLI is pointed at an app's daemon or an
/// isolated instance. The app never opts in, so its environment cannot
/// redirect where it keeps history.
pub fn honour_environment() {
    ENVIRONMENT_HONOURED.store(true, Ordering::Relaxed);
}

fn environment(name: &str) -> Option<OsString> {
    if cfg!(debug_assertions) || ENVIRONMENT_HONOURED.load(Ordering::Relaxed) {
        std::env::var_os(name)
    } else {
        None
    }
}

/// Where the daemon socket lives.
///
/// One definition, used by the daemon and the CLI; duplicating it in
/// three places and the module doc admitted it.
pub fn socket_path() -> PathBuf {
    socket_path_for_data_dir(None)
}

/// Resolve the daemon socket while optionally relocating its default directory.
///
/// `COPYPASTE_SOCKET`, where honoured (see [`honour_environment`]), is the
/// canonical explicit override and therefore wins
/// over `data_dir`. Its value is an OS string and is used verbatim, including
/// an empty value; validation remains the operating system's so resolving a
/// not-yet-created socket never needs to touch the filesystem.
pub fn socket_path_for_data_dir(relocated_data_dir: Option<&Path>) -> PathBuf {
    environment(SOCKET_ENV).map_or_else(
        || {
            relocated_data_dir
                .map(Path::to_path_buf)
                .unwrap_or_else(data_dir)
                .join("daemon.sock")
        },
        PathBuf::from,
    )
}

/// The app's support folder under the platform data directory, as
/// path_provider derives it from the macOS bundle id, the Windows company and
/// product names, and the Linux application id.
#[cfg(target_os = "macos")]
const APP_SUPPORT: &[&str] = &["com.copypaste.app"];
#[cfg(windows)]
const APP_SUPPORT: &[&str] = &["com.copypaste", "CopyPaste"];
#[cfg(target_os = "linux")]
const APP_SUPPORT: &[&str] = &["com.copypaste.CopyPaste"];

/// The data directory the release desktop app gives its daemon, canonical as
/// the app passes it. `None` until the app has created it.
pub fn app_data_dir() -> Option<PathBuf> {
    #[cfg(any(target_os = "macos", windows, target_os = "linux"))]
    {
        let mut dir = directories::BaseDirs::new()?.data_dir().to_path_buf();
        dir.extend(APP_SUPPORT);
        std::fs::canonicalize(dir.join("runtime")).ok()
    }
    #[cfg(not(any(target_os = "macos", windows, target_os = "linux")))]
    {
        None
    }
}

/// The endpoint of the daemon the desktop app starts for `data_dir`.
///
/// A macOS application-support path can exceed the Unix socket pathname
/// limit, so the endpoint lives in the user's temporary directory under a
/// digest of the data directory, which keeps a released daemon discoverable.
/// `None` when even that path is too long.
pub fn app_socket_path(data_dir: &Path) -> Option<PathBuf> {
    #[cfg(unix)]
    {
        use sha2::{Digest as _, Sha256};
        use std::os::unix::ffi::OsStrExt;

        // Linux's temp dir is the shared /tmp; macOS's is already per-user.
        #[cfg(target_os = "linux")]
        let dir = std::env::var_os("XDG_RUNTIME_DIR")
            .map(PathBuf::from)
            .unwrap_or_else(|| data_dir.to_path_buf());
        #[cfg(not(target_os = "linux"))]
        let dir = std::env::temp_dir();
        let digest = Sha256::digest(data_dir.as_os_str().as_bytes());
        let path = dir.join(format!("cp-{}.sock", hex::encode(&digest[..8])));
        (path.as_os_str().as_bytes().len() < 104).then_some(path)
    }
    #[cfg(not(unix))]
    {
        Some(data_dir.join("daemon.sock"))
    }
}

/// Endpoints a client tries in order: `COPYPASTE_SOCKET` alone when it is
/// set; otherwise the desktop app's daemon, then a daemon started on its own.
pub fn client_socket_paths() -> Vec<PathBuf> {
    if std::env::var_os(SOCKET_ENV).is_some() {
        return vec![socket_path()];
    }
    app_data_dir()
        .and_then(|dir| app_socket_path(&dir))
        .into_iter()
        .chain([socket_path()])
        .collect()
}

/// Database filename for this release line.
pub fn database_path() -> PathBuf {
    data_dir().join("copypaste-v2.db")
}

/// Where persistent state lives.
///
/// `COPYPASTE_DATA_DIR` relocates the complete storage identity for an
/// inherited process tree. It is independent of `COPYPASTE_SOCKET`: a pipe is
/// an endpoint, not the identity of the database, key, peer store, or logs.
pub fn data_dir() -> PathBuf {
    environment(DATA_DIR_ENV).map_or_else(
        || {
            directories::ProjectDirs::from("com", "copypaste", "CopyPaste")
                .map(|d| d.data_dir().to_path_buf())
                .unwrap_or_else(|| PathBuf::from(".copypaste"))
        },
        PathBuf::from,
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::ffi::OsStr;
    #[cfg(unix)]
    use std::ffi::OsString;
    #[cfg(unix)]
    use std::os::unix::ffi::OsStringExt;
    use std::process::Command;

    const CHILD_CASE: &str = "COPYPASTE_PATH_TEST_CASE";
    const TEST_NAME: &str = "paths::tests::socket_environment_precedence_is_process_isolated";
    const DATA_CHILD_CASE: &str = "COPYPASTE_DATA_PATH_TEST_CASE";
    const DATA_TEST_NAME: &str = "paths::tests::data_directory_environment_is_process_isolated";

    fn run_case(case: &str, socket: Option<&OsStr>) {
        let mut child = Command::new(std::env::current_exe().expect("current test binary"));
        child
            .args(["--exact", TEST_NAME])
            .env(CHILD_CASE, case)
            .env_remove(SOCKET_ENV);
        if let Some(socket) = socket {
            child.env(SOCKET_ENV, socket);
        }
        assert!(child.status().expect("run isolated path test").success());
    }

    #[test]
    fn socket_environment_precedence_is_process_isolated() {
        if let Some(case) = std::env::var_os(CHILD_CASE) {
            let isolated = Path::new("/isolated/copypaste");
            match case.to_str().expect("ASCII test case") {
                "override" => assert_eq!(
                    socket_path_for_data_dir(Some(isolated)),
                    Path::new("/explicit/copypaste.sock")
                ),
                "empty" => assert_eq!(socket_path_for_data_dir(Some(isolated)), PathBuf::new()),
                "data-dir" => assert_eq!(
                    socket_path_for_data_dir(Some(isolated)),
                    isolated.join("daemon.sock")
                ),
                "default" => assert_eq!(socket_path(), data_dir().join("daemon.sock")),
                #[cfg(unix)]
                "non-utf8" => assert_eq!(
                    socket_path(),
                    PathBuf::from(OsString::from_vec(b"/tmp/copypaste-\xff.sock".to_vec()))
                ),
                other => panic!("unknown child case: {other}"),
            }
            return;
        }

        for (case, socket) in [
            ("override", Some(OsStr::new("/explicit/copypaste.sock"))),
            ("empty", Some(OsStr::new(""))),
            ("data-dir", None),
            ("default", None),
        ] {
            run_case(case, socket);
        }
        #[cfg(unix)]
        {
            let non_utf8 = OsString::from_vec(b"/tmp/copypaste-\xff.sock".to_vec());
            run_case("non-utf8", Some(&non_utf8));
        }
    }

    /// The app folder is copied from the app's own metadata, so a rename
    /// there must fail here rather than strand the command line.
    #[test]
    fn app_support_folder_matches_the_app_metadata() {
        let app = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../apps/copypaste_flutter");
        let read = |file: &str| std::fs::read_to_string(app.join(file)).expect("app metadata");
        #[cfg(target_os = "macos")]
        assert!(read("macos/Runner/Configs/AppInfo.xcconfig")
            .contains(&format!("PRODUCT_BUNDLE_IDENTIFIER = {}\n", APP_SUPPORT[0])));
        #[cfg(windows)]
        {
            let resource = read("windows/runner/Runner.rc");
            assert!(resource.contains(&format!("\"CompanyName\", \"{}\"", APP_SUPPORT[0])));
            assert!(resource.contains(&format!("\"ProductName\", \"{}\"", APP_SUPPORT[1])));
        }
        #[cfg(target_os = "linux")]
        assert!(read("linux/CMakeLists.txt")
            .contains(&format!("set(APPLICATION_ID \"{}\")", APP_SUPPORT[0])));
        let _ = read;
    }

    #[test]
    fn data_directory_environment_is_process_isolated() {
        if let Some(case) = std::env::var_os(DATA_CHILD_CASE) {
            match case.to_str().expect("ASCII test case") {
                "override" => {
                    let explicit = Path::new("/explicit/copypaste-data");
                    assert_eq!(data_dir(), explicit);
                    assert_eq!(database_path(), explicit.join("copypaste-v2.db"));
                }
                #[cfg(windows)]
                "appdata-only" => {
                    let fake = PathBuf::from(std::env::var_os("APPDATA").expect("APPDATA"));
                    assert!(
                        !data_dir().starts_with(&fake),
                        "directories 5 resolves FOLDERID_RoamingAppData, not APPDATA"
                    );
                }
                other => panic!("unknown child case: {other}"),
            }
            return;
        }

        let mut override_child =
            Command::new(std::env::current_exe().expect("current test binary"));
        override_child
            .args(["--exact", DATA_TEST_NAME])
            .env(DATA_CHILD_CASE, "override")
            .env(DATA_DIR_ENV, "/explicit/copypaste-data");
        assert!(override_child
            .status()
            .expect("run data path test")
            .success());

        #[cfg(windows)]
        {
            let fake_appdata = tempfile::tempdir().expect("temporary APPDATA");
            let mut appdata_child =
                Command::new(std::env::current_exe().expect("current test binary"));
            appdata_child
                .args(["--exact", DATA_TEST_NAME])
                .env(DATA_CHILD_CASE, "appdata-only")
                .env_remove(DATA_DIR_ENV)
                .env("APPDATA", fake_appdata.path());
            assert!(appdata_child.status().expect("run APPDATA test").success());
        }
    }
}
