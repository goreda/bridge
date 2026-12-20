#!/usr/bin/env python3
"""Pin rows for this card: shape always, anchors against PRODUCT_TREE when it is set."""
import os, re, sys
from pathlib import Path

NAME = "middots-mail-probe-endpoints"
HEADER = ["path", "line", "anchor", "role"]
ROLES = {"target", "caller", "response", "measurement"}
TREE = Path(os.environ["PRODUCT_TREE"]) if os.environ.get("PRODUCT_TREE") else None

def refuse(code, detail=""):
    print(("REFUSED %s %s" % (code, detail)).strip())
    sys.exit(1)

def main():
    if len(sys.argv) != 3:
        refuse("USAGE", "check-middots-mail-probe-endpoints.py <pins.tsv> <TASK.md>")
    tsv, task = sys.argv[1], sys.argv[2]
    rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8") if l.strip()]
    if rows[0] != HEADER:
        refuse("BAD_HEADER", repr(rows[0]))
    body = rows[1:]
    if not body:
        refuse("EMPTY_TABLE")
    text = open(task, encoding="utf-8").read()
    seen, anchors_checked = set(), 0
    for r in body:
        if len(r) != len(HEADER):
            refuse("BAD_FIELD_COUNT", str(len(r)))
        path, line, anchor, role = r
        if (path, line) in seen:
            refuse("DUPLICATE_PIN", "%s:%s" % (path, line))
        seen.add((path, line))
        if not re.fullmatch(r"[0-9]+", line) or int(line) < 1:
            refuse("BAD_LINE", "%s %r" % (path, line))
        if "." not in path:
            refuse("BAD_PATH", path)
        if not anchor.strip():
            refuse("EMPTY_ANCHOR", "%s:%s" % (path, line))
        if role not in ROLES:
            refuse("BAD_ROLE", role)
        if ("%s:%s" % (path, line)) not in text:
            refuse("LOCATION_NOT_IN_CARD", "%s:%s" % (path, line))
        if TREE is not None:
            host = TREE / path
            if not host.is_file():
                hits = [q for q in TREE.rglob(Path(path).name) if q.is_file()]
                host = hits[0] if len(hits) == 1 else None
            if host is None:
                refuse("FILE_NOT_IN_TREE", path)
            lines = host.read_text(encoding="utf-8", errors="replace").splitlines()
            if not (1 <= int(line) <= len(lines)) or anchor not in lines[int(line) - 1]:
                refuse("ANCHOR_NOT_ON_LINE", "%s:%s" % (path, line))
            anchors_checked += 1
    if TREE is None:
        print("%s_STRUCT_OK rows=%d" % (NAME, len(body)))
        return 0
    if anchors_checked == 0:
        refuse("NO_ANCHOR_CHECKED", "rows=%d" % len(body))
    print("%s_ANCHORS_OK rows=%d checked=%d" % (NAME, len(body), anchors_checked))
    return 0

sys.exit(main())
