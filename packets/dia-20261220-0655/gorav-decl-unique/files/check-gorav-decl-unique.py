#!/usr/bin/env python3
# Column-0 type declarations across the closure, keyed by (kind, name); a name declared twice is the finding.
import os, re, sys
def swift(tree):
    out = []
    for dp, _, fs in os.walk(os.path.join(tree, "Sources")):
        for f in fs:
            if f.endswith(".swift"):
                out.append(os.path.join(dp, f))
    return sorted(out)

tree = sys.argv[1]
files = swift(tree)
pat = re.compile(r'^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:public|internal|private|fileprivate|open|final|indirect|nonisolated|package|static)\s+)*(struct|enum|class|protocol|actor)\s+(\w+)')
decls = 0
seen = {}
findings = 0
for f in files:
    rel = os.path.relpath(f, tree)
    for i, line in enumerate(open(f, encoding="utf-8", errors="replace"), 1):
        m = pat.match(line)
        if not m:
            continue
        decls += 1
        key = (m.group(1), m.group(2))
        if key in seen:
            print("DUPLICATE %s %s %s:%d %s:%d" % (m.group(1), m.group(2), seen[key][0], seen[key][1], rel, i)); findings += 1
        else:
            seen[key] = (rel, i)
print("FILES %d" % len(files))
print("DECLS %d DUPLICATES %d" % (decls, findings))
sys.exit(0 if findings == 0 else 1)
