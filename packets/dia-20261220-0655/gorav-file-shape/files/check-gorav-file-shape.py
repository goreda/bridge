#!/usr/bin/env python3
# Every file under Sources: the last byte is a newline, and no CRLF pair sits anywhere in it.
import os, sys
tree = sys.argv[1]
src = os.path.join(tree, "Sources")
files = []
for dp, _, fs in os.walk(src):
    for f in fs:
        files.append(os.path.join(dp, f))
files.sort()
ok = 0
newline = 0
crlf = 0
findings = 0
for f in files:
    rel = os.path.relpath(f, tree)
    b = open(f, "rb").read()
    bad = False
    if b.endswith(b"\n"):
        newline += 1
    else:
        print("NO_TRAILING_NEWLINE %s" % rel); findings += 1; bad = True
    if b"\r\n" in b:
        crlf += 1
        print("CRLF %s" % rel); findings += 1; bad = True
    if not bad:
        ok += 1
print("SHAPE%s %d/%d newline=%d crlf=%d" % ("_OK" if findings == 0 else "_FAIL", ok, len(files), newline, crlf))
sys.exit(0 if findings == 0 else 1)
