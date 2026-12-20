#!/usr/bin/env python3
# Every relative module specifier in the four browser files carries the one query token, and no other ?v= value sits in the eight files.
import os, re, sys
tree = sys.argv[1]
BROWSER = ["account.js", "app.js", "sync.js", "wipe-recovery.js"]
ALL = BROWSER + ["service/src/magic-link-routes.mjs", "service/test/rebind-double-submit.test.mjs", "test/auth-detach-notice-browser.mjs", "test/wipe-stranded-sentence-browser.mjs"]
TOKEN = "?v=20261211-capture-chip-r2"
SPEC = re.compile(r'''(?:from\s+|import\s+|require\(\s*|import\(\s*)['"]([^'"]+)['"]''')
specs = 0
findings = 0
for f in BROWSER:
    txt = open(os.path.join(tree, f), encoding="utf-8").read()
    for m in SPEC.finditer(txt):
        s = m.group(1)
        if not s.startswith("."):
            continue
        specs += 1
        if not s.endswith(TOKEN):
            print("BARE_SPECIFIER %s %s" % (f, s)); findings += 1
toks = set()
for f in ALL:
    txt = open(os.path.join(tree, f), encoding="utf-8").read()
    toks.update(re.findall(r"\?v=([A-Za-z0-9._-]+)", txt))
for t in sorted(toks):
    if "?v=" + t != TOKEN:
        print("OTHER_TOKEN %s" % t); findings += 1
print("CACHE_TOKEN %d tokens=%d" % (specs, len(toks)))
sys.exit(0 if findings == 0 else 1)
