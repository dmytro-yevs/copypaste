#!/usr/bin/env python3
"""Resolve application copy by its localization message key.

Flutter's Linux accessibility bridge publishes only a widget's label, so the
native qualification harness names every target by its message key and reads
the English text from the template ARB file of the same checkout. Copy edits
then never break qualification; a renamed key fails the key inventory test.
"""

from __future__ import annotations

import functools
import json
import re
from pathlib import Path


ARB = Path(__file__).resolve().parents[2] / "apps/copypaste_flutter/lib/l10n/app_en.arb"
PLACEHOLDER = re.compile(r"\{([A-Za-z_][A-Za-z0-9_]*)\}")


@functools.lru_cache(maxsize=1)
def messages() -> dict[str, str]:
    value = json.loads(ARB.read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise ValueError(f"{ARB.name} is not a message table")
    return {key: message for key, message in value.items() if not key.startswith("@") and isinstance(message, str)}


def placeholders(key: str) -> set[str]:
    try:
        message = messages()[key]
    except KeyError:
        raise KeyError(f"application message {key!r} is not in {ARB.name}") from None
    if "{" in PLACEHOLDER.sub("", message) or "}" in PLACEHOLDER.sub("", message):
        raise ValueError(f"application message {key!r} uses ICU syntax beyond simple placeholders")
    return set(PLACEHOLDER.findall(message))


def text(key: str, **values: str) -> str:
    """Return the English text of `key` with its simple placeholders filled."""
    expected = placeholders(key)
    if expected != set(values):
        raise ValueError(f"application message {key!r} takes {sorted(expected)}, not {sorted(values)}")
    return PLACEHOLDER.sub(lambda match: values[match.group(1)], messages()[key])
