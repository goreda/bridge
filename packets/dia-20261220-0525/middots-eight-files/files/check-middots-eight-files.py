import sys
from pathlib import Path
root = Path(sys.argv[1])
ms, fts = root / "MAIN-SHA.txt", root / "FILES.tsv"
for p in (ms, fts):
    if not p.is_file():
        print("SCOPE_FAIL %s is missing" % p.name); sys.exit(2)
text = ms.read_text(encoding="utf-8", errors="replace")
words = {1: "one", 2: "two", 3: "three", 4: "four", 5: "five", 6: "six", 7: "seven", 8: "eight", 9: "nine", 10: "ten"}
claim = next((n for n, w in words.items() if ("The %s files this lane changes" % w) in text), None)
if claim is None:
    print("SCOPE_FAIL MAIN-SHA.txt carries no count claim"); sys.exit(2)
rows = [l for l in fts.read_text(encoding="utf-8").splitlines()[1:] if l.strip()]
ok = claim == len(rows)
if not ok:
    print("count claim %s, rows %d" % (words[claim], len(rows)))
print("COUNT_%s %s, rows %d" % ("OK" if ok else "FAIL", words[claim], len(rows)))
sys.exit(0 if ok else 1)
