#!/usr/bin/env python3
# Every direct platform import in the closure, and whether the line directly above it is its own guard.
import os, re, sys
def swift(tree):
    out = []
    for dp, _, fs in os.walk(os.path.join(tree, "Sources")):
        for f in fs:
            if f.endswith(".swift"):
                out.append(os.path.join(dp, f))
    return sorted(out)

tree = sys.argv[1]
pat = re.compile(r'^import (Darwin|Glibc)\s*$')
hits = 0
guarded = 0
findings = 0
for f in swift(tree):
    rel = os.path.relpath(f, tree)
    lines = open(f, encoding="utf-8", errors="replace").read().split("\n")
    for i, line in enumerate(lines, 1):
        m = pat.match(line)
        if not m:
            continue
        hits += 1
        want = m.group(1)
        prev = lines[i - 2].strip() if i >= 2 else ""
        if want == "Darwin":
            ok = prev.startswith("#if") and "Darwin" in prev
        else:
            ok = prev.startswith("#if") and ("Glibc" in prev or "Linux" in prev)
        if ok:
            guarded += 1
        else:
            print("UNGUARDED %s:%d" % (rel, i)); findings += 1
if hits != 3:
    print("COUNT %d" % hits); findings += 1
print("PLATFORM_IMPORTS %d guarded=%d" % (hits, guarded))
sys.exit(0 if findings == 0 else 1)
