//! Selection values too large for one X11 request, sent in parts: the INCR
//! protocol of ICCCM section 2.7.2.

use std::os::fd::{AsRawFd, BorrowedFd};
use std::sync::{Arc, Mutex, MutexGuard};
use std::thread;
use std::time::{Duration, Instant};

use rustix::event::{poll, PollFd, PollFlags, Timespec};
use x11rb::connection::{Connection, RequestConnection};
use x11rb::protocol::xproto::{
    Atom, ChangeWindowAttributesAux, ConnectionExt as _, EventMask, PropMode, Property,
    SelectionNotifyEvent, SelectionRequestEvent, SELECTION_NOTIFY_EVENT,
};
use x11rb::protocol::Event;
use x11rb::rust_connection::RustConnection;
use x11rb::wrapper::ConnectionExt as _;

/// How long a reader of our clipboard may pause before it is given up.
pub(super) const STALL_TIMEOUT: Duration = Duration::from_secs(5);
/// The most one large value may take while its reader keeps reading.
pub(super) const SEND_LIMIT: Duration = Duration::from_secs(120);
/// Room for the fields of a ChangeProperty request beside its data.
const REQUEST_FIELDS: usize = 64;
/// Readers served in parts at once. They share one copy of the value.
const MAX_READERS: usize = 8;
static READERS: Mutex<Vec<Reader>> = Mutex::new(Vec::new());

/// A transfer in progress. `ended` is held while a part is written, so nothing
/// follows once it is set.
struct Reader {
    window: u32,
    property: Atom,
    ended: Arc<Mutex<bool>>,
}

/// Takes its reader off the list when the transfer is over.
struct Admitted(Arc<Mutex<bool>>);

impl Drop for Admitted {
    fn drop(&mut self) {
        locked(&READERS).retain(|reader| !Arc::ptr_eq(&reader.ended, &self.0));
    }
}

fn admit(window: u32, property: Atom) -> Option<Admitted> {
    let mut readers = locked(&READERS);
    (readers.len() < MAX_READERS).then(|| {
        let ended = Arc::default();
        readers.push(Reader {
            window,
            property,
            ended: Arc::clone(&ended),
        });
        Admitted(ended)
    })
}

/// A requestor that gave up waiting asks again on the same property. The old
/// transfer must not write into the new answer.
pub(super) fn end_previous(window: u32, property: Atom) {
    for reader in locked(&READERS).iter() {
        if (reader.window, reader.property) == (window, property) {
            *locked(&reader.ended) = true;
        }
    }
}

fn locked<T>(mutex: &Mutex<T>) -> MutexGuard<'_, T> {
    mutex.lock().unwrap_or_else(|held| held.into_inner())
}

pub(super) fn fits_one_request(c: &RustConnection, bytes: &[u8]) -> bool {
    bytes.len() <= part_bytes(c)
}

/// The largest part, as each one waits for its turn on a busy server and
/// Firefox allows a paste one second in all.
fn part_bytes(c: &RustConnection) -> usize {
    c.maximum_request_bytes() - REQUEST_FIELDS
}

/// Tell the requestor where its value is; property 0 refuses the request.
pub(super) fn answer(c: &RustConnection, request: SelectionRequestEvent, property: Atom) {
    let response = SelectionNotifyEvent {
        response_type: SELECTION_NOTIFY_EVENT,
        sequence: 0,
        time: request.time,
        requestor: request.requestor,
        selection: request.selection,
        target: request.target,
        property,
    };
    let _ = c.send_event(false, request.requestor, EventMask::NO_EVENT, response);
    let _ = c.flush();
}

/// Answer `request` with `bytes` in parts, from a thread with its own
/// connection, so a slow reader holds up nobody else. False when it could not
/// start; nothing was answered then.
pub(super) fn send(
    request: SelectionRequestEvent,
    property: Atom,
    incr: Atom,
    bytes: Arc<Vec<u8>>,
) -> bool {
    let Some(reader) = admit(request.requestor, property) else {
        return false;
    };
    let Some(connection) = announce(request, property, incr, bytes.len()) else {
        return false;
    };
    thread::Builder::new()
        .name("copypaste-x11-send".into())
        .spawn(move || {
            answer(&connection, request, property);
            if send_parts(&connection, request, property, &bytes, &reader.0).is_none() {
                tracing::debug!("a large clipboard value was not read to its end");
            }
        })
        .is_ok()
}

/// The property must be watched before the requestor learns of it.
fn announce(
    request: SelectionRequestEvent,
    property: Atom,
    incr: Atom,
    size: usize,
) -> Option<RustConnection> {
    let (c, _) = x11rb::connect(None).ok()?;
    let events = EventMask::PROPERTY_CHANGE | EventMask::STRUCTURE_NOTIFY;
    c.change_window_attributes(
        request.requestor,
        &ChangeWindowAttributesAux::new().event_mask(events),
    )
    .ok()?
    .check()
    .ok()?;
    let size = u32::try_from(size).unwrap_or(u32::MAX);
    c.change_property32(
        PropMode::REPLACE,
        request.requestor,
        property,
        incr,
        &[size],
    )
    .ok()?
    .check()
    .ok()?;
    Some(c)
}

fn send_parts(
    c: &RustConnection,
    request: SelectionRequestEvent,
    property: Atom,
    bytes: &[u8],
    ended: &Mutex<bool>,
) -> Option<()> {
    let end = Instant::now() + SEND_LIMIT;
    // A part of no bytes ends the value.
    for part in bytes.chunks(part_bytes(c)).chain([[].as_slice()]) {
        wait_until_taken(c, request.requestor, property, end)?;
        let ended = locked(ended);
        if *ended {
            return None;
        }
        // Checked, so the server has the part before the lock is released.
        c.change_property8(
            PropMode::REPLACE,
            request.requestor,
            property,
            request.target,
            part,
        )
        .ok()?
        .check()
        .ok()?;
    }
    Some(())
}

/// The requestor deletes the property to ask for the next part.
fn wait_until_taken(
    c: &RustConnection,
    requestor: u32,
    property: Atom,
    end: Instant,
) -> Option<()> {
    let deadline = (Instant::now() + STALL_TIMEOUT).min(end);
    loop {
        while let Some(event) = c.poll_for_event().ok()? {
            match event {
                Event::PropertyNotify(e)
                    if e.window == requestor
                        && e.atom == property
                        && e.state == Property::DELETE =>
                {
                    return Some(());
                }
                Event::DestroyNotify(e) if e.window == requestor => return None,
                _ => {}
            }
        }
        let remaining = deadline.checked_duration_since(Instant::now())?;
        let timeout = Timespec::try_from(remaining).ok()?;
        // SAFETY: the connection keeps its socket open for this borrow.
        let socket = unsafe { BorrowedFd::borrow_raw(c.stream().as_raw_fd()) };
        match poll(
            &mut [PollFd::from_borrowed_fd(socket, PollFlags::IN)],
            Some(&timeout),
        ) {
            Ok(_) | Err(rustix::io::Errno::INTR) => {}
            Err(_) => return None,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::super::{Atoms, X11Clipboard};
    use super::*;
    use crate::clipboard::{ClipboardSource, WriteOptions};
    use x11rb::protocol::xproto::{AtomEnum, CreateWindowAux, WindowClass};

    /// A requestor that reads the clipboard on one window and property.
    struct Requestor {
        c: RustConnection,
        window: u32,
        property: Atom,
        atoms: Atoms,
        deadline: Instant,
    }

    impl Requestor {
        fn new() -> Self {
            let (c, screen) = x11rb::connect(None).expect("fixture X server");
            let window = c.generate_id().expect("window id");
            let root = c.setup().roots[screen].root;
            let (kind, events) = (WindowClass::INPUT_ONLY, EventMask::PROPERTY_CHANGE);
            let aux = CreateWindowAux::new().event_mask(events);
            c.create_window(0, window, root, 0, 0, 1, 1, 0, kind, 0, &aux)
                .expect("create window");
            let property = c
                .intern_atom(false, b"COPYPASTE_TEST_PROPERTY")
                .expect("intern")
                .reply()
                .expect("atom")
                .atom;
            Self {
                window,
                property,
                atoms: Atoms::intern(&c).expect("atoms"),
                c,
                deadline: Instant::now() + Duration::from_secs(20),
            }
        }

        fn wait(&self, wanted: impl Fn(&Event) -> bool) {
            while !self
                .c
                .poll_for_event()
                .expect("event")
                .is_some_and(|event| wanted(&event))
            {
                assert!(Instant::now() < self.deadline, "no answer");
                thread::sleep(Duration::from_micros(200));
            }
        }

        /// The type and bytes of the property, which is deleted.
        fn take(&self) -> (Atom, Vec<u8>) {
            let (window, property) = (self.window, self.property);
            let reply = self
                .c
                .get_property(true, window, property, AtomEnum::ANY, 0, u32::MAX / 4)
                .expect("get property")
                .reply()
                .expect("property");
            (reply.type_, reply.value)
        }

        fn ask(&self, target: Atom) {
            let (window, property) = (self.window, self.property);
            self.c
                .convert_selection(window, self.atoms.clipboard, target, property, 0u32)
                .expect("convert");
            self.c.flush().expect("flush");
            self.wait(|event| matches!(event, Event::SelectionNotify(e) if e.property == property));
            assert_eq!(self.take().0, self.atoms.incr, "sent in parts");
        }

        fn part(&self) -> Vec<u8> {
            loop {
                self.wait(|event| {
                    matches!(event, Event::PropertyNotify(e) if e.state == Property::NEW_VALUE)
                });
                let (kind, bytes) = self.take();
                if kind != 0 {
                    return bytes;
                }
            }
        }
    }

    #[test]
    fn live_x11_fixture_serves_an_image_larger_than_one_request() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let requestor = Requestor::new();
        let image: Vec<u8> = (0..part_bytes(&requestor.c) * 5 / 2)
            .map(|index| (index % 251) as u8)
            .collect();
        let mut writer =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let kind = copypaste_ipc::content_type::IMAGE_PNG;
        writer
            .set_binary_contents("", kind, &image, None, WriteOptions::default())
            .expect("write the image");
        let target = requestor.atoms.native("image/png").expect("PNG atom");

        // A first read that is given up must not disturb the second one.
        requestor.ask(target);
        assert!(image.starts_with(&requestor.part()));
        requestor.ask(target);
        let mut received = Vec::new();
        loop {
            let part = requestor.part();
            if part.is_empty() {
                break;
            }
            received.extend(part);
        }
        assert!(received == image, "the image arrived damaged");
    }
}
