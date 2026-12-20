import sys
from pathlib import Path
root = Path(sys.argv[1])
ms = root / "MAIN-SHA.txt"
if not ms.is_file():
    print("SCOPE_FAIL MAIN-SHA.txt is missing"); sys.exit(2)
text = ms.read_text(encoding="utf-8", errors="replace")
names = [n for n in ("commitFrameOutcome", "LookDecodeRefusal") if ("%s: absent" % n) in text]
if len(names) != 2:
    print("SCOPE_FAIL the absence sentence does not name both"); sys.exit(2)
files = [p for p in (root / "Sources").rglob("*") if p.is_file()]
if not files:
    print("SCOPE_FAIL no files under Sources"); sys.exit(2)
hits, unreadable = [], []
for p in files:
    try:
        body = p.read_text(encoding="utf-8", errors="replace")
    except OSError:
        unreadable.append(str(p.relative_to(root)))
    for n in names:
        if n in body:
            hits.append((n, str(p.relative_to(root))))
if unreadable:
    print("SCOPE_FAIL %d file(s) could not be read, first %s" % (len(unreadable), unreadable[0])); sys.exit(2)
for n, p in hits:
    print("present %s in %s" % (n, p))
ok = not hits
print("ABSENCE_%s %d hits in %d files" % ("OK" if ok else "FAIL", len(hits), len(files)))
sys.exit(0 if ok else 1)
