#!/usr/bin/env python3
"""Fail when an APK library uses ELF TLS that its minimum Android cannot load.

Android supports ELF TLS from API 29; the loader rejects such a library before:
https://android.googlesource.com/platform/bionic/+/HEAD/android-changes-for-ndk-developers.md
"""

import argparse
import os
from pathlib import Path
import re
import subprocess
import tempfile
from zipfile import ZipFile

ELF_TLS_API = 29
# A PT_TLS segment, or a TLS relocation of any shipped ABI.
ELF_TLS = re.compile(r"^\s*TLS\s+0x|\bR_\w*(?:TLS|DTPMOD|DTPOFF|TPOFF|TPREL)\w*", re.MULTILINE)


def uses_elf_tls(readelf_output: str) -> bool:
    return ELF_TLS.search(readelf_output) is not None


def readelf() -> Path:
    tools = sorted(Path(os.environ["ANDROID_HOME"]).glob("ndk/*/toolchains/llvm/prebuilt/*/bin/llvm-readelf"))
    if not tools:
        raise ValueError("ANDROID_HOME has no NDK with llvm-readelf")
    return tools[-1]


def verify(apk: Path, min_sdk: int) -> None:
    if min_sdk >= ELF_TLS_API:
        return
    tool = readelf()
    with ZipFile(apk) as archive, tempfile.TemporaryDirectory() as directory:
        libraries = [name for name in archive.namelist() if name.startswith("lib/") and name.endswith(".so")]
        if not libraries:
            raise ValueError("APK has no native libraries")
        rejected = [name for name in libraries if uses_elf_tls(subprocess.run(
            [tool, "--wide", "--program-headers", "--relocations", archive.extract(name, directory)],
            check=True, capture_output=True, text=True).stdout)]
    if rejected:
        raise ValueError(f"ELF TLS needs API {ELF_TLS_API}, but minSdk is {min_sdk}: {', '.join(rejected)}")
    print(f"verified {len(libraries)} native libraries without ELF TLS for API {min_sdk}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("min_sdk", type=int)
    args = parser.parse_args()
    verify(args.apk, args.min_sdk)


if __name__ == "__main__":
    main()
