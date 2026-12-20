import csv, os, sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
table = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "ABSENCES.tsv")
rows = list(csv.DictReader(open(table, encoding="utf-8"), delimiter="\t"))
src = os.path.join(root, "Sources")
ok = bad = 0
for r in rows:
    ident = r["identifier"]
    hits = []
    for d, _, fs in os.walk(src):
        for f in fs:
            if not f.endswith(".swift"):
                continue
            p = os.path.join(d, f)
            if ident in open(p, encoding="utf-8", errors="replace").read():
                hits.append(os.path.relpath(p, root))
    if hits:
        print(f"present {ident} in {hits[0]}")
        bad += 1
    else:
        ok += 1
        print(f"OK absent {ident}")
print(f"{'ABSENT_OK' if bad == 0 else 'ABSENT_FAIL'} {ok}/{len(rows)}")
sys.exit(0 if bad == 0 else 1)
