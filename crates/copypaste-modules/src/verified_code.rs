//! Native code reaches the loader as the bytes that passed verification. The
//! loader never looks the package path up again, so a file another process
//! puts there after the check is not what gets mapped.
use crate::{package, ModuleError};
use copypaste_module_sdk::ModuleFile;
use std::{
    fs::File,
    path::{Path, PathBuf},
};

/// Linux and Android: the loader opens this descriptor by its procfs name.
/// Windows: the handle admits only readers, so the file cannot be written,
/// replaced or renamed until the load returns.
#[cfg(any(target_os = "linux", target_os = "android", windows))]
type Source = File;
/// Elsewhere: a private copy of the checked stream, removed on drop.
#[cfg(not(any(target_os = "linux", target_os = "android", windows)))]
type Source = tempfile::TempDir;

/// An installed code file checked against its signed inventory entry.
pub(crate) struct VerifiedCode {
    path: PathBuf,
    _source: Source,
}

impl VerifiedCode {
    pub(crate) fn open(directory: &Path, inventory: &ModuleFile) -> Result<Self, ModuleError> {
        package::regular_path(directory, &inventory.path)?;
        let installed = directory.join(&inventory.path);
        let mut file = open_for_loading(&installed)?;
        #[cfg(any(target_os = "linux", target_os = "android", windows))]
        {
            package::verify_installed(&mut file, &mut std::io::sink(), inventory)?;
            #[cfg(windows)]
            let path = installed;
            #[cfg(not(windows))]
            let path = PathBuf::from(format!(
                "/proc/self/fd/{}",
                std::os::fd::AsRawFd::as_raw_fd(&file)
            ));
            Ok(Self {
                path,
                _source: file,
            })
        }
        #[cfg(not(any(target_os = "linux", target_os = "android", windows)))]
        {
            use std::{
                os::unix::fs::PermissionsExt,
                sync::atomic::{AtomicU64, Ordering},
            };
            // The loader finds loaded code by path, so no path is reused.
            static COPIES: AtomicU64 = AtomicU64::new(0);
            let copy = tempfile::Builder::new()
                .prefix(&format!(
                    "copypaste-module-{}-",
                    COPIES.fetch_add(1, Ordering::Relaxed)
                ))
                .permissions(std::fs::Permissions::from_mode(0o700))
                .tempdir()?;
            let path = copy
                .path()
                .join(installed.file_name().ok_or(ModuleError::Load)?);
            let mut target = copypaste_fs::create_private(&path)?;
            package::verify_installed(&mut file, &mut target, inventory)?;
            Ok(Self {
                path,
                _source: copy,
            })
        }
    }

    /// What the loader opens instead of the package path.
    pub(crate) fn path(&self) -> &Path {
        &self.path
    }

    /// The descriptor the loader records the library under.
    #[cfg(any(target_os = "linux", target_os = "android"))]
    pub(crate) fn into_descriptor(self) -> File {
        self._source
    }
}

#[cfg(windows)]
fn open_for_loading(path: &Path) -> std::io::Result<File> {
    use std::os::windows::fs::OpenOptionsExt;
    const FILE_SHARE_READ: u32 = 0x1;
    std::fs::OpenOptions::new()
        .read(true)
        .share_mode(FILE_SHARE_READ)
        .open(path)
}

/// Standard library opens are already close-on-exec.
#[cfg(not(windows))]
fn open_for_loading(path: &Path) -> std::io::Result<File> {
    File::open(path)
}

#[cfg(test)]
mod tests {
    use super::*;
    use sha2::{Digest, Sha256};

    #[test]
    fn replacing_the_package_file_after_verification_does_not_change_the_loaded_bytes() {
        let directory = tempfile::tempdir().unwrap();
        std::fs::create_dir(directory.path().join("bin")).unwrap();
        let installed = directory.path().join("bin/module");
        std::fs::write(&installed, b"verified code").unwrap();
        let inventory = ModuleFile {
            path: "bin/module".into(),
            sha256: hex::encode(Sha256::digest(b"verified code")),
            size_bytes: 13,
        };
        let code = VerifiedCode::open(directory.path(), &inventory).unwrap();

        let replacement = directory.path().join("bin/replacement");
        std::fs::write(&replacement, b"swapped code!").unwrap();
        // Windows refuses the swap while the verified handle is open.
        let _ = std::fs::rename(&replacement, &installed);
        assert_eq!(std::fs::read(code.path()).unwrap(), b"verified code");
    }
}
