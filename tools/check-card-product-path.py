#!/usr/bin/env python3
"""Refuse a card whose own text names no product path and no private-coordinate route.

Why: on 2026-12-25, 35 of the 112 cards that came back from a lab and never landed carried the same sentence - "the card
names no product path and no commit message names it". A card that names no place to apply itself is not a card the
integrator can land; it is a request to go looking. The place to refuse it is the cut, where the card can still be written
properly, not the return, when the lab's work has nowhere to go.

A card passes when either:
  - its text names at least one product path (a slash-separated path with a code extension, or a bare file name with one),
    not counting the packet's own `files/...`; or
  - it declares that its coordinates travel privately ("the coordinates travel in the private", "private assignment",
    "held privately", or a `Base: private unreproducible (...)` line), because a private card must not name a path on a
    public surface and refusing it here would push the desk to publish coordinates.

Usage:
  python3 tools/check-card-product-path.py [packet-dir ...]     # default: untracked packet directories
"""
import os
import re
import subprocess
import sys

CODE = r"(?:swift|py|js|mjs|ts|tsx|rs|cpp|cc|c|h|m|mm|sh|lua|json|tsv|yml|yaml|md)"
PATHLIKE = re.compile(r"(?<![\w/])(?:[\w.-]+/)+[\w.-]+\.%s\b" % CODE)
BAREFILE = re.compile(r"(?<![\w/])[\w-]+\.%s\b" % CODE)
PRIVATE_MARKERS = ("the coordinates travel in the private", "private assignment", "held privately")


def card_text(pdir):
    """(name, text) for the card this packet carries: at the packet root, or one directory down.

    A packet holds its cards in card directories - packets/<stamp>/<card>/TASK.md - and the first version of this gate
    looked only at the packet root, so it refused a valid packet with "no SPEC.md and no TASK.md" while the TASK.md sat
    one level down (measured 2026-12-25 on packets/dia-20261225-0722/in2-222). A gate that cannot find the card it is
    judging reports a defect in the packet that is a defect in the gate.
    """
    for name in ("SPEC.md", "TASK.md"):
        p = os.path.join(pdir, name)
        if os.path.isfile(p):
            return name, open(p, encoding="utf-8", errors="replace").read()
    if os.path.isdir(pdir):
        for sub in sorted(os.listdir(pdir)):
            subdir = os.path.join(pdir, sub)
            if not os.path.isdir(subdir):
                continue
            for name in ("SPEC.md", "TASK.md"):
                p = os.path.join(subdir, name)
                if os.path.isfile(p):
                    return name, open(p, encoding="utf-8", errors="replace").read()
    return "", ""


def untracked_packets():
    out = subprocess.run(["git", "ls-files", "--others", "--exclude-standard", "packets"], capture_output=True, text=True).stdout
    dirs = set()
    for p in out.split("\n"):
        parts = p.split("/")
        if len(parts) >= 3 and parts[0] == "packets":
            dirs.add("/".join(parts[:3]))
    return sorted(dirs)


def main(argv):
    dirs = argv or untracked_packets()
    if not dirs:
        print("CARD_PRODUCT_PATH nothing no untracked packet directory under packets/")
        return 0
    fails = 0
    for pdir in dirs:
        name = os.path.basename(pdir.rstrip("/"))
        fname, text = card_text(pdir)
        if not text:
            print("CARD_PRODUCT_PATH_FAIL %s: no SPEC.md and no TASK.md" % name)
            fails += 1
            continue
        low = text.lower()
        if any(m in low for m in PRIVATE_MARKERS) or re.search(r"(?m)^Base:\s*private unreproducible", text):
            print("CARD_PRODUCT_PATH_OK %s: private coordinates declared in %s" % (name, fname))
            continue
        hits = [m for m in PATHLIKE.findall(text) if not m.startswith("files/")]
        if not hits:
            hits = [m for m in BAREFILE.findall(text)]
        if not hits:
            print("CARD_PRODUCT_PATH_FAIL %s: %s names no product path and declares no private coordinates - the integrator "
                  "has nowhere to apply it" % (name, fname))
            fails += 1
            continue
        print("CARD_PRODUCT_PATH_OK %s: %d path(s) named, first %s" % (name, len(hits), hits[0]))
    print("CARD_PRODUCT_PATH cards=%d fail=%d" % (len(dirs), fails))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
