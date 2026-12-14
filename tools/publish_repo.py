#!/usr/bin/env python3
"""Create a flat APT repository for Cydia, Zebra and Melder from one .deb.

Usage:
    python3 tools/publish_repo.py path/to/app.deb \
        --control native/control \
        --out docs/repo \
        --base-url https://example.github.io/repo/repo \
        --icon icon.png
"""

from __future__ import print_function

import argparse
import bz2
import gzip
import hashlib
import html
import shutil
from pathlib import Path

PACKAGE_ORDER = [
    "Package",
    "Name",
    "Version",
    "Architecture",
    "Description",
    "Maintainer",
    "Author",
    "Section",
    "Depends",
    "Homepage",
    "Icon",
    "Depiction",
    "Filename",
    "Size",
    "MD5sum",
    "SHA1",
    "SHA256",
]


def parse_control(text):
    fields = {}
    key = None
    for line in text.splitlines():
        if not line.strip():
            continue
        if line[0] in " \t":
            if key:
                fields[key] = (fields[key] + " " + line.strip()).strip()
            continue
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        key = key.strip()
        fields[key] = value.strip()
    return fields


def digest(path, algorithm):
    value = hashlib.new(algorithm)
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            value.update(chunk)
    return value.hexdigest()


def human_size(byte_count):
    if byte_count >= 1024 * 1024:
        return "%.1f MB" % (byte_count / (1024.0 * 1024.0))
    return "%d KB" % max(1, int(round(byte_count / 1024.0)))


def page(title, body):
    return """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>%s</title>
<link rel="apple-touch-icon" href="CydiaIcon.png">
<link rel="icon" href="CydiaIcon.png" type="image/png">
<style>
body{margin:0;padding:20px;background:#ececec;color:#111;font:16px/1.45 -apple-system,Helvetica,Arial,sans-serif}
.wrap{max-width:680px;margin:0 auto}
.bar{padding:18px 20px;border:1px solid #6a7f9e;border-radius:10px;background:#3e5d8a;color:#fff;text-shadow:0 1px 0 #263b5a}
.bar h1{margin:0;font-size:26px}
.bar p{margin:6px 0 0;font-size:14px;color:#e8eef7}
.card{margin-top:16px;padding:20px;border:1px solid #c7c7c7;border-radius:10px;background:#fff;box-shadow:0 2px 5px rgba(0,0,0,.08)}
.icon{float:left;width:72px;height:72px;margin:0 14px 14px 0;border-radius:15px;box-shadow:0 1px 3px rgba(0,0,0,.3)}
h2{margin:0 0 8px;font-size:19px}
.meta{color:#666;font-size:13px;margin-top:4px}
p{margin:9px 0}
code{display:block;padding:10px;border:1px solid #c7c7c7;border-radius:6px;background:#f6f6f6;word-break:break-all;font:13px/1.4 Menlo,Courier,monospace}
.btn{display:inline-block;margin:8px 8px 0 0;padding:9px 14px;border:1px solid #46688f;border-radius:7px;background:#4e78a9;color:#fff;text-decoration:none;font-weight:bold}
.btn.alt{background:#f3f3f3;color:#1d3b5c;border-color:#aeb9c7}
.foot{margin:20px 0;color:#777;font-size:12px;text-align:center}
</style>
</head>
<body>
<div class="wrap">
%s
<p class="foot">Pocket Scratch 6 is an independent fan project. Scratch is a project of the MIT Media Lab. Not affiliated with MIT or the Scratch Foundation.</p>
</div>
</body>
</html>
""" % (html.escape(title), body)


def write_index(out, fields, deb_name, source_url):
    icon = "CydiaIcon.png"
    name = html.escape(fields.get("Name", fields.get("Package", "Package")))
    version = html.escape(fields.get("Version", "?"))
    description = html.escape(" ".join(fields.get("Description", "").split()))
    size = human_size(int(fields["Size"]))
    body = """
<div class="bar">
  <h1>Pocket Scratch</h1>
  <p>A Scratch-style block studio for iOS 6.</p>
</div>
<div class="card">
  <img class="icon" src="%s" alt="">
  <h2>%s</h2>
  <div class="meta">Version %s &middot; %s &middot; armv7</div>
  <p>%s</p>
  <p><a class="btn" href="debs/%s">Download .deb</a>
     <a class="btn alt" href="depictions/%s.html">Package page</a>
     <a class="btn alt" href="../ipa/">iOS 6 IPA</a></p>
</div>
<div class="card">
  <h2>Add this source</h2>
  <p>In Melder, open <b>Sources</b>, tap <b>Edit</b>, tap <b>Add</b>, and enter this address:</p>
  <code>%s</code>
  <p class="meta">Melder, Cydia and Zebra can use this source. The package needs iOS 6.0 or newer and an armv7 device.</p>
</div>
<div class="card">
  <h2>Web studio</h2>
  <p>The full freeform editor also runs in Safari, with no install:</p>
  <p><a class="btn alt" href="../app/">Open the web studio</a></p>
</div>
<p class="foot"><a href="../">Pocket Scratch home</a></p>
""" % (
        icon,
        name,
        version,
        size,
        description,
        html.escape(deb_name),
        html.escape(fields.get("Package", "")),
        html.escape(source_url),
    )
    (out / "index.html").write_text(page("Pocket Scratch repository", body), encoding="utf-8")


def write_depiction(out, fields, deb_name):
    package_id = fields.get("Package", "")
    name = html.escape(fields.get("Name", package_id))
    version = html.escape(fields.get("Version", "?"))
    description = html.escape(" ".join(fields.get("Description", "").split()))
    size = human_size(int(fields["Size"]))
    homepage = fields.get("Homepage", "")
    body = """
<div class="bar">
  <h1>%s</h1>
  <p>Version %s</p>
</div>
<div class="card">
  <img class="icon" src="../CydiaIcon.png" alt="">
  <h2>%s</h2>
  <div class="meta">iOS 6+ &middot; armv7 &middot; %s</div>
  <p>%s</p>
  <p><a class="btn" href="../debs/%s">Download .deb</a>
     <a class="btn alt" href="../">Back to the repo</a></p>
</div>
<div class="card">
  <h2>Install</h2>
  <p>Add the repo in Melder, then find <b>%s</b> in the package list. The app installs to the Home Screen.</p>
  <p><a class="btn alt" href="%s">Project website</a></p>
</div>
""" % (
        name,
        version,
        name,
        size,
        description,
        html.escape(deb_name),
        name,
        html.escape(homepage) if homepage else "../",
    )
    (out / "depictions" / (package_id + ".html")).write_text(
        page(name + " on Pocket Scratch", body), encoding="utf-8"
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("deb", type=Path)
    parser.add_argument("--control", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--base-url", required=True)
    parser.add_argument("--icon", type=Path)
    args = parser.parse_args()

    base_url = args.base_url.rstrip("/")
    fields = parse_control(args.control.read_text(encoding="utf-8"))
    for required in ("Package", "Name", "Version", "Architecture"):
        if not fields.get(required):
            raise SystemExit("Missing %s in %s" % (required, args.control))

    if args.out.exists():
        shutil.rmtree(str(args.out))
    (args.out / "debs").mkdir(parents=True)
    (args.out / "depictions").mkdir()

    deb_target = args.out / "debs" / args.deb.name
    shutil.copy2(str(args.deb), str(deb_target))

    fields["Size"] = str(deb_target.stat().st_size)
    fields["MD5sum"] = digest(deb_target, "md5")
    fields["SHA1"] = digest(deb_target, "sha1")
    fields["SHA256"] = digest(deb_target, "sha256")
    fields["Filename"] = "debs/" + args.deb.name
    fields["Description"] = " ".join(fields.get("Description", "").split())
    fields["Icon"] = base_url + "/CydiaIcon.png"
    fields["Depiction"] = base_url + "/depictions/" + fields["Package"] + ".html"
    if not fields.get("Homepage"):
        fields["Homepage"] = base_url.rsplit("/repo", 1)[0] + "/"

    if args.icon and args.icon.exists():
        shutil.copy2(str(args.icon), str(args.out / "CydiaIcon.png"))
    elif (args.out / "CydiaIcon.png").exists():
        pass
    else:
        raise SystemExit("An icon is required. Pass --icon or put CydiaIcon.png in the output folder.")

    stanza = "\n".join(
        "%s: %s" % (key, fields[key]) for key in PACKAGE_ORDER if fields.get(key)
    ) + "\n"
    packages = stanza.encode("utf-8")
    (args.out / "Packages").write_bytes(packages)

    with (args.out / "Packages.gz").open("wb") as handle:
        with gzip.GzipFile(fileobj=handle, mode="wb", mtime=0) as gz:
            gz.write(packages)
    (args.out / "Packages.bz2").write_bytes(bz2.compress(packages))

    release = [
        "Origin: Pocket Scratch",
        "Label: Pocket Scratch",
        "Suite: stable",
        "Version: 1.0",
        "Codename: ios",
        "Architectures: iphoneos-arm",
        "Components: main",
        "Description: Pocket Scratch 6 packages for iOS 6.",
        "MD5Sum:",
    ]
    for name in ("Packages", "Packages.gz", "Packages.bz2"):
        data = (args.out / name).read_bytes()
        release.append(" %s %d %s" % (hashlib.md5(data).hexdigest(), len(data), name))
    release.append("SHA256:")
    for name in ("Packages", "Packages.gz", "Packages.bz2"):
        data = (args.out / name).read_bytes()
        release.append(" %s %d %s" % (hashlib.sha256(data).hexdigest(), len(data), name))
    (args.out / "Release").write_text("\n".join(release) + "\n", encoding="utf-8")

    write_index(args.out, fields, args.deb.name, base_url)
    write_depiction(args.out, fields, args.deb.name)
    print("Wrote %s" % args.out)
    print("Package: %s %s" % (fields["Package"], fields["Version"]))


if __name__ == "__main__":
    main()
