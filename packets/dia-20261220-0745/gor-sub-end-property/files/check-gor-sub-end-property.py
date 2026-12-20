#!/usr/bin/env python3
# sub-start has a read path and ten `out.subStart(` call sites in its test; sub-end has none. Both halves are measured on the tree the card names.
import os, sys
tree = sys.argv[1]
SRC = os.path.join(tree, "archive/gor/Packages/gorav/Sources")
if not os.path.isdir(SRC):
    print("SCOPE missing %s" % SRC); sys.exit(1)
findings = 0
out = os.path.join(SRC, "GorAVSubtitles/SubtitleCueOutput.swift")
lines = open(out, encoding="utf-8", errors="replace").read().split("\n")
decl = [n for n, l in enumerate(lines, 1) if l.strip().startswith("public func subStart(")]
answer = [n for n, l in enumerate(lines, 1) if "?.startSeconds" in l]
print("SUBSTART decl=%s answer=%s" % (decl[0] if decl else "none", answer[0] if answer else "none"))
if decl != [94] or answer != [97]:
    print("SUBSTART_LINE decl=%s answer=%s" % (decl, answer)); findings += 1
tests = 0
tp = os.path.join(SRC, "cue-output-tests/main.swift")
if os.path.isfile(tp):
    tests = len([l for l in open(tp, encoding="utf-8", errors="replace") if "out.subStart(" in l])
print("TESTS %d" % tests)
if tests != 10:
    print("TEST_COUNT %d" % tests); findings += 1
hits = []
for dp, _, fs in os.walk(SRC):
    for f in fs:
        if not f.endswith(".swift"):
            continue
        p = os.path.join(dp, f)
        for n, l in enumerate(open(p, encoding="utf-8", errors="replace"), 1):
            if "subEnd" in l:
                hits.append("%s:%d" % (os.path.relpath(p, SRC), n))
for h in hits:
    print("SUBEND_PRESENT %s" % h)
print("SUBEND %s" % ("absent" if not hits else str(len(hits))))
if hits:
    findings += 1
print("SUBEND_%s subStart=%s answer=%s tests=%d subEnd=%s"
      % ("OK" if findings == 0 else "FAIL", decl[0] if decl else "none", answer[0] if answer else "none",
         tests, "absent" if not hits else str(len(hits))))
sys.exit(0 if findings == 0 else 1)
