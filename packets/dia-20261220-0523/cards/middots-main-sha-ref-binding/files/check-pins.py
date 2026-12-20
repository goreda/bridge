#!/usr/bin/env python3
"""One pin row: the file exists under the tree, the anchor sits on the line it names, and the card names the location."""
import sys
from pathlib import Path
tsv, card, tree = sys.argv[1], sys.argv[2], Path(sys.argv[3])
rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8") if l.strip()]
hdr, body = rows[0], rows[1:]
if hdr != ["path", "line", "anchor", "role"]:
    print("PINS_REFUSED BAD_HEADER"); sys.exit(1)
text = open(card, encoding="utf-8").read()
bad = 0
for path, line, anchor, role in body:
    host = tree / path
    if not host.is_file():
        print("PINS_REFUSED FILE_NOT_IN_TREE %s" % path); bad += 1; continue
    lines = host.read_text(encoding="utf-8", errors="replace").splitlines()
    if not (1 <= int(line) <= len(lines)) or anchor not in lines[int(line) - 1]:
        print("PINS_REFUSED ANCHOR_NOT_ON_LINE %s:%s" % (path, line)); bad += 1; continue
    if ("%s:%s" % (path, line)) not in text:
        print("PINS_REFUSED LOCATION_NOT_IN_CARD %s:%s" % (path, line)); bad += 1; continue
    print("pin ok %s:%s" % (path, line))
print("PINS_%s %d/%d" % ("OK" if bad == 0 else "FAIL", len(body) - bad, len(body)))
sys.exit(0 if bad == 0 else 1)
