#!/usr/bin/env python3
# Each delivery evidence directory: every MANIFEST row's bytes and sha256 match the file it names, and the row set is the directory's file set.
import hashlib, os, sys
tree = sys.argv[1]
DIRS = ["deliveries/gor-inventory-provenance-20261219", "deliveries/gor-inventory-provenance-20261219-r2"]
total = 0
for d in DIRS:
    p = os.path.join(tree, d, "MANIFEST.tsv")
    if not os.path.isfile(p):
        print("SCOPE %s MANIFEST.tsv missing" % d); total += 1; continue
    rows = [l.rstrip("\n").split("\t") for l in open(p, encoding="utf-8") if l.strip()]
    hdr, body = rows[0], rows[1:]
    findings = 0
    if hdr != ["path", "bytes", "sha256", "role"]:
        print("HEADER %s %s" % (d, ",".join(hdr))); findings += 1
    listed = set()
    for r in body:
        if len(r) != 4:
            print("COLUMNS %s %s" % (d, r[0] if r else "?")); findings += 1; continue
        listed.add(r[0])
        fp = os.path.join(tree, d, r[0])
        if not os.path.isfile(fp):
            print("MISSING %s %s" % (d, r[0])); findings += 1; continue
        b = open(fp, "rb").read()
        if len(b) != int(r[1]):
            print("BYTES %s %s %s %d" % (d, r[0], r[1], len(b))); findings += 1
        if hashlib.sha256(b).hexdigest() != r[2]:
            print("SHA %s %s" % (d, r[0])); findings += 1
    disk = set(os.listdir(os.path.join(tree, d))) - {"MANIFEST.tsv"}
    print("SCOPE %s MANIFEST.tsv is not a row of itself; row set is the directory minus that file" % d)
    for u in sorted(disk - listed):
        print("UNLISTED %s %s" % (d, u)); findings += 1
    for m in sorted(listed - disk):
        print("MISSING %s %s" % (d, m)); findings += 1
    print("ROWS %s %d" % (d, len(body)))
    print("MANIFEST_%s %s%s" % ("OK" if findings == 0 else "FAIL", d, "" if findings == 0 else " findings=%d" % findings))
    total += findings
sys.exit(0 if total == 0 else 1)
