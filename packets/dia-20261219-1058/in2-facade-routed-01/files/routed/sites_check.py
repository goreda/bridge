#!/usr/bin/env python3
"""Check the routed-sites table's shape and report its counts. No verdict per row, on purpose."""
import sys

STATUSES = {"static", "alias", "dynamic"}
COLS = ["name", "inventory_type", "operation", "call site", "status"]

rows = [l.split("\t") for l in open(sys.argv[1], encoding="utf-8").read().split("\n")
        if l.strip() and not l.startswith("#")]
header, body = rows[0], rows[1:]
ok = header == COLS
print(("PASS" if ok else "FAIL") + " the table carries the five columns")
bad = [r for r in body if len(r) < 5 or r[4] not in STATUSES]
print(("PASS" if not bad else "FAIL") + " every row has a status in {static, alias, dynamic}"
      + ("" if not bad else " (%d bad)" % len(bad)))
counts = {}
for r in body:
    counts[r[4]] = counts.get(r[4], 0) + 1
typed = sum(1 for r in body if r[1].strip())
print("SITES rows=%d static=%d alias=%d dynamic=%d typed=%d untyped=%d" % (
    len(body), counts.get("static", 0), counts.get("alias", 0), counts.get("dynamic", 0),
    typed, len(body) - typed))
if not ok or bad:
    print("CHECKS_FAILED n=%d" % (1 if not ok else 0 + len(bad)))
    sys.exit(1)
print("SITES_OK")
