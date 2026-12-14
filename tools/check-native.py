#!/usr/bin/env python3
"""Structural checks for the native iOS 6 app.

This is not a compiler. It checks bracket balance, Objective-C block markers,
local imports, selectors, the plist and the resources. A real build needs
Theos and an iOS 6 SDK.
"""
import os
import plistlib
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NATIVE = os.path.join(ROOT, "native")
errors = []
warnings = []


def strip_objc(text):
    out = []
    i = 0
    n = len(text)
    state = "normal"
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if state == "normal":
            if c == "/" and nxt == "/":
                state = "line"
                i += 2
                continue
            if c == "/" and nxt == "*":
                state = "block"
                i += 2
                continue
            if c == '"':
                state = "string"
                i += 1
                continue
            if c == "'":
                state = "char"
                i += 1
                continue
            out.append(c)
            i += 1
        elif state == "line":
            if c == "\n":
                state = "normal"
                out.append(c)
            i += 1
        elif state == "block":
            if c == "*" and nxt == "/":
                state = "normal"
                i += 2
            else:
                i += 1
        elif state in ("string", "char"):
            quote = '"' if state == "string" else "'"
            if c == "\\":
                i += 2
                continue
            if c == quote:
                state = "normal"
            i += 1
    return "".join(out)


files = []
for name in sorted(os.listdir(NATIVE)):
    if name.endswith((".m", ".h")):
        files.append(os.path.join(NATIVE, name))

if not files:
    errors.append("no native .m/.h files found")

all_text = ""
for path in files:
    with open(path, "r", encoding="utf-8") as handle:
        raw = handle.read()
    all_text += raw + "\n"
    code = strip_objc(raw)
    for opener, closer, label in (("{", "}", "brace"), ("(", ")", "paren"), ("[", "]", "bracket")):
        depth = 0
        bad = False
        for ch in code:
            if ch == opener:
                depth += 1
            elif ch == closer:
                depth -= 1
                if depth < 0:
                    bad = True
                    break
        if bad or depth != 0:
            errors.append("%s: unbalanced %s (depth %d)" % (os.path.basename(path), label, depth))
    interfaces = len(re.findall(r"@interface\b", code))
    implementations = len(re.findall(r"@implementation\b", code))
    protocols = len(re.findall(r"@protocol\b", code))
    ends = len(re.findall(r"@end\b", code))
    if interfaces + implementations + protocols != ends:
        errors.append("%s: %d interfaces + %d implementations + %d protocols, but %d @end"
                      % (os.path.basename(path), interfaces, implementations, protocols, ends))

# Every quoted local import must exist next to the source files.
existing = set(os.path.basename(p) for p in files)
for match in re.finditer(r'#import\s+"([^"]+)"', all_text):
    name = match.group(1)
    if name not in existing:
        errors.append("missing local import: %s" % name)

# Selectors used with @selector should have a matching method implementation.
implemented = set()
for match in re.finditer(r"^\s*[-+]\s*\([^)]*\)\s*([A-Za-z_][A-Za-z0-9_]*)", all_text, re.MULTILINE):
    implemented.add(match.group(1))
# Selectors implemented by Foundation/UIKit, not by this project.
system_selectors = {"localizedCaseInsensitiveCompare", "setTranslucent", "setTintColor"}
for match in re.finditer(r"@selector\(([A-Za-z_][A-Za-z0-9_]*):?\)", all_text):
    name = match.group(1)
    if name not in implemented and name not in system_selectors:
        errors.append("selector has no method: %s" % name)

plist_path = os.path.join(NATIVE, "Resources", "Info.plist")
try:
    with open(plist_path, "rb") as handle:
        plist = plistlib.load(handle)
    for key in ("CFBundleExecutable", "CFBundleIdentifier", "MinimumOSVersion",
                "UISupportedInterfaceOrientations", "CFBundleIconFiles"):
        if key not in plist:
            errors.append("Info.plist missing %s" % key)
    if plist.get("CFBundleExecutable") != "PocketScratch6":
        errors.append("Info.plist executable must be PocketScratch6")
    if plist.get("MinimumOSVersion") != "6.0":
        errors.append("MinimumOSVersion should be 6.0")
except Exception as exc:
    errors.append("Info.plist: %s" % exc)

expected_png = {
    "Icon.png": (57, 57),
    "Icon@2x.png": (114, 114),
    "Default.png": (320, 480),
    "Default@2x.png": (640, 960),
}
for name, size in expected_png.items():
    path = os.path.join(NATIVE, "Resources", name)
    try:
        with open(path, "rb") as handle:
            header = handle.read(24)
        if header[:8] != b"\x89PNG\r\n\x1a\n":
            errors.append("%s is not a PNG" % name)
            continue
        w, h = struct.unpack(">II", header[16:24])
        if (w, h) != size:
            errors.append("%s is %dx%d, expected %dx%d" % (name, w, h, size[0], size[1]))
    except Exception as exc:
        errors.append("%s: %s" % (name, exc))

makefile = open(os.path.join(NATIVE, "Makefile"), "r", encoding="utf-8").read()
if "APPLICATION_NAME = PocketScratch6" not in makefile:
    errors.append("Makefile has no PocketScratch6 application")
if "ARCHS = armv7" not in makefile:
    errors.append("Makefile does not target armv7")
if "PocketScratch6_RESOURCE_DIRS = Resources" not in makefile:
    errors.append("Makefile does not package Resources")
if "-fobjc-arc" not in makefile:
    errors.append("Makefile does not enable ARC")

if errors:
    for error in errors:
        print("FAIL " + error)
    sys.exit(1)
print("Native source passes the structural check (%d files, selectors, plist, resources)." % len(files))
