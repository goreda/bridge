import csv, hashlib, os, sys
root = sys.argv[1] if len(sys.argv) > 1 else "."
rows = list(csv.DictReader(open(os.path.join(root, "FILES.tsv"), encoding="utf-8"), delimiter="\t"))
ok = bad = 0
listed = set()
for r in rows:
    p = os.path.join(root, r["path"])
    listed.add(r["path"])
    if not os.path.isfile(p):
        print(f"missing {r['path']}")
        bad += 1
        continue
    b = open(p, "rb").read()
    if hashlib.sha256(b).hexdigest() == r["sha256"] and len(b) == int(r["bytes"]):
        ok += 1
    else:
        print(f"sha256 mismatch {r['path']}")
        bad += 1
allowed = {"FILES.tsv", "MAIN-SHA.txt"}
unlisted = []
for dirpath, _, files in os.walk(root):
    for f in files:
        rel = os.path.relpath(os.path.join(dirpath, f), root)
        if rel not in listed and rel not in allowed and not rel.startswith("tools/"):
            unlisted.append(rel)
for u in unlisted:
    print(f"unlisted {u}")
passed = bad == 0 and not unlisted
print(f"{'MANIFEST_OK' if passed else 'MANIFEST_FAIL'} {ok}/{len(rows)} listed, {len(unlisted)} unlisted")
sys.exit(0 if passed else 1)
