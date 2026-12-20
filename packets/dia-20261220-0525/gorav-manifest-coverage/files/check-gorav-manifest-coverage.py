import sys
from pathlib import Path
root = Path(sys.argv[1])
fts = root / "FILES.tsv"
if not fts.is_file():
    print("SCOPE_FAIL FILES.tsv is missing"); sys.exit(2)
listed = {l.split("\t")[0] for l in fts.read_text(encoding="utf-8").splitlines()[1:]
          if l.strip() and l.split("\t")[0].startswith("Sources/")}
present = {str(p.relative_to(root)) for p in (root / "Sources").rglob("*") if p.is_file()}
if not present and not listed:
    print("SCOPE_FAIL no files under Sources and no rows"); sys.exit(2)
unlisted = sorted(present - listed)
missing = sorted(listed - present)
for p in unlisted:
    print("unlisted %s" % p)
for p in missing:
    print("listed but absent %s" % p)
ok = not unlisted and not missing
print("COVERAGE_%s %d listed, %d present, %d unlisted, %d missing"
      % ("OK" if ok else "FAIL", len(listed), len(present), len(unlisted), len(missing)))
sys.exit(0 if ok else 1)
