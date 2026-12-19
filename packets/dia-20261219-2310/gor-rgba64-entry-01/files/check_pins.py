#!/usr/bin/env python3
"""A pin row carries the line's own text; with --tree the anchor is checked against that line."""
import argparse, os, re, sys

HEADER = ["pin", "file", "line", "anchor", "role", "note"]
ROLES = {"target", "caller", "response", "measurement"}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tsv"); ap.add_argument("task"); ap.add_argument("--tree", default=None)
    a = ap.parse_args()
    rows = [l.rstrip("\n").split("\t") for l in open(a.tsv, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        print("REFUSED BAD_HEADER %r" % (rows[0],)); return 2
    body = rows[1:]
    text = open(a.task, encoding="utf-8").read()
    seen, fails, targets, callers, measurements, checked = set(), 0, 0, 0, 0, 0
    for r in body:
        if len(r) != len(HEADER):
            print("REFUSED BAD_FIELD_COUNT %d" % len(r)); fails += 1; continue
        pin, f, line, anchor, role, note = r
        if pin in seen:
            print("REFUSED DUPLICATE_PIN %s" % pin); fails += 1; continue
        seen.add(pin)
        if not re.fullmatch(r"[0-9]+", line) or int(line) < 1:
            print("REFUSED BAD_LINE %s %r" % (pin, line)); fails += 1; continue
        if "." not in f or "/" not in f:
            print("REFUSED BAD_FILE %s %r" % (pin, f)); fails += 1; continue
        if len(anchor.strip()) < 8:
            print("REFUSED ANCHOR_TOO_SHORT %s %r" % (pin, anchor)); fails += 1; continue
        if role not in ROLES:
            print("REFUSED BAD_ROLE %s %r" % (pin, role)); fails += 1; continue
        if role == "target": targets += 1
        if role == "caller": callers += 1
        if role == "measurement": measurements += 1
        if pin not in text or ("%s:%s" % (f, line)) not in text:
            print("REFUSED PIN_NOT_IN_CARD %s" % pin); fails += 1
        if a.tree:
            p = os.path.join(a.tree, f)
            if os.path.exists(p):
                lines = open(p, encoding="utf-8", errors="replace").read().split("\n")
                actual = lines[int(line) - 1].strip() if int(line) - 1 < len(lines) else ""
                checked += 1
                if anchor.strip() not in actual:
                    print("REFUSED ANCHOR_NOT_ON_LINE %s %s:%s" % (pin, f, line)); fails += 1
    if targets == 0:
        print("REFUSED NO_TARGET"); fails += 1
    if callers == 0 and measurements == 0:
        print("REFUSED NO_EXERCISE"); fails += 1
    print("PINS_OK rows=%d targets=%d callers=%d anchors_checked=%d" % (len(body), targets, callers, checked))
    return 1 if fails else 0

sys.exit(main())
