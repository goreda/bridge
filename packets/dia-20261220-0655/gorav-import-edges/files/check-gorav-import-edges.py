#!/usr/bin/env python3
# Cross-module imports grouped by (importing module -> imported module), plus the set of modules imported from outside the closure.
import os, re, sys
def swift(tree):
    out = []
    for dp, _, fs in os.walk(os.path.join(tree, "Sources")):
        for f in fs:
            if f.endswith(".swift"):
                out.append(os.path.join(dp, f))
    return sorted(out)

tree = sys.argv[1]
src = os.path.join(tree, "Sources")
mods = sorted(d for d in os.listdir(src) if os.path.isdir(os.path.join(src, d)))
EXPECTED = {("GorAVCore", "GorAVCAtomics"): 1, ("GorAVNativeProbeKit", "GorAVCore"): 2, ("GorAVPlaybackCore", "GorAVCore"): 12, ("GorAVPlaybackCore", "GorAVNativeProbeKit"): 9, ("GorAVPlaybackCore", "GorAVCAtomics"): 1}
ALLOWED = {"Foundation", "FoundationNetworking", "CoreVideo", "Darwin", "Glibc"}
pat = re.compile(r'^import (\w+)\s*$')
edges = {}
ext = {}
findings = 0
for f in swift(tree):
    imp = os.path.relpath(f, src).split(os.sep)[0]
    for line in open(f, encoding="utf-8", errors="replace"):
        m = pat.match(line)
        if not m:
            continue
        t = m.group(1)
        if t in mods:
            if t != imp:
                edges[(imp, t)] = edges.get((imp, t), 0) + 1
        else:
            ext[t] = ext.get(t, 0) + 1
for e in sorted(set(EXPECTED) | set(edges)):
    n = edges.get(e, 0)
    print("EDGE %s->%s %d" % (e[0], e[1], n))
    if n != EXPECTED.get(e, 0):
        print("EDGE_SET %s->%s %d" % (e[0], e[1], n)); findings += 1
for t in sorted(ext):
    if t not in ALLOWED:
        print("EXTERNAL %s" % t); findings += 1
print("EXTERNAL_SET %s" % ",".join(sorted(ext)))
print("EDGES %d external=%d" % (len(edges), len(ext)))
sys.exit(0 if findings == 0 else 1)
