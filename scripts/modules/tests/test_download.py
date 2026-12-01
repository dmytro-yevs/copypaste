import email.utils
import hashlib
import http.client
import importlib.util
import io
import json
from pathlib import Path
import socket
import ssl
import tempfile
import unittest
from unittest import mock
from urllib.error import HTTPError, URLError
import zipfile

ROOT = Path(__file__).parents[1]
REPOSITORY = ROOT.parents[1]


def load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


download = load("download", ROOT / "download.py")
URL = "https://repo.maven.apache.org/maven2/onnxruntime.aar"


def refused(code, retry_after=None):
    headers = {} if retry_after is None else {"Retry-After": retry_after}
    return HTTPError(URL, code, "refused", headers, None)


class Interrupted(io.BytesIO):
    """A response whose connection drops after part of the body arrived."""

    def read(self, size=-1):
        if self.tell():
            raise ConnectionResetError("connection reset by peer")
        return super().read(4)


class FakeOpener:
    """Plays one scripted outcome per request: an exception to raise or a body to serve."""

    def __init__(self, *outcomes):
        self.outcomes = list(outcomes)
        self.requests = []

    def __call__(self, url, timeout):
        self.requests.append((url, timeout))
        outcome = self.outcomes.pop(0)
        if isinstance(outcome, BaseException):
            raise outcome
        return outcome if isinstance(outcome, io.BytesIO) else io.BytesIO(outcome)


class TransientFailureTest(unittest.TestCase):
    def test_rate_limits_server_errors_and_dropped_connections_are_retried(self):
        for error in [refused(429), refused(500), refused(503), refused(408),
                      URLError(ConnectionResetError()), URLError(TimeoutError("timed out")),
                      TimeoutError("read timed out"), http.client.IncompleteRead(b"partial"),
                      http.client.RemoteDisconnected("closed"),
                      URLError(socket.gaierror(socket.EAI_AGAIN, "temporary failure"))]:
            with self.subTest(error=error):
                self.assertTrue(download.transient(error))

    def test_answers_that_cannot_change_fail_at_once(self):
        for error in [refused(404), refused(403), refused(401), refused(400),
                      URLError("unknown url type: htps"),
                      URLError(ssl.SSLCertVerificationError("certificate verify failed")),
                      URLError(socket.gaierror(socket.EAI_NONAME, "name or service not known")),
                      OSError(28, "No space left on device")]:
            with self.subTest(error=error):
                self.assertFalse(download.transient(error))


class DelayTest(unittest.TestCase):
    def test_backoff_doubles_with_jitter_in_its_upper_half(self):
        for attempt, backoff in [(1, 4.0), (2, 8.0), (3, 16.0), (4, 32.0)]:
            with self.subTest(attempt=attempt):
                self.assertEqual(download.delay(attempt, refused(503), uniform=lambda low, high: low), backoff / 2)
                self.assertEqual(download.delay(attempt, refused(503), uniform=lambda low, high: high), backoff)

    def test_retry_after_seconds_are_never_cut_short(self):
        self.assertEqual(download.delay(1, refused(429, "30"), uniform=lambda low, high: high), 30.0)
        self.assertEqual(download.delay(4, refused(429, "1"), uniform=lambda low, high: high), 32.0)

    def test_retry_after_http_date_is_measured_from_now(self):
        now = 1_800_000_000.0
        when = email.utils.formatdate(now + 45, usegmt=True)
        self.assertEqual(download.retry_after(refused(429, when), now=lambda: now), 45.0)
        past = email.utils.formatdate(now - 45, usegmt=True)
        self.assertEqual(download.retry_after(refused(429, past), now=lambda: now), 0.0)

    def test_unusable_retry_after_falls_back_to_backoff(self):
        for value in [None, "", "soon", "-5"]:
            with self.subTest(value=value):
                self.assertEqual(download.retry_after(refused(429, value)), 0.0)
        self.assertEqual(download.retry_after(URLError(ConnectionResetError())), 0.0)

    def test_a_huge_retry_after_is_capped(self):
        self.assertEqual(download.delay(1, refused(429, "86400")), download.MAX_DELAY_SECONDS)


class CopyUrlTest(unittest.TestCase):
    def setUp(self):
        self.output = io.BytesIO()
        self.sleep = mock.Mock()

    def copy(self, opener):
        download.copy_url(URL, self.output, timeout=60, opener=opener, sleep=self.sleep)

    def test_rate_limited_download_succeeds_after_waiting(self):
        opener = FakeOpener(refused(429, "7"), refused(503), b"archive")
        self.copy(opener)
        self.assertEqual(self.output.getvalue(), b"archive")
        self.assertEqual(opener.requests, [(URL, 60)] * 3)
        self.assertEqual(self.sleep.call_count, 2)
        self.assertEqual(self.sleep.call_args_list[0], mock.call(7.0))

    def test_body_cut_off_mid_transfer_restarts_from_empty(self):
        opener = FakeOpener(Interrupted(b"truncated archive"), b"archive")
        self.copy(opener)
        self.assertEqual(self.output.getvalue(), b"archive")
        self.assertEqual(self.sleep.call_count, 1)

    def test_permanent_failure_is_raised_without_waiting(self):
        opener = FakeOpener(refused(404), b"never served")
        with self.assertRaises(HTTPError) as raised:
            self.copy(opener)
        self.assertEqual(raised.exception.code, 404)
        self.assertEqual(len(opener.requests), 1)
        self.sleep.assert_not_called()

    def test_gives_up_after_five_attempts_with_the_last_error(self):
        opener = FakeOpener(*[refused(429) for _ in range(4)], refused(503), b"too late")
        with self.assertRaises(HTTPError) as raised:
            self.copy(opener)
        self.assertEqual(raised.exception.code, 503)
        self.assertEqual(len(opener.requests), download.ATTEMPTS)
        self.assertEqual(self.sleep.call_count, download.ATTEMPTS - 1)


class PrepareRuntimeDownloadTest(unittest.TestCase):
    """The ONNX Runtime archive is retried, then verified and replaced exactly as before."""

    def setUp(self):
        self.prepare = load("prepare_runtime", REPOSITORY / "modules/ocr/scripts/prepare-runtime.py")
        directory = tempfile.TemporaryDirectory(prefix="prepare-runtime-test-")
        self.addCleanup(directory.cleanup)
        self.directory = Path(directory.name)
        self.cache = self.directory / "cache"
        archive = io.BytesIO()
        with zipfile.ZipFile(archive, "w") as package:
            package.writestr("runtimes/linux-x64/native/libonnxruntime.so", b"runtime library")
        self.archive = archive.getvalue()
        self.write_sources(hashlib.sha256(self.archive).hexdigest())
        root = mock.patch.object(self.prepare, "ROOT", self.directory)
        root.start()
        self.addCleanup(root.stop)
        self.sleep = mock.patch.object(self.prepare.download.time, "sleep")
        self.addCleanup(self.sleep.stop)
        self.sleep = self.sleep.start()

    def write_sources(self, sha256):
        sources = self.directory / "assets/runtime-sources.json"
        sources.parent.mkdir(parents=True, exist_ok=True)
        sources.write_text(json.dumps({"version": "1.28.0", "sources": {"linux": {
            "url": URL.replace("onnxruntime.aar", "onnxruntime.nupkg"), "sha256": sha256,
            "member": "runtimes/linux-{architecture}/native/libonnxruntime.so",
        }}}))

    def run_prepare(self, *outcomes):
        opener = FakeOpener(*outcomes)
        with mock.patch.object(self.prepare.download, "urlopen", opener):
            output = self.prepare.prepare("linux", "x86_64", self.directory / "native", self.cache)
        return opener, output

    def test_rate_limited_archive_is_retried_and_verified(self):
        opener, output = self.run_prepare(refused(429), self.archive)
        self.assertEqual(output.read_bytes(), b"runtime library")
        self.assertEqual(len(opener.requests), 2)
        self.assertEqual(sorted(path.name for path in self.cache.iterdir()), ["onnxruntime.nupkg"])

    def test_checksum_mismatch_after_retry_leaves_no_archive(self):
        with self.assertRaisesRegex(ValueError, "checksum mismatch"):
            self.run_prepare(refused(503), b"substituted archive")
        self.assertEqual(list(self.cache.iterdir()), [])

    def test_exhausted_retries_leave_no_partial_archive(self):
        with self.assertRaises(HTTPError):
            self.run_prepare(*[refused(429) for _ in range(download.ATTEMPTS)])
        self.assertEqual(list(self.cache.iterdir()), [])
        self.assertEqual(self.sleep.call_count, download.ATTEMPTS - 1)

    def test_verified_cached_archive_is_never_downloaded_again(self):
        self.cache.mkdir()
        (self.cache / "onnxruntime.nupkg").write_bytes(self.archive)
        opener, output = self.run_prepare()
        self.assertEqual(opener.requests, [])
        self.assertEqual(output.read_bytes(), b"runtime library")


if __name__ == "__main__":
    unittest.main()
