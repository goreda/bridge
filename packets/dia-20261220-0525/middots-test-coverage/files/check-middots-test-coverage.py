import sys
from pathlib import Path
root = Path(sys.argv[1])
fts = root / "FILES.tsv"
if not fts.is_file():
    print("SCOPE_FAIL FILES.tsv is missing"); sys.exit(2)
listed = {l.split("\t")[0] for l in fts.read_text(encoding="utf-8").splitlines()[1:] if l.strip()}
present = sorted(str(p.relative_to(root)) for p in root.rglob("*")
                 if p.is_file() and ("test/" in str(p.relative_to(root))))
if not present:
    print("SCOPE_FAIL no test files"); sys.exit(2)
unlisted = [p for p in present if p not in listed]
for p in unlisted:
    print("unlisted %s" % p)
print("TESTS_%s %d/%d test files listed" % ("OK" if not unlisted else "FAIL", len(present) - len(unlisted), len(present)))
sys.exit(0 if not unlisted else 1)
