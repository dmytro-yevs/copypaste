//! Select the measured glibc malloc policy before any thread starts.
//!
//! glibc gives each contending thread an arena and, once a large block has
//! been freed, serves later large blocks from those arenas instead of mapping
//! them. A burst of image captures then leaves freed pages spread over the
//! arenas of blocking threads that have since exited.

use std::ffi::c_int;

// glibc <malloc.h>.
const M_TRIM_THRESHOLD: c_int = -1;
const M_MMAP_THRESHOLD: c_int = -3;
const M_ARENA_MAX: c_int = -8;

/// Reactor and blocking threads allocate little at once; two arenas hold it.
const ARENAS: c_int = 2;
/// Blocks this large are mapped and returned to the kernel when freed.
/// Setting the threshold also stops glibc from raising it on its own.
const MAPPED_FROM_BYTES: c_int = 256 * 1024;
/// Free memory above this at the top of the main heap is returned.
const TRIM_ABOVE_BYTES: c_int = 1024 * 1024;

pub(super) fn configure_before_runtime() {
    extern "C" {
        fn mallopt(option: c_int, value: c_int) -> c_int;
    }
    // SAFETY: glibc exports this signature; the process is single-threaded
    // here, and a refused option leaves the default policy in place.
    unsafe {
        mallopt(M_ARENA_MAX, ARENAS);
        mallopt(M_MMAP_THRESHOLD, MAPPED_FROM_BYTES);
        mallopt(M_TRIM_THRESHOLD, TRIM_ABOVE_BYTES);
    }
}

/// Walks every arena and returns free pages inside it, not only its top.
pub(super) fn release_freed() {
    extern "C" {
        fn malloc_trim(pad: usize) -> c_int;
    }
    // SAFETY: glibc exports this signature and takes its own arena locks.
    unsafe {
        malloc_trim(0);
    }
}
