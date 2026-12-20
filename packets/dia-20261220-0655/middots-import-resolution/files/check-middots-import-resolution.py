#!/usr/bin/env python3
# The distinct relative specifiers the eight files use, and which of them resolve to a file the lane itself carries.
import os, re, sys
tree = sys.argv[1]
FILES = ["account.js", "app.js", "sync.js", "wipe-recovery.js", "service/src/magic-link-routes.mjs", "service/test/rebind-double-submit.test.mjs", "test/auth-detach-notice-browser.mjs", "test/wipe-stranded-sentence-browser.mjs"]
SPEC = re.compile(r'''(?:from\s+|import\s+|require\(\s*|import\(\s*)['"]([^'"]+)['"]''')
specs = set()
for f in FILES:
    txt = open(os.path.join(tree, f), encoding="utf-8").read()
    for m in SPEC.finditer(txt):
        s = m.group(1)
        if not s.startswith("."):
            continue
        specs.add(s.split("?v=")[0])
inside = []
outside = []
for s in sorted(specs):
    hit = None
    for f in FILES:
        norm = os.path.normpath(os.path.join(os.path.dirname(f), s))
        if norm in FILES:
            hit = norm
            break
    if hit:
        inside.append((s, hit))
    else:
        outside.append(s)
findings = 0
for s, hit in inside:
    print("INSIDE_SPEC %s -> %s" % (s, hit))
if len(inside) != 4:
    print("INSIDE_SET %d %s" % (len(inside), ",".join(s for s, _ in inside))); findings += 1
print("INSIDE %d OUTSIDE %d" % (len(inside), len(outside)))
sys.exit(0 if findings == 0 else 1)
