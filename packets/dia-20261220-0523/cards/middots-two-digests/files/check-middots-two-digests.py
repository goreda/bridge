import hashlib, re, sys
from pathlib import Path
root = Path(sys.argv[1])
ms = root / "MAIN-SHA.txt"
f = root / "account.js"
fts = root / "FILES.tsv"
for p in (ms, f, fts):
    if not p.is_file():
        print("SCOPE_FAIL %s is missing" % p.name); sys.exit(2)
m = re.search(r"account\.js\s+([0-9a-f]{40})\s+\(main: ([0-9a-f]{8})\)", ms.read_text(encoding="utf-8", errors="replace"))
if not m:
    print("SCOPE_FAIL MAIN-SHA carries no account.js digest pair"); sys.exit(2)
lane, mainshort = m.group(1), m.group(2)
data = f.read_bytes()
got = hashlib.sha1(b"blob %d\0" % len(data) + data).hexdigest()
row = next((l.split("\t") for l in fts.read_text(encoding="utf-8").splitlines()[1:] if l.startswith("account.js\t")), None)
if row is None:
    print("SCOPE_FAIL FILES.tsv has no account.js row"); sys.exit(2)
ok = got == lane and row[1] == lane and not got.startswith(mainshort)
print("lane %s, recomputed %s, main named %s" % (lane[:8], got[:8], mainshort))
print("DIGESTS_%s %s lane, %s main" % ("OK" if ok else "FAIL", got[:8], mainshort))
sys.exit(0 if ok else 1)
