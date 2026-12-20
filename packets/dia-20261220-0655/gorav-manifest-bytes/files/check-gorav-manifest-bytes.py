#!/usr/bin/env python3
# FILES.tsv: five columns per row, and the bytes column is the size on disk of the file the row names.
import os, sys
tree = sys.argv[1]
tsv = os.path.join(tree, "FILES.tsv")
if not os.path.isfile(tsv):
    print("SCOPE FILES.tsv missing under %s" % tree); sys.exit(1)
rows = [l.rstrip("\n").split("\t") for l in open(tsv, encoding="utf-8") if l.strip()]
hdr, body = rows[0], rows[1:]
findings = 0
ok = 0
if hdr != ["path", "bytes", "sha256", "git_blob_sha1", "ref"]:
    print("COLUMN_COUNT 1 %d" % len(hdr)); findings += 1
for n, r in enumerate(body, 2):
    if len(r) != 5:
        print("COLUMN_COUNT %d %d" % (n, len(r))); findings += 1; continue
    p = os.path.join(tree, r[0])
    if not os.path.isfile(p):
        print("MISSING %s" % r[0]); findings += 1; continue
    actual = os.path.getsize(p)
    if actual != int(r[1]):
        print("BYTES_MISMATCH %s %s %d" % (r[0], r[1], actual)); findings += 1; continue
    ok += 1
print("BYTES_%s %d/%d rows, %d finding%s" % ("OK" if findings == 0 else "FAIL", ok, len(body), findings, "" if findings == 1 else "s"))
sys.exit(0 if findings == 0 else 1)
