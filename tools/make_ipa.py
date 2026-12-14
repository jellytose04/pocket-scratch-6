#!/usr/bin/env python3
"""Build an unsigned iOS IPA from a Pocket Scratch .deb.

Usage:
    python3 tools/make_ipa.py app.deb --out docs/ipa --version 1.0.0 \
        --template tools/ipa-index.html
"""

from __future__ import print_function

import argparse
import hashlib
import io
import tarfile
import zipfile
from pathlib import Path


APP_NAME = "PocketScratch6.app"
APP_PREFIX = "Applications/" + APP_NAME


def ar_members(path):
    raw = path.read_bytes()
    if not raw.startswith(b"!<arch>\n"):
        raise SystemExit("Not a Debian ar archive: %s" % path)
    offset = 8
    while offset + 60 <= len(raw):
        header = raw[offset:offset + 60]
        offset += 60
        name = header[:16].decode("ascii", "replace").strip()
        size_text = header[48:58].decode("ascii").strip()
        size = int(size_text or "0")
        data = raw[offset:offset + size]
        offset += size + (size & 1)
        if name:
            yield name, data


def zip_info(name, mode, is_dir=False):
    info = zipfile.ZipInfo(name)
    info.create_system = 3
    info.date_time = (1980, 1, 1, 0, 0, 0)
    info.external_attr = (mode & 0xFFFF) << 16
    if is_dir:
        info.external_attr |= 0x10
        info.compress_type = zipfile.ZIP_STORED
    else:
        info.compress_type = zipfile.ZIP_DEFLATED
    return info


def load_app(deb):
    members = dict(ar_members(deb))
    data_name = next((name for name in members if name.startswith("data.tar")), None)
    if not data_name:
        raise SystemExit("No data.tar member in %s" % deb)

    with tarfile.open(fileobj=io.BytesIO(members[data_name]), mode="r:*") as tf:
        app = [
            member
            for member in tf.getmembers()
            if member.name == APP_PREFIX or member.name.startswith(APP_PREFIX + "/")
        ]
        if not app:
            raise SystemExit("No %s in the package data" % APP_NAME)
        if not any(member.name == APP_PREFIX + "/Info.plist" and member.isfile() for member in app):
            raise SystemExit("The packaged app has no Info.plist")
        files = []
        for member in app:
            if member.isfile():
                files.append((member.name, member.mode, tf.extractfile(member).read()))
            elif member.isdir():
                files.append((member.name + "/", member.mode, None))
        return files


def make_ipa(deb, out, version, template):
    files = load_app(deb)
    out.mkdir(parents=True, exist_ok=True)
    ipa = out / ("PocketScratch6-%s.ipa" % version)

    with zipfile.ZipFile(str(ipa), "w", zipfile.ZIP_DEFLATED) as archive:
        added = set()

        def add_dir(name, mode=0o755):
            if name in added:
                return
            archive.writestr(zip_info(name, mode, True), b"")
            added.add(name)

        add_dir("Payload/")
        add_dir("Payload/" + APP_NAME + "/")
        for name, mode, data in files:
            relative = name[len("Applications/"):]
            target = "Payload/" + relative
            if data is None:
                add_dir(target, mode)
                continue
            archive.writestr(zip_info(target, mode), data)

    digest = hashlib.sha256(ipa.read_bytes()).hexdigest()
    (out / "SHA256SUMS").write_text("%s  %s\n" % (digest, ipa.name), encoding="utf-8")

    if template:
        page = template.read_text(encoding="utf-8")
        page = page.replace("__VERSION__", version).replace("__IPA__", ipa.name)
        (out / "index.html").write_text(page, encoding="utf-8")

    print("IPA: %s" % ipa)
    print("SHA256: %s" % digest)
    return ipa


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("deb", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--template", type=Path)
    args = parser.parse_args()
    make_ipa(args.deb, args.out, args.version, args.template)


if __name__ == "__main__":
    main()
