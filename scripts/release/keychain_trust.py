#!/usr/bin/env python3
"""Release trust for the macOS Keychain helper.

The helper gives the history key only to a daemon whose cdhash is listed in
the manifest its bundle ships, signed with a release P-256 key whose public
point is built into the helper. The daemon keeps the signature CI gave it, so
its cdhash is known here. P-256 because the helper verifies with the
Security framework and holds no cryptography of its own.

    new-key --private KEY --public PUB    make a key pair (owner, once)
    initializer --public PUB              C initializer of the public point
    manifest --daemon BIN --version V --key KEY --public PUB --resources DIR
"""
import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

HEADER = "copypaste-keychain-trust 1\n"
OPENSSL = "/usr/bin/openssl"
MANIFEST = "keychain-trust"
# A P-256 SubjectPublicKeyInfo: a 26-byte prefix and an uncompressed point.
SPKI_LENGTH = 91
POINT_LENGTH = 65


def run(*args, **kwargs):
    return subprocess.run(args, check=True, capture_output=True, **kwargs)


def public_point(pem, private=False):
    source = ["-in", str(pem)] if private else ["-pubin", "-in", str(pem)]
    der = run(OPENSSL, "ec", *source, "-pubout", "-outform", "DER").stdout
    point = der[-POINT_LENGTH:]
    if len(der) != SPKI_LENGTH or point[0] != 4:
        raise ValueError("the key is not an uncompressed P-256 key")
    return point


def initializer(point):
    if len(point) != POINT_LENGTH or point[0] != 4:
        raise ValueError("the public point must be 65 bytes and uncompressed")
    return "{" + ",".join(f"0x{byte:02x}" for byte in point) + "}"


def manifest_text(version, cdhashes):
    if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version):
        raise ValueError(f"not a release version: {version!r}")
    listed = sorted(set(cdhashes))
    if not listed or not all(re.fullmatch(r"[0-9a-f]{40}", value) for value in listed):
        raise ValueError("every daemon needs a 40-digit lowercase cdhash")
    return HEADER + f"version {version}\n" + "".join(f"daemon {value}\n" for value in listed)


def daemon_cdhashes(binary):
    """One cdhash per architecture slice, as the kernel reports it."""
    try:
        architectures = run("/usr/bin/lipo", "-archs", str(binary), text=True).stdout.split()
    except subprocess.CalledProcessError:
        architectures = []
    hashes = []
    for architecture in architectures or [None]:
        selector = ["--arch", architecture] if architecture else []
        details = run("/usr/bin/codesign", "-dvvv", *selector, str(binary), text=True).stderr
        found = re.search(r"^CDHash=([0-9a-f]{40})$", details, re.MULTILINE)
        if not found:
            raise ValueError(f"no cdhash for {binary.name} {architecture or ''}".strip())
        hashes.append(found.group(1))
    return hashes


def write_manifest(daemon, version, key, public, resources):
    if public_point(key, private=True) != public_point(public):
        raise ValueError("the signing key does not match the helper's public key")
    resources.mkdir(parents=True, exist_ok=True)
    manifest = resources / MANIFEST
    signature = resources / f"{MANIFEST}.sig"
    manifest.write_text(manifest_text(version, daemon_cdhashes(daemon)), encoding="ascii")
    run(OPENSSL, "dgst", "-sha256", "-sign", str(key), "-out", str(signature), str(manifest))
    run(OPENSSL, "dgst", "-sha256", "-verify", str(public), "-signature", str(signature),
        str(manifest))
    return manifest


def new_key(private, public):
    if private.exists():
        raise ValueError(f"{private} already exists")
    previous = os.umask(0o077)
    try:
        run(OPENSSL, "ecparam", "-name", "prime256v1", "-genkey", "-noout", "-out", str(private))
    finally:
        os.umask(previous)
    run(OPENSSL, "ec", "-in", str(private), "-pubout", "-out", str(public))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    commands = parser.add_subparsers(dest="command", required=True)
    created = commands.add_parser("new-key")
    created.add_argument("--private", type=Path, required=True)
    created.add_argument("--public", type=Path, required=True)
    printed = commands.add_parser("initializer")
    printed.add_argument("--public", type=Path, required=True)
    signed = commands.add_parser("manifest")
    signed.add_argument("--daemon", type=Path, required=True)
    signed.add_argument("--version", required=True)
    signed.add_argument("--key", type=Path, required=True)
    signed.add_argument("--public", type=Path, required=True)
    signed.add_argument("--resources", type=Path, required=True)
    arguments = parser.parse_args(argv)
    try:
        if arguments.command == "new-key":
            new_key(arguments.private, arguments.public)
            print(f"Commit {arguments.public} as packaging/macos/keychain-trust.pem and store "
                  f"the contents of {arguments.private} as the KEYCHAIN_TRUST_SIGNING_KEY "
                  "secret of the GitHub `release` environment, then delete the file.")
        elif arguments.command == "initializer":
            print(initializer(public_point(arguments.public)))
        else:
            write_manifest(arguments.daemon, arguments.version, arguments.key,
                           arguments.public, arguments.resources)
    except (ValueError, subprocess.CalledProcessError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
