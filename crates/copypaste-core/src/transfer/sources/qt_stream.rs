//! The subset of Qt's `QDataStream` (version 4.7, big-endian) that CopyQ
//! writes its tabs in. Every length is checked before anything is allocated.

use std::io::{self, Read};

/// Qt's marker for a null string or byte array.
const NULL_LENGTH: u32 = u32::MAX;
/// MIME names and file paths are short; a longer string is a damaged file.
const MAX_STRING_BYTES: u32 = 64 * 1024;

pub(super) struct QtStream<R> {
    inner: R,
}

impl<R: Read> QtStream<R> {
    pub(super) fn new(inner: R) -> Self {
        Self { inner }
    }

    pub(super) fn i32(&mut self) -> io::Result<i32> {
        let mut bytes = [0u8; 4];
        self.inner.read_exact(&mut bytes)?;
        Ok(i32::from_be_bytes(bytes))
    }

    fn u32(&mut self) -> io::Result<u32> {
        let mut bytes = [0u8; 4];
        self.inner.read_exact(&mut bytes)?;
        Ok(u32::from_be_bytes(bytes))
    }

    pub(super) fn bool(&mut self) -> io::Result<bool> {
        let mut byte = [0u8; 1];
        self.inner.read_exact(&mut byte)?;
        Ok(byte[0] != 0)
    }

    pub(super) fn string(&mut self) -> io::Result<String> {
        let length = self.u32()?;
        if length == NULL_LENGTH {
            return Ok(String::new());
        }
        if length > MAX_STRING_BYTES || length % 2 != 0 {
            return Err(damaged());
        }
        let mut bytes = vec![0u8; length as usize];
        self.inner.read_exact(&mut bytes)?;
        let units: Vec<u16> = bytes
            .chunks_exact(2)
            .map(|pair| u16::from_be_bytes([pair[0], pair[1]]))
            .collect();
        String::from_utf16(&units).map_err(|_| damaged())
    }

    /// A byte array of at most `limit` bytes; a longer one is skipped and
    /// answered with `None`.
    pub(super) fn bytes(&mut self, limit: u64) -> io::Result<Option<Vec<u8>>> {
        let length = self.u32()?;
        if length == NULL_LENGTH {
            return Ok(Some(Vec::new()));
        }
        if u64::from(length) > limit {
            self.skip(u64::from(length))?;
            return Ok(None);
        }
        let mut bytes = Vec::new();
        (&mut self.inner)
            .take(u64::from(length))
            .read_to_end(&mut bytes)?;
        if bytes.len() != length as usize {
            return Err(io::ErrorKind::UnexpectedEof.into());
        }
        Ok(Some(bytes))
    }

    pub(super) fn skip_bytes(&mut self) -> io::Result<()> {
        let length = self.u32()?;
        if length != NULL_LENGTH {
            self.skip(u64::from(length))?;
        }
        Ok(())
    }

    fn skip(&mut self, length: u64) -> io::Result<()> {
        let skipped = io::copy(&mut (&mut self.inner).take(length), &mut io::sink())?;
        if skipped != length {
            return Err(io::ErrorKind::UnexpectedEof.into());
        }
        Ok(())
    }
}

fn damaged() -> io::Error {
    io::ErrorKind::InvalidData.into()
}

/// Test-only writer for the same subset.
#[cfg(test)]
pub(super) mod write {
    pub(in super::super) fn i32(out: &mut Vec<u8>, value: i32) {
        out.extend_from_slice(&value.to_be_bytes());
    }

    pub(in super::super) fn string(out: &mut Vec<u8>, value: &str) {
        let units: Vec<u16> = value.encode_utf16().collect();
        out.extend_from_slice(&((units.len() * 2) as u32).to_be_bytes());
        for unit in units {
            out.extend_from_slice(&unit.to_be_bytes());
        }
    }

    pub(in super::super) fn bytes(out: &mut Vec<u8>, value: &[u8]) {
        out.extend_from_slice(&(value.len() as u32).to_be_bytes());
        out.extend_from_slice(value);
    }
}
