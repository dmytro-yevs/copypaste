#!/usr/bin/env python3
"""Download pinned build inputs, retrying failures that a registry or CDN reports as temporary.

Maven Central, NuGet and Hugging Face answer bursts from shared CI runners with
HTTP 429, and several matrix jobs request the same file at the same moment.
Callers keep their own checksum verification; this module only decides whether
and when to ask again.
"""
import email.utils
import http.client
import random
import shutil
import socket
import ssl
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

ATTEMPTS = 5
BASE_DELAY_SECONDS = 4.0
MAX_DELAY_SECONDS = 120.0


def transient(error):
    """Whether asking again later can succeed where this attempt failed."""
    if isinstance(error, HTTPError):
        return error.code in (408, 429) or 500 <= error.code <= 599
    reason = error.reason if isinstance(error, URLError) else error
    if isinstance(reason, socket.gaierror):
        return reason.errno == socket.EAI_AGAIN
    return isinstance(reason, (ConnectionError, TimeoutError, http.client.HTTPException, ssl.SSLEOFError))


def retry_after(error, now=time.time):
    """Seconds the server asked us to wait, from delta-seconds or an HTTP date; 0 when absent."""
    headers = error.headers if isinstance(error, HTTPError) else None
    value = (headers.get("Retry-After") if headers is not None else None) or ""
    value = value.strip()
    if value.isdigit():
        return float(value)
    try:
        moment = email.utils.parsedate_to_datetime(value)
    except (TypeError, ValueError):
        return 0.0
    return max(0.0, moment.timestamp() - now())


def delay(attempt, error, uniform=random.uniform, now=time.time):
    """Exponential backoff with jitter, never sooner than Retry-After and never beyond the cap."""
    backoff = min(MAX_DELAY_SECONDS, BASE_DELAY_SECONDS * 2 ** (attempt - 1))
    # Jitter spreads matrix jobs that were refused together over the window.
    return min(MAX_DELAY_SECONDS, max(retry_after(error, now), uniform(backoff / 2, backoff)))


def copy_url(url, output, *, timeout, attempts=ATTEMPTS, opener=None, sleep=None):
    """Write the body at url into the seekable binary file output.

    Every attempt starts the file again, so a body cut off mid-transfer never
    reaches the caller's checksum. The last error is raised unchanged.
    """
    opener, sleep = opener or urlopen, sleep or time.sleep
    for attempt in range(1, attempts + 1):
        output.seek(0)
        output.truncate()
        try:
            with opener(url, timeout=timeout) as response:
                shutil.copyfileobj(response, output, 1024 * 1024)
            return
        except (OSError, http.client.HTTPException) as error:
            if attempt == attempts or not transient(error):
                raise
            wait = delay(attempt, error)
            print(f"Download of {url} failed ({error}); retrying in {wait:.0f}s, "
                  f"attempt {attempt + 1} of {attempts}", file=sys.stderr, flush=True)
            sleep(wait)
