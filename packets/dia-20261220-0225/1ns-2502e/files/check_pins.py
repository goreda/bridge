#!/usr/bin/env python3
"""A pin row is verifiable at a glance: file, line, the anchor text on that line, and the role it plays.

Two modes, because a card is cut where the tree may not be:
  - structural (no PRODUCT_TREE): the row shape and the card's own text are checked; the anchor cannot be
    resolved, so the run says so instead of refusing every row. PINS_STRUCT_OK ... anchors_checked=0.
  - anchored (PRODUCT_TREE set): the file is resolved under the tree and the anchor must sit on its line.
    ANCHOR_NOT_ON_LINE when it does not, FILE_NOT_IN_TREE when the file is absent, NO_ANCHOR_CHECKED when
    no pin could be checked at all. PINS_OK ... anchors_checked=<n>.
"""
import os, re, sys
from pathlib import Path

HEADER = ["pin", "file", "line", "anchor", "role", "note"]
ROLES = {"target", "caller", "response", "measurement"}
TREE = Path(os.environ.get("PRODUCT_TREE", "")) if os.environ.get("PRODUCT_TREE") else None
PRIV = [re.compile(r'/Users/'), re.compile(r'\b\d{8}-\d{6}\b'), re.compile(r'\.(?:mp4|mkv|mov|m4v|avi)\b', re.I)]

def main():
    tsv, task = sys.argv[1], sys.argv[2]
    rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        print("REFUSED BAD_HEADER %r" % (rows[0],)); return 4
    body = rows[1:]
    text = open(task, encoding="utf-8").read()
    seen, fails, targets, callers = set(), 0, 0, 0
    anchors_checked = 0
    for r in body:
        if len(r) != len(HEADER):
            print("REFUSED BAD_FIELD_COUNT %d" % len(r)); fails += 1; continue
        pin, f, line, anchor, role, note = r
        if pin in seen:
            print("REFUSED DUPLICATE_PIN %s" % pin); fails += 1; continue
        seen.add(pin)
        if not re.fullmatch(r"[0-9]+", line) or int(line) < 1:
            print("REFUSED BAD_LINE %s %r" % (pin, line)); fails += 1; continue
        if "." not in f:
            # A file needs an extension. A directory is not required: the resolver below looks for the file
            # at the tree root, under archive/gor and under archive/gor/Resources/vendor, and the mpv scripts
            # and the app's Swift files reach it by a bare name. The old rule refused the very names the
            # resolver was written to find.
            print("REFUSED BAD_FILE %s %r" % (pin, f)); fails += 1; continue
        if len(anchor.strip()) < 1:
            print("REFUSED EMPTY_ANCHOR %s" % pin); fails += 1; continue
        if role not in ROLES:
            print("REFUSED BAD_ROLE %s %r" % (pin, role)); fails += 1; continue
        if role == "target": targets += 1
        if role == "caller": callers += 1
        for rx in PRIV:
            if rx.search(" ".join(r)):
                print("REFUSED PERSONAL_DATA %s" % pin); fails += 1; break
        if pin not in text:
            print("REFUSED PIN_NOT_IN_CARD %s" % pin); fails += 1
        if TREE is not None:
            host = next((TREE / c / f for c in ("", "archive/gor", "archive/gor/Resources/vendor")
                         if (TREE / c / f).is_file()), None)
            if host is None and "/" not in f:
                # A bare name is a claim about a file, not about a directory: the three prefixes above
                # cover the tree root, the gor package and the vendor root, but the mpv scripts and the
                # app's Swift files sit deeper. Search the tree by name; one match is the file, more than
                # one is a card that has to say which.
                SKIP = ("/work/", "/.build/", "/node_modules/", "/.git/")
                hits = sorted(q for q in TREE.rglob(f)
                              if q.is_file() and not any(s in "/" + str(q.relative_to(TREE)) for s in SKIP))
                # The product's own copies win over baselines and custody snapshots that live in the same
                # tree; a card names the product file, not a copy of it.
                preferred = [h for h in hits if "/archive/gor/Sources/" in str(h) or "/archive/gor/Resources/" in str(h)]
                if len(preferred) == 1:
                    hits = preferred
                if len(hits) == 1:
                    host = hits[0]
                elif len(hits) > 1:
                    print("REFUSED FILE_AMBIGUOUS %s %s (%d matches: %s)"
                          % (pin, f, len(hits), ", ".join(str(h.relative_to(TREE)) for h in hits[:3])))
                    fails += 1
                    continue
            if host is None:
                print("REFUSED FILE_NOT_IN_TREE %s %s" % (pin, f)); fails += 1
            else:
                try:
                    lines = host.read_text(encoding="utf-8", errors="replace").splitlines()
                    on = 1 <= int(line) <= len(lines) and anchor in lines[int(line) - 1]
                except OSError as e:
                    print("REFUSED FILE_UNREADABLE %s %s (%s)" % (pin, f, e.__class__.__name__)); fails += 1; on = False
                else:
                    anchors_checked += 1
                if host is not None and not on:
                    print("REFUSED ANCHOR_NOT_ON_LINE %s %s:%s" % (pin, f, line)); fails += 1
        if ("%s:%s" % (f, line)) not in text:
            print("REFUSED LOCATION_NOT_IN_CARD %s %s:%s" % (pin, f, line)); fails += 1
    if targets == 0:
        print("REFUSED NO_TARGET"); fails += 1
    if callers == 0:
        print("REFUSED NO_CALLER"); fails += 1
    if TREE is not None and anchors_checked == 0:
        print("REFUSED NO_ANCHOR_CHECKED rows=%d" % len(body)); fails += 1
    if fails:
        print("PINS_REFUSED rows=%d targets=%d callers=%d anchors_checked=%d fails=%d"
              % (len(body), targets, callers, anchors_checked, fails))
    elif TREE is None:
        print("PINS_STRUCT_OK rows=%d targets=%d callers=%d anchors_checked=0" % (len(body), targets, callers))
    else:
        print("PINS_OK rows=%d targets=%d callers=%d anchors_checked=%d"
              % (len(body), targets, callers, anchors_checked))
    return 1 if fails else 0

sys.exit(main())
