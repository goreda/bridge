import csv, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
print(f"SCOPE rows {len(rows)} from FILES.tsv, each carrying a `lines` count")
print("SCOPE method newline bytes counted per file; the claim is that the manifest's count is that number")
ok = bad = 0
for r in rows:
    p = os.path.join(root, r["path"])
    if not os.path.isfile(p):
        print(f"missing {r['path']}")
        bad += 1
        continue
    n = open(p, "rb").read().count(b"\n")
    if str(n) == r["lines"]:
        ok += 1
    else:
        print(f"lines mismatch {r['path']} {n} != {r['lines']}")
        bad += 1
print(f"{'LINES_OK' if bad == 0 else 'LINES_FAIL'} {ok}/{len(rows)}")
sys.exit(0 if bad == 0 else 1)
