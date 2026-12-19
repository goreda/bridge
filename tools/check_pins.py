#!/usr/bin/env python3
"""A pin row is verifiable at a glance: file, line, the anchor text on that line, and the role it plays."""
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
        if TREE is None:
            print("REFUSED TREE_NOT_GIVEN %s" % pin); fails += 1
        elif not any((TREE / c / f).is_file() for c in ("", "archive/gor", "archive/gor/Resources/vendor")):
            print("REFUSED FILE_NOT_IN_TREE %s %s" % (pin, f)); fails += 1
        if ("%s:%s" % (f, line)) not in text:
            print("REFUSED LOCATION_NOT_IN_CARD %s %s:%s" % (pin, f, line)); fails += 1
    if targets == 0:
        print("REFUSED NO_TARGET"); fails += 1
    if callers == 0:
        print("REFUSED NO_CALLER"); fails += 1
    if fails:
        print("PINS_REFUSED rows=%d targets=%d callers=%d fails=%d" % (len(body), targets, callers, fails))
    else:
        print("PINS_OK rows=%d targets=%d callers=%d" % (len(body), targets, callers))
    return 1 if fails else 0

sys.exit(main())
