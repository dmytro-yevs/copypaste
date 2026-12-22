//! Passphrase-sealed streams for files that leave a device.
//!
//! A sealed file is a fixed header (an 8-byte format magic, the Argon2id salt
//! and the STREAM nonce) followed by XChaCha20-Poly1305 STREAM chunks of
//! 64 KiB, every chunk authenticating the header. The magic names the format
//! and its last byte the sealing version, which fixes the key derivation cost
//! in [`Format`]. Both directions stream, so neither the file nor the whole
//! plaintext is held in memory. Errors carry no content.

use std::io::{self, Read, Write};

use argon2::{Algorithm, Argon2, Params, Version};
use chacha20poly1305::aead::generic_array::GenericArray;
use chacha20poly1305::aead::stream::{DecryptorBE32, EncryptorBE32};
use chacha20poly1305::aead::Payload;
use chacha20poly1305::{Key, KeyInit, XChaCha20Poly1305};
use rand::{rngs::OsRng, Rng};
use zeroize::Zeroizing;

pub const SALT_LEN: usize = 16;
const MAGIC_LEN: usize = 8;
const NONCE_LEN: usize = 19;
pub const HEADER_LEN: usize = MAGIC_LEN + SALT_LEN + NONCE_LEN;
pub const CHUNK: usize = 64 * 1024;
pub const TAG_LEN: usize = 16;

/// One sealed file format: its magic and the cost of deriving its key.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Format {
    pub magic: [u8; MAGIC_LEN],
    pub memory_kib: u32,
    pub passes: u32,
    /// Counted in characters, so a short passphrase in any script is judged alike.
    pub min_passphrase_chars: usize,
}

impl Format {
    /// Whether a file starting with `prefix` is sealed in this format.
    #[must_use]
    pub fn is_sealed(&self, prefix: &[u8]) -> bool {
        prefix.starts_with(&self.magic)
    }

    /// # Errors
    ///
    /// [`SealError::WeakPassphrase`] below the format's minimum length.
    pub fn check_passphrase(&self, passphrase: &str) -> Result<(), SealError> {
        if passphrase.chars().count() < self.min_passphrase_chars {
            return Err(SealError::WeakPassphrase);
        }
        Ok(())
    }

    /// The most a sealed file adds over `plain` bytes of content.
    #[must_use]
    pub const fn overhead(plain: u64) -> u64 {
        (HEADER_LEN as u64) + (TAG_LEN as u64) * (plain / CHUNK as u64 + 1)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SealError {
    /// The cause is not kept: messages never name paths.
    Io,
    WeakPassphrase,
    /// The first chunk did not open: the passphrase is not this file's.
    WrongPassphrase,
    /// A later chunk did not open, or the file was cut short.
    Damaged,
    /// The file does not start with the format's header.
    Malformed,
}

impl From<io::Error> for SealError {
    fn from(_: io::Error) -> Self {
        Self::Io
    }
}

/// A key derived from a passphrase and the salt it was derived with. Kept so
/// unattended writes can seal without the passphrase or another derivation.
pub struct SealKey {
    salt: [u8; SALT_LEN],
    key: Zeroizing<[u8; 32]>,
}

impl SealKey {
    /// Derive a key under a fresh random salt.
    ///
    /// # Errors
    ///
    /// [`SealError::WeakPassphrase`] when the passphrase is too short.
    pub fn generate(format: &Format, passphrase: &str) -> Result<Self, SealError> {
        format.check_passphrase(passphrase)?;
        Self::derive(format, passphrase, OsRng.gen())
    }

    /// # Errors
    ///
    /// [`SealError::WeakPassphrase`] when the derivation parameters are refused.
    pub fn derive(
        format: &Format,
        passphrase: &str,
        salt: [u8; SALT_LEN],
    ) -> Result<Self, SealError> {
        let params = Params::new(format.memory_kib, format.passes, 1, Some(32))
            .map_err(|_| SealError::WeakPassphrase)?;
        let mut key = Zeroizing::new([0_u8; 32]);
        Argon2::new(Algorithm::Argon2id, Version::V0x13, params)
            .hash_password_into(passphrase.as_bytes(), &salt, key.as_mut())
            .map_err(|_| SealError::WeakPassphrase)?;
        Ok(Self { salt, key })
    }

    /// Rebuild a key stored by [`Self::salt`] and [`Self::secret`].
    #[must_use]
    pub fn from_parts(salt: [u8; SALT_LEN], key: [u8; 32]) -> Self {
        Self {
            salt,
            key: Zeroizing::new(key),
        }
    }

    #[must_use]
    pub fn salt(&self) -> [u8; SALT_LEN] {
        self.salt
    }

    #[must_use]
    pub fn secret(&self) -> &[u8; 32] {
        &self.key
    }

    fn cipher(&self) -> XChaCha20Poly1305 {
        XChaCha20Poly1305::new(Key::from_slice(self.key.as_slice()))
    }
}

fn sealing_failed() -> io::Error {
    io::Error::other("sealed chunk could not be written")
}

/// Seals everything written to it. A full chunk is held back until more
/// arrives, so [`SealWriter::finish`] always has a last chunk to mark.
pub struct SealWriter<W: Write> {
    inner: W,
    stream: Option<EncryptorBE32<XChaCha20Poly1305>>,
    header: [u8; HEADER_LEN],
    pending: Zeroizing<Vec<u8>>,
}

impl<W: Write> SealWriter<W> {
    /// # Errors
    ///
    /// [`SealError::WeakPassphrase`] or a write failure of the header.
    pub fn new(inner: W, format: &Format, passphrase: &str) -> Result<Self, SealError> {
        Self::with_key(inner, format, &SealKey::generate(format, passphrase)?)
    }

    /// Seal under an already derived key; each file still gets its own nonce.
    ///
    /// # Errors
    ///
    /// A write failure of the header.
    pub fn with_key(mut inner: W, format: &Format, key: &SealKey) -> Result<Self, SealError> {
        let nonce: [u8; NONCE_LEN] = OsRng.gen();
        let mut header = [0_u8; HEADER_LEN];
        header[..MAGIC_LEN].copy_from_slice(&format.magic);
        header[MAGIC_LEN..MAGIC_LEN + SALT_LEN].copy_from_slice(&key.salt);
        header[HEADER_LEN - NONCE_LEN..].copy_from_slice(&nonce);
        let stream = EncryptorBE32::from_aead(key.cipher(), GenericArray::from_slice(&nonce));
        inner.write_all(&header)?;
        Ok(Self {
            inner,
            stream: Some(stream),
            header,
            pending: Zeroizing::new(Vec::with_capacity(CHUNK + 1)),
        })
    }

    fn seal_full_chunks(&mut self) -> io::Result<()> {
        while self.pending.len() > CHUNK {
            let stream = self.stream.as_mut().ok_or_else(sealing_failed)?;
            let sealed = stream
                .encrypt_next(Payload {
                    msg: &self.pending[..CHUNK],
                    aad: &self.header,
                })
                .map_err(|_| sealing_failed())?;
            self.inner.write_all(&sealed)?;
            self.pending.drain(..CHUNK);
        }
        Ok(())
    }

    /// Seal the last chunk and hand the destination back.
    ///
    /// # Errors
    ///
    /// The write or flush of the last chunk failed.
    pub fn finish(mut self) -> io::Result<W> {
        let stream = self.stream.take().ok_or_else(sealing_failed)?;
        let sealed = stream
            .encrypt_last(Payload {
                msg: &self.pending,
                aad: &self.header,
            })
            .map_err(|_| sealing_failed())?;
        self.inner.write_all(&sealed)?;
        self.inner.flush()?;
        Ok(self.inner)
    }
}

impl<W: Write> Write for SealWriter<W> {
    /// Takes at most one chunk at a time, so the buffer never reallocates and
    /// leaves no unzeroed plaintext behind.
    fn write(&mut self, bytes: &[u8]) -> io::Result<usize> {
        let mut rest = bytes;
        while !rest.is_empty() {
            self.seal_full_chunks()?;
            let room = CHUNK + 1 - self.pending.len();
            let (now, later) = rest.split_at(room.min(rest.len()));
            self.pending.extend_from_slice(now);
            rest = later;
        }
        self.seal_full_chunks()?;
        Ok(bytes.len())
    }

    fn flush(&mut self) -> io::Result<()> {
        Ok(())
    }
}

/// Opens a sealed file chunk by chunk. A failure is kept in [`Self::failure`],
/// as a parser above it only sees an I/O error.
pub struct OpenReader<R: Read> {
    inner: R,
    stream: Option<DecryptorBE32<XChaCha20Poly1305>>,
    header: [u8; HEADER_LEN],
    plain: Zeroizing<Vec<u8>>,
    served: usize,
    lookahead: Option<u8>,
    opened_any: bool,
    failure: Option<SealError>,
}

impl<R: Read> OpenReader<R> {
    /// Read the header and derive the key; no chunk is opened yet.
    ///
    /// # Errors
    ///
    /// [`SealError::Malformed`] for another format, [`SealError::Damaged`]
    /// for a file shorter than its header.
    pub fn new(mut inner: R, format: &Format, passphrase: &str) -> Result<Self, SealError> {
        let mut read = Vec::with_capacity(HEADER_LEN);
        (&mut inner)
            .take(HEADER_LEN as u64)
            .read_to_end(&mut read)
            .map_err(|_| SealError::Damaged)?;
        let header: [u8; HEADER_LEN] = read.try_into().map_err(|_| SealError::Damaged)?;
        if !format.is_sealed(&header) {
            return Err(SealError::Malformed);
        }
        let mut salt = [0_u8; SALT_LEN];
        salt.copy_from_slice(&header[MAGIC_LEN..MAGIC_LEN + SALT_LEN]);
        let key = SealKey::derive(format, passphrase, salt)?;
        let stream = DecryptorBE32::from_aead(
            key.cipher(),
            GenericArray::from_slice(&header[HEADER_LEN - NONCE_LEN..]),
        );
        Ok(Self {
            inner,
            stream: Some(stream),
            header,
            plain: Zeroizing::new(Vec::new()),
            served: 0,
            lookahead: None,
            opened_any: false,
            failure: None,
        })
    }

    /// Why the stream stopped, once a read has failed.
    pub fn failure(&mut self) -> Option<SealError> {
        self.failure.take()
    }

    fn fail(&mut self) -> io::Error {
        self.failure = Some(if self.opened_any {
            SealError::Damaged
        } else {
            SealError::WrongPassphrase
        });
        io::Error::new(
            io::ErrorKind::InvalidData,
            "sealed chunk could not be opened",
        )
    }

    /// Reads one sealed chunk and whether the file ends after it.
    fn next_frame(&mut self) -> io::Result<(Vec<u8>, bool)> {
        let mut frame = Vec::with_capacity(CHUNK + TAG_LEN);
        frame.extend(self.lookahead.take());
        let wanted = (CHUNK + TAG_LEN - frame.len()) as u64;
        (&mut self.inner).take(wanted).read_to_end(&mut frame)?;
        let mut next = [0_u8; 1];
        let last = loop {
            match self.inner.read(&mut next) {
                Ok(0) => break true,
                Ok(_) => {
                    self.lookahead = Some(next[0]);
                    break false;
                }
                Err(error) if error.kind() == io::ErrorKind::Interrupted => {}
                Err(error) => return Err(error),
            }
        };
        Ok((frame, last))
    }
}

impl<R: Read> Read for OpenReader<R> {
    fn read(&mut self, out: &mut [u8]) -> io::Result<usize> {
        while self.served == self.plain.len() {
            if self.stream.is_none() {
                return Ok(0);
            }
            let (frame, last) = self.next_frame()?;
            let payload = Payload {
                msg: &frame,
                aad: &self.header,
            };
            let opened = if last {
                self.stream
                    .take()
                    .and_then(|s| s.decrypt_last(payload).ok())
            } else {
                self.stream
                    .as_mut()
                    .and_then(|s| s.decrypt_next(payload).ok())
            };
            let Some(opened) = opened else {
                self.stream = None;
                return Err(self.fail());
            };
            self.opened_any = true;
            self.plain = Zeroizing::new(opened);
            self.served = 0;
        }
        let count = out.len().min(self.plain.len() - self.served);
        out[..count].copy_from_slice(&self.plain[self.served..self.served + count]);
        self.served += count;
        Ok(count)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const FORMAT: Format = Format {
        magic: *b"CPTEST\x00\x01",
        memory_kib: 8,
        passes: 1,
        min_passphrase_chars: 8,
    };

    fn round_trip(plain: &[u8]) -> Vec<u8> {
        let mut writer = SealWriter::new(Vec::new(), &FORMAT, "correct horse").unwrap();
        writer.write_all(plain).unwrap();
        let sealed = writer.finish().unwrap();
        assert!(FORMAT.is_sealed(&sealed));
        let mut opened = Vec::new();
        OpenReader::new(sealed.as_slice(), &FORMAT, "correct horse")
            .unwrap()
            .read_to_end(&mut opened)
            .unwrap();
        opened
    }

    #[test]
    fn sealed_chunks_round_trip_at_every_chunk_boundary() {
        for len in [0, 1, CHUNK - 1, CHUNK, CHUNK + 1, 3 * CHUNK] {
            let plain: Vec<u8> = (0..len).map(|at| (at % 251) as u8).collect();
            assert_eq!(round_trip(&plain), plain, "length {len}");
        }
    }

    #[test]
    fn a_wrong_passphrase_or_a_cut_file_is_refused() {
        let mut writer = SealWriter::new(Vec::new(), &FORMAT, "correct horse").unwrap();
        writer.write_all(&[7; 2 * CHUNK + 5]).unwrap();
        let sealed = writer.finish().unwrap();

        let mut reader = OpenReader::new(sealed.as_slice(), &FORMAT, "wrong horse!").unwrap();
        assert!(reader.read_to_end(&mut Vec::new()).is_err());
        assert_eq!(reader.failure(), Some(SealError::WrongPassphrase));

        let cut = &sealed[..HEADER_LEN + 2 * (CHUNK + TAG_LEN)];
        let mut reader = OpenReader::new(cut, &FORMAT, "correct horse").unwrap();
        assert!(reader.read_to_end(&mut Vec::new()).is_err());
        assert_eq!(reader.failure(), Some(SealError::Damaged));

        assert!(matches!(
            SealWriter::new(Vec::new(), &FORMAT, "short"),
            Err(SealError::WeakPassphrase)
        ));
    }

    #[test]
    fn a_large_write_keeps_the_plaintext_buffer_at_one_chunk() {
        let mut writer = SealWriter::new(Vec::new(), &FORMAT, "correct horse").unwrap();
        let capacity = writer.pending.capacity();
        writer.write_all(&[3; 5 * CHUNK + 7]).unwrap();
        assert_eq!(writer.pending.capacity(), capacity);
        assert_eq!(writer.pending.len(), 7);
    }

    /// A stored key seals files the passphrase still opens.
    #[test]
    fn a_stored_key_seals_what_the_passphrase_opens() {
        let derived = SealKey::generate(&FORMAT, "correct horse").unwrap();
        let stored = SealKey::from_parts(derived.salt(), *derived.secret());
        let mut writer = SealWriter::with_key(Vec::new(), &FORMAT, &stored).unwrap();
        writer.write_all(b"unattended").unwrap();
        let sealed = writer.finish().unwrap();
        let mut opened = Vec::new();
        OpenReader::new(sealed.as_slice(), &FORMAT, "correct horse")
            .unwrap()
            .read_to_end(&mut opened)
            .unwrap();
        assert_eq!(opened, b"unattended");
    }
}
