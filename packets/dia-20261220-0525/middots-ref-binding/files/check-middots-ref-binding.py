import re, sys
from pathlib import Path
root = Path(sys.argv[1])
ms, fts = root / "MAIN-SHA.txt", root / "FILES.tsv"
for p in (ms, fts):
    if not p.is_file():
        print("SCOPE_FAIL %s is missing" % p.name); sys.exit(2)
m = re.search(r"^middots lane at capture:\s*([0-9a-f]{40})\s*$", ms.read_text(encoding="utf-8", errors="replace"), re.M)
if not m:
    print("SCOPE_FAIL MAIN-SHA.txt carries no capture ref"); sys.exit(2)
capture = m.group(1)
rows = [l.split("\t") for l in fts.read_text(encoding="utf-8").splitlines() if l.strip()]
hdr, body = rows[0], rows[1:]
if "ref" not in hdr:
    print("SCOPE_FAIL FILES.tsv has no ref column"); sys.exit(2)
ri = hdr.index("ref")
bad = 0
for r in body:
    if len(r) <= ri or r[ri] != capture:
        print("ref mismatch %s %s != %s" % (r[0], r[ri] if len(r) > ri else "<none>", capture)); bad += 1
print("REF_%s %d/%d" % ("OK" if bad == 0 else "FAIL", len(body) - bad, len(body)))
sys.exit(0 if bad == 0 else 1)
