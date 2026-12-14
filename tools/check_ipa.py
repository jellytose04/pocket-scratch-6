#!/usr/bin/env python3
"""Validate the generated Pocket Scratch IPA before publishing it."""

from __future__ import print_function

import argparse
import hashlib
import plistlib
import struct
import sys
import zipfile
from pathlib import Path


APP = "Payload/PocketScratch6.app/"
EXECUTABLE = APP + "PocketScratch6"
INFO = APP + "Info.plist"


def fail(message):
    raise SystemExit("IPA check failed: " + message)


def version_tuple(value):
    try:
        return tuple(int(part) for part in str(value).split("."))
    except ValueError:
        fail("MinimumOSVersion is not numeric: %r" % value)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    parser.add_argument("--version", required=True)
    args = parser.parse_args()

    ipa = args.directory / ("PocketScratch6-%s.ipa" % args.version)
    if not ipa.is_file():
        fail("missing %s" % ipa)
    if not zipfile.is_zipfile(str(ipa)):
        fail("%s is not a zip archive" % ipa.name)

    raw = ipa.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    sums = args.directory / "SHA256SUMS"
    if not sums.is_file() or sums.read_text(encoding="utf-8").split()[0] != digest:
        fail("SHA256SUMS does not match the IPA")

    with zipfile.ZipFile(str(ipa)) as archive:
        names = archive.namelist()
        for required in (
            "Payload/",
            APP,
            APP + "Icon.png",
            APP + "Icon@2x.png",
            APP + "Default.png",
            APP + "Default@2x.png",
            INFO,
            EXECUTABLE,
        ):
            if required not in names:
                fail("missing %s" % required)

        info = plistlib.loads(archive.read(INFO))
        if info.get("CFBundleIdentifier") != "com.jellytose.pocketscratch6":
            fail("wrong bundle identifier")
        if info.get("CFBundleExecutable") != "PocketScratch6":
            fail("wrong executable name")
        if str(info.get("CFBundleShortVersionString")) != args.version:
            fail("wrong version string")
        minimum = info.get("MinimumOSVersion")
        if version_tuple(minimum) > (6, 0):
            fail("MinimumOSVersion is above 6.0: %r" % minimum)
        if info.get("UIDeviceFamily") != [1]:
            fail("UIDeviceFamily is not iPhone-only: %r" % info.get("UIDeviceFamily"))

        binary = archive.read(EXECUTABLE)
        if len(binary) < 28:
            fail("executable is too small")
        magic, cputype, cpusubtype = struct.unpack("<Iii", binary[:12])
        if magic != 0xFEEDFACE or cputype != 12 or cpusubtype != 9:
            fail("executable is not armv7 Mach-O")

        mode = (archive.getinfo(EXECUTABLE).external_attr >> 16) & 0o777
        if mode != 0o755:
            fail("executable mode is %o, not 755" % mode)

    page = args.directory / "index.html"
    if not page.is_file() or ipa.name not in page.read_text(encoding="utf-8"):
        fail("index.html does not link to %s" % ipa.name)

    print("IPA check passed: %s" % ipa)
    print("SHA256: %s" % digest)


if __name__ == "__main__":
    main()
