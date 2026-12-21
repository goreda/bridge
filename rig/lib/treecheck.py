#!/usr/bin/env python3
"""treecheck: run every Swift file of a tree through the Linux frontend and classify what comes back.

    treecheck --root DIR [--stubs DIR] [--swift-home DIR] [--limit N] [--out FILE] [--timeout S]

Each file is typechecked with the same flags `rig/swiftcheck` uses. Every diagnostic is put in one of
four classes, because they mean different things to a lane:

  error     the file itself is wrong: a name the tree declares is used wrongly, a call that does not
            fit, a scope defect. This is what a Mac build would also reject.
  gap       a declaration the stubs do not carry (`cannot find X in scope`, `no such module`). It is a
            hole in rig/swift-check/stubs, not a product defect, and it hides the errors behind it.
  platform  a macOS-versus-Linux difference in the standard libraries, or CF bridging Linux lacks.
  objc      code that needs Objective-C interop, which the frontend refuses on Linux outright.

What it does not do: compile, link, run, or read `#if os(macOS)` code (false on Linux).
"""
import argparse
import json
import os
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

DIAG = re.compile(r"^(.*?):(\d+):(\d+): (error|warning): (.*)$")
GAP = [re.compile(p) for p in (
    r"no such module '([^']+)'",
    r"cannot find '([^']+)' in scope",
    r"cannot find type '([^']+)' in scope",
    r"has no member '([^']+)'",
    r"'([^']+)' is not a member type of",
    r"value of type '([^']+)' has no member",
    r"cannot find operator",
)]
PLATFORM = [re.compile(p) for p in (
    r"has moved to the FoundationNetworking module",
    r"has moved to the FoundationXML module",
    r"is not convertible to 'CFString'",
    r"'CFString' is not convertible to 'String'",
    r"has no member 'thermalState'",
    r"'CFString' does not conform to protocol 'Hashable'",
    r"is not convertible to 'CFDictionary'",
)]
OBJC = [re.compile(p) for p in (
    r"Objective-C interoperability is disabled",
    r"#selector can only be used with the Objective-C runtime",
    r"cannot find type 'Selector'",
)]


def classify(text):
    if any(p.search(text) for p in OBJC):
        return "objc", ""
    if any(p.search(text) for p in PLATFORM):
        return "platform", ""
    for p in GAP:
        m = p.search(text)
        if m:
            return "gap", m.group(1)
    return "error", ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--stubs", default=str(Path(__file__).resolve().parent.parent / "swift-check" / "stubs"))
    ap.add_argument("--work", default=str(Path(__file__).resolve().parent.parent / ".swiftcheck"))
    ap.add_argument("--swift-home", default=os.environ.get(
        "SWIFT_HOME", str(Path.home() / ".swift-check" / "swift-6.0.3-RELEASE-ubuntu22.04")))
    ap.add_argument("--limit", type=int, default=0)
    ap.add_argument("--timeout", type=int, default=180)
    ap.add_argument("--out", default="")
    args = ap.parse_args()

    swiftc = Path(args.swift_home) / "usr" / "bin" / "swiftc"
    if not swiftc.is_file():
        print("treecheck: no compiler at %s" % swiftc, file=sys.stderr)
        return 2
    stubmod = Path(args.work) / "stubmod"
    if not (stubmod / "AppKit.swiftmodule").is_file():
        print("treecheck: stub modules absent in %s; run rig/swiftcheck once first" % stubmod, file=sys.stderr)
        return 2
    clang = []
    for d in sorted(Path(args.stubs).iterdir()):
        if (d / "module.modulemap").is_file():
            clang += ["-Xcc", "-fmodule-map-file=%s" % (d / "module.modulemap"), "-Xcc", "-I%s" % d]
    flags = ["-typecheck", "-swift-version", "5", "-suppress-warnings",
             "-module-cache-path", str(Path(args.work) / "module-cache"), "-I", str(stubmod)] + clang

    files = sorted(str(p) for p in Path(args.root).rglob("*.swift"))
    if args.limit:
        files = files[:args.limit]
    rows = []
    classes = Counter()
    gaps = Counter()
    errors_by_file = {}
    ok = 0
    for i, f in enumerate(files, 1):
        try:
            p = subprocess.run([str(swiftc)] + flags + [f], capture_output=True, text=True, timeout=args.timeout)
            out = p.stdout + p.stderr
        except subprocess.TimeoutExpired:
            rows.append({"file": f, "class": "timeout", "diagnostics": []})
            classes["timeout"] += 1
            continue
        diags = []
        for line in out.splitlines():
            m = DIAG.match(line)
            if not m:
                continue
            path, ln, col, kind, text = m.groups()
            cls, name = classify(text)
            diags.append({"line": int(ln), "col": int(col), "kind": kind, "class": cls, "text": text})
            if kind == "error":
                classes[cls] += 1
                if cls == "gap" and name:
                    gaps[name] += 1
                if cls == "error":
                    errors_by_file.setdefault(f, 0)
                    errors_by_file[f] += 1
        if not [d for d in diags if d["kind"] == "error"]:
            ok += 1
        rows.append({"file": f, "class": "ok" if not [d for d in diags if d["kind"] == "error"] else "diagnostics",
                     "diagnostics": diags})
        if i % 25 == 0:
            print("treecheck: %d/%d files" % (i, len(files)), file=sys.stderr)

    if args.out:
        with open(args.out, "w") as fh:
            for r in rows:
                fh.write(json.dumps(r) + "\n")
    print("treecheck: root=%s files=%d clean=%d error-diagnostics=%d gap-diagnostics=%d platform=%d objc=%d timeouts=%d"
          % (args.root, len(files), ok, classes["error"], classes["gap"], classes["platform"],
             classes["objc"], classes["timeout"]))
    print("treecheck: files with a real error=%d" % len(errors_by_file))
    for name, n in gaps.most_common(12):
        print("treecheck:   gap %-28s %d" % (name, n))
    print("treecheck: boundary: typecheck against stub surfaces on Linux, not a Mac build.")
    return 0 if not errors_by_file else 1


if __name__ == "__main__":
    sys.exit(main())
